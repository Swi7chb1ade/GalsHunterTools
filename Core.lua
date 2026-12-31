-- Core: saved settings, module start-up, on-screen alerts and movable anchors.
local addonName, ns = ...

ns.defaults = {
    hawkEnabled = true,

    ammoEnabled = true,
    ammoSound = true,
    ammoLowTone = "TELL_MESSAGE", -- sound keys are listed in Sounds.lua
    ammoCriticalTone = ns.LOUD_COMBO,
    ammoLow = 400,
    ammoLowCombat = false, -- repeat the low warning each time combat starts
    ammoCritical = 100,
    ammoRepeat = 30, -- seconds between critical alarms, 0 = no repeats

    aspectEnabled = true,
    aspectSound = true,
    aspectTone = ns.LOUD_COMBO,
    aspectCombatOnly = false,
    aspectRepeat = 10,

    cancelEnabled = true,
    cancelStacks = 15,
    cancelTone = "TELL_MESSAGE",
    travelCombatWarn = true,
    travelTone = ns.LOUD_COMBO,

    petEnabled = true,

    radialAtCursor = true, -- false = open at the movable "Radial menus" frame

    -- Warning texts. ns.FormatMessage fills in the {names}, and {NAMES} in capitals.
    ammoLowText = "Ammo low: {count}",
    ammoCriticalText = "AMMO CRITICAL: {count}",
    ammoOutText = "OUT OF AMMO!",
    aspectText = "NO ASPECT ACTIVE!",
    removedText = "{ASPECT} REMOVED - SET A NEW ASPECT", -- shown once, then aspectText repeats
    cancelText = "Plainsrunning x{stacks}: cancel {aspect}",
    travelText = "{ASPECT} IS STILL ON!",
}

ns.modules = {} -- each module: { Start = fn, Apply = fn }; Apply runs after any setting changes

function ns.Print(message)
    print("|cffffd100Gal's Hunter Tools|r " .. message)
end

function ns.GetVersion()
    local getMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    return getMetadata(addonName, "Version") or "unknown"
end

function ns.PrintStatus()
    ns.Print("version: " .. ns.GetVersion())
    ns.PrintAspectStatus()
    ns.PrintAmmoStatus()
    ns.PrintPetStatus()
end

-- Forever hands addons "secret" values in some situations; comparing one is an error.
function ns.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

-- Dragging a slider saves every value it passes, so alarms and the auto-cancel wait until it rests.
local lastSliderChange
function ns.SliderChanged()
    lastSliderChange = GetTime()
end

function ns.IsSliderMoving()
    return lastSliderChange ~= nil and GetTime() - lastSliderChange < 1
end

function ns.ApplyAll()
    for _, module in ipairs(ns.modules) do module.Apply() end
end

---------------------------------------------------------------------------
-- Movable anchors: display frames attach to these, so the secure pet button
-- never has to be dragged itself.
---------------------------------------------------------------------------
local anchors = {}
ns.unlocked = false

function ns.CreateAnchor(key, label, width, height, defaultX, defaultY)
    local anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetSize(width, height)
    anchor:SetFrameStrata("DIALOG")
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    anchor:RegisterForDrag("LeftButton")

    anchor.background = anchor:CreateTexture(nil, "BACKGROUND")
    anchor.background:SetAllPoints()
    anchor.background:SetColorTexture(0, 0.6, 1, 0.45)
    anchor.label = anchor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    anchor.label:SetPoint("BOTTOM", anchor, "TOP", 0, 2)
    anchor.label:SetText(label)

    function anchor:Place()
        local saved = ns.db.positions[key]
        self:ClearAllPoints()
        if saved then
            self:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
        else
            self:SetPoint("CENTER", UIParent, "CENTER", defaultX, defaultY)
        end
    end

    function anchor:FinishMove()
        if not self.moving then return end
        self.moving = false
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)
        local point, _, relativePoint, x, y = self:GetPoint(1)
        ns.db.positions[key] = { point, relativePoint, x, y }
    end

    function anchor:SetUnlocked(unlocked)
        self:EnableMouse(unlocked)
        self.background:SetShown(unlocked)
        self.label:SetShown(unlocked)
        if not unlocked then self:FinishMove() end
    end

    anchor:SetScript("OnDragStart", function(self)
        self.moving = true
        self:StartMoving()
    end)
    anchor:SetScript("OnDragStop", anchor.FinishMove)

    anchor:Place()
    anchor:SetUnlocked(false)
    table.insert(anchors, anchor)
    return anchor
end

function ns.SetUnlocked(unlocked)
    if InCombatLockdown() then
        if unlocked then ns.Print("can't move frames in combat.") end
        return
    end
    ns.unlocked = unlocked
    for _, anchor in ipairs(anchors) do anchor:SetUnlocked(unlocked) end
    ns.ApplyAll()
end

function ns.ResetPositions()
    if InCombatLockdown() then
        ns.Print("can't move frames in combat.")
        return
    end
    wipe(ns.db.positions)
    for _, anchor in ipairs(anchors) do anchor:Place() end
end

---------------------------------------------------------------------------
-- Alerts
---------------------------------------------------------------------------
-- Every alert has a source ("ammo", "aspect"...). A source shows one alert at a time, and clears
-- it once the cause is fixed. Alerts from other sources wait for a loud one to finish.
local alertFrame
local alertWidth = 420
local severities = {
    soft = { size = 22, seconds = 3, color = { 1, 0.82, 0 } },
    loud = { size = 38, seconds = 5, color = { 1, 0.1, 0.1 } },
}
local current      -- the alert on screen
local waiting = {} -- alerts still to show, loud ones first

local function showAlert(alert)
    local severity = severities[alert.severity]
    current = alert
    alertFrame.text:SetFont(STANDARD_TEXT_FONT, severity.size, "THICKOUTLINE")
    alertFrame.text:SetText(alert.message)
    alertFrame.text:SetTextColor(unpack(severity.color))
    alertFrame.endsAt = GetTime() + severity.seconds
    alertFrame:Show()
end

local function showNextAlert()
    local alert = table.remove(waiting, 1)
    if alert then
        showAlert(alert)
    else
        current = nil
        alertFrame:Hide()
    end
end

local function dropWaiting(source)
    for i = #waiting, 1, -1 do
        if waiting[i].source == source then table.remove(waiting, i) end
    end
end

local function queueAlert(alert)
    for i, other in ipairs(waiting) do
        if other.source == alert.source and other.severity == alert.severity then
            waiting[i] = alert -- keeps its place in line
            return
        end
    end
    dropWaiting(alert.source)
    local position = #waiting + 1
    if alert.severity == "loud" then
        position = 1
        while waiting[position] and waiting[position].severity == "loud" do position = position + 1 end
    end
    table.insert(waiting, position, alert)
end

local function createAlertFrame()
    local anchor = ns.CreateAnchor("alert", "Warnings", alertWidth, 96, 0, 220) -- fits two loud lines
    alertFrame = CreateFrame("Frame", nil, UIParent)
    alertFrame:SetFrameStrata("DIALOG") -- the options window is HIGH and would cover "Test warnings"
    alertFrame:SetAllPoints(anchor)
    alertFrame:Hide()
    alertFrame.text = alertFrame:CreateFontString(nil, "OVERLAY")
    alertFrame.text:SetFont(STANDARD_TEXT_FONT, 38, "THICKOUTLINE")
    alertFrame.text:SetPoint("CENTER")
    alertFrame.text:SetWidth(alertWidth) -- long warnings wrap instead of running off the screen
    alertFrame:SetScript("OnUpdate", function(self)
        local remaining = self.endsAt - GetTime()
        if remaining <= 0 then
            if waiting[1] then waiting[1].waitedFor = current.source end
            showNextAlert()
        elseif current.severity == "loud" then
            self:SetAlpha(0.65 + 0.35 * math.cos(remaining * 10))
        else
            self:SetAlpha(math.min(1, remaining))
        end
    end)
end

-- tone is a key from Sounds.lua, or nil/false for no sound. It plays at once, even if the text has to wait.
function ns.Alert(source, severity, message, tone)
    local alert = { source = source, severity = severity, message = message }
    if not current then
        showAlert(alert)
    elseif current.source == source then
        dropWaiting(source)
        if current.severity == "loud" and severity == "loud" and #waiting > 0 then
            -- Update the text but keep the end time, so a repeating alarm can't block the others.
            -- Once per turn it may stay up a little longer, so new text can be read.
            alert.extended = current.extended
            if not alert.extended and alertFrame.endsAt < GetTime() + 2 then
                alertFrame.endsAt, alert.extended = GetTime() + 2, true
            end
            current = alert
            alertFrame.text:SetText(message)
        else
            showAlert(alert)
        end
    elseif severity == "loud" and current.severity == "soft" and current.waitedFor ~= source then
        -- (A soft one that just waited for this source gets its full time first.)
        queueAlert(current) -- shown again once the loud one is done
        dropWaiting(source)
        showAlert(alert)
    else
        queueAlert(alert)
    end
    if tone then ns.PlayTone(tone) end
end

-- Removes a source's alert early, once its cause is fixed.
function ns.ClearAlert(source)
    dropWaiting(source)
    if current and current.source == source then showNextAlert() end
end

function ns.TestAlerts()
    ns.Alert("test", "soft", "Soft warning", ns.db.ammoSound and ns.db.ammoLowTone)
    C_Timer.After(3.5, function()
        ns.Alert("test", "loud", "LOUD WARNING", ns.db.ammoSound and ns.db.ammoCriticalTone)
    end)
end

---------------------------------------------------------------------------
-- Start-up
---------------------------------------------------------------------------
local coreFrame = CreateFrame("Frame")
coreFrame:RegisterEvent("PLAYER_LOGIN")
coreFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_DISABLED" then
        -- Fires just before combat lockdown, so frames can still be locked here.
        if ns.unlocked then ns.SetUnlocked(false) end
        return
    end

    GalsHunterToolsDB = GalsHunterToolsDB or {}
    ns.db = GalsHunterToolsDB
    ns.db.positions = ns.db.positions or {}
    for key, value in pairs(ns.defaults) do
        if ns.db[key] == nil then ns.db[key] = value end
    end

    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end

    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    createAlertFrame()
    for _, module in ipairs(ns.modules) do module.Start() end
    ns.CreateOptions()
    ns.ApplyAll()
    ns.started = true
end)

SLASH_GALSHUNTERTOOLS1 = "/ght"
SLASH_GALSHUNTERTOOLS2 = "/galshuntertools"
SlashCmdList.GALSHUNTERTOOLS = function(msg)
    if not ns.started then
        ns.Print("only runs on hunters.")
        return
    end
    local command, argument = strsplit(" ", strtrim(msg or ""), 2)
    command = (command or ""):lower()
    if command == "move" then
        ns.SetUnlocked(not ns.unlocked)
    elseif command == "reset" then
        ns.ResetPositions()
    elseif command == "test" then
        ns.TestAlerts()
    elseif command == "status" then
        ns.PrintStatus()
    elseif command == "hawk" then
        ns.HawkCommand(argument)
    elseif command == "help" then
        ns.Print("/ght (options), move, reset, test, status, hawk test, hawk debug, hawk id <spellID>")
    else
        ns.OpenOptions()
    end
end
