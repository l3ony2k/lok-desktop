.pragma library
// Math behind Settings > Touchpad. A tuning is five factors on top of the default curve
// (1 = default), one per finger speed in KNOTS, blended in between.
const KNOTS = [10, 30, 80, 180, 320]; // finger mm/s
const MIN = 0.4, MAX = 2;
const VMIN = 6, VMAX = 333; // what the 64 points cover
const UNITS = 31.15;       // touchpad units per mm
const PX = 302 / 1600;     // screen mm per logical px at scale 1.6 (only for the numbers shown)

function flat() { return { pointer: [1, 1, 1, 1, 1], scroll: [1, 1, 1, 1, 1] }; }
function copy(t) { return { pointer: t.pointer.slice(), scroll: t.scroll.slice() }; }
function same(a, b) {
    return ["pointer", "scroll"].every(k => a[k].every((x, i) => Math.abs(x - b[k][i]) < 0.004));
}
function clean(t) { // never trust the file
    const out = flat();
    for (const k of ["pointer", "scroll"])
        for (let i = 0; i < 5; i++) {
            const x = Number(t?.[k]?.[i]);
            if (isFinite(x) && x > 0) out[k][i] = Math.max(MIN, Math.min(MAX, x));
        }
    return out;
}
function parse(points) { return points.trim().split(/\s+/).map(Number); } // [step, p0, p1, ...]

function factor(f, v) {
    if (v <= KNOTS[0]) return f[0];
    for (let i = 1; i < 5; i++) if (v <= KNOTS[i]) {
        const t = Math.log(v / KNOTS[i - 1]) / Math.log(KNOTS[i] / KNOTS[i - 1]);
        const s = t * t * (3 - 2 * t);
        return Math.exp(Math.log(f[i - 1]) * (1 - s) + Math.log(f[i]) * s);
    }
    return f[4];
}
// screen mm per finger mm of the default at finger speed v
function base(d, v) {
    const s = v * UNITS / 1000 / d[0];
    const i = Math.max(0, Math.min(d.length - 3, Math.floor(s)));
    return (d[i + 1] + (d[i + 2] - d[i + 1]) * (s - i)) / (s * d[0]) * PX * UNITS;
}
function gain(d, f, v) { return base(d, v) * factor(f, v); }

function build(d, f) { // libinput points; output speed never drops when the finger speeds up
    let last = 0;
    const out = [d[0].toFixed(4)];
    for (let i = 0; i + 1 < d.length; i++) {
        const v = i * d[0] * 1000 / UNITS;
        last = Math.max(last, i === 0 ? 0 : d[i + 1] * factor(f, v));
        out.push(last.toFixed(6));
    }
    return out.join(" ");
}
// finger speed that gives this on-screen speed (mm/s), for the live marker
function fingerSpeed(d, f, screen) {
    let lo = VMIN, hi = VMAX;
    for (let i = 0; i < 24; i++) {
        const mid = Math.sqrt(lo * hi);
        if (mid * gain(d, f, mid) < screen) lo = mid; else hi = mid;
    }
    return lo;
}
function file(def, state) {
    return "-- Written by Settings > Touchpad. Delete this file to return to the default.\n"
        + "-- " + JSON.stringify(state) + "\n"
        + "return {\n    pointer = \"" + build(def.pointer, state.active.pointer)
        + "\",\n    scroll = \"" + build(def.scroll, state.active.scroll) + "\",\n}\n";
}
function readState(text) {
    let raw = {};
    try { raw = JSON.parse(text.match(/^-- (\{.*\})$/m)[1]); } catch (e) {}
    const presets = [];
    for (const p of (Array.isArray(raw.presets) ? raw.presets : []))
        if (p?.name) presets.push({ name: String(p.name), tuning: clean(p.tuning) });
    return { active: clean(raw.active), presets: presets };
}
