--!nonstrict
-- Click: 60 -> 80 -> 100 % (no limit). The helper saves the choice for the next boot.
local function render(v)
  local limit = if type(v) == "table" then v.limit else 0
  shortcut.setLabel(if limit == 0 then "Limit" elseif limit >= 100 then "No limit" else `Limit {limit}%`)
  shortcut.setIcon("battery-charging")
  shortcut.setActive(limit > 0 and limit < 100)
  shortcut.setEnabled(limit > 0)
end
render(noctalia.state.get("charge"))
noctalia.state.watch("charge", render)

function onClick()
  noctalia.state.set("command", { kind = "charge", args = { "cycle" }, n = noctalia.nowMs() })
end
