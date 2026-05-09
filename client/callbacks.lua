GCore = GCore or {}
GCore.Callbacks = GCore.Callbacks or {}

local Callbacks = GCore.Callbacks
local registeredCallbacks = {}
local pendingServerCallbacks = {}
local requestId = 0

function Callbacks.Register(name, callback)
    if type(name) ~= 'string' or type(callback) ~= 'function' then
        return false
    end

    registeredCallbacks[name] = callback

    return true
end

function Callbacks.TriggerServer(name, callback, ...)
    if type(name) ~= 'string' or type(callback) ~= 'function' then
        return false
    end

    requestId = requestId + 1
    pendingServerCallbacks[requestId] = callback

    TriggerServerEvent('gCore:server:callback:trigger', name, requestId, ...)

    return true
end

RegisterNetEvent('gCore:client:callback:trigger', function(name, id, ...)
    local callback = registeredCallbacks[name]

    if not callback then
        TriggerServerEvent('gCore:server:callback:receive', id, nil)
        return
    end

    TriggerServerEvent('gCore:server:callback:receive', id, callback(...))
end)

RegisterNetEvent('gCore:client:callback:receive', function(id, ...)
    local callback = pendingServerCallbacks[id]

    if not callback then
        return
    end

    pendingServerCallbacks[id] = nil
    callback(...)
end)

exports('RegisterCallback', Callbacks.Register)
exports('TriggerServerCallback', Callbacks.TriggerServer)
