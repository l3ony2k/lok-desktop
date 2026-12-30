pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

/**
 * Awake (v4, 2026-12-27): what the computer does when you walk away. One setting, three levels:
 *   auto   = follow the power source (~/.local/bin/idle-suspend: plugged in never sleeps)
 *   awake  = no sleep, also on battery; the screen still locks and turns off
 *   screen = awake + the screen stays on
 *
 * This is only a view. ~/.local/bin/awake owns the state ($XDG_RUNTIME_DIR/awake.json), the timer, the
 * low-battery stop and the logind locks (awake.service), so ii and Noctalia show and change the same
 * thing and switching or restarting a shell does not drop it. A new session starts in auto.
 * Closing the lid still locks and turns the panel off (~/.local/bin/lid-coffee); the system runs.
 */
Singleton {
    id: root

    property bool inhibit: false
    property real until: 0          // epoch ms; 0 = no end
    property real hours: 1          // length of the current/last timer; 0 = no end
    property bool keepScreen: false
    property real now: Date.now()

    readonly property string mode: !inhibit ? "auto" : keepScreen ? "screen" : "awake"
    readonly property bool plugged: !UPower.onBattery
    // What happens when the user walks away. The minutes are the listeners in ~/.config/hypr/hypridle.conf (lock: Settings > Interface > Lock screen).
    readonly property int lockMinutes: Config.options.lock.lockAfter
    readonly property int darkMinutes: lockMinutes + Math.ceil(Math.max(60, Config.options.lock.darkAfter) / 60)
    readonly property string effectText: mode === "screen" ? Translation.tr("Never sleeps, and the screen stays on and unlocked.")
        : mode === "awake" ? Translation.tr("Never sleeps, even on battery. Locks after %1 min, screen off after %2 min.").arg(lockMinutes).arg(darkMinutes)
        : plugged ? Translation.tr("Plugged in: does not sleep. Locks after %1 min, screen off after %2 min.").arg(lockMinutes).arg(darkMinutes)
        : Translation.tr("On battery: locks after %1 min, screen off after %2 min, sleeps after 15 min.").arg(lockMinutes).arg(darkMinutes)
    readonly property string lidText: mode === "auto" && !plugged ? Translation.tr("Lid closed: sleeps.")
        : Translation.tr("Lid closed: locks, keeps running.")

    readonly property real remainingMs: (inhibit && until > 0) ? Math.max(0, until - now) : 0
    readonly property string remainingText: {
        if (!inhibit) return "";
        if (until <= 0) return "∞";
        const m = Math.ceil(remainingMs / 60000);
        return m >= 60 ? `${Math.floor(m / 60)}:${String(m % 60).padStart(2, "0")}` : `${m}m`;
    }

    function run(args) {
        Quickshell.execDetached([root.helper].concat(args));
    }

    // hours: number of hours, or 0 for no end
    function start(hours) {
        run(["start", String(hours)]);
    }

    // Flips without an argument, sets with true/false.
    function toggleInhibit(active = null) {
        const on = active !== null ? active : !root.inhibit;
        if (on !== root.inhibit) setMode(on ? "awake" : "auto");
    }

    // "auto" | "awake" | "screen". Changing between awake and screen keeps the running timer.
    function setMode(mode) {
        run(["mode", mode]);
    }

    function apply(text) {
        let s;
        try {
            s = JSON.parse(text);
        } catch (e) {
            return; // read while it was being written; the next change event follows
        }
        root.now = Date.now();
        root.until = s.until ?? 0;
        root.hours = s.hours ?? 1;
        root.keepScreen = s.mode === "screen";
        root.inhibit = s.mode === "awake" || s.mode === "screen";
    }

    readonly property string helper: `${Quickshell.env("HOME")}/.local/bin/awake`
    Process { // creates the state file, so there is something to watch
        running: true
        command: [root.helper, "init"]
        onExited: stateFile.path = `${Quickshell.env("XDG_RUNTIME_DIR")}/awake.json`
    }
    FileView {
        id: stateFile
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.apply(text())
    }

    Timer { // the countdown text
        interval: 15000
        repeat: true
        running: root.inhibit && root.until > 0
        onTriggered: root.now = Date.now()
    }
}
