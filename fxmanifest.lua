fx_version 'cerulean'
game 'gta5'
lua54 'yes'

description 'gCore lightweight modular core'
version '0.1.0'

dependencies {
    'oxmysql'
}

shared_scripts {
    'shared/config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/startup.lua',
    'server/database.lua',
    'server/security.lua',
    'server/players.lua',
    'server/bridge.lua',
    'server/metadata.lua',
    'server/status.lua',
    'server/jobs.lua',
    'server/discord.lua',
    'server/permissions.lua',
    'server/money.lua',
    'server/adapters/inventory/ox_inventory.lua',
    'server/adapters/inventory/gStash.lua',
    'server/adapters/inventory/custom.lua',
    'server/adapters/inventory/none.lua',
    'server/inventory.lua',
    'server/vehicles.lua',
    'server/licenses.lua',
    'server/interaction.lua',
    'server/notify.lua',
    'server/callbacks.lua',
    'server/characters.lua',
    'server/admin.lua',
    'server/api.lua'
}

client_scripts {
    'client/callbacks.lua',
    'client/interaction.lua',
    'client/adapters/ui/tLib.lua',
    'client/adapters/ui/ox_lib.lua',
    'client/adapters/ui/custom.lua',
    'client/adapters/ui/none.lua',
    'client/ui.lua',
    'client/status.lua',
    'client/notify.lua'
}
