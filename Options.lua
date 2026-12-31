-- Options: Options > AddOns > Gal's Hunter Tools, with one submenu per feature.
local _, ns = ...

local mainCategory
local lastPreview = 0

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

    local hawk = createSubpage("Hawk")
    hawk.Checkbox("hawkEnabled", "Show hawk count", "Shows active hawks on your Summon Hawk action button.")

    local ammo = createSubpage("Ammo")
    ammo.Checkbox("ammoEnabled", "Show ammo count", "Shows your remaining ammo and warns when it runs down.")
    ammo.Checkbox("ammoSound", "Play ammo sounds", "Turn off to keep only the on-screen text.")
    ammo.Header("Low warning")
    ammo.Slider("ammoLow", "Warn at", "Soft warning when you have this much ammo or less.", 0, 3000, 50)
    ammo.Checkbox("ammoLowCombat", "Repeat when combat starts", "Repeats the low warning every time you enter combat while your ammo is still low. Once ammo is critical, the critical alarm takes over.")
    ammo.Tone("ammoLowTone", "Low ammo sound", "Plays with the low ammo warning.")
    ammo.Header("Critical alarm")
    ammo.Slider("ammoCritical", "Alarm at", "Loud alarm when you have this much ammo or less. Set it below the low amount.", 0, 1000, 10)
    ammo.Slider("ammoRepeat", "Repeat every (seconds)", "How often the critical alarm repeats. 0 turns repeats off, but running out still sounds it again. Paused while dead or on a flight path.", 0, 120, 5)
    ammo.Tone("ammoCriticalTone", "Critical ammo sound", "Plays when you reach the critical amount.")

    local aspects = createSubpage("Aspects")
    aspects.Header("No aspect active")
    aspects.Checkbox("aspectEnabled", "Warn when no aspect is active", "Large flashing warning that repeats until you turn an aspect on. Paused while dead, mounted or on a flight path, and after an automatic Cheetah / Pack cancel until your next aspect or fight.")
    aspects.Checkbox("aspectCombatOnly", "Only warn in combat", "Stays quiet outside combat.")
    aspects.Slider("aspectRepeat", "Repeat every (seconds)", "How often the warning repeats.", 5, 60, 5)
    aspects.Checkbox("aspectSound", "Play a sound", "Turn off to keep only the on-screen text.")
    aspects.Tone("aspectTone", "No aspect sound", "Plays with the no-aspect warning.")
    aspects.Header("Cheetah / Pack")
    aspects.Checkbox("cancelEnabled", "Auto-cancel Cheetah / Pack", "Out of combat, cancels Aspect of the Cheetah or Pack once Plainsrunning is as fast. If the game refuses, you get a reminder instead. The reminder to turn another aspect on needs the no-aspect warning on, and not set to combat only.")
    aspects.Slider("cancelStacks", "Cancel at Plainsrunning stacks", "15 stacks (30%) matches Cheetah and Pack. With Pathfinding, use 17 for 1 point or 18 for 2.", 1, 30, 1)
    aspects.Tone("cancelTone", "Cancel reminder sound", "Plays only if the game refuses the automatic cancel.")
    aspects.Checkbox("travelCombatWarn", "Warn if still on in combat", "Loud warning as you enter combat with Cheetah or Pack still active.")
    aspects.Tone("travelTone", "Combat warning sound", "Plays when you enter combat with Cheetah or Pack on.")

    local pet = createSubpage("Pet")
    pet.Checkbox("petEnabled", "Show Growl / Cower button", "Shows which one is on autocast. Left-click swaps them, right-click forces Growl. Use right-click for a pet you call in the middle of a fight.")

    Settings.RegisterAddOnCategory(mainCategory)
end

function ns.OpenOptions()
    if InCombatLockdown() then
        ns.Print("options can't be opened in combat.")
        return
    end
    Settings.OpenToCategory(mainCategory:GetID())
end
