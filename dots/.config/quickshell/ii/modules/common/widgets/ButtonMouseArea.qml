pragma ComponentBehavior: Bound
import qs.modules.common
import QtQuick

// MouseArea that contains good defaults for buttons
MouseArea {
    id: root
    hoverEnabled: true
    cursorShape: Appearance.clickCursor
}
