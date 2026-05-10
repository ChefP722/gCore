# gCore

gCore is a lightweight modular FiveM core for ERS and civilian roleplay servers.

It owns player identity, character data, metadata, jobs-as-data, money, permissions, licenses, vehicles, callbacks, and QBCore/QBox-style compatibility bridges. It does not force phone, radio, inventory, UI, or menu systems.

The bridge layer exists so server owners can drag in QBCore/QBox-style resources and adapt them to gCore without making QBCore or QBox the source of truth.

## Optional Resources

- `gMenu` can provide a vMenu-style RP menu.
- `tLib` can provide menus, dialogs, notifications, and utility UI.
- Standalone job, dealership, clothing, inventory, phone, and radio resources can integrate through gCore exports/events.

## Docs

- [Security Hardening](docs/security.md)
- [Inventory And UI Provider Adapters](docs/adapters.md)
- [QBCore/QBox Compatibility Shims](docs/compatibility.md)
- [Qbox Job Resources With gCore](docs/integrations/qbox-job-integration.md)
- [QBCore Job Resources With gCore](docs/integrations/qbcore-job-integration.md)
