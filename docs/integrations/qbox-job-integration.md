# Qbox Job Resources With gCore

gCore is designed to be the player/data layer, not a full gameplay framework. The bridge exists so Qbox/QBCore-style resources can be dropped into a gCore server and adapted cleanly while gCore remains the source of truth for player state, money, permissions, metadata, and licenses.

tLib should be treated as the optional utility/UI layer. Use it for menus, prompts, notifications, and interaction polish, but keep job data and payouts going through gCore.

## Resource Order

Start shared dependencies first, then gCore, then your job resource.

```cfg
ensure oxmysql
ensure tLib
ensure gCore
ensure my_qbox_style_job
```

If the job also uses `gMenu`, start `gMenu` after `gCore` and before the job when the job needs menu hooks.

```cfg
ensure oxmysql
ensure tLib
ensure gCore
ensure gMenu
ensure my_qbox_style_job
```

## fxmanifest Example

```lua
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

description 'Example Qbox-style job using gCore'

dependencies {
    'gCore'
}

shared_scripts {
    'config.lua'
}

server_scripts {
    'server.lua'
}

client_scripts {
    'client.lua'
}
```

Add `tLib` as a dependency only if the resource directly uses tLib exports.

```lua
dependencies {
    'gCore',
    'tLib'
}
```

## Player Data

Use gCore instead of assuming Qbox player objects exist.

```lua
local player = exports.gCore:GetPlayer(source)

if not player then
    return
end

print(player.character_id)
print(player.job)
print(player.job_grade)
print(player.duty)
```

Useful player fields:

```lua
source
user_id
character_id
license
discord
name
group
cash
bank
dirty
job
job_grade
duty
metadata
appearance
```

## Jobs As Data

gCore stores job values but does not run job gameplay. Your job resource owns the actual duty zones, tasks, ranks, payouts, and roleplay flow.

```lua
exports.gCore:SetJob(source, 'mechanic', 1, false)
exports.gCore:SetDuty(source, true)

local job = exports.gCore:GetJob(source)
```

Example duty check:

```lua
local job = exports.gCore:GetJob(source)

if not job or job.name ~= 'mechanic' or not job.duty then
    return false
end
```

gCore also writes replicated statebags:

```lua
Player(source).state.gcore_job
Player(source).state.gcore_job_grade
Player(source).state.gcore_duty
```

Client scripts can read statebags without calling the server every time.

## Money And Payouts

Always pay through gCore. That keeps standalone mode, QBCore/Qbox compatibility resources, and transaction logging consistent.

```lua
exports.gCore:AddMoney(source, 'bank', 250, 'Mechanic repair payout')
exports.gCore:RemoveMoney(source, 'cash', 50, 'Tow fee')
exports.gCore:SetMoney(source, 'dirty', 0, 'Seized dirty cash')
```

Supported default accounts:

```lua
cash
bank
dirty
```

Example job payout:

```lua
RegisterNetEvent('myjob:server:completeTask', function(taskId)
    local source = source
    local job = exports.gCore:GetJob(source)

    if not job or job.name ~= 'mechanic' or not job.duty then
        return
    end

    local payout = 250

    exports.gCore:AddMoney(source, 'bank', payout, ('Mechanic task %s'):format(taskId))
end)
```

## Metadata

Metadata is useful for lightweight, job-specific state without adding new columns.

```lua
exports.gCore:SetMetadata(source, 'mechanic_rep', 10)
local rep = exports.gCore:GetMetadata(source, 'mechanic_rep') or 0
```

For resource-specific keys, prefix them:

```lua
exports.gCore:SetMetadata(source, 'mechanic:lastTow', os.time())
exports.gCore:SetMetadata(source, 'ems:certified', true)
```

## Permissions

Use gCore permissions for admin or restricted job actions.

```lua
if not exports.gCore:HasPermission(source, 'jobs.mechanic.manage') then
    return
end
```

gCore supports ACE permissions too, so server owners can still use `server.cfg` permission habits.

## Licenses

Licenses are DB-backed and work well for jobs like police, EMS, weapon dealers, pilots, hunting, trucking, and mechanic certifications.

```lua
local player = exports.gCore:GetPlayer(source)

if not player then
    return
end

exports.gCore:AddLicense(player.character_id, 'mechanic_cert')

if exports.gCore:HasLicense(player.character_id, 'mechanic_cert') then
    -- allow certified action
end
```

## tLib Usage

tLib should handle UI/utility, not ownership of player data.

Good tLib responsibilities:

- job menus
- progress UI
- notifications
- dialogs
- confirmation prompts
- simple action menus

Good gCore responsibilities:

- player identity
- job values
- duty state
- money payout
- metadata
- licenses
- permissions
- owned vehicle records

Example pattern:

```lua
-- client.lua
RegisterCommand('mechanicmenu', function()
    -- Use tLib menu/dialog exports here.
    -- When the player chooses a bill, repair, or payout action, trigger the server.
    TriggerServerEvent('mechanic:server:completeRepair')
end, false)
```

```lua
-- server.lua
RegisterNetEvent('mechanic:server:completeRepair', function()
    local source = source
    local job = exports.gCore:GetJob(source)

    if not job or job.name ~= 'mechanic' or not job.duty then
        return
    end

    exports.gCore:AddMoney(source, 'bank', 300, 'Mechanic repair')
end)
```

## Adapting A Qbox Job Resource

When porting a Qbox job, look for these common calls:

```lua
exports.qbx_core:GetPlayer(source)
exports.qbx_core:AddMoney(source, 'bank', amount, reason)
exports.qbx_core:RemoveMoney(source, 'cash', amount, reason)
```

Replace them with:

```lua
exports.gCore:GetPlayer(source)
exports.gCore:AddMoney(source, 'bank', amount, reason)
exports.gCore:RemoveMoney(source, 'cash', amount, reason)
```

For job state:

```lua
exports.gCore:GetJob(source)
exports.gCore:SetJob(source, jobName, grade, duty)
exports.gCore:SetDuty(source, true)
```

For saved job progress:

```lua
exports.gCore:GetMetadata(source, 'jobname:key')
exports.gCore:SetMetadata(source, 'jobname:key', value)
```

## Recommended Integration Style

Keep the job resource independent:

- Do not require `gMenu`.
- Do not write directly to gCore database tables.
- Do not mutate `GCore.PlayerCache` directly.
- Use exports/events for all data changes.
- Use tLib only when the job wants UI polish.

That keeps the server hybrid: vMenu-style roleplay can coexist with lightweight framework systems.
