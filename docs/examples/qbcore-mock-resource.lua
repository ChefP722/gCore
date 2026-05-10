-- Example server.lua for a QBCore-style resource running through gCore's shim.

local QBCore = exports['qb-core']:GetCoreObject()

QBCore.Functions.CreateCallback('mock:getJob', function(source)
    local Player = QBCore.Functions.GetPlayer(source)
    return Player and Player.PlayerData.job or nil
end)

RegisterCommand('mockqb_money', function(source)
    local Player = QBCore.Functions.GetPlayer(source)

    if not Player then
        return
    end

    Player.Functions.AddMoney('bank', 100, 'Mock QBCore AddMoney')
    Player.Functions.RemoveMoney('cash', 5, 'Mock QBCore RemoveMoney')
end, false)

RegisterCommand('mockqb_job', function(source)
    local Player = QBCore.Functions.GetPlayer(source)

    if not Player then
        return
    end

    print(('Current job: %s'):format(Player.PlayerData.job.name))
    Player.Functions.SetJob('police', 0)
end, false)

RegisterCommand('mockqb_meta', function(source)
    local Player = QBCore.Functions.GetPlayer(source)

    if not Player then
        return
    end

    Player.Functions.SetMetaData('hunger', 95)
    print(('Hunger: %s'):format(tostring(Player.Functions.GetMetaData('hunger'))))
end, false)

RegisterCommand('mockqb_notify', function(source)
    TriggerClientEvent('QBCore:Notify', source, 'QBCore notify through gCore', 'success', 4000)
end, false)
