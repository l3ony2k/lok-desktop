--!nonstrict
-- Reads the state files and publishes them; also runs the commands. No process is started for reading.
local RUN = noctalia.getenv("XDG_RUNTIME_DIR") or "/run/user/1000"
local BAT = "/sys/class/power_supply/BAT0/"
local AWAKE = noctalia.expandPath("~/.local/bin/awake")

local function line(path)
  local s = noctalia.readFile(path)
  return if s then noctalia.string.trim(s) else nil
end

-- "0:59", or "∞" without an end; same rounding as ii
local function left(untilMs)
  if untilMs <= 0 then return "∞" end
  local m = math.max(0, math.ceil((untilMs - noctalia.nowMs()) / 60000))
  return if m >= 60 then string.format("%d:%02d", m // 60, m % 60) else `{m}m`
end

local function readAwake()
  local v = noctalia.json.decode(noctalia.readFile(RUN .. "/awake.json") or "")
  if type(v) ~= "table" or type(v.mode) ~= "string" then
    if noctalia.state.get("awake") then return end -- caught half-written: keep the last state
    v = { mode = "auto", ["until"] = 0, hours = 1 }
  end
  local ends = tonumber(v["until"]) or 0
  noctalia.state.set("awake", {
    mode = v.mode,
    hours = tonumber(v.hours) or 1,
    left = if v.mode == "auto" then "" else left(ends),
    endless = ends <= 0,
    plugged = line("/sys/class/power_supply/AC/online") == "1",
  })
end

local function readCharge()
  noctalia.state.set("charge", { limit = tonumber(line(BAT .. "charge_control_end_threshold") or "") or 0 })
end

function update()
  readAwake()
  readCharge()
end

local function failed(title, r)
  if r.exitCode ~= 0 then noctalia.notifyError(title, noctalia.string.trim(r.stderr)) end
end

noctalia.state.watch("command", function(c)
  if type(c) ~= "table" then return end
  if c.kind == "awake" then
    noctalia.runAsync({ AWAKE, table.unpack(c.args) }, function(r)
      failed("Awake did not change", r)
      readAwake()
    end)
  elseif c.kind == "charge" then
    noctalia.runAsync({ "sudo", "-n", "/usr/local/bin/battery-limit", table.unpack(c.args) }, function(r)
      failed("Charge limit did not change", r)
      readCharge()
    end)
  end
end)

noctalia.runAsync({ AWAKE, "init" }, readAwake)
noctalia.setUpdateInterval(2000)
update()
