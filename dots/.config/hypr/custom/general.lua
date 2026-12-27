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

-- Pointer and scroll curves of the user's MacBook (2026-12-27): tracking speed 2.0, scroll speed
-- 0.3125, from Apple's own curve tables, converted to this pad (31.15 units/mm) and panel (302 mm,
-- scale 1.6) so the cursor and the content travel the same millimetres as on the Mac.
--   finger mm/s        10    40   120   250
--   cursor  mm/mm    0.99  2.01  4.77  9.40
--   content mm/mm    0.82  1.20  2.20  3.76
-- Custom profiles ignore `sensitivity`. Regenerate with asus/touchpad-curves.py points
-- (needed again if the panel scale changes).
hl.device({
    name = "elan-touchpad",
    accel_profile = "custom 0.1646 0.000000 0.023121 0.056269 0.099466 0.152734 0.216096 0.289574 0.373191 0.466968 0.570928 0.685093 0.809486 0.944129 1.089043 1.244252 1.409778 1.585643 1.771869 1.968478 2.175493 2.392937 2.620831 2.859197 3.108059 3.367437 3.637356 3.917836 4.208901 4.510572 4.822871 5.145822 5.479446 5.823766 6.178803 6.544581 6.921122 7.308447 7.706579 8.115541 8.535354 8.966041 9.407625 9.860127 10.323570 10.797976 11.283367 11.779766 12.287196 12.805677 13.335233 13.875886 14.427658 14.990572 15.564649 16.149913 16.746384 17.354087 17.973042 18.603273 19.244801 19.897649 20.561839 21.237389 21.918322",
    scroll_points = "0.1646 0.000000 0.021337 0.046382 0.075133 0.107591 0.143756 0.183627 0.227206 0.274491 0.325484 0.380183 0.438589 0.500702 0.566522 0.636049 0.709282 0.786223 0.866870 0.951225 1.039286 1.131054 1.226529 1.325710 1.428599 1.535194 1.645497 1.759506 1.877222 1.998645 2.123775 2.252612 2.385155 2.521406 2.661363 2.805028 2.952399 3.103477 3.258262 3.416753 3.578952 3.744857 3.913492 4.082266 4.251039 4.419813 4.588587 4.757360 4.926134 5.094907 5.263681 5.432455 5.601228 5.770002 5.938776 6.107549 6.276323 6.445096 6.613870 6.782644 6.951417 7.120191 7.288964 7.457738 7.626512"
})

-- matugen palette (hyprland colours), generated into custom/ so exp-update
-- cannot delete it; output path set in ~/.config/matugen/config.toml.
-- Loaded after hyprland/colors.lua and before custom.lok, so lok's border
-- colours still win.
pcall(require, "custom.colors")

-- lok style decoration overrides, generated by quickshell ii scripts/colors/lok/apply-lok.sh
pcall(require, "custom.lok")
