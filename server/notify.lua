local function notify(target, ...)
    TriggerClientEvent('gCore:client:Notify', target, ...)
end

exports('Notify', notify)
exports('SendNotify', notify)
