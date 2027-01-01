local taserHash = joaat('WEAPON_STUNGUN')
local pistolHash = joaat('WEAPON_PISTOL')
local switched = {}
local firstHitDone = false
local currentMultiplier = 0.0
local chaseActive = false

local function playerIsOnFoot()
    return not IsPedInAnyVehicle(PlayerPedId(), false)
end

local function shouldUseTaser()
    local stars = GetPlayerWantedLevel(PlayerId())
    return stars >= 1 and stars <= Config.MaxWantedLevel and playerIsOnFoot()
end

local function isCop(ped)
    return DoesEntityExist(ped) and not IsPedAPlayer(ped) and not IsEntityDead(ped) and GetPedType(ped) == 6
end

local function laterHitMultiplier()
    -- math.random braucht ganzzahlige Grenzen (Lua 5.4/5.5): Nachkommastellen abschneiden
    local rolled = math.random(math.floor(Config.MinLaterDamage), math.floor(Config.MaxLaterDamage))
    local baseDamage = GetWeaponDamage(taserHash)
    if not baseDamage or baseDamage <= 0 then
        return 1.0
    end
    return rolled / baseDamage
end

local function resetTaserDamage()
    firstHitDone = false
    currentMultiplier = 0.0
    chaseActive = false
    SetWeaponDamageModifier(taserHash, 1.0)
end

local function equipTaser(cop, playerPed)
    GiveWeaponToPed(cop, taserHash, 1, false, true)
    SetCurrentPedWeapon(cop, taserHash, true)
    SetPedCanSwitchWeapon(cop, false)
    SetPedCombatAttributes(cop, 46, true)
    SetPedFleeAttributes(cop, 0, false)

    if IsPedInAnyVehicle(cop, false) then
        TaskLeaveVehicle(cop, GetVehiclePedIsIn(cop, false), 256)
    else
        TaskCombatPed(cop, playerPed, 0, 16)
    end

    switched[cop] = true
end

local function restoreGun(cop)
    if DoesEntityExist(cop) and not IsEntityDead(cop) then
        SetPedCanSwitchWeapon(cop, true)
        GiveWeaponToPed(cop, pistolHash, 60, false, true)
        SetCurrentPedWeapon(cop, pistolHash, true)
    end
    switched[cop] = nil
end

CreateThread(function()
    while true do
        local useTaser = shouldUseTaser()
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)

        if useTaser then
            local handle, ped = FindFirstPed()
            local success = true
            while success do
                if isCop(ped) and #(playerCoords - GetEntityCoords(ped)) <= Config.Range then
                    equipTaser(ped, playerPed)
                end
                success, ped = FindNextPed(handle)
            end
            EndFindPed(handle)
            Wait(Config.TickMs)
        else
            for cop in pairs(switched) do
                restoreGun(cop)
            end
            Wait(1000)
        end
    end
end)

CreateThread(function()
    while true do
        local stars = GetPlayerWantedLevel(PlayerId())

        if stars <= 0 or not shouldUseTaser() then
            if chaseActive or firstHitDone or currentMultiplier ~= 0.0 then
                resetTaserDamage()
            end
            Wait(200)
        else
            local playerPed = PlayerPedId()
            if not chaseActive then
                ClearPedLastWeaponDamage(playerPed)
            end
            chaseActive = true
            if not firstHitDone then
                currentMultiplier = 0.0
            end
            SetWeaponDamageModifierThisFrame(taserHash, currentMultiplier)

            if HasPedBeenDamagedByWeapon(playerPed, taserHash, 0) then
                ClearPedLastWeaponDamage(playerPed)
                firstHitDone = true
                currentMultiplier = laterHitMultiplier()
            end
            Wait(0)
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    SetWeaponDamageModifier(taserHash, 1.0)
end)
