import qs
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services


AndroidQuickToggleButton {
    id: root
    toggleModel: MusicRecognitionToggle {
        mainAction: () => { // listen right away and show what happens
            SongRec.start();
            root.openMenu();
        }
    }
}
