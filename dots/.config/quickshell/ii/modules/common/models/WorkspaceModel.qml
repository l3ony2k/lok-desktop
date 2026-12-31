import QtQuick
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common as C

NestableObject {
    id: root

    required property HyprlandMonitor monitor
    readonly property var liveMonitorData: HyprlandData.monitors.find(m => m.id === monitor?.id)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel
    readonly property int activeWorkspace: monitor?.activeWorkspace?.id ?? 1
    readonly property bool currentWorkspaceNotFake: activeWindow?.activated ?? false // Active empty workspace = fake. At least, that's how I like to call it.
    readonly property int fakeWorkspace: currentWorkspaceNotFake ? -9999 : activeWorkspace

    // Every screen owns ten numbers (1-10, 11-20, ...): workspaceGroupSize in hypr/hyprland/variables.lua.
    // The bar shows shownCount of them and turns pages inside that ten, never into another screen's.
    readonly property int perScreen: 10
    readonly property int shownCount: Math.max(1, Math.min(perScreen, C.Config.options.bar.workspaces.shown || perScreen))
    // The lock screen and screen changes use very high numbers for a moment, named workspaces negative ones:
    // stay on the last ordinary workspace then
    property int lastOrdinaryId: 1
    function isOrdinary(id) {
        return id >= 1 && id <= 100;
    }
    onActiveWorkspaceChanged: if (isOrdinary(activeWorkspace)) lastOrdinaryId = activeWorkspace
    readonly property int shownFor: isOrdinary(activeWorkspace) ? activeWorkspace : lastOrdinaryId
    readonly property int firstShown: firstShownFor(shownFor, shownCount, perScreen)
    readonly property int activeIndex: shownFor - firstShown

    function firstShownFor(id, count, size) {
        const inScreen = (id - 1) % size;
        const page = Math.floor(inScreen / count) * count;
        // The last page is filled up from the one before it (4 shown: 1-4, 5-8, 7-10), so the width stays the same
        return id - inScreen + Math.min(page, size - count);
    }
    readonly property var specialWorkspace: liveMonitorData?.specialWorkspace
    readonly property string specialWorkspaceName: specialWorkspace?.name.replace("special:", "") ?? "special"
    readonly property bool specialWorkspaceActive: specialWorkspaceName !== ""

    readonly property list<bool> occupied: {
        const ids = Hyprland.workspaces.values.map(ws => ws.id);
        return Array.from({ length: root.shownCount }, (_, i) => ids.includes(root.firstShown + i));
    }
    property list<var> biggestWindow: occupied.map((_, index) => {
        const wsId = getWorkspaceIdAt(index);
        var biggestWindow = HyprlandData.biggestWindowForWorkspace(wsId);
        return biggestWindow;
    })

    function getWorkspaceIdAt(index) {
        return root.firstShown + index;
    }
}
