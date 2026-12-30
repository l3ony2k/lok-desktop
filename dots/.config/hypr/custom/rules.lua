-- Workspace group 1 (1-10) -> internal display (eDP-1)
for i = 1, 10 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor = "eDP-1",
        default = (i == 1)
    })
end

-- The other groups follow the connected screens: custom/screens.lua.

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

-- A lone tiled or maximized window needs no focus border. Floating windows and the scratchpad keep theirs.
for i, ws in ipairs({ "w[tv1]s[false]", "f[1]s[false]" }) do
    hl.window_rule({
        name = "lone-window-no-border-" .. i,
        match = { float = false, workspace = ws },
        border_size = 0,
    })
end

-- Luciole's Open/Save windows for other programs (portal) float, sized like the KDE ones were.
hl.window_rule({
    match = { class = "dev.noctalia.luciole-chooser" },
    float = true,
    center = true,
    size = "monitor_w*0.6 monitor_h*0.65",
})
