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

local function normalizeAppearance(data)
    if type(data) ~= 'table' then
        return nil
    end

    local model = data.model

    if not validModels[model] then
        return nil
    end

    local components = {}

    for componentId, component in pairs(data.components or {}) do
        componentId = tostring(normalizeNumber(componentId, 0, 11, 0))

        components[componentId] = {
            drawable = normalizeNumber(component.drawable, 0, 250, 0),
            texture = normalizeNumber(component.texture, 0, 50, 0)
        }
    end

    local props = {}

    for propId, prop in pairs(data.props or {}) do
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
            shapeMix = tonumber(data.heritage and data.heritage.shapeMix) or 0.5,
            skinMix = tonumber(data.heritage and data.heritage.skinMix) or 0.5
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
    if not isEnabled() or Config.saveAppearance == false then
        return false, 'Character creation is disabled.'
    end

    local player = GCore.Players and GCore.Players.GetPlayer(source)

    if not player or not player.character_id then
        return false, 'Player is not loaded.'
    end

    local appearance = normalizeAppearance(data)

    if not appearance then
        return false, 'Invalid appearance data.'
    end

    local encoded = json.encode(appearance)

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

    if not isEnabled() then
        return
    end

    local appearance = Characters.GetAppearance(source)
    local shouldForce = Config.forceOnFirstJoin == true and appearance == nil

    TriggerClientEvent('gCore:client:character:receiveAppearance', source, appearance, shouldForce)
end)

RegisterNetEvent('gCore:server:character:saveAppearance', function(data)
    local source = source
    local success, message, appearance = Characters.SaveAppearance(source, data)

    TriggerClientEvent('gCore:client:character:saveResult', source, success, message, appearance)
end)

exports('GetAppearance', Characters.GetAppearance)
exports('SaveAppearance', Characters.SaveAppearance)
