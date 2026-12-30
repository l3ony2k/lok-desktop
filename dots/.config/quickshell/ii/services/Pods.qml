pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Live AirPods state from podsd via `podsctl watch` (one JSON state line per change).
Singleton {
    id: root

    property bool running: false
    property var devices: []

    readonly property var current: devices.find(d => d.ready) ?? devices.find(d => d.connected) ?? null
    readonly property bool connected: Boolean(current && current.connected)
    readonly property bool ready: Boolean(current && current.ready)
    readonly property string deviceName: current?.name || "AirPods"

    readonly property int leftLevel: (current?.battery?.left?.level ?? null) !== null ? current.battery.left.level : -1
    readonly property int rightLevel: (current?.battery?.right?.level ?? null) !== null ? current.battery.right.level : -1
    readonly property int caseLevel: (current?.battery?.case?.level ?? null) !== null ? current.battery.case.level : -1
    readonly property int headphoneLevel: (current?.battery?.headphone?.level ?? null) !== null ? current.battery.headphone.level : -1

    readonly property bool leftCharging: Boolean(current?.battery?.left?.charging)
    readonly property bool rightCharging: Boolean(current?.battery?.right?.charging)
    readonly property bool caseCharging: Boolean(current?.battery?.case?.charging)
    readonly property bool headphoneCharging: Boolean(current?.battery?.headphone?.charging)
    readonly property bool anyBudCharging: leftCharging || rightCharging || headphoneCharging

    readonly property int minBattery: {
        let levels = [];
        if (leftLevel >= 0) levels.push(leftLevel);
        if (rightLevel >= 0) levels.push(rightLevel);
        if (levels.length === 0 && headphoneLevel >= 0) levels.push(headphoneLevel);
        if (levels.length === 0) return -1;
        return Math.min(...levels);
    }

    readonly property string listeningMode: current?.listeningMode || ""
    readonly property var listeningModes: (current?.listeningModes && current.listeningModes.length > 0)
        ? current.listeningModes
        : ["transparency", "adaptive", "noise-cancellation"]

    function modeShort(mode) {
        switch (mode) {
            case "noise-cancellation": return "ANC";
            case "transparency": return "Trans";
            case "adaptive": return "Auto";
            case "off": return "Off";
            default: return "";
        }
    }

    function modeLabel(mode) {
        switch (mode) {
            case "noise-cancellation": return "ANC";
            case "transparency": return "Transparency";
            case "adaptive": return "Adaptive";
            case "off": return "Off";
            default: return "—";
        }
    }

    function modeIcon(mode) {
        switch (mode) {
            case "noise-cancellation": return "headphones";
            case "transparency": return "hearing";
            case "adaptive": return "graphic_eq";
            case "off": return "headset";
            default: return "headphones";
        }
    }

    function runPodsctl(args) {
        if (!root.current) return;
        Quickshell.execDetached(["podsctl", "-d", root.current.address, ...args]);
    }

    function setMode(mode) {
        const arg = mode === "noise-cancellation" ? "anc" : mode;
        runPodsctl(["mode", arg]);
    }

    function cycleMode() {
        if (!root.ready) return;
        const modes = root.listeningModes;
        if (!modes || modes.length === 0) return;
        const idx = modes.indexOf(root.listeningMode);
        const next = modes[(idx + 1) % modes.length];
        setMode(next);
    }

    Process {
        id: watcher
        command: ["setpriv", "--pdeathsig", "TERM", "podsctl", "watch"] // dies with Quickshell (restarts left one behind each)
        running: true
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    console.warn("podsctl:", line);
                    return;
                }
                if (msg.kind === "state") {
                    root.running = Boolean(msg.running);
                    root.devices = msg.devices || [];
                }
            }
        }
        stderr: SplitParser {
            onRead: line => console.info("podsctl:", line)
        }
        onExited: restart.start()
    }

    Timer {
        id: restart
        interval: 3000
        onTriggered: watcher.running = true
    }
}
