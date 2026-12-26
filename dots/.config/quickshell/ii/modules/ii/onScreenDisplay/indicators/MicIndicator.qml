import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

// Shown when the microphone is muted or unmuted (2026-12-27)
OsdValueIndicator {
    value: Audio.source?.audio.volume ?? 0
    muted: Audio.source?.audio.muted ?? false
    icon: muted ? "mic_off" : "mic"
    name: Translation.tr("Microphone")
    valueText: muted ? Translation.tr("Off") : Translation.tr("On")
}
