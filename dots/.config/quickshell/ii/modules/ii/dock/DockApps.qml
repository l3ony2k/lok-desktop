pragma ComponentBehavior: Bound
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: root
    property real maxWindowPreviewHeight: 200
    // Many windows of one program share the width of the screen
    readonly property real maxWindowPreviewWidth: Math.min(300, ((QsWindow.window?.screen?.width ?? 1600) - (vertical ? Appearance.sizes.verticalBarWidth : 0) - 24)
        / Math.max(1, lastHoveredButton?.appToplevel?.toplevels.length ?? 1))
    property real windowControlsHeight: Appearance.lok ? 24 : 30
    property real popupGap: 4 // between the visible dock and the preview, same as its menu
    property real buttonPadding: 5

    // Where the icons are: "bottom" in the dock, otherwise the side the bar is on. Menu and previews open away from it.
    property bool inBar: false
    readonly property string side: !inBar ? "bottom"
        : Config.options.bar.vertical ? (Config.options.bar.bottom ? "right" : "left") : (Config.options.bar.bottom ? "bottom" : "top")
    readonly property bool vertical: side === "left" || side === "right"
    // The visible edge of the dock or bar that faces the windows, in window coordinates
    readonly property real innerEdge: !inBar ? Appearance.sizes.elevationMargin
        : side === "top" ? Appearance.sizes.barHeight
        : side === "left" ? Appearance.sizes.verticalBarWidth
        : side === "bottom" ? (QsWindow.window?.height ?? 0) - Appearance.sizes.barHeight
        : (QsWindow.window?.width ?? 0) - Appearance.sizes.verticalBarWidth
    readonly property real iconSize: inBar && !vertical ? Math.min(Config.options.dock.iconSize, Appearance.sizes.baseBarHeight - 14)
        : inBar ? Math.min(Config.options.dock.iconSize, 24) : Config.options.dock.iconSize

    // In the bar there is only so much room: what does not fit becomes "+n", which opens the overview
    property real maxLength: 100000 // no limit (Infinity turns into 0 as an int)
    readonly property real slot: iconSize + Config.options.dock.padding * 2 + listView.spacing
    readonly property int room: Math.max(1, Math.floor(maxLength / slot))
    readonly property int hiddenCount: TaskbarApps.apps.length > room ? TaskbarApps.apps.length - (room - 1) : 0
    // Pinned programs that are not open give way first; the order stays
    readonly property var shownApps: {
        const apps = TaskbarApps.apps;
        if (hiddenCount === 0) return apps;
        const kept = [...apps.filter(a => a.toplevels.length > 0), ...apps.filter(a => a.toplevels.length === 0)].slice(0, room - 1);
        return apps.filter(a => kept.includes(a));
    }
    readonly property int awayFromSide: side === "bottom" ? Edges.Top : side === "top" ? Edges.Bottom : side === "left" ? Edges.Right : Edges.Left

    property Item lastHoveredButton: null
    property bool buttonHovered: false
    property bool requestDockShow: previewPopup.show || menu.visible

    function openMenu(button) {
        root.buttonHovered = false;
        previewPopup.show = false;
        menu.open(button.appToplevel, root.popupCenterForButton(button));
    }

    DockMenu {
        id: menu
        inBar: root.inBar
        side: root.side
        innerEdge: root.innerEdge
        anchor.window: root.QsWindow.window
    }

    Layout.fillHeight: true
    Layout.topMargin: inBar ? 0 : Appearance.sizes.elevationMargin // the list is as high as the visible dock
    Layout.bottomMargin: inBar ? 0 : WindowGaps.dockGap
    implicitWidth: vertical ? Appearance.sizes.baseVerticalBarWidth : listView.implicitWidth + (moreLoader.active ? slot : 0)
    implicitHeight: vertical ? listView.contentHeight + (moreLoader.active ? slot : 0) : 0

    function popupCenterForButton(button) { // along the dock or bar
        if (!button || !root.QsWindow)
            return 0;
        const centre = root.QsWindow.mapFromItem(button, button.width / 2, button.height / 2);
        return root.vertical ? centre.y : centre.x;
    }

    StyledListView {
        id: listView
        spacing: 2
        orientation: root.vertical ? ListView.Vertical : ListView.Horizontal
        interactive: !root.inBar
        height: root.vertical ? contentHeight : parent.height
        width: root.vertical ? parent.width : implicitWidth
        implicitWidth: contentWidth

        Behavior on implicitWidth {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        model: ScriptModel {
            objectProp: "appId"
            values: root.shownApps
        }
        delegate: DockAppButton {
            required property var modelData
            appToplevel: modelData
            appListRoot: root

            iconSize: root.iconSize
            height: root.vertical ? implicitWidth : ListView.view.height
            width: root.vertical ? ListView.view.width : implicitWidth
            topInset: root.vertical ? 0 : root.buttonPadding
            bottomInset: root.vertical ? 0 : root.buttonPadding
            leftInset: root.vertical ? 8 : 0
            rightInset: root.vertical ? 8 : 0
        }
    }

    Loader {
        id: moreLoader
        active: root.hiddenCount > 0
        x: root.vertical ? 0 : listView.width + listView.spacing
        y: root.vertical ? listView.height + listView.spacing : 0
        width: root.vertical ? root.width : root.slot
        height: root.vertical ? root.slot : root.height
        sourceComponent: MouseArea {
            hoverEnabled: true
            onClicked: GlobalStates.overviewOpen = true
            PopupToolTip {
                extraVisibleCondition: parent.containsMouse && !GlobalStates.overviewOpen
                anchorEdges: root.awayFromSide
                text: Translation.tr("More programs, open the overview")
            }
            StyledText {
                anchors.centerIn: parent
                text: "+" + root.hiddenCount
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: parent.containsMouse ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
            }
        }
    }

    PopupWindow {
        id: previewPopup
        property var appTopLevel: root.lastHoveredButton?.appToplevel

        property bool shouldShow: (popupMouseArea.containsMouse || root.buttonHovered) && appTopLevel && appTopLevel.toplevels && appTopLevel.toplevels.length > 0

        property bool show: false
        property real cachedCenterX: 0

        Connections {
            target: root
            function onLastHoveredButtonChanged() {
                if (root.lastHoveredButton && root.QsWindow)
                    previewPopup.cachedCenterX = root.popupCenterForButton(root.lastHoveredButton);
            }
            function onButtonHoveredChanged() {
                if (root.buttonHovered && root.lastHoveredButton && root.QsWindow)
                    previewPopup.cachedCenterX = root.popupCenterForButton(root.lastHoveredButton);
                updateTimer.restart();
            }
        }

        onShouldShowChanged: {
            updateTimer.restart();
        }

        Timer {
            id: updateTimer
            interval: 100
            onTriggered: {
                previewPopup.show = previewPopup.shouldShow && !menu.visible;
            }
        }

        anchor {
            window: root.QsWindow.window
            adjustment: PopupAdjustment.None
            gravity: (root.side === "bottom" ? Edges.Top : Edges.Bottom) | (root.side === "right" ? Edges.Left : Edges.Right)
            edges: Edges.Top | Edges.Left
            // The popup reaches into the dock or bar by its shadow margin; the mask leaves the icons there clickable
            rect.x: root.side === "left" ? root.innerEdge - previewPopup.overlap : root.side === "right" ? root.innerEdge + previewPopup.overlap : 0
            rect.y: root.side === "top" ? root.innerEdge - previewPopup.overlap : root.side === "bottom" ? root.innerEdge + previewPopup.overlap : 0
        }
        mask: Region { item: popupMouseArea }

        visible: popupBackground.opacity > 0
        color: "transparent"
        readonly property real overlap: Appearance.sizes.elevationMargin - root.popupGap
        implicitWidth: root.vertical ? popupMouseArea.implicitWidth + Appearance.sizes.elevationMargin * 2 : (root.QsWindow.window?.width ?? 1)
        implicitHeight: root.vertical ? (root.QsWindow.window?.height ?? 1)
            : popupMouseArea.implicitHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2

        MouseArea {
            id: popupMouseArea
            // Ends where the visible dock starts, so the pointer can cross the gap without closing the preview
            implicitWidth: popupBackground.implicitWidth + (root.vertical ? root.popupGap : 0)
            implicitHeight: popupBackground.implicitHeight + (root.vertical ? 0 : root.popupGap)
            hoverEnabled: true
            function along(size, total) { return Math.max(root.popupGap, Math.min(previewPopup.cachedCenterX - size / 2, total - size - root.popupGap)); }
            x: root.side === "left" ? previewPopup.overlap : root.side === "right" ? parent.width - width - previewPopup.overlap : along(width, parent.width)
            y: root.side === "top" ? previewPopup.overlap : root.side === "bottom" ? parent.height - height - previewPopup.overlap : along(height, parent.height)

            StyledRectangularShadow {
                target: popupBackground
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
            }

            Rectangle {
                id: popupBackground
                property real padding: Appearance.lok ? 0 : 5
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                clip: true
                color: Appearance.lok ? Appearance.colors.colLokMenu : Appearance.m3colors.m3surfaceContainer
                LokFrame { visible: Appearance.lok; z: 99 }
                radius: Appearance.rounding.normal
                x: root.side === "left" ? root.popupGap : 0
                y: root.side === "top" ? root.popupGap : 0
                implicitHeight: previewRowLayout.implicitHeight + padding * 2
                implicitWidth: previewRowLayout.implicitWidth + padding * 2
                Behavior on implicitWidth {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on implicitHeight {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                RowLayout {
                    id: previewRowLayout
                    anchors.centerIn: parent
                    spacing: Appearance.lok ? 0 : 5
                    Repeater {
                        model: ScriptModel {
                            values: previewPopup.appTopLevel?.toplevels ?? []
                        }
                        RippleButton { // One window: title row, picture right below it
                            id: windowButton
                            required property var modelData
                            required property int index
                            Layout.fillHeight: true
                            implicitWidth: Math.max(160, screencopyView.width)
                            implicitHeight: root.windowControlsHeight + screencopyView.height
                            horizontalPadding: 0
                            verticalPadding: 0
                            buttonRadius: Appearance.rounding.small
                            animateColor: !Appearance.lok
                            colBackgroundHover: Appearance.lok ? Appearance.colors.colLokMenuHover : Appearance.colors.colLayer1Hover
                            colRipple: Appearance.lok ? Appearance.colors.colLokDivider : Appearance.colors.colLayer1Active
                            middleClickAction: () => {
                                windowButton.modelData?.close();
                            }
                            onClicked: {
                                previewPopup.show = false;
                                root.buttonHovered = false;
                                TaskbarApps.show([windowButton.modelData]);
                            }
                            contentItem: Item {
                                StyledText {
                                    anchors {
                                        left: parent.left
                                        leftMargin: 8
                                        right: closeButton.left
                                        rightMargin: 4
                                        verticalCenter: closeButton.verticalCenter
                                    }
                                    font.pixelSize: Appearance.lok ? Appearance.font.pixelSize.smaller : Appearance.font.pixelSize.small
                                    text: windowButton.modelData?.title ?? ""
                                    elide: Text.ElideRight
                                    color: Appearance.m3colors.m3onSurface
                                }
                                RippleButton {
                                    id: closeButton
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    implicitWidth: root.windowControlsHeight
                                    implicitHeight: root.windowControlsHeight
                                    horizontalPadding: 0
                                    verticalPadding: 0
                                    buttonRadius: Appearance.rounding.full
                                    animateColor: !Appearance.lok
                                    colBackgroundHover: Appearance.colors.colPrimary
                                    onClicked: windowButton.modelData?.close()
                                    contentItem: MaterialSymbol {
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        text: "close"
                                        iconSize: 14
                                        color: closeButton.hovered ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
                                    }
                                }
                                Item {
                                    anchors.fill: parent
                                    anchors.topMargin: root.windowControlsHeight
                                    ScreencopyView {
                                        id: screencopyView
                                        anchors.centerIn: parent
                                        captureSource: windowButton.modelData
                                        live: false // a live copy costs a third of a CPU core even when nothing moves
                                        Timer {
                                            running: previewPopup.visible && screencopyView.hasContent // the first frame comes by itself
                                            interval: 200
                                            repeat: true
                                            onTriggered: screencopyView.captureFrame()
                                        }
                                        paintCursor: true
                                        constraintSize: Qt.size(root.maxWindowPreviewWidth, root.maxWindowPreviewHeight)
                                        layer.enabled: !Appearance.lok // lok: square, no mask (the texture blurred hairlines)
                                        clip: Appearance.lok // stands in for the mask's clipping
                                        layer.effect: OpacityMask {
                                            maskSource: Rectangle {
                                                width: screencopyView.width
                                                height: screencopyView.height
                                                radius: Appearance.rounding.small
                                            }
                                        }
                                    }
                                }
                                Rectangle { // lok: line between two windows
                                    visible: Appearance.lok && windowButton.index > 0
                                    width: Appearance.sizes.hairline
                                    height: parent.height
                                    color: Appearance.colors.colLokDivider
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
