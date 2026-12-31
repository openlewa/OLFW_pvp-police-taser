local taserHash = joaat('WEAPON_STUNGUN')
local pistolHash = joaat('WEAPON_PISTOL')
local switched = {}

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
