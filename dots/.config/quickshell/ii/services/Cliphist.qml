pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // property string cliphistBinary: FileUtils.trimFileProtocol(`${Directories.home}/.cargo/bin/stash`)
    property string cliphistBinary: "cliphist"
    property real pasteDelay: 0.05
    property string pressPasteCommand: "ydotool key -d 1 29:1 47:1 47:0 29:0"
    property bool sloppySearch: Config.options?.search.sloppy ?? false
    property real scoreThreshold: 0.2
    property var entries: [] // replaced as a whole, never changed in place
    // Prepared on the first search after a change, not on every copy
    readonly property var prepCache: ({ from: null, list: [] })
    function prepared() {
        if (prepCache.from !== entries) {
            prepCache.list = entries.map(a => ({
                name: Fuzzy.prepare(a.replace(/^\s*\S+\s+/, "")),
                entry: a
            }));
            prepCache.from = entries;
        }
        return prepCache.list;
    }
    function fuzzyQuery(search: string): var {
        if (search.trim() === "") {
            return entries;
        }
        if (root.sloppySearch) {
            const results = entries.slice(0, 100).map(str => ({
                entry: str,
                score: Levendist.computeTextMatchScore(str.toLowerCase(), search.toLowerCase())
            })).filter(item => item.score > root.scoreThreshold)
                .sort((a, b) => b.score - a.score)
            return results
                .map(item => item.entry)
        }

        return Fuzzy.go(search, root.prepared(), {
            all: true,
            key: "name"
        }).map(r => {
            return r.obj.entry
        });
    }

    function entryIsImage(entry) {
        return !!(/^\d+\t\[\[.*binary data.*\d+x\d+.*\]\]$/.test(entry))
    }

    // One listing at a time; a change that comes in meanwhile lists once more afterwards
    property bool refreshPending: false
    function refresh() {
        if (readProc.running) root.refreshPending = true;
        else readProc.running = true;
    }

    function copy(entry) {
        if (root.cliphistBinary.includes("cliphist")) // Classic cliphist
            Quickshell.execDetached(["bash", "-c", `printf '${StringUtils.shellSingleQuoteEscape(entry)}' | ${root.cliphistBinary} decode | wl-copy`]);
        else { // Stash
            const entryNumber = entry.split("\t")[0];
            Quickshell.execDetached(["bash", "-c", `${root.cliphistBinary} decode ${entryNumber} | wl-copy`]);
        }
    }

    function paste(entry) {
        if (root.cliphistBinary.includes("cliphist")) // Classic cliphist
            Quickshell.execDetached(["bash", "-c", `printf '${StringUtils.shellSingleQuoteEscape(entry)}' | ${root.cliphistBinary} decode | wl-copy && wl-paste`]);
        else { // Stash
            const entryNumber = entry.split("\t")[0];
            Quickshell.execDetached(["bash", "-c", `${root.cliphistBinary} decode ${entryNumber} | wl-copy; ${root.pressPasteCommand}`]);
        }
    }

    function superpaste(count, isImage = false) {
        // Find entries
        const targetEntries = entries.filter(entry => {
            if (!isImage) return true;
            return entryIsImage(entry);
        }).slice(0, count)
        const pasteCommands = [...targetEntries].reverse().map(entry => `printf '${StringUtils.shellSingleQuoteEscape(entry)}' | ${root.cliphistBinary} decode | wl-copy && sleep ${root.pasteDelay} && ${root.pressPasteCommand}`)
        // Act
        Quickshell.execDetached(["bash", "-c", pasteCommands.join(` && sleep ${root.pasteDelay} && `)]);
    }

    Process {
        id: deleteProc
        property var queue: []
        function deleteEntry(entry) {
            // Out of the list at once; quick deletes in a row wait for each other
            root.entries = root.entries.filter(e => e !== entry);
            deleteProc.queue.push(entry);
            if (!deleteProc.running) deleteProc.next();
        }
        function next() {
            const lines = deleteProc.queue.splice(0).map(e => `'${StringUtils.shellSingleQuoteEscape(e)}'`);
            deleteProc.command = ["bash", "-c", `printf '%s\\n' ${lines.join(" ")} | ${root.cliphistBinary} delete`];
            deleteProc.running = true;
        }
        onExited: (exitCode, exitStatus) => {
            if (deleteProc.queue.length > 0) deleteProc.next();
            else root.refresh();
        }
    }

    function deleteEntry(entry) {
        deleteProc.deleteEntry(entry);
    }

    Process {
        id: wipeProc
        command: [root.cliphistBinary, "wipe"]
        onExited: (exitCode, exitStatus) => {
            root.refresh();
        }
    }

    function wipe() {
        wipeProc.running = true;
    }

    // Old clips go once an hour (Settings > Services > Clipboard). Not right when the setting changes:
    // stepping through the numbers must not delete anything.
    Timer {
        interval: 3600000
        repeat: true
        running: Config.ready && Config.options.clipboard.keepDays > 0
        onTriggered: expireProc.running = true
    }
    Process {
        id: expireProc
        command: [FileUtils.trimFileProtocol(`${Directories.scriptPath}/clipboard/clip_history.py`), "expire"]
        stdout: StdioCollector { id: expireOutput }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) console.error("[Cliphist] Could not delete old clips, code", exitCode);
            else if (expireOutput.text !== "") root.refresh();
        }
    }

    Connections {
        target: Quickshell
        function onClipboardTextChanged() {
            delayedUpdateTimer.restart()
        }
    }

    Timer {
        id: delayedUpdateTimer
        interval: Config.options.hacks.arbitraryRaceConditionDelay
        repeat: false
        onTriggered: {
            root.refresh()
        }
    }

    Process {
        id: readProc
        command: [root.cliphistBinary, "list"]

        stdout: StdioCollector { id: listing }

        onExited: (exitCode, exitStatus) => {
            if (root.refreshPending) {
                root.refreshPending = false;
                readProc.running = true;
                return;
            }
            if (exitCode === 0) {
                const lines = listing.text.split("\n").filter(l => l !== "");
                // Same list: leave it, so nothing that shows it is rebuilt
                if (lines.length !== root.entries.length || lines.some((l, i) => l !== root.entries[i])) root.entries = lines;
            } else {
                console.error("[Cliphist] Failed to refresh with code", exitCode, "and status", exitStatus)
            }
        }
    }

    IpcHandler {
        target: "cliphistService"

        function update(): void {
            root.refresh()
        }
    }
}
