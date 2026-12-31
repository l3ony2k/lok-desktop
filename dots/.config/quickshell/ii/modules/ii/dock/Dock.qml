import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Scope { // Scope
    id: root
    readonly property bool pinned: Config.options?.dock.pinned ?? false
    readonly property int iconSize: Config.options?.dock.iconSize ?? 28
    readonly property int buttonSize: iconSize + (Config.options?.dock.padding ?? 4) * 2

    function togglePinned() {
        Config.options.dock.pinned = !Config.options.dock.pinned;
    }

    IpcHandler {
        target: "dock"
        function toggle(): void { root.togglePinned(); }
    }
    GlobalShortcut {
        name: "dockToggle"
        description: "Keeps the dock on screen, or lets it hide"
        onPressed: root.togglePinned()
    }

    Variants {
        // For each monitor
        model: Quickshell.screens

        PanelWindow {
            id: dockRoot
            // Window
            required property var modelData
            screen: modelData

            // Hyprland gives space at the edges in the order the windows appeared. When the bar is turned to the side
            // it would come after the dock and stop above it, so the dock steps out and comes back after the bar.
            property bool steppedOut: false
            visible: !steppedOut
            Connections {
                target: Config.options.bar
                function onVerticalChanged() { dockRoot.steppedOut = true; stepBackTimer.restart(); }
                function onBottomChanged() { dockRoot.steppedOut = true; stepBackTimer.restart(); }
            }
            Timer { id: stepBackTimer; interval: 400; onTriggered: dockRoot.steppedOut = false }

            // Not pinned: hidden only while a window is in its place. The bottom edge brings it out, and it shows
            // itself for a moment when a window is minimized. It also comes out with the overview (four fingers up).
            readonly property bool reveal: root.pinned || (GlobalStates.overviewOpen && (monitorData?.focused ?? true)) || !covered || touched || noticeTimer.running || dockApps.requestDockShow

            readonly property var monitorData: HyprlandData.monitors.find(m => m.name === dockRoot.modelData.name)
            readonly property var windowsHere: {
                const ids = [monitorData?.activeWorkspace?.id, monitorData?.specialWorkspace?.id];
                return HyprlandData.windowList.filter(w => ids.includes(w.workspace?.id) && w.mapped !== false && !w.hidden);
            }
            readonly property bool covered: {
                if (!monitorData) return true;
                const left = monitorData.x + (modelData.width - dockBackground.implicitWidth) / 2;
                const right = left + dockBackground.implicitWidth;
                const bottom = monitorData.y + modelData.height;
                const top = bottom - visibleHeight - WindowGaps.dockGap;
                return windowsHere.some(w => w.at[0] < right && w.at[0] + w.size[0] > left && w.at[1] < bottom && w.at[1] + w.size[1] > top);
            }
            // Hyprland does not say when a floating window was dragged
            Timer {
                running: !root.pinned && !dockRoot.covered && dockRoot.windowsHere.some(w => w.floating)
                interval: 1500
                repeat: true
                onTriggered: HyprlandData.updateWindowList()
            }

            // The pointer has to rest on the edge, so that passing to a screen below does not bring the dock out
            property bool touched: false
            readonly property bool screenBelow: Quickshell.screens.some(s => s !== modelData && s.y === modelData.y + modelData.height && s.x < modelData.x + modelData.width && s.x + s.width > modelData.x)
            readonly property real edgeHeight: Config.options.dock.hoverRegionHeight + (screenBelow ? 4 : 0)
            Timer {
                id: touchTimer
                interval: dockMouseArea.containsMouse ? 150 : 400
                onTriggered: dockRoot.touched = dockMouseArea.containsMouse
            }

            Timer {
                id: noticeTimer
                interval: 1800
            }
            property int minimizedCount: TaskbarApps.minimizedCount
            property int lastMinimizedCount: minimizedCount
            onMinimizedCountChanged: {
                if (minimizedCount > lastMinimizedCount && monitorData?.focused) noticeTimer.restart();
                lastMinimizedCount = minimizedCount;
            }

            anchors {
                bottom: true
                left: true
                right: true
            }

            exclusiveZone: !root.pinned ? 0
                : !WindowGaps.enabled ? visibleHeight + WindowGaps.dockGap
                : Math.max(0, visibleHeight + WindowGaps.dockGap * 2 - WindowGaps.outer) // Hyprland adds the window gap itself

            implicitWidth: dockBackground.implicitWidth
            WlrLayershell.namespace: "quickshell:dock"
            color: "transparent"

            readonly property real visibleHeight: WindowGaps.dockHeight
            implicitHeight: visibleHeight + Appearance.sizes.elevationMargin + WindowGaps.dockGap

            mask: Region {
                item: dockMouseArea
            }

            MouseArea {
                id: dockMouseArea
                height: parent.height
                anchors {
                    top: parent.top
                    topMargin: dockRoot.reveal ? 0 : dockRoot.implicitHeight - dockRoot.edgeHeight
                    horizontalCenter: parent.horizontalCenter
                }
                implicitWidth: Math.max(dockHoverRegion.implicitWidth + Appearance.sizes.elevationMargin * 2, dockRoot.reveal ? 0 : 480)
                hoverEnabled: true
                onContainsMouseChanged: touchTimer.restart()

                Behavior on anchors.topMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                Item {
                    id: dockHoverRegion
                    anchors.fill: parent
                    implicitWidth: dockBackground.implicitWidth

                    Item { // Wrapper for the dock background
                        id: dockBackground
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            horizontalCenter: parent.horizontalCenter
                        }

                        implicitWidth: dockRow.implicitWidth + dockRow.padding * 2
                        height: parent.height - Appearance.sizes.elevationMargin - WindowGaps.dockGap

                        StyledRectangularShadow {
                            target: dockVisualBackground
                        }
                        Rectangle { // The real rectangle that is visible
                            id: dockVisualBackground
                            property real margin: Appearance.sizes.elevationMargin
                            anchors.fill: parent
                            anchors.topMargin: Appearance.sizes.elevationMargin
                            anchors.bottomMargin: WindowGaps.dockGap
                            color: Appearance.colors.colLokBar ?? "transparent"
                            border.width: Appearance.lok ? 0 : 1 // lok: LokFrame below (border drops sides at 1.333 scale)
                            LokFrame { visible: Appearance.lok; z: 99; color: parent?.border?.color ?? Appearance.colors.colLokFrame }
                            border.color: Appearance.colors.colLokBarBorder
                            radius: Appearance.rounding.large
                        }

                        RowLayout {
                            id: dockRow
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 3
                            property real padding: 3

                            DockApps {
                                id: dockApps
                                buttonPadding: dockRow.padding
                            }
                        }
                    }
                }
            }
        }
    }
}
