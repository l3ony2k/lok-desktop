import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

DockButton {
    id: root
    property var appToplevel
    property var appListRoot
    property real iconSize: Config.options.dock.iconSize
    property real countDotWidth: Math.round(iconSize * 0.3)
    property real countDotHeight: Math.max(1, Math.round(1.5 * Screen.devicePixelRatio)) / Screen.devicePixelRatio // whole screen pixels, or it blurs
    property bool appIsActive: appToplevel.toplevels.find(t => (t.activated == true)) !== undefined

    property var desktopEntry: DesktopEntries.heuristicLookup(appToplevel.appId)
    implicitWidth: iconSize + Config.options.dock.padding * 2

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.desktopEntry = DesktopEntries.heuristicLookup(appToplevel.appId);
        }
    }

    Loader {
        anchors.fill: parent
        active: appToplevel.toplevels.length > 0
        sourceComponent: MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: {
                appListRoot.lastHoveredButton = root
                appListRoot.buttonHovered = true
            }
            onExited: {
                if (appListRoot.lastHoveredButton === root) {
                    appListRoot.buttonHovered = false
                }
            }
        }
    }

    PopupToolTip { // an open program shows its windows instead
        extraVisibleCondition: root.appToplevel?.toplevels.length === 0
        anchorEdges: root.appListRoot?.awayFromSide ?? Edges.Top
        text: root.desktopEntry?.name ?? root.appToplevel?.appId ?? ""
    }

    onClicked: TaskbarApps.click(appToplevel, root.desktopEntry)

    middleClickAction: () => {
        root.desktopEntry?.execute();
    }

    altAction: () => {
        appListRoot.openMenu(root);
    }

    contentItem: Loader {
        sourceComponent: Item {
            anchors.centerIn: parent

            Loader {
                id: iconImageLoader
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                sourceComponent: IconImage {
                    source: Quickshell.iconPath(AppSearch.guessIcon(appToplevel.appId), "image-missing")
                    implicitSize: root.iconSize
                }
            }

            Loader {
                active: Config.options.dock.monochromeIcons
                anchors.fill: iconImageLoader
                sourceComponent: Item {
                    Desaturate {
                        id: desaturatedIcon
                        visible: false // There's already color overlay
                        anchors.fill: parent
                        source: iconImageLoader
                        desaturation: 0.8
                    }
                    ColorOverlay {
                        anchors.fill: desaturatedIcon
                        source: desaturatedIcon
                        color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.9)
                    }
                }
            }

            RowLayout {
                spacing: 3
                anchors {
                    top: iconImageLoader.bottom
                    topMargin: 1
                    horizontalCenter: parent.horizontalCenter
                }
                Repeater {
                    model: Math.min(appToplevel?.toplevels.length ?? 0, 3)
                    delegate: Rectangle {
                        required property int index
                        readonly property var window: appToplevel?.toplevels[index]
                        opacity: TaskbarApps.isMinimized(window) ? 0.4 : 1
                        radius: Appearance.rounding.full
                        implicitWidth: appToplevel?.toplevels.length > 1 ? Math.round(root.countDotWidth * 0.6) : root.countDotWidth
                        implicitHeight: root.countDotHeight
                        color: (window?.activated || (index === 2 && appIsActive && !appToplevel?.toplevels.slice(0, 2).some(t => t.activated))) ? Appearance.colors.colAccent : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.4)
                    }
                }
            }
        }
    }
}
