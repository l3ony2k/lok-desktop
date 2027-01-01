pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import qs
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

/**
 * Provides extra features not in Quickshell.Services.Notifications:
 *  - Persistent storage
 *  - Popup notifications, with timeout
 *  - Notification groups by app
 */
Singleton {
	id: root
    component Notif: QtObject {
        id: wrapper
        required property int notificationId // Could just be `id` but it conflicts with the default prop in QtObject
        property Notification notification
        // Copied from the notification, not bound to it: on a reload the notification goes last, and bindings
        // on it then gave one warning per property.
        property list<var> actions: []
        property bool popup: false
        property bool isTransient: false
        property string appIcon: ""
        property string appName: ""
        property string body: ""
        property string image: ""
        property string summary: ""
        property double time
        property string urgency: "normal"
        property Timer timer

        function syncText() {
            if (!notification) return;
            appName = notification.appName;
            summary = notification.summary;
            body = notification.body;
            urgency = notification.urgency.toString();
            isTransient = notification.hints.transient ?? false;
            actions = notification.actions.map((action) => ({
                "identifier": action.identifier,
                "text": action.text,
            }));
        }
        function syncImages() {
            if (!notification) return;
            appIcon = notification.appIcon;
            image = notification.image;
        }
        Component.onCompleted: {
            syncText();
            syncImages();
            updates.target = notification ?? null;
        }
        // The sender can update a notification that is already shown
        property Connections updates: Connections {
            target: null // set below; a binding here would warn on reload too
            function onAppNameChanged() { wrapper.syncText(); }
            function onSummaryChanged() { wrapper.syncText(); }
            function onBodyChanged() { wrapper.syncText(); }
            function onUrgencyChanged() { wrapper.syncText(); }
            function onHintsChanged() { wrapper.syncText(); }
            function onActionsChanged() { wrapper.syncText(); }
            function onAppIconChanged() { wrapper.syncImages(); root.persistImages(wrapper); }
            function onImageChanged() { wrapper.syncImages(); root.persistImages(wrapper); }
        }

        onNotificationChanged: {
            if (notification === null) {
                root.discardNotification(notificationId);
            }
        }
    }

    function notifToJSON(notif) {
        return {
            "notificationId": notif.notificationId,
            "actions": notif.actions,
            "appIcon": notif.appIcon,
            "appName": notif.appName,
            "body": notif.body,
            "image": notif.image,
            "summary": notif.summary,
            "time": notif.time,
            "urgency": notif.urgency,
        }
    }
    function notifToString(notif) {
        return JSON.stringify(notifToJSON(notif), null, 2);
    }

    component NotifTimer: Timer {
        required property int notificationId
        interval: 7000
        running: true
        onTriggered: () => {
            const index = root.list.findIndex((notif) => notif.notificationId === notificationId);
            const notifObject = root.list[index];
            if (!notifObject) { destroy(); return; } // dismissed before it timed out
            if (notifObject.isTransient) root.discardNotification(notificationId);
            else root.timeoutNotification(notificationId);
            destroy()
        }
    }

    property bool silent: false
    readonly property int maxKept: 200 // oldest ones go first
    property int unread: 0
    property var filePath: Directories.notificationsPath
    property list<Notif> list: []
    property var popupList: list.filter((notif) => notif.popup);
    property bool popupInhibited: (GlobalStates?.sidebarRightOpen ?? false) || silent
    property var latestTimeForApp: ({})
    Component {
        id: notifComponent
        Notif {}
    }
    Component {
        id: notifTimerComponent
        NotifTimer {}
    }

    function stringifyList(list) {
        return JSON.stringify(list.filter((notif) => !notif.isTransient).map((notif) => notifToJSON(notif)), null, 2);
    }
    
    onListChanged: {
        // Update latest time for each app
        root.list.forEach((notif) => {
            if (!root.latestTimeForApp[notif.appName] || notif.time > root.latestTimeForApp[notif.appName]) {
                root.latestTimeForApp[notif.appName] = Math.max(root.latestTimeForApp[notif.appName] || 0, notif.time);
            }
        });
        // Remove apps that no longer have notifications
        Object.keys(root.latestTimeForApp).forEach((appName) => {
            if (!root.list.some((notif) => notif.appName === appName)) {
                delete root.latestTimeForApp[appName];
            }
        });
    }

    function appNameListForGroups(groups) {
        return Object.keys(groups).sort((a, b) => {
            // Sort by time, descending
            return groups[b].time - groups[a].time;
        });
    }

    function groupsForList(list) {
        const groups = {};
        list.forEach((notif) => {
            if (!groups[notif.appName]) {
                groups[notif.appName] = {
                    appName: notif.appName,
                    appIcon: notif.appIcon,
                    notifications: [],
                    time: 0
                };
            }
            groups[notif.appName].notifications.push(notif);
            // Always set to the latest time in the group
            groups[notif.appName].time = latestTimeForApp[notif.appName] || notif.time;
        });
        return groups;
    }

    property var groupsByAppName: groupsForList(root.list)
    property var popupGroupsByAppName: groupsForList(root.popupList)
    property list<string> appNameList: appNameListForGroups(root.groupsByAppName)
    property list<string> popupAppNameList: appNameListForGroups(root.popupGroupsByAppName)

    // Quickshell's notification IDs starts at 1 on each run, while saved notifications
    // can already contain higher IDs. This is for avoiding id collisions
    property int idOffset
    signal initDone();
    signal notify(notification: var);
    signal discard(id: int);
    signal discardAll();
    signal timeout(id: var);

	NotificationServer {
        id: notifServer
        // actionIconsSupported: true
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false
        persistenceSupported: true

        onNotification: (notification) => {
            notification.tracked = true
            const newNotifObject = notifComponent.createObject(root, {
                "notificationId": notification.id + root.idOffset,
                "notification": notification,
                "time": Date.now(),
            });
			root.list = [...root.list, newNotifObject];
            if (root.list.length > root.maxKept) root.discardNotification(root.list[0].notificationId);
            root.persistImages(newNotifObject);

            // Popup. Transient ones ("copied", "saved") are never kept: they expire even when no popup is
            // shown, and leave no unread mark.
            const isTransient = newNotifObject.isTransient;
            if (!root.popupInhibited || isTransient) {
                newNotifObject.popup = !root.popupInhibited;
                if (notification.expireTimeout != 0 || isTransient) {
                    newNotifObject.timer = notifTimerComponent.createObject(root, {
                        "notificationId": newNotifObject.notificationId,
                        "interval": notification.expireTimeout <= 0 ? (Config?.options.notifications.timeout ?? 7000) : notification.expireTimeout,
                    });
                }
                if (!isTransient) root.unread++;
            }
            root.notify(newNotifObject);
            // console.log(notifToString(newNotifObject));
            notifFileView.setText(stringifyList(root.list));
        }
    }

    // Chromium/Brave put notification images in a temp dir under /tmp and delete it when they quit,
    // so saved notifications end up pointing at missing files. They also send the image as a bare
    // path, which arrives as "image://icon//tmp/..." (an icon name, not a file). Normalise those to
    // file URLs and copy temp images into our cache so they outlive the sender.
    readonly property string imageCacheDir: FileUtils.trimFileProtocol(`${Directories.cache}/notifications/images`)
    function localPath(src) {
        if (!src) return "";
        if (src.startsWith("image://icon//")) return src.slice("image://icon/".length);
        if (src.startsWith("file://")) return decodeURIComponent(src.slice("file://".length));
        if (src.startsWith("/")) return src;
        return "";
    }
    function persistImages(notif) {
        ["appIcon", "image"].forEach((field) => {
            const path = root.localPath(notif[field]);
            if (path === "") return;
            const temp = path.startsWith("/tmp/") || path.startsWith("/run/") || path.startsWith("/dev/shm/");
            if (!temp) {
                if (notif[field].startsWith("image://icon//")) notif[field] = "file://" + path;
                return;
            }
            const ext = (path.match(/\.[A-Za-z0-9]{1,5}$/) || [""])[0];
            const dest = `${root.imageCacheDir}/${notif.notificationId}-${field}${ext}`;
            imageCopyComponent.createObject(root, { "notif": notif, "field": field, "src": path, "dest": dest });
        });
    }
    Component {
        id: imageCopyComponent
        Process {
            id: copyProc
            required property var notif
            required property string field
            required property string src
            required property string dest
            command: ["install", "-D", "-m", "644", "--", src, dest]
            running: true
            onExited: (exitCode) => {
                if (exitCode === 0 && copyProc.notif) {
                    copyProc.notif[copyProc.field] = "file://" + copyProc.dest;
                    notifFileView.setText(root.stringifyList(root.list));
                }
                copyProc.destroy();
            }
        }
    }

    // Delete cached images whose notification is gone (coalesced; ids still in the list are kept)
    Timer {
        id: pruneImagesTimer
        interval: 2000
        onTriggered: Quickshell.execDetached(["bash", "-c",
            'cd -- "$1" 2>/dev/null || exit 0; for f in [0-9]*-appIcon* [0-9]*-image*; do [ -f "$f" ] || continue; '
            + 'case "$2" in *" ${f%%-*} "*) ;; *) rm -f -- "$f";; esac; done',
            "prune", root.imageCacheDir, ` ${root.list.map(n => n.notificationId).join(" ")} `])
    }

    function markAllRead() {
        root.unread = 0;
    }

    function discardNotification(id) {
        console.log("[Notifications] Discarding notification with ID: " + id);
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif.id + root.idOffset === id);
        if (index !== -1) {
            root.list.splice(index, 1);
            notifFileView.setText(stringifyList(root.list));
            triggerListChange()
        }
        if (notifServerIndex !== -1) {
            notifServer.trackedNotifications.values[notifServerIndex].dismiss()
        }
        pruneImagesTimer.restart();
        root.discard(id); // Emit signal
    }

    function discardAllNotifications() {
        root.list = []
        triggerListChange()
        notifFileView.setText(stringifyList(root.list));
        notifServer.trackedNotifications.values.forEach((notif) => {
            notif.dismiss()
        })
        pruneImagesTimer.restart();
        root.discardAll();
    }

    function cancelTimeout(id) {
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        if (root.list[index] != null)
            root.list[index].timer?.stop();
    }

    // After the pointer leaves a popup: a little longer, so brushing past it does not close it
    function resumeTimeout(id) {
        const notif = root.list.find((n) => n.notificationId === id);
        if (!notif?.popup) return;
        root.cancelTimeout(id);
        notif.timer = notifTimerComponent.createObject(root, { "notificationId": id, "interval": 2000 });
    }

    function timeoutNotification(id) {
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        if (root.list[index] != null)
            root.list[index].popup = false;
        root.timeout(id);
    }

    function timeoutAll() {
        root.popupList.forEach((notif) => {
            root.timeout(notif.notificationId);
        })
        root.popupList.forEach((notif) => {
            notif.popup = false;
        });
    }

    // The "default" action (what a click on the notification does), if its sender is still there to take it
    function openNotification(id) {
        const live = notifServer.trackedNotifications.values.find((notif) => notif.id + root.idOffset === id);
        if (!live?.actions.some((action) => action.identifier === "default")) return false;
        root.attemptInvokeAction(id, "default");
        GlobalStates.sidebarRightOpen = false;
        return true;
    }

    function attemptInvokeAction(id, notifIdentifier) {
        console.log("[Notifications] Attempting to invoke action with identifier: " + notifIdentifier + " for notification ID: " + id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif.id + root.idOffset === id);
        console.log("Notification server index: " + notifServerIndex);
        if (notifServerIndex !== -1) {
            const notifServerNotif = notifServer.trackedNotifications.values[notifServerIndex];
            const action = notifServerNotif.actions.find((action) => action.identifier === notifIdentifier);
            // console.log("Action found: " + JSON.stringify(action));
            action?.invoke()
        } 
        else {
            console.log("Notification not found in server: " + id)
        }
        root.discardNotification(id);
    }

    function triggerListChange() {
        root.list = root.list.slice(0)
    }

    function refresh() {
        notifFileView.reload()
    }

    Component.onCompleted: {
        refresh()
    }

    FileView {
        id: notifFileView
        path: Qt.resolvedUrl(filePath)
        onLoaded: {
            const fileContents = notifFileView.text()
            root.list = JSON.parse(fileContents).map((notif) => {
                return notifComponent.createObject(root, {
                    "notificationId": notif.notificationId,
                    "actions": [], // Notification actions are meaningless if they're not tracked by the server or the sender is dead
                    "appIcon": notif.appIcon,
                    "appName": notif.appName,
                    "body": notif.body,
                    "image": notif.image,
                    "summary": notif.summary,
                    "time": notif.time,
                    "urgency": notif.urgency,
                });
            });
            // Find largest notificationId
            let maxId = 0
            root.list.forEach((notif) => {
                maxId = Math.max(maxId, notif.notificationId)
            })

            console.log("[Notifications] File loaded")
            root.idOffset = maxId
            pruneImagesTimer.restart()
            root.initDone()
        }
        onLoadFailed: (error) => {
            if(error == FileViewError.FileNotFound) {
                console.log("[Notifications] File not found, creating new file.")
                root.list = []
                notifFileView.setText(stringifyList(root.list));
            } else {
                console.log("[Notifications] Error loading file: " + error)
            }
        }
    }
}
