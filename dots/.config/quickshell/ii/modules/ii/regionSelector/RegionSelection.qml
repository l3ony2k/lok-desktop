pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.utils
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: root
    visible: false
    color: "transparent"
    WlrLayershell.namespace: "quickshell:regionSelector"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    // Modes
    // TODO: Ask: sidebar AI
    enum SnipAction { Copy, Edit, CharRecognition, Record, RecordWithSound } 
    enum Phase { Select, Post }
    property var action: RegionSelection.SnipAction.Copy
    property var phase: RegionSelection.Phase.Select
    signal dismiss()

    // Styles
    property string screenshotDir: Directories.screenshotTemp
    property color overlayColor: ColorUtils.transparentize("#000000", 0.4)
    property color brightText: Appearance.m3colors.darkmode ? Appearance.colors.colOnLayer0 : Appearance.colors.colLayer0
    property color brightSecondary: Appearance.m3colors.darkmode ? Appearance.colors.colSecondary : Appearance.colors.colOnSecondary
    property color brightTertiary: Appearance.m3colors.darkmode ? Appearance.colors.colTertiary : Qt.lighter(Appearance.colors.colPrimary)
    property color selectionBorderColor: ColorUtils.mix(brightText, brightSecondary, 0.5)
    property color selectionFillColor: "#33ffffff"
    property color windowBorderColor: brightSecondary
    property color windowFillColor: ColorUtils.transparentize(windowBorderColor, 0.85)
    property color imageBorderColor: brightTertiary
    property color imageFillColor: ColorUtils.transparentize(imageBorderColor, 0.85)
    property color onBorderColor: "#ff000000"
    property real targetRegionOpacity: Config.options.regionSelector.targetRegions.opacity
    property bool contentRegionOpacity: Config.options.regionSelector.targetRegions.contentRegionOpacity

    // Vars for indicators
    readonly property var windows: [...HyprlandData.windowList].sort((a, b) => {
        // Sort floating=true windows before others
        if (a.floating === b.floating) return 0;
        return a.floating ? -1 : 1;
    })
    readonly property var layers: HyprlandData.layers
    readonly property real falsePositivePreventionRatio: 0.5

    // Screen & interaction vars
    readonly property HyprlandMonitor hyprlandMonitor: Hyprland.monitorFor(screen)
    readonly property real monitorScale: hyprlandMonitor.scale
    readonly property real monitorOffsetX: hyprlandMonitor.x
    readonly property real monitorOffsetY: hyprlandMonitor.y
    property int activeWorkspaceId: hyprlandMonitor.activeWorkspace?.id ?? 0
    property string screenshotPath: `${root.screenshotDir}/image-${screen.name}`
    property real dragStartX: 0
    property real dragStartY: 0
    property real draggingX: 0
    property real draggingY: 0
    property real dragDiffX: 0
    property real dragDiffY: 0
    property bool draggedAway: (dragDiffX !== 0 || dragDiffY !== 0)
    property bool dragging: false
    property var mouseButton: null
    property bool screenshotReady: false
    property bool shiftHeld: false
    property real pointerX: 0
    property real pointerY: 0
    property bool pointerInitialized: false
    property var imageRegions: []

    function movePointerByPixels(dx, dy) {
        const scale = Math.max(0.1, root.monitorScale);
        if (!root.pointerInitialized) {
            root.pointerX = mouseArea.mouseX;
            root.pointerY = mouseArea.mouseY;
            root.pointerInitialized = true;
        }
        const maxPxX = Math.max(0, Math.round(root.width * scale) - 1);
        const maxPxY = Math.max(0, Math.round(root.height * scale) - 1);
        const nextPxX = Math.max(0, Math.min(maxPxX, Math.floor(root.pointerX * scale) + dx));
        const nextPxY = Math.max(0, Math.min(maxPxY, Math.floor(root.pointerY * scale) + dy));
        root.pointerX = (nextPxX + 0.5) / scale;
        root.pointerY = (nextPxY + 0.5) / scale;
        root.updateTargetedRegion(root.pointerX, root.pointerY);
        if (root.dragging) {
            root.draggingX = root.pointerX;
            root.draggingY = root.pointerY;
            root.dragDiffX = root.pointerX - root.dragStartX;
            root.dragDiffY = root.pointerY - root.dragStartY;
        }
    }
    readonly property list<var> windowRegions: RegionFunctions.filterWindowRegionsByLayers(
        root.windows.filter(w => w.workspace.id === root.activeWorkspaceId),
        root.layerRegions
    ).map(window => {
        return {
            at: [window.at[0] - root.monitorOffsetX, window.at[1] - root.monitorOffsetY],
            size: [window.size[0], window.size[1]],
            class: window.class,
            title: window.title,
        }
    })
    readonly property list<var> layerRegions: {
        const layersOfThisMonitor = root.layers[root.hyprlandMonitor.name]
        const topLayers = layersOfThisMonitor?.levels["2"]
        if (!topLayers) return [];
        const nonBarTopLayers = topLayers
            .filter(layer => !(layer.namespace.includes(":bar") || layer.namespace.includes(":verticalBar") || layer.namespace.includes(":dock")))
            .map(layer => {
            return {
                at: [layer.x, layer.y],
                size: [layer.w, layer.h],
                namespace: layer.namespace,
            }
        })
        const offsetAdjustedLayers = nonBarTopLayers.map(layer => {
            return {
                at: [layer.at[0] - root.monitorOffsetX, layer.at[1] - root.monitorOffsetY],
                size: layer.size,
                namespace: layer.namespace,
            }
        });
        return offsetAdjustedLayers;
    }

    // Config
    property bool enableWindowRegions: Config.options.regionSelector.targetRegions.windows
    property bool enableLayerRegions: Config.options.regionSelector.targetRegions.layers
    property bool enableContentRegions: Config.options.regionSelector.targetRegions.content

    // Target
    property real targetedRegionX: -1
    property real targetedRegionY: -1
    property real targetedRegionWidth: 0
    property real targetedRegionHeight: 0
    function targetedRegionValid() {
        return (root.targetedRegionX >= 0 && root.targetedRegionY >= 0)
    }
    function setRegionToTargeted() {
        const padding = Config.options.regionSelector.targetRegions.selectionPadding; // Make borders not cut off n stuff
        root.regionX = root.targetedRegionX - padding;
        root.regionY = root.targetedRegionY - padding;
        root.regionWidth = root.targetedRegionWidth + padding * 2;
        root.regionHeight = root.targetedRegionHeight + padding * 2;
    }

    function updateTargetedRegion(x, y) {
        // Image regions
        const clickedRegion = root.imageRegions.find(region => {
            return region.at[0] <= x && x <= region.at[0] + region.size[0] && region.at[1] <= y && y <= region.at[1] + region.size[1];
        });
        if (clickedRegion) {
            root.targetedRegionX = clickedRegion.at[0];
            root.targetedRegionY = clickedRegion.at[1];
            root.targetedRegionWidth = clickedRegion.size[0];
            root.targetedRegionHeight = clickedRegion.size[1];
            return;
        }

        // Layer regions
        const clickedLayer = root.layerRegions.find(region => {
            return region.at[0] <= x && x <= region.at[0] + region.size[0] && region.at[1] <= y && y <= region.at[1] + region.size[1];
        });
        if (clickedLayer) {
            root.targetedRegionX = clickedLayer.at[0];
            root.targetedRegionY = clickedLayer.at[1];
            root.targetedRegionWidth = clickedLayer.size[0];
            root.targetedRegionHeight = clickedLayer.size[1];
            return;
        }

        // Window regions
        const clickedWindow = root.windowRegions.find(region => {
            return region.at[0] <= x && x <= region.at[0] + region.size[0] && region.at[1] <= y && y <= region.at[1] + region.size[1];
        });
        if (clickedWindow) {
            root.targetedRegionX = clickedWindow.at[0];
            root.targetedRegionY = clickedWindow.at[1];
            root.targetedRegionWidth = clickedWindow.size[0];
            root.targetedRegionHeight = clickedWindow.size[1];
            return;
        }

        root.targetedRegionX = -1;
        root.targetedRegionY = -1;
        root.targetedRegionWidth = 0;
        root.targetedRegionHeight = 0;
    }

    property real regionWidth: Math.abs(draggingX - dragStartX)
    property real regionHeight: Math.abs(draggingY - dragStartY)
    property real regionX: Math.min(dragStartX, draggingX)
    property real regionY: Math.min(dragStartY, draggingY)

    // Screenshot stuff
    TempScreenshotProcess {
        id: screenshotProc
        running: true
        screen: root.screen
        screenshotDir: root.screenshotDir
        screenshotPath: root.screenshotPath
        onExited: (exitCode, exitStatus) => {
            root.screenshotReady = (exitCode === 0);
            if (root.enableContentRegions) imageDetectionProcess.running = true;
            root.preparationDone = !checkRecordingProc.running;
        }
    }
    property bool isRecording: root.action === RegionSelection.SnipAction.Record || root.action === RegionSelection.SnipAction.RecordWithSound
    property bool recordingShouldStop: false
    Process {
        id: checkRecordingProc
        running: isRecording
        command: ["pidof", "wf-recorder"]
        onExited: (exitCode, exitStatus) => {
            root.preparationDone = !screenshotProc.running
            root.recordingShouldStop = (exitCode === 0);
        }
    }
    property bool preparationDone: false
    onPreparationDoneChanged: {
        if (!preparationDone) return;
        if (root.isRecording && root.recordingShouldStop) {
            Quickshell.execDetached([Directories.recordScriptPath]);
            root.dismiss();
            return;
        }
        root.visible = true;
    }

    Process {
        id: imageDetectionProcess
        command: ["bash", "-c", `${Directories.scriptPath}/images/find-regions-venv.sh ` 
            + `--hyprctl ` 
            + `--image '${StringUtils.shellSingleQuoteEscape(root.screenshotPath)}' ` 
            + `--max-width ${Math.round(root.screen.width * root.falsePositivePreventionRatio)} ` 
            + `--max-height ${Math.round(root.screen.height * root.falsePositivePreventionRatio)} `]
        stdout: StdioCollector {
            id: imageDimensionCollector
            onStreamFinished: {
                imageRegions = RegionFunctions.filterImageRegions(
                    JSON.parse(imageDimensionCollector.text),
                    root.windowRegions
                );
            }
        }
    }

    function getScreenshotAction() {
        switch(root.action) {
            case RegionSelection.SnipAction.Copy:
                return ScreenshotAction.Action.Copy;
            case RegionSelection.SnipAction.Edit:
                return ScreenshotAction.Action.Edit;
            case RegionSelection.SnipAction.CharRecognition:
                return ScreenshotAction.Action.CharRecognition;
            case RegionSelection.SnipAction.Record:
                return ScreenshotAction.Action.Record;
            case RegionSelection.SnipAction.RecordWithSound:
                return ScreenshotAction.Action.RecordWithSound;
            default:
                console.warn("[Region Selector] Unknown snip action, skipping snip.");
                root.dismiss();
                return;
        }
    }

    // Execution after selection
    function snip() {
        // Validity check
        if (root.regionWidth <= 0 || root.regionHeight <= 0) {
            console.warn("[Region Selector] Invalid region size, skipping snip.");
            root.dismiss();
        }

        // Clamp region to screen bounds
        root.regionX = Math.max(0, Math.min(root.regionX, root.screen.width - root.regionWidth));
        root.regionY = Math.max(0, Math.min(root.regionY, root.screen.height - root.regionHeight));
        root.regionWidth = Math.max(0, Math.min(root.regionWidth, root.screen.width - root.regionX));
        root.regionHeight = Math.max(0, Math.min(root.regionHeight, root.screen.height - root.regionY));

        // Adjust action
        if (root.action === RegionSelection.SnipAction.Copy || root.action === RegionSelection.SnipAction.Edit) {
            root.action = root.mouseButton === Qt.RightButton ? RegionSelection.SnipAction.Edit : RegionSelection.SnipAction.Copy;
        }
        
        const screenshotDir = Config.options.screenSnip.savePath !== "" ? //
            Config.options.screenSnip.savePath : "";
        var screenshotAction = root.getScreenshotAction();
        const command = ScreenshotAction.getCommand(
            root.regionX * root.monitorScale, //
            root.regionY * root.monitorScale, //
            root.regionWidth * root.monitorScale,// 
            root.regionHeight * root.monitorScale, //
            root.screenshotPath, //
            screenshotAction, //
            screenshotDir
        )
        Quickshell.execDetached(command);
        if (root.action == RegionSelection.SnipAction.Record || root.action == RegionSelection.SnipAction.RecordWithSound) {
            root.phase = RegionSelection.Phase.Post
        } else {
            root.dismiss();
        }
    }

    // Only clickable in Selection phase
    mask: Region {
        item: switch(root.phase) {
            case RegionSelection.Phase.Select: return mouseArea;
            case RegionSelection.Phase.Post: return null;
        }
    }

    // The frozen background is copied from the live screen after this window maps. Anything drawn before
    // that copy arrives ends up in it (the loupe did, at 0,0), so the UI waits for it.
    property bool uiReady: frozenScreen.hasContent || frozenTimeout.expired
    Timer { // never leave the selector invisible if the copy fails
        id: frozenTimeout
        property bool expired: false
        interval: 500
        running: root.visible
        onTriggered: expired = true
    }

    ScreencopyView { // For freezing
        id: frozenScreen
        anchors.fill: parent
        live: false
        captureSource: root.screen
        visible: root.phase === RegionSelection.Phase.Select

        focus: root.visible
        Keys.onPressed: (event) => {
            root.shiftHeld = (event.modifiers & Qt.ShiftModifier) !== 0 || event.key === Qt.Key_Shift;
            if (event.key === Qt.Key_Escape) {
                root.dismiss();
            } else if (!Appearance.lok || root.phase !== RegionSelection.Phase.Select) {
                return; // lok only: colour pick (C) and 1 px nudging (arrows)
            } else if (event.key === Qt.Key_C) {
                lokLoupe.item?.pickColor();
            } else if (event.key === Qt.Key_Left) {
                root.movePointerByPixels(-1, 0);
            } else if (event.key === Qt.Key_Right) {
                root.movePointerByPixels(1, 0);
            } else if (event.key === Qt.Key_Up) {
                root.movePointerByPixels(0, -1);
            } else if (event.key === Qt.Key_Down) {
                root.movePointerByPixels(0, 1);
            }
        }
        Keys.onReleased: (event) => {
            if (event.key === Qt.Key_Shift) {
                root.shiftHeld = false;
            } else {
                root.shiftHeld = (event.modifiers & Qt.ShiftModifier) !== 0;
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        opacity: root.uiReady ? 1 : 0 // not `visible`: it must keep receiving the pointer
        // lok draws its own pixel-snapped crosshair while selecting
        cursorShape: (Appearance.lok && root.phase === RegionSelection.Phase.Select) ? Qt.BlankCursor : Qt.CrossCursor
        acceptedButtons: Appearance.lok ? (Qt.LeftButton | Qt.RightButton | Qt.MiddleButton) : (Qt.LeftButton | Qt.RightButton)
        hoverEnabled: true

        onEntered: {
            if (mouseX === 0 && mouseY === 0) return; // no real position yet
            root.pointerX = mouseX;
            root.pointerY = mouseY;
            root.pointerInitialized = true;
        }

        // Controls
        onPressed: (mouse) => {
            root.shiftHeld = (mouse.modifiers & Qt.ShiftModifier) !== 0;
            if (!root.pointerInitialized) {
                root.pointerX = mouse.x;
                root.pointerY = mouse.y;
                root.pointerInitialized = true;
            }
            if (mouse.button === Qt.MiddleButton) {
                lokLoupe.item?.pickColor();
                return;
            }
            root.dragStartX = root.pointerX;
            root.dragStartY = root.pointerY;
            root.draggingX = root.pointerX;
            root.draggingY = root.pointerY;
            root.dragging = true;
            root.mouseButton = mouse.button;
        }
        onReleased: (mouse) => {
            if (mouse.button === Qt.MiddleButton) return;
            // Detect if it was a click -> Try to select targeted region
            if (root.draggingX === root.dragStartX && root.draggingY === root.dragStartY) {
                if (root.targetedRegionValid()) {
                    root.setRegionToTargeted();
                }
            }
            root.snip();
        }
        onPositionChanged: (mouse) => {
            root.shiftHeld = (mouse.modifiers & Qt.ShiftModifier) !== 0;
            root.pointerX = mouse.x;
            root.pointerY = mouse.y;
            root.pointerInitialized = true;
            root.updateTargetedRegion(mouse.x, mouse.y);
            if (!root.dragging) return;
            root.draggingX = mouse.x;
            root.draggingY = mouse.y;
            root.dragDiffX = mouse.x - root.dragStartX;
            root.dragDiffY = mouse.y - root.dragStartY;
        }
        onWheel: (wheel) => { // lok: loupe zoom
            if (TouchpadGlide.swallow(wheel)) return; // momentum
            const loupe = lokLoupe.item;
            if (!loupe) { wheel.accepted = false; return; }
            if (wheel.angleDelta.y > 0) {
                loupe.zoomScale = Math.min(24, loupe.zoomScale + 2);
            } else if (wheel.angleDelta.y < 0) {
                loupe.zoomScale = Math.max(4, loupe.zoomScale - 2);
            }
        }

        Loader {
            z: 2
            anchors.fill: parent
            sourceComponent: RectCornersSelectionDetails {
                regionX: root.regionX
                regionY: root.regionY
                regionWidth: root.regionWidth
                regionHeight: root.regionHeight
                mouseX: root.pointerX
                mouseY: root.pointerY
                color: root.selectionBorderColor
                overlayColor: root.overlayColor
                breathingBorderOnly: root.phase === RegionSelection.Phase.Post
            }
        }

        // lok: 1-device-px crosshair at the sampled pixel (replaces the system cursor while selecting).
        // Fixed black/white: it sits over arbitrary screen content.
        Item {
            id: customCrosshair
            z: 9998
            visible: Appearance.lok && root.phase === RegionSelection.Phase.Select && mouseArea.containsMouse && root.pointerInitialized
            readonly property real px: 1.0 / root.monitorScale
            x: Math.floor(root.pointerX * root.monitorScale) / root.monitorScale
            y: Math.floor(root.pointerY * root.monitorScale) / root.monitorScale

            Rectangle { x: -11 * customCrosshair.px; y: -customCrosshair.px; width: 23 * customCrosshair.px; height: 3 * customCrosshair.px; color: "#b3000000" }
            Rectangle { x: -customCrosshair.px; y: -11 * customCrosshair.px; width: 3 * customCrosshair.px; height: 23 * customCrosshair.px; color: "#b3000000" }
            Rectangle { x: -10 * customCrosshair.px; y: 0; width: 21 * customCrosshair.px; height: customCrosshair.px; color: "#ffffff" }
            Rectangle { x: 0; y: -10 * customCrosshair.px; width: customCrosshair.px; height: 21 * customCrosshair.px; color: "#ffffff" }
        }

        // lok: magnifier loupe + colour pick, bottom-right of the crosshair (flips at screen edges)
        Loader {
            id: lokLoupe
            z: 9999
            active: Appearance.lok
            visible: root.phase === RegionSelection.Phase.Select && !root.dragging && mouseArea.containsMouse && root.pointerInitialized
            readonly property real offset: 15 // 20 device px at 1.333
            function snap(v) { return Math.round(v * root.monitorScale) / root.monitorScale; }
            x: snap((root.pointerX + offset + width > root.width)
                ? Math.max(0, root.pointerX - offset - width)
                : root.pointerX + offset)
            y: snap((root.pointerY + offset + height > root.height)
                ? Math.max(0, root.pointerY - offset - height)
                : root.pointerY + offset)
            sourceComponent: LokColorLoupe {
                action: root.action
                screenshotPath: root.screenshotPath
                screenshotReady: root.screenshotReady
                mouseX: root.pointerX
                mouseY: root.pointerY
                monitorScale: root.monitorScale
                screenWidth: root.width
                screenHeight: root.height
                shiftHeld: root.shiftHeld
                onColorPicked: (colorText) => {
                    Quickshell.clipboardText = colorText;
                    root.dismiss();
                }
            }
        }

        // The thing to the bottom-right with an icon
        CursorGuide {
            z: 9999
            visible: root.phase === RegionSelection.Phase.Select && !Appearance.lok
            x: root.dragging ? root.regionX + root.regionWidth : mouseArea.mouseX
            y: root.dragging ? root.regionY + root.regionHeight : mouseArea.mouseY
            action: root.action
        }

        // Window regions
        Repeater {
            model: ScriptModel {
                values: {
                    if (root.phase === RegionSelection.Phase.Select && root.enableWindowRegions) {
                        return root.windowRegions
                    } else {
                        return []
                    }
                }
            }
            delegate: TargetRegion {
                z: 2
                required property var modelData
                clientDimensions: modelData
                showIcon: true
                targeted: !root.draggedAway && //
                    (root.targetedRegionX === modelData.at[0]  //
                    && root.targetedRegionY === modelData.at[1] //
                    && root.targetedRegionWidth === modelData.size[0] //
                    && root.targetedRegionHeight === modelData.size[1])

                opacity: root.draggedAway ? 0 : root.targetRegionOpacity
                borderColor: root.windowBorderColor
                fillColor: targeted ? root.windowFillColor : "transparent"
                text: `${modelData.class}`
                radius: Appearance.rounding.windowRounding
            }
        }

        // Layer regions
        Repeater {
            model: ScriptModel {
                values: {
                    if (root.phase === RegionSelection.Phase.Select && root.enableLayerRegions) {
                        return root.layerRegions
                    } else {
                        return []
                    }
                }
            }
            delegate: TargetRegion {
                z: 3
                required property var modelData
                clientDimensions: modelData
                targeted: !root.draggedAway &&
                    (root.targetedRegionX === modelData.at[0] 
                    && root.targetedRegionY === modelData.at[1]
                    && root.targetedRegionWidth === modelData.size[0]
                    && root.targetedRegionHeight === modelData.size[1])

                opacity: root.draggedAway ? 0 : root.targetRegionOpacity
                borderColor: root.windowBorderColor
                fillColor: targeted ? root.windowFillColor : "transparent"
                text: `${modelData.namespace}`
                radius: Appearance.rounding.windowRounding
            }
        }

        // Content regions
        Repeater {
            model: ScriptModel {
                values: {
                    if (root.phase === RegionSelection.Phase.Select && root.enableContentRegions) {
                        return root.imageRegions
                    } else {
                        return []
                    }
                }
            }
            delegate: TargetRegion {
                z: 4
                required property var modelData
                clientDimensions: modelData
                targeted: !root.draggedAway &&
                    (root.targetedRegionX === modelData.at[0] 
                    && root.targetedRegionY === modelData.at[1]
                    && root.targetedRegionWidth === modelData.size[0]
                    && root.targetedRegionHeight === modelData.size[1])

                opacity: root.draggedAway ? 0 : root.contentRegionOpacity
                borderColor: root.imageBorderColor
                fillColor: targeted ? root.imageFillColor : "transparent"
                text: Translation.tr("Content region")
            }
        }

        // Controls
        Row {
            id: regionSelectionControls
            z: 10
            visible: root.phase === RegionSelection.Phase.Select
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: -height
            }
            opacity: 0
            Connections {
                target: root
                function onVisibleChanged() {
                    if (!visible) return;
                    regionSelectionControls.anchors.bottomMargin = 8;
                    regionSelectionControls.opacity = 1;
                }
            }
            Behavior on opacity {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
            Behavior on anchors.bottomMargin {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }
            spacing: 6

            ToolbarPairedFab {
                anchors.verticalCenter: parent.verticalCenter
                iconText: "close"
                onClicked: root.dismiss();
                StyledToolTip {
                    text: Translation.tr("Close")
                }
            }
        }
        
    }
}
