.pragma library
// Math behind Settings > Touchpad. A tuning is five factors on top of the default curve
// (1 = default), one per finger speed in KNOTS, blended in between, and a shift: 1.1 = the same
// speeds are reached with 10 % faster fingers (the whole curve, points included, moves right).
const KNOTS = [10, 30, 80, 180, 320]; // finger mm/s
const MIN = 0.4, MAX = 2;
const SHIFT_MIN = 0.6, SHIFT_MAX = 1.7;
const VMIN = 5, VMAX = 560; // finger speeds on the graph
const UNITS = 31.15;       // touchpad units per mm
const PX = 302 / 1600;     // screen mm per logical px at scale 1.6 (only for the numbers shown)

function flat() { return { pointer: [1, 1, 1, 1, 1], scroll: [1, 1, 1, 1, 1], shift: { pointer: 1, scroll: 1 } }; }
function copy(t) { return { pointer: t.pointer.slice(), scroll: t.scroll.slice(), shift: { pointer: t.shift.pointer, scroll: t.shift.scroll } }; }
function same(a, b) {
    return ["pointer", "scroll"].every(k => Math.abs(a.shift[k] - b.shift[k]) < 0.004
        && a[k].every((x, i) => Math.abs(x - b[k][i]) < 0.004));
}
function clean(t) { // never trust the file
    const out = flat();
    for (const k of ["pointer", "scroll"]) {
        const s = Number(t?.shift?.[k]);
        if (isFinite(s) && s > 0) out.shift[k] = Math.max(SHIFT_MIN, Math.min(SHIFT_MAX, s));
        for (let i = 0; i < 5; i++) {
            const x = Number(t?.[k]?.[i]);
            if (isFinite(x) && x > 0) out[k][i] = Math.max(MIN, Math.min(MAX, x));
        }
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
function gain(d, f, k, v) { return base(d, v / k) * factor(f, v / k); }

function build(d, f, k) { // libinput points; output speed never drops when the finger speeds up
    let last = 0;
    const out = [(d[0] * k).toFixed(4)];
    for (let i = 0; i + 1 < d.length; i++) {
        const v = i * d[0] * 1000 / UNITS;
        last = Math.max(last, i === 0 ? 0 : d[i + 1] * k * factor(f, v));
        out.push(last.toFixed(6));
    }
    return out.join(" ");
}
// finger speed that gives this on-screen speed (mm/s), for the live marker
function fingerSpeed(d, f, k, screen) {
    let lo = VMIN, hi = VMAX;
    for (let i = 0; i < 24; i++) {
        const mid = Math.sqrt(lo * hi);
        if (mid * gain(d, f, k, mid) < screen) lo = mid; else hi = mid;
    }
    return lo;
}
const GLIDE_MIN = 0.4, GLIDE_MAX = 2.5; // how far scrolling runs on after lifting, 1 = default
function cleanMomentum(m) {
    const g = Number(m?.glide);
    return { on: m?.on !== false, glide: isFinite(g) && g > 0 ? Math.max(GLIDE_MIN, Math.min(GLIDE_MAX, g)) : 1 };
}
function file(def, state) {
    return "-- Written by Settings > Touchpad. Delete this file to return to the default.\n"
        + "-- " + JSON.stringify(state) + "\n"
        + "return {\n    pointer = \"" + build(def.pointer, state.active.pointer, state.active.shift.pointer)
        + "\",\n    scroll = \"" + build(def.scroll, state.active.scroll, state.active.shift.scroll) + "\",\n    momentum = "
        + state.momentum.on + ",\n    glide = " + state.momentum.glide.toFixed(2) + ",\n}\n";
}
function readState(text) {
    let raw = {};
    try { raw = JSON.parse(text.match(/^-- (\{.*\})$/m)[1]); } catch (e) {}
    const presets = [];
    for (const p of (Array.isArray(raw.presets) ? raw.presets : []))
        if (p?.name) presets.push({ name: String(p.name), tuning: clean(p.tuning) });
    return { active: clean(raw.active), presets: presets, momentum: cleanMomentum(raw.momentum) };
}
