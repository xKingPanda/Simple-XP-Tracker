local xp, level, bonus, now = 545, 10, nil, 0
local scripts, text, visible = {}
local frame = setmetatable({}, {__index = function() return function() end end})
function frame:SetScript(key, f) scripts[key] = f end
local runText
local sub = setmetatable({}, {__index=frame})
function sub:SetText(value) runText=value end
function sub:Hide() runText=nil end
function sub:Show() end
function frame:CreateFontString(_,layer)
    if self == frame and layer == "OVERLAY" then
        self.fontIndex = (rawget(self,"fontIndex") or 0)+1
        if self.fontIndex % 2 == 0 then return sub end
    end
    return self
end
function frame:SetText(s) text = s end
function frame:GetStringWidth() return 100 end
function frame:Show() visible = true end
function frame:Hide() visible = false end
local controls, panel = {}
function CreateFrame(kind, _, parent, template)
    if parent == UIParent and not panel then return frame end
    local obj = setmetatable({}, {__index = frame})
    function obj:SetScript(key, fn) self[key] = fn end
    function obj:SetText(value) self.caption = value end
    obj.parent, obj.kind, obj.shown, obj.enabled = parent, kind, true, true
    function obj:IsShown() return self.shown end
    function obj:SetShown(v) self.shown = v end
    function obj:SetEnabled(v) self.enabled = v end
    function obj:SetChecked(v) self.checked = v end
    function obj:CreateFontString()
        local font = CreateFrame("FontString", nil, self)
        self.label = font
        return font
    end
    function obj:CreateTexture() return CreateFrame("Texture", nil, self) end
    function obj:SetupMenu(fn) self.menu = fn end
    if kind == "Button" or kind == "CheckButton" or kind == "DropdownButton" then
        controls[#controls + 1] = obj
    end
    return obj
end
local function control(title)
    for _, b in ipairs(controls) do
        local label = rawget(b, "label")
        if b.caption == title or (label and label.caption == title) then
            local parent = b
            while parent do
                assert(parent.shown, title .. " is hidden")
                parent = rawget(parent, "parent")
            end
            return b
        end
    end
    error("Missing control " .. title)
end
local function click(title, choice)
    local b = control(title)
    assert(b.enabled, title .. " is disabled")
    if not choice then b:OnClick() return end
    local options = {}
    b:menu({CreateRadio = function(_, name, selected, selectValue, data)
        options[name] = function()
            selectValue(data)
            assert(selected(data))
        end
    end})
    assert(options[choice], choice)()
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
click("Time format", "Clock")
assert(SimpleXPTrackerDB.time == "clock")
click("Boosted kills")
check("100 kills")
click("Boosted kills")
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
click("Quests")
SlashCmdList.SIMPLEXPTRACKER("time off")
assert(not control("Ready to Level").enabled and not control("Time to level").enabled)
SlashCmdList.SIMPLEXPTRACKER("time hm")
assert(control("Ready to Level").enabled and control("Time to level").enabled)
click("Display")
click("Kills")
assert(not control("Boosted kills").enabled)
click("Kills")
click("Compact numbers")
assert(control("Compact numbers").checked)
check("7.4k XP")
assert(SimpleXPTrackerDB.profile == "Custom")
click("Remaining XP")
assert(not visible)
click("Restore defaults")
click("Confirm reset")
assert(visible)
check((UnitXPMax() - xp) .. " XP")
click("Profile", "Detailed")
assert(SimpleXPTrackerDB.tip == "Detailed")
local tip = {}
GameTooltip = {
    SetOwner = function(_, owner) tip.owner = owner end,
    IsOwned = function(_, owner) return tip.owner == owner end,
    SetText = function() end,
    AddDoubleLine = function(_, key, value) tip[key] = value end,
    AddLine = function(_, key) tip[key] = true end,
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
assert(tip.open and not tip["Last pace"] and tip["Shift-drag to move"])
click("Lock position")
scripts.OnEnter(frame)
assert(not tip["Position locked"])
click("Lock position")
scripts.OnLeave(frame)
assert(not tip.open)
click("Profile", "Minimal")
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
click("Estimate", "Last 5 kills")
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
    click("Estimate", "Last " .. size .. " kills")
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
click("Estimate", "Last kill")
assert(SimpleXPTrackerDB.window == 1)
check("71 kills")
-- At 3900 / 11000, verified kills still award 100 base XP.
click("Restore defaults")
click("Confirm reset")
local entries = {{isHeader=true}, {questID=1}, {questID=2}, {questID=1}, {questID=3}, {questID=4}}
local reward, scans = 1100, 0
C_QuestLog = {
    GetNumQuestLogEntries = function() scans = scans + 1 return #entries end,
    GetInfo = function(index) return entries[index] end,
    IsComplete = function(id) return id ~= 2 end,
}
function GetQuestLogRewardXP(id)
    if id == 3 then return nil end
    if id == 4 then return 0 end
    return reward
end
local strip, bar = {}, {width=1100}
function bar:GetSize() return self.width, 10 end
function bar:CreateTexture() assert(not strip.created) strip.created = true return strip end
function bar:HookScript(event, fn) assert(event == "OnSizeChanged") self.resize = fn end
function strip:SetColorTexture(r,g,b) assert(r == 1 and g > .8 and b == 0) end
function strip:Hide() self.visible = false end
function strip:Show() self.visible = true end
function strip:ClearAllPoints() end
function strip:SetPoint(_, parent, _, x) assert(parent == bar) self.x = x end
function strip:SetSize(w,h) self.width, self.height = w,h end
StatusTrackingBarInfo = {BarsEnum={Experience=4}}
MainStatusTrackingBarContainer = {bars={[4]={StatusBar=bar}, [1]={StatusBar={}}}}
local function updateLog()
    fire("QUEST_LOG_UPDATE")
    fire("QUEST_LOG_UPDATE")
    local scan = callbacks[0.1]
    callbacks[0.1] = nil
    scan()
end
SimpleXPTrackerDB.etaSeconds = 7100
updateLog()
assert(scans == 1 and not strip.created)
check("71 kills")
check("|cffffd100(+1100)")
check("1h 59m")
click("Reputation")
click("Track reputation")
assert(not control("Faction name").enabled)
click("Track reputation")
click("Dungeons")
click("Show runs line")
assert(not control("Runs size").enabled)
click("Show runs line")
click("Runs size", "125%")
assert(SimpleXPTrackerDB.runScale == 125)
click("Quests")
click("Blizzard XP bar")
assert(strip.visible and strip.x == 390 and strip.width == 110 and strip.height < 10)
bar.width = 550
bar.resize()
assert(strip.width == 55 and strip.x == 195)
click("Kill count")
check("60 kills")
check("1h 59m")
click("Time to level")
check("1h 40m")
click("Kill count")
reward = 7100
updateLog()
check("71 kills")
check("|cff40ff60Ready to Level")
assert(not text:find("c2deea"))
reward = 9000
updateLog()
assert(strip.width == 355)
click("Yellow XP on widget")
assert(not text:find("(+",1,true) and strip.visible)
click("Yellow XP on widget")
click("Blizzard XP bar")
assert(not strip.visible)
click("Blizzard XP bar")
click("Track quest XP")
assert(not strip.visible and not text:find("Ready to Level"))
click("Track quest XP")
assert(strip.visible)
entries = {}
updateLog()
assert(not strip.visible and not text:find("(+",1,true))
entries = {{questID=1}}
reward = 500
updateLog()
fire("QUEST_TURNED_IN", 1)
entries = {}
award(500, false)
updateLog()
check("66 kills")
assert(not strip.visible and not text:find("(+",1,true))
GetQuestLogRewardXP = nil
updateLog()
check("6600 XP")
local watched, maxed
C_Reputation = {GetWatchedFactionData=function() return watched end}
function IsPlayerAtEffectiveMaxLevel() return maxed end
function IsShiftKeyDown() return false end
FACTION_STANDING_LABEL_7, FACTION_STANDING_LABEL_8 = "Revered", "Exalted"
local function watch(id, value, rank)
    watched = {factionID=id,name="Faction "..id,currentStanding=value,nextReactionThreshold=21000,reaction=rank or 6}
    fire("UPDATE_FACTION")
end
local function finishRep()
    local fn = callbacks[1]
    callbacks[1] = nil
    if fn then fn() end
end
now = now + 10
watch(1,20000)
check("6600 XP")
click("Reputation")
assert(not control("Prefer reputation").checked)
scripts.OnMouseUp(frame,"LeftButton")
assert(control("Prefer reputation").checked)
tip = {}
scripts.OnEnter(frame)
assert(tip["Shift-drag to move"])
scripts.OnLeave(frame)
check("1000 Rep")
check("Revered")
watch(1,20010)
award(100,true)
finishRep()
check("~99 kills")
watch(1,20110)
fire("QUEST_TURNED_IN",42)
finishRep()
check("~89 kills")
watch(2,20000)
noKills()
scripts.OnMouseUp(frame,"LeftButton")
assert(not control("Prefer reputation").checked)
check("6500 XP")
maxed = true
fire("PLAYER_ENTERING_WORLD")
check("1000 Rep")
now = now + 5
function UnitGUID() return "Creature-1" end
function UnitIsDead() return true end
function UnitIsEnemy() return true end
function UnitIsPlayer() return false end
fire("UNIT_HEALTH","target")
fire("UNIT_HEALTH","target")
watch(2,20020)
finishRep()
check("~49 kills")
watch(2,42000,8)
check("Exalted")
noKills()
watched = nil
fire("UPDATE_FACTION")
assert(not visible)
maxed = false
fire("UPDATE_FACTION")
check("6500 XP")
local function zoneInto(kind)
    function GetInstanceInfo() return "Deadmines",kind,1,nil,nil,nil,nil,36 end
    fire("PLAYER_ENTERING_WORLD")
end
local function event(...) scripts.OnEvent(frame,...) end
zoneInto("party")
award(100,false)
zoneInto("none")
assert(#SimpleXPTrackerDB.clears == 0)
zoneInto("party")
award(1000,false)
event("QUEST_TURNED_IN",42,200)
event("BOSS_KILL",1,"Edwin VanCleef")
event("ENCOUNTER_END",1,"Edwin VanCleef",1,5,1)
callbacks[2]()
SlashCmdList.SIMPLEXPTRACKER("finish")
assert(#SimpleXPTrackerDB.clears == 1 and SimpleXPTrackerDB.clears[1].xp == 800)
assert(runText:find("~7 Runs"))
zoneInto("none")
for i=1,4 do award(100,true) end
assert(runText)
award(100,true)
assert(not runText)
scripts.OnEnter(frame)
assert(tip.Deadmines == "~7 Runs")
zoneInto("party")
click("Dungeons")
assert(control("Save clear").enabled)
level,xp = level+1, 200
fire("PLAYER_XP_UPDATE")
click("Save clear")
assert(not control("Save clear").enabled)
assert(SimpleXPTrackerDB.clears[1].xp == 5100)
maxed = true
watch(2,20000)
zoneInto("party")
watch(2,20200)
SlashCmdList.SIMPLEXPTRACKER("finish")
assert(runText:find("~4 Runs"))
-- No LFG signal or English encounter name. Failed encounters never confirm.
maxed, watched, bonus, xp = false, nil, nil, 100
fire("UPDATE_FACTION")
local function dungeon(id,name)
    callbacks[2] = nil
    function GetInstanceInfo() return name,"party",1,nil,nil,nil,nil,id end
    fire("PLAYER_ENTERING_WORLD")
end
local clears = SimpleXPTrackerDB.clears
local start = #clears
dungeon(209,"Zul'Farrak")
award(500,false)
event("ENCOUNTER_END",600,"Chief Ukorz Sandscalp",1,5,0)
event("BOSS_KILL",2747,"Edwin VanCleef")
assert(not callbacks[2])
event("BOSS_KILL",600,"Localized name")
assert(callbacks[2], "missing final encounter ID")
callbacks[2]()
assert(#clears == start+1 and clears[1].xp == 500 and runText)
-- An early manual finish must leave the attempt available for late rewards.
dungeon(999,"Other")
SlashCmdList.SIMPLEXPTRACKER("finish")
award(400,false)
SlashCmdList.SIMPLEXPTRACKER("finish")
assert(#clears == start+2 and clears[1].xp == 400)
-- If rested XP runs out, use the ordinary portion for the next unboosted run.
bonus = 200
dungeon(36,"Deadmines")
bonus = nil
award(400,false)
event("CHAT_MSG_COMBAT_XP_GAIN","Edwin VanCleef dies, you gain 100 experience.")
xp = xp + 100
fire("PLAYER_XP_UPDATE")
timer()
assert(callbacks[2], "missing kill fallback")
callbacks[2]()
assert(#clears == start+3 and clears[1].xp == 400 and not clears[1].rested and runText)
-- Shared maps need separate samples per wing.
dungeon(189,"Scarlet Monastery")
award(100,false)
event("BOSS_KILL",448,"Herod")
callbacks[2]()
local armory = clears[1].key
dungeon(189,"Scarlet Monastery")
award(300,false)
event("ENCOUNTER_END",447,"Arcanist Doan",1,5,1)
event("LFG_COMPLETION_REWARD")
callbacks[2]()
assert(#clears == start+5 and clears[1].key ~= armory and runText)
-- A queued confirmation cannot commit the next attempt after a fast exit.
dungeon(2998,"Excavation Site")
award(200,false)
event("BOSS_KILL",3482,nil)
local delayed = callbacks[2]
zoneInto("none")
dungeon(2998,"Excavation Site")
award(100,false)
delayed()
assert(#clears == start+6 and clears[1].xp == 200)
dungeon(36,"Deadmines")
award(300,false)
event("BOSS_KILL",2747,nil)
callbacks[2]()
local count = #clears
event("QUEST_TURNED_IN",42,125)
award(125,false)
event("LFG_COMPLETION_REWARD")
award(500,false)
zoneInto("none")
assert(#clears == count and clears[1].xp == 800, "late completion XP")
dungeon(36,"Deadmines")
award(300,false)
event("BOSS_KILL",2747,nil)
xp = xp + 500
zoneInto("none")
assert(clears[1].xp == 800, "reward before XP notification")
dungeon(36,"Deadmines")
event("BOSS_KILL",2747,nil)
callbacks[2]()
award(250,false)
callbacks[2]()
assert(clears[1].xp == 250, "retry empty reward")
local before = clears[1]
now = now + 11
event("LFG_COMPLETION_REWARD")
award(100,false)
zoneInto("none")
assert(clears[1] == before, "expired signal replaced the previous clear")
dungeon(36,"Deadmines")
award(300,false)
event("PLAYER_ENTERING_WORLD",false,true)
award(100,false)
event("BOSS_KILL",2747,nil)
assert(not callbacks[2] and clears[1] == before, "reload started a partial run")
dungeon(36,"Deadmines")
click("Track runs")
click("Track runs")
assert(not control("Save clear").enabled)
zoneInto("none")
xp = xp + 700
local readXP = UnitXP
function UnitXP() return nil end
dungeon(36,"Deadmines")
UnitXP = readXP
award(300,false)
assert(not control("Save clear").enabled, "stale entry XP")
xp = 10500
dungeon(36,"Deadmines")
award(300,false)
event("BOSS_KILL",2747,nil)
callbacks[2]()
level, xp = level+1, 300
fire("PLAYER_XP_UPDATE")
event("LFG_COMPLETION_REWARD")
callbacks[2]()
assert(clears[1].xp == 800, "late reward crossed a level")
local readCap = UnitXPMax
function UnitXPMax() return nil end
maxed = true
watch(3,20500)
check("500 Rep")
dungeon(36,"Deadmines")
watch(3,20600)
event("LFG_COMPLETION_REWARD")
callbacks[2]()
assert(runText:find("~4 Runs"))
watched = nil
fire("UPDATE_FACTION")
scripts.OnEnter(frame)
assert(not visible)
UnitXPMax = readCap
maxed = false
level, xp, bonus = level+1, 0, 200
zoneInto("none")
bonus = 60
fire("UPDATE_EXHAUSTION")
award(140, true)
assert(SimpleXPTrackerDB.baseXP == 70, "early partial pool drop")
bonus = nil
fire("UPDATE_EXHAUSTION")
award(130, true)
assert(SimpleXPTrackerDB.baseXP == 100, "rested pool dropped before kill")
check("108 kills")
bonuses(false, 0, 200)
locked, bonus = true, nil
fire("PLAYER_REGEN_DISABLED")
award(200, true)
award(100, true)
assert(SimpleXPTrackerDB.baseXP == 100, "hidden rested pool reused")
locked = false
fire("PLAYER_REGEN_ENABLED")
timer()
check("105 kills")
award(125, true)
assert(SimpleXPTrackerDB.baseXP == 125)
bonuses(false, 0, 100)
bonus = nil
fire("UPDATE_EXHAUSTION")
now = now + 1
award(150, true)
assert(SimpleXPTrackerDB.baseXP == 150, "old exhaustion applied to a later kill")
-- Keep working character settings and good history when upgrading a damaged save.
local function reloadWith(history)
    controls, panel = {}, nil
    SimpleXPTrackerDB = {x=12, y=-34, profile="Detailed", tip="Detailed", size=125,
        runScale="invalid", clears=history}
    assert(loadfile("SimpleXPTracker/SimpleXPTracker.lua"))("SimpleXPTracker")
    fire("ADDON_LOADED", "SimpleXPTracker")
    zoneInto("none")
    panel.OnShow()
    local db = SimpleXPTrackerDB
    assert(db.x == 12 and db.y == -34 and db.size == 125 and db.profile == "Detailed")
    assert(db.runScale == 90)
    return db.clears
end
assert(#reloadWith("invalid") == 0)
local kept = reloadWith({{name="Bad",rested=false}, clears[1], false, clears[2]})
assert(#kept == 2 and kept[1].key == clears[1].key and kept[2].key == clears[2].key)
assert(runText)
scripts.OnEnter(frame)
assert(tip[kept[1].name])
print("Widget checks passed")
