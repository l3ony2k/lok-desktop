pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell

/**
 * The lock screen is hyprlock (~/.local/bin/hyprlock); ii has none of its own since 2026-12-30.
 * This hands Settings > Interface > Lock screen to ~/.local/bin/lock-settings, which writes them into the
 * hyprlock and hypridle configs, and locks a new session if asked to.
 */
Singleton {
    id: root

    readonly property var options: Config.options.lock
    readonly property list<string> settings: [
        `fingerprint=${options.fingerprint}`,
        `battery=${options.showBattery}`,
        `note=${options.showNote}`,
        `lock_after=${options.lockAfter}`,
        `dark_after=${options.darkAfter}`,
    ]
    readonly property bool ready: Config.ready && Persistent.ready

    onSettingsChanged: if (ready) applyTimer.restart()
    onReadyChanged: if (ready) start()

    function load() {} // creates the singleton

    function start() {
        applyTimer.restart();
        if (options.launchOnStartup && Persistent.isNewHyprlandInstance)
            Quickshell.execDetached(["loginctl", "lock-session"]);
    }

    Component.onCompleted: if (ready) start()

    Timer {
        id: applyTimer
        interval: 600
        onTriggered: Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/lock-settings`, ...root.settings])
    }
}
