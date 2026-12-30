pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

/**
 * Right-click menu of a dock icon: its windows, what the program itself offers, pin, minimize, close.
 */
PopupWindow {
    id: root
    property var app: null // a TaskbarApps entry; kept here because the list is rebuilt whenever a window changes
    property real centerX: 0

    readonly property var desktopEntry: root.app ? DesktopEntries.heuristicLookup(root.app.appId) : null
    readonly property var windows: root.app?.toplevels ?? []
    readonly property var entries: {
        if (!root.app) return [];
        const shown = root.windows.filter(w => !TaskbarApps.isMinimized(w));
        const minimized = root.windows.filter(w => TaskbarApps.isMinimized(w));
        const list = [];
        const separate = () => { if (list.length > 0 && !list[list.length - 1].separator) list.push({ separator: true }); };

        for (const w of root.windows)
            list.push({ text: w.title || root.app.appId, icon: minimized.includes(w) ? "minimize" : w.activated ? "check" : "", run: () => TaskbarApps.show([w]) });
        separate();
        if (root.desktopEntry) {
            list.push({ text: root.windows.length > 0 ? Translation.tr("New window") : Translation.tr("Open"), icon: "add", run: () => root.desktopEntry.execute() });
            for (const action of root.desktopEntry.actions ?? [])
                list.push({ text: action.name, icon: "", run: () => action.execute() });
        }
        list.push(root.app.pinned
            ? { text: Translation.tr("Unpin from dock"), icon: "keep_off", run: () => TaskbarApps.togglePin(root.app.appId) }
            : { text: Translation.tr("Pin to dock"), icon: "keep", run: () => TaskbarApps.togglePin(root.app.appId) });
        if (root.windows.length > 0) separate();
        if (shown.length > 0)
            list.push({ text: shown.length > 1 ? Translation.tr("Minimize all") : Translation.tr("Minimize"), icon: "minimize", run: () => TaskbarApps.minimize(shown) });
        if (minimized.length > 0)
            list.push({ text: minimized.length > 1 ? Translation.tr("Restore all") : Translation.tr("Restore"), icon: "select_window", run: () => TaskbarApps.show(minimized) });
        if (root.windows.length > 0)
            list.push({ text: root.windows.length > 1 ? Translation.tr("Close all windows") : Translation.tr("Close window"), icon: "close", run: () => root.windows.forEach(w => w.close()) });
        return list;
    }

    function open(app, centerX) {
        root.app = app;
        root.centerX = centerX;
        root.visible = true;
        grab.active = true;
    }
    function close() {
        grab.active = false;
        root.visible = false;
    }

    readonly property real margin: Appearance.sizes.elevationMargin
    color: "transparent"
    implicitWidth: background.implicitWidth + margin * 2
    implicitHeight: background.implicitHeight + margin * 2
    anchor {
        adjustment: PopupAdjustment.SlideX
        gravity: Edges.Top | Edges.Right
        edges: Edges.Top | Edges.Left
        rect.x: root.centerX - root.implicitWidth / 2
        rect.y: Appearance.sizes.elevationMargin + root.margin - 4 // 4 px above the visible dock
    }

    HyprlandFocusGrab {
        id: grab
        windows: [root]
        onCleared: root.close()
    }

    StyledRectangularShadow {
        target: background
    }
    Rectangle {
        id: background
        anchors.centerIn: parent
        implicitWidth: column.implicitWidth + 6
        implicitHeight: column.implicitHeight + 6
        color: Appearance.lok ? Appearance.colors.colLokDialog : Appearance.colors.colLayer0
        radius: Appearance.rounding.windowRounding
        border.width: Appearance.lok ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        LokFrame { visible: Appearance.lok; z: 99 }
        focus: true
        Keys.onEscapePressed: root.close()

        ColumnLayout {
            id: column
            anchors.centerIn: parent
            spacing: 0
            Repeater {
                model: root.entries
                delegate: Loader {
                    id: entry
                    required property var modelData
                    Layout.fillWidth: true
                    sourceComponent: modelData.separator ? separatorComponent : buttonComponent

                    Component {
                        id: separatorComponent
                        Item {
                            implicitHeight: 7
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 1
                                color: Appearance.colors.colOutlineVariant
                            }
                        }
                    }
                    Component {
                        id: buttonComponent
                        RippleButton {
                            implicitHeight: 28
                            implicitWidth: Math.max(180, Math.min(row.implicitWidth + 20, 340))
                            buttonRadius: Appearance.rounding.small
                            onClicked: {
                                root.close();
                                entry.modelData.run();
                            }
                            contentItem: RowLayout {
                                id: row
                                spacing: 8
                                MaterialSymbol {
                                    Layout.leftMargin: 4
                                    Layout.preferredWidth: 16
                                    text: entry.modelData.icon
                                    iconSize: 16
                                    color: Appearance.colors.colOnLayer0
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    Layout.rightMargin: 4
                                    text: entry.modelData.text
                                    elide: Text.ElideRight
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
