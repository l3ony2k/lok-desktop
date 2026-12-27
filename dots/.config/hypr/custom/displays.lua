-- Remembers one display layout per set of connected screens (2026-12-27).
-- nwg-displays (Settings > Displays) writes only the screens connected right now to ../monitors.lua,
-- so saving at the office would drop the layout from home. This keeps a copy of each layout, keyed by
-- the screens' model and serial (not DP-1..DP-4, which only say which socket is used), and applies the
-- matching one when screens come and go. Data: ~/.local/state/lok-displays/layouts.lua
local M = {}
local HOME = os.getenv("HOME")
local FILE = (os.getenv("XDG_CONFIG_HOME") or HOME .. "/.config") .. "/hypr/monitors.lua"
local DIR = (os.getenv("XDG_STATE_HOME") or HOME .. "/.local/state") .. "/lok-displays"
local STORE = DIR .. "/layouts.lua"
local KEEP_AFTER = 15000 -- ms; longer than the tool's 10 s "Keep / revert" countdown

local function read(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    return s
end

local function sel(m) -- how a screen is named in rules
    local d = m.description
    return (d and d ~= "") and ("desc:" .. d) or m.name
end

local function connected() -- key, name -> selector
    local list, names = {}, {}
    for _, m in ipairs(hl.get_monitors({ all = true })) do
        list[#list + 1] = sel(m)
        names[m.name], names[sel(m)] = sel(m), sel(m)
    end
    table.sort(list)
    return table.concat(list, " + "), names, #list
end

local function rules_in(text) -- the hl.monitor{} calls of a monitors.lua, without running them
    local out = {}
    local fn = load(text, "monitors", "t", { hl = { monitor = function(r) out[#out + 1] = r end } })
    if not fn or not pcall(fn) then return {} end
    return out
end

local function store()
    local fn = load(read(STORE) or "return {}", "layouts", "t", {})
    local ok, t = pcall(fn or function() return {} end)
    return ok and type(t) == "table" and t or {}
end

local function save(t)
    os.execute("mkdir -p '" .. DIR .. "'")
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys)
    local o = { "-- Written by hypr/custom/displays.lua: one layout per set of screens. Delete to forget.", "return {" }
    for _, k in ipairs(keys) do
        o[#o + 1] = ("  [%q] = {"):format(k)
        for _, r in ipairs(t[k]) do
            local p, f = {}, {}
            for name in pairs(r) do f[#f + 1] = name end
            table.sort(f)
            for _, name in ipairs(f) do
                local v = r[name]
                p[#p + 1] = name .. " = " .. (type(v) == "string" and ("%q"):format(v) or tostring(v))
            end
            o[#o + 1] = "    { " .. table.concat(p, ", ") .. " },"
        end
        o[#o + 1] = "  },"
    end
    o[#o + 1] = "}\n"
    local f = io.open(STORE .. ".new", "w")
    if not f then return end
    f:write(table.concat(o, "\n"))
    f:close()
    os.rename(STORE .. ".new", STORE)
end

-- monitors.lua as a layout for the screens connected now, or nil if it was saved for other screens
local function current_file()
    local text = read(FILE)
    if not text then return nil end
    local key, names, n = connected()
    local out, seen, count = {}, {}, 0
    for _, r in ipairs(rules_in(text)) do
        local s = names[r.output]
        if not s then return nil, key, text end
        if not seen[s] then seen[s] = true; count = count + 1 end
        r.output = s
        out[#out + 1] = r
    end
    return count == n and out or nil, key, text
end

local function sync()
    local layout, key = current_file()
    -- Also when monitors.lua matches: another layout may have been applied since it was loaded.
    for _, r in ipairs(layout or store()[key or connected()] or {}) do hl.monitor(r) end
end

local function remember(text)
    local layout, key, now = current_file()
    if not layout or now ~= text then return end -- reverted, changed again, or other screens
    local t = store()
    t[key] = layout
    save(t)
    -- Name the screens in monitors.lua by model too: a rule for "DP-4" would also hit another screen
    -- plugged into that socket later. The reload this causes finds nothing left to change.
    local _, names = connected()
    local fixed = text:gsub('(output = ")([^"]+)(")', function(x, n, y) return x .. (names[n] or n) .. y end)
    if fixed ~= text then
        local f = io.open(FILE, "w")
        if f then f:write(fixed); f:close() end
    end
end

local pending = false
local function soon()
    if pending then return end
    pending = true
    hl.timer(function() pending = false; pcall(sync) end, { timeout = 400, type = "oneshot" })
end

hl.on("monitor.added", soon)
hl.on("monitor.removed", soon)
hl.on("config.reloaded", function()
    soon()
    local text = read(FILE)
    if text then hl.timer(function() pcall(remember, text) end, { timeout = KEEP_AFTER, type = "oneshot" }) end
end)
return M
