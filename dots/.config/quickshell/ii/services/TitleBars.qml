pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell

/**
 * Hands Settings > Interface > Title bars to ~/.local/bin/title-bars, which keeps the list of programs that get no
 * title bar for Hyprland (hypr/custom/bars.lua). The bars themselves are the Hyprland plugin hyprbars.
 */
Singleton {
    id: root
    readonly property var exceptions: Config.options.windows.noTitleBar
    onExceptionsChanged: if (Config.ready) applyTimer.restart()

    function load() {} // creates the singleton

    Connections {
        target: Config
        function onReadyChanged() { if (Config.ready) applyTimer.restart(); }
    }
    Component.onCompleted: if (Config.ready) applyTimer.restart()

    Timer {
        id: applyTimer
        interval: 400
        onTriggered: Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/title-bars`, "exceptions", ...root.exceptions])
    }
}
