local utils = require "shared.utils"

---@type VehicleInfo
local currentVehicleInfo = nil

---@param vehicleInfo VehicleInfo
---@param mods table
local function sendToDiscord(vehicleInfo, mods)
    if not vehicleInfo then return end
    
    local player = exports.qbx_core:GetPlayerData()
    local playerName = player.charinfo.firstname .. " " .. player.charinfo.lastname
    local playerId = GetPlayerServerId(PlayerId())
    
    local modList = ""
    local index = 0
    for modType, modData in pairs(mods) do
        index = index + 1
        local currentStatus = modData.current == 0 and "Stock" or ("Level %d"):format(modData.current)
        local rangeStatus = ("(Stock - Level %d)"):format(modData.levels)
        modList = modList .. ("%d. %s - %s %s\n"):format(index, modData.name, currentStatus, rangeStatus)
    end
    
    if modList == "" then
        modList = "No modifications"
    end
    
    local data = {
        playerName = playerName,
        playerId = playerId,
        vehicleInfo = vehicleInfo,
        mods = modList,
    }
    
    TriggerServerEvent("vehiclestatus:server:sendToDiscord", data)
end

local function showStatusMenu()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    
    if not vehicle or vehicle == 0 then
        lib.notify({
            title = "Not in Vehicle",
            description = "You must be in a vehicle to use this command",
            type = "error",
        })
        return
    end
    
    local vehicleInfo = utils.getVehicleInfo(vehicle)
    if not vehicleInfo then return end
    
    local mods = utils.getVehicleMods(vehicle)
    vehicleInfo.currentMods = mods
    
    vehicleInfo.upgradedSpeed = utils.calculateUpgradedSpeed(vehicle, vehicleInfo.baselineSpeed)
    
    currentVehicleInfo = vehicleInfo
    
    local options = {
        {
            title = vehicleInfo.displayName,
            description = ("Spawncode: %s | Hash: %d"):format(vehicleInfo.spawncode, vehicleInfo.modelHash),
            icon = "fa-car",
            readOnly = true,
        },
        {
            title = "Speed Analysis",
            description = ("Baseline: %d mph | Full Upgrades: %d mph"):format(
                vehicleInfo.baselineSpeed, vehicleInfo.upgradedSpeed
            ),
            icon = "fa-gauge-high",
            readOnly = true,
        },
        {
            title = "Vehicle Class",
            description = ("%s (ID: %d)"):format(vehicleInfo.className, vehicleInfo.class),
            icon = "fa-tag",
            readOnly = true,
        },
        {
            title = "Plate",
            description = vehicleInfo.plate,
            icon = "fa-id-card",
            readOnly = true,
        },
    }
    
    local modCount = 0
    for modType, modData in pairs(mods) do
        modCount = modCount + 1
        local currentStatus = modData.current == 0 and "Stock" or ("Level %d"):format(modData.current)
        local rangeStatus = ("(Stock - Level %d)"):format(modData.levels)
        
        options[#options + 1] = {
            title = ("%d. %s"):format(modCount, modData.name),
            description = ("%s %s"):format(currentStatus, rangeStatus),
            icon = "fa-wrench",
            readOnly = true,
        }
    end
    
    if modCount == 0 then
        options[#options + 1] = {
            title = "Modifications",
            description = "No modifications available",
            icon = "fa-wrench",
            readOnly = true,
        }
    end
    
    options[#options + 1] = {
        title = "Send to Discord",
        description = "Send this vehicle status to server admins",
        icon = "fa-brands fa-discord",
        onSelect = function()
            sendToDiscord(vehicleInfo, mods)
        end,
    }
    
    lib.registerContext({
        id = "vehicleStatus",
        title = "Vehicle Status",
        options = options,
    })
    
    lib.showContext("vehicleStatus")
end

RegisterCommand("status", function()
    showStatusMenu()
end, false)

RegisterKeyMapping("status", "Show Vehicle Status", "keyboard", "k")

lib.notify({
    title = "Vehicle Status",
    description = "Press K or use /status to view vehicle information",
    type = "inform",
})