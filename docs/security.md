# gCore Security Hardening

gCore stays lightweight and modular, but mutation paths are now guarded by one shared security layer.

## Trusted Mutation Resources

Sensitive mutation exports check `Config.Security.TrustedResources` when called from another resource. Reads stay public; writes such as money, jobs, permissions, metadata, licenses, vehicles, inventory mutations, player saves, and appearance saves require a trusted resource.

```lua
Security = {
    TrustedResources = {
        gMenu = true,
        gStash = true,
        ERS = true,
        tRadio = true,
        my_job_resource = true
    }
}
```

Add your own job or integration resources here when they need to call mutation exports such as:

```lua
exports.gCore:AddMoney(source, 'bank', 250, 'Job payout')
exports.gCore:SetJob(source, 'police', 1)
exports.gCore:SetMetadata(source, 'hunger', 90)
exports.gCore:SaveAppearance(source, appearance)
```

Server console/internal gCore calls continue to work without adding a resource entry.

## Metadata Schema

Metadata is allowlisted by `Config.Metadata.Allowed`. Unknown keys are rejected to avoid accidental unbounded player data.

```lua
Metadata = {
    Allowed = {
        hunger = { type = 'number', min = 0, max = 100 },
        ['trucker:rep'] = { type = 'number', min = 0, max = 100000 },
        ['police:callsign'] = { type = 'string', maxLength = 16 }
    }
}
```

For resource-specific data, prefix keys with the resource or system name.

## Events And Cooldowns

Client net events and callbacks validate source/player state and use per-player cooldown buckets. Appearance saves have a dedicated cooldown. Discord sync requests are cached and queued so repeated sync calls do not fan out into repeated Discord HTTP requests.

Security rejections are logged with a `[gCore:Security]` prefix.

## Database Exports

Raw SQL helpers are internal to gCore. Other resources should use gCore wrapper exports instead of `Fetch`, `Execute`, or `Insert`.
