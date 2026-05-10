# QBCore/QBox Compatibility Shims

gCore native mode remains the preferred API for new resources. The compatibility shims exist for practical drag-and-drop support when a server owner wants to run QBCore/QBox-style resources without making QBCore or QBox the source of truth.

All state changes from the shims translate back into gCore:

- player data: `exports.gCore:GetPlayer`
- jobs/duty: `exports.gCore:SetJob`, `exports.gCore:SetDuty`
- money: `exports.gCore:AddMoney`, `RemoveMoney`, `SetMoney`
- metadata: `exports.gCore:SetMetadata`
- inventory: `exports.gCore:AddItem`, `RemoveItem`
- notifications: `exports.gCore:Notify`

## Recommended Start Order

```cfg
ensure oxmysql
ensure tLib
ensure gCore
ensure gBridge_qbcore
ensure gBridge_qbox
ensure gMenu
```

If a legacy script hardcodes `exports['qb-core']` or `exports.qbx_core`, the bridge must be resolvable as that resource name. The bridge manifests include `provide 'qb-core'` and `provide 'qbx_core'` for dependency compatibility. If your artifact/resource setup does not route hardcoded exports through `provide`, run the shim folder under the legacy name (`qb-core` or `qbx_core`) and do not run the real framework alongside it.

## gCore Native Mode

Native resources should call gCore directly:

```lua
local player = exports.gCore:GetPlayer(source)
exports.gCore:AddMoney(source, 'bank', 250, 'Job payout')
exports.gCore:SetJob(source, 'mechanic', 1)
```

## QBCore Compatibility

The QBCore shim exposes a common `QBCore` object:

```lua
local QBCore = exports['qb-core']:GetCoreObject()
local Player = QBCore.Functions.GetPlayer(source)

Player.Functions.AddMoney('bank', 250, 'QBCore-style payout')
Player.Functions.SetJob('police', 1)
Player.Functions.SetMetaData('hunger', 90)
```

Supported common surface:

- `QBCore.Functions.GetPlayer`
- `QBCore.Functions.GetPlayerByCitizenId`
- `QBCore.Functions.GetPlayers`
- `QBCore.Functions.GetQBPlayers`
- `QBCore.Functions.GetIdentifier`
- `QBCore.Functions.CreateCallback`
- `QBCore.Functions.TriggerCallback`
- `QBCore.Functions.Notify`
- `QBCore.Shared.Items`
- `QBCore.Shared.Jobs`
- `QBCore.Shared.Vehicles`
- `QBCore.Commands.Add`

Common events:

- `QBCore:Server:GetObject`
- `QBCore:GetObject`
- `QBCore:Server:TriggerCallback`
- `QBCore:Client:OnPlayerLoaded`
- `QBCore:Client:OnJobUpdate`
- `QBCore:Client:SetDuty`
- `QBCore:ToggleDuty`
- `QBCore:Notify`

## QBox Compatibility

The QBox shim exposes common `qbx_core`-style exports:

```lua
local Player = exports.qbx_core:GetPlayer(source)
exports.qbx_core:AddMoney(source, 'bank', 250, 'QBox-style payout')
exports.qbx_core:SetJob(source, 'police', 1)
exports.qbx_core:SetMetadata(source, 'hunger', 90)
```

Supported common surface:

- `GetPlayer`
- `GetPlayerByCitizenId`
- `GetPlayers`
- `GetIdentifier`
- `AddMoney`
- `RemoveMoney`
- `SetMoney`
- `SetJob`
- `SetMetadata`

## Known Limitations

The shims do not recreate a second framework state. They translate common calls into gCore. That means:

- Unsupported deep internals from QBCore/QBox resources may still need a small adapter patch.
- Resources that directly query QBCore/QBox database tables need conversion.
- Metadata keys are protected by gCore's enforced schema, so arbitrary `SetMetaData` keys are rejected unless gCore deliberately supports them.
- Inventory/UI behavior depends on the configured gCore providers.
- Do not run the real `qb-core`/`qbx_core` as a second source of truth next to the shim.
