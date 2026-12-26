import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower

Rectangle {
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)

    implicitWidth: contentItem.implicitWidth + root.horizontalPadding * 2
    implicitHeight: contentItem.implicitHeight + root.verticalPadding * 2
    radius: Appearance.rounding.normal
    // lok: a card, same as the left sidebar's (layer 2 + divider frame); the only filled container
    color: Appearance.lok ? Appearance.colors.colLayer2 : Appearance.colors.colLayer1
    LokFrame { visible: Appearance.lok; z: 99; color: Appearance.colors.colLokDivider }
    property real verticalPadding: 4
    property real horizontalPadding: 12

    Column {
        id: contentItem
        anchors {
            fill: parent
            leftMargin: root.horizontalPadding
            rightMargin: root.horizontalPadding
            topMargin: root.verticalPadding
            bottomMargin: root.verticalPadding
        }

        Loader {
            anchors {
                left: parent.left
                right: parent.right
            }
            visible: active
            active: Config.options.sidebar.quickSliders.showBrightness
            sourceComponent: QuickSlider {
                materialSymbol: "light_mode"
                value: root.brightnessMonitor?.brightness ?? 0
                onMoved: root.brightnessMonitor.setBrightness(value)
            }
        }

        Loader {
            anchors {
                left: parent.left
                right: parent.right
            }
            visible: active
            active: Config.options.sidebar.quickSliders.showVolume
            sourceComponent: QuickSlider {
                materialSymbol: muted ? "volume_off" : "volume_up"
                muted: Audio.sink?.audio?.muted ?? false
                value: Audio.sink?.audio?.volume ?? 0
                onMoved: {
                    Audio.sink.audio.volume = value
                    if (value > 0) Audio.sink.audio.muted = false // dragging means you want to hear it
                }
            }
        }

        Loader {
            anchors {
                left: parent.left
                right: parent.right
            }
            visible: active
            active: Config.options.sidebar.quickSliders.showMic
            sourceComponent: QuickSlider {
                materialSymbol: muted ? "mic_off" : "mic"
                muted: Audio.source?.audio?.muted ?? false
                value: Audio.source?.audio?.volume ?? 0
                onMoved: {
                    Audio.source.audio.volume = value
                    if (value > 0) Audio.source.audio.muted = false
                }
            }
        }
    }

    component QuickSlider: StyledSlider { 
        id: quickSlider
        required property string materialSymbol
        property string secondaryMaterialSymbol
        property bool muted: false // the level stays readable, but the fill and handle go dim
        highlightColor: muted ? ColorUtils.transparentize(Appearance.colors.colMeterFill, 0.7) : Appearance.colors.colMeterFill
        handleColor: muted ? Appearance.colors.colSubtext : Appearance.colors.colAccent
        configuration: StyledSlider.Configuration.M
        stopIndicatorValues: []
        dividerValues: secondaryMaterialSymbol.length > 0 ? [secondaryIcon.iconLocation] : []
        
        MaterialSymbol {
            id: icon
            // lok: one fixed spot for every slider; the icon only steps left of the handle while
            // the handle would cross it. Material keeps following the handle from 90 % up.
            readonly property real handleGap: quickSlider.width - (quickSlider.handle.x + quickSlider.handle.width) // free space right of the handle
            readonly property bool underHandle: handleGap > 6 && handleGap < 14 + width + 6
            property bool nearFull: Appearance.lok ? handleGap < 14 + width + 6 : quickSlider.value >= 0.9
            anchors {
                verticalCenter: quickSlider.verticalCenter
                right: nearFull && !Appearance.lok ? quickSlider.handle.right : quickSlider.right
                rightMargin: Appearance.lok ? (underHandle ? handleGap + 14 : 14) : nearFull ? 14 : 8
            }
            iconSize: 20
            color: quickSlider.muted && Appearance.lok ? Appearance.colors.colSubtext : nearFull && !quickSlider.muted ? (Appearance.lok ? Appearance.colors.colOnMeterFill : Appearance.colors.colOnPrimary) : Appearance.colors.colOnSecondaryContainer
            text: quickSlider.materialSymbol

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
            Behavior on anchors.rightMargin {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
        }

        MaterialSymbol {
            id: secondaryIcon
            visible: secondaryMaterialSymbol.length > 0
            property real iconLocation: 0.3
            property bool nearIcon: iconLocation - quickSlider.value <= 0.1 && iconLocation - quickSlider.value > (quickSlider.handleWidth + 8 - 14) / quickSlider.effectiveDraggingWidth
            anchors {
                verticalCenter: quickSlider.verticalCenter
                right: nearIcon ? quickSlider.handle.right : quickSlider.right
                rightMargin: nearIcon ? 14 : (1 - iconLocation) * quickSlider.effectiveDraggingWidth + quickSlider.rightPadding + 8
            }
            iconSize: 20
            color: quickSlider.value >= iconLocation - 0.1 ? (Appearance.lok ? Appearance.colors.colOnMeterFill : Appearance.colors.colOnPrimary) : Appearance.colors.colOnSecondaryContainer
            text: secondaryMaterialSymbol

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }
    }
}
