local function normalizeNotify(data, notifyType, duration, title)
    if type(data) == 'table' then
        return data
    end

    return {
        title = title or tostring(data or ''),
        description = title and tostring(data or '') or nil,
        type = notifyType or 'info',
        duration = duration
    }
end

RegisterNetEvent('gCore:client:Notify', function(data, notifyType, duration, title)
    if GCore.UI and GCore.UI.Notify then
        GCore.UI.Notify(normalizeNotify(data, notifyType, duration, title))
    end
end)

RegisterCommand('testnotify', function()
    TriggerEvent('gCore:client:Notify', 'gCore notify bridge is working', 'success', 5000, 'gCore')
end, false)
