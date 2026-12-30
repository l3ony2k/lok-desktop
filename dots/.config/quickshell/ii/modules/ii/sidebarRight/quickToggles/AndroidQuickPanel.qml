import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

import qs.modules.ii.sidebarRight.quickToggles.androidStyle

AbstractQuickPanel {
    id: root
    property bool editMode: false
    Layout.fillWidth: true

    // Sizes
    clip: true
    implicitHeight: (editMode ? contentItem.implicitHeight : usedRows.implicitHeight) + root.verticalPadding * 2
    Behavior on implicitHeight {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    // lok: spacing and cells in whole device pixels (scale 1.333), so every gap renders the same
    property real spacing: Appearance.lok ? 9 : 6 // lok: 9 logical = 12 device px at 1.333
    property real padding: Appearance.lok ? 8 : 6
    // lok: vertical padding equals the centred grid's side inset (17 device px at 1.333)
    readonly property real verticalPadding: Appearance.lok ? Math.round(12.75 * Appearance.dpr) / Appearance.dpr : padding
    readonly property real baseCellWidth: {
        // This is the wrong calculation, but it looks correct in reality???
        // (theoretically spacing should be multiplied by 1 column less)
        // The panel is one spacing wider than its visible card, so subtracting `columns` spacings is the exact grid
        const availableWidth = root.width - (root.padding * 2) - (root.spacing * (root.columns))
        return Appearance.lok ? Math.floor(availableWidth / root.columns / 3) * 3 : availableWidth / root.columns
    }
    readonly property real baseCellHeight: Appearance.lok ? 57 : 56
    readonly property real gridOffsetX: Appearance.lok
        ? Math.round((contentItem.width - (root.baseCellWidth * root.columns + root.spacing * (root.columns - 1))) / 2 * Appearance.dpr) / Appearance.dpr
        : 0

    // Toggles
    readonly property list<string> availableToggleTypes: ["network", "bluetooth", "camera", "idleInhibitor", "easyEffects", "nightLight", "darkMode", "mihomo", "tailscale", "sshLan", "windowGaps", "batteryLimit", "gameMode", "screenSnip", "colorPicker", "onScreenKeyboard", "mic", "audio", "notifications", "powerProfile","musicRecognition", "antiFlashbang"]
    readonly property int columns: Config.options.sidebar.quickToggles.android.columns
    readonly property list<var> toggles: Config.ready ? Config.options.sidebar.quickToggles.android.toggles : []
    readonly property list<var> toggleRows: toggleRowsForList(toggles)
    readonly property list<var> unusedToggles: {
        const types = availableToggleTypes.filter(type => !toggles.some(toggle => (toggle && toggle.type === type)))
        return types.map(type => { return { type: type, size: 1 } })
    }
    readonly property list<var> unusedToggleRows: toggleRowsForList(unusedToggles)

    function sameRowTypes(a, b) {
        if (!a || !b || a.length !== b.length) return false;
        for (let i = 0; i < a.length; i++) {
            if (!a[i] || !b[i] || a[i].type !== b[i].type) return false;
        }
        return true;
    }

    function toggleRowsForList(togglesList) {
        var rows = [];
        var row = [];
        var totalSize = 0; // Total cols taken in current row
        for (var i = 0; i < togglesList.length; i++) {
            if (!togglesList[i]) continue;
            if (totalSize + togglesList[i].size > columns) {
                rows.push(row);
                row = [];
                totalSize = 0;
            }
            row.push(togglesList[i]);
            totalSize += togglesList[i].size;
        }
        if (row.length > 0) {
            rows.push(row);
        }
        return rows;
    }

    Flickable {
        id: flickable
        anchors {
            fill: parent
            margins: root.padding
            topMargin: root.verticalPadding
            bottomMargin: root.verticalPadding
        }
        clip: true
        contentWidth: width
        contentHeight: root.editMode ? contentItem.implicitHeight : usedRows.implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        onInteractiveChanged: if (!interactive) contentY = 0

        Column {
            id: contentItem
            width: flickable.width
            spacing: 12

            Column {
                id: usedRows
                spacing: root.spacing
                // lok: centre the grid; offset in whole device pixels
                x: root.gridOffsetX

            Repeater {
                id: usedRowsRepeater
                model: ScriptModel {
                    values: Array(root.toggleRows.length)
                }
                delegate: ButtonGroup {
                    id: toggleRow
                    required property int index
                    readonly property var rowEntries: root.toggleRows[index] ?? []
                    property var stableRowItems: []
                    spacing: root.spacing

                    function syncRowItems() {
                        if (!root.sameRowTypes(rowEntries, stableRowItems)) {
                            stableRowItems = rowEntries.map(item => ({ type: item.type, size: item.size }));
                        }
                    }
                    onRowEntriesChanged: syncRowItems()
                    Component.onCompleted: syncRowItems()

                    Repeater {
                        model: toggleRow.stableRowItems
                        delegate: AndroidToggleDelegateChooser {
                            rowEntries: toggleRow.rowEntries
                            editMode: root.editMode
                            baseCellWidth: root.baseCellWidth
                            baseCellHeight: root.baseCellHeight
                            spacing: root.spacing
                            onOpenAudioOutputDialog: root.openAudioOutputDialog()
                            onOpenAudioInputDialog: root.openAudioInputDialog()
                            onOpenBluetoothDialog: root.openBluetoothDialog()
                            onOpenNightLightDialog: root.openNightLightDialog()
                            onOpenWifiDialog: root.openWifiDialog()
                            onOpenTailscaleDialog: root.openTailscaleDialog()
                            onOpenMihomoDialog: root.openMihomoDialog()
                            onOpenSshLanDialog: root.openSshLanDialog()
                            onOpenWindowGapsDialog: root.openWindowGapsDialog()
                            onOpenCoffeeDialog: root.openCoffeeDialog()
                            onOpenSongRecDialog: root.openSongRecDialog()
                        }
                    }
                }
            }
        }

        FadeLoader {
            shown: root.editMode
            anchors {
                left: parent.left
                right: parent.right
                leftMargin: root.baseCellHeight / 2
                rightMargin: root.baseCellHeight / 2
            }
            sourceComponent: Rectangle {
                implicitHeight: 1
                color: Appearance.colors.colOutlineVariant
            }
        }

        FadeLoader {
            shown: root.editMode
            x: root.gridOffsetX
            sourceComponent: Column {
                id: unusedRows
                spacing: root.spacing

                Repeater {
                    model: ScriptModel {
                        values: Array(root.unusedToggleRows.length)
                    }
                    delegate: ButtonGroup {
                        id: unusedToggleRow
                        required property int index
                        readonly property var rowEntries: root.unusedToggleRows[index] ?? []
                        property var stableRowItems: []
                        spacing: root.spacing

                        function syncRowItems() {
                            if (!root.sameRowTypes(rowEntries, stableRowItems)) {
                                stableRowItems = rowEntries.map(item => ({ type: item.type, size: item.size }));
                            }
                        }
                        onRowEntriesChanged: syncRowItems()
                        Component.onCompleted: syncRowItems()

                        Repeater {
                            model: unusedToggleRow.stableRowItems
                            delegate: AndroidToggleDelegateChooser {
                                rowEntries: unusedToggleRow.rowEntries
                                editMode: root.editMode
                                baseCellWidth: root.baseCellWidth
                                baseCellHeight: root.baseCellHeight
                                spacing: root.spacing
                            }
                        }
                    }
                }
            }
        }
    }
    }

    ScrollEdgeFade {
        target: flickable
        color: Appearance.lok ? Appearance.colors.colLayer2 : Appearance.colors.colLayer1
    }
}
