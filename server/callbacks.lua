GCore = GCore or {}
GCore.Callbacks = GCore.Callbacks or {}

local Callbacks = GCore.Callbacks
local registeredCallbacks = {}
local pendingClientCallbacks = {}
local requestId = 0
local timeout = 30000

function Callbacks.Register(name, callback)
    if type(name) ~= 'string' or type(callback) ~= 'function' then
        return false
    end

    if #name > 100 then
        if GCore.Security then
            GCore.Security.Log('rejected', 'callback registration name too long', {
                name = name
            })
        end

        return false
    end

    registeredCallbacks[name] = callback

    return true
end

function Callbacks.TriggerClient(source, name, callback, ...)
    if type(name) ~= 'string' or type(callback) ~= 'function' then
        return false
    end

    requestId = requestId + 1
    pendingClientCallbacks[requestId] = {
        source = tonumber(source),
        callback = callback,
        expiresAt = GetGameTimer() + timeout
    }

    TriggerClientEvent('gCore:client:callback:trigger', source, name, requestId, ...)

    return true
end

function Callbacks.Trigger(name, source, callback, ...)
    if type(name) ~= 'string' or type(callback) ~= 'function' then
        return false
    end

    local registeredCallback = registeredCallbacks[name]

    if not registeredCallback then
        callback(nil)
        return false
    end

    local ok, result = pcall(registeredCallback, source, ...)

    if not ok then
        print(('[gCore] Callback %s failed: %s'):format(name, result))
        callback(nil)
        return false
    end

    callback(result)

    return true
end

RegisterNetEvent('gCore:server:callback:trigger', function(name, id, ...)
    local source = source

    if type(name) ~= 'string' or name == '' or #name > 100 or type(id) ~= 'number' then
        if GCore.Security then
            GCore.Security.Log('rejected', 'invalid server callback request', {
                source = source,
                name = name
            })
        end

        return
    end

    if GCore.Security and not GCore.Security.CheckEvent(source, ('callback:%s'):format(name), (GCore.Config.Security.RateLimits or {}).callback or 500, true) then
        return
    end

    local callback = registeredCallbacks[name]

    if not callback then
        TriggerClientEvent('gCore:client:callback:receive', source, id, nil)
        return
    end

    local ok, result = pcall(callback, source, ...)

    if not ok then
        print(('[gCore] Callback %s failed: %s'):format(tostring(name), result))
        TriggerClientEvent('gCore:client:callback:receive', source, id, nil)
        return
    end

    TriggerClientEvent('gCore:client:callback:receive', source, id, result)
end)

RegisterNetEvent('gCore:server:callback:receive', function(id, ...)
    local source = source

    if type(id) ~= 'number' then
        if GCore.Security then
            GCore.Security.Log('rejected', 'invalid client callback response id', {
                source = source
            })
        end

        return
    end

    local pending = pendingClientCallbacks[id]

    if not pending or pending.source ~= tonumber(source) then
        return
    end

    pendingClientCallbacks[id] = nil

    local ok, err = pcall(pending.callback, ...)

    if not ok then
        print(('[gCore] Client callback response handler failed: %s'):format(err))
    end
end)

CreateThread(function()
    while true do
        Wait(10000)

        local now = GetGameTimer()

        for id, pending in pairs(pendingClientCallbacks) do
            if pending.expiresAt <= now then
                pendingClientCallbacks[id] = nil
            end
        end
    end
end)

exports('RegisterCallback', Callbacks.Register)
exports('TriggerCallback', Callbacks.Trigger)
exports('TriggerClientCallback', Callbacks.TriggerClient)
