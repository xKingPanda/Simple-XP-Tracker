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

local last, level, rested, perKill, pending
local gains = {}
local expiry, displayed
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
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
    if seconds < 60 then return seconds .. "s" end
    return math.ceil(seconds / 60) .. "m"
end

local function render()
    if expiry then expiry:Cancel(); expiry = nil end
    local cap = UnitXPMax("player")
    if not readable(cap) or not last or cap <= last or (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()) then
        frame:Hide()
        return
    end
    local left = cap - last
    local parts = {}
    if perKill then
        local n = math.ceil(left / perKill)
        parts[1] = "|cffffd166" .. n .. (n == 1 and " kill" or " kills") .. "|r"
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
        perKill = batch.amount
    elseif batch.count > 1 or batch.kill or batch.invalid then
        perKill = nil
    end
    render()
end

local function record(event, message)
    local xp, lvl, bonus = UnitXP("player"), UnitLevel("player"), GetXPExhaustion()
    if not readable(xp) or not readable(lvl) or not readable(bonus) then
        last, pending, perKill = nil, nil, nil
        frame:Hide()
        return
    end
    local reset = not last or level ~= lvl or xp < last or event == "PLAYER_ENTERING_WORLD"
    local delta = reset and 0 or xp - last
    local changed = rested ~= (bonus ~= nil and bonus > 0)
    if reset then gains, pending = {}, nil end
    if reset or changed or event == "GROUP_ROSTER_UPDATE" then
        perKill = nil
        if pending then pending.invalid = true end
    end
    last, level, rested = xp, lvl, bonus ~= nil and bonus > 0
    if delta > 0 then gains[#gains + 1] = {time = GetTime(), xp = delta} end
    local chat = event == "CHAT_MSG_COMBAT_XP_GAIN"
    if chat or delta > 0 then
        if not pending then
            pending = {count = 0, delta = 0}
            local batch = pending
            C_Timer.After(0.5, function() if pending == batch then settle() end end)
        end
        pending.delta = pending.delta + delta
        if changed or reset then pending.invalid = true end
        if chat then
            pending.count = pending.count + 1
            if readable(message) and type(message) == "string" then
                pending.kill = message:find(" dies, ", 1, true) ~= nil
                pending.amount = tonumber(message:match("^.+ dies, you gain (%d+) experience"))
            else
                pending.invalid = true
            end
        end
    end
    if not pending and (reset or changed or event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_REGEN_ENABLED") then
        render()
    end
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= addon then return end
        self:UnregisterEvent(event)
        XPInsightDB = XPInsightDB or {}
        position()
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_REGEN_ENABLED",
            "CHAT_MSG_COMBAT_XP_GAIN", "GROUP_ROSTER_UPDATE", "UPDATE_EXHAUSTION"}) do
            self:RegisterEvent(name)
        end
        SLASH_XPINSIGHT1 = "/xpi"
        SlashCmdList.XPINSIGHT = function(cmd)
            if cmd == "reset" then
                XPInsightDB = {}
                position()
            else
                print("XP Insight: Shift-drag to move. /xpi reset restores the position.")
            end
        end
    else
        record(event, arg)
    end
end)
