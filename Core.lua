-- Core: saved settings, module start-up, on-screen alerts and movable anchors.
local _, ns = ...

ns.defaults = {
    hawkEnabled = true,

    ammoEnabled = true,
    ammoSound = true,
    ammoLowTone = "TELL_MESSAGE", -- sound keys are listed in Sounds.lua
    ammoCriticalTone = ns.LOUD_COMBO,
    ammoLow = 400,
    ammoCritical = 100,
    ammoRepeat = 30, -- seconds between critical alarms, 0 = once only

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
}

ns.modules = {} -- each module: { Start = fn, Apply = fn }; Apply runs after any setting changes

function ns.Print(message)
    print("|cffffd100Gal's Hunter Tools|r " .. message)
end

-- Forever hands addons "secret" values in some situations; comparing one is an error.
function ns.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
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
local alertFrame
local severities = {
    soft = { size = 22, seconds = 3, color = { 1, 0.82, 0 } },
    loud = { size = 38, seconds = 5, color = { 1, 0.1, 0.1 } },
}

local function createAlertFrame()
    local anchor = ns.CreateAnchor("alert", "Warnings", 420, 50, 0, 220)
    alertFrame = CreateFrame("Frame", nil, UIParent)
    alertFrame:SetFrameStrata("DIALOG") -- the options window is HIGH and would cover "Test warnings"
    alertFrame:SetAllPoints(anchor)
    alertFrame:Hide()
    alertFrame.text = alertFrame:CreateFontString(nil, "OVERLAY")
    alertFrame.text:SetFont(STANDARD_TEXT_FONT, 38, "THICKOUTLINE")
    alertFrame.text:SetPoint("CENTER")
    alertFrame:SetScript("OnUpdate", function(self)
        local remaining = self.endsAt - GetTime()
        if remaining <= 0 then
            self:Hide()
        elseif self.pulse then
            self:SetAlpha(0.65 + 0.35 * math.cos(remaining * 10))
        else
            self:SetAlpha(math.min(1, remaining))
        end
    end)
end

-- tone is a key from Sounds.lua, or nil/false for no sound.
function ns.Alert(severityName, message, tone)
    local severity = severities[severityName]
    -- A soft notice never covers up a loud one that is still showing.
    local blocked = severityName == "soft" and alertFrame:IsShown() and alertFrame.pulse
    if not blocked then
        alertFrame.text:SetFont(STANDARD_TEXT_FONT, severity.size, "THICKOUTLINE")
        alertFrame.text:SetText(message)
        alertFrame.text:SetTextColor(unpack(severity.color))
        alertFrame.endsAt = GetTime() + severity.seconds
        alertFrame.pulse = severityName == "loud"
        alertFrame.message = message
        alertFrame:Show()
    end
    if tone then ns.PlayTone(tone) end
end

function ns.TestAlerts()
    ns.Alert("soft", "Soft warning", ns.db.ammoLowTone)
    C_Timer.After(3.5, function() ns.Alert("loud", "LOUD WARNING", ns.db.ammoCriticalTone) end)
end

-- Clears a warning early once its cause is fixed.
function ns.ClearAlert(message)
    if alertFrame:IsShown() and alertFrame.message == message then alertFrame:Hide() end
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
        ns.PrintAspectStatus()
        ns.PrintAmmoStatus()
        ns.PrintPetStatus()
    elseif command == "hawk" then
        ns.HawkCommand(argument)
    elseif command == "help" then
        ns.Print("/ght (options), move, reset, test, status, hawk test, hawk debug, hawk id <spellID>")
    else
        ns.OpenOptions()
    end
end
