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
