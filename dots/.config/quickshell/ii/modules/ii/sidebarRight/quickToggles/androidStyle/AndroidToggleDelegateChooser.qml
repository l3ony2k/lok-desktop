pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

DelegateChooser {
    id: root
    property bool editMode: false
    property var rowEntries: []
    required property real baseCellWidth
    required property real baseCellHeight
    required property real spacing

    function sizeFor(type, fallback) {
        for (let i = 0; i < rowEntries.length; i++) {
            if (rowEntries[i] && rowEntries[i].type === type) return rowEntries[i].size;
        }
        return fallback ?? 1;
    }
    signal openAudioOutputDialog()
    signal openAudioInputDialog()
    signal openBluetoothDialog()
    signal openNightLightDialog()
    signal openWifiDialog()
    signal openTailscaleDialog()
    signal openMihomoDialog()
    signal openSshLanDialog()
    signal openWindowGapsDialog()
    signal openCoffeeDialog()
    signal openSongRecDialog()

    role: "type"

    DelegateChoice { roleValue: "antiFlashbang"; AndroidAntiFlashbangToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openNightLightDialog()
        }
    } }

    DelegateChoice { roleValue: "audio"; AndroidAudioToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openAudioOutputDialog()
        }
    } }

    DelegateChoice { roleValue: "bluetooth"; AndroidBluetoothToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openBluetoothDialog()
        }
    } }

    DelegateChoice { roleValue: "cloudflareWarp"; AndroidCloudflareWarpToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "colorPicker"; AndroidColorPickerToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "darkMode"; AndroidDarkModeToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    // ASUS 2026-11-09: IPU6 camera (privacy + post-hibernate recovery)
    DelegateChoice { roleValue: "camera"; AndroidCameraToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "easyEffects"; AndroidEasyEffectsToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "gameMode"; AndroidGameModeToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "idleInhibitor"; AndroidIdleInhibitorToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: root.openCoffeeDialog()
    } }

    DelegateChoice { roleValue: "tailscale"; AndroidTailscaleToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: root.openTailscaleDialog()
    } }

    DelegateChoice { roleValue: "mihomo"; AndroidMihomoToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: root.openMihomoDialog()
    } }

    DelegateChoice { roleValue: "batteryLimit"; AndroidBatteryLimitToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "sshLan"; AndroidSshLanToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: root.openSshLanDialog()
    } }

    DelegateChoice { roleValue: "windowGaps"; AndroidWindowGapsToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: root.openWindowGapsDialog()
    } }
    DelegateChoice { roleValue: "mic"; AndroidMicToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openAudioInputDialog()
        }
    } }

    DelegateChoice { roleValue: "musicRecognition"; AndroidMusicRecognition {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openSongRecDialog()
        }
    } }

    DelegateChoice { roleValue: "network"; AndroidNetworkToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openWifiDialog()
        }
    } }

    DelegateChoice { roleValue: "nightLight"; AndroidNightLightToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
        onOpenMenu: {
            root.openNightLightDialog()
        }
    } }

    DelegateChoice { roleValue: "notifications"; AndroidNotificationToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "onScreenKeyboard"; AndroidOnScreenKeyboardToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "powerProfile"; AndroidPowerProfileToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }

    DelegateChoice { roleValue: "screenSnip"; AndroidScreenSnipToggle {
        required property var modelData
        buttonData: modelData
        editMode: root.editMode
        expandedSize: cellSize > 1
        baseCellWidth: root.baseCellWidth
        baseCellHeight: root.baseCellHeight
        cellSpacing: root.spacing
        cellSize: root.sizeFor(modelData.type, modelData.size)
    } }
}
