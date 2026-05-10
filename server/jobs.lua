GCore = GCore or {}
GCore.Jobs = GCore.Jobs or {}

local Jobs = GCore.Jobs
local Config = (GCore.Config and GCore.Config.Jobs) or {}
local DiscordConfig = (GCore.Config and GCore.Config.Discord) or {}
local allowUnconfigured = Config.AllowUnconfigured == true

local function getPlayer(source)
    return GCore.Players and GCore.Players.GetPlayer(source) or nil
end

local function normalizeJob(job)
    if type(job) ~= 'string' then
        return nil
    end

    job = job:lower():match('^%s*(.-)%s*$')

    if job == '' then
        return nil
    end

    return job
end

local function listAllows(list, value)
    if type(list) ~= 'table' or type(value) ~= 'string' or value == '' then
        return false
    end

    if list['*'] == true or list[value] == true then
        return true
    end

    for _, item in ipairs(list) do
        if item == '*' or item == value then
            return true
        end

        if type(item) == 'string' and item:sub(-2) == '.*' then
            local prefix = item:sub(1, -3)

            if value == prefix or value:sub(1, #prefix + 1) == prefix .. '.' then
                return true
            end
        end
    end

    local prefix = value:match('^(.+)%.')

    while prefix do
        if list[prefix .. '.*'] == true then
            return true
        end

        prefix = prefix:match('^(.+)%.')
    end

    return false
end

local function getJobConfig(job)
    return Config[normalizeJob(job) or '']
end

local function discordJobIsRestricted(job)
    for _, mapping in pairs(DiscordConfig.RoleMap or {}) do
        local grants = mapping.grants or {}

        if listAllows(grants.jobs, job) then
            return true
        end
    end

    return false
end

local function hasAdminOverride(source)
    return GCore.Permissions
        and GCore.Permissions.HasAdminOverride
        and GCore.Permissions.HasAdminOverride(source)
end

local function hasAnyEligibilityPermission(source, permissions)
    if type(permissions) ~= 'table' or not GCore.Permissions or not GCore.Permissions.HasDirectOrGroup then
        return false
    end

    for permission, enabled in pairs(permissions) do
        local permissionName = type(permission) == 'number' and enabled or permission

        if enabled ~= false
            and type(permissionName) == 'string'
            and GCore.Permissions.HasDirectOrGroup(source, permissionName)
        then
            return true
        end
    end

    return false
end

local function save(source)
    if GCore.Players and GCore.Players.SavePlayer then
        GCore.Players.SavePlayer(source)
    end
end

local function setJobState(source, player)
    local state = Player(source).state

    state:set('gcore_job', player.job, true)
    state:set('gcore_job_grade', player.job_grade, true)
    state:set('gcore_duty', player.duty, true)
end

function Jobs.Get(source)
    local player = getPlayer(source)

    if not player then
        return nil
    end

    return {
        name = player.job,
        grade = player.job_grade,
        duty = player.duty
    }
end

function Jobs.CanUse(source, job)
    job = normalizeJob(job)

    if not job then
        return false
    end

    if job == 'unemployed' then
        return true
    end

    local player = getPlayer(source)

    if not player then
        return false
    end

    if hasAdminOverride(source) then
        return true
    end

    local jobConfig = getJobConfig(job)

    if not jobConfig then
        return allowUnconfigured
    end

    if jobConfig and jobConfig.disabled == true then
        return false
    end

    if jobConfig and hasAnyEligibilityPermission(source, jobConfig.eligibilityPermissions) then
        return true
    end

    if GCore.Permissions and GCore.Permissions.HasDirectOrGroup and (
        GCore.Permissions.HasDirectOrGroup(source, ('jobs.%s.use'):format(job))
        or GCore.Permissions.HasDirectOrGroup(source, ('job.%s'):format(job))
    ) then
        return true
    end

    if GCore.Discord and GCore.Discord.IsEnabled and GCore.Discord:IsEnabled() and discordJobIsRestricted(job) then
        return GCore.Discord.HasJobGrant and GCore.Discord:HasJobGrant(source, job) or false
    end

    return jobConfig.open == true
end

function Jobs.Set(source, job, grade, duty)
    if GCore.Security and not GCore.Security.CanMutate('SetJob', source, true) then
        return false
    end

    local player = getPlayer(source)
    job = normalizeJob(job)

    if not player or not job or not Jobs.CanUse(source, job) then
        return false
    end

    player.job = job
    player.job_grade = math.max(0, math.floor(tonumber(grade) or 0))

    if duty ~= nil then
        player.duty = duty == true
    end

    setJobState(source, player)
    save(source)
    TriggerEvent('gCore:server:jobUpdated', source, player.job, player.job_grade, player.duty)
    TriggerEvent('gCore:JobUpdated', source, {
        name = player.job,
        grade = player.job_grade,
        duty = player.duty
    })

    return true
end

function Jobs.SetDuty(source, duty)
    if GCore.Security and not GCore.Security.CanMutate('SetDuty', source, true) then
        return false
    end

    local player = getPlayer(source)

    if not player then
        return false
    end

    if duty == true and not Jobs.CanUse(source, player.job) then
        return false
    end

    player.duty = duty == true
    setJobState(source, player)
    save(source)
    TriggerEvent('gCore:server:dutyUpdated', source, player.duty)
    TriggerEvent('gCore:DutyUpdated', source, player.duty)

    return true
end

function Jobs.IsOnDuty(source, job)
    local player = getPlayer(source)

    if not player then
        return false
    end

    if job and normalizeJob(job) ~= player.job then
        return false
    end

    return player.duty == true
end

function Jobs.GetDepartment(source)
    local player = getPlayer(source)

    return player and player.job or nil
end

function Jobs.HasPermission(source, permission)
    if type(permission) ~= 'string' or permission == '' then
        return false
    end

    local player = getPlayer(source)

    if not player or player.duty ~= true or not Jobs.CanUse(source, player.job) then
        return false
    end

    local jobConfig = getJobConfig(player.job)

    if not jobConfig then
        return false
    end

    if listAllows(jobConfig.permissions, permission) then
        return true
    end

    local grade = math.max(0, math.floor(tonumber(player.job_grade) or 0))

    for gradeKey, gradeConfig in pairs(jobConfig.grades or {}) do
        local requiredGrade = tonumber(gradeKey)

        if requiredGrade and requiredGrade <= grade and listAllows(gradeConfig.permissions, permission) then
            return true
        end
    end

    return false
end

exports('GetJob', Jobs.Get)
exports('GetPlayerJob', Jobs.Get)
exports('SetJob', Jobs.Set)
exports('SetPlayerJob', Jobs.Set)
exports('IsOnDuty', Jobs.IsOnDuty)
exports('SetDuty', Jobs.SetDuty)
exports('CanUseJob', Jobs.CanUse)
exports('GetDepartment', Jobs.GetDepartment)

local function reply(source, message)
    if source > 0 and GetResourceState('chat') == 'started' then
        TriggerClientEvent('chat:addMessage', source, {
            args = { 'gCore Jobs', message }
        })
        return
    end

    print(('[gCore:Jobs] %s'):format(message))
end

RegisterCommand('gperms', function(source, args)
    if source <= 0 then
        reply(source, 'This command must be run by a player.')
        return
    end

    local permission = args[1]
    local player = getPlayer(source)

    if not player then
        reply(source, 'Player is not loaded.')
        return
    end

    if permission then
        reply(source, ('%s: %s'):format(permission, tostring(GCore.Permissions.Has(source, permission))))
        return
    end

    reply(source, ('group %s | job %s:%s | duty %s | direct permissions %s'):format(
        player.group or 'user',
        player.job or 'unemployed',
        tostring(player.job_grade or 0),
        tostring(player.duty == true),
        player.permissions and 'loaded' or 'none'
    ))
end, false)

RegisterCommand('gjob', function(source)
    if source <= 0 then
        reply(source, 'This command must be run by a player.')
        return
    end

    local job = Jobs.Get(source)

    if not job then
        reply(source, 'Player is not loaded.')
        return
    end

    reply(source, ('job %s:%s | duty %s'):format(job.name, tostring(job.grade), tostring(job.duty == true)))
end, false)

RegisterCommand('gduty', function(source, args)
    if source <= 0 then
        reply(source, 'This command must be run by a player.')
        return
    end

    local player = getPlayer(source)
    local job = normalizeJob(args[1] or (player and player.job))

    if not player or not job then
        reply(source, 'Player is not loaded.')
        return
    end

    if not Jobs.CanUse(source, job) then
        reply(source, ('You are not eligible to use job %s.'):format(job))
        return
    end

    if player.job ~= job and not Jobs.Set(source, job, player.job_grade or 0, false) then
        reply(source, ('Failed to set job %s.'):format(job))
        return
    end

    reply(source, Jobs.SetDuty(source, true) and ('On duty as %s.'):format(job) or 'Failed to go on duty.')
end, false)

RegisterCommand('goffduty', function(source)
    if source <= 0 then
        reply(source, 'This command must be run by a player.')
        return
    end

    reply(source, Jobs.SetDuty(source, false) and 'You are now off duty.' or 'Failed to go off duty.')
end, false)

RegisterCommand('gcanusejob', function(source, args)
    if source <= 0 then
        reply(source, 'This command must be run by a player.')
        return
    end

    local job = normalizeJob(args[1] or '')

    if not job then
        reply(source, 'Usage: /gcanusejob [job]')
        return
    end

    reply(source, ('Can use %s: %s'):format(job, tostring(Jobs.CanUse(source, job))))
end, false)
