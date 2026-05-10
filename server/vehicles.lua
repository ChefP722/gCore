GCore = GCore or {}
GCore.Vehicles = GCore.Vehicles or {}

local Vehicles = GCore.Vehicles
local Database = GCore.Database

local function encode(value)
    if value == nil then
        return nil
    end

    return json.encode(value)
end

local function decode(value)
    if type(value) ~= 'string' or value == '' then
        return nil
    end

    local success, decoded = pcall(json.decode, value)

    return success and decoded or nil
end

local function normalize(row)
    if not row then
        return nil
    end

    row.props = decode(row.props)
    row.metadata = decode(row.metadata)

    return row
end

local function validateJsonPayload(name, value, maxKeys, maxJsonLength)
    if value == nil or not GCore.Security then
        return true
    end

    local ok, reason = GCore.Security.ValidateTable(value, maxKeys or 64, maxJsonLength or 8192)

    if not ok then
        GCore.Security.Log('rejected', 'vehicle payload rejected', {
            field = name,
            reason = reason
        })
        return false
    end

    return true
end

function Vehicles.Create(characterId, plate, model, props, garage, metadata)
    if GCore.Security and not GCore.Security.CanMutate('CreateOwnedVehicle') then
        return nil
    end

    characterId = tonumber(characterId)

    if not characterId or type(plate) ~= 'string' or plate == '' or type(model) ~= 'string' or model == '' then
        return nil
    end

    if #plate > 16 or #model > 64 then
        if GCore.Security then
            GCore.Security.Log('rejected', 'vehicle create rejected for oversized plate/model', {
                plate = plate,
                model = model
            })
        end

        return nil
    end

    if not validateJsonPayload('props', props, 128, 16384) or not validateJsonPayload('metadata', metadata, 64, 8192) then
        return nil
    end

    return Database.Insert([[
        INSERT INTO gcore_vehicles (character_id, plate, model, props, garage, metadata)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        characterId,
        plate:upper(),
        model,
        encode(props),
        garage,
        encode(metadata)
    })
end

function Vehicles.GetById(vehicleId)
    local result = Database.Fetch('SELECT * FROM gcore_vehicles WHERE id = ? LIMIT 1', {
        vehicleId
    })

    return normalize(result and result[1])
end

function Vehicles.GetByPlate(plate)
    local result = Database.Fetch('SELECT * FROM gcore_vehicles WHERE plate = ? LIMIT 1', {
        tostring(plate or ''):upper()
    })

    return normalize(result and result[1])
end

function Vehicles.GetByCharacter(characterId)
    local rows = Database.Fetch('SELECT * FROM gcore_vehicles WHERE character_id = ? ORDER BY id DESC', {
        characterId
    }) or {}

    for index, row in ipairs(rows) do
        rows[index] = normalize(row)
    end

    return rows
end

function Vehicles.Update(vehicleId, data)
    if GCore.Security and not GCore.Security.CanMutate('UpdateOwnedVehicle') then
        return false
    end

    if type(data) ~= 'table' then
        return false
    end

    local current = Vehicles.GetById(vehicleId)

    if not current then
        return false
    end

    if data.plate ~= nil and (type(data.plate) ~= 'string' or data.plate == '' or #data.plate > 16) then
        return false
    end

    if data.model ~= nil and (type(data.model) ~= 'string' or data.model == '' or #data.model > 64) then
        return false
    end

    if not validateJsonPayload('props', data.props, 128, 16384) or not validateJsonPayload('metadata', data.metadata, 64, 8192) then
        return false
    end

    Database.Execute([[
        UPDATE gcore_vehicles
        SET plate = ?, model = ?, garage = ?, state = ?, props = ?, metadata = ?
        WHERE id = ?
    ]], {
        (data.plate or current.plate):upper(),
        data.model or current.model,
        data.garage ~= nil and data.garage or current.garage,
        data.state or current.state,
        encode(data.props ~= nil and data.props or current.props),
        encode(data.metadata ~= nil and data.metadata or current.metadata),
        vehicleId
    })

    TriggerEvent('gCore:server:vehicleUpdated', vehicleId, data)

    return true
end

function Vehicles.Delete(vehicleId)
    if GCore.Security and not GCore.Security.CanMutate('DeleteOwnedVehicle') then
        return false
    end

    return Database.Execute('DELETE FROM gcore_vehicles WHERE id = ?', {
        vehicleId
    }) > 0
end

exports('CreateOwnedVehicle', Vehicles.Create)
exports('GetOwnedVehicle', Vehicles.GetById)
exports('GetOwnedVehicleByPlate', Vehicles.GetByPlate)
exports('GetOwnedVehicles', Vehicles.GetByCharacter)
exports('UpdateOwnedVehicle', Vehicles.Update)
exports('DeleteOwnedVehicle', Vehicles.Delete)
