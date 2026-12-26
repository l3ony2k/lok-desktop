import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight.calendar
import qs.services
import "../sidebarRight/calendar/calendar_layout.js" as CalendarLayout
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// The calendar under the bar clock. Hover shows it; a click pins it (keyboard, month switching).
// It is a StyledPopup like the other bar popups (2026-12-26): small window, content built once, same
// Hyprland animation. It used to be its own full-screen "quickshell:overlay" window, which Hyprland does
// not animate, and it built all 49 day buttons on every hover.
StyledPopup {
    id: root

    property bool hoverEnabled: true
    property bool pinned: false
    property int monthShift: 0
    signal dismissRequested()

    readonly property var viewingDate: {
        const now = DateTime.clock.date;
        if (monthShift === 0) return now;
        const targetMonth = now.getMonth() + monthShift;
        const targetYear = now.getFullYear() + Math.floor(targetMonth / 12);
        const normalizedMonth = ((targetMonth % 12) + 12) % 12;
        return new Date(targetYear, normalizedMonth, 1);
    }
    readonly property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0)

    active: pinned || (hoverEnabled && hoverTarget && hoverTarget.containsMouse)
    keyboardFocus: pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onActiveChanged: {
        if (!active) monthShift = 0;
        else focusCalendar();
    }
    onPinnedChanged: focusCalendar()

    function focusCalendar() {
        if (!pinned) return;
        calendarRoot.forceActiveFocus();
        focusSettleTimer.restart(); // again once the window has the keyboard
    }
    property Timer focusSettleTimer: Timer {
        interval: 25
        onTriggered: if (root.pinned) calendarRoot.forceActiveFocus()
    }

    property Connections dismissers: Connections {
        target: GlobalStates
        enabled: root.pinned
        function onOverviewOpenChanged() { if (GlobalStates.overviewOpen) root.dismissRequested(); }
        function onSidebarRightOpenChanged() { if (GlobalStates.sidebarRightOpen) root.dismissRequested(); }
        function onSidebarLeftOpenChanged() { if (GlobalStates.sidebarLeftOpen) root.dismissRequested(); }
        function onSessionOpenChanged() { if (GlobalStates.sessionOpen) root.dismissRequested(); }
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) root.dismissRequested(); }
    }

    // Pinned: a full-screen layer under the popup (which is on Overlay) and over the bar closes it on any outside click.
    property LazyLoader backdrop: LazyLoader {
        active: root.pinned
        component: PanelWindow {
            screen: root.hoverTarget?.QsWindow?.window?.screen ?? null
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:popupBackdrop"
            WlrLayershell.layer: WlrLayer.Top
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.dismissRequested()
            }
        }
    }

    FocusScope {
        id: calendarRoot
        anchors.centerIn: parent
        implicitWidth: calendarColumn.implicitWidth
        implicitHeight: calendarColumn.implicitHeight
        focus: true

        Keys.onPressed: event => {
            if (!root.pinned) return;
            const k = event.key;
            const t = event.text;
            const sc = event.nativeScanCode;
            if (k === Qt.Key_Escape) {
                root.dismissRequested();
                event.accepted = true;
            } else if (k === Qt.Key_Comma || k === Qt.Key_Minus || k === Qt.Key_PageUp
                       || t === "," || t === "，" || t === "-" || t === "－"
                       || sc === 59 || sc === 20) {
                root.monthShift--;
                event.accepted = true;
            } else if (k === Qt.Key_Period || k === Qt.Key_Equal || k === Qt.Key_PageDown
                       || t === "." || t === "。" || t === "=" || t === "＝"
                       || sc === 60 || sc === 21) {
                root.monthShift++;
                event.accepted = true;
            } else if (k === Qt.Key_0 || k === Qt.Key_Home || t === "0") {
                root.monthShift = 0;
                event.accepted = true;
            }
        }

        MouseArea { // absorb clicks inside the card; the wheel switches months
            anchors.fill: parent
            anchors.margins: -10
            enabled: root.pinned
            acceptedButtons: Qt.AllButtons
            onWheel: event => {
                event.accepted = true;
                if (event.angleDelta.y > 0) root.monthShift--;
                else if (event.angleDelta.y < 0) root.monthShift++;
            }
        }

        ColumnLayout {
            id: calendarColumn
            anchors.centerIn: parent
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                CalendarHeaderButton {
                    clip: true
                    buttonText: `${root.monthShift !== 0 ? "• " : ""}${root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")}`
                    tooltipText: (root.monthShift === 0) ? "" : Translation.tr("Jump to current month")
                    downAction: () => {
                        root.monthShift = 0;
                        calendarRoot.forceActiveFocus();
                    }
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                }
                CalendarHeaderButton {
                    forceCircle: true
                    downAction: () => {
                        root.monthShift--;
                        calendarRoot.forceActiveFocus();
                    }
                    contentItem: MaterialSymbol {
                        text: "chevron_left"
                        iconSize: Appearance.font.pixelSize.larger
                        horizontalAlignment: Text.AlignHCenter
                        color: Appearance.colors.colOnLayer1
                    }
                }
                CalendarHeaderButton {
                    forceCircle: true
                    downAction: () => {
                        root.monthShift++;
                        calendarRoot.forceActiveFocus();
                    }
                    contentItem: MaterialSymbol {
                        text: "chevron_right"
                        iconSize: Appearance.font.pixelSize.larger
                        horizontalAlignment: Text.AlignHCenter
                        color: Appearance.colors.colOnLayer1
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: false
                spacing: 5

                Repeater {
                    model: CalendarLayout.weekDays
                    delegate: CalendarDayButton {
                        required property var modelData
                        day: Translation.tr(modelData.day)
                        isToday: modelData.today
                        bold: true
                        enabled: false
                        opacity: Appearance.lok ? 1 : 0.4
                    }
                }
            }

            Repeater {
                model: 6
                delegate: RowLayout {
                    id: weekRow
                    required property int index
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillHeight: false
                    spacing: 5

                    Repeater {
                        model: 7
                        delegate: CalendarDayButton {
                            required property int index
                            readonly property var cell: root.calendarLayout[weekRow.index][index]
                            day: cell.day
                            isToday: cell.today
                        }
                    }
                }
            }
        }
    }
}
