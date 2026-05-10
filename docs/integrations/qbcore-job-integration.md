# QBCore Job Resources With gCore

gCore supports QBCore-style job resources without becoming QBCore. The bridge exists so server owners can drag in those resources and adapt them cleanly while gCore remains the source of truth for player data, job state, money, permissions, metadata, licenses, and saved records.

tLib can be used for UI, prompts, menus, progress, and notifications. It should not be the source of truth for money or job state.

## Resource Order

```cfg
ensure oxmysql
ensure tLib
ensure gCore
ensure my_qbcore_style_job
```

If your job uses `gMenu`, start it after `gCore`:

```cfg
ensure oxmysql
ensure tLib
ensure gCore
ensure gMenu
ensure my_qbcore_style_job
```

## fxmanifest Example

```lua
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

description 'Example QBCore-style job using gCore'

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

Add `tLib` only if the resource directly uses tLib:

```lua
dependencies {
    'gCore',
    'tLib'
}
```

## Common QBCore Replacements

QBCore:

```lua
local QBCore = exports['qb-core']:GetCoreObject()
local Player = QBCore.Functions.GetPlayer(source)
```

gCore:

```lua
local Player = exports.gCore:GetPlayer(source)
```

QBCore money:

```lua
Player.Functions.AddMoney('bank', amount, reason)
Player.Functions.RemoveMoney('cash', amount, reason)
Player.Functions.SetMoney('cash', amount, reason)
```

gCore money:

```lua
exports.gCore:AddMoney(source, 'bank', amount, reason)
exports.gCore:RemoveMoney(source, 'cash', amount, reason)
exports.gCore:SetMoney(source, 'cash', amount, reason)
```

QBCore job:

```lua
Player.PlayerData.job.name
Player.PlayerData.job.grade.level
Player.PlayerData.job.onduty
```

gCore job:

```lua
local job = exports.gCore:GetJob(source)

job.name
job.grade
job.duty
```

Set job/duty through gCore:

```lua
exports.gCore:SetJob(source, 'police', 2, false)
exports.gCore:SetDuty(source, true)
```

## Player Data

```lua
local player = exports.gCore:GetPlayer(source)

if not player then
    return
end

print(player.character_id)
print(player.name)
print(player.job)
print(player.job_grade)
print(player.duty)
```

Useful gCore player fields:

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

## Job Payout Example

```lua
RegisterNetEvent('trucker:server:completeDelivery', function(routeId)
    local source = source
    local job = exports.gCore:GetJob(source)

    if not job or job.name ~= 'trucker' or not job.duty then
        return
    end

    exports.gCore:AddMoney(source, 'bank', 450, ('Trucker delivery %s'):format(routeId))
end)
```

## Metadata Instead Of PlayerData.metadata

QBCore often uses:

```lua
Player.PlayerData.metadata['rep']
Player.Functions.SetMetaData('rep', value)
```

Use gCore:

```lua
local rep = exports.gCore:GetMetadata(source, 'trucker:rep') or 0
exports.gCore:SetMetadata(source, 'trucker:rep', rep + 1)
```

Prefix resource-specific metadata keys:

```lua
trucker:rep
police:callsign
ems:certified
mechanic:lastRepair
```

## Permissions

QBCore resources often check permissions through framework helpers or ACE. gCore supports both group-based permissions and ACE.

```lua
if not exports.gCore:HasPermission(source, 'jobs.police.manage') then
    return
end
```

Server owners can grant ACE permissions in `server.cfg`, or assign gCore groups with:

```text
/gcore:setgroup [id] admin
```

## Licenses

QBCore jobs often use metadata or separate license tables. Use gCore licenses for durable records.

```lua
local player = exports.gCore:GetPlayer(source)

if not player then
    return
end

exports.gCore:AddLicense(player.character_id, 'weapon')

if exports.gCore:HasLicense(player.character_id, 'weapon') then
    -- allow weapon-related job action
end
```

## tLib UI Pattern

Use tLib on the client for job menus and prompts, then send validated actions to the server.

```lua
-- client.lua
RegisterCommand('jobmenu', function()
    -- Open tLib menu/prompt here.
    TriggerServerEvent('mechanic:server:repairComplete')
end, false)
```

```lua
-- server.lua
RegisterNetEvent('mechanic:server:repairComplete', function()
    local source = source
    local job = exports.gCore:GetJob(source)

    if not job or job.name ~= 'mechanic' or not job.duty then
        return
    end

    exports.gCore:AddMoney(source, 'bank', 300, 'Mechanic repair')
end)
```

## Porting Checklist

- Replace `exports['qb-core']:GetCoreObject()` usage with direct `exports.gCore:*` calls.
- Replace `QBCore.Functions.GetPlayer(source)` with `exports.gCore:GetPlayer(source)`.
- Replace `Player.Functions.AddMoney/RemoveMoney/SetMoney` with gCore money exports.
- Replace `Player.PlayerData.job` reads with `exports.gCore:GetJob(source)`.
- Replace metadata writes with `GetMetadata` / `SetMetadata`.
- Use `HasPermission` for restricted actions.
- Use `AddLicense`, `RemoveLicense`, and `HasLicense` for durable certs/licenses.
- Keep tLib optional unless your job directly needs UI.

## Recommended Rule

Do not write directly into gCore database tables from a job resource. Use exports/events so gCore remains the source of truth while QBCore/Qbox-style resources stay compatible.
