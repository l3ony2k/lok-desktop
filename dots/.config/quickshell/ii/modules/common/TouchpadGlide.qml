pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

/**
 * Touchpad momentum, as told by Hyprland's kinetic-scroll plugin.
 *
 * Momentum reaches programs as ordinary finger scrolling, so nothing in a wheel event says that the
 * fingers are gone. The plugin announces it ("kineticscroll>>1" on the lift, ">>0" at the end).
 * Everything here that must react to the lift goes through this: GlideBounce (lists past their end),
 * PageSwipe (pages) and wheel actions that count steps (`if (TouchpadGlide.swallow(event)) return;`).
 * Without the plugin no event comes and `gliding` stays false.
 */
Singleton {
    id: root
    property bool gliding: false
    signal lifted

    function stop() {
        Hyprland.dispatch("hl.plugin.kinetic_scroll.stop_glide");
    }

    // For steps (volume, tabs, workspaces...): only fingers count. True if the event was momentum.
    function swallow(event): bool {
        if (!gliding) return false;
        event.accepted = true;
        stop();
        return true;
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "kineticscroll") return;
            root.gliding = event.data === "1";
            if (root.gliding) {
                expire.restart();
                root.lifted();
            }
        }
    }
    Timer { // in case the end is never announced (plugin unloaded mid-glide)
        id: expire
        interval: 5000
        onTriggered: root.gliding = false
    }
}
