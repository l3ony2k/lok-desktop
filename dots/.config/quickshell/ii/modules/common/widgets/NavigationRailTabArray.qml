import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property int currentIndex: 0
    property bool expanded: false
    default property alias tabData: tabBarColumn.data  
    implicitHeight: tabBarColumn.implicitHeight
    implicitWidth: tabBarColumn.implicitWidth
    Layout.topMargin: Appearance.lok ? 6 : 25
    Layout.fillWidth: Appearance.lok

    Rectangle {
        property real itemHeight: (root.expanded ? tabBarColumn.children[0]?.rowHeight : tabBarColumn.children[0]?.baseSize) ?? 56
        property real baseHighlightHeight: tabBarColumn.children[0]?.baseHighlightHeight ?? 56
        anchors {
            top: tabBarColumn.top
            left: tabBarColumn.left
            // lok collapsed rail: a selected icon tile (the labels are wider than the item);
            // expanded rail: the whole item. Both square with the selection frame.
            topMargin: itemHeight * root.currentIndex + (root.expanded ? 0 : ((itemHeight - baseHighlightHeight) / 2))
        }
        radius: Appearance.rounding.full
        color: Appearance.lok ? Appearance.colors.colLokRowOn : Appearance.colors.colSecondaryContainer
        implicitHeight: root.expanded ? itemHeight : baseHighlightHeight
        LokFrame { visible: Appearance.lok; z: 1; color: Appearance.colors.colSelectedEdge }
        implicitWidth: (Appearance.lok && root.expanded) ? tabBarColumn.width : (tabBarColumn?.children[root.currentIndex]?.visualWidth ?? 100)

        Behavior on anchors.topMargin {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
    }

    ColumnLayout {
        id: tabBarColumn
        anchors.fill: parent
        spacing: 0
    }
}
