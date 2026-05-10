# gCore Security Hardening

gCore stays lightweight and modular, but mutation paths are guarded by one enforced security layer. Validation, logging, metadata schema checks, payload rejection, protected mutation exports, raw database restrictions, and event/callback cooldown checks are core behavior and are not configurable off-switches.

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

Metadata is allowlisted inside gCore. Unknown keys are rejected to avoid accidental unbounded player data. The default core schema includes:

```lua
hunger = { type = 'number', min = 0, max = 100 }
thirst = { type = 'number', min = 0, max = 100 }
stress = { type = 'number', min = 0, max = 100 }
```

Resource-specific metadata should be added deliberately in gCore code with a bounded schema, not by accepting arbitrary keys from config or client payloads.

## Events And Cooldowns

Client net events and callbacks validate source/player state and use per-player cooldown buckets. Appearance saves have a dedicated cooldown. Discord sync requests are cached and queued so repeated sync calls do not fan out into repeated Discord HTTP requests.

Cooldown durations are tuning values in `Config.Security.Cooldowns`; the validation and cooldown enforcement itself cannot be disabled from config.

Security rejections are logged with a `[gCore:Security]` prefix.

## Database Exports

Raw SQL helpers are internal to gCore. Other resources should use gCore wrapper exports instead of `Fetch`, `Execute`, or `Insert`.
