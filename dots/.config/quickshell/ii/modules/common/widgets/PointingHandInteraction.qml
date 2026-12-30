import qs.modules.common
import QtQuick

MouseArea {
    anchors.fill: parent
    onPressed: (mouse) => mouse.accepted = false
    cursorShape: Appearance.clickCursor
}