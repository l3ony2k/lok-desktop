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
 * PageSwipe (pages) and wheel actions that count steps (`const n = TouchpadGlide.steps(event, 100)`).
 * Without the plugin no event comes and `gliding` stays false.
 */
Singleton {
    id: root
    property bool gliding: false
    signal lifted

    function stop() {
        Hyprland.dispatch("hl.plugin.kinetic_scroll.stop_glide");
    }

    // For wheel actions that count (volume, tabs, workspaces...): how many steps this event is worth,
    // positive = up. A touchpad sends over a hundred small events per second, so there a step is a
    // distance (pixelsPerStep), not an event, and momentum counts for nothing. Mouse wheel: one a notch.
    property real travelled: 0
    function steps(event, pixelsPerStep: real): int {
        event.accepted = true;
        if (gliding) {
            stop();
            return 0;
        }
        const y = event.pixelDelta.y;
        // Only fingers have a scroll phase. (A wheel notch has a pixelDelta too, about 15.)
        if (event.phase === Qt.NoScrollPhase || y === 0) return Math.sign(event.angleDelta.y);
        if (travelled * y < 0) travelled = 0; // turned around
        travelled += y;
        pause.restart();
        const n = Math.trunc(travelled / pixelsPerStep);
        travelled -= n * pixelsPerStep;
        return n;
    }
    Timer {
        id: pause
        interval: 300
        onTriggered: root.travelled = 0
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "kineticscroll") return;
            root.gliding = event.data === "1";
            if (root.gliding) {
                expire.restart();
                root.travelled = 0;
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
