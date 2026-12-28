import qs.modules.common
import QtQuick

MouseArea { // Right side | scroll to change volume
    id: root

    signal scrollUp(delta: int)
    signal scrollDown(delta: int)
    signal movedAway()

    property bool hovered: false
    property real lastScrollX: 0
    property real lastScrollY: 0
    property bool trackingScroll: false
    property real moveThreshold: 20
    property real pixelsPerStep: 20 // touchpad: finger travel for one scrollUp/scrollDown

    acceptedButtons: Qt.LeftButton
    hoverEnabled: true

    onEntered: {
        root.hovered = true;
    }

    onExited: {
        root.hovered = false;
        root.trackingScroll = false;
    }

    onWheel: event => {
        // Touchpad: fingers up = more. Natural scrolling sends that as a scroll down, so turn it around;
        // a mouse wheel is not inverted and stays as it is.
        const fingers = event.phase !== Qt.NoScrollPhase;
        const n = TouchpadGlide.steps(event, root.pixelsPerStep) * (fingers ? -1 : 1);
        for (let i = 0; i < Math.abs(n); i++) {
            if (n < 0) root.scrollDown(event.angleDelta.y);
            else root.scrollUp(event.angleDelta.y);
        }
        // Store the mouse position and start tracking
        root.lastScrollX = event.x;
        root.lastScrollY = event.y;
        root.trackingScroll = true;
    }

    onPositionChanged: mouse => {
        if (root.trackingScroll) {
            const dx = mouse.x - root.lastScrollX;
            const dy = mouse.y - root.lastScrollY;
            if (Math.sqrt(dx * dx + dy * dy) > root.moveThreshold) {
                root.movedAway();
                root.trackingScroll = false;
            }
        }
    }

    onContainsMouseChanged: {
        if (!root.containsMouse && root.trackingScroll) {
            root.movedAway();
            root.trackingScroll = false;
        }
    }
}
