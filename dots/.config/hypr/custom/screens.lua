-- Ten workspaces per screen, by role (2026-12-27): the laptop panel has 1-10, the first external screen
-- 11-20, the second 21-30, whatever the model or socket. When a screen goes away its workspaces move to
-- free numbers on the remaining one; when a screen takes that role again they go back, layout included.
-- Windows opened or moved elsewhere in the meantime stay where they are.
local M = {}
local SIZE = workspaceGroupSize or 10
local PANEL = "^eDP"
local WAIT = 1000 -- ms after the last plug event; a flickering link should not shuffle windows
local SCRATCH = 901 -- parking numbers for empty workspaces that are in the way
local SIG = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "x"
local RUN = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/lok-screens-" .. SIG .. ".lua" -- gone at logout
local ORDER = (os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/lok-displays/order.lua"

local function load_table(path)
    local f = io.open(path, "r")
    if not f then return {} end
    local fn = load(f:read("a"), path, "t", {})
    f:close()
    local ok, t = pcall(fn or function() end)
    return ok and type(t) == "table" and t or {}
end

local function dump(v)
    if type(v) ~= "table" then return type(v) == "string" and ("%q"):format(v) or tostring(v) end
    local o = {}
    for k, x in pairs(v) do o[#o + 1] = "[" .. dump(k) .. "] = " .. dump(x) end
    table.sort(o)
    return "{ " .. table.concat(o, ",\n") .. " }"
end

local function save_table(path, t)
    local f = io.open(path .. ".new", "w")
    if not f then return end
    f:write("return " .. dump(t) .. "\n")
    f:close()
    os.rename(path .. ".new", path)
end

-- slots: screen -> group (0 = 1-10); moved: window -> { from, to }; last: group -> workspace shown last
local state = load_table(RUN)
state.slots, state.moved, state.last = state.slots or {}, state.moved or {}, state.last or {}

local function slot_of(id) return math.floor((id - 1) / SIZE) end
local function ours(id) return id and id >= 1 and id <= 10 * SIZE end
local function addr(w) return (w.address:find("^0x") and "" or "0x") .. w.address end
local function run(d) return hl.dispatch(d) end

local function screens()
    local out, seen = {}, {}
    for _, m in ipairs(hl.get_monitors()) do
        if m.enabled ~= false and not m.is_mirror then
            local d = m.description
            local key = d and d ~= "" and "desc:" .. d or m.name
            if seen[key] then key = m.name end -- two alike: only the socket tells them apart
            seen[key] = true
            out[#out + 1] = { key = key, name = m.name, x = m.x or 0, y = m.y or 0, panel = m.name:find(PANEL) ~= nil }
        end
    end
    return out
end

-- A screen that stays connected keeps its group. New ones take the lowest free group, in the order
-- remembered for this set of screens, else left to right.
local function assign(list)
    local set, slots, used, fresh = {}, {}, {}, {}
    for _, s in ipairs(list) do
        if not s.panel then set[#set + 1] = s.key end
    end
    table.sort(set)
    local setkey, known = table.concat(set, " + "), load_table(ORDER)
    local rank = known[setkey] or {}
    for _, s in ipairs(list) do
        local old = state.slots[s.key]
        if s.panel then slots[s.key] = 0
        elseif old and old > 0 and not used[old] then slots[s.key] = old
        else fresh[#fresh + 1] = s end
        s.new = old == nil
        if slots[s.key] then used[slots[s.key]] = true end
    end
    table.sort(fresh, function(a, b)
        local ra, rb = rank[a.key] or 99, rank[b.key] or 99
        if ra ~= rb then return ra < rb end
        if a.x ~= b.x then return a.x < b.x end
        if a.y ~= b.y then return a.y < b.y end
        return a.name < b.name
    end)
    for _, s in ipairs(fresh) do
        local n = 1
        while used[n] do n = n + 1 end
        slots[s.key], used[n] = n, true
    end
    if #set > 1 and not known[setkey] then
        known[setkey] = {}
        for _, k in ipairs(set) do known[setkey][k] = slots[k] end
        os.execute("mkdir -p '" .. ORDER:match("(.*)/") .. "'")
        save_table(ORDER, known)
    end
    return slots
end

local function windows_by_workspace()
    local out = {}
    for _, w in ipairs(hl.get_windows()) do
        local id = w.workspace and w.workspace.id
        if ours(id) then
            out[id] = out[id] or {}
            table.insert(out[id], addr(w))
        end
    end
    return out
end

local function exists(id)
    for _, w in ipairs(hl.get_workspaces()) do if w.id == id then return true end end
    return false
end

local function renumber(from, to) -- `to` must hold no windows; keeps the tiling
    if exists(to) then
        local n = SCRATCH
        while exists(n) do n = n + 1 end
        run(hl.dsp.workspace.change_id({ workspace = tostring(to), id = n }))
    end
    run(hl.dsp.workspace.change_id({ workspace = tostring(from), id = to }))
end

local function send(list, to)
    for _, a in ipairs(list) do
        run(hl.dsp.window.move({ workspace = tostring(to), follow = false, window = "address:" .. a }))
    end
end

local function go_back(at) -- at: group -> screen
    local byspace = windows_by_workspace()
    local where = {}
    for id, list in pairs(byspace) do for _, a in ipairs(list) do where[a] = id end end
    local back = {}
    for a, r in pairs(state.moved) do
        if where[a] ~= r.to then state.moved[a] = nil -- closed, or the user moved it
        elseif at[slot_of(r.from)] then
            back[r.to] = back[r.to] or {}
            back[r.to][r.from] = back[r.to][r.from] or {}
            table.insert(back[r.to][r.from], a)
            state.moved[a] = nil
        end
    end
    for to, origins in pairs(back) do
        for from, list in pairs(origins) do
            local busy = windows_by_workspace()
            if #list == #(busy[to] or {}) and not busy[from] then renumber(to, from)
            else send(list, from) end
        end
    end
end

local function take_in(at, base)
    local byspace, ids = windows_by_workspace(), {}
    for id in pairs(byspace) do if not at[slot_of(id)] then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local busy, target = windows_by_workspace(), nil
        for i = 1, SIZE do
            if not busy[base * SIZE + i] then target = base * SIZE + i break end
        end
        for _, a in ipairs(byspace[id]) do
            state.moved[a] = { from = (state.moved[a] or {}).from or id, to = target or (base + 1) * SIZE }
        end
        if target then renumber(id, target) else send(byspace[id], (base + 1) * SIZE) end
    end
end

local function sync()
    local list = screens()
    if #list == 0 then return end
    local slots = assign(list)
    local at, base = {}, 99
    for _, s in ipairs(list) do
        s.slot = slots[s.key]
        at[s.slot] = s
        base = math.min(base, s.slot)
        if not M.bound or M.bound[s.slot] ~= s.key then
            for i = 1, SIZE do
                hl.workspace_rule({ workspace = tostring(s.slot * SIZE + i), monitor = s.key, default = i == 1 })
            end
        end
    end
    M.bound = {}
    for _, s in ipairs(list) do M.bound[s.slot] = s.key end

    local focused, cursor, window = hl.get_active_monitor(), hl.get_cursor_pos(), hl.get_active_window()
    local touched = false
    go_back(at)
    take_in(at, base)
    for _, w in ipairs(hl.get_workspaces()) do
        local s = ours(w.id) and at[slot_of(w.id)]
        if s and w.monitor and w.monitor.name ~= s.name then
            run(hl.dsp.workspace.move({ workspace = tostring(w.id), monitor = s.name }))
        end
    end
    -- every screen shows a workspace of its own group
    local busy = windows_by_workspace()
    for _, s in ipairs(list) do
        local cur = hl.get_active_workspace(s.name)
        local id = cur and cur.id
        if not ours(id) or slot_of(id) ~= s.slot or (s.new and not busy[id]) then
            local want = state.last[s.slot]
            if not (want and busy[want]) then
                want = nil
                for i = SIZE, 1, -1 do if busy[s.slot * SIZE + i] then want = s.slot * SIZE + i end end
            end
            want = want or s.slot * SIZE + 1
            if want ~= id then
                run(hl.dsp.focus({ monitor = s.name }))
                run(hl.dsp.focus({ workspace = tostring(want) }))
                touched = true
            end
        end
    end
    if touched and focused and hl.get_monitor(focused.name) then
        run(hl.dsp.focus({ monitor = focused.name }))
        if window and window.workspace and window.workspace.visible then
            run(hl.dsp.focus({ window = "address:" .. addr(window) }))
        end
        if cursor then run(hl.dsp.cursor.move({ x = cursor.x, y = cursor.y })) end
    end
    state.slots = slots
    save_table(RUN, state)
end

-- Super+number: the number on the screen in use, even if it shows a stray workspace.
function workspace_in_group(i)
    local ws = hl.get_active_workspace()
    local m = ws and ws.monitor
    local slot
    if m then
        for _, s in ipairs(screens()) do
            if s.name == m.name then slot = state.slots[s.key] end
        end
    end
    return (slot or (ws and ours(ws.id) and slot_of(ws.id)) or 0) * SIZE + i
end

local turn = 0
local function soon()
    turn = turn + 1
    local mine = turn
    hl.timer(function()
        if mine ~= turn then return end
        local ok, err = pcall(sync)
        if not ok then
            hl.notification.create({ text = "Workspaces: " .. tostring(err), duration = 8000 })
        end
    end, { timeout = WAIT, type = "oneshot" })
end

hl.on("monitor.added", soon)
hl.on("monitor.removed", soon)
hl.on("config.reloaded", soon)
hl.on("workspace.active", function(w)
    if not (w and ours(w.id) and w.monitor) then return end
    for key, slot in pairs(state.slots) do
        if slot == slot_of(w.id) and M.bound and M.bound[slot] == key then state.last[slot] = w.id end
    end
end)
return M
