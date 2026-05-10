GCore = GCore or {}
GCore.Discord = GCore.Discord or {}

local Discord = GCore.Discord
local Config = (GCore.Config and GCore.Config.Discord) or {}
local RoleCache = {}
local RoleFetchPending = {}

local function debugLog(message)
    if GCore.Config and GCore.Config.Debug == true then
        print(('[gCore:Discord] %s'):format(message))
    end
end

local function cleanId(value)
    if type(value) ~= 'string' or value == '' then
        return nil
    end

    return value:gsub('^discord:', '')
end

local function cacheDuration()
    return math.max(0, tonumber(Config.CacheDuration) or 300)
end

local function getCached(discordId)
    local cached = RoleCache[discordId]

    if not cached then
        return nil
    end

    if cached.expiresAt > os.time() then
        return cached.roles
    end

    RoleCache[discordId] = nil
    return nil
end

local function setCached(discordId, roles)
    RoleCache[discordId] = {
        roles = roles or {},
        expiresAt = os.time() + cacheDuration()
    }
end

local function roleListToSet(roles)
    local set = {}

    for _, roleId in ipairs(roles or {}) do
        set[tostring(roleId)] = true
    end

    return set
end

local function listAllows(list, value)
    if type(list) ~= 'table' or type(value) ~= 'string' or value == '' then
        return false
    end

    for _, item in ipairs(list) do
        if item == value then
            return true
        end
    end

    return false
end

local function permissionAllows(list, permission)
    if type(list) ~= 'table' or type(permission) ~= 'string' or permission == '' then
        return false
    end

    for _, granted in ipairs(list) do
        if granted == '*' or granted == permission then
            return true
        end

        if type(granted) == 'string' and granted:sub(-2) == '.*' then
            local prefix = granted:sub(1, -3)

            if permission == prefix or permission:sub(1, #prefix + 1) == prefix .. '.' then
                return true
            end
        end
    end

    return false
end

local function getPlayer(source)
    return GCore.Players and GCore.Players.GetPlayer and GCore.Players.GetPlayer(source) or nil
end

local function reply(source, message)
    if source == 0 then
        print(('[gCore:Discord] %s'):format(message))
        return
    end

    TriggerClientEvent('chat:addMessage', source, {
        args = { 'gCore Discord', message }
    })
end

local function canQueryTarget(source, target)
    if source == 0 or source == target then
        return true
    end

    return GCore.Permissions
        and GCore.Permissions.Has
        and GCore.Permissions.Has(source, 'gcore.admin')
end

local function playerHasMappedRole(roleSet, mapping)
    for _, roleId in ipairs(mapping.discordRoles or {}) do
        if roleSet[tostring(roleId)] then
            return true
        end
    end

    return false
end

function Discord:IsEnabled()
    return Config.Enabled == true
        and type(Config.BotToken) == 'string'
        and Config.BotToken ~= ''
        and type(Config.GuildId) == 'string'
        and Config.GuildId ~= ''
end

function Discord:GetDiscordId(source)
    local player = getPlayer(source)

    if player and player.discord then
        return cleanId(player.discord)
    end

    if not source then
        return nil
    end

    local identifiers = GetPlayerIdentifiers(source) or {}

    for _, identifier in ipairs(identifiers) do
        local id = identifier:match('^discord:(%d+)$')

        if id then
            return id
        end
    end

    return nil
end

function Discord:ClearCache(source)
    if source then
        local discordId = self:GetDiscordId(source)

        if discordId then
            RoleCache[discordId] = nil
        end

        TriggerEvent('gCore:server:discord:cacheCleared', source, discordId)
        return true
    end

    RoleCache = {}
    TriggerEvent('gCore:server:discord:cacheCleared', nil, nil)
    return true
end

function Discord:FetchMemberRoles(discordId, cb)
    if not self:IsEnabled() then
        cb(false, 'disabled')
        return
    end

    discordId = cleanId(discordId)

    if not discordId then
        cb(false, 'no_discord')
        return
    end

    local cached = getCached(discordId)

    if cached then
        cb(cached, 'cache')
        return
    end

    if RoleFetchPending[discordId] then
        RoleFetchPending[discordId][#RoleFetchPending[discordId] + 1] = cb
        debugLog(('Queued Discord role lookup for %s.'):format(discordId))
        return
    end

    RoleFetchPending[discordId] = { cb }

    local function finish(result, reason)
        if result == false then
            RoleCache[discordId] = {
                roles = {},
                expiresAt = os.time() + math.min(cacheDuration(), 60)
            }
        end

        local pending = RoleFetchPending[discordId] or {}
        RoleFetchPending[discordId] = nil

        for _, pendingCallback in ipairs(pending) do
            pendingCallback(result, reason)
        end
    end

    local url = ('https://discord.com/api/v10/guilds/%s/members/%s'):format(Config.GuildId, discordId)

    PerformHttpRequest(url, function(status, body)
        if status == 200 and body then
            local ok, data = pcall(json.decode, body)

            if ok and type(data) == 'table' and type(data.roles) == 'table' then
                setCached(discordId, data.roles)
                finish(data.roles, 'api')
                return
            end

            debugLog(('Invalid Discord member response for %s.'):format(discordId))
            finish(false, 'invalid_response')
            return
        end

        if status == 401 or status == 403 then
            debugLog('Discord API rejected the configured bot credentials or guild access.')
            finish(false, 'auth_failed')
            return
        end

        if status == 404 then
            debugLog(('Discord member %s was not found in the configured guild.'):format(discordId))
            finish(false, 'not_found')
            return
        end

        if status == 429 then
            debugLog(('Discord API rate limited role lookup for %s.'):format(discordId))
            if GCore.Security then
                GCore.Security.Log('discord_rate_limit', 'Discord API rate limited role lookup', {
                    discord = discordId
                })
            end

            finish(false, 'rate_limited')
            return
        end

        debugLog(('Discord API role lookup failed for %s with status %s.'):format(discordId, tostring(status)))
        finish(false, 'request_failed')
    end, 'GET', '', {
        ['Authorization'] = ('Bot %s'):format(Config.BotToken),
        ['Content-Type'] = 'application/json'
    })
end

function Discord:GetMemberRoles(source, cb)
    if not self:IsEnabled() then
        if cb then
            cb(false, 'disabled')
        end

        return false
    end

    local discordId = self:GetDiscordId(source)

    if not discordId then
        if cb then
            cb(false, 'no_discord')
        end

        return false
    end

    local cached = getCached(discordId)

    if cached then
        if cb then
            cb(cached, 'cache')
        end

        return cached
    end

    if cb then
        self:FetchMemberRoles(discordId, cb)
        return false
    end

    if promise and Citizen and Citizen.Await then
        local rolePromise = promise.new()

        self:FetchMemberRoles(discordId, function(roles)
            rolePromise:resolve(roles or false)
        end)

        return Citizen.Await(rolePromise)
    end

    return false
end

function Discord:HasDiscordRole(source, roleId)
    if type(roleId) ~= 'string' or roleId == '' then
        return false
    end

    local roles = self:GetMemberRoles(source)

    if not roles then
        return false
    end

    return roleListToSet(roles)[roleId] == true
end

function Discord:HasJobGrant(source, job)
    if not self:IsEnabled() or type(job) ~= 'string' or job == '' then
        return false
    end

    local roles = self:GetMemberRoles(source)

    if not roles then
        return false
    end

    local roleSet = roleListToSet(roles)

    for _, mapping in pairs(Config.RoleMap or {}) do
        local grants = mapping.grants or {}

        if playerHasMappedRole(roleSet, mapping) and listAllows(grants.jobs, job) then
            return true
        end
    end

    return false
end

function Discord:HasPermission(source, permission)
    -- Discord roles only prove job eligibility. Active powers come from gCore job
    -- config and still require the player to be on duty.
    return false
end

function Discord:SyncPlayer(source)
    if source and GCore.Security and not GCore.Security.CheckRateLimit(source, 'discord:sync', (GCore.Config.Security.RateLimits or {}).discordSync or 30000) then
        return false, 'cooldown'
    end

    if not self:IsEnabled() then
        return false, 'disabled'
    end

    local discordId = self:GetDiscordId(source)

    if not discordId then
        debugLog(('Player %s has no Discord identifier.'):format(tostring(source)))
        return false, 'no_discord'
    end

    local cached = getCached(discordId)

    if cached then
        TriggerEvent('gCore:server:discord:rolesUpdated', source, discordId, cached)
        return true, 'cache'
    end

    self:FetchMemberRoles(discordId, function(roles, reason)
        if roles then
            debugLog(('Synced %s Discord roles for player %s.'):format(#roles, tostring(source)))
            TriggerEvent('gCore:server:discord:rolesUpdated', source, discordId, roles)
        else
            debugLog(('Discord sync skipped for player %s: %s.'):format(tostring(source), tostring(reason)))
        end
    end)

    return true
end

AddEventHandler('gCore:server:playerLoaded', function(source)
    if Config.SyncOnJoin == true then
        Discord:SyncPlayer(source)
    end
end)

AddEventHandler('gCore:server:dutyUpdated', function(source)
    if Config.SyncOnDutyChange == true then
        Discord:SyncPlayer(source)
    end
end)

AddEventHandler('gCore:server:playerDropped', function(source)
    Discord:ClearCache(source)
end)

RegisterNetEvent('gCore:server:discord:syncPlayer', function(target)
    local caller = tonumber(source) or 0
    local targetSource = caller > 0 and caller or tonumber(target)

    if caller > 0 and not canQueryTarget(caller, targetSource) then
        if GCore.Security then
            GCore.Security.Log('unauthorized', 'discord sync target rejected', {
                source = caller,
                target = targetSource
            })
        end

        return
    end

    Discord:SyncPlayer(targetSource)
end)

RegisterCommand('gdiscordid', function(source, args)
    local target = tonumber(args[1]) or source

    if source == 0 and target == 0 then
        reply(source, 'Usage: gdiscordid [playerId]')
        return
    end

    if not canQueryTarget(source, target) then
        reply(source, 'You do not have permission to check another player.')
        return
    end

    local discordId = Discord:GetDiscordId(target)

    if discordId then
        reply(source, ('Player %s Discord ID: %s'):format(target, discordId))
    else
        reply(source, ('Player %s does not have a linked Discord identifier.'):format(target))
    end
end, false)

exports('DiscordIsEnabled', function()
    return Discord:IsEnabled()
end)

exports('GetDiscordId', function(source)
    return Discord:GetDiscordId(source)
end)

exports('GetMemberRoles', function(source, cb)
    return Discord:GetMemberRoles(source, cb)
end)

exports('HasDiscordRole', function(source, roleId)
    return Discord:HasDiscordRole(source, roleId)
end)

exports('HasDiscordJobGrant', function(source, job)
    return Discord:HasJobGrant(source, job)
end)

exports('SyncDiscordPlayer', function(source)
    return Discord:SyncPlayer(source)
end)

exports('ClearDiscordCache', function(source)
    return Discord:ClearCache(source)
end)
