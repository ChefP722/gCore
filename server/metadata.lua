GCore = GCore or {}
GCore.Metadata = GCore.Metadata or {}

local Metadata = GCore.Metadata
local statusDefaults = (GCore.Config and GCore.Config.Status and GCore.Config.Status.Defaults) or {}

local function getPlayer(source)
    return GCore.Players and GCore.Players.GetPlayer(source) or nil
end

function Metadata.Get(source, key)
    local player = getPlayer(source)

    if not player then
        return nil
    end

    player.metadata = player.metadata or {}

    if key == nil then
        return player.metadata
    end

    return player.metadata[key]
end

function Metadata.Set(source, key, value)
    if type(key) ~= 'string' or key == '' then
        if GCore.Security then
            GCore.Security.Log('rejected', 'invalid metadata key', { source = source })
        end
        return false
    end

    if GCore.Security and not GCore.Security.CanMutate('SetMetadata', source, true) then
        return false
    end

    if GCore.Security then
        local allowed = GCore.Config
            and GCore.Config.Metadata
            and GCore.Config.Metadata.Allowed
            and GCore.Config.Metadata.Allowed[key]

        if not allowed then
            GCore.Security.Log('rejected', 'metadata key is not allowed', {
                source = source,
                key = key
            })
            return false
        end
    end

    if value ~= nil and GCore.Security then
        local valid, reason = GCore.Security.ValidateMetadata(key, value)

        if not valid then
            GCore.Security.Log('rejected', 'metadata validation failed', {
                source = source,
                key = key,
                reason = reason
            })
            return false
        end
    end

    local player = getPlayer(source)

    if not player then
        return false
    end

    player.metadata = player.metadata or {}

    if value ~= nil and player.metadata[key] == nil then
        local metadataConfig = (GCore.Config and GCore.Config.Metadata) or {}
        local maxKeys = tonumber(metadataConfig.MaxKeys) or 64

        if GCore.Security and GCore.Security.TableKeyCount(player.metadata, maxKeys) >= maxKeys then
            GCore.Security.Log('rejected', 'metadata key limit reached', {
                source = source,
                key = key
            })
            return false
        end
    end

    player.metadata[key] = value

    if statusDefaults[key] ~= nil then
        Player(source).state:set(('gcore_status_%s'):format(key), value, true)
    end

    if GCore.Players and GCore.Players.SavePlayer then
        GCore.Players.SavePlayer(source)
    end

    TriggerEvent('gCore:server:metadataUpdated', source, key, value, player.metadata)
    TriggerEvent('gCore:MetadataUpdated', source, key, value, player.metadata)

    return true
end

function Metadata.Add(source, key, value)
    if GCore.Security and not GCore.Security.CanMutate('AddMetadata', source, true) then
        return false
    end

    local current = Metadata.Get(source, key)

    if type(current) == 'number' and type(value) == 'number' then
        return Metadata.Set(source, key, current + value)
    end

    if type(current) == 'table' and type(value) == 'table' then
        for entryKey, entryValue in pairs(value) do
            current[entryKey] = entryValue
        end

        return Metadata.Set(source, key, current)
    end

    if current == nil then
        return Metadata.Set(source, key, value)
    end

    return Metadata.Set(source, key, value)
end

function Metadata.Remove(source, key)
    if GCore.Security and not GCore.Security.CanMutate('RemoveMetadata', source, true) then
        return false
    end

    if GCore.Security then
        local allowed = GCore.Config
            and GCore.Config.Metadata
            and GCore.Config.Metadata.Allowed
            and GCore.Config.Metadata.Allowed[key]

        if not allowed then
            GCore.Security.Log('rejected', 'metadata remove rejected for unknown key', {
                source = source,
                key = key
            })
            return false
        end
    end

    return Metadata.Set(source, key, nil)
end

exports('GetMetadata', Metadata.Get)
exports('SetMetadata', Metadata.Set)
exports('AddMetadata', Metadata.Add)
exports('RemoveMetadata', Metadata.Remove)
