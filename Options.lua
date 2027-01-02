-- Options: Options > AddOns > Gal's Hunter Tools, with one submenu per feature.
local _, ns = ...

local mainCategory
local lastPreview = 0

local GITHUB_URL = "https://github.com/Swi7chb1ade/GalsHunterTools"

-- Addons can't open a web browser, so the link is shown in a box to copy from.
StaticPopupDialogs.GALSHUNTERTOOLS_LINK = {
    text = "Press Ctrl+C to copy the link, then paste it into your web browser.",
    button1 = CLOSE,
    hasEditBox = true,
    editBoxWidth = 320,
    OnShow = function(self)
        local editBox = self.EditBox or self.editBox -- the name depends on the game version
        editBox:SetText(GITHUB_URL)
        editBox:SetFocus()
        editBox:HighlightText()
    end,
    EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

-- Shown on the main page. "/ght help" also lists the hawk troubleshooting commands.
local commands = {
    { "/ght", "Open these options" },
    { "/ght move", "Unlock or lock the frames" },
    { "/ght reset", "Reset frame positions" },
    { "/ght test", "Show the soft and loud warnings" },
    { "/ght status", "Print the status for a bug report" },
    { "/ght help", "List every command in chat" },
}

-- What each {name} in a warning text turns into.
local messageHints = {
    { "count", "{count} becomes the ammo you have left." },
    { "stacks", "{stacks} becomes your Plainsrunning stacks." },
    { "aspect", "{aspect} becomes the aspect's name, and {ASPECT} is the name in capitals." },
}

-- A page of settings: the main category or one of its submenus.
local function createPage(category, layout)
    local page = {}

    local function addSetting(key, name, onChanged)
        local default = ns.defaults[key]
        return Settings.RegisterProxySetting(category, "GalsHunterTools_" .. key, type(default), name, default,
            function() return ns.db[key] end,
            function(value)
                ns.db[key] = value
                if onChanged then onChanged(value) end
                ns.ApplyAll()
            end)
    end

    function page.Header(text)
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
    end

    function page.Button(name, text, onClick, tooltip)
        layout:AddInitializer(CreateSettingsButtonInitializer(name, text, onClick, tooltip, true))
    end

    function page.Checkbox(key, name, tooltip)
        Settings.CreateCheckbox(category, addSetting(key, name), tooltip)
    end

    function page.Slider(key, name, tooltip, minValue, maxValue, step)
        local options = Settings.CreateSliderOptions(minValue, maxValue, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
            return tostring(math.floor(value + 0.5))
        end)
        Settings.CreateSlider(category, addSetting(key, name, ns.SliderChanged), options, tooltip)
    end

    -- Text box for a warning. "preview" has example values for the {names} the text can use.
    function page.Message(key, name, severity, tooltip, preview)
        preview = preview or {}
        for _, hint in ipairs(messageHints) do
            if preview[hint[1]] then tooltip = tooltip .. "\n" .. hint[2] end
        end
        local help = "Press Enter to save it and see how it looks. Leave it blank to go back to the default."
        layout:AddInitializer(Settings.CreateControlInitializer("GalsHunterToolsMessageControlTemplate",
            addSetting(key, name), { severity = severity, preview = preview }, tooltip .. "\n\n" .. help))
    end

    -- Sound dropdown: picking a sound plays it, and the button replays the current one.
    function page.Tone(key, name, tooltip)
        local setting = addSetting(key, name, function(value)
            -- Resetting to defaults changes several sounds at once; only play one.
            if GetTime() - lastPreview < 0.1 then return end
            lastPreview = GetTime()
            ns.PlayTone(value)
        end)
        Settings.CreateDropdown(category, setting, ns.GetToneOptions, tooltip)
        layout:AddInitializer(CreateSettingsButtonInitializer("", "Play sound",
            function() ns.PlayTone(ns.db[key]) end, "Plays: " .. name, false))
    end

    return page
end

local function createSubpage(name)
    return createPage(Settings.RegisterVerticalLayoutSubcategory(mainCategory, name))
end

function ns.CreateOptions()
    local layout
    mainCategory, layout = Settings.RegisterVerticalLayoutCategory("Gal's Hunter Tools")

    local general = createPage(mainCategory, layout)
    general.Button("Move frames", "Lock / Unlock", function() ns.SetUnlocked(not ns.unlocked) end,
        "Shows blue boxes you can drag. Click again to lock. Also: /ght move")
    general.Button("Reset positions", "Reset", ns.ResetPositions, "Puts every frame back where it started.")
    general.Button("Test warnings", "Test", ns.TestAlerts, "Shows the low ammo warning, then the critical one.")
    general.Header("Version " .. ns.GetVersion())
    general.Button("GitHub page", "Copy link", function() StaticPopup_Show("GALSHUNTERTOOLS_LINK") end,
        "Downloads, changelog and bug reports. Shows the link so you can copy it.")
    general.Button("Status for bug reports", "Print status", ns.PrintStatus,
        "Prints the version and your aspect, ammo and pet status in chat. Include it when you report a bug. Also: /ght status")
    general.Header("Commands")
    for _, command in ipairs(commands) do
        general.Header("|cffffd100" .. command[1] .. "|r  " .. command[2])
    end

    local hawk = createSubpage("Hawk")
    hawk.Checkbox("hawkEnabled", "Show hawk count", "Shows active hawks on your Summon Hawk action button.")

    local ammo = createSubpage("Ammo")
    ammo.Checkbox("ammoEnabled", "Show ammo count", "Shows your remaining ammo and warns when it runs down.")
    ammo.Checkbox("ammoSound", "Play ammo sounds", "Turn off to keep only the on-screen text.")
    ammo.Header("Low warning")
    ammo.Slider("ammoLow", "Warn at", "Soft warning when you have this much ammo or less.", 0, 3000, 50)
    ammo.Checkbox("ammoLowCombat", "Repeat when combat starts", "Repeats the low warning every time you enter combat while your ammo is still low. Once ammo is critical, the critical alarm takes over.")
    ammo.Message("ammoLowText", "Low ammo message", "soft", "Shown when your ammo is low.", { count = 100 })
    ammo.Tone("ammoLowTone", "Low ammo sound", "Plays with the low ammo warning.")
    ammo.Header("Critical alarm")
    ammo.Slider("ammoCritical", "Alarm at", "Loud alarm when you have this much ammo or less. Set it below the low amount.", 0, 1000, 10)
    ammo.Slider("ammoRepeat", "Repeat every (seconds)", "How often the critical alarm repeats. 0 turns repeats off, but running out still sounds it again. Paused while dead or on a flight path.", 0, 120, 5)
    ammo.Message("ammoCriticalText", "Critical ammo message", "loud", "Shown when your ammo is critical.", { count = 100 })
    ammo.Message("ammoOutText", "Out of ammo message", "loud", "Shown when you have no ammo left.")
    ammo.Tone("ammoCriticalTone", "Critical ammo sound", "Plays when you reach the critical amount.")

    local aspects = createSubpage("Aspects")
    aspects.Header("No aspect active")
    aspects.Checkbox("aspectEnabled", "Warn when no aspect is active", "Large flashing warning that repeats until you turn an aspect on. Paused while dead, mounted or on a flight path.")
    aspects.Checkbox("aspectCombatOnly", "Only warn in combat", "Stays quiet outside combat.")
    aspects.Slider("aspectRepeat", "Repeat every (seconds)", "How often the warning repeats.", 5, 60, 5)
    aspects.Message("aspectText", "No aspect message", "loud", "Shown while no aspect is active.")
    aspects.Checkbox("aspectSound", "Play a sound", "Turn off to keep only the on-screen text.")
    aspects.Tone("aspectTone", "No aspect sound", "Plays with the no-aspect warning.")
    aspects.Header("Cheetah / Pack")
    aspects.Checkbox("cancelEnabled", "Auto-cancel Cheetah / Pack", "Out of combat, cancels Aspect of the Cheetah or Pack once Plainsrunning is as fast. The no-aspect warning then repeats until you turn another aspect on, if it is enabled and not set to combat only. If the game refuses, you get a reminder to cancel it yourself.")
    aspects.Slider("cancelStacks", "Cancel at Plainsrunning stacks", "15 stacks (30%) matches Cheetah and Pack. With Pathfinding, use 17 for 1 point or 18 for 2.", 1, 30, 1)
    aspects.Message("removedText", "Aspect removed message", "loud", "Shown once after Cheetah or Pack is auto-cancelled. The no-aspect message then takes over.", { aspect = "Aspect of the Pack" })
    aspects.Message("cancelText", "Cancel reminder message", "soft", "Shown only if the game refuses the automatic cancel.",
        { stacks = 15, aspect = "Aspect of the Pack" })
    aspects.Tone("cancelTone", "Cancel reminder sound", "Plays only if the game refuses the automatic cancel.")
    aspects.Checkbox("travelCombatWarn", "Warn if still on in combat", "Loud warning as you enter combat with Cheetah or Pack still active.")
    aspects.Message("travelText", "Combat warning message", "loud", "Shown when you enter combat with Cheetah or Pack on.", { aspect = "Aspect of the Pack" })
    aspects.Tone("travelTone", "Combat warning sound", "Plays when you enter combat with Cheetah or Pack on.")

    local pet = createSubpage("Pet")
    pet.Checkbox("petEnabled", "Show Growl / Cower button", "Shows which one is on autocast. Left-click swaps them, right-click forces Growl. Use right-click for a pet you call in the middle of a fight.")

    local radial = createSubpage("Radial menus")
    radial.Button("Aspect menu", "Get button", function() ns.PickupRadialMacro("aspects") end,
        "Puts a macro on your cursor. Click an action bar slot to place it. It opens a ring with every aspect you know.")
    radial.Button("Pet menu", "Get button", function() ns.PickupRadialMacro("pet") end,
        "Puts a macro on your cursor. Click an action bar slot to place it. It opens a ring with your pet spells: Call, Mend, Revive, Dismiss, Feed, Tame and more.")
    radial.Button("Trap menu", "Get button", function() ns.PickupRadialMacro("traps") end,
        "Puts a macro on your cursor. Click an action bar slot to place it. It opens a ring with every trap you know.")
    radial.Checkbox("radialAtCursor", "Open at the mouse cursor", "Turn off to always open the menus in the same place, which suits a controller. Use Move frames on the main page to choose where.")

    Settings.RegisterAddOnCategory(mainCategory)
end

function ns.OpenOptions()
    if InCombatLockdown() then
        ns.Print("options can't be opened in combat.")
        return
    end
    Settings.OpenToCategory(mainCategory:GetID())
end
