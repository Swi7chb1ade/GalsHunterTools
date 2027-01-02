-- Radial menus: a ring each for your aspects, pet spells and traps, each opened from one action button.
-- Everything clickable is a secure button, so the menus also open and cast in combat. A macro on the
-- action bar opens them ("/click <button name>"), because addons can't add spells of their own.
local _, ns = ...

-- enUS client names, clockwise from the top. Spells you haven't learned are left out.
local menus = {
    aspects = {
        title = "Aspects",
        buttonName = "GalsHunterToolsAspectMenu",
        macroName = "GHT Aspects", -- 16 characters at most
        spells = ns.aspectNames,
    },
    pet = {
        title = "Pet",
        buttonName = "GalsHunterToolsPetMenu",
        macroName = "GHT Pet",
        spells = {
            "Call Pet", "Mend Pet", "Revive Pet", "Dismiss Pet", "Feed Pet",
            "Tame Beast", "Beast Lore", "Beast Training", "Eyes of the Beast",
        },
    },
    traps = {
        title = "Traps",
        buttonName = "GalsHunterToolsTrapMenu",
        macroName = "GHT Traps",
        spells = { "Freezing Trap", "Frost Trap", "Immolation Trap", "Explosive Trap" },
    },
}

local iconSize = 44
local iconSpacing = 54 -- between the centers of neighbouring icons
local minRadius = 72   -- leaves room for the spell name in the middle
local circleTexture = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local fallbackIcon = 134400 -- question mark

local hawkAspectName = "Aspect of the Hawk"
local hawkAspectId = 13165 -- rank 1, for its icon before you've learned it

local created = false
local pendingApply = false

-- These run inside Blizzard's secure code, so they also work in combat.
local toggleMenu = [[
    local menu = self:GetFrameRef("menu")
    if menu:IsShown() then
        menu:Hide()
        return
    end
    for i = 1, self:GetAttribute("othermenus") do
        self:GetFrameRef("othermenu" .. i):Hide()
    end
    menu:ClearAllPoints()
    if self:GetAttribute("atcursor") then
        menu:SetPoint("CENTER", "$cursor")
    else
        menu:SetPoint("CENTER", self, "CENTER")
    end
    menu:Show()
    menu:SetBindingClick(true, "ESCAPE", self:GetName())
]]
local onMenuHidden = [[ self:ClearBindings() ]]
-- The second value makes closeMenu run after the click, once the spell has been cast.
local beforeCast = [[ return nil, "cast" ]]
local closeMenu = [[ owner:Hide() ]]

local function addCircle(parent, layer, inset, r, g, b, a)
    local circle = parent:CreateTexture(nil, layer)
    circle:SetPoint("TOPLEFT", inset, -inset)
    circle:SetPoint("BOTTOMRIGHT", -inset, inset)
    circle:SetTexture(circleTexture)
    circle:SetVertexColor(r, g, b, a)
    return circle
end

local function showSpell(self)
    self.border:SetVertexColor(1, 0.82, 0, 1)
    self.menu.label:SetText(self.spellName)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(self.spellId)
    GameTooltip:Show()
end

local function hideSpell(self)
    self.border:SetVertexColor(0, 0, 0, 1)
    self.menu.label:SetText(self.menu.title)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

-- Greys out a spell you don't have the mana for. Only the picture changes, so this is fine in combat.
local function showAffordable(button)
    -- By name, like the cast itself, so it's the cost of your highest rank.
    local _, notEnoughMana = C_Spell.IsSpellUsable(button.spellName)
    button.icon:SetDesaturated(notEnoughMana)
    local brightness = notEnoughMana and 0.4 or 1
    button.icon:SetVertexColor(brightness, brightness, brightness)
end

local function showCooldown(button)
    -- The game hides the numbers from addons in combat, so pass its duration object straight on.
    -- true: leave out the short global cooldown after every cast.
    local duration = C_Spell.GetSpellCooldownDuration(button.spellName, true)
    if duration then
        button.cooldown:SetCooldownFromDurationObject(duration)
    else
        button.cooldown:Clear()
    end
end

local function showState(button)
    showAffordable(button)
    showCooldown(button)
end

local function refreshOpenMenu()
    for _, info in pairs(menus) do
        if info.menu and info.menu:IsShown() then
            for _, button in ipairs(info.menu.buttons) do
                if button:IsShown() then showState(button) end
            end
        end
    end
end

local function createSpellButton(menu)
    local button = CreateFrame("Button", nil, menu, "SecureActionButtonTemplate")
    button.menu = menu
    button:SetSize(iconSize, iconSize)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("type", "spell")
    SecureHandlerWrapScript(button, "OnClick", menu, beforeCast, closeMenu)

    button.border = addCircle(button, "BACKGROUND", -2, 0, 0, 0, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    local mask = button:CreateMaskTexture()
    mask:SetAllPoints()
    mask:SetTexture(circleTexture, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    button.icon:AddMaskTexture(mask)

    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints()
    button.cooldown:SetSwipeTexture(circleTexture, 0, 0, 0, 0.75) -- round, like the icon
    button.cooldown:SetDrawEdge(false)
    button.cooldown:SetDrawBling(false)
    button.cooldown:SetHideCountdownNumbers(false)

    button:SetScript("OnEnter", showSpell)
    button:SetScript("OnLeave", hideSpell)
    button:SetScript("OnShow", showState)
    button:SetScript("OnHide", hideSpell)
    return button
end

local function createMenu(info, anchor)
    local menu = CreateFrame("Frame", nil, UIParent, "SecureHandlerShowHideTemplate")
    menu:Hide()
    menu:SetFrameStrata("DIALOG")
    menu:SetClampedToScreen(true) -- action bars sit at the edge of the screen
    menu:SetAttribute("_onhide", onMenuHidden)
    menu.title = info.title
    menu.buttons = {}
    addCircle(menu, "BACKGROUND", 0, 0, 0, 0, 0.55)
    menu.label = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    menu.label:SetPoint("CENTER")
    menu.label:SetWidth(2 * minRadius - iconSize - 8)
    menu.label:SetText(info.title)
    info.menu = menu

    -- Never shown. The macro clicks it, and its position is where the menu opens when not at the cursor.
    local opener = CreateFrame("Button", info.buttonName, UIParent, "SecureHandlerClickTemplate")
    opener:Hide()
    opener:SetSize(1, 1)
    opener:SetPoint("CENTER", anchor, "CENTER")
    opener:RegisterForClicks("LeftButtonUp")
    opener:SetAttribute("_onclick", toggleMenu)
    info.opener = opener
end

-- Puts every learned spell on the ring. Only call this out of combat.
local function layoutMenu(info)
    local menu = info.menu
    local known = {}
    for _, name in ipairs(info.spells) do
        -- Looking a spell up by name only succeeds when it is in your spellbook.
        local spell = C_Spell.GetSpellInfo(name)
        if spell then table.insert(known, { name = name, id = spell.spellID }) end
    end

    local radius = math.max(minRadius, #known * iconSpacing / (2 * math.pi))
    local size = 2 * radius + iconSize + 16
    menu:SetSize(size, size)
    menu.label:SetText(#known > 0 and info.title or "Nothing learned yet")
    for i, spell in ipairs(known) do
        local button = menu.buttons[i] or createSpellButton(menu)
        menu.buttons[i] = button
        button.spellName, button.spellId = spell.name, spell.id
        button.icon:SetTexture(C_Spell.GetSpellTexture(spell.id) or fallbackIcon)
        button:SetAttribute("spell", spell.name) -- by name, so it casts your highest rank
        local angle = 2 * math.pi * (i - 1) / #known
        button:ClearAllPoints()
        button:SetPoint("CENTER", menu, "CENTER", radius * math.sin(angle), radius * math.cos(angle))
        button:Show()
        showState(button)
    end
    for i = #known + 1, #menu.buttons do menu.buttons[i]:Hide() end
end

local function apply()
    if not created then return end -- logged in during combat; see start()
    if InCombatLockdown() then
        pendingApply = true
        return
    end
    pendingApply = false
    for _, info in pairs(menus) do
        info.opener:SetAttribute("atcursor", ns.db.radialAtCursor)
        layoutMenu(info)
    end
end

---------------------------------------------------------------------------
-- Aspect button icon
---------------------------------------------------------------------------
-- Macros can't be edited in combat, so this changes the picture on the action button, not the macro.
local shownAspect -- the aspect that is on, or nil for none
local aspectIcon
local settingIcon = false

local function holdsAspectMenu(button)
    local slot = button.action
    if not slot or slot == 0 or GetActionInfo(slot) ~= "macro" then return false end
    return C_ActionBar.GetActionText(slot) == menus.aspects.macroName
end

local function showAspectIcon(button)
    if settingIcon or not aspectIcon or not holdsAspectMenu(button) then return end
    settingIcon = true
    button.icon:SetTexture(aspectIcon)
    settingIcon = false
end

local function hookIcon(button)
    -- The game puts the macro's own icon back whenever it redraws the button.
    hooksecurefunc(button.icon, "SetTexture", function() showAspectIcon(button) end)
end

local function refreshAspectIcon()
    aspectIcon = C_Spell.GetSpellTexture(shownAspect or hawkAspectName) or C_Spell.GetSpellTexture(hawkAspectId)
    ns.ForEachActionButton(showAspectIcon)
end

function ns.ShowAspectOnButton(aspect)
    if aspect == shownAspect then return end
    shownAspect = aspect
    refreshAspectIcon()
end

local function create()
    local anchor = ns.CreateAnchor("radial", "Radial menus", 60, 60, 0, 0)
    for _, info in pairs(menus) do createMenu(info, anchor) end
    for _, info in pairs(menus) do
        SecureHandlerSetFrameRef(info.opener, "menu", info.menu)
        -- Opening one menu closes the others.
        local others = 0
        for _, other in pairs(menus) do
            if other ~= info then
                others = others + 1
                SecureHandlerSetFrameRef(info.opener, "othermenu" .. others, other.menu)
            end
        end
        info.opener:SetAttribute("othermenus", others)
    end
    created = true
end

local function start()
    ns.ForEachActionButton(hookIcon)
    refreshAspectIcon()
    if not InCombatLockdown() then create() end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("SPELL_UPDATE_USABLE")
    frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    frame:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    frame:SetScript("OnEvent", function(_, event)
        if event == "SPELLS_CHANGED" then
            refreshAspectIcon()
            apply()
        elseif event == "SPELL_UPDATE_USABLE" or event == "SPELL_UPDATE_COOLDOWN"
            or event == "UNIT_POWER_UPDATE" then
            refreshOpenMenu()
        elseif not created then
            -- Secure buttons can't be set up in combat (e.g. after a /reload mid-fight).
            create()
            apply()
        elseif pendingApply then
            apply()
        end
    end)
end

-- Puts a macro that opens the menu on the cursor, ready to drop on an action bar.
function ns.PickupRadialMacro(key)
    if InCombatLockdown() then
        ns.Print("macros can't be placed in combat.")
        return
    end
    local info = menus[key]
    local index = GetMacroIndexByName(info.macroName)
    if not index or index == 0 then
        local icon = fallbackIcon
        for _, name in ipairs(info.spells) do
            if C_Spell.GetSpellInfo(name) then
                icon = C_Spell.GetSpellTexture(name) or icon
                break
            end
        end
        -- true: a character macro. Fails if all of those are in use.
        local ok, newIndex = pcall(CreateMacro, info.macroName, icon, "/click " .. info.buttonName, true)
        if not ok or not newIndex then
            ns.Print("couldn't make the macro. Your character macros may be full: delete one in /macro and try again.")
            return
        end
        index = newIndex
    end
    PickupMacro(index)
    ns.Print(("click an action bar slot to place the %s menu. It's also in /macro as \"%s\"."):format(
        info.title:lower(), info.macroName))
end

table.insert(ns.modules, { Start = start, Apply = apply })
