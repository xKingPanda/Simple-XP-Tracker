local addon = ...
local frame = CreateFrame("Frame", nil, UIParent)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetSize(120, 16)
local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
label:SetPoint("CENTER")
label:SetShadowOffset(1, -1)

local last, level, perKill, pending
local recent, total, context = {}, 0, nil
local windows = {[1]="Last kill", [5]="Last 5 kills", [10]="Last 10 kills", [25]="Last 25 kills"}

local function clearWindow()
    recent, total = {}, 0
    if SimpleXPTrackerDB.window > 1 then perKill = nil end
end

local function addKill(base)
    local db = SimpleXPTrackerDB
    db.baseXP = base
    if db.window == 1 then perKill = base return end
    if #recent == db.window then total = total - table.remove(recent, 1) end
    recent[#recent + 1] = base
    total = total + base
    perKill = total / #recent
end

local rested = 0
local displayed, moving
local WINDOW, MIN_SPAN, MIN_GAINS = 300, 30, 3
local samples, first, tail = {}, 1, 0
local formats = {hm = "Hours and minutes", clock = "Clock", minutes = "Minutes", off = "Hidden"}
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end

local fed, bag
local function stacks(name)
    if not C_UnitAuras or not C_UnitAuras.GetAuraDataBySpellName then return 0 end
    local aura = C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")
    if not readable(aura) then return nil end
    if not aura then return 0 end
    if not readable(aura.applications) then return nil end
    return math.max(1, aura.applications or 0)
end

local function percent()
    return 100 + ((fed or 0) > 0 and 5 or 0) + math.min(3, bag or 0)
end

local function killText(left, perKill, rested, bonus)
    local normal = math.ceil(left / perKill)
    local count = "|cffffd166" .. (SimpleXPTrackerDB.window > 1 and "~" or "") .. normal
    if not SimpleXPTrackerDB.hideBonus and (bonus > 100 or rested > 0) then
        -- The rested pool covers total doubled XP, including the ordinary half.
        local extra = math.floor(math.min(rested, left) / 2)
        local rate = math.max(1, math.floor(perKill * bonus / 100 + 0.5))
        if SimpleXPTrackerDB.window > 1 then rate = perKill * bonus / 100 end
        local boosted = math.ceil((left - extra) / rate)
        count = count .. " |cff66aaff(" .. boosted .. ")|r|cffffd166"
    end
    return count .. (normal == 1 and " kill" or " kills") .. "|r"
end

local function formatTime(seconds)
    local mode = SimpleXPTrackerDB.time
    if mode == "off" then return end
    local minutes = math.ceil(seconds / 60)
    local hours = math.floor(minutes / 60)
    if mode == "clock" then return string.format("%d:%02d", hours, minutes % 60) end
    if mode == "minutes" then return minutes .. "m" end
    if seconds < 60 then return "<1m" end
    if hours == 0 then return minutes .. "m" end
    return string.format("%dh %02dm", hours, minutes % 60)
end

local function position()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", SimpleXPTrackerDB.x or 0, SimpleXPTrackerDB.y or -150)
end

local function resetPosition()
    SimpleXPTrackerDB.x, SimpleXPTrackerDB.y = nil, nil
    position()
end

frame:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() and not SimpleXPTrackerDB.locked then
        moving = true
        self:StartMoving()
    end
end)
frame:SetScript("OnDragStop", function(self)
    if not moving then return end
    moving = false
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local cx, cy = UIParent:GetCenter()
    SimpleXPTrackerDB.x, SimpleXPTrackerDB.y = x - cx, y - cy
    position()
end)

-- Store cumulative XP so the first and last points give the rate directly.
local function recordPace(now, xp)
    while first <= tail and now - samples[first].time >= WINDOW do
        samples[first] = nil
        first = first + 1
    end
    if first > tail then first, tail = 1, 0 end
    tail = tail + 1
    samples[tail] = {time = now, xp = xp}
    if tail - first + 1 < MIN_GAINS then return end

    local start = samples[first]
    local span, earned = now - start.time, xp - start.xp
    if span < MIN_SPAN or earned <= 0 then return end
    local cap = UnitXPMax("player")
    if readable(cap) and cap and cap > xp then
        SimpleXPTrackerDB.etaSeconds = math.ceil((cap - xp) * span / earned)
    end
end

local function number(n)
    if SimpleXPTrackerDB.compact and n >= 1000 then
        local millions = n >= 999950
        local value = string.format("%.1f", n / (millions and 1000000 or 1000))
        return value:gsub("%.0$", "") .. (millions and "M" or "k")
    end
    return BreakUpLargeNumbers(n)
end

local questXP, questCount = 0, 0

-- Read only active, completed log entries. Never change the selected quest.
local function completedRewards()
    local log = C_QuestLog
    if not (log and log.GetNumQuestLogEntries and log.GetInfo and log.IsComplete and GetQuestLogRewardXP) then
        return 0, 0
    end
    local seen, total, count = {}, 0, 0
    for i = 1, log.GetNumQuestLogEntries() do
        local info = log.GetInfo(i)
        if readable(info) and info and not info.isHeader and not info.isHidden then
            local id = info.questID
            if readable(id) and type(id) == "number" and id > 0 and not seen[id] then
                seen[id] = true
                local done = log.IsComplete(id)
                if readable(done) and (done == true or done == 1) then
                    local xp = GetQuestLogRewardXP(id)
                    if readable(xp) and type(xp) == "number" and xp > 0 and xp < math.huge then
                        total, count = total + xp, count + 1
                    end
                end
            end
        end
    end
    return total, count
end

local function scanQuests()
    local db = SimpleXPTrackerDB
    questXP, questCount = 0, 0
    if db.disableQuests then return end
    local ok, total, count = pcall(completedRewards)
    if ok then questXP, questCount = total, count end
end

local function lineFor(left, rate, pool, bonus, seconds, rewards)
    local db, parts = SimpleXPTrackerDB, {}
    local ready = rewards >= left and not db.hideReady and db.time ~= "off"
    local after = math.max(0, left - rewards)
    local killsLeft = db.questKills and after or left
    if rate and not db.hideKills then parts[1] = killText(killsLeft, rate, pool, bonus) end
    local xp = not db.hideXP and ("|cffffffff" .. number(left) .. " XP|r") or ""
    if rewards > 0 and not db.hideQuestXP then
        xp = xp .. (xp == "" and "" or " ") .. "|cffffd100(+" .. number(rewards) .. ")|r"
    end
    if xp ~= "" then parts[#parts + 1] = xp end
    if ready then
        parts[#parts + 1] = "|cff40ff60Ready to Level|r"
    elseif seconds then
        if db.questTime then seconds = seconds * after / left end
        local eta = seconds > 0 and formatTime(seconds)
        if eta then parts[#parts + 1] = "|cffc2deea" .. eta .. "|r" end
    end
    return table.concat(parts, " |cffa6bcc8|||r ")
end

-- Each strip belongs to an XP status bar, so it follows native visibility.
-- Leave the bottom of the bar clear for Blizzard's rested fill.
local strips = {}
local function drawStrip(bar, cap)
    local strip = strips[bar]
    if not strip then
        if InCombatLockdown() then return end
        strip = bar:CreateTexture(nil, "OVERLAY")
        strip:SetColorTexture(1, .82, 0, .78)
        strip:Hide()
        strips[bar] = strip
        bar:HookScript("OnSizeChanged", function()
            if not SimpleXPTrackerDB.questBar or questXP <= 0 or (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()) then return end
            local max = UnitXPMax("player")
            if readable(max) and max and last and last < max then drawStrip(bar, max) end
        end)
    end
    strip:Hide()
    if bar.GetOrientation and bar:GetOrientation() ~= "HORIZONTAL" then return end
    local width, height = bar:GetSize()
    if not readable(width) or not readable(height) or width <= 0 or height <= 0 then return end
    local edge, direction = "TOPLEFT", 1
    if bar.GetReverseFill and bar:GetReverseFill() then edge, direction = "TOPRIGHT", -1 end
    strip:ClearAllPoints()
    strip:SetPoint(edge, bar, edge, direction * width * last / cap, 0)
    strip:SetSize(width * math.min(questXP, cap - last) / cap, height * .65)
    strip:Show()
end

local function previewBar(cap)
    for _, strip in pairs(strips) do strip:Hide() end
    if not cap or not SimpleXPTrackerDB.questBar or questXP <= 0 then return end
    local enum = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
    local manager = StatusTrackingBarManager
    local function visit(container)
        local xp = container and container.bars and enum and container.bars[enum.Experience]
        local bar = xp and xp.StatusBar
        if bar and bar.CreateTexture and bar.HookScript and bar.GetSize then drawStrip(bar, cap) end
    end
    visit(MainStatusTrackingBarContainer or (manager and manager.MainStatusTrackingBarContainer))
    visit(SecondaryStatusTrackingBarContainer or (manager and manager.SecondaryStatusTrackingBarContainer))
end

local faction, showingRep, batchRep, deadTarget, blockedUntil
local yields = {}
local function capped()
    return IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()
end

local function readFaction()
    local d = C_Reputation and C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
    if not readable(d) or not d then return end
    local id, rank, value, goal = d.factionID, d.reaction, d.currentStanding, d.nextReactionThreshold
    if not (readable(id) and readable(rank) and readable(value) and readable(goal) and readable(d.name)) then return end
    if not id or not d.name or not rank or rank < 1 or rank > 8 or not value then return end
    if rank < 8 and (not goal or goal <= value) then return end
    return {id=id, name=d.name, rank=rank, value=value, left=rank < 8 and goal-value or 0}
end

local function repLine()
    local db, parts = SimpleXPTrackerDB, {}
    local rank = faction.rank
    local color = FACTION_BAR_COLORS and FACTION_BAR_COLORS[rank]
    local tint = color and string.format("|cff%02x%02x%02x",color.r*255,color.g*255,color.b*255) or "|cff66dd88"
    if db.repName or rank == 8 then parts[1] = faction.name end
    if rank < 8 then
        if #yields > 0 and not db.hideRepKills then
            local total = 0
            for _, gain in ipairs(yields) do total = total + gain end
            local n = math.ceil(faction.left * #yields / total)
            parts[#parts+1] = tint .. "~" .. n .. (n == 1 and " kill" or " kills") .. "|r"
        end
        if not db.hideRepPoints then parts[#parts+1] = "|cffffffff" .. number(faction.left) .. " Rep|r" end
    end
    if rank == 8 or not db.hideStanding then
        local goal = math.min(8, rank+1)
        parts[#parts+1] = tint .. (_G["FACTION_STANDING_LABEL"..goal] or _G["FACTION_STANDING_LABEL_"..goal]
            or ({"Hated","Hostile","Unfriendly","Neutral","Friendly","Honored","Revered","Exalted"})[goal]) .. "|r"
    end
    return #parts > 0 and table.concat(parts," |cffa6bcc8|||r ") or faction.name
end

-- Only a completion signal can commit a run. Leaving discards unfinished samples.
local run, activeKey, outdoors, outdoorKills, deadline, expired
local runLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
runLabel:SetPoint("TOP", label, "BOTTOM", 0, -2)
runLabel:SetShadowOffset(1,-1)
-- Map ID -> final encounters. The first ID also identifies a wing on shared maps.
local bosses = {
    [33]={{"Archmage Arugal",2755}},
    [34]={{"Bazil Thredd",2760}},
    [36]={{"Edwin VanCleef",2747}},
    [43]={{"Mutanus the Devourer",592}},
    [47]={{"Charlga Razorflank",2778}},
    [48]={{"Aku'mai",2767,2891,2910}},
    [70]={{"Archaedas",554}},
    [90]={{"Mekgineer Thermaplugg",2772,2940}},
    [109]={{"Shade of Eranikus",493,2959,3584}},
    [129]={{"Amnennar the Coldbringer",2785}},
    [189]={{"Bloodmage Thalnos",2779},{"Arcanist Doan",447},{"Herod",448},{"High Inquisitor Whitemane",450}},
    [209]={{"Chief Ukorz Sandscalp",600}},
    [229]={{"Overlord Wyrmthalak",275},{"General Drakkisath",3069}},
    [230]={{"Emperor Dagran Thaurissan",2790}},
    [289]={{"Darkmaster Gandling",2801}},
    [329]={{"Balnazzar",478},{"Baron Rivendare",484}},
    [349]={{"Princess Theradras",429}},
    [429]={{"Alzzin the Wildshaper",346},{"Prince Tortheldrin",361},{"King Gordok",368}},
    [2959]={{"Shade of the Archmage",3303}},
    [2994]={{"Blazeroar",3409}},
    [2998]={{"Relic Guardian",3482}},
}
local function finalBoss(id, name)
    if not run or not run.bosses then return false end
    for _, boss in ipairs(run.bosses) do
        local found = readable(name) and name == boss[1]
        if readable(id) and id then
            for i=2,#boss do
                if id == boss[i] then found = true break end
            end
        end
        if found then
            if #run.bosses > 1 and not run.wing then
                run.wing = boss[2]
                run.key = run.key.."/"..run.wing
                activeKey = run.key
            end
            return true
        end
    end
    return false
end
local visibility = {"5 outdoor kills","10 outdoor kills","5 minutes","10 minutes","On exit","Never"}
local recentClear, missedEntry
local REWARD_WINDOW = 10
local function enterZone(start)
    run, recentClear, activeKey, outdoors, missedEntry = nil, nil, nil, false, false
    if not GetInstanceInfo or SimpleXPTrackerDB.noRuns then return end
    local name, kind, difficulty, _, _, _, _, id = GetInstanceInfo()
    if not readable(kind) then return end
    outdoors = kind == "none"
    if kind ~= "party" or not readable(id) or not readable(difficulty) or not readable(name) or not name then return end
    outdoorKills, deadline, expired = 0, nil, false
    activeKey = tostring(id).."/"..tostring(difficulty).."/"..name
    local cap = UnitXPMax("player")
    missedEntry = true
    if not start then return end
    local repOnly = capped()
    if not repOnly and (not last or not readable(cap) or not cap) then return end
    missedEntry = false
    run = {invalid=repOnly, key=activeKey, name=name, bosses=bosses[id], start=GetTime(), xp=last, level=level,
        cap=repOnly and 0 or cap, crossed=0, quests=0, pool=rested, faction=faction and faction.id,
        standing=faction and faction.value}
end

local function finishRun()
    if not run then return false end
    local r = run
    local xp = not r.invalid and (r.crossed + last - r.xp - r.quests) or 0
    local rep = r.faction and faction and faction.id == r.faction and faction.value - r.standing or 0
    if r.invalid or capped() or rested > r.pool then
        xp = 0
    elseif rested == 0 then
        -- Remove the bonus half of an exhausted pool for future unrested runs.
        xp = xp - math.floor(r.pool / 2)
    end
    if xp <= 0 and rep <= 0 then return false end
    run = nil
    local history = SimpleXPTrackerDB.clears
    local sample = {key=r.key,name=r.name,xp=math.max(0,xp),rep=math.max(0,rep),faction=r.faction,
        rested=rested>0,seconds=math.floor(GetTime()-r.start)}
    if r.saved then
        history[1] = sample
    else
        table.insert(history,1,sample)
        if #history > 12 then table.remove(history) end
        if r.confirmed and not r.lfg then
            r.saved = GetTime()
            recentClear = r
        end
    end
    return true
end

local function estimate()
    local db = SimpleXPTrackerDB
    if db.noRuns then return end
    local values, key, latest = {}, activeKey
    for _, sample in ipairs(db.clears) do
        local value = showingRep and sample.rep or sample.xp
        local matches = showingRep and sample.faction == faction.id or
            (not showingRep and sample.rested == (rested>0))
        if matches and value > 0 and (not key or key == sample.key) then
            key, latest = sample.key, latest or sample
            values[#values+1] = value
            if #values == 3 then break end
        end
    end
    if not latest then return end
    local cap = UnitXPMax("player")
    if not showingRep and (not last or not readable(cap) or not cap) then return end
    local gap = showingRep and faction.left or cap-last
    if not showingRep and db.runQuests then gap = gap - questXP end
    if gap <= 0 then return end
    table.sort(values)
    local rate = #values == 2 and (values[1]+values[2])/2 or values[math.ceil(#values/2)]
    local n = math.ceil(gap/rate)
    return "~"..n..(n == 1 and " Run" or " Runs"),latest,#values
end

local function drawRuns()
    local db = SimpleXPTrackerDB
    local mode = db.runHide
    local hide = not activeKey and ((mode == 1 and (outdoorKills or 0)>=5) or
        (mode == 2 and (outdoorKills or 0)>=10) or mode == 5 or
        ((mode == 3 or mode == 4) and expired))
    local value = not hide and not db.hideRuns and estimate()
    if not value then runLabel:Hide() return end
    runLabel:SetText("|cffdddddd"..value.."|r")
    if GameFontNormalSmall then
        local file, size, flags = GameFontNormalSmall:GetFont()
        runLabel:SetFont(file, size * db.runScale / 100, flags)
    end
    runLabel:Show()
end

local updateRunStatus
local function render()
    if updateRunStatus then updateRunStatus() end
    local cap = UnitXPMax("player")
    local db = SimpleXPTrackerDB
    local atCap = capped()
    local xpAvailable = last and readable(cap) and cap and cap > last and not atCap
    showingRep = faction and not db.disableRep and (db.repMode or (atCap and not db.noAutoRep))
    previewBar(xpAvailable and cap or nil)
    local line = ""
    if showingRep then
        line = repLine()
    elseif xpAvailable then
        line = lineFor(cap - last, perKill, rested, percent(), db.etaSeconds, questXP)
    end
    if line == "" then frame:Hide() return end
    if line ~= displayed then
        displayed = line
        label:SetText(line)
        frame:SetWidth(label:GetStringWidth() + 6)
    end
    drawRuns()
    frame:Show()
end

local function outsideKill()
    local db = SimpleXPTrackerDB
    if not outdoors or db.noRuns or not db.clears[1] then return end
    outdoorKills = (outdoorKills or 0)+1
    if (db.runHide == 3 or db.runHide == 4) and not deadline then
        local token = {}
        deadline = token
        C_Timer.After(db.runHide == 3 and 300 or 600,function()
            if deadline == token then expired = true render() end
        end)
    end
    drawRuns()
end

-- One gain and one kill in either order. Ignore overlapping or quest-related bursts.
local function repEvent(gain)
    if not faction or faction.rank == 8 or (blockedUntil and GetTime() < blockedUntil) then return end
    if not batchRep then
        local b = {kills=0, gains=0}
        batchRep = b
        C_Timer.After(1, function()
            if batchRep ~= b then return end
            batchRep = nil
            if b.kills ~= 1 or b.gains ~= 1 then return end
            yields[#yields+1] = b.amount
            if #yields > SimpleXPTrackerDB.window then table.remove(yields,1) end
            render()
        end)
    end
    if gain then
        batchRep.gains = batchRep.gains + 1
        batchRep.amount = gain
    else
        batchRep.kills = batchRep.kills + 1
    end
end

local function refreshFaction(reset)
    local old = faction
    local ok, data = pcall(readFaction)
    faction = ok and data or nil
    if reset or not old or not faction or old.id ~= faction.id or old.rank ~= faction.rank or faction.value < old.value then
        yields, batchRep = {}, nil
    elseif faction.value > old.value then
        repEvent(faction.value-old.value)
    end
end

local function targetHealth()
    if not capped() or (SimpleXPTrackerDB.disableRep and SimpleXPTrackerDB.noRuns) then return end
    local dead = UnitIsDead("target")
    if not readable(dead) or not dead then return end
    local guid = UnitGUID("target")
    if not readable(guid) or not guid or guid == deadTarget then return end
    deadTarget = guid
    local enemy = UnitIsEnemy("player","target")
    if readable(enemy) and enemy and not UnitIsPlayer("target") then
        outsideKill()
        if not SimpleXPTrackerDB.disableRep then repEvent() end
    end
end

local syncOptions
frame:SetScript("OnMouseUp", function(_, key)
    local db = SimpleXPTrackerDB
    if key == "LeftButton" and db and faction and not db.disableRep and not db.noRepClick
        and not IsShiftKeyDown() and not moving and not capped() then
        db.repMode = not db.repMode
        render()
        if syncOptions then syncOptions() end
    end
end)

local queued
local function queueScan()
    if queued or SimpleXPTrackerDB.disableQuests then return end
    queued = true
    C_Timer.After(0.1, function()
        queued = false
        scanQuests()
        render()
    end)
end

-- Accept one named kill only when the matching XP delta arrives in the same burst.
local function settle()
    local batch = pending
    pending = nil
    if not batch then return end
    if batch.count == 1 and batch.delta > 0 and batch.amount == batch.delta and not batch.invalid then
        local ordinary = batch.amount - math.min(math.floor(batch.pool / 2), math.floor(batch.amount / 2))
        if not capped() and not SimpleXPTrackerDB.disableRep then repEvent() end
        outsideKill()
        if not batch.uncertainPool and (not batch.spent or batch.spent == math.min(batch.amount, batch.pool)) then
            addKill(math.max(1, math.floor(ordinary * 100 / batch.percent + 0.5)))
        end
    end
    render()
end

local function collectGain(chat, message, delta, previousPool, invalid)
    if not pending then
        pending = {count = 0, delta = 0, pool = previousPool, percent = percent()}
        local batch = pending
        C_Timer.After(0.5, function() if pending == batch then settle() end end)
    end
    pending.delta = pending.delta + delta
    if invalid then pending.invalid = true end
    if chat then
        pending.count = pending.count + 1
        if readable(message) and type(message) == "string" then
            pending.amount = tonumber(message:match("^.+ dies, you gain (%d+) experience"))
        else
            pending.invalid = true
        end
    end
end

local combat = false
local earlyPool

local function refreshBonuses()
    local food, sleep = stacks("Well Fed"), stacks("Well-Rested")
    if food == nil or sleep == nil then
        if pending then pending.invalid = true end
        return false
    end
    local changed = food ~= fed or sleep ~= bag
    fed, bag = food, sleep
    return changed
end

local function record(event, message)
    if event == "PLAYER_REGEN_DISABLED" then
        combat = true
        return
    elseif event == "PLAYER_REGEN_ENABLED" then
        combat = false
    elseif event == "PLAYER_ENTERING_WORLD" then
        combat = InCombatLockdown() or false
    end
    -- A restricted lookup can look identical to an expired aura.
    local locked = combat or InCombatLockdown()
    if locked and event == "UNIT_AURA" then return end
    local auraChanged = false
    if not locked and (event == "UNIT_AURA" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED") then
        auraChanged = refreshBonuses()
        if event == "UNIT_AURA" and not auraChanged then return end
    end
    local xp, lvl, bonus = UnitXP("player"), UnitLevel("player"), GetXPExhaustion()
    if not readable(xp) or not readable(lvl) or not xp or not lvl or lvl < 1 then
        if pending then pending.invalid = true end
        return
    end
    local reset = not last or level ~= lvl or xp < last or event == "PLAYER_ENTERING_WORLD"
    local delta = reset and 0 or xp - last
    local previousPool = rested
    local poolKnown = readable(bonus) and (not locked or bonus ~= nil)
    if poolKnown then
        rested = math.max(0, bonus or 0)
    end
    local changed = auraChanged or previousPool ~= rested
    if reset then
        pending = nil
        if level ~= lvl or (last and xp < last) then clearWindow() end
        if event == "PLAYER_ENTERING_WORLD" and GetInstanceInfo then
            local _, kind, difficulty, _, _, _, _, id = GetInstanceInfo()
            if readable(kind) and readable(id) and readable(difficulty) then
                local zone = kind == "none" and "world" or tostring(id) .. "/" .. tostring(difficulty)
                if zone ~= context then clearWindow() end
                context = zone
            else
                clearWindow()
                context = nil
            end
        end
        if level ~= lvl or (last and xp < last) then
            samples, first, tail = {}, 1, 0
        end
        if SimpleXPTrackerDB.etaLevel ~= lvl or (last and xp < last) then
            SimpleXPTrackerDB.etaSeconds = nil
        end
        SimpleXPTrackerDB.etaLevel = lvl
    end
    if pending and auraChanged then pending.invalid = true end
    local attempt = run or recentClear
    if attempt and not attempt.invalid and level ~= lvl then
        if lvl ~= level+1 then attempt.invalid = true end
        attempt.crossed = attempt.crossed + attempt.cap
        local cap = UnitXPMax("player")
        if readable(cap) and cap then attempt.cap = cap else attempt.invalid = true end
    end
    last, level = xp, lvl
    if delta > 0 then recordPace(GetTime(), xp) end
    local chat = event == "CHAT_MSG_COMBAT_XP_GAIN"
    if reset or rested > previousPool then earlyPool = nil end
    if chat or delta > 0 then
        local spent
        if earlyPool and GetTime() - earlyPool.time <= 0.5 then
            spent = earlyPool.pool - previousPool
            previousPool = earlyPool.pool
        end
        earlyPool = nil
        collectGain(chat, message, delta, previousPool, auraChanged or reset)
        if spent then pending.spent = spent end
        if not poolKnown and previousPool > 0 then pending.uncertainPool = true end
    elseif not reset and not pending and event == "UPDATE_EXHAUSTION" and previousPool > rested then
        earlyPool = {pool = previousPool, time = GetTime()}
    end
    if not pending and (reset or changed or event == "PLAYER_REGEN_ENABLED") then
        render()
    end
    return true
end

local sizes = {80, 90, 100, 110, 125, 150}
local sizeLabels = {}
for _, size in ipairs(sizes) do sizeLabels[size] = size .. "%" end

local function finite(value)
    return type(value) == "number" and math.abs(value) < math.huge
end

local function loadPreferences()
    if type(SimpleXPTrackerDB) ~= "table" then SimpleXPTrackerDB = {} end
    local db = SimpleXPTrackerDB
    for _, key in ipairs({"baseXP", "etaSeconds", "x", "y"}) do
        if not finite(db[key]) then db[key] = nil end
    end
    if (db.baseXP or 0) <= 0 then db.baseXP = nil end
    if (db.etaSeconds or 0) <= 0 then db.etaSeconds = nil end
    if not formats[db.time] then db.time = "hm" end
    db.hideBonus = db.hideBonus == true
    if not windows[db.window] then db.window = 1 end
    if db.window == 1 then perKill = db.baseXP end
    if not sizeLabels[db.size] then db.size = 100 end
    if not sizeLabels[db.runScale] then db.runScale = 90 end
    local history = {}
    if type(db.clears) == "table" then
        for _, sample in ipairs(db.clears) do
            if type(sample) == "table" and type(sample.key) == "string" and type(sample.name) == "string"
                and finite(sample.seconds) and sample.seconds >= 0 and type(sample.rested) == "boolean" then
                if not finite(sample.xp) then sample.xp = 0 end
                if not finite(sample.rep) then sample.rep = 0 end
                if sample.xp > 0 or sample.rep > 0 then history[#history+1] = sample end
                if #history == 12 then break end
            end
        end
    end
    db.clears = history
end

local function style(font)
    local file, size, flags = GameFontNormalSmall:GetFont()
    font:SetFont(file, size * SimpleXPTrackerDB.size / 100, flags)
end

local function applySize()
    if GameFontNormalSmall then style(label) end
    frame:SetHeight(16 * SimpleXPTrackerDB.size / 100)
    displayed = nil
end

local function hideTip(self)
    if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
frame:SetScript("OnLeave", hideTip)
frame:SetScript("OnHide", hideTip)
frame:SetScript("OnEnter", function(self)
    local db = SimpleXPTrackerDB
    if not GameTooltip or db.tip == "Off" then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Simple XP Tracker")
    local runs, sample, count = estimate()
    if runs then
        GameTooltip:AddDoubleLine(sample.name,runs)
        GameTooltip:AddDoubleLine("Last clear ("..count.." sampled)",number(showingRep and sample.rep or sample.xp)..(showingRep and " Rep" or " XP"))
        GameTooltip:AddDoubleLine("Duration",string.format("%d:%02d",math.floor(sample.seconds/60),sample.seconds%60))
    end
    if faction and not db.disableRep then
        GameTooltip:AddLine(faction.name,1,.82,0)
        GameTooltip:AddLine(repLine(),1,1,1)
        if not capped() and not db.noRepClick then
            GameTooltip:AddLine(showingRep and "Click for XP" or "Click for reputation",.8,.8,.8)
        end
    end
    if not showingRep and questXP > 0 then
        GameTooltip:AddDoubleLine("Completed quests (" .. questCount .. ")", "+" .. number(questXP) .. " XP", 1, 1, 1, 1, .82, 0)
    end
    if not showingRep and db.tip == "Detailed" then
        if perKill then
            local name = db.window == 1 and "Base XP per kill" or "Mean base XP (" .. #recent .. " samples)"
            GameTooltip:AddDoubleLine(name, string.format("%.1f", perKill))
        end
        if rested > 0 then GameTooltip:AddDoubleLine("Rested XP", number(rested)) end
    end
    if not db.locked then GameTooltip:AddLine("Shift-drag to move", .8, .8, .8) end
    GameTooltip:Show()
end)

local function registerOptions()
    if not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Simple XP Tracker")
    local db = SimpleXPTrackerDB
    local page, tabs, updates = "Display", {}, {}
    local preview, reset, status, save, help
    local confirm = false
    local function labelAt(parent, text, x, y, font)
        local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
        label:SetPoint("TOPLEFT", x, -y)
        label:SetText(text)
        return label
    end
    local function fill(parent, x, y, width, height, r, g, b, a)
        local texture = parent:CreateTexture(nil, "BACKGROUND")
        texture:SetPoint("TOPLEFT", x, -y)
        texture:SetSize(width, height)
        texture:SetColorTexture(r, g, b, a)
        return texture
    end
    local function sync()
        if db.profile ~= "Custom" then
            local tip = db.profile == "Minimal" and "Off" or db.profile == "Detailed" and "Detailed" or "Basic"
            if db.tip ~= tip or db.hideXP or db.hideKills or db.hideBonus or db.compact or db.time ~= "hm" then
                db.profile = "Custom"
            end
        end
        for name, tab in pairs(tabs) do
            local active = name == page
            tab.body:SetShown(active)
            tab.line:SetShown(active)
            tab.text:SetTextColor(1, active and .82 or 1, active and 0 or 1)
        end
        for _, update in ipairs(updates) do update() end
        help:SetText(confirm and "Reset all four tabs? Position and saved clears will stay." or "Shift-drag the unlocked widget to move it.")
        reset:SetText(confirm and "Confirm reset" or "Restore defaults")
        if GameFontNormalSmall then style(preview) end
        local line = lineFor(110522, 260, 16000, 105, 6300, db.disableQuests and 0 or 18400)
        preview:SetText(line ~= "" and line or "All fields hidden")
        updateRunStatus()
    end
    updateRunStatus = function()
        if page ~= "Dungeons" or not panel:IsShown() then return end
        save:SetEnabled(run ~= nil and not db.noRuns)
        status:SetText(db.noRuns and "Tracking off" or run and ("Tracking " .. run.name)
            or missedEntry and "Waiting for next dungeon"
            or db.clears[1] and ("Last clear: " .. db.clears[1].name) or "No clears saved yet")
    end
    local function change()
        confirm = false
        applySize()
        render()
        sync()
    end
    local function selectTab(name)
        page, confirm = name, false
        sync()
    end
    for i, name in ipairs({"Display", "Quests", "Reputation", "Dungeons"}) do
        local tab = CreateFrame("Button", nil, panel)
        tab:SetSize(114, 32)
        tab:SetPoint("TOPLEFT", 16 + (i-1)*114, -44)
        tab:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        local text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("CENTER")
        text:SetText(name)
        tab:SetScript("OnClick", function() selectTab(name) end)
        local body = CreateFrame("Frame", nil, panel)
        body:SetPoint("TOPLEFT", 16, -88)
        body:SetSize(456, 380)
        tabs[name] = {body=body, text=text, line=fill(tab, 0, 30, 114, 2, 1, .78, .15, 1)}
    end
    local body = tabs.Display.body
    local function heading(text, y)
        labelAt(body, text, 0, y, "GameFontNormal")
    end
    local function hint(text, y)
        local note = labelAt(body, text, 0, y, "GameFontHighlightSmall")
        note:SetTextColor(.75, .78, .82)
    end
    local function action(x, y, title, fn)
        local button = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
        button:SetPoint("TOPLEFT", x, -y)
        button:SetSize(162, 26)
        button:SetText(title)
        button:SetScript("OnClick", function() if fn() ~= false then change() end end)
        return button
    end
    local function bind(control, label, allowed, update)
        updates[#updates+1] = function()
            local enabled = not allowed or allowed()
            control:SetEnabled(enabled)
            local c = enabled and 1 or .55
            label:SetTextColor(c, c, c)
            update()
        end
    end
    local function toggle(x, y, title, key, invert, allowed, after)
        local box = CreateFrame("CheckButton", nil, body, "UICheckButtonTemplate")
        box:SetPoint("TOPLEFT", x-4, -y)
        box:SetSize(26, 26)
        box:SetHitRectInsets(0, -188, 0, 0)
        local label = labelAt(box, title, 30, 6)
        box:SetScript("OnClick", function()
            db[key] = not db[key]
            if after then after() end
            change()
        end)
        bind(box, label, allowed, function() box:SetChecked((not not db[key]) ~= (invert or false)) end)
    end
    local function menu(x, y, title, key, values, names, set, allowed)
        local dropdown = CreateFrame("DropdownButton", nil, body, "WowStyle1DropdownTemplate")
        dropdown:SetPoint("TOPLEFT", x, -y-17)
        dropdown:SetWidth(214)
        local label = labelAt(dropdown, title, 0, -17)
        if key == "profile" then dropdown:SetDefaultText("Custom") end
        local function selected(value) return db[key] == value end
        local function choose(value)
            if set then set(value) else db[key] = value end
            change()
        end
        dropdown:SetupMenu(function(_, root)
            for _, value in ipairs(values) do
                root:CreateRadio(names and names[value] or tostring(value), selected, choose, value)
            end
        end)
        bind(dropdown, label, allowed, function() dropdown:GenerateMenu() end)
    end
    local function setWindow(size)
        if db.window == size then return end
        yields, batchRep = {}, nil
        db.window = size
        clearWindow()
        if size == 1 then perKill = db.baseXP end
    end
    local function preset(name)
        db.profile = name
        db.hideBonus, db.hideKills, db.hideXP = false, false, false
        db.compact, db.time = false, "hm"
        db.tip = name == "Minimal" and "Off" or name == "Detailed" and "Detailed" or "Basic"
    end
    fill(body, 0, 0, 456, 58, 0, 0, 0, .42)
    labelAt(body, "Preview", 10, 6, "GameFontNormalSmall")
    preview = labelAt(body, "", 10, 25)
    preview:SetWidth(436)
    preview:SetJustifyH("LEFT")
    menu(0, 72, "Profile", "profile", {"Minimal", "Standard", "Detailed"}, nil, preset)
    menu(238, 72, "Text size", "size", sizes, sizeLabels)
    toggle(0, 126, "Kills", "hideKills", true)
    toggle(238, 126, "Boosted kills", "hideBonus", true, function() return not db.hideKills end)
    toggle(0, 154, "Remaining XP", "hideXP", true)
    toggle(238, 154, "Compact numbers", "compact")
    menu(0, 194, "Time format", "time", {"hm", "clock", "minutes", "off"}, formats)
    menu(238, 194, "Tooltip", "tip", {"Off", "Basic", "Detailed"})
    menu(0, 252, "Estimate", "window", {1,5,10,25},
        windows, setWindow)
    toggle(238, 252, "Lock position", "locked")
    help = labelAt(body, "", 0, 308, "GameFontHighlightSmall")
    action(0, 336, "Reset position", resetPosition)
    reset = action(294, 336, "Restore defaults", function()
        if not confirm then confirm = true sync() return false end
        local resume = db.noRuns
        db.disableRep, db.repMode, db.noAutoRep, db.noRepClick = false,false,false,false
        db.repName, db.hideRepKills, db.hideRepPoints, db.hideStanding = false,false,false,false
        db.runHide, db.runScale, db.noRuns, db.hideRuns, db.runQuests = 1,90,false,false,false
        setWindow(1)
        preset("Standard")
        db.size, db.locked = 100, false
        db.disableQuests, db.hideQuestXP, db.hideReady = false, false, false
        db.questKills, db.questTime, db.questBar = false, false, false
        scanQuests()
        refreshFaction(true)
        if resume then enterZone() end
    end)
    body = tabs.Quests.body
    local function quests() return not db.disableQuests end
    local function timer() return quests() and db.time ~= "off" end
    toggle(0, 0, "Track quest XP", "disableQuests", true, nil, scanQuests)
    hint("Only completed quests with known XP rewards count.", 34)
    heading("Show rewards", 80)
    toggle(0, 104, "Yellow XP on widget", "hideQuestXP", true, quests)
    toggle(238, 104, "Blizzard XP bar", "questBar", false, quests)
    toggle(0, 136, "Ready to Level", "hideReady", true, timer)
    hint("Replaces the timer when turn-ins cover the remaining XP.", 170)
    heading("Subtract completed quest XP from estimates", 218)
    toggle(0, 242, "Kill count", "questKills", false, function() return quests() and not db.hideKills end)
    toggle(238, 242, "Time to level", "questTime", false, timer)
    hint("Enable kills or a time format on Display to use these estimates.", 276)

    body = tabs.Reputation.body
    local function rep() return not db.disableRep end
    toggle(0, 0, "Track reputation", "disableRep", true, nil, function() refreshFaction(true) end)
    hint("Choose a watched faction in Blizzard's Reputation panel.", 34)
    heading("Switch between XP and reputation", 80)
    toggle(0, 104, "Prefer reputation", "repMode", false, rep)
    toggle(238, 104, "Auto at max level", "noAutoRep", true, rep)
    toggle(0, 136, "Click to switch", "noRepClick", true, rep)
    heading("Visible fields", 204)
    toggle(0, 228, "Faction name", "repName", false, rep)
    toggle(238, 228, "Kills remaining", "hideRepKills", true, rep)
    toggle(0, 260, "Reputation left", "hideRepPoints", true, rep)
    toggle(238, 260, "Next standing", "hideStanding", true, rep)
    hint("Kills use the Display estimate. At max level, target the enemy.", 304)

    body = tabs.Dungeons.body
    local function tracking() return not db.noRuns end
    local function runsVisible() return tracking() and not db.hideRuns end
    toggle(0, 0, "Track runs", "noRuns", true, nil, enterZone)
    toggle(238, 0, "Show runs line", "hideRuns", true, tracking)
    hint("Enable tracking before entering to measure a full run.", 34)
    heading("Run estimate", 80)
    menu(0, 108, "Hide after", "runHide", {1,2,3,4,5,6}, visibility, function(value)
        db.runHide = value
        outdoorKills, deadline, expired = 0,nil,false
    end, runsVisible)
    menu(238, 108, "Runs size", "runScale", sizes, sizeLabels, nil, runsVisible)
    hint("Timers start on the first outdoor kill.", 164)
    toggle(0, 192, "Subtract quest XP", "runQuests", false, function() return tracking() and quests() end)
    heading("Current dungeon", 246)
    status = labelAt(body, "", 0, 272)
    status:SetWidth(282)
    status:SetJustifyH("LEFT")
    save = action(294, 266, "Save clear", function() SlashCmdList.SIMPLEXPTRACKER("finish") end)
    hint("If a clear is missed, save it after rewards arrive and before leaving.", 310)
    panel:SetScript("OnShow", function() selectTab(page) end)
    local category = Settings.RegisterCanvasLayoutCategory(panel, "Simple XP Tracker")
    Settings.RegisterAddOnCategory(category)
    return function()
        if panel:IsShown() then selectTab(page) end
    end
end

frame:RegisterEvent("ADDON_LOADED")
local function confirmRun(lfg)
    if lfg and recentClear and GetTime() - recentClear.saved <= REWARD_WINDOW then
        run, recentClear = recentClear, nil
        run.confirmed = nil
    end
    if not run then return end
    if lfg then run.lfg = true end
    if run.queued then return end
    if run.confirmed and GetTime() - run.confirmed > REWARD_WINDOW then return end
    local completed = run
    run.confirmed, run.queued = run.confirmed or GetTime(), true
    C_Timer.After(2,function()
        if run ~= completed then return end
        run.queued = false
        finishRun()
        render()
    end)
end

frame:SetScript("OnEvent", function(self, event, arg, second, third, fourth, success)
    if event == "ADDON_LOADED" then
        if arg ~= addon then return end
        self:UnregisterEvent(event)
        loadPreferences()
        local db = SimpleXPTrackerDB
        if db.tip ~= "Detailed" and db.tip ~= "Off" then db.tip = "Basic" end
        if db.profile ~= "Minimal" and db.profile ~= "Detailed" and db.profile ~= "Custom" then db.profile = "Standard" end
        applySize()
        position()
        db.runHide = visibility[db.runHide] and db.runHide or 1
        syncOptions = registerOptions()
        for _, name in ipairs({"BOSS_KILL","ENCOUNTER_END","LFG_COMPLETION_REWARD"}) do
            if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(name) then
                pcall(self.RegisterEvent,self,name)
            end
        end
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
            "CHAT_MSG_COMBAT_XP_GAIN", "UPDATE_EXHAUSTION", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN"}) do
            self:RegisterEvent(name)
        end
        self:RegisterEvent("UPDATE_FACTION")
        self:RegisterUnitEvent("UNIT_HEALTH","target")
        self:RegisterUnitEvent("UNIT_AURA", "player")
        SLASH_SIMPLEXPTRACKER1 = "/sxp"
        SlashCmdList.SIMPLEXPTRACKER = function(cmd)
            cmd = cmd:lower():match("^%s*(.-)%s*$")
            local mode = cmd:match("^time%s+(%a+)$")
            if formats[mode] then
                SimpleXPTrackerDB.time = mode
                render()
                if syncOptions then syncOptions() end
                print("Simple XP Tracker: time format " .. mode)
            elseif cmd == "finish" then
                print(finishRun() and "Dungeon clear saved." or "No active run with measurable rewards.")
                render()
            elseif cmd == "reset" then
                resetPosition()
            else
                print("Simple XP Tracker: Shift-drag to move. /sxp reset for position. /sxp time hm, clock, minutes or off.")
            end
        end
    else
        if event == "BOSS_KILL" or event == "ENCOUNTER_END" or event == "LFG_COMPLETION_REWARD" then
            if event == "LFG_COMPLETION_REWARD" or
                ((event == "BOSS_KILL" or (readable(success) and success == 1)) and finalBoss(arg,second)) then
                confirmRun(event == "LFG_COMPLETION_REWARD")
            end
            return
        end
        if event == "CHAT_MSG_COMBAT_XP_GAIN" and run and readable(arg) and type(arg) == "string" then
            local killed = arg:match("^(.+) dies, you gain %d+ experience")
            if killed and finalBoss(nil,killed) then confirmRun() end
        end
        if event == "UNIT_HEALTH" then targetHealth() return end
        if event == "UPDATE_FACTION" then
            refreshFaction()
            local attempt = run or recentClear
            if attempt and (not faction or attempt.faction ~= faction.id) then attempt.faction = nil end
            if run and run.confirmed then confirmRun() end
            render()
            return
        end
        if event == "QUEST_TURNED_IN" then
            local attempt = run or recentClear
            if attempt then
                if readable(second) and type(second) == "number" then
                    attempt.quests = attempt.quests + second
                else
                    attempt.invalid = true
                end
                attempt.faction = nil
            end
            batchRep, blockedUntil = nil, GetTime()+1
        end
        if event == "PLAYER_ENTERING_WORLD" then
            refreshFaction(true)
        end
        if event == "QUEST_LOG_UPDATE" or event == "QUEST_TURNED_IN" then
            queueScan()
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then scanQuests() end
        local previousLevel = level
        local fresh = record(event, arg)
        if event == "PLAYER_ENTERING_WORLD" then
            if run and run.confirmed and (run.queued or GetTime() - run.confirmed <= REWARD_WINDOW) then finishRun() end
            enterZone(not arg and not second and (fresh or capped()))
            render()
        elseif event == "PLAYER_XP_UPDATE" and run and run.confirmed then
            confirmRun()
        end
        if previousLevel ~= level and event ~= "PLAYER_ENTERING_WORLD" then queueScan() end
        if event == "PLAYER_REGEN_ENABLED" then
            C_Timer.After(0.25, function()
                if not combat then record("PLAYER_REGEN_ENABLED") end
            end)
        end
    end
end)
