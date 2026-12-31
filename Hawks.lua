-- Hawks: shows how many Summon Hawk hawks are active on the action button(s) holding the spell.
-- Forever blocks addon access to the combat log, so hawks are tracked by your own casts plus a timer.
local _, ns = ...

local hawkSpellName = "Summon Hawk" -- enUS client name; or pin an ID with /ght hawk id <spellID>
local dismissPetName = "Dismiss Pet" -- also dismisses your hawks
local hawkDuration = 18             -- seconds each hawk lasts
local maxHawks = 2                  -- max hawks active at once

-- Blizzard's keyboard and mouse bars. The console / handheld bars are added in ForEachActionButton.
local buttonPrefixes = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarRightButton",
    "MultiBarLeftButton",
    "MultiBar5Button",
    "MultiBar6Button",
    "MultiBar7Button",
}

local activeHawks = {} -- expiry timestamps, oldest first
local overlays = {}    -- button -> { text = FontString, tracked = bool }
local debugMode = false
local rescanQueued = false

local function isHawkSpell(spellId)
    if not spellId or ns.IsSecret(spellId) then return false end
    if ns.db.hawkSpellId then return spellId == ns.db.hawkSpellId end
    return C_Spell.GetSpellName(spellId) == hawkSpellName
end

local function pruneHawks()
    local now = GetTime()
    for i = #activeHawks, 1, -1 do
        if activeHawks[i] <= now then table.remove(activeHawks, i) end
    end
end

local function getLabel()
    return ns.db.hawkEnabled and #activeHawks > 0 and tostring(#activeHawks) or ""
end

local function refreshDisplay()
    pruneHawks()
    local label = getLabel()
    for _, overlay in pairs(overlays) do
        overlay.text:SetText(overlay.tracked and label or "")
    end
end

local function buttonHasHawk(button)
    local slot = button.action
    if not slot or slot == 0 then return false end
    local actionType, id = GetActionInfo(slot)
    if actionType == "spell" then
        return isHawkSpell(id)
    elseif actionType == "macro" then
        return isHawkSpell(id) or isHawkSpell(GetMacroSpell(id))
    end
    return false
end

local function addOverlay(button)
    if overlays[button] then return end
    -- Holder sits above the cooldown swipe; it is never shown/hidden, only its text changes
    local holder = CreateFrame("Frame", nil, button)
    holder:SetAllPoints(button)
    holder:SetFrameLevel(button:GetFrameLevel() + 10)
    local text = holder:CreateFontString(nil, "OVERLAY")
    text:SetFontObject(NumberFontNormalHuge or GameFontNormalHuge)
    text:SetPoint("CENTER")
    text:SetTextColor(1, 0.82, 0)
    overlays[button] = { text = text, tracked = false }
end

-- Calls the function once for each of Blizzard's action buttons. Also used by the radial menu.
function ns.ForEachActionButton(callback)
    for _, prefix in ipairs(buttonPrefixes) do
        for i = 1, 12 do
            local button = _G[prefix .. i]
            if button then callback(button) end
        end
    end
    -- Both sets of bars always exist, so switching UI mid-session needs nothing extra.
    local pageUnit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    for _, bar in pairs(pageUnit and pageUnit.actionBars or {}) do
        for _, button in ipairs(bar.actionButtons or {}) do callback(button) end
    end
end

-- A gamepad button changes slot when you switch pages, without any game event.
local function onButtonActionChanged(_, button)
    local overlay = overlays[button]
    if not overlay then return end
    overlay.tracked = buttonHasHawk(button)
    overlay.text:SetText(overlay.tracked and getLabel() or "")
end

local function rescanButtons()
    rescanQueued = false
    for button, overlay in pairs(overlays) do
        overlay.tracked = buttonHasHawk(button)
    end
    refreshDisplay()
end

local function onHawkSummoned()
    pruneHawks()
    table.insert(activeHawks, GetTime() + hawkDuration)
    while #activeHawks > maxHawks do table.remove(activeHawks, 1) end
    refreshDisplay()
    C_Timer.After(hawkDuration + 0.1, refreshDisplay)
end

local function clearHawks()
    wipe(activeHawks)
    refreshDisplay()
end

local function start()
    ns.ForEachActionButton(addOverlay)
    rescanButtons()
    EventRegistry:RegisterCallback("ActionButton.OnActionChanged", onButtonActionChanged, ns)

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    frame:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
    frame:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    frame:RegisterEvent("UPDATE_MACROS")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:RegisterEvent("PLAYER_DEAD")
    frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            local _, _, spellId = ...
            if debugMode and spellId and not ns.IsSecret(spellId) then
                ns.Print(("cast: %s (%d)"):format(C_Spell.GetSpellName(spellId) or "?", spellId))
            end
            if isHawkSpell(spellId) then
                onHawkSummoned()
            elseif spellId and not ns.IsSecret(spellId) and C_Spell.GetSpellName(spellId) == dismissPetName then
                clearHawks()
            end
        elseif event == "PLAYER_DEAD" then
            clearHawks()
        else
            -- Defer so Blizzard's own button updates run first; one scan covers a burst of events
            if not rescanQueued then
                rescanQueued = true
                C_Timer.After(0, rescanButtons)
            end
        end
    end)
end

-- Returns the ID and spell name, or nil if there is no such spell.
local function parseSpellId(text)
    local spellId = tonumber(text)
    if not spellId or spellId < 1 or spellId > 2147483647 or spellId ~= math.floor(spellId) then return nil end
    local name = C_Spell.GetSpellName(spellId)
    if name then return spellId, name end
end

function ns.HawkCommand(argument)
    local command, value = strsplit(" ", strtrim(argument or ""), 2)
    command = command:lower()
    value = value and strtrim(value)
    if command == "debug" then
        debugMode = not debugMode
        ns.Print("hawk debug " .. (debugMode and "on" or "off"))
    elseif command == "id" then
        local spellId, spellName
        if value then
            spellId, spellName = parseSpellId(value)
            if not spellId then
                ns.Print("'" .. value .. "' isn't a spell ID, so nothing changed.")
                return
            end
        end
        ns.db.hawkSpellId = spellId
        ns.Print("hawk matching " .. (spellId and ("spell ID %d: %s (this rank only)"):format(spellId, spellName) or ("name '" .. hawkSpellName .. "'")))
        rescanButtons()
    elseif command == "test" then
        onHawkSummoned()
    else
        pruneHawks()
        ns.Print(#activeHawks .. " hawk(s) active. Commands: hawk test, hawk debug, hawk id <spellID>")
    end
end

table.insert(ns.modules, { Start = start, Apply = refreshDisplay })
