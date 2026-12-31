pragma ComponentBehavior: Bound
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: root
    property real maxWindowPreviewHeight: 200
    property real maxWindowPreviewWidth: 300
    property real windowControlsHeight: Appearance.lok ? 24 : 30
    property real popupGap: 4 // between the visible dock and the preview, same as its menu
    property real buttonPadding: 5

    property Item lastHoveredButton: null
    property bool buttonHovered: false
    property bool requestDockShow: previewPopup.show || menu.visible

    function openMenu(button) {
        root.buttonHovered = false;
        previewPopup.show = false;
        menu.open(button.appToplevel, root.popupCenterXForButton(button));
    }

    DockMenu {
        id: menu
        anchor.window: root.QsWindow.window
    }

    Layout.fillHeight: true
    Layout.topMargin: Appearance.sizes.elevationMargin // the list is as high as the visible dock
    Layout.bottomMargin: Appearance.sizes.hyprlandGapsOut
    implicitWidth: listView.implicitWidth

    function popupCenterXForButton(button) {
        if (!button || !root.QsWindow)
            return 0;
        return root.QsWindow.mapFromItem(button, button.width / 2, 0).x;
    }

    StyledListView {
        id: listView
        spacing: 2
        orientation: ListView.Horizontal
        anchors {
            top: parent.top
            bottom: parent.bottom
        }
        implicitWidth: contentWidth

        Behavior on implicitWidth {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        model: ScriptModel {
            objectProp: "appId"
            values: TaskbarApps.apps
        }
        delegate: DockAppButton {
            required property var modelData
            appToplevel: modelData
            appListRoot: root

            height: ListView.view.height
            topInset: root.buttonPadding
            bottomInset: root.buttonPadding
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
                    previewPopup.cachedCenterX = root.popupCenterXForButton(root.lastHoveredButton);
            }
            function onButtonHoveredChanged() {
                if (root.buttonHovered && root.lastHoveredButton && root.QsWindow)
                    previewPopup.cachedCenterX = root.popupCenterXForButton(root.lastHoveredButton);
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
            gravity: Edges.Top | Edges.Right
            edges: Edges.Top | Edges.Left
            // The popup reaches into the dock by its shadow margin; the mask leaves the icons there clickable
            rect.y: Appearance.sizes.elevationMargin * 2 - root.popupGap
        }
        mask: Region { item: popupMouseArea }

        visible: popupBackground.opacity > 0
        color: "transparent"
        implicitWidth: root.QsWindow.window?.width ?? 1
        implicitHeight: popupMouseArea.implicitHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2

        MouseArea {
            id: popupMouseArea
            // Ends where the visible dock starts, so the pointer can cross the gap without closing the preview
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Appearance.sizes.elevationMargin - root.popupGap
            implicitWidth: popupBackground.implicitWidth
            implicitHeight: popupBackground.implicitHeight + root.popupGap
            hoverEnabled: true
            x: previewPopup.cachedCenterX - width / 2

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
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.popupGap
                anchors.horizontalCenter: parent.horizontalCenter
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
                                        live: true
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
