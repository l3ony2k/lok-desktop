pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Identify music (Shazam, through songrec). The dialog of the quick toggle shows the state;
 * a notification brings the answer only when that dialog is not on screen.
 */
Singleton {
    id: root

    // "idle" | "listening" | "found" | "failed"
    property string state: "idle"
    readonly property bool running: state === "listening"
    property bool hearsSound: false
    property string failure: "" // see recognize-music.py
    property var track: null // {title, artist, album, year, url, cover}
    property bool panelOpen: false

    readonly property bool useMicrophone: Persistent.states.songRec.microphone
    readonly property list<var> history: Persistent.states.songRec.history
    readonly property int timeout: Config.options.musicRecognition.timeout

    readonly property string failureText: {
        switch (failure) {
        case "silent": return root.useMicrophone ? Translation.tr("The microphone picked up no sound.") : Translation.tr("Nothing is playing on this computer.");
        case "offline": return Translation.tr("Could not reach Shazam. Check the network.");
        case "setup": return Translation.tr("songrec or parec is not installed.");
        case "device": return root.useMicrophone ? Translation.tr("No microphone found.") : Translation.tr("No sound output found.");
        default: return Translation.tr("Shazam does not know this one. Try again at another part of the song.");
        }
    }

    function start() {
        if (root.running) return;
        root.hearsSound = false;
        root.failure = "";
        root.state = "listening"; // before the track goes: bindings read it while "found"
        root.track = null;
        proc.running = true;
    }

    function stop() {
        if (!root.running) return;
        root.state = "idle";
        proc.running = false;
    }

    function setMicrophone(on) {
        if (Persistent.states.songRec.microphone === on) return;
        root.stop();
        Persistent.states.songRec.microphone = on;
        if (root.state === "failed") root.state = "idle";
    }

    function openShazam(t) {
        Qt.openUrlExternally(t.url);
    }

    function openYouTube(t) {
        Qt.openUrlExternally("https://www.youtube.com/results?search_query=" + encodeURIComponent(`${t.artist} ${t.title}`));
    }

    function copy(t) {
        Quickshell.clipboardText = `${t.artist} - ${t.title}`;
    }

    function clearHistory() {
        Persistent.states.songRec.history = [];
    }

    function finish(event) {
        if (!root.running) return; // stopped meanwhile
        if (event.event === "found") {
            root.track = event.track;
            root.state = "found";
            Persistent.states.songRec.history = [event.track, ...root.history.filter(t => t.url !== event.track.url)].slice(0, 10);
        } else {
            root.failure = event.reason;
            root.state = "failed";
        }
        if (!root.panelOpen) root.notify();
    }

    function notify() {
        if (root.state === "failed") {
            Quickshell.execDetached(["notify-send", "-a", "Shell", "--", Translation.tr("Song not identified"), root.failureText]);
            return;
        }
        notifyProc.track = root.track;
        notifyProc.running = false;
        notifyProc.running = true;
    }

    Process {
        id: proc
        command: [`${Directories.scriptPath}/musicRecognition/recognize-music.py`, "-i", Config.options.musicRecognition.interval, "-t", root.timeout, "-s", root.useMicrophone ? "input" : "monitor"]
        stdout: SplitParser {
            onRead: line => {
                const event = JSON.parse(line);
                if (event.event === "sound") root.hearsSound = true;
                else root.finish(event);
            }
        }
        onExited: if (root.running) root.finish({ event: "failed", reason: "setup" })
    }

    Process {
        id: notifyProc
        property var track: null
        command: ["notify-send", "-a", "Shell", "-A", "shazam=Shazam", "-A", "youtube=YouTube", "--", track?.title ?? "", track?.artist ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const action = this.text.trim();
                if (action === "shazam") root.openShazam(notifyProc.track);
                else if (action === "youtube") root.openYouTube(notifyProc.track);
            }
        }
    }
}
