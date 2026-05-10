-- Example server.lua for a QBox-style resource running through gCore's shim.

RegisterCommand('mockqbox_money', function(source)
    exports.qbx_core:AddMoney(source, 'bank', 100, 'Mock QBox AddMoney')
    exports.qbx_core:RemoveMoney(source, 'cash', 5, 'Mock QBox RemoveMoney')
end, false)

RegisterCommand('mockqbox_job', function(source)
    local Player = exports.qbx_core:GetPlayer(source)

    if not Player then
        return
    end

    print(('Current job: %s'):format(Player.PlayerData.job.name))
    exports.qbx_core:SetJob(source, 'police', 0)
end, false)

RegisterCommand('mockqbox_meta', function(source)
    exports.qbx_core:SetMetadata(source, 'hunger', 95)
end, false)
