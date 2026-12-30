pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell

/** Special characters. A click copies one. Emoji are in Super+. */
Item {
    id: root
    CheatsheetData { id: data }
    property string copied: ""
    Timer { id: copiedTimer; interval: 1200; onTriggered: root.copied = "" }

    StyledFlickable {
        id: flickable
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: content.implicitHeight

        Column {
            id: content
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, 1340)
            spacing: 14
            Repeater {
                model: data.sheets.symbols ?? []
                delegate: Item {
                    id: group
                    required property var modelData
                    width: content.width
                    implicitHeight: flow.implicitHeight
                    StyledText {
                        height: 38
                        verticalAlignment: Text.AlignVCenter
                        text: group.modelData.name
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smallie
                    }
                    Flow {
                        id: flow
                        anchors { left: parent.left; leftMargin: 170; right: parent.right }
                        spacing: 4
                        Repeater {
                            model: group.modelData.items.split(" ")
                            delegate: SymbolTile {}
                        }
                    }
                }
            }
        }
    }
    ScrollEdgeFade { target: flickable; color: Appearance.colors.colLayer0Base }

    component SymbolTile: Rectangle {
        id: tile
        required property string modelData
        readonly property bool justCopied: root.copied === modelData
        width: Math.max(38, glyph.implicitWidth + 12)
        height: 38
        color: justCopied ? Appearance.colors.colPrimary : area.containsPress ? Appearance.colors.colLayer2Active : area.containsMouse ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2
        LokFrame { visible: Appearance.lok && tile.justCopied; color: Appearance.colors.colSelectedEdge }
        StyledText {
            id: glyph
            anchors.centerIn: parent
            text: tile.modelData
            color: tile.justCopied ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
            font.pixelSize: Appearance.font.pixelSize.huge
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Appearance.clickCursor
            onClicked: {
                Quickshell.clipboardText = tile.modelData;
                root.copied = tile.modelData;
                copiedTimer.restart();
            }
        }
    }
}
