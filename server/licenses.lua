GCore = GCore or {}
GCore.Licenses = GCore.Licenses or {}

local Licenses = GCore.Licenses
local Database = GCore.Database

local function encode(data)
    return data and json.encode(data) or nil
end

local function decode(data)
    if type(data) ~= 'string' or data == '' then
        return nil
    end

    local success, decoded = pcall(json.decode, data)

    return success and decoded or nil
end

local function normalize(row)
    if not row then
        return nil
    end

    row.data = decode(row.data)

    return row
end

function Licenses.Has(characterId, licenseType)
    local result = Database.Fetch([[
        SELECT id FROM gcore_licenses
        WHERE character_id = ? AND type = ? AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP)
        LIMIT 1
    ]], {
        characterId,
        licenseType
    })

    return result and result[1] ~= nil
end

function Licenses.Get(characterId)
    local rows = Database.Fetch([[
        SELECT * FROM gcore_licenses
        WHERE character_id = ?
        ORDER BY type ASC
    ]], {
        characterId
    }) or {}

    for index, row in ipairs(rows) do
        rows[index] = normalize(row)
    end

    return rows
end

function Licenses.Add(characterId, licenseType, data, issuedBy, expiresAt)
    if GCore.Security and not GCore.Security.CanMutate('AddLicense') then
        return false
    end

    if not characterId or type(licenseType) ~= 'string' or licenseType == '' then
        return false
    end

    if #licenseType > 64 then
        if GCore.Security then
            GCore.Security.Log('rejected', 'license type too long', {
                license = licenseType
            })
        end

        return false
    end

    if data ~= nil and GCore.Security then
        local ok, reason = GCore.Security.ValidateTable(data, 32, 2048)

        if not ok then
            GCore.Security.Log('rejected', 'license payload rejected', {
                license = licenseType,
                reason = reason
            })
            return false
        end
    end

    Database.Execute([[
        INSERT INTO gcore_licenses (character_id, type, data, issued_by, expires_at)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE data = VALUES(data), issued_by = VALUES(issued_by), expires_at = VALUES(expires_at)
    ]], {
        characterId,
        licenseType,
        encode(data),
        issuedBy,
        expiresAt
    })

    TriggerEvent('gCore:server:licenseAdded', characterId, licenseType, data)

    return true
end

function Licenses.Remove(characterId, licenseType)
    if GCore.Security and not GCore.Security.CanMutate('RemoveLicense') then
        return false
    end

    local removed = Database.Execute('DELETE FROM gcore_licenses WHERE character_id = ? AND type = ?', {
        characterId,
        licenseType
    }) > 0

    if removed then
        TriggerEvent('gCore:server:licenseRemoved', characterId, licenseType)
    end

    return removed
end

exports('HasLicense', Licenses.Has)
exports('GetLicenses', Licenses.Get)
exports('AddLicense', Licenses.Add)
exports('RemoveLicense', Licenses.Remove)
