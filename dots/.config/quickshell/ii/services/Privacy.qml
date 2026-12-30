pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

/**
 * Privacy indicators (2026-11-20): mic, camera, remote access (SSH), screen capture.
 * (Location was dropped: no GPS on this machine, GeoIP via the proxy said "Los Angeles".)
 * Each has a state: "off" (the feature is switched off), "idle" (on, nobody using it) or "active".
 *   mic       off = default source muted;     active = an app records from a mic (PipeWire link
 *                                              AudioSource -> AudioInStream; sink monitors such as
 *                                              cava are AudioSink, so they don't count)
 *   camera    off = CameraCtl privacy block;  active = an app reads a camera: a PipeWire link from a
 *                                              VideoSource that is not the screencast portal, or a
 *                                              process holding /dev/video* directly (libcamera apps)
 *   remote    off = nothing listens on port 22; active = an established inbound SSH connection
 *   screen    never off;                       active = Hyprland "screencast" event / portal stream
 * IPC for testing the look: qs -c ii ipc call privacy simulate camera active|idle|off|real
 */
Singleton {
    id: root

    // ---------- mic / camera / screen-portal from PipeWire ----------
    readonly property var links: Pipewire.linkGroups.values
    function isScreencastNode(node) {
        const p = node?.properties ?? {};
        const n = `${node?.name ?? ""} ${p["node.name"] ?? ""} ${p["application.name"] ?? ""}`.toLowerCase();
        return n.includes("xdpw") || n.includes("xdg-desktop-portal") || n.includes("screencast");
    }
    function appName(node) {
        const p = node?.properties ?? {};
        return p["application.name"] || p["application.process.binary"] || node?.description || node?.name || "?";
    }
    function uniq(list) { return list.filter((v, i) => list.indexOf(v) === i); }

    // Any capture stream not fed from a speaker output (cava etc. read sink monitors = AudioSink).
    // Covers virtual mics too (EasyEffects: app <- easyeffects_source); EasyEffects' own
    // processing streams (ee_*, easyeffects*) are not apps and are left out.
    function isEasyEffects(node) {
        const n = (node?.name ?? "").toLowerCase();
        return n.startsWith("ee_") || n.startsWith("easyeffects");
    }
    readonly property var micLinks: links.filter(g => g.target?.type === PwNodeType.AudioInStream
        && g.source?.type !== PwNodeType.AudioSink && !isEasyEffects(g.target))
    readonly property var cameraLinks: links.filter(g => g.source?.type === PwNodeType.VideoSource && !isScreencastNode(g.source))
    readonly property var portalLinks: links.filter(g => g.source?.type === PwNodeType.VideoSource && isScreencastNode(g.source))

    PwObjectTracker { // node properties (app names) are only filled for tracked nodes
        objects: root.links.map(g => g.target).concat(root.links.map(g => g.source))
    }

    readonly property var micApps: uniq(micLinks.map(g => appName(g.target)))
    readonly property var cameraApps: uniq(cameraLinks.map(g => appName(g.target)).concat(cameraDirectApps))

    // ---------- camera opened directly (libcamera/V4L2 apps such as qcam, some browsers) ----------
    // Not visible in PipeWire: list processes holding a /dev/video* node, minus PipeWire/WirePlumber
    // (WirePlumber keeps the devices open for enumeration). ~40 ms per scan; skipped while blocked.
    property var cameraDirectApps: []
    Process {
        id: camProc
        command: ["sh", "-c", "for fd in $(find /proc/[0-9]*/fd -maxdepth 1 -lname '/dev/video*' 2>/dev/null); do "
            + "pid=${fd#/proc/}; pid=${pid%%/*}; c=$(cat /proc/$pid/comm 2>/dev/null); "
            + "case \"$c\" in pipewire*|wireplumber|'') ;; *) echo \"$c\";; esac; done | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: {
                const apps = text.split("\n").filter(l => l.length > 0);
                if (JSON.stringify(apps) !== JSON.stringify(root.cameraDirectApps)) root.cameraDirectApps = apps;
            }
        }
    }
    // The scan costs a /proc walk, so it only runs while the camera hardware is powered (the IPU
    // runtime-suspends when nothing streams, even though WirePlumber holds the nodes open), plus
    // every 15 s for cameras on another bus (USB). No status file: scan every tick, as before.
    property int camTicks: 0
    FileView {
        id: camPower
        path: "/sys/bus/pci/devices/0000:00:05.0/power/runtime_status"
        printErrors: false
        onLoaded: root.camTick(text().trim() !== "suspended")
        onLoadFailed: root.camTick(true)
    }
    function camTick(powered) {
        if (CameraCtl.privacy) return;
        const slow = root.camTicks++ % 6 === 0;
        if ((powered || slow || root.cameraDirectApps.length > 0) && !camProc.running) camProc.running = true;
    }
    Timer {
        interval: 2500
        running: !CameraCtl.privacy
        repeat: true
        triggeredOnStart: true
        onTriggered: camPower.reload()
        onRunningChanged: if (!running) root.cameraDirectApps = []
    }
    readonly property var screenApps: uniq(portalLinks.map(g => appName(g.target)).concat(hyprScreencastOwner ? [hyprScreencastOwner] : []))

    // ---------- screen: Hyprland screencast event (screencopy and portal) ----------
    // Screencopy tools (wf-recorder, grim) send "screencast>>1,<kind>" then ">>0" for EVERY frame;
    // the portal sends one 1 at the start and one 0 at the end. So 1 = on now, 0 = off after 1.5 s
    // without another 1.
    property bool hyprScreencast: false
    property string hyprScreencastOwner: ""
    Timer {
        id: screencastOff
        interval: 1500
        onTriggered: { root.hyprScreencast = false; root.hyprScreencastOwner = ""; }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "screencast") return;
            const [state, kind] = event.data.split(",");
            if (state === "1") {
                screencastOff.stop();
                root.hyprScreencast = true;
                root.hyprScreencastOwner = kind === "window" ? Translation.tr("a window")
                    : kind === "region" ? Translation.tr("a screen region") : Translation.tr("the screen");
            } else {
                screencastOff.restart();
            }
        }
    }

    // ---------- remote: inbound SSH and RustDesk (polled) ----------
    // off = nothing listens on port 22; active = an established connection to port 22. Read from
    // /proc/net/tcp{,6}, so a poll starts no process. Peers on the tailnet are named from
    // `tailscale status` ("macbook (Tailscale)"), asked only when an unknown address shows up.
    property bool sshdUp: false
    property var remoteIps: []
    property var tailnetNames: ({}) // ip -> name
    property real tailnetAskedAt: 0
    property bool rustdesk: false
    readonly property var remotePeers: (rustdesk ? ["RustDesk"] : []).concat(remoteIps.map(ip => tailnetNames[ip] ? `${tailnetNames[ip]} (Tailscale)` : ip))
    property var tcp4: ({ up: false, ips: [] })
    property var tcp6: ({ up: false, ips: [] })

    // Kernel hex address -> text. Each 32-bit word is little-endian.
    function hexToIp(hex) {
        const v4 = h => [6, 4, 2, 0].map(i => parseInt(h.substr(i, 2), 16)).join(".");
        if (hex.length === 8) return v4(hex);
        if (hex.startsWith("0000000000000000FFFF0000")) return v4(hex.slice(24)); // v4-mapped
        const groups = [];
        for (let w = 0; w < 32; w += 8) {
            const h = hex.substr(w, 8);
            groups.push(h.substr(6, 2) + h.substr(4, 2), h.substr(2, 2) + h.substr(0, 2));
        }
        const text = groups.map(g => parseInt(g, 16).toString(16)).join(":");
        // "::" for the longest run of zero groups
        const runs = (`:${text}:`.match(/(:0)+(?=:)/g) ?? []).sort((x, y) => y.length - x.length);
        if (!runs[0] || runs[0].length < 4) return text;
        return `:${text}:`.replace(runs[0] + ":", "::").replace(/^:(?!:)/, "").replace(/([^:]):$/, "$1");
    }
    function parseTcp(text) {
        const out = { up: false, ips: [] };
        for (const line of text.split("\n")) {
            const f = line.trim().split(/\s+/);
            if (!f[1]?.endsWith(":0016")) continue; // local port 22
            if (f[3] === "0A") out.up = true; // LISTEN
            else if (f[3] === "01") out.ips.push(hexToIp(f[2].split(":")[0])); // ESTABLISHED
        }
        return out;
    }
    function updateRemote() {
        root.sshdUp = tcp4.up || tcp6.up;
        const ips = uniq(tcp4.ips.concat(tcp6.ips)).sort();
        if (JSON.stringify(ips) !== JSON.stringify(root.remoteIps)) root.remoteIps = ips;
        if (ips.some(ip => !(ip in root.tailnetNames)) && Date.now() - root.tailnetAskedAt > 60000 && !tailnetProc.running) {
            root.tailnetAskedAt = Date.now();
            tailnetProc.running = true;
        }
    }
    FileView { id: tcp4File; path: "/proc/net/tcp"; onLoaded: { root.tcp4 = root.parseTcp(text()); root.updateRemote(); } }
    FileView { id: tcp6File; path: "/proc/net/tcp6"; printErrors: false; onLoaded: { root.tcp6 = root.parseTcp(text()); root.updateRemote(); } }
    // RustDesk runs its connection manager only while somebody is connected; it listens on ipc_cm
    FileView {
        id: unixFile
        path: "/proc/net/unix"
        printErrors: false
        onLoaded: root.rustdesk = /^\S+ \S+ \S+ 00010000 .*\/RustDesk-\d+\/ipc_cm$/m.test(text())
    }
    Process {
        id: tailnetProc
        command: ["tailscale", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = {};
                for (const line of text.split("\n")) {
                    const f = line.trim().split(/\s+/);
                    if (/^[0-9a-f.:]+$/.test(f[0]) && f[1]) names[f[0]] = f[1];
                }
                root.tailnetNames = names;
            }
        }
    }
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: { tcp4File.reload(); tcp6File.reload(); unixFile.reload(); }
    }

    // ---------- states ----------
    property var simulated: ({}) // kind -> "off" | "idle" | "active"
    function pick(kind, real) { return root.simulated[kind] ?? real; }

    // "active" wins over "off": a muted mic that an app still holds open is still being listened to
    readonly property string mic: pick("mic", micLinks.length > 0 ? "active" : (Audio.source?.audio?.muted ?? false) ? "off" : "idle")
    readonly property string camera: pick("camera", (cameraLinks.length > 0 || cameraDirectApps.length > 0) ? "active" : CameraCtl.privacy ? "off" : "idle")
    readonly property string remote: pick("remote", remotePeers.length > 0 ? "active" : !sshdUp ? "off" : "idle")
    readonly property string screen: pick("screen", (hyprScreencast || portalLinks.length > 0) ? "active" : "idle")
    readonly property bool anyActive: mic === "active" || camera === "active" || remote === "active" || screen === "active"

    function describe(kind) {
        const st = root[kind];
        if (st === "off") return Translation.tr("off");
        if (st === "idle") return Translation.tr("not in use");
        const apps = kind === "mic" ? micApps : kind === "camera" ? cameraApps : kind === "screen" ? screenApps : kind === "remote" ? remotePeers : [];
        return apps.length > 0 ? apps.join(", ") : Translation.tr("in use");
    }

    IpcHandler {
        target: "privacy"
        function simulate(kind: string, state: string): void {
            const s = Object.assign({}, root.simulated);
            if (state === "real") delete s[kind]; else s[kind] = state;
            root.simulated = s;
        }
        function status(): string {
            return `mic=${root.mic} camera=${root.camera} remote=${root.remote} screen=${root.screen}`;
        }
    }
}
