pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.modules.common

/**
 * Mihomo state for the quick toggle.
 *
 * Mirrors the tile documented in the end4 migration notes: click toggles
 * mihomo.service through pkexec, right-click (or the expanded text column)
 * opens Zashboard.
 */
Singleton {
    id: root

    property string activeState: "checking"
    property string loadState: ""
    // `systemctl show` answers for missing units too, so LoadState is the
    // only reliable "is it installed" probe.
    readonly property bool installed: loadState !== "not-found" && loadState !== ""
    readonly property bool active: activeState === "active"
    readonly property bool busy: pendingAction !== "" || pkexecRunning

    property string pendingAction: ""       // "", "start", "stop"
    property bool pkexecRunning: false
    property string lastError: ""

    // ---- Live info from the external controller -------------------------
    readonly property string defaultController: "http://127.0.0.1:9090"
    property string controller: defaultController // Twinnel's helper may name another
    property string secret: ""              // never log this
    property bool needsSecret: false        // the controller answered 401
    property bool secretRejected: false     // ... to the secret we have
    property bool storeWhenAccepted: false
    property bool infoReady: false
    property string version: ""
    property string mode: ""                // rule / global / direct
    property bool tunEnabled: false
    property int port: 0
    property string currentNode: ""
    property int connectionCount: 0
    property real downloadTotal: 0
    property real uploadTotal: 0

    readonly property string statusText: {
        if (!installed)
            return "Not installed";
        if (pkexecRunning)
            return pendingAction === "stop" ? "Stopping…" : "Starting…";
        switch (activeState) {
        case "active":
            return needsSecret ? "Needs secret" : "Running";
        case "activating":
            return "Starting…";
        case "deactivating":
            return "Stopping…";
        case "failed":
            return "Failed";
        case "checking":
            return "Checking…";
        case "inactive":
            return "Stopped";
        default:
            return activeState || "Unknown";
        }
    }

    // Keep the icon the WARP tile used so the slot looks unchanged; gpp_bad
    // marks "not installed" so a missing package does not look like a
    // healthy stopped service.
    readonly property string icon: installed ? "cloud_lock" : "gpp_bad"

    function refresh() {
        if (!stateProc.running)
            stateProc.running = true;
        if (active && !infoProc.running) {
            infoProc.stdinEnabled = true;
            infoProc.running = true;
        }
    }

    function setMode(newMode) {
        if (!active || mode === newMode || modeProc.running)
            return;
        modeProc.command = ["curl", "-s", "--noproxy", "*", "--max-time", "5", "-K", "-", "-o", "/dev/null", "-w", "%{http_code}",
                            "-X", "PATCH", "-d", `{"mode":"${newMode}"}`, `${controller}/configs`];
        modeProc.stdinEnabled = true;
        modeProc.running = true;
    }

    function formatBytes(bytes) {
        if (!bytes || bytes <= 0)
            return "0 B";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (value >= 100 ? value.toFixed(0) : value.toFixed(1)) + " " + units[unit];
    }

    function toggle() {
        if (busy)
            return;
        if (!installed) {
            notifyInstall();
            return;
        }
        pendingAction = active ? "stop" : "start";
        lastError = "";
        pkexecRunning = true;
        controlProc.command = ["pkexec", "/usr/bin/systemctl", pendingAction, "mihomo.service"];
        controlProc.running = true;
    }

    function openDashboard() {
        if (!active) {
            Quickshell.execDetached([
                "notify-send", "-a", "Shell",
                "Mihomo",
                !installed
                    ? "Mihomo is not installed. Run `sudo pacman -S --needed mihomo` first."
                    : "Start Mihomo using the tile first, then the dashboard becomes available."
            ]);
            return;
        }
        Quickshell.execDetached(["xdg-open", `${controller}/ui/`]);
    }

    function notifyInstall() {
        Quickshell.execDetached([
            "notify-send", "-a", "Shell",
            "Mihomo",
            "Mihomo is not installed. Run `sudo pacman -S --needed mihomo` first."
        ]);
    }

    // ---- Controller secret ---------------------------------------------
    // Asked for only when the controller answers 401, in this order: Twinnel's
    // helper (it knows the secret mihomo loaded, also after a change), the
    // keyring, the user. A controller without a secret ignores the header.
    // The keyring entry is separate: KeyringStorage rewrites all of its data
    // on every save.
    readonly property list<string> secretAttributes: ["application", "illogical-impulse-mihomo", "key", "controller-secret"]

    property list<string> refusedSecrets: [] // since the last accepted one, in this round
    property bool unreachable: false         // nothing answered at the controller's address

    // The secret goes to curl on stdin, so it never shows in the process list.
    function curlConfig() {
        if (!secret)
            return "\n";
        const quoted = secret.replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
        return `header = "Authorization: Bearer ${quoted}"\n`;
    }

    // Tries a secret typed by the user; it is stored once mihomo accepts it.
    function submitSecret(text) {
        const value = text.replace(/[\r\n]/g, "").trim();
        if (!value)
            return;
        secretRejected = false;
        storeWhenAccepted = true;
        secret = value;
        refresh();
    }

    // The controller answered 401: ask the sources for another secret.
    function unauthorized() {
        if (helperProc.running || lookupProc.running)
            return;
        unreachable = false;
        refusedSecrets = [...refusedSecrets, secret];
        if (storeWhenAccepted) { // typed by the user
            storeWhenAccepted = false;
            secretRejected = true;
            sourcesExhausted();
            return;
        }
        helperProc.running = true;
    }

    // Nothing answered while the service runs: the address may have changed.
    function noAnswer() {
        infoReady = false;
        if (helperProc.running || lookupProc.running)
            return;
        unreachable = true;
        helperProc.running = true;
    }

    // Uses a secret from the helper or the keyring; false if it is no new one.
    function trySecret(value) {
        if (storeWhenAccepted)
            return true; // the user typed one meanwhile: that one goes first
        if (!value || refusedSecrets.includes(value))
            return false;
        secret = value;
        refresh();
        return true;
    }

    // Only the user can help now; the next poll starts another round.
    function sourcesExhausted() {
        infoReady = false;
        needsSecret = true;
        secret = "";
        refusedSecrets = [];
    }

    function helperAnswered(text) {
        let address = "";
        let value = "";
        try {
            const answer = JSON.parse(text);
            address = answer.controller ?? "";
            value = answer.secret ?? "";
        } catch (e) {} // no Twinnel, or its helper does not answer
        if (address && !address.includes("://"))
            address = "http://" + address;
        if ((address || unreachable) && (address || defaultController) !== controller) {
            controller = address || defaultController;
            refusedSecrets = [];
            if (value && !storeWhenAccepted)
                secret = value;
            refresh();
            return;
        }
        if (!unreachable && !trySecret(value))
            lookupProc.running = true;
    }

    Process {
        id: helperProc
        command: ["bash", "-c", "command -v twinnel >/dev/null && exec twinnel controller credentials --json"]
        stdout: StdioCollector {
            id: helperOut
        }
        onExited: root.helperAnswered(helperOut.text)
    }

    Process {
        id: lookupProc
        // Asks only an unlocked keyring: a lookup in a locked one opens a
        // password prompt, and this can run on every poll.
        command: ["bash", "-c", '"$0" && exec secret-tool lookup "$@"',
            `${Directories.scriptPath}/keyring/is_unlocked.sh`, ...root.secretAttributes]
        stdout: StdioCollector {
            onStreamFinished: {
                // is_unlocked.sh may print too; the secret is the last line.
                if (!root.trySecret(text.trim().split("\n").pop()))
                    root.sourcesExhausted();
            }
        }
    }

    Process {
        id: storeProc
        command: ["secret-tool", "store", "--label=mihomo controller secret", ...root.secretAttributes]
        onStarted: {
            storeProc.write(root.secret);
            storeProc.stdinEnabled = false; // end of input
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                Quickshell.execDetached(["notify-send", "-a", "Shell", "Mihomo",
                    "Could not save the controller secret to the keyring. It works until the shell restarts."]);
        }
    }

    // One curl for everything the dialog shows. Each body is followed by an
    // ASCII record separator, the HTTP status and another separator (names
    // can contain "---"), so no jq dependency is needed.
    Process {
        id: infoProc
        property string sentSecret: ""
        property string sentTo: ""
        command: ["curl", "-s", "--noproxy", "*", "--max-time", "2", "-K", "-", "-w", "\x1e%{http_code}\x1e",
            ...["configs", "connections", "proxies/PROXY", "version"].map(p => `${root.controller}/${p}`)]
        onStarted: {
            infoProc.sentSecret = root.secret;
            infoProc.sentTo = root.controller;
            infoProc.write(root.curlConfig());
            infoProc.stdinEnabled = false; // end of input
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (infoProc.sentSecret !== root.secret || infoProc.sentTo !== root.controller)
                    return; // answers an older secret or address; the next poll asks again
                const parts = text.split("\x1e");
                if (parts[1] === "401") {
                    root.unauthorized();
                    return;
                }
                if (parts[1] === "000") {
                    root.noAnswer();
                    return;
                }
                if (parts[1] !== "200" || parts.length < 8) {
                    root.infoReady = false;
                    return;
                }
                root.needsSecret = false;
                root.secretRejected = false;
                root.unreachable = false;
                root.refusedSecrets = [];
                if (root.storeWhenAccepted) {
                    root.storeWhenAccepted = false;
                    storeProc.stdinEnabled = true;
                    storeProc.running = true;
                }
                try {
                    const cfg = JSON.parse(parts[0]);
                    const conns = JSON.parse(parts[2]);
                    const proxy = JSON.parse(parts[4]);
                    const ver = JSON.parse(parts[6]);
                    root.mode = cfg.mode ?? "";
                    root.tunEnabled = cfg.tun?.enable ?? false;
                    root.port = cfg.port ?? 0;
                    root.version = ver.version ?? "";
                    root.downloadTotal = conns.downloadTotal ?? 0;
                    root.uploadTotal = conns.uploadTotal ?? 0;
                    root.connectionCount = (conns.connections ?? []).length;
                    root.currentNode = proxy.now ?? "";
                    root.infoReady = true;
                } catch (e) {
                    root.infoReady = false;
                }
            }
        }
    }

    Process {
        id: modeProc
        onStarted: {
            modeProc.write(root.curlConfig());
            modeProc.stdinEnabled = false; // end of input
        }
        stdout: StdioCollector {
            // Only the HTTP status is printed; "000" when nothing answered.
            onStreamFinished: {
                const status = text.trim();
                if (!status.startsWith("2"))
                    Quickshell.execDetached(["notify-send", "-a", "Shell", "Mihomo",
                        status === "401"
                            ? "Could not change mode: the controller refused the secret. Check the Mihomo dialog."
                            : `Could not change mode. Is the external controller reachable on ${root.controller}?`]);
            }
        }
        onExited: root.refresh()
    }

    Process {
        id: stateProc
        command: ["systemctl", "show", "-p", "ActiveState", "-p", "LoadState", "mihomo.service"]
        stdout: StdioCollector {
            onStreamFinished: {
                // systemctl prints properties alphabetically, not in the
                // order they were requested, so parse key=value pairs.
                const props = {};
                for (const line of text.trim().split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0)
                        props[line.slice(0, i)] = line.slice(i + 1).trim();
                }
                root.loadState = props.LoadState ?? "";
                root.activeState = props.ActiveState || "unknown";
            }
        }
    }

    Process {
        id: controlProc
        onExited: (exitCode, exitStatus) => {
            root.pkexecRunning = false;
            const action = root.pendingAction;
            root.pendingAction = "";
            // 126 means the pkexec authentication dialog was dismissed.
            if (exitCode !== 0 && exitCode !== 126) {
                Quickshell.execDetached([
                    "notify-send", "-a", "Shell",
                    "Mihomo",
                    `Could not ${action || "change"} mihomo.service (exit ${exitCode}). Check \`systemctl status mihomo\`.`
                ]);
            }
            root.refresh();
        }
    }

    // Only the right sidebar shows this: poll while it is open, plus one read at startup and on
    // every open (2026-12-26; polling around the clock was most of the shell's idle CPU).
    Component.onCompleted: root.refresh()
    Timer {
        interval: 3000
        running: GlobalStates.sidebarRightOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}