-- Workspace group 1 (1-10) -> internal display (eDP-1)
for i = 1, 10 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor = "eDP-1",
        default = (i == 1)
    })
end

-- Group 2 (11-20) has no rule on purpose (2026-12-27): 1-10 belong to the laptop panel, so any external
-- monitor starts on the first free one, 11. The old rule tied 11-20 to HDMI-A-1, which sent USB-C
-- monitors (DP-*) to 21-30.

-- Noctalia (2026-12-06, used when lok-shell runs it instead of ii). Harmless while ii runs.
-- Noctalia animates its own layers; Hyprland's layer animation on top of it glitches.
hl.layer_rule({
    name = "noctalia-no-anim",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    no_anim = true,
})
-- Settings window floats, sized like a dialog.
hl.window_rule({
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size = "monitor_w*0.5625 monitor_h*0.85",
})

-- Settings > Displays opens this; tiled it would sit behind the floating settings window.
hl.window_rule({
    match = { class = "nwg-displays" },
    float = true,
    center = true,
    size = "monitor_w*0.8 monitor_h*0.85",
})
