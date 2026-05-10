GCore = GCore or {}
GCore.Permissions = GCore.Permissions or {}

local Permissions = GCore.Permissions
local Database = GCore.Database
local Config = (GCore.Config and GCore.Config.Permissions) or {}
local groups = Config.Groups or {}
local defaultGroup = Config.DefaultGroup or 'user'
local adminOverrideGroups = Config.AdminOverrideGroups or {
    admin = true,
    superadmin = true,
    owner = true
}

local function getPlayer(source)
    return GCore.Players and GCore.Players.GetPlayer(source) or nil
end

local function groupAllows(groupName, permission, seen)
    seen = seen or {}

    if not groupName or seen[groupName] then
        return false
    end

    seen[groupName] = true

    local group = groups[groupName]

    if not group then
        return false
    end

    local perms = group.permissions or {}

    if perms['*'] or perms[permission] then
        return true
    end

    local prefix = permission:match('^(.+)%.')

    while prefix do
        if perms[prefix .. '.*'] then
            return true
        end

        prefix = prefix:match('^(.+)%.')
    end

    return groupAllows(group.inherits, permission, seen)
end

local function permissionSetAllows(permissionSet, permission)
    if not permissionSet then
        return false
    end

    if permissionSet['*'] or permissionSet[permission] then
        return true
    end

    local prefix = permission:match('^(.+)%.')

    while prefix do
        if permissionSet[prefix .. '.*'] then
            return true
        end

        prefix = prefix:match('^(.+)%.')
    end

    return false
end

function Permissions.GetGroup(source)
    local player = getPlayer(source)

    return player and player.group or defaultGroup
end

function Permissions.HasAdminOverride(source)
    if Config.AdminOverride == false then
        return false
    end

    if source <= 0 then
        return true
    end

    local group = Permissions.GetGroup(source)

    if adminOverrideGroups[group] == true then
        return true
    end

    return IsPlayerAceAllowed(source, 'gcore.admin')
        or IsPlayerAceAllowed(source, 'gcore.superadmin')
end

function Permissions.HasDirectOrGroup(source, permission)
    if type(permission) ~= 'string' or permission == '' then
        return false
    end

    local player = getPlayer(source)

    if not player then
        return false
    end

    return permissionSetAllows(player.permissions, permission)
        or groupAllows(Permissions.GetGroup(source), permission)
        or IsPlayerAceAllowed(source, permission)
end

function Permissions.SetGroup(source, group)
    if GCore.Security and not GCore.Security.CanMutate('SetPermissionGroup', source, true) then
        return false
    end

    local player = getPlayer(source)

    if not player or type(group) ~= 'string' or group == '' then
        return false
    end

    player.group = group
    player.admin = group == 'admin' or group == 'owner'
    Player(source).state:set('gcore_group', group, true)

    Database.Execute('UPDATE gcore_users SET `group` = ?, admin = ? WHERE id = ?', {
        group,
        player.admin and 1 or 0,
        player.user_id
    })

    Database.Execute('UPDATE gcore_characters SET admin = ? WHERE id = ?', {
        player.admin and 1 or 0,
        player.character_id
    })

    TriggerEvent('gCore:server:permissionGroupUpdated', source, group)
    TriggerEvent('gCore:PermissionUpdated', source, 'group', group, true)

    return true
end

function Permissions.Has(source, permission)
    if type(permission) ~= 'string' or permission == '' then
        return false
    end

    local player = getPlayer(source)

    if not player then
        return false
    end

    if Permissions.HasAdminOverride(source) then
        return true
    end

    if permissionSetAllows(player.permissions, permission) then
        return true
    end

    if GCore.Jobs and GCore.Jobs.HasPermission and GCore.Jobs.HasPermission(source, permission) then
        return true
    end

    if groupAllows(Permissions.GetGroup(source), permission) then
        return true
    end

    if IsPlayerAceAllowed(source, permission) then
        return true
    end

    return false
end

function Permissions.GetLevel(source)
    return Permissions.GetGroup(source)
end

function Permissions.Add(source, permission)
    if GCore.Security and not GCore.Security.CanMutate('AddPermission', source, true) then
        return false
    end

    local player = getPlayer(source)

    if not player or not player.character_id or type(permission) ~= 'string' or permission == '' then
        return false
    end

    player.permissions = player.permissions or {}
    player.permissions[permission] = true

    Database.Execute([[
        INSERT INTO gcore_permissions (character_id, permission)
        VALUES (?, ?)
        ON DUPLICATE KEY UPDATE permission = VALUES(permission)
    ]], {
        player.character_id,
        permission
    })

    TriggerEvent('gCore:server:permissionUpdated', source, permission, true)
    TriggerEvent('gCore:PermissionUpdated', source, permission, true)

    return true
end

function Permissions.Remove(source, permission)
    if GCore.Security and not GCore.Security.CanMutate('RemovePermission', source, true) then
        return false
    end

    local player = getPlayer(source)

    if not player or not player.character_id or type(permission) ~= 'string' or permission == '' then
        return false
    end

    player.permissions = player.permissions or {}
    player.permissions[permission] = nil

    Database.Execute('DELETE FROM gcore_permissions WHERE character_id = ? AND permission = ?', {
        player.character_id,
        permission
    })

    TriggerEvent('gCore:server:permissionUpdated', source, permission, false)
    TriggerEvent('gCore:PermissionUpdated', source, permission, false)

    return true
end

exports('GetPermissionGroup', Permissions.GetGroup)
exports('SetPermissionGroup', Permissions.SetGroup)
exports('HasPermission', Permissions.Has)
exports('HasAdminOverride', Permissions.HasAdminOverride)
exports('GetPermissionLevel', Permissions.GetLevel)
exports('AddPermission', Permissions.Add)
exports('RemovePermission', Permissions.Remove)
