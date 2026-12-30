pragma Singleton

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Singleton {
    id: root

    function isPinned(appId) {
        return Config.options.dock.pinnedApps.some(id => id.toLowerCase() === appId.toLowerCase());
    }

    function togglePin(appId) {
        if (root.isPinned(appId)) {
            Config.options.dock.pinnedApps = Config.options.dock.pinnedApps.filter(id => id.toLowerCase() !== appId.toLowerCase())
        } else {
            Config.options.dock.pinnedApps = Config.options.dock.pinnedApps.concat([appId])
        }
    }

    // Minimized = waiting on a hidden workspace, see ~/.local/bin/title-bars (Hyprland has no minimize)
    function isMinimized(toplevel) {
        return HyprlandData.clientForToplevel(toplevel)?.workspace?.name === "special:minimized";
    }

    readonly property int minimizedCount: HyprlandData.windowList.filter(w => w.workspace?.name === "special:minimized").length

    function run(action, toplevels) {
        Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/title-bars`, action, ...toplevels.map(t => `0x${t.HyprlandToplevel.address}`)]);
    }
    // Bring windows to the front, from wherever they are. Focusing alone does not raise a window in Hyprland.
    function show(toplevels) {
        root.run("show", toplevels);
    }
    function minimize(toplevels) {
        root.run("minimize", toplevels);
    }

    // Click on an icon, as in a taskbar: open the program; or bring its last used window to the front; or, when it
    // already is in front, minimize it. With more windows, further clicks go through them.
    function click(app, desktopEntry) {
        const windows = app.toplevels;
        if (windows.length === 0) {
            desktopEntry?.execute();
            return;
        }
        const front = windows.findIndex(w => w.activated && !root.isMinimized(w));
        if (front !== -1) {
            if (windows.length === 1) root.minimize(windows);
            else root.show([windows[(front + 1) % windows.length]]);
            return;
        }
        const age = w => (root.isMinimized(w) ? 10000 : 0) + (HyprlandData.clientForToplevel(w)?.focusHistoryID ?? 9999);
        root.show([windows.reduce((best, w) => age(w) < age(best) ? w : best)]);
    }

    property list<var> apps: {
        var map = new Map();

        // Pinned apps
        const pinnedApps = Config.options?.dock.pinnedApps ?? [];
        for (const appId of pinnedApps) {
            if (!map.has(appId.toLowerCase())) map.set(appId.toLowerCase(), ({
                pinned: true,
                toplevels: []
            }));
        }

        // Separator
        if (pinnedApps.length > 0) {
            map.set("SEPARATOR", { pinned: false, toplevels: [] });
        }

        // Ignored apps
        const ignoredRegexStrings = Config.options?.dock.ignoredAppRegexes ?? [];
        const hiddenApps = (Config.options?.dock.hiddenApps ?? []).map(name => "^" + name.replace(/[.+?^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*") + "$");
        const ignoredRegexes = [...ignoredRegexStrings, ...hiddenApps].map(pattern => new RegExp(pattern, "i"));
        // Open windows
        for (const toplevel of ToplevelManager.toplevels.values) {
            if (ignoredRegexes.some(re => re.test(toplevel.appId))) continue;
            if (!map.has(toplevel.appId.toLowerCase())) map.set(toplevel.appId.toLowerCase(), ({
                pinned: false,
                toplevels: []
            }));
            map.get(toplevel.appId.toLowerCase()).toplevels.push(toplevel);
        }

        // Nothing open beside the pinned apps: no separator
        if ([...map.keys()].pop() === "SEPARATOR") map.delete("SEPARATOR");

        var values = [];

        for (const [key, value] of map) {
            values.push(appEntryComp.createObject(null, { appId: key, toplevels: value.toplevels, pinned: value.pinned }));
        }

        return values;
    }

    component TaskbarAppEntry: QtObject {
        id: wrapper
        required property string appId
        required property list<var> toplevels
        required property bool pinned
    }
    Component {
        id: appEntryComp
        TaskbarAppEntry {}
    }
}
