# gCore Provider Adapters

gCore exposes small provider-neutral APIs for inventory and UI. Optional resources stay optional: selecting a provider in config does not make it a hard `fxmanifest` dependency, and missing provider resources fail safely with startup warnings.

## Inventory

Configure the server-side provider in `shared/config.lua`:

```lua
Inventory = {
    provider = 'ox_inventory', -- ox_inventory, gStash, custom, none
    custom = {}
}
```

Use the wrapper exports from server scripts:

```lua
exports.gCore:AddItem(source, 'water', 1, { quality = 100 })
exports.gCore:RemoveItem(source, 'water', 1)

local hasWater = exports.gCore:HasItem(source, 'water', 1)
local count = exports.gCore:GetItemCount(source, 'water')

exports.gCore:RegisterStash('evidence_1', 'Evidence Locker', 50, 100000, true)
```

Adapter files live in `server/adapters/inventory/`. Each adapter registers itself in `GCore.InventoryAdapters` and implements:

```lua
IsAvailable()
AddItem(source, item, amount, metadata)
RemoveItem(source, item, amount, metadata)
HasItem(source, item, amount)
GetItemCount(source, item)
RegisterStash(id, label, slots, weight, owner)
```

For `custom`, provide functions in `Config.Inventory.custom` with the same names.

## UI

Configure the client-side provider in `shared/config.lua`:

```lua
UI = {
    provider = 'tLib', -- tLib, ox_lib, custom, none
    custom = {}
}
```

Use the wrapper exports from client scripts:

```lua
exports.gCore:Notify({
    title = 'gCore',
    description = 'Saved.',
    type = 'success',
    duration = 4000
})

exports.gCore:ShowTextUI({ text = '[E] Open' })
exports.gCore:HideTextUI()
exports.gCore:Progress({ label = 'Working...', duration = 3000 })
exports.gCore:Input({ title = 'Name', fields = {} })
exports.gCore:ContextMenu({ id = 'example', title = 'Example', options = {} })
```

Adapter files live in `client/adapters/ui/`. Each adapter registers itself in `GCore.UIAdapters` and implements:

```lua
IsAvailable()
Notify(data)
ShowTextUI(data)
HideTextUI()
Progress(data)
Input(data)
ContextMenu(data)
```

The `none` provider skips non-critical UI and returns `false`. The `custom` provider calls functions from `Config.UI.custom` with matching names.

Future providers such as `qs-inventory`, `qb-inventory`, or custom menu systems should be added as new adapter files and then selected from config.
