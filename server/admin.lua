GCore = GCore or {}
GCore.Admin = GCore.Admin or {}

local Admin = GCore.Admin
local Config = (GCore.Config and GCore.Config.Admin) or {}
local prefix = Config.commandPrefix or 'gcore'

local function enabled()
    return Config.enabled ~= false
end

local function reply(source, message)
    if source > 0 and GetResourceState('chat') == 'started' then
        TriggerClientEvent('chat:addMessage', source, {
            args = { 'gCore', message }
        })
        return
    end

    print(('[gCore] %s'):format(message))
end

local function hasAdmin(source)
    if source <= 0 then
        return true
    end

    if GCore.Permissions and GCore.Permissions.Has then
        return GCore.Permissions.Has(source, 'gcore.admin')
    end

    return IsPlayerAceAllowed(source, 'gcore.admin')
end

local function requireAdmin(source)
    if not enabled() then
        reply(source, 'Admin commands are disabled.')
        return false
    end

    if not hasAdmin(source) then
        reply(source, 'You do not have permission to use this command.')
        return false
    end

    return true
end

local function parseSource(value)
    local target = tonumber(value)

    if not target or not GetPlayerName(target) then
        return nil
    end

    return target
end

local function command(name, handler)
    RegisterCommand(('%s:%s'):format(prefix, name), function(source, args)
        if not requireAdmin(source) then
            return
        end

        handler(source, args or {})
    end, false)
end

command('player', function(source, args)
    local target = parseSource(args[1]) or source
    local player = GCore.Players and GCore.Players.GetPlayer(target)

    if not player then
        reply(source, 'Player is not loaded.')
        return
    end

    reply(source, ('%s | char %s | group %s | job %s:%s | cash %s | bank %s | dirty %s'):format(
        player.name,
        player.character_id,
        player.group,
        player.job,
        player.job_grade,
        player.cash,
        player.bank,
        player.dirty
    ))
end)

command('addmoney', function(source, args)
    local target = parseSource(args[1])
    local account = args[2]
    local amount = tonumber(args[3])

    if not target or not account or not amount then
        reply(source, ('Usage: /%s:addmoney [id] [cash|bank|dirty] [amount]'):format(prefix))
        return
    end

    if GCore.Money.Add(target, account, amount, ('Admin add by %s'):format(source)) then
        reply(source, ('Added %s %s to %s.'):format(amount, account, target))
    else
        reply(source, 'Failed to add money.')
    end
end)

command('removemoney', function(source, args)
    local target = parseSource(args[1])
    local account = args[2]
    local amount = tonumber(args[3])

    if not target or not account or not amount then
        reply(source, ('Usage: /%s:removemoney [id] [cash|bank|dirty] [amount]'):format(prefix))
        return
    end

    if GCore.Money.Remove(target, account, amount, ('Admin remove by %s'):format(source)) then
        reply(source, ('Removed %s %s from %s.'):format(amount, account, target))
    else
        reply(source, 'Failed to remove money.')
    end
end)

command('setmoney', function(source, args)
    local target = parseSource(args[1])
    local account = args[2]
    local amount = tonumber(args[3])

    if not target or not account or amount == nil then
        reply(source, ('Usage: /%s:setmoney [id] [cash|bank|dirty] [amount]'):format(prefix))
        return
    end

    if GCore.Money.Set(target, account, amount, ('Admin set by %s'):format(source)) then
        reply(source, ('Set %s %s to %s.'):format(target, account, amount))
    else
        reply(source, 'Failed to set money.')
    end
end)

command('setjob', function(source, args)
    local target = parseSource(args[1])
    local job = args[2]
    local grade = tonumber(args[3]) or 0

    if not target or not job then
        reply(source, ('Usage: /%s:setjob [id] [job] [grade]'):format(prefix))
        return
    end

    if GCore.Jobs.Set(target, job, grade) then
        reply(source, ('Set %s job to %s:%s.'):format(target, job, grade))
    else
        reply(source, 'Failed to set job.')
    end
end)

command('setduty', function(source, args)
    local target = parseSource(args[1])
    local duty = tostring(args[2] or ''):lower()

    if not target or (duty ~= 'true' and duty ~= 'false' and duty ~= '1' and duty ~= '0') then
        reply(source, ('Usage: /%s:setduty [id] [true|false]'):format(prefix))
        return
    end

    local value = duty == 'true' or duty == '1'

    if GCore.Jobs.SetDuty(target, value) then
        reply(source, ('Set %s duty to %s.'):format(target, tostring(value)))
    else
        reply(source, 'Failed to set duty.')
    end
end)

command('setgroup', function(source, args)
    local target = parseSource(args[1])
    local group = args[2]

    if not target or not group then
        reply(source, ('Usage: /%s:setgroup [id] [group]'):format(prefix))
        return
    end

    if GCore.Permissions.SetGroup(target, group) then
        reply(source, ('Set %s group to %s.'):format(target, group))
    else
        reply(source, 'Failed to set permission group.')
    end
end)

command('setmeta', function(source, args)
    local target = parseSource(args[1])
    local key = args[2]
    local value = table.concat(args, ' ', 3)

    if not target or not key or value == '' then
        reply(source, ('Usage: /%s:setmeta [id] [key] [value]'):format(prefix))
        return
    end

    if GCore.Metadata.Set(target, key, value) then
        reply(source, ('Set metadata %s for %s.'):format(key, target))
    else
        reply(source, 'Failed to set metadata.')
    end
end)

command('status', function(source, args)
    local target = parseSource(args[1]) or source
    local values = GCore.Status and GCore.Status.Get(target)

    if not values then
        reply(source, 'Player status is not available.')
        return
    end

    reply(source, ('Status for %s | hunger %s | thirst %s | stress %s'):format(
        target,
        values.hunger or 'nil',
        values.thirst or 'nil',
        values.stress or 'nil'
    ))
end)

command('setstatus', function(source, args)
    local target = parseSource(args[1])
    local status = args[2]
    local value = tonumber(args[3])

    if not target or not status or value == nil then
        reply(source, ('Usage: /%s:setstatus [id] [hunger|thirst|stress] [value]'):format(prefix))
        return
    end

    if GCore.Status.Set(target, status, value, ('Admin set by %s'):format(source)) then
        reply(source, ('Set %s %s to %s.'):format(target, status, value))
    else
        reply(source, 'Failed to set status.')
    end
end)

command('addstatus', function(source, args)
    local target = parseSource(args[1])
    local status = args[2]
    local amount = tonumber(args[3])

    if not target or not status or not amount then
        reply(source, ('Usage: /%s:addstatus [id] [hunger|thirst|stress] [amount]'):format(prefix))
        return
    end

    if GCore.Status.Add(target, status, amount, ('Admin add by %s'):format(source)) then
        reply(source, ('Added %s to %s for %s.'):format(amount, status, target))
    else
        reply(source, 'Failed to add status.')
    end
end)

command('removestatus', function(source, args)
    local target = parseSource(args[1])
    local status = args[2]
    local amount = tonumber(args[3])

    if not target or not status or not amount then
        reply(source, ('Usage: /%s:removestatus [id] [hunger|thirst|stress] [amount]'):format(prefix))
        return
    end

    if GCore.Status.Remove(target, status, amount, ('Admin remove by %s'):format(source)) then
        reply(source, ('Removed %s from %s for %s.'):format(amount, status, target))
    else
        reply(source, 'Failed to remove status.')
    end
end)

command('addlicense', function(source, args)
    local target = parseSource(args[1])
    local licenseType = args[2]
    local player = target and GCore.Players.GetPlayer(target)

    if not player or not licenseType then
        reply(source, ('Usage: /%s:addlicense [id] [type]'):format(prefix))
        return
    end

    if GCore.Licenses.Add(player.character_id, licenseType, nil, source > 0 and source or nil) then
        reply(source, ('Added %s license to %s.'):format(licenseType, target))
    else
        reply(source, 'Failed to add license.')
    end
end)

command('removelicense', function(source, args)
    local target = parseSource(args[1])
    local licenseType = args[2]
    local player = target and GCore.Players.GetPlayer(target)

    if not player or not licenseType then
        reply(source, ('Usage: /%s:removelicense [id] [type]'):format(prefix))
        return
    end

    if GCore.Licenses.Remove(player.character_id, licenseType) then
        reply(source, ('Removed %s license from %s.'):format(licenseType, target))
    else
        reply(source, 'Failed to remove license.')
    end
end)

command('save', function(source, args)
    local target = parseSource(args[1])

    if target then
        reply(source, GCore.Players.SavePlayer(target) and ('Saved player %s.'):format(target) or 'Failed to save player.')
        return
    end

    reply(source, ('Saved %s players.'):format(GCore.Players.SaveAll()))
end)

print('[gCore] Admin commands ready.')
