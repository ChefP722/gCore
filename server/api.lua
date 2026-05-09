GCore = GCore or {}
GCore.API = GCore.API or {}

local API = GCore.API

local function normalizeSource(source)
    source = tonumber(source)

    if not source or source <= 0 then
        return nil
    end

    return source
end

local function getPlayer(source)
    source = normalizeSource(source)

    if not source or not GCore.Players or not GCore.Players.GetPlayer then
        return nil
    end

    return GCore.Players.GetPlayer(source)
end

local function getCharacterId(source)
    local player = getPlayer(source)

    return player and player.character_id or nil
end

local function resolveCharacterId(sourceOrCharacterId)
    local player = getPlayer(sourceOrCharacterId)

    if player and player.character_id then
        return player.character_id, tonumber(sourceOrCharacterId)
    end

    local characterId = tonumber(sourceOrCharacterId)

    if characterId and characterId > 0 then
        return characterId, nil
    end

    return nil, nil
end

local function emitPublic(eventName, ...)
    TriggerEvent(('gCore:%s'):format(eventName), ...)
end

function API.GetPlayer(source)
    return getPlayer(source)
end

function API.GetPlayerByIdentifier(identifier)
    if type(identifier) ~= 'string' or identifier == '' or not GCore.Players then
        return nil
    end

    if GCore.Players.GetPlayerByIdentifier then
        return GCore.Players.GetPlayerByIdentifier(identifier)
    end

    return nil
end

function API.GetIdentifier(source, identifierType)
    source = normalizeSource(source)

    if not source or not GCore.Players or not GCore.Players.GetIdentifier then
        return nil
    end

    return GCore.Players.GetIdentifier(source, identifierType or 'license')
end

function API.GetCharacter(source)
    local player = getPlayer(source)

    if not player then
        return nil
    end

    return {
        id = player.character_id,
        user_id = player.user_id,
        name = player.character_name,
        player_name = player.name,
        license = player.license,
        discord = player.discord,
        steam = player.steam,
        job = player.job,
        job_grade = player.job_grade,
        duty = player.duty,
        metadata = player.metadata,
        appearance = player.appearance
    }
end

function API.IsPlayerLoaded(source)
    return getPlayer(source) ~= nil
end

function API.GetMoney(source, account)
    if not getPlayer(source) or not GCore.Money or not GCore.Money.Get then
        return nil
    end

    return GCore.Money.Get(source, account)
end

function API.AddMoney(source, account, amount, reason)
    if not getPlayer(source) or not GCore.Money or not GCore.Money.Add then
        return false
    end

    return GCore.Money.Add(source, account, amount, reason)
end

function API.RemoveMoney(source, account, amount, reason)
    if not getPlayer(source) or not GCore.Money or not GCore.Money.Remove then
        return false
    end

    return GCore.Money.Remove(source, account, amount, reason)
end

function API.SetMoney(source, account, amount, reason)
    if not getPlayer(source) or not GCore.Money or not GCore.Money.Set then
        return false
    end

    return GCore.Money.Set(source, account, amount, reason)
end

function API.GetJob(source)
    if not getPlayer(source) or not GCore.Jobs or not GCore.Jobs.Get then
        return nil
    end

    return GCore.Jobs.Get(source)
end

function API.SetJob(source, job, grade)
    if not getPlayer(source) or not GCore.Jobs or not GCore.Jobs.Set then
        return false
    end

    return GCore.Jobs.Set(source, job, grade)
end

function API.GetPlayerJob(source)
    return API.GetJob(source)
end

function API.SetPlayerJob(source, job, grade)
    return API.SetJob(source, job, grade)
end

function API.HasJob(source, job)
    local currentJob = API.GetJob(source)

    return currentJob and currentJob.name == job or false
end

function API.IsOnDuty(source, job)
    local currentJob = API.GetJob(source)

    if not currentJob or currentJob.duty ~= true then
        return false
    end

    return not job or currentJob.name == job
end

function API.SetDuty(source, state)
    if not getPlayer(source) or not GCore.Jobs or not GCore.Jobs.SetDuty then
        return false
    end

    return GCore.Jobs.SetDuty(source, state)
end

function API.GetDepartment(source)
    local job = API.GetJob(source)

    return job and job.name or nil
end

function API.CanUseJob(source, job)
    if not getPlayer(source) or not GCore.Jobs or not GCore.Jobs.CanUse then
        return false
    end

    return GCore.Jobs.CanUse(source, job)
end

function API.HasPermission(source, permission)
    if not getPlayer(source) or not GCore.Permissions or not GCore.Permissions.Has then
        return false
    end

    return GCore.Permissions.Has(source, permission)
end

function API.GetPermissionLevel(source)
    if not getPlayer(source) or not GCore.Permissions or not GCore.Permissions.GetLevel then
        return nil
    end

    return GCore.Permissions.GetLevel(source)
end

function API.AddPermission(source, permission)
    if not getPlayer(source) or not GCore.Permissions or not GCore.Permissions.Add then
        return false
    end

    return GCore.Permissions.Add(source, permission)
end

function API.RemovePermission(source, permission)
    if not getPlayer(source) or not GCore.Permissions or not GCore.Permissions.Remove then
        return false
    end

    return GCore.Permissions.Remove(source, permission)
end

function API.IsDiscordEnabled()
    return GCore.Discord and GCore.Discord.IsEnabled and GCore.Discord:IsEnabled() or false
end

function API.GetDiscordId(source)
    if not GCore.Discord or not GCore.Discord.GetDiscordId then
        return nil
    end

    return GCore.Discord:GetDiscordId(source)
end

function API.GetDiscordMemberRoles(source, cb)
    if not GCore.Discord or not GCore.Discord.GetMemberRoles then
        if cb then
            cb(false, 'unavailable')
        end

        return false
    end

    return GCore.Discord:GetMemberRoles(source, cb)
end

function API.HasDiscordRole(source, roleId)
    if not GCore.Discord or not GCore.Discord.HasDiscordRole then
        return false
    end

    return GCore.Discord:HasDiscordRole(source, roleId)
end

function API.HasDiscordJobGrant(source, job)
    if not GCore.Discord or not GCore.Discord.HasJobGrant then
        return false
    end

    return GCore.Discord:HasJobGrant(source, job)
end

function API.SyncDiscordPlayer(source)
    if not GCore.Discord or not GCore.Discord.SyncPlayer then
        return false, 'unavailable'
    end

    return GCore.Discord:SyncPlayer(source)
end

function API.ClearDiscordCache(source)
    if not GCore.Discord or not GCore.Discord.ClearCache then
        return false
    end

    return GCore.Discord:ClearCache(source)
end

function API.GetMetadata(source, key)
    if not getPlayer(source) or not GCore.Metadata or not GCore.Metadata.Get then
        return nil
    end

    return GCore.Metadata.Get(source, key)
end

function API.SetMetadata(source, key, value)
    if not getPlayer(source) or not GCore.Metadata or not GCore.Metadata.Set then
        return false
    end

    return GCore.Metadata.Set(source, key, value)
end

function API.AddMetadata(source, key, value)
    if not getPlayer(source) or not GCore.Metadata or not GCore.Metadata.Add then
        return false
    end

    return GCore.Metadata.Add(source, key, value)
end

function API.RemoveMetadata(source, key)
    if not getPlayer(source) or not GCore.Metadata or not GCore.Metadata.Remove then
        return false
    end

    return GCore.Metadata.Remove(source, key)
end

function API.HasLicense(sourceOrCharacterId, license)
    local characterId = resolveCharacterId(sourceOrCharacterId)

    if not characterId or not GCore.Licenses or not GCore.Licenses.Has then
        return false
    end

    return GCore.Licenses.Has(characterId, license)
end

function API.AddLicense(sourceOrCharacterId, license, data, issuedBy, expiresAt)
    local characterId, source = resolveCharacterId(sourceOrCharacterId)

    if not characterId or not GCore.Licenses or not GCore.Licenses.Add then
        return false
    end

    local success = GCore.Licenses.Add(characterId, license, data, issuedBy, expiresAt)

    if success and source then
        emitPublic('LicenseUpdated', source, license, true, data)
    end

    return success
end

function API.RemoveLicense(sourceOrCharacterId, license)
    local characterId, source = resolveCharacterId(sourceOrCharacterId)

    if not characterId or not GCore.Licenses or not GCore.Licenses.Remove then
        return false
    end

    local success = GCore.Licenses.Remove(characterId, license)

    if success and source then
        emitPublic('LicenseUpdated', source, license, false)
    end

    return success
end

function API.GetLicenses(sourceOrCharacterId)
    local characterId = resolveCharacterId(sourceOrCharacterId)

    if not characterId or not GCore.Licenses or not GCore.Licenses.Get then
        return {}
    end

    return GCore.Licenses.Get(characterId)
end

function API.RegisterCallback(name, cb)
    if not GCore.Callbacks or not GCore.Callbacks.Register then
        return false
    end

    return GCore.Callbacks.Register(name, cb)
end

function API.TriggerCallback(name, source, cb, ...)
    if not GCore.Callbacks or not GCore.Callbacks.Trigger then
        return false
    end

    return GCore.Callbacks.Trigger(name, source, cb, ...)
end

AddEventHandler('gCore:server:playerLoaded', function(source, player)
    emitPublic('PlayerLoaded', source, player)
end)

AddEventHandler('gCore:server:playerDropped', function(source, player)
    emitPublic('PlayerUnloaded', source, player)
end)

exports('GetPlayer', API.GetPlayer)
exports('GetPlayerByIdentifier', API.GetPlayerByIdentifier)
exports('GetIdentifier', API.GetIdentifier)
exports('GetCharacter', API.GetCharacter)
exports('IsPlayerLoaded', API.IsPlayerLoaded)
exports('GetMoney', API.GetMoney)
exports('AddMoney', API.AddMoney)
exports('RemoveMoney', API.RemoveMoney)
exports('SetMoney', API.SetMoney)
exports('GetJob', API.GetJob)
exports('SetJob', API.SetJob)
exports('GetPlayerJob', API.GetPlayerJob)
exports('SetPlayerJob', API.SetPlayerJob)
exports('HasJob', API.HasJob)
exports('IsOnDuty', API.IsOnDuty)
exports('SetDuty', API.SetDuty)
exports('CanUseJob', API.CanUseJob)
exports('GetDepartment', API.GetDepartment)
exports('HasPermission', API.HasPermission)
exports('GetPermissionLevel', API.GetPermissionLevel)
exports('AddPermission', API.AddPermission)
exports('RemovePermission', API.RemovePermission)
exports('IsDiscordEnabled', API.IsDiscordEnabled)
exports('GetDiscordId', API.GetDiscordId)
exports('GetDiscordMemberRoles', API.GetDiscordMemberRoles)
exports('HasDiscordRole', API.HasDiscordRole)
exports('HasDiscordJobGrant', API.HasDiscordJobGrant)
exports('SyncDiscordPlayer', API.SyncDiscordPlayer)
exports('ClearDiscordCache', API.ClearDiscordCache)
exports('GetMetadata', API.GetMetadata)
exports('SetMetadata', API.SetMetadata)
exports('AddMetadata', API.AddMetadata)
exports('RemoveMetadata', API.RemoveMetadata)
exports('HasLicense', API.HasLicense)
exports('AddLicense', API.AddLicense)
exports('RemoveLicense', API.RemoveLicense)
exports('GetLicenses', API.GetLicenses)
exports('RegisterCallback', API.RegisterCallback)
exports('TriggerCallback', API.TriggerCallback)
