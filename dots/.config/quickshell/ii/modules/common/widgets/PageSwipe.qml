import QtQuick
import Quickshell.Hyprland

/**
 * Touchpad page swipes for a horizontal SwipeView: the page is decided when the fingers lift.
 *
 * Momentum comes from Hyprland (kinetic-scroll plugin) and looks like fingers still scrolling, so the
 * view kept following it and only settled on a page when it ran out. On the lift ("kineticscroll>>1")
 * this stops the momentum and slides to the page in the direction of the swipe.
 *
 * Usage: PageSwipe { view: mySwipeView }
 */
Item {
    id: root
    required property var view
    property real threshold: 0.06 // part of the page width that counts as a swipe
    readonly property var list: view.contentItem
    property int from: 0
    visible: false

    function settle() {
        const step = list.width + list.spacing;
        const moved = (list.contentX - list.originX) / step - from;
        if (!list.moving || Math.abs(moved) < 0.002) return; // vertical scroll inside a page
        const pages = Math.abs(moved) < threshold ? 0 : Math.max(1, Math.round(Math.abs(moved)));
        const target = Math.max(0, Math.min(list.count - 1, from + Math.sign(moved) * pages));
        view.interactive = false; // the rest of the momentum, and its end, must not move or snap the view
        ignoreRest.restart();
        Hyprland.dispatch("hl.plugin.kinetic_scroll.stop_glide");
        slide.to = list.originX + target * step;
        slide.restart();
    }

    NumberAnimation {
        id: slide
        target: root.list
        property: "contentX"
        duration: 200
        easing.type: Easing.OutCubic
    }
    Timer {
        id: ignoreRest
        interval: 120
        onTriggered: root.view.interactive = true
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "kineticscroll" && event.data === "1") root.settle();
        }
    }
    Connections {
        target: root.list
        function onMovementStarted() {
            slide.stop();
            root.from = root.view.currentIndex;
        }
    }
}
