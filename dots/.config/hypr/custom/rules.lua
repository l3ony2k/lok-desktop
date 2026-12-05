-- Workspace group 1 (1-10) -> internal display (eDP-1)
for i = 1, 10 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor = "eDP-1",
        default = (i == 1)
    })
end

-- Workspace group 2 (11-20) -> external display (HDMI-A-1)
for i = 11, 20 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor = "HDMI-A-1",
        default = (i == 11)
    })
end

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
