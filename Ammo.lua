-- Ammo: on-screen count with a soft alarm at "low" and a loud repeating alarm at "critical".
local _, ns = ...

local NORMAL, LOW, CRITICAL = 0, 1, 2
local levelColors = {
    [NORMAL] = { 1, 1, 1 },
    [LOW] = { 1, 0.82, 0 },
    [CRITICAL] = { 1, 0.1, 0.1 },
}

local display, ammoSlot
local currentLevel = NORMAL
local lastCriticalAlarm = 0
local lastCount
local ready = false -- inventory data is incomplete for a moment after login and loading screens
local readyToken = 0

local function getAmmoCount()
    if UnitUsesAmmo and not UnitUsesAmmo("player") then return nil end
    local itemId = GetInventoryItemID("player", ammoSlot)
    if not itemId then return 0 end
    local count = GetInventoryItemCount("player", ammoSlot)
    if ns.IsSecret(count) then return nil end
    return count
end

local function getLevel(count)
    if count <= ns.db.ammoCritical then return CRITICAL end
    if count <= ns.db.ammoLow then return LOW end
    return NORMAL
end

local function warnLow(count)
    ns.Alert("ammo", "soft", ns.FormatMessage(ns.db.ammoLowText, { count = count }), ns.db.ammoSound and ns.db.ammoLowTone)
end

local function alarmCritical(count)
    lastCriticalAlarm = GetTime()
    local message = count == 0 and ns.db.ammoOutText or ns.db.ammoCriticalText
    ns.Alert("ammo", "loud", ns.FormatMessage(message, { count = count }),
        ns.db.ammoSound and ns.db.ammoCriticalTone)
end

-- Nothing can be done about ammo right now, so new warnings and repeats wait.
local function isPaused()
    return UnitIsDeadOrGhost("player") or UnitOnTaxi("player")
end

local function update()
    local count = getAmmoCount()
    display:SetShown(ns.unlocked or (ns.db.ammoEnabled and count ~= nil))
    if not count then
        display.text:SetText("-")
        currentLevel, lastCount = NORMAL, nil
        ns.ClearAlert("ammo")
        return
    end

    local level = getLevel(count)
    display.text:SetText(count)
    display.text:SetTextColor(unpack(levelColors[level]))
    display.icon:SetTexture(GetInventoryItemTexture("player", ammoSlot) or "Interface\\Icons\\INV_Ammo_Arrow_02")

    if not ns.db.ammoEnabled then
        ns.ClearAlert("ammo")
        return
    end
    if not ready or ns.IsSliderMoving() then return end

    local ranOut = count == 0 and (lastCount or 0) > 0 -- worth a new alarm even if ammo was already critical
    if level > currentLevel or ranOut then
        if isPaused() then return end -- the ticker tries again
        if level == CRITICAL then
            alarmCritical(count)
        else
            warnLow(count)
        end
    elseif level < currentLevel or (lastCount == 0 and count > 0) then
        ns.ClearAlert("ammo")
    end
    currentLevel, lastCount = level, count
end

local function onTick()
    update()
    local interval = ns.db.ammoRepeat
    if not ready or not ns.db.ammoEnabled or interval <= 0 or currentLevel ~= CRITICAL then return end
    if isPaused() or ns.IsSliderMoving() then return end
    if GetTime() - lastCriticalAlarm < interval then return end
    local count = getAmmoCount()
    if count then alarmCritical(count) end
end

local function onCombatStart()
    local wasLow = currentLevel == LOW -- if not, update() gives any new warning itself
    update()
    if not wasLow or currentLevel ~= LOW then return end
    if not ready or not ns.db.ammoEnabled or not ns.db.ammoLowCombat then return end
    if isPaused() or ns.IsSliderMoving() then return end
    local count = getAmmoCount()
    if count then warnLow(count) end
end

local function start()
    local getSlotInfo = C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo or GetInventorySlotInfo
    ammoSlot = getSlotInfo("AmmoSlot")

    local anchor = ns.CreateAnchor("ammo", "Ammo", 90, 32, -220, -160)
    display = CreateFrame("Frame", nil, UIParent)
    display:SetAllPoints(anchor)
    display.icon = display:CreateTexture(nil, "ARTWORK")
    display.icon:SetSize(28, 28)
    display.icon:SetPoint("LEFT", 2, 0)
    display.text = display:CreateFontString(nil, "OVERLAY")
    display.text:SetFont(STANDARD_TEXT_FONT, 20, "OUTLINE")
    display.text:SetPoint("LEFT", display.icon, "RIGHT", 6, 0)

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("BAG_UPDATE_DELAYED")
    frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
    frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            onCombatStart()
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then
            ready = false
            readyToken = readyToken + 1
            local token = readyToken
            C_Timer.After(4, function()
                if token ~= readyToken then return end
                ready = true
                update()
            end)
        end
        update()
    end)
    C_Timer.NewTicker(1, onTick)
end

function ns.PrintAmmoStatus()
    local count = getAmmoCount()
    ns.Print("ammo: " .. (count or "not in use or not readable"))
end

table.insert(ns.modules, { Start = start, Apply = update })
