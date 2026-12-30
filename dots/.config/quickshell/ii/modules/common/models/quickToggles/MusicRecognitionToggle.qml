import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    name: Translation.tr("Find song")
    toggled: SongRec.running
    statusText: SongRec.running ? Translation.tr("Listening...")
        : SongRec.state === "found" ? SongRec.track.title
        : SongRec.useMicrophone ? Translation.tr("Microphone") : Translation.tr("System sound")
    icon: SongRec.running ? "graphic_eq" : "music_note"
    tooltipText: Translation.tr("Identify the song that is playing | Right-click for past songs")

    hasMenu: true
    mainOnText: true
    mainAction: () => SongRec.start()
}
