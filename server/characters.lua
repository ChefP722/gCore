GCore = GCore or {}
GCore.Characters = GCore.Characters or {}

local Characters = GCore.Characters
local Config = GCore.Config and GCore.Config.CharacterCreation or {}
local Database = GCore.Database

local validModels = {
    mp_m_freemode_01 = true,
    mp_f_freemode_01 = true
}

local function isEnabled()
    return Config.enabled == true
end

local function decodeAppearance(appearance)
    if type(appearance) ~= 'string' or appearance == '' then
        return nil
    end

    local success, decoded = pcall(json.decode, appearance)

    if not success or type(decoded) ~= 'table' then
        return nil
    end

    return decoded
end

local function normalizeNumber(value, min, max, fallback)
    value = tonumber(value)

    if not value then
        return fallback
    end

    value = math.floor(value)

    if value < min then
        return min
    end

    if value > max then
        return max
    end

    return value
end

local function normalizeFloat(value, min, max, fallback)
    value = tonumber(value)

    if not value then
        return fallback
    end

    if value < min then
        return min
    end

    if value > max then
        return max
    end

    return value
end

local function validNestedTable(value, maxKeys, maxJsonLength)
    if not GCore.Security then
        return type(value) == 'table'
    end

    return GCore.Security.ValidateTable(value, maxKeys, maxJsonLength)
end

local function normalizeAppearance(data)
    if type(data) ~= 'table' then
        return nil, 'not_table'
    end

    local ok, reason = validNestedTable(data, 16, Config.maxJsonLength or 8192)

    if not ok then
        return nil, reason
    end

    local model = data.model

    if not validModels[model] then
        return nil, 'invalid_model'
    end

    if data.components ~= nil and type(data.components) ~= 'table' then
        return nil, 'components_not_table'
    end

    if data.props ~= nil and type(data.props) ~= 'table' then
        return nil, 'props_not_table'
    end

    if data.heritage ~= nil and type(data.heritage) ~= 'table' then
        return nil, 'heritage_not_table'
    end

    if data.hair ~= nil and type(data.hair) ~= 'table' then
        return nil, 'hair_not_table'
    end

    if data.overlays ~= nil and type(data.overlays) ~= 'table' then
        return nil, 'overlays_not_table'
    end

    local components = {}
    local componentCount = 0

    for componentId, component in pairs(data.components or {}) do
        if type(component) ~= 'table' then
            return nil, 'component_not_table'
        end

        componentCount = componentCount + 1

        if componentCount > (tonumber(Config.maxComponents) or 12) then
            return nil, 'too_many_components'
        end

        componentId = tostring(normalizeNumber(componentId, 0, 11, 0))

        components[componentId] = {
            drawable = normalizeNumber(component.drawable, 0, 250, 0),
            texture = normalizeNumber(component.texture, 0, 50, 0)
        }
    end

    local props = {}
    local propCount = 0

    for propId, prop in pairs(data.props or {}) do
        if type(prop) ~= 'table' then
            return nil, 'prop_not_table'
        end

        propCount = propCount + 1

        if propCount > (tonumber(Config.maxProps) or 8) then
            return nil, 'too_many_props'
        end

        propId = tostring(normalizeNumber(propId, 0, 7, 0))

        props[propId] = {
            drawable = normalizeNumber(prop.drawable, -1, 250, -1),
            texture = normalizeNumber(prop.texture, 0, 50, 0),
            clear = prop.clear == true
        }
    end

    return {
        model = model,
        heritage = {
            mother = normalizeNumber(data.heritage and data.heritage.mother, 0, 45, 21),
            father = normalizeNumber(data.heritage and data.heritage.father, 0, 45, 0),
            shapeMix = normalizeFloat(data.heritage and data.heritage.shapeMix, 0.0, 1.0, 0.5),
            skinMix = normalizeFloat(data.heritage and data.heritage.skinMix, 0.0, 1.0, 0.5)
        },
        hair = {
            style = normalizeNumber(data.hair and data.hair.style, 0, 80, 0),
            color = normalizeNumber(data.hair and data.hair.color, 0, 63, 0),
            highlight = normalizeNumber(data.hair and data.hair.highlight, 0, 63, 0)
        },
        overlays = {
            facialHair = normalizeNumber(data.overlays and data.overlays.facialHair, -1, 28, -1),
            eyebrows = normalizeNumber(data.overlays and data.overlays.eyebrows, -1, 33, -1)
        },
        skinTone = normalizeNumber(data.skinTone, 0, 45, 0),
        components = components,
        props = props
    }
end

function Characters.GetAppearance(source)
    local player = GCore.Players and GCore.Players.GetPlayer(source)

    if not player then
        return nil
    end

    return decodeAppearance(player.appearance)
end

function Characters.SaveAppearance(source, data)
    if GCore.Security and not GCore.Security.CanMutate('SaveAppearance', source, true) then
        return false, 'Not authorized.'
    end

    if not isEnabled() or Config.saveAppearance == false then
        return false, 'Character creation is disabled.'
    end

    local player = GCore.Players and GCore.Players.GetPlayer(source)

    if not player or not player.character_id then
        return false, 'Player is not loaded.'
    end

    local appearance, reason = normalizeAppearance(data)

    if not appearance then
        if GCore.Security then
            GCore.Security.Log('rejected', 'appearance validation failed', {
                source = source,
                reason = reason
            })
        end

        return false, 'Invalid appearance data.'
    end

    local success, encoded = pcall(json.encode, appearance)

    if not success or type(encoded) ~= 'string' or #encoded > (tonumber(Config.maxJsonLength) or 8192) then
        if GCore.Security then
            GCore.Security.Log('rejected', 'appearance encode failed or payload too large', {
                source = source
            })
        end

        return false, 'Invalid appearance data.'
    end

    Database.Execute('UPDATE gcore_characters SET appearance = ? WHERE id = ?', {
        encoded,
        player.character_id
    })

    player.appearance = encoded

    TriggerEvent('gCore:server:character:appearanceSaved', source, appearance)

    return true, 'Appearance saved.', appearance
end

RegisterNetEvent('gCore:server:character:requestAppearance', function()
    local source = source

    if not isEnabled() or (GCore.Security and not GCore.Security.CheckEvent(source, 'character:requestAppearance', 2000, true)) then
        return
    end

    local appearance = Characters.GetAppearance(source)
    local shouldForce = Config.forceOnFirstJoin == true and appearance == nil

    TriggerClientEvent('gCore:client:character:receiveAppearance', source, appearance, shouldForce)
end)

RegisterNetEvent('gCore:server:character:saveAppearance', function(data)
    local source = source

    if GCore.Security and not GCore.Security.CheckEvent(source, 'character:saveAppearance', (GCore.Config.Security.RateLimits or {}).appearanceSave or 10000, true) then
        TriggerClientEvent('gCore:client:character:saveResult', source, false, 'Please wait before saving appearance again.')
        return
    end

    local success, message, appearance = Characters.SaveAppearance(source, data)

    TriggerClientEvent('gCore:client:character:saveResult', source, success, message, appearance)
end)

exports('GetAppearance', Characters.GetAppearance)
exports('SaveAppearance', Characters.SaveAppearance)
