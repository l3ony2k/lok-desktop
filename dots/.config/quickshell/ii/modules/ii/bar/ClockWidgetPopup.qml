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

LazyLoader {
    id: root

    property Item hoverTarget
    property bool hoverEnabled: true
    property bool pinned: false
    property int monthShift: 0
    signal dismissRequested()

    active: pinned || (hoverEnabled && hoverTarget && hoverTarget.containsMouse)

    readonly property var viewingDate: {
        const now = DateTime.clock.date;
        if (monthShift === 0) return now;
        const targetMonth = now.getMonth() + monthShift;
        const targetYear = now.getFullYear() + Math.floor(targetMonth / 12);
        const normalizedMonth = ((targetMonth % 12) + 12) % 12;
        return new Date(targetYear, normalizedMonth, 1);
    }
    readonly property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0)

    onActiveChanged: {
        if (!active) monthShift = 0;
    }

    Connections {
        target: GlobalStates
        enabled: root.pinned
        function onOverviewOpenChanged() { if (GlobalStates.overviewOpen) root.dismissRequested(); }
        function onSidebarRightOpenChanged() { if (GlobalStates.sidebarRightOpen) root.dismissRequested(); }
        function onSidebarLeftOpenChanged() { if (GlobalStates.sidebarLeftOpen) root.dismissRequested(); }
        function onSessionOpenChanged() { if (GlobalStates.sessionOpen) root.dismissRequested(); }
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) root.dismissRequested(); }
    }

    component: PanelWindow {
        id: popupWindow
        screen: root.hoverTarget?.QsWindow?.window?.screen ?? null
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0

        WlrLayershell.namespace: "quickshell:overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // In hover mode, empty input region passes all pointer events through to the bar/desktop.
        // In pinned mode, full-screen backdrop catches outside clicks without HyprlandFocusGrab races.
        mask: Region {
            item: root.pinned ? backdropMouseArea : null
        }

        function focusCalendar() {
            if (root.pinned) {
                calendarRoot.forceActiveFocus();
                focusSettleTimer.restart();
            }
        }
        Timer {
            id: focusSettleTimer
            interval: 25
            repeat: false
            onTriggered: if (root.pinned) calendarRoot.forceActiveFocus()
        }
        Component.onCompleted: focusCalendar()
        onVisibleChanged: if (visible) focusCalendar()
        Connections {
            target: root
            function onPinnedChanged() {
                popupWindow.focusCalendar();
            }
        }

        MouseArea {
            id: backdropMouseArea
            anchors.fill: parent
            enabled: root.pinned
            acceptedButtons: Qt.AllButtons
            onPressed: root.dismissRequested()
        }

        StyledRectangularShadow {
            target: popupBackground
        }

        Rectangle {
            id: popupBackground
            readonly property real margin: 10
            readonly property real gap: Appearance.lok ? Appearance.sizes.popupGap : Appearance.sizes.elevationMargin

            implicitWidth: calendarRoot.implicitWidth + margin * 2
            implicitHeight: calendarRoot.implicitHeight + margin * 2
            width: implicitWidth
            height: implicitHeight

            x: {
                if (Config.options.bar.vertical) {
                    return Config.options.bar.bottom
                        ? (popupWindow.width - Appearance.sizes.verticalBarWidth - gap - width)
                        : (Appearance.sizes.verticalBarWidth + gap);
                }
                const target = root.hoverTarget;
                const mappedX = target?.QsWindow?.mapFromItem(
                    target,
                    (Appearance.lok && target.childrenRect.width > 0)
                        ? target.childrenRect.x + (target.childrenRect.width - width) / 2
                        : (target.width - width) / 2,
                    0
                ).x ?? ((popupWindow.width - width) / 2);
                return Math.round(Math.max(gap, Math.min(mappedX, popupWindow.width - gap - width)));
            }

            y: {
                if (!Config.options.bar.vertical) {
                    return Config.options.bar.bottom
                        ? (popupWindow.height - Appearance.sizes.barHeight - gap - height)
                        : (Appearance.sizes.barHeight + gap);
                }
                const target = root.hoverTarget;
                const mappedY = target?.QsWindow?.mapFromItem(
                    target,
                    0,
                    (target.height - height) / 2
                ).y ?? ((popupWindow.height - height) / 2);
                return Math.round(Math.max(gap, Math.min(mappedY, popupWindow.height - gap - height)));
            }

            color: Appearance.lok ? Appearance.colors.colLokDialog : Appearance.m3colors.m3surfaceContainer
            radius: Appearance.rounding.small
            border.width: Appearance.lok ? 0 : 1
            LokFrame { visible: Appearance.lok; z: 99; color: parent?.border?.color ?? Appearance.colors.colLokFrame }
            border.color: Appearance.lok ? Appearance.colors.colLokFrame : Appearance.colors.colLayer0Border

            // Absorb clicks and wheel events inside the popup card so they never dismiss or leak
            MouseArea {
                anchors.fill: parent
                enabled: root.pinned
                hoverEnabled: true
                acceptedButtons: Qt.AllButtons
                onWheel: event => {
                    event.accepted = true;
                    if (event.angleDelta.y > 0) root.monthShift--;
                    else if (event.angleDelta.y < 0) root.monthShift++;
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
    }
}
