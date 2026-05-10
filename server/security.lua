GCore = GCore or {}
GCore.Security = GCore.Security or {}

local Security = GCore.Security
local Config = (GCore.Config and GCore.Config.Security) or {}
local rateLimits = {}

local Defaults = {
    maxStringLength = 256,
    maxTableKeys = 64,
    maxJsonLength = 8192,
    metadataMaxKeys = 64,
    metadataMaxJsonLength = 4096,
    metadataSchema = {
        hunger = { type = 'number', min = 0, max = 100 },
        thirst = { type = 'number', min = 0, max = 100 },
        stress = { type = 'number', min = 0, max = 100 }
    }
}

local function now()
    return GetGameTimer()
end

local function contextString(context)
    if type(context) ~= 'table' then
        return ''
    end

    local parts = {}

    for key, value in pairs(context) do
        parts[#parts + 1] = ('%s=%s'):format(tostring(key), tostring(value))
    end

    return #parts > 0 and (' | ' .. table.concat(parts, ' ')) or ''
end

function Security.Log(kind, message, context)
    print(('[gCore:Security] %s: %s%s'):format(kind or 'info', message or '', contextString(context)))
end

function Security.GetCooldown(name, fallback)
    local cooldowns = Config.Cooldowns or {}
    return tonumber(cooldowns[name]) or fallback
end

function Security.GetMetadataSchema()
    return Defaults.metadataSchema
end

function Security.GetMetadataMaxKeys()
    return Defaults.metadataMaxKeys
end

function Security.ValidSource(source, requireLoaded)
    source = tonumber(source)

    if not source or source <= 0 or GetPlayerName(source) == nil then
        return false
    end

    if requireLoaded == true and (not GCore.Players or not GCore.Players.GetPlayer or not GCore.Players.GetPlayer(source)) then
        return false
    end

    return true
end

function Security.CheckRateLimit(source, bucket, cooldownMs)
    source = tonumber(source) or 0
    cooldownMs = math.max(0, tonumber(cooldownMs) or 0)

    if source <= 0 or cooldownMs <= 0 then
        return true
    end

    local key = ('%s:%s'):format(source, bucket or 'default')
    local expiresAt = rateLimits[key] or 0
    local current = now()

    if expiresAt > current then
        Security.Log('cooldown', 'rate limited call', {
            source = source,
            bucket = bucket,
            remaining = expiresAt - current
        })
        return false
    end

    rateLimits[key] = current + cooldownMs
    return true
end

function Security.CheckEvent(source, eventName, cooldownMs, requireLoaded)
    if not Security.ValidSource(source, requireLoaded) then
        Security.Log('rejected', 'invalid event source', {
            source = source,
            event = eventName
        })
        return false
    end

    return Security.CheckRateLimit(source, eventName, cooldownMs or Security.GetCooldown('defaultEvent', 1000))
end

function Security.GetInvokingResource()
    local resource = GetInvokingResource and GetInvokingResource() or nil

    if resource == nil or resource == '' then
        return nil
    end

    return resource
end

function Security.IsTrustedResource(action)
    local resource = Security.GetInvokingResource()

    if not resource or resource == GetCurrentResourceName() then
        return true
    end

    local trusted = Config.TrustedResources or {}

    if trusted['*'] == true or trusted[resource] == true then
        return true
    end

    Security.Log('unauthorized', 'untrusted mutation resource', {
        resource = resource,
        action = action
    })

    return false
end

function Security.CanMutate(action, source, requireLoaded)
    if not Security.IsTrustedResource(action) then
        return false
    end

    if source ~= nil and tonumber(source) and tonumber(source) > 0 and not Security.ValidSource(source, requireLoaded ~= false) then
        Security.Log('rejected', 'mutation target is not a loaded player', {
            source = source,
            action = action
        })
        return false
    end

    return true
end

function Security.TableKeyCount(value, maxKeys)
    if type(value) ~= 'table' then
        return 0
    end

    local count = 0

    for _ in pairs(value) do
        count = count + 1

        if maxKeys and count > maxKeys then
            return count
        end
    end

    return count
end

function Security.JsonLength(value)
    local success, encoded = pcall(json.encode, value)

    if not success or type(encoded) ~= 'string' then
        return nil
    end

    return #encoded
end

function Security.ValidateString(value, maxLength)
    return type(value) == 'string' and value ~= '' and #value <= (tonumber(maxLength) or Defaults.maxStringLength)
end

function Security.ValidateTable(value, maxKeys, maxJsonLength)
    if type(value) ~= 'table' then
        return false, 'not_table'
    end

    maxKeys = maxKeys or Defaults.maxTableKeys
    maxJsonLength = maxJsonLength or Defaults.maxJsonLength

    if Security.TableKeyCount(value, maxKeys) > maxKeys then
        return false, 'too_many_keys'
    end

    local jsonLength = Security.JsonLength(value)

    if not jsonLength then
        return false, 'json_encode_failed'
    end

    if jsonLength > maxJsonLength then
        return false, 'payload_too_large'
    end

    return true
end

function Security.ValidateMetadata(key, value)
    local schema = Defaults.metadataSchema
    local rule = type(key) == 'string' and schema[key] or nil

    if not rule then
        return false, 'unknown_key'
    end

    if rule.type and type(value) ~= rule.type then
        return false, 'invalid_type'
    end

    if rule.type == 'number' then
        local number = tonumber(value)

        if not number then
            return false, 'invalid_number'
        end

        if rule.min and number < rule.min then
            return false, 'below_min'
        end

        if rule.max and number > rule.max then
            return false, 'above_max'
        end
    elseif rule.type == 'string' and #value > (rule.maxLength or 256) then
        return false, 'string_too_large'
    elseif rule.type == 'table' then
        local ok, reason = Security.ValidateTable(value, rule.maxKeys or 32, rule.maxJsonLength or Defaults.metadataMaxJsonLength)

        if not ok then
            return false, reason
        end
    end

    return true
end

CreateThread(function()
    while true do
        Wait(60000)

        local current = now()

        for key, expiresAt in pairs(rateLimits) do
            if expiresAt <= current then
                rateLimits[key] = nil
            end
        end
    end
end)
