-- Pet: shows whether Growl or Cower is on autocast, and swaps them with one click.
-- Only a real click on a secure button may change autocast, so the addon can't do it by itself.
local _, ns = ...

local GROWL, COWER = "Growl", "Cower" -- enUS client names
local petSlots = NUM_PET_ACTION_SLOTS or 10

local forceGrowl = "/petautocastoff " .. COWER .. "\n/petautocaston " .. GROWL
local forceCower = "/petautocaston " .. COWER -- only for pets without Growl
-- Flipping both swaps them, and stays correct on repeated clicks in combat,
-- where the addon can't rewrite the button's macro.
local swapBoth = "/petautocasttoggle " .. GROWL .. "\n/petautocasttoggle " .. COWER

-- Runs inside Blizzard's secure code on every click, so it also works in combat. The first left-click
-- uses "firstmacro" if there is one, and the rest use "nextmacro".
local chooseMacro = [[
    local first = self:GetAttribute("firstmacro")
    self:SetAttribute("firstmacro", nil)
    if button == "LeftButton" then
        self:SetAttribute("*macrotext1", first or self:GetAttribute("nextmacro"))
    end
]]

local states = {
    growl = { label = "GROWL", color = { 1, 0.25, 0.2 }, icon = GROWL },
    cower = { label = "COWER", color = { 0.3, 0.7, 1 }, icon = COWER },
    both = { label = "BOTH!", color = { 1, 0.82, 0 }, icon = GROWL },
    none = { label = "NONE", color = { 0.6, 0.6, 0.6 }, icon = GROWL },
}
local fallbackIcons = {
    [GROWL] = "Interface\\Icons\\Ability_Physical_Taunt",
    [COWER] = "Interface\\Icons\\Ability_Druid_Cower",
}

local button
local pendingApply = false

-- Returns autocast on/off plus the icon, or nil if the pet doesn't have the spell.
local function getAutocast(spellName)
    for slot = 1, petSlots do
        local name, texture, isToken, _, allowed, enabled = GetPetActionInfo(slot)
        if not ns.IsSecret(name) and not ns.IsSecret(enabled) and not isToken and name == spellName and allowed then
            return enabled and true or false, texture
        end
    end
    -- Known but dragged off the pet bar
    if C_Spell.GetSpellInfo(spellName) then
        local allowed, enabled = C_Spell.GetSpellAutoCast(spellName)
        if not ns.IsSecret(enabled) and allowed then
            return enabled and true or false, C_Spell.GetSpellTexture(spellName)
        end
    end
    return nil
end

local function getState()
    local growlOn, growlIcon = getAutocast(GROWL)
    local cowerOn, cowerIcon = getAutocast(COWER)
    local name
    if growlOn and cowerOn then name = "both"
    elseif growlOn then name = "growl"
    elseif cowerOn then name = "cower"
    else name = "none" end
    return name, { [GROWL] = growlIcon, [COWER] = cowerIcon }, growlOn ~= nil, cowerOn ~= nil
end

-- Returns the macro for repeated left-clicks, and a different one for the first click if it's needed.
local function getLeftClickMacros(stateName, hasGrowl, hasCower)
    if hasGrowl and hasCower then
        -- With both or neither on there is nothing to swap, so the first click picks Growl.
        local canSwap = stateName == "growl" or stateName == "cower"
        return swapBoth, not canSwap and forceGrowl or nil
    end
    -- A pet with only one of them keeps it on.
    if hasGrowl then return forceGrowl end
    if hasCower then return forceCower end
    -- No pet yet. One called in combat most likely has one of the two on, so be ready to swap.
    return swapBoth
end

local function updateDisplay()
    local stateName, icons, hasGrowl, hasCower = getState()
    local state = states[stateName]
    button.icon:SetTexture(icons[state.icon] or fallbackIcons[state.icon])
    button.icon:SetDesaturated(stateName == "none")
    button.label:SetText(state.label)
    button.label:SetTextColor(unpack(state.color))
    button.border:SetColorTexture(unpack(state.color))
    if not InCombatLockdown() then
        local nextMacro, firstMacro = getLeftClickMacros(stateName, hasGrowl, hasCower)
        button:SetAttribute("nextmacro", nextMacro)
        button:SetAttribute("firstmacro", firstMacro)
        button:SetAttribute("*macrotext1", firstMacro or nextMacro)
    end
end

local function apply()
    if not button then return end -- logged in during combat; see start()
    updateDisplay()
    if InCombatLockdown() then
        pendingApply = true -- secure buttons can't be shown or hidden in combat
        return
    end
    pendingApply = false
    if ns.unlocked then
        UnregisterStateDriver(button, "visibility")
        button:Show()
    elseif ns.db.petEnabled then
        RegisterStateDriver(button, "visibility", "[@pet,exists,nodead] show; hide")
    else
        UnregisterStateDriver(button, "visibility")
        button:Hide()
    end
end

local function showTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Pet autocast")
    local _, _, hasGrowl, hasCower = getState()
    GameTooltip:AddLine("Left-click: swap Growl and Cower", 1, 1, 1)
    GameTooltip:AddLine("Right-click: Growl on, Cower off", 1, 1, 1)
    if not hasGrowl then GameTooltip:AddLine("This pet doesn't have Growl.", 1, 0.3, 0.3) end
    if not hasCower then GameTooltip:AddLine("This pet doesn't have Cower.", 1, 0.3, 0.3) end
    GameTooltip:Show()
end

local function createButton()
    local anchor = ns.CreateAnchor("pet", "Pet", 44, 44, 220, -160)

    button = CreateFrame("Button", "GalsHunterToolsPetButton", UIParent, "SecureActionButtonTemplate")
    button:SetSize(40, 40)
    button:SetPoint("CENTER", anchor, "CENTER")
    -- Acts on release only, so chooseMacro runs exactly once per click.
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    -- The * makes them work while Shift, Ctrl or Alt is held too.
    button:SetAttribute("*type1", "macro")
    button:SetAttribute("*type2", "macro")
    button:SetAttribute("*macrotext1", swapBoth)
    button:SetAttribute("*macrotext2", forceGrowl)
    button:SetAttribute("nextmacro", swapBoth)
    SecureHandlerWrapScript(button, "OnClick", button, chooseMacro)

    button.border = button:CreateTexture(nil, "BACKGROUND")
    button.border:SetPoint("TOPLEFT", -2, 2)
    button.border:SetPoint("BOTTOMRIGHT", 2, -2)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.label = button:CreateFontString(nil, "OVERLAY")
    button.label:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    button.label:SetPoint("TOP", button, "BOTTOM", 0, -4)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PET_BAR_UPDATE")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterUnitEvent("UNIT_PET", "player")
    frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" and pendingApply then
            apply()
        else
            updateDisplay()
        end
    end)
end

local function start()
    if not InCombatLockdown() then
        createButton()
        return
    end
    -- Secure buttons can't be set up in combat (e.g. after a /reload mid-fight), so wait it out.
    local waiter = CreateFrame("Frame")
    waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
    waiter:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        createButton()
        apply()
    end)
end

function ns.PrintPetStatus()
    local stateName, _, hasGrowl, hasCower = getState()
    ns.Print(("pet autocast: %s (has Growl: %s, has Cower: %s)"):format(
        states[stateName].label, hasGrowl and "yes" or "no", hasCower and "yes" or "no"))
end

table.insert(ns.modules, { Start = start, Apply = apply })
