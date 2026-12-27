-- User overrides. Sourced after hyprland/general.lua, so the more specific
-- output rule below wins over the base `scale = 1.25` rule.
--
-- Panel: BOE NE140QDM-NX5, 2560x1600 @ 120Hz, 300x190mm (~13.98", 215.9 PPI)
-- Scale 1.6 -> 1600x1000 logical -> 134.9 effective PPI.
--
-- Hyprland snaps scale to rungs that yield an integer logical resolution, so
-- only these are actually valid on this panel:
--   1.25 -> 2048x1280   1.3333 -> 1920x1200   1.6 -> 1600x1000
--   1.6667 -> 1536x960  2.0    -> 1280x800
-- (1.5 is NOT valid: 2560/1.5 = 1706.67, and it silently snaps to 1.6.)
-- bitdepth = 10: Hyprland 0.57 enables wide color gamut whenever a fullscreen
-- surface (e.g. YouTube via wp-color-management-v1) declares BT2020, but the
-- DRM format defaults to 8-bit (XRGB8888) -> "wide color gamut is enabled but
-- the display is not in 10-bit mode" warning on every fullscreen video.
-- The panel (EDID) reports 10 bits per primary channel + BT2020, so ask for it.

-- Touchpad scrolling: every number lives here (2026-12-10).
-- Chain: finger -> libinput scroll curve (scroll_points at the bottom, 0.339)
--        -> factor below -> app. Each toolkit turns the result into motion its
-- own way, so there is one default plus a short list of exceptions.
--   default: toolkits that scroll 1:1 in pixels (QtQuick: Quickshell ii,
--     Noctalia, KDE System Settings/Discover; GTK). 1.5 = the old 0.3 x the
--     ii-only touchpadPixelGain 5, which is now 1 (handler off).
--   apps: toolkits that amplify the delta themselves keep their previous feel.
--     Patterns are case-insensitive regexes on the window class.
local scroll = {
    default = 1.5,
    apps = {
        -- Chromium/Electron with near-raw deltas, damped further
        ["(?i)^(brave-origin|workflowy)$"] = 0.15,
        -- Qt Widgets, Electron, Firefox, Flutter, Steam: tuned at 0.3
        ["(?i)^(org\\.kde\\.dolphin|dolphin|librewolf|slack|obsidian|md\\.obsidian\\.obsidian|org\\.telegram\\.desktop|telegramdesktop|rustdesk|steam)$"] = 0.3,
        -- kitty: its own touch_scroll_multiplier 7.15 is tuned against 0.3
        ["^kitty$"] = 0.3,
    },
}

hl.config({
    -- Disable automatic HDR for now. Brave's ordinary SDR fullscreen surface
    -- switches eDP-1 to BT2020 and visibly darkens the screen.
    render = {
        cm_auto_hdr = 0
    },
    -- Keep tearing disabled; Game mode's allow_tearing override is temporary.
    general = {
        allow_tearing = false,
        -- Tighter gaps, paired with rounding below. Invariant with Quickshell:
        -- screenRounding(13) - hyprlandGapsOut(3) + 1 == windowRounding(11).
        gaps_in = 2,
        gaps_out = 3
    },
    decoration = {
        rounding = 11
    },
    misc = {
        -- 2 = VRR only for fullscreen apps. i915 cannot run PSR (panel self
        -- refresh) while VRR is active, so vrr = 1 kept PSR off on the desktop.
        vrr = 2
    },
    input = {
        touchpad = {
            -- Touchpad scroll: see the `scroll` table above (single source).
            scroll_factor = scroll.default,
            -- Native three-finger drag; three-finger swipe/pinch are unset
            -- below so they do not compete with the drag gesture.
            drag_3fg = 1
        }
    }
})

-- Disable DPMS fade (inherits global 800ms): sleep-lock-delay turns DPMS off
-- right before user.slice freezes, so a slow fade gets caught mid-frame.
hl.animation({
    leaf = "fadeDpms",
    enabled = false
})

-- Native three-finger click-drag instead of compositor window movement.
hl.gesture({
    fingers = 3,
    direction = "swipe",
    action = "unset"
})

-- Reserve pinch fullscreen for four fingers.
hl.gesture({
    fingers = 3,
    direction = "pinch",
    action = "unset"
})
hl.gesture({
    fingers = 4,
    direction = "pinch",
    action = "fullscreen"
})

-- Per-app touchpad scroll exceptions (rules from the `scroll` table above).
-- window rules cannot reach layer surfaces, which is why the default, not an
-- exception, must be what the shells want.
for pattern, factor in pairs(scroll.apps) do
    hl.window_rule({
        match = { class = pattern },
        scroll_touchpad = factor
    })
end

-- Defaults. Layouts saved in Settings > Displays (nwg-displays) land in ../monitors.lua, which is
-- loaded later and wins.
hl.monitor({
    output = "eDP-1",
    mode = "2560x1600@120",
    position = "0x0",
    scale = 1.6,
    bitdepth = 10,
    -- Wide-gamut panel (~Display P3). The default `cm = srgb` sends sRGB values straight to it,
    -- which looks oversaturated; "edid" converts to the gamut the panel reports itself: R .680 .317
    -- G .259 .695 B .144 .060, D65, i.e. P3. Was "dp3" (same picture) until 2026-12-27: nwg-displays
    -- does not know that name and dropped it on save, but it keeps "edid".
    cm = "edid"
})

hl.monitor({
    output = "HDMI-A-1",
    mode = "preferred",
    position = "auto-center-up",
    scale = 1.25
})

-- Touchpad pointer acceleration (2026-12-03). Linear gain in libinput's custom
-- profile: gain = 0.26 + 0.0026 * finger speed (mm/s), 64 points.
--   ELAN touchpad: 3987 units / 128 mm = 31.15 units/mm
-- The earlier macOS-sampled curve (gain 0.16 at 5 mm/s -> 1.0 at 250 mm/s, a
-- 6x spread) made short moves need a push and then overshoot. This one moves
-- from the first millimetre (0.27 at 5 mm/s), keeps mid speeds about the same
-- (0.48 at 85 mm/s) and is slightly slower on fast flicks (0.92 at 250 mm/s).
-- Generator: _agent/tasks/2026-12-03_touchpad-accel/make-curve.py <floor> <slope>
-- Custom profiles ignore `sensitivity`; regenerate the points to tune speed.
hl.device({
    name = "elan-touchpad",
    accel_profile = "custom 0.1646 0.000000 0.045057 0.094638 0.148740 0.207366 0.270515 0.338186 0.410380 0.487097 0.568336 0.654099 0.744384 0.839192 0.938522 1.042376 1.150752 1.263651 1.381073 1.503018 1.629485 1.760475 1.895988 2.036023 2.180582 2.329663 2.483267 2.641394 2.804043 2.971216 3.142911 3.319129 3.499869 3.685133 3.874919 4.069228 4.268060 4.471414 4.679291 4.891691 5.108614 5.330060 5.556028 5.786519 6.021533 6.261070 6.505129 6.753712 7.006817 7.264444 7.526595 7.793268 8.064465 8.340183 8.620425 8.905190 9.194477 9.488287 9.786620 10.089475 10.396853 10.708754 11.025178 11.346125 11.671594",
    -- libinput's custom profile needs a separate scroll curve. This reproduces
    -- the previous adaptive finger-scroll gain (0.9 * 0.2968 * 1000/787.4 =
    -- 0.339243), so scroll_factor and the per-app scroll_touchpad rules above
    -- keep exactly the same feel.
    scroll_points = "1.0 0.0 0.339243"
})

-- matugen palette (hyprland colours), generated into custom/ so exp-update
-- cannot delete it; output path set in ~/.config/matugen/config.toml.
-- Loaded after hyprland/colors.lua and before custom.lok, so lok's border
-- colours still win.
pcall(require, "custom.colors")

-- lok style decoration overrides, generated by quickshell ii scripts/colors/lok/apply-lok.sh
pcall(require, "custom.lok")
