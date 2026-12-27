--!nonstrict
-- The ii Awake dialog (level, what it means now, duration; in Auto, picking a duration starts Awake)
-- plus the battery charge limit.
local LEVELS = { { "auto", "Auto" }, { "awake", "Awake" }, { "screen", "Screen on" } }
local HOURS = { 1, 2, 4, 8, 12, 0 }

local function send(...)
  noctalia.state.set("command", { kind = "awake", args = { ... }, n = noctalia.nowMs() })
end

local function effect(v)
  if v.mode == "screen" then return "Never sleeps, and the screen stays on and unlocked. Lid closed: locks, keeps running." end
  if v.mode == "awake" then return "Never sleeps, even on battery. Locks after 5 min, screen off after 10 min. Lid closed: locks, keeps running." end
  if v.plugged then return "Plugged in: does not sleep. Locks after 5 min, screen off after 10 min. Lid closed: locks, keeps running." end
  return "On battery: locks after 5 min, screen off after 10 min, sleeps after 15 min. Lid closed: sleeps."
end

local function segment(key, text, selected, onClick)
  return ui.button({ key = key, text = text, variant = if selected then "primary" else "outline", controlSize = "sm",
    flexGrow = 1, width = 118, onClick = onClick })
end

local function render()
  local v = noctalia.state.get("awake") or { mode = "auto", left = "", hours = 1, plugged = true }
  local levels, rows, row = {}, {}, {}
  for _, l in LEVELS do
    table.insert(levels, segment(l[1], l[2], v.mode == l[1], function() send("mode", l[1]) end))
  end
  for i, h in HOURS do
    table.insert(row, segment(`h{h}`, if h == 0 then "∞" else `{h} h`, v.mode ~= "auto" and v.hours == h,
      function() send("start", tostring(h)) end))
    if i % 3 == 0 then table.insert(rows, ui.row({ gap = 4 }, row)); row = {} end
  end
  local limit = (noctalia.state.get("charge") or { limit = 0 }).limit
  local limits = {}
  for _, n in { 60, 80, 100 } do
    table.insert(limits, segment(`c{n}`, if n == 100 then "No limit" else `{n}%`, limit == n, function()
      noctalia.state.set("command", { kind = "charge", args = { "set", tostring(n) }, n = noctalia.nowMs() })
    end))
  end
  panel.render(ui.column({ flexGrow = 1, gap = 12, align = "stretch" }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "coffee", size = 18, color = "on_surface" }),
      ui.label({ text = "Awake", fontSize = 15, fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
    }),
    ui.separator({}),
    ui.label({ text = "When I walk away", color = "on_surface_variant" }),
    ui.row({ gap = 4 }, levels),
    ui.column({ minHeight = 52, align = "stretch", justify = "start" }, { -- fixed, so nothing moves under the pointer
      ui.label({ text = effect(v), color = "on_surface_variant", fontSize = 12, maxLines = 4 }),
    }),
    ui.label({ text = if v.mode == "auto" then "Stay awake for" elseif v.endless then "No time limit" else `Back to Auto in {v.left}`,
      color = "on_surface_variant" }),
    ui.column({ gap = 4, align = "stretch" }, rows),
    ui.separator({}),
    ui.label({ text = "Stop charging at", color = "on_surface_variant" }),
    ui.row({ gap = 4 }, limits),
  }))
end

noctalia.state.watch("awake", render)
noctalia.state.watch("charge", render)
function onOpen(_context) render() end
