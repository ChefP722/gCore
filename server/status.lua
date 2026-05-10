GCore = GCore or {}
GCore.Status = GCore.Status or {}

local Status = GCore.Status
local Config = (GCore.Config and GCore.Config.Status) or {}
local defaults = Config.Defaults or {}
local decay = Config.Decay or {}
local minValue = tonumber(Config.Min) or 0
local maxValue = tonumber(Config.Max) or 100

local function isEnabled()
    return Config.enabled == true
end

local function clamp(value)
    value = tonumber(value) or 0

    if value < minValue then
        return minValue
    end

    if value > maxValue then
        return maxValue
    end

    return math.floor(value)
end

local function validStatus(status)
    return type(status) == 'string' and defaults[status] ~= nil
end

local function getPlayer(source)
    return GCore.Players and GCore.Players.GetPlayer(source) or nil
end

local function syncState(source, status, value)
    Player(source).state:set(('gcore_status_%s'):format(status), value, true)
end

function Status.Get(source, status)
    local player = getPlayer(source)

    if not player then
        return nil
    end

    player.metadata = player.metadata or {}

    if status == nil then
        local values = {}

        for key, default in pairs(defaults) do
            if player.metadata[key] == nil then
                player.metadata[key] = default
            end

            values[key] = player.metadata[key]
        end

        return values
    end

    if not validStatus(status) then
        return nil
    end

    if player.metadata[status] == nil then
        player.metadata[status] = defaults[status]
    end

    return player.metadata[status]
end

function Status.Set(source, status, value, reason)
    if GCore.Security and not GCore.Security.CanMutate('SetStatus', source, true) then
        return false
    end

    if not validStatus(status) then
        return false
    end

    local player = getPlayer(source)

    if not player then
        return false
    end

    player.metadata = player.metadata or {}
    player.metadata[status] = clamp(value)
    syncState(source, status, player.metadata[status])

    TriggerEvent('gCore:server:statusUpdated', source, status, player.metadata[status], reason)

    if GCore.Players and GCore.Players.SavePlayer then
        GCore.Players.SavePlayer(source)
    end

    return true
end

function Status.Add(source, status, amount, reason)
    if GCore.Security and not GCore.Security.CanMutate('AddStatus', source, true) then
        return false
    end

    local current = Status.Get(source, status)

    if current == nil then
        return false
    end

    return Status.Set(source, status, current + (tonumber(amount) or 0), reason)
end

function Status.Remove(source, status, amount, reason)
    if GCore.Security and not GCore.Security.CanMutate('RemoveStatus', source, true) then
        return false
    end

    local current = Status.Get(source, status)

    if current == nil then
        return false
    end

    return Status.Set(source, status, current - (tonumber(amount) or 0), reason)
end

function Status.ApplyDefaults(source)
    local player = getPlayer(source)

    if not player then
        return false
    end

    player.metadata = player.metadata or {}

    for status, default in pairs(defaults) do
        if player.metadata[status] == nil then
            player.metadata[status] = clamp(default)
        else
            player.metadata[status] = clamp(player.metadata[status])
        end

        syncState(source, status, player.metadata[status])
    end

    return true
end

local function applyDecay()
    if not isEnabled() then
        return
    end

    for source in pairs(GCore.PlayerCache or {}) do
        local changed = false

        for status, amount in pairs(decay) do
            amount = tonumber(amount) or 0

            if validStatus(status) and amount ~= 0 then
                local current = Status.Get(source, status)
                local nextValue = clamp(current + amount)

                if nextValue ~= current then
                    local player = getPlayer(source)

                    if player then
                        player.metadata[status] = nextValue
                        syncState(source, status, nextValue)
                        TriggerEvent('gCore:server:statusUpdated', source, status, nextValue, 'decay')
                        changed = true
                    end
                end
            end
        end

        if changed and Config.saveOnTick == true and GCore.Players and GCore.Players.SavePlayer then
            GCore.Players.SavePlayer(source)
        end
    end
end

AddEventHandler('gCore:server:playerLoaded', function(source)
    Status.ApplyDefaults(source)
end)

CreateThread(function()
    if not isEnabled() then
        return
    end

    while true do
        Wait(tonumber(Config.tickInterval) or 60000)
        applyDecay()
    end
end)

exports('GetStatus', Status.Get)
exports('SetStatus', Status.Set)
exports('AddStatus', Status.Add)
exports('RemoveStatus', Status.Remove)
exports('ApplyStatusDefaults', Status.ApplyDefaults)
