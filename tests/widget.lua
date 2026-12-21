local xp, level, bonus, now = 545, 10, nil, 0
local scripts, timer, expire, text, visible = {}
local frame = setmetatable({}, {__index = function() return function() end end})
function frame:SetScript(key, f) scripts[key] = f end
function frame:CreateFontString() return self end
function frame:SetText(s) text = s end
function frame:GetStringWidth() return 100 end
function frame:Show() visible = true end
function frame:Hide() visible = false end
function CreateFrame() return frame end
function UnitXP() return xp end
function UnitXPMax() return 5000 end
function UnitLevel() return level end
function GetXPExhaustion() return bonus end
function GetTime() return now end
function BreakUpLargeNumbers(n) return tostring(n) end
local buffs = {}
C_UnitAuras = {GetAuraDataBySpellName = function(_, name) return buffs[name] end}
SlashCmdList = {}
C_Timer = {
    After = function(_, f) timer = f end,
    NewTimer = function(_, f) expire = f; return {Cancel = function() expire = nil end} end,
}
assert(loadfile("XPInsight/XPInsight.lua"))("XPInsight")
local function fire(event, arg) scripts.OnEvent(frame, event, arg) end
local function check(s) assert(text:find(s, 1, true), text) end
local function noKills() assert(not text:find(" kill"), text) end
local function kill()
    fire("CHAT_MSG_COMBAT_XP_GAIN", "Wolf dies, you gain 115 experience.")
    xp = xp + 115
    fire("PLAYER_XP_UPDATE")
end
fire("ADDON_LOADED", "XPInsight")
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
local cmd = SlashCmdList.XPINSIGHT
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
cmd("reset")
assert(XPInsightDB.time == "minutes")
cmd("time hm")
now = 391
expire()
assert(not text:find("26m") and not expire)
bonus = 100
fire("UPDATE_EXHAUSTION")
noKills()
kill()
timer()
check("36 kills")
bonus = nil
fire("UPDATE_EXHAUSTION")
noKills()
kill()
kill()
timer()
noKills()
kill()
timer()
fire("GROUP_ROSTER_UPDATE")
noKills()
for _, name in ipairs({"Well Fed", "Well-Rested"}) do
    kill()
    timer()
    assert(text:find(" kills"))
    buffs[name] = {applications = 1}
    fire("UNIT_AURA", "player")
    noKills()
    kill()
    timer()
    buffs[name].applications = 2
    fire("UNIT_AURA", "player")
    noKills()
    buffs[name] = nil
    fire("UNIT_AURA", "player")
end
level, xp = 11, 1
fire("PLAYER_XP_UPDATE")
noKills()
check("4999 XP")
assert(visible and not text:find("c2deea"))
xp = 5000
fire("PLAYER_XP_UPDATE")
timer()
assert(not visible)
print("Widget checks passed")
