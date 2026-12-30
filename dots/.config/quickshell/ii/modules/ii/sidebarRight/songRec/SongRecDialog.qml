pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

// Identify music: what it listens to, what it is doing, the answer, and past songs. See services/SongRec.qml.
WindowDialog {
    id: root

    component Segment: DialogButton {
        property bool selected: false
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        colBackground: selected ? Appearance.colors.colInvert : ColorUtils.transparentize(Appearance.colors.colLayer3)
        colBackgroundHover: selected ? Appearance.colors.colInvertHover
            : (Appearance.lok ? Appearance.colors.colLokDialogHover : Appearance.colors.colLayer3Hover)
        colText: selected ? Appearance.colors.colOnInvert : Appearance.colors.colAccent
        borderColor: (Appearance.lok && selected) ? Appearance.colors.colInvert : Appearance.colors.colLokFrame
    }

    WindowDialogTitle {
        text: Translation.tr("Find song")
    }

    WindowDialogSeparator {}

    WindowDialogSectionHeader {
        text: Translation.tr("Listen to")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Segment {
            selected: !SongRec.useMicrophone
            buttonText: Translation.tr("This computer")
            onClicked: SongRec.setMicrophone(false)
        }
        Segment {
            selected: SongRec.useMicrophone
            buttonText: Translation.tr("Microphone")
            onClicked: SongRec.setMicrophone(true)
        }
    }

    // State: same height in every state, so nothing moves under the pointer
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 72
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 72
            Layout.preferredHeight: 72
            color: Appearance.colors.colLayer2
            LokFrame { z: 1; color: Appearance.colors.colLokDivider }

            MaterialSymbol {
                anchors.centerIn: parent
                iconSize: 28
                color: Appearance.colors.colSubtext
                text: SongRec.running ? "graphic_eq" : SongRec.state === "failed" ? "error" : "music_note"
            }
            StyledImage {
                anchors.fill: parent
                visible: SongRec.state === "found"
                source: SongRec.state === "found" ? SongRec.track.cover : ""
                sourceSize: Qt.size(144, 144)
                fillMode: Image.PreserveAspectCrop
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1 // long names wrap or end in "…", they do not widen the dialog
            spacing: 4

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnSurface
                text: SongRec.state === "found" ? SongRec.track.title
                    : SongRec.running ? Translation.tr("Listening...")
                    : SongRec.state === "failed" ? Translation.tr("Not identified")
                    : Translation.tr("Ready")
            }
            WindowDialogParagraph {
                Layout.fillWidth: true
                maximumLineCount: 3
                elide: Text.ElideRight
                text: SongRec.state === "found" ? [SongRec.track.artist, [SongRec.track.album, SongRec.track.year].filter(s => s).join(", ")].filter(s => s).join("\n")
                    : SongRec.running ? (SongRec.hearsSound ? Translation.tr("Hearing sound, asking Shazam") : Translation.tr("No sound yet"))
                    : SongRec.state === "failed" ? SongRec.failureText
                    : Translation.tr("Play a song, then press Listen.")
            }
            StyledProgressBar {
                id: progress
                Layout.fillWidth: true
                visible: SongRec.running
                NumberAnimation on value {
                    running: SongRec.running
                    from: 0
                    to: 1
                    duration: SongRec.timeout * 1000
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: SongRec.state === "found"
        spacing: 4
        Segment {
            buttonText: Translation.tr("Shazam")
            onClicked: SongRec.openShazam(SongRec.track)
        }
        Segment {
            buttonText: Translation.tr("YouTube")
            onClicked: SongRec.openYouTube(SongRec.track)
        }
        Segment {
            id: copyButton
            buttonText: copied.running ? Translation.tr("Copied") : Translation.tr("Copy")
            onClicked: {
                SongRec.copy(SongRec.track);
                copied.restart();
            }
            Timer {
                id: copied
                interval: 1500
            }
        }
    }

    WindowDialogSeparator {
        visible: SongRec.history.length > 0
    }

    RowLayout {
        Layout.fillWidth: true
        visible: SongRec.history.length > 0
        WindowDialogSectionHeader {
            Layout.fillWidth: true
            text: Translation.tr("Past songs")
        }
        IconToolbarButton {
            Layout.fillHeight: false
            implicitWidth: 24
            implicitHeight: 24
            iconSize: Appearance.font.pixelSize.normal
            text: "delete"
            onClicked: SongRec.clearHistory()
            StyledToolTip {
                text: Translation.tr("Clear past songs")
            }
        }
    }

    StyledListView {
        id: songList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 200)
        Layout.leftMargin: -Appearance.roundingSpace.large
        Layout.rightMargin: -Appearance.roundingSpace.large
        Layout.topMargin: -8
        Layout.bottomMargin: -16
        visible: SongRec.history.length > 0
        clip: true
        spacing: 0
        model: ScriptModel {
            values: SongRec.history
        }
        delegate: DialogListItem {
            id: songItem
            required property var modelData
            width: ListView.view.width
            verticalPadding: 6
            onClicked: SongRec.openShazam(songItem.modelData)

            contentItem: RowLayout {
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnSurface
                        text: songItem.modelData.title
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colOnSurfaceVariant
                        text: songItem.modelData.artist
                    }
                }
                IconToolbarButton {
                    Layout.fillHeight: false
                    implicitWidth: 24
                    implicitHeight: 24
                    iconSize: Appearance.font.pixelSize.normal
                    text: "content_copy"
                    onClicked: SongRec.copy(songItem.modelData)
                }
            }
        }
    }

    WindowDialogSeparator {
        visible: Appearance.lok
    }
    WindowDialogButtonRow {
        Item {
            Layout.fillWidth: true
        }
        DialogButton {
            buttonText: Translation.tr("Done")
            onClicked: root.dismiss()
        }
        DialogButton {
            primary: true
            buttonText: SongRec.running ? Translation.tr("Stop") : SongRec.state === "idle" ? Translation.tr("Listen") : Translation.tr("Listen again")
            onClicked: SongRec.running ? SongRec.stop() : SongRec.start()
        }
    }
}
