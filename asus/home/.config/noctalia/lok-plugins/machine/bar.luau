--!nonstrict
local function render(v)
  local on = type(v) == "table" and v.mode ~= "auto"
  barWidget.setVisible(on)
  if on then
    barWidget.setGlyph("coffee")
    barWidget.setTooltip(`{if v.mode == "screen" then "Screen on" else "Awake"} · {v.left}`)
  end
end
render(noctalia.state.get("awake"))
noctalia.state.watch("awake", render)

function onClick()
  noctalia.togglePanel("lok/machine:awake-panel")
end
