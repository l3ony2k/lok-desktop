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

-- Touchpad scrolling is the same in every program: finger -> scroll_points curve at the bottom
-- (macOS speed) -> per-toolkit correction in scroll.lua -> program.
require("custom.scroll").setup()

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
            -- Shells (layer surfaces) and 1:1 programs; the others are corrected in scroll.lua.
            scroll_factor = require("custom.scroll").speed,
            -- As on the Mac: a tap ends at once instead of waiting for a possible tap-drag.
            tap_and_drag = false,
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

-- Pointer and scroll curves of the user's MacBook (tracking speed 2.0, scroll speed 0.3125), measured there
-- 2026-12-27 and converted to this pad (31.15 units/mm) and panel (302 mm, scale 1.6). Pointer: a swipe
-- crosses the same share of the screen; scroll: the same number of text lines.
--   finger mm/s        10    40   120   250
--   cursor  mm/mm    0.87  1.76  4.19  8.25
--   content mm/mm    2.47  1.22  1.30  1.97
-- Custom profiles ignore `sensitivity`. Regenerate with asus/touchpad-curves.py points
-- (needed again if the panel scale changes).
hl.device({
    name = "elan-touchpad",
    accel_profile = "custom 0.1646 0.000000 0.020298 0.049399 0.087322 0.134086 0.189712 0.254219 0.327627 0.409954 0.501222 0.601448 0.710653 0.828857 0.956079 1.092338 1.237654 1.392047 1.555536 1.728141 1.909881 2.100776 2.300845 2.510109 2.728586 2.956297 3.193260 3.439496 3.695023 3.959862 4.234032 4.517553 4.810444 5.112725 5.424415 5.745534 6.076101 6.416136 6.765659 7.124690 7.493247 7.871350 8.259019 8.656274 9.063134 9.479618 9.905747 10.341539 10.787015 11.242193 11.707094 12.181737 12.666142 13.160328 13.664314 14.178121 14.701768 15.235274 15.778659 16.331943 16.895145 17.468285 18.051382 18.644452 19.242248",
    scroll_points = "0.1646 0.000000 0.069148 0.134819 0.163957 0.185119 0.209994 0.231006 0.248806 0.270981 0.301600 0.331877 0.361846 0.391536 0.420970 0.450168 0.479146 0.520299 0.564083 0.608511 0.653546 0.699156 0.745314 0.791992 0.839167 0.886817 0.934923 0.983466 1.040064 1.104948 1.170758 1.237461 1.305026 1.373428 1.442638 1.512633 1.583389 1.654886 1.727101 1.800017 1.873614 1.947875 2.022783 2.104717 2.198638 2.293566 2.389478 2.486353 2.584168 2.682906 2.782545 2.883068 2.984457 3.086695 3.189765 3.293653 3.398342 3.503819 3.610069 3.717078 3.824835 3.933325 4.047888 4.170085 4.293175"
})

-- matugen palette (hyprland colours), generated into custom/ so exp-update
-- cannot delete it; output path set in ~/.config/matugen/config.toml.
-- Loaded after hyprland/colors.lua and before custom.lok, so lok's border
-- colours still win.
pcall(require, "custom.colors")

-- lok style decoration overrides, generated by quickshell ii scripts/colors/lok/apply-lok.sh
pcall(require, "custom.lok")
