import QtQuick
import Quickshell.Io

/** Content of the Commands and Symbols pages. Edit sheets.json; an open sheet picks it up at once. */
FileView {
    id: root
    property var sheets: ({})
    path: Qt.resolvedUrl("sheets.json")
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
        try {
            root.sheets = JSON.parse(root.text());
        } catch (e) { // keep the last good content
            console.error("[Cheatsheet] sheets.json:", e);
        }
    }
}
