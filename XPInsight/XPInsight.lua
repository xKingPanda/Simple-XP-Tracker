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
local rested = 0
local gains = {}
local expiry, displayed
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

local function killText(left)
    local normal = math.ceil(left / perKill)
    local count = "|cffffd166" .. normal
    if not XPInsightDB.hideBonus and (percent() > 100 or rested > 0) then
        -- The rested pool covers total doubled XP, including the ordinary half.
        local extra = math.floor(math.min(rested, left) / 2)
        local rate = math.max(1, math.floor(perKill * percent() / 100 + 0.5))
        local boosted = math.ceil((left - extra) / rate)
        count = count .. " |cff66aaff(" .. boosted .. ")|r|cffffd166"
    end
    return count .. (normal == 1 and " kill" or " kills") .. "|r"
end

local function formatTime(seconds)
    local mode = XPInsightDB.time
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
    frame:SetPoint("CENTER", UIParent, "CENTER", XPInsightDB.x or 0, XPInsightDB.y or -150)
end

frame:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() then self:StartMoving() end
end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local cx, cy = UIParent:GetCenter()
    XPInsightDB.x, XPInsightDB.y = x - cx, y - cy
    position()
end)

local function estimateTime(now, remaining)
    while gains[1] and now - gains[1].time >= 300 do table.remove(gains, 1) end
    if #gains < 3 then return end
    local elapsed = gains[#gains].time - gains[1].time
    if elapsed < 30 then return end
    local total = 0
    for i = 2, #gains do total = total + gains[i].xp end
    local seconds = math.ceil(remaining * elapsed / total)
    return formatTime(seconds)
end

local function render()
    if expiry then expiry:Cancel(); expiry = nil end
    local cap = UnitXPMax("player")
    if not readable(cap) or not cap then return end
    if not last or cap <= last or (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()) then
        frame:Hide()
        return
    end
    local left = cap - last
    local parts = {}
    if perKill then
        parts[1] = killText(left)
    end
    parts[#parts + 1] = "|cffffffff" .. BreakUpLargeNumbers(left) .. " XP|r"
    local eta = estimateTime(GetTime(), left)
    if eta then
        parts[#parts + 1] = "|cffc2deea" .. eta .. "|r"
        expiry = C_Timer.NewTimer(math.max(0.1, gains[1].time + 300 - GetTime()), render)
    end
    local line = table.concat(parts, " |cffa6bcc8|||r ")
    if line ~= displayed then
        displayed = line
        label:SetText(line)
        frame:SetWidth(label:GetStringWidth() + 6)
    end
    frame:Show()
end

-- Accept one named kill only when the matching XP delta arrives in the same burst.
local function settle()
    local batch = pending
    pending = nil
    if not batch then return end
    if batch.count == 1 and batch.delta > 0 and batch.amount == batch.delta and not batch.invalid then
        local ordinary = batch.amount - math.min(math.floor(batch.pool / 2), math.floor(batch.amount / 2))
        perKill = math.max(1, math.floor(ordinary * 100 / batch.percent + 0.5))
        XPInsightDB.baseXP = perKill
    end
    render()
end

local combat = false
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
        local food, sleep = stacks("Well Fed"), stacks("Well-Rested")
        auraChanged = food ~= fed or sleep ~= bag
        if food == nil or sleep == nil then
            if pending then pending.invalid = true end
            food, sleep = fed, bag
            auraChanged = false
        end
        fed, bag = food, sleep
        if event == "UNIT_AURA" and not auraChanged then return end
    end
    local xp, lvl, bonus = UnitXP("player"), UnitLevel("player"), GetXPExhaustion()
    if not readable(xp) or not readable(lvl) then
        if pending then pending.invalid = true end
        return
    end
    local reset = not last or level ~= lvl or xp < last or event == "PLAYER_ENTERING_WORLD"
    local delta = reset and 0 or xp - last
    local previousPool = rested
    if readable(bonus) and (not locked or bonus ~= nil) then
        rested = math.max(0, bonus or 0)
    end
    local changed = auraChanged or previousPool ~= rested
    if reset then gains, pending = {}, nil end
    if pending and auraChanged then pending.invalid = true end
    last, level = xp, lvl
    if delta > 0 then gains[#gains + 1] = {time = GetTime(), xp = delta} end
    local chat = event == "CHAT_MSG_COMBAT_XP_GAIN"
    if chat or delta > 0 then
        if not pending then
            pending = {count = 0, delta = 0, pool = previousPool, percent = percent()}
            local batch = pending
            C_Timer.After(0.5, function() if pending == batch then settle() end end)
        end
        pending.delta = pending.delta + delta
        if auraChanged or reset then pending.invalid = true end
        if chat then
            pending.count = pending.count + 1
            if readable(message) and type(message) == "string" then
                pending.amount = tonumber(message:match("^.+ dies, you gain (%d+) experience"))
            else
                pending.invalid = true
            end
        end
    end
    if not pending and (reset or changed or event == "PLAYER_REGEN_ENABLED") then
        render()
    end
end

local function registerOptions()
    if not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("XP Insight")
    local function button(y, action)
        local control = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        control:SetSize(275, 26)
        control:SetPoint("TOPLEFT", 16, y)
        control:SetScript("OnClick", action)
        return control
    end
    local formats = {hm = "Hours and minutes", clock = "Clock", minutes = "Minutes", off = "Hidden"}
    local nextMode = {hm = "clock", clock = "minutes", minutes = "off", off = "hm"}
    local time, boost
    local function refresh()
        time:SetText("Time to level: " .. (formats[XPInsightDB.time] or formats.hm))
        boost:SetText("Boosted kills: " .. (XPInsightDB.hideBonus and "Hidden" or "Shown"))
    end
    time = button(-58, function()
        XPInsightDB.time = nextMode[XPInsightDB.time or "hm"] or "hm"
        refresh()
        render()
    end)
    boost = button(-92, function()
        XPInsightDB.hideBonus = not XPInsightDB.hideBonus
        refresh()
        render()
    end)
    button(-138, function()
        XPInsightDB.x, XPInsightDB.y = nil, nil
        position()
    end):SetText("Reset widget position")
    panel:SetScript("OnShow", refresh)
    local category = Settings.RegisterCanvasLayoutCategory(panel, "XP Insight")
    Settings.RegisterAddOnCategory(category)
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= addon then return end
        self:UnregisterEvent(event)
        XPInsightDB = XPInsightDB or {}
        perKill = XPInsightDB.baseXP
        position()
        registerOptions()
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
            "CHAT_MSG_COMBAT_XP_GAIN", "UPDATE_EXHAUSTION"}) do
            self:RegisterEvent(name)
        end
        self:RegisterUnitEvent("UNIT_AURA", "player")
        SLASH_XPINSIGHT1 = "/xpi"
        SlashCmdList.XPINSIGHT = function(cmd)
            local mode = cmd:lower():match("^time%s+(%a+)%s*$")
            if mode == "hm" or mode == "clock" or mode == "minutes" or mode == "off" then
                XPInsightDB.time = mode
                render()
                print("XP Insight: time format " .. mode)
            elseif cmd == "reset" then
                XPInsightDB.x, XPInsightDB.y = nil, nil
                position()
            else
                print("XP Insight: Shift-drag to move. /xpi reset for position. /xpi time hm, clock, minutes or off.")
            end
        end
    else
        record(event, arg)
        if event == "PLAYER_REGEN_ENABLED" then
            C_Timer.After(0.25, function()
                if not combat then record("PLAYER_REGEN_ENABLED") end
            end)
        end
    end
end)
