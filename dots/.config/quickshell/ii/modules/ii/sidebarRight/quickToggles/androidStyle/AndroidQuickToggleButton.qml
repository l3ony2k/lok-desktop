import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.functions
import qs.modules.common.widgets

GroupButton {
    id: root
    
    // Info to be passed to by repeater
    required property var buttonData
    required property bool expandedSize
    required property real baseCellWidth
    required property real baseCellHeight
    required property real cellSpacing
    required property int cellSize

    // Signals
    signal openMenu()

    // The dialog opens under a resting pointer, which still counts as hovering: keep the tooltip off it
    property bool menuOpened: false
    onOpenMenu: menuOpened = true
    onHoveredChanged: if (!hovered) menuOpened = false

    // Declared in specific toggles
    property QuickToggleModel toggleModel
    property string name: toggleModel?.name ?? ""
    property string statusText: (toggleModel?.hasStatusText) ? (toggleModel?.statusText || (toggled ? Translation.tr("On") : Translation.tr("Off"))) : ""
    property string tooltipText: toggleModel?.tooltipText ?? ""
    property string buttonIcon: toggleModel?.icon ?? "close"
    property bool available: toggleModel?.available ?? true
    toggled: toggleModel?.toggled ?? false
    property var mainAction: toggleModel?.mainAction ?? null
    altAction: toggleModel?.hasMenu ? (() => root.openMenu()) : (toggleModel?.altAction ?? null)

    // Edit mode state
    property bool editMode: false

    // Sizing shenanigans
    baseWidth: root.baseCellWidth * cellSize + cellSpacing * (cellSize - 1)
    baseHeight: root.baseCellHeight
    enableImplicitWidthAnimation: !editMode && root.mouseArea.containsMouse
    enableImplicitHeightAnimation: !editMode && root.mouseArea.containsMouse
    Behavior on baseWidth {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    Behavior on baseHeight {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    opacity: 0
    Component.onCompleted: {
        opacity = 1
    }
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    enabled: available || editMode
    padding: 6
    horizontalPadding: padding
    verticalPadding: padding

    // Material: an expanded tile with a menu lights only its icon box. lok: it follows the small tiles
    // (whole tile filled + status strip when on, bare icon); the icon area still toggles, the text opens the menu.
    readonly property bool splitLook: !!altAction && expandedSize && !Appearance.lok
    readonly property bool lokWide: Appearance.lok && expandedSize

    // lok: inside a card a tile at rest is outlined, not filled; only "on" fills
    colBackground: Appearance.lok ? "transparent" : Appearance.colors.colLayer2
    lokOutline: true
    // lok: hover = one full step up the grey ramp (the generic layer-1 hover was ~1 % here)
    colBackgroundHover: Appearance.lok ? Appearance.colors.colLayer3 : Appearance.colors.colLayer1Hover
    lokStatusStrip: !splitLook
    colBackgroundToggled: splitLook ? Appearance.colors.colLayer2 : Appearance.colors.colPrimary
    colBackgroundToggledHover: splitLook ? Appearance.colors.colLayer2Hover : Appearance.colors.colPrimaryHover
    colBackgroundToggledActive: splitLook ? Appearance.colors.colLayer2Active : Appearance.colors.colPrimaryActive
    buttonRadius: Appearance.lok ? 0 : (toggled ? Appearance.rounding.large : height / 2)
    buttonRadiusPressed: Appearance.rounding.normal
    property color colText: (toggled && !splitLook && enabled) ? Appearance.colors.colOnPrimary : (Appearance.lok && root.hovered && enabled) ? Appearance.m3colors.m3onSurface : ColorUtils.transparentize(Appearance.lok ? Appearance.m3colors.m3onSurfaceVariant : Appearance.colors.colOnLayer2, enabled ? 0 : 0.7)
    property color colIcon: splitLook || (expandedSize && !Appearance.lok) ? ((root.toggled) ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer3) : colText

    onClicked: {
        if (root.expandedSize && root.altAction && !root.toggleModel?.mainOnText) root.altAction();
        else root.mainAction();
    }

    contentItem: RowLayout {
        id: contentItem
        spacing: root.lokWide ? 0 : 4
        anchors {
            centerIn: root.expandedSize ? undefined : parent
            fill: root.expandedSize ? parent : undefined
            leftMargin: root.lokWide ? 0 : root.horizontalPadding
            rightMargin: root.lokWide ? 5 : root.horizontalPadding
        }

        // Icon
        MouseArea {
            id: iconMouseArea
            hoverEnabled: true
            acceptedButtons: (root.expandedSize && root.altAction) ? Qt.LeftButton : Qt.NoButton
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            Layout.topMargin: root.lokWide ? 0 : root.verticalPadding
            Layout.bottomMargin: root.lokWide ? 0 : root.verticalPadding
            implicitHeight: iconBackground.implicitHeight
            implicitWidth: iconBackground.implicitWidth
            cursorShape: Appearance.clickCursor

            onClicked: root.mainAction()

            Rectangle {
                id: iconBackground
                anchors.fill: parent
                implicitWidth: root.lokWide ? 46 : height
                radius: Math.max(0, root.radius - root.verticalPadding)
                color: {
                    const baseColor = root.toggled ? Appearance.colors.colPrimary : Appearance.colors.colLayer3
                    const transparentizeAmount = root.splitLook ? 0 : 1
                    return ColorUtils.transparentize(baseColor, transparentizeAmount)
                }

                Behavior on radius {
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    fill: root.toggled ? 1 : 0
                    iconSize: root.expandedSize && !Appearance.lok ? 22 : 24
                    color: root.colIcon
                    text: root.buttonIcon
                }

                // State layer (lok: none, the hovered tile already changes as a whole)
                Loader {
                    anchors.fill: parent
                    active: root.splitLook
                    sourceComponent: Rectangle {
                        radius: iconBackground.radius
                        color: ColorUtils.transparentize(root.colIcon, iconMouseArea.containsPress ? 0.88 : iconMouseArea.containsMouse ? 0.95 : 1)
                        Behavior on color {
                            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                        }
                    }
                }
            }
        }

        // Text column for expanded size
        Loader {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            visible: root.expandedSize
            active: visible
            sourceComponent: Column {
                spacing: Appearance.lok ? 0 : -2

                StyledText {
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    font.weight: Appearance.lok ? 500 : 600
                    color: root.colText
                    elide: Text.ElideRight
                    text: root.name
                }

                StyledText {
                    visible: root.statusText
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font {
                        pixelSize: Appearance.lok ? 11 : Appearance.font.pixelSize.smaller
                        weight: Appearance.lok ? 400 : 100 // 100 renders as a faint hairline in the lok mono font
                    }
                    color: Appearance.lok ? ColorUtils.transparentize(root.colText, 0.3) : root.colText
                    elide: Text.ElideRight
                    text: root.statusText
                }
            }
        }
    }

    MouseArea { // Blocking MouseArea for edit interactions
        id: editModeInteraction
        visible: root.editMode
        anchors.fill: parent
        cursorShape: Appearance.clickCursor
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons

        function toggleEnabled() {
            const toggleList = Config.options.sidebar.quickToggles.android.toggles;
            const buttonType = root.buttonData.type;
            const next = [];
            let found = false;
            for (let i = 0; i < toggleList.length; i++) {
                const entry = toggleList[i];
                if (!entry) continue;
                if (entry.type === buttonType) {
                    found = true;
                } else {
                    next.push({ type: entry.type, size: entry.size });
                }
            }
            if (!found) {
                next.push({ type: buttonType, size: 1 });
            }
            Config.options.sidebar.quickToggles.android.toggles = next;
        }

        function toggleSize() {
            const toggleList = Config.options.sidebar.quickToggles.android.toggles;
            const buttonType = root.buttonData.type;
            let changed = false;
            const next = [];
            for (let i = 0; i < toggleList.length; i++) {
                const entry = toggleList[i];
                if (!entry) continue;
                if (entry.type === buttonType) {
                    changed = true;
                    next.push({ type: entry.type, size: 3 - entry.size });
                } else {
                    next.push({ type: entry.type, size: entry.size });
                }
            }
            if (changed) {
                Config.options.sidebar.quickToggles.android.toggles = next;
            }
        }

        function movePositionBy(offset) {
            const toggleList = Config.options.sidebar.quickToggles.android.toggles;
            const buttonType = root.buttonData.type;
            const next = [];
            let index = -1;
            for (let i = 0; i < toggleList.length; i++) {
                const entry = toggleList[i];
                if (!entry) continue;
                if (entry.type === buttonType && index < 0) index = next.length;
                next.push({ type: entry.type, size: entry.size });
            }
            if (index < 0) return;
            const targetIndex = index + offset;
            if (targetIndex < 0 || targetIndex >= next.length) return;
            const temp = next[index];
            next[index] = next[targetIndex];
            next[targetIndex] = temp;
            Config.options.sidebar.quickToggles.android.toggles = next;
        }

        onReleased: (event) => {
            if (event.button === Qt.LeftButton)
                toggleEnabled();
        }
        onPressed: (event) => {
            if (event.button === Qt.RightButton) toggleSize();
        }
        onPressAndHold: (event) => { // Also toggle size
            toggleSize();
        }
        onWheel: (event) => {
            const n = TouchpadGlide.steps(event, 100);
            event.accepted = true;
            if (n < 0) { // Move to right
                movePositionBy(1);
            } else if (n > 0) { // Move to left
                movePositionBy(-1);
            }
        }
    }

    StyledToolTip {
        extraVisibleCondition: root.tooltipText !== "" && !root.menuOpened
        maximumWidth: 340 // the sidebar window clips anything wider than itself
        text: root.tooltipText
    }
}
