local xp, level, bonus, now = 545, 10, nil, 0
local scripts, text, visible = {}
local frame = setmetatable({}, {__index = function() return function() end end})
function frame:SetScript(key, f) scripts[key] = f end
function frame:CreateFontString() return self end
function frame:SetText(s) text = s end
function frame:GetStringWidth() return 100 end
function frame:Show() visible = true end
function frame:Hide() visible = false end
local controls, panel = {}
function CreateFrame(kind, _, parent)
    if parent == UIParent and not panel then return frame end
    local obj = setmetatable({}, {__index = frame})
    function obj:SetScript(key, fn) self[key] = fn end
    function obj:SetText(value) self.caption = value end
    if kind == "Button" then controls[#controls + 1] = obj end
    return obj
end
UIParent = {}
Settings = {
    RegisterCanvasLayoutCategory = function(p, name)
        assert(name == "Simple XP Tracker")
        panel = p
        return p
    end,
    RegisterAddOnCategory = function(p) assert(p == panel) end,
}
function UnitXP() return xp end
function UnitXPMax() return 5000 end
function UnitLevel() return level end
function GetXPExhaustion() return bonus end
function GetTime() return now end
function BreakUpLargeNumbers(n) return tostring(n) end
local locked = false
function InCombatLockdown() return locked end
local buffs = {}
C_UnitAuras = {GetAuraDataBySpellName = function(_, name) return buffs[name] end}
SlashCmdList = {}
local callbacks = {}
C_Timer = {
    After = function(delay, fn) callbacks[delay] = fn end,
}
local function timer()
    for _, delay in ipairs({0.25, 0.5}) do
        local fn = callbacks[delay]
        callbacks[delay] = nil
        if fn then fn() end
    end
end
assert(loadfile("SimpleXPTracker/SimpleXPTracker.lua"))("SimpleXPTracker")
local function fire(event, arg) scripts.OnEvent(frame, event, arg) end
local function check(s) assert(text:find(s, 1, true), text) end
local function noKills() assert(not text:find(" kill"), text) end
local function kill()
    fire("CHAT_MSG_COMBAT_XP_GAIN", "Wolf dies, you gain 115 experience.")
    xp = xp + 115
    fire("PLAYER_XP_UPDATE")
end
fire("ADDON_LOADED", "SimpleXPTracker")
fire("PLAYER_ENTERING_WORLD")
check("4455 XP")
noKills()
kill()
timer()
check("38 kills")
now, xp = 15, 744
fire("PLAYER_XP_UPDATE")
fire("CHAT_MSG_COMBAT_XP_GAIN", "You gain 84 experience.")
timer()
check("38 kills")
check("4256 XP")
now, xp = 30, 745
fire("PLAYER_XP_UPDATE")
timer()
check("37 kills")
check("26m")
assert(SLASH_SIMPLEXPTRACKER1 == "/sxp")
local cmd = SlashCmdList.SIMPLEXPTRACKER
cmd("time clock")
check("0:26")
cmd("time off")
assert(not text:find("c2deea"))
cmd("time hm")
now = 90
xp = 746
fire("PLAYER_XP_UPDATE")
timer()
check("1h 15m")
cmd("time minutes")
check("75m")
SimpleXPTrackerDB.x, SimpleXPTrackerDB.y = 12, 15
cmd("reset extra")
assert(SimpleXPTrackerDB.x == 12 and SimpleXPTrackerDB.y == 15)
cmd("  ReSeT  ")
assert(SimpleXPTrackerDB.x == nil and SimpleXPTrackerDB.y == nil)
assert(SimpleXPTrackerDB.time == "minutes")
cmd("  TIME   CLOCK  ")
check("1:15")
cmd("time minutes")
cmd("reset")
assert(SimpleXPTrackerDB.time == "minutes")
cmd("time hm")
now = 391
fire("UPDATE_EXHAUSTION")
check("1h 15m")
locked = true
fire("PLAYER_REGEN_DISABLED")
check("1h 15m")
locked = false
fire("PLAYER_REGEN_ENABLED")
timer()
check("1h 15m")
cmd("time clock")
check("1:15")
cmd("time hm")
controls, panel = {}, nil
assert(loadfile("SimpleXPTracker/SimpleXPTracker.lua"))("SimpleXPTracker")
fire("ADDON_LOADED", "SimpleXPTracker")
fire("PLAYER_ENTERING_WORLD")
check("1h 15m")
for i = 1, 3 do
    now, xp = now + 15, xp + 1
    fire("PLAYER_XP_UPDATE")
    timer()
    if i < 3 then check("1h 15m") end
end
check("17h 43m")
check("37 kills")
fire("PLAYER_ENTERING_WORLD")
fire("GROUP_ROSTER_UPDATE")
check("37 kills")
kill()
kill()
timer()
check("35 kills")
assert(SimpleXPTrackerDB.baseXP == 115)

-- Establish 100 XP per kill with exactly 100 kills left.
function UnitXPMax() return 11000 end
level, xp = 11, 900
fire("PLAYER_XP_UPDATE")
assert(not text:find("c2deea"))
local function award(amount, isKill)
    local prefix = isKill and "Wolf dies, you gain " or "You gain "
    fire("CHAT_MSG_COMBAT_XP_GAIN", prefix .. amount .. " experience.")
    xp = xp + amount
    fire("PLAYER_XP_UPDATE")
    timer()
end
award(100, true)
check("100 kills")
local function bonuses(food, sleep, pool)
    buffs["Well Fed"] = food and {applications = 0} or nil
    buffs["Well-Rested"] = sleep > 0 and {applications = sleep} or nil
    bonus = pool
    fire("UNIT_AURA", "player")
    fire("UPDATE_EXHAUSTION")
end
for _, row in ipairs({
    {true, 0, 0, 96}, {false, 1, 0, 100}, {false, 2, 0, 99},
    {false, 3, 0, 98}, {true, 3, 0, 93}, {false, 0, 10000, 50},
    {true, 0, 10000, 48}, {false, 3, 10000, 49}, {true, 3, 10000, 47},
    {false, 0, 2000, 90},
}) do
    bonuses(row[1], row[2], row[3])
    check("100 |cff66aaff(" .. row[4] .. ")")
end
panel.OnShow()
controls[1].OnClick()
assert(SimpleXPTrackerDB.time == "clock")
controls[2].OnClick()
check("100 kills")
controls[2].OnClick()
award(4000, false)
check("60 |cff66aaff(50)")
bonuses(false, 0, 0)
check("60 kills")
bonuses(true, 0, 0)
award(105, true)
assert(SimpleXPTrackerDB.baseXP == 100)
bonuses(true, 3, 2000)
award(216, true)
assert(SimpleXPTrackerDB.baseXP == 100)
bonuses(false, 0, 60)
award(130, true)
assert(SimpleXPTrackerDB.baseXP == 100)
bonuses(false, 0, 0)
level, xp = 12, 1
fire("PLAYER_XP_UPDATE")
check("110 kills")
assert(visible and not text:find("c2deea"))
for _, case in ipairs({{true, 0, 0, 105}, {false, 3, 0, 107}, {false, 0, 2000, 100}, {true, 3, 2000, 93}}) do
    bonuses(case[1], case[2], case[3])
    local expected = "110 |cff66aaff(" .. case[4] .. ")"
    check(expected)
    locked = true
    fire("PLAYER_REGEN_DISABLED")
    bonuses(false, 0, nil)
    fire("UPDATE_EXHAUSTION")
    check(expected)
    locked = false
    fire("PLAYER_REGEN_ENABLED")
    timer()
    check("110 kills")
end
bonuses(true, 0, 0)
locked = true
fire("PLAYER_REGEN_DISABLED")
bonuses(false, 0, nil)
award(105, true)
check("109 |cff66aaff(104)")
locked = false
fire("PLAYER_REGEN_ENABLED")
timer()
check("109 kills")
xp = 11000
fire("PLAYER_XP_UPDATE")
timer()
assert(not visible)
-- Exercise repeated window rollover at a constant rate.
level, xp = 13, 0
fire("PLAYER_XP_UPDATE")
for i = 1, 3600 do
    now = now + 1
    award(1, false)
end
check("2:04")
assert(SimpleXPTrackerDB.etaSeconds == 7400)
now = now + 3600
award(1, false)
check("2:04")
SimpleXPTrackerDB = {baseXP = 0, time = "unknown", etaSeconds = -1, x = "bad"}
controls, panel = {}, nil
assert(loadfile("SimpleXPTracker/SimpleXPTracker.lua"))("SimpleXPTracker")
fire("ADDON_LOADED", "SimpleXPTracker")
fire("PLAYER_ENTERING_WORLD")
assert(SimpleXPTrackerDB.time == "hm" and not SimpleXPTrackerDB.x and not SimpleXPTrackerDB.etaSeconds)
noKills()
panel.OnShow()
local function click(title)
    for _, button in ipairs(controls) do
        if button.caption:sub(1, #title) == title then button.OnClick() return end
    end
    error("Missing control " .. title)
end
click("Compact numbers")
check("7.4k XP")
assert(SimpleXPTrackerDB.profile == "Custom")
click("Remaining XP")
assert(not visible)
click("Restore display defaults")
assert(visible)
check((UnitXPMax() - xp) .. " XP")
click("Profile")
assert(SimpleXPTrackerDB.tip == "Detailed")
local tip = {}
GameTooltip = {
    SetOwner = function(_, owner) tip.owner = owner end,
    IsOwned = function(_, owner) return tip.owner == owner end,
    SetText = function() end,
    AddDoubleLine = function(_, key, value) tip[key] = value end,
    AddLine = function() end,
    Show = function() tip.open = true end,
    Hide = function() tip.open = false end,
}
now = now + 15
award(10, false)
now = now + 15
award(10, false)
now = now + 15
award(10, false)
scripts.OnEnter(frame)
assert(tip.open and tip["Last pace"] == "2400 XP/hr")
scripts.OnLeave(frame)
assert(not tip.open)
click("Profile")
scripts.OnEnter(frame)
assert(not tip.open)
function IsShiftKeyDown() return true end
local moved = false
function frame:StartMoving() moved = true end
click("Lock position")
scripts.OnDragStart(frame)
scripts.OnDragStop(frame)
assert(not moved)
click("Lock position")
scripts.OnDragStart(frame)
assert(moved)
-- Keep the average local to a level and instance. Quest XP only reduces the gap.
local zone = "none"
function GetInstanceInfo() return "Test", zone, 1, nil, nil, nil, nil, 71 end
level, xp, bonus, buffs = 14, 0, nil, {}
fire("PLAYER_ENTERING_WORLD")
click("Estimate")
assert(SimpleXPTrackerDB.window == 5)
award(100, true)
award(80, true)
check("~121 kills")
award(20, false)
check("~120 kills")
for i = 1, 4 do award(80, true) end
check("~131 kills")
fire("PLAYER_ENTERING_WORLD")
check("~131 kills")
zone = "party"
fire("PLAYER_ENTERING_WORLD")
noKills()
award(100, true)
check("~104 kills")
level, xp = 15, 0
fire("PLAYER_XP_UPDATE")
noKills()
for _, size in ipairs({10, 25}) do
    click("Estimate")
    assert(SimpleXPTrackerDB.window == size)
    award(200, true)
    for i = 1, size do award(100, true) end
    check("~" .. math.ceil((11000 - xp) / 100) .. " kills")
end
controls, panel = {}, nil
assert(loadfile("SimpleXPTracker/SimpleXPTracker.lua"))("SimpleXPTracker")
fire("ADDON_LOADED", "SimpleXPTracker")
fire("PLAYER_ENTERING_WORLD")
assert(SimpleXPTrackerDB.window == 25)
noKills()
click("Estimate")
assert(SimpleXPTrackerDB.window == 1)
check("71 kills")
print("Widget checks passed")
