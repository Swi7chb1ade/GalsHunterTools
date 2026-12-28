-- Aspects: "no aspect" warning, automatic Cheetah/Pack cancel, and a travel-aspect warning on entering combat.
local addonName, ns = ...

-- enUS client names
local aspectNames = {
    "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack",
    "Aspect of the Beast", "Aspect of the Wild", "Aspect of the Viper", "Aspect of the Dragonhawk",
}
local travelAspects = { ["Aspect of the Cheetah"] = true, ["Aspect of the Pack"] = true }
local plainsrunningName = "Plainsrunning"

local isAspect = {}
for _, name in ipairs(aspectNames) do isAspect[name] = true end

local noAspectMessage = "NO ASPECT ACTIVE!"
local graceSeconds = 1.5     -- lets you swap aspects without a false alarm
local maxCancelAttempts = 3

-- While the game hides buffs (some fights), these keep their last known values and
-- currentAspect follows your own casts instead.
local currentAspect, currentAspectIndex
local plainsrunningStacks = 0
local buffsReadable = false
local aspectKnown = false -- true once buffs have been read or you've cast an aspect

local missingSince, lastMissingAlarm
local cancelAttempts, lastCancelAttempt = 0, 0
local cancelBlocked, cancelNoticeShown = false, false
local autoCancelled = false -- the addon dropped Cheetah/Pack; holds the loud warning until a new aspect or a fight

---------------------------------------------------------------------------
-- Reading buffs
---------------------------------------------------------------------------
local function readBuffs()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return false end
    local aspect, aspectIndex, stacks = nil, nil, 0
    local index = 1
    while true do
        local aura = C_UnitAuras.GetAuraDataByIndex("player", index, "HELPFUL")
        if ns.IsSecret(aura) then return false end
        if not aura then break end
        local name, source = aura.name, aura.sourceUnit
        if ns.IsSecret(name) or ns.IsSecret(source) or ns.IsSecret(aura.applications) then return false end
        if name == plainsrunningName then
            stacks = aura.applications or 0
        elseif isAspect[name] and (source == nil or source == "player") then
            -- Another hunter's Pack or Wild on you does not count as your aspect.
            aspect, aspectIndex = name, index
        end
        index = index + 1
    end
    currentAspect, currentAspectIndex, plainsrunningStacks = aspect, aspectIndex, stacks
    aspectKnown = true
    return true
end

local function knowsAnyAspect()
    for _, name in ipairs(aspectNames) do
        -- Looking a spell up by name only succeeds when it is in your spellbook.
        if C_Spell.GetSpellInfo(name) then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Cheetah/Pack auto-cancel
---------------------------------------------------------------------------
local function tryCancelTravelAspect()
    if currentAspect then autoCancelled = false end
    if not travelAspects[currentAspect] then
        -- Dying also removes the aspect, but that isn't the addon's doing.
        if cancelAttempts > 0 and not currentAspect and not UnitIsDeadOrGhost("player") then
            autoCancelled = true
            if ns.db.aspectEnabled and not ns.db.aspectCombatOnly then
                ns.Alert("soft", "Cheetah / Pack cancelled: turn another aspect on")
            end
        end
        cancelAttempts, cancelNoticeShown = 0, false
        return
    end
    if not ns.db.cancelEnabled or not buffsReadable or InCombatLockdown() then return end
    if plainsrunningStacks < ns.db.cancelStacks then return end

    if cancelBlocked or cancelAttempts >= maxCancelAttempts then
        if not cancelNoticeShown then
            cancelNoticeShown = true
            ns.Alert("soft", ("Plainsrunning x%d: cancel %s"):format(plainsrunningStacks, currentAspect), ns.db.cancelTone)
        end
        return
    end
    if GetTime() - lastCancelAttempt < 1 then return end
    lastCancelAttempt = GetTime()
    cancelAttempts = cancelAttempts + 1
    CancelUnitBuff("player", currentAspectIndex, "HELPFUL")
end

---------------------------------------------------------------------------
-- "No aspect" warning
---------------------------------------------------------------------------
local function shouldWarnMissing()
    -- After a /reload in combat buffs can't be read yet, so an aspect may well be on.
    if not ns.db.aspectEnabled or not aspectKnown or currentAspect then return false end
    if ns.db.aspectCombatOnly and not InCombatLockdown() then return false end
    if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or IsMounted() then return false end
    if autoCancelled then return false end
    return knowsAnyAspect()
end

local function checkMissing()
    if not shouldWarnMissing() then
        if missingSince then ns.ClearAlert(noAspectMessage) end
        missingSince, lastMissingAlarm = nil, nil
        return
    end
    local now = GetTime()
    missingSince = missingSince or now
    if now - missingSince < graceSeconds then return end
    if lastMissingAlarm and now - lastMissingAlarm < ns.db.aspectRepeat then return end
    lastMissingAlarm = now
    ns.Alert("loud", noAspectMessage, ns.db.aspectSound and ns.db.aspectTone)
end

local function update()
    buffsReadable = readBuffs()
    tryCancelTravelAspect()
    checkMissing()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local function onEnterCombat()
    autoCancelled = false
    update()
    if ns.db.travelCombatWarn and travelAspects[currentAspect] then
        ns.Alert("loud", currentAspect:upper() .. " IS STILL ON!", ns.db.travelTone)
    end
end

local function start()
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_DEAD")
    frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
    frame:RegisterEvent("ADDON_ACTION_BLOCKED")
    frame:RegisterUnitEvent("UNIT_AURA", "player")
    frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "PLAYER_REGEN_DISABLED" then
            onEnterCombat()
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local _, _, spellId = ...
            if buffsReadable or not spellId or ns.IsSecret(spellId) then return end
            local name = C_Spell.GetSpellName(spellId)
            if isAspect[name] then
                currentAspect, currentAspectIndex = name, nil
                aspectKnown = true
                checkMissing()
            end
        elseif event == "ADDON_ACTION_FORBIDDEN" or event == "ADDON_ACTION_BLOCKED" then
            local blockedAddon, blockedFunction = ...
            if blockedAddon == addonName and tostring(blockedFunction):find("CancelUnitBuff", 1, true) and not cancelBlocked then
                cancelBlocked = true
                ns.Print("the game refused to let an addon cancel the aspect, so you'll get a reminder instead.")
            end
        elseif event == "PLAYER_DEAD" then
            currentAspect, currentAspectIndex, plainsrunningStacks = nil, nil, 0
            update()
        else
            update()
        end
    end)
    -- Drives the grace period, repeats, cancel retries, and dismounting (no event needed).
    C_Timer.NewTicker(0.5, update)
end

function ns.PrintAspectStatus()
    ns.Print(("aspect: %s, Plainsrunning x%d, buffs %s, auto-cancel %s"):format(
        currentAspect or (aspectKnown and "none" or "unknown"), plainsrunningStacks,
        buffsReadable and "readable" or "hidden (using last known)",
        cancelBlocked and "refused by the game" or "available"))
end

table.insert(ns.modules, { Start = start, Apply = update })
