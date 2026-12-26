import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

OsdValueIndicator {
    id: osdValues
    value: Audio.sink?.audio.volume ?? 0
    muted: Audio.sink?.audio.muted ?? false
    icon: muted ? "volume_off" : "volume_up"
    name: Translation.tr("Volume")
}
