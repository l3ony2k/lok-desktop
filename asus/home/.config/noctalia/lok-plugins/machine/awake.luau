--!nonstrict
-- Left: Auto <-> Awake (1 h), like the ii tile. Right: level and duration.
local mode = "auto"
local function render(v)
  if type(v) ~= "table" then return end
  mode = v.mode
  shortcut.setLabel(if mode == "screen" then `Screen {v.left}` elseif mode == "awake" then `Awake {v.left}` else "Awake")
  shortcut.setIcon("coffee")
  shortcut.setActive(mode ~= "auto")
  shortcut.setEnabled(true)
end
render(noctalia.state.get("awake") or { mode = "auto", left = "" })
noctalia.state.watch("awake", render)

function onClick()
  noctalia.state.set("command", { kind = "awake", args = { "mode", if mode == "auto" then "awake" else "auto" }, n = noctalia.nowMs() })
end
function onRightClick()
  noctalia.togglePanel("lok/machine:awake-panel")
end
