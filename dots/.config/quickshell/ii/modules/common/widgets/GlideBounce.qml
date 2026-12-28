import QtQuick
import Quickshell
import qs.modules.common

/**
 * A list pulled past its end bounces back when the fingers lift, instead of being stretched further by
 * the momentum. Built into StyledFlickable and StyledListView (through TouchpadScrollHandler).
 * In a ScrollView: property GlideBounce glide: GlideBounce { flickable: myScrollView.contentItem }
 */
Scope {
    id: root
    required property var flickable

    function bounce() {
        if (!TouchpadGlide.gliding || !flickable) return;
        if (flickable.verticalOvershoot === 0 && flickable.horizontalOvershoot === 0) return;
        TouchpadGlide.gliding = false;
        TouchpadGlide.stop();
    }
    Connections {
        target: TouchpadGlide
        function onLifted() { root.bounce(); }
    }
    Connections {
        target: root.flickable
        function onVerticalOvershootChanged() { root.bounce(); }
        function onHorizontalOvershootChanged() { root.bounce(); }
    }
}
