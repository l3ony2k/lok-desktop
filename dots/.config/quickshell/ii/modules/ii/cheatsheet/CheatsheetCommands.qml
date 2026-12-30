pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell

/** This machine's own commands. A click copies one, it never runs. */
Item {
    id: root
    CheatsheetData { id: data }
    readonly property var groups: data.sheets.commands ?? []
    property string copied: ""
    Timer { id: copiedTimer; interval: 1500; onTriggered: root.copied = "" }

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
            spacing: 28

            Row {
                spacing: 40
                Repeater {
                    model: [1, 2]
                    delegate: Column {
                        id: side
                        required property int modelData
                        width: (content.width - 40) / 2
                        spacing: 22
                        Repeater {
                            model: root.groups.filter(g => (g.column ?? 1) === side.modelData)
                            delegate: Column {
                                id: group
                                required property var modelData
                                width: side.width
                                spacing: 2
                                StyledText {
                                    text: group.modelData.name
                                    font.pixelSize: Appearance.font.pixelSize.title - 2
                                    bottomPadding: 6
                                }
                                Repeater {
                                    model: group.modelData.items
                                    delegate: CommandLine {}
                                }
                            }
                        }
                    }
                }
            }
            Column {
                spacing: 6
                Repeater {
                    model: data.sheets.notes ?? []
                    delegate: StyledText {
                        required property string modelData
                        text: modelData
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smallie
                    }
                }
            }
        }
    }
    ScrollEdgeFade { target: flickable; color: Appearance.colors.colLayer0Base }

    component CommandLine: Rectangle {
        id: line
        required property var modelData
        readonly property string command: modelData[0]
        width: parent?.width ?? 0
        height: 30
        color: area.containsPress ? Appearance.colors.colLayer1Active : area.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"
        KeyboardKey {
            id: keycap
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
            key: line.command
            pixelSize: Appearance.font.pixelSize.smallie
        }
        StyledText {
            anchors { left: parent.left; leftMargin: 256; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight
            font.pixelSize: Appearance.font.pixelSize.smallie
            text: root.copied === line.command ? "Copied" : line.modelData[1]
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Appearance.clickCursor
            onClicked: {
                Quickshell.clipboardText = line.command;
                root.copied = line.command;
                copiedTimer.restart();
            }
        }
    }
}
