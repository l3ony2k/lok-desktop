import qs
import qs.modules.common
import qs.modules.common.widgets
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
                if (TouchpadGlide.swallow(event)) return; // momentum
                event.accepted = true;
                if (event.angleDelta.y > 0) root.monthShift--;
                else if (event.angleDelta.y < 0) root.monthShift++;
            }
        }

        // Compact on purpose: days are not clickable, so they need no button-sized cells.
        // Always six weeks, so the height does not change from month to month.
        ColumnLayout {
            id: calendarColumn
            anchors.centerIn: parent
            spacing: 4

            StyledPopupHeaderRow {
                icon: root.monthShift === 0 ? "calendar_month" : "undo"
                label: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")

                MouseArea { // title: back to the current month
                    anchors { left: parent.left; right: monthButtons.left; top: parent.top }
                    height: monthButtons.height
                    enabled: root.monthShift !== 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.monthShift = 0;
                        calendarRoot.forceActiveFocus();
                    }
                }
                Row {
                    id: monthButtons
                    anchors { right: parent.right; rightMargin: -4 }
                    MonthButton { symbol: "chevron_left"; step: -1 }
                    MonthButton { symbol: "chevron_right"; step: 1 }
                }
            }

            Grid {
                Layout.alignment: Qt.AlignHCenter
                columns: 7
                spacing: 2

                Repeater {
                    model: CalendarLayout.weekDays
                    DayCell {
                        required property var modelData
                        text: Translation.tr(modelData.day)
                        color: Appearance.colors.colSubtext
                    }
                }
                Repeater {
                    model: 42
                    DayCell {
                        required property int index
                        readonly property var cell: root.calendarLayout[Math.floor(index / 7)][index % 7]
                        text: cell.day
                        today: cell.today === 1
                        opacity: cell.today === -1 ? 0.35 : 1 // days of the neighbouring months
                    }
                }
            }
        }
    }

    component DayCell: StyledText {
        property bool today: false
        width: 30
        height: 24
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Appearance.font.pixelSize.smallie
        color: today ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
        Rectangle {
            z: -1
            visible: parent.today
            anchors.fill: parent
            radius: Appearance.rounding.small
            color: Appearance.colors.colPrimary
            LokFrame { visible: Appearance.lok; color: Appearance.colors.colSelectedEdge }
        }
    }

    component MonthButton: RippleButton {
        id: monthButton
        property string symbol
        property int step
        implicitWidth: 24
        implicitHeight: 22
        buttonRadius: Appearance.rounding.small
        colBackground: "transparent"
        colBackgroundHover: Appearance.lok ? Appearance.colors.colLayer3 : Appearance.colors.colLayer2Hover
        downAction: () => {
            root.monthShift += monthButton.step;
            calendarRoot.forceActiveFocus();
        }
        contentItem: MaterialSymbol {
            text: monthButton.symbol
            iconSize: Appearance.font.pixelSize.large
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Appearance.colors.colOnLayer1
        }
    }
}
