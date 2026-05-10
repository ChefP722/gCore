GCore = GCore or {}

GCore.Config = {
    -- auto: use QBox/QBCore when present, otherwise use gCore's standalone data.
    -- standalone: always use gCore's own cache and database.
    -- qbox/qbcore: force that framework bridge.
    Framework = 'auto',

    Money = {
        Accounts = {
            cash = true,
            bank = true,
            dirty = true
        },

        DefaultReason = 'gCore transaction'
    },

    Security = {
        enabled = true,
        logRejected = true,

        TrustedResources = {
            gCore = true,
            gMenu = true,
            gHud = true,
            gStash = true,
            gTarget = true,
            tLib = true,
            ERS = true,
            tRadio = true
        },

        Mutations = {
            requireTrustedResource = true
        },

        RateLimits = {
            defaultEvent = 1000,
            callback = 500,
            appearanceSave = 10000,
            discordSync = 30000
        },

        Payload = {
            maxStringLength = 256,
            maxTableKeys = 64,
            maxJsonLength = 8192
        }
    },

    Metadata = {
        MaxKeys = 64,
        MaxJsonLength = 4096,
        Allowed = {
            hunger = { type = 'number', min = 0, max = 100 },
            thirst = { type = 'number', min = 0, max = 100 },
            stress = { type = 'number', min = 0, max = 100 }
        }
    },

    Permissions = {
        DefaultGroup = 'user',
        AdminOverride = true,
        AdminOverrideGroups = {
            admin = true,
            superadmin = true,
            owner = true
        },

        Groups = {
            user = {
                inherits = nil,
                permissions = {}
            },

            mod = {
                inherits = 'user',
                permissions = {
                    ['gcore.players.view'] = true
                }
            },

            admin = {
                inherits = 'mod',
                permissions = {
                    ['gcore.*'] = true,
                    ['gcore.admin'] = true
                }
            },

            owner = {
                inherits = 'admin',
                permissions = {
                    ['*'] = true
                }
            }
        }
    },

    Jobs = {
        -- When false, non-unemployed jobs must be explicitly configured and granted.
        AllowUnconfigured = false,

        unemployed = {
            label = 'Unemployed',
            permissions = {}
        },

        police = {
            label = 'Police',
            eligibilityPermissions = {
                'jobs.police.use',
                'job.police'
            },
            permissions = {
                'police.menu',
                'radio.police',
                'ers.leo'
            },
            grades = {
                -- [0] = { permissions = { 'police.cadet' } },
                -- [4] = { permissions = { 'police.command' } }
            }
        }
    },

    Discord = {
        Enabled = false,
        BotToken = '',
        GuildId = '',
        RoleMap = {
            -- leo = {
            --     discordRoles = { 'ROLE_ID_HERE' },
            --     grants = {
            --         jobs = { 'police' }
            --     }
            -- }
        },
        SyncOnJoin = true,
        SyncOnDutyChange = true,
        CacheDuration = 300
    },

    Admin = {
        enabled = true,
        commandPrefix = 'gcore'
    },

    Status = {
        enabled = true,
        tickInterval = 60000,
        saveOnTick = false,

        Defaults = {
            hunger = 100,
            thirst = 100,
            stress = 0
        },

        Decay = {
            hunger = -1,
            thirst = -1,
            stress = 0
        },

        Damage = {
            enabled = true,
            interval = 10000,
            amount = 5,
            statuses = {
                hunger = true,
                thirst = true
            }
        },

        Min = 0,
        Max = 100
    },

    Interaction = {
        -- auto: use a supported target resource when one is started, otherwise use 3D text.
        -- target: require a supported target resource.
        -- text3d: always use 3D text/manual controls.
        mode = 'auto',

        TargetResources = {
            'gTarget',
            'ox_target',
            'qb-target'
        },

        fallback = 'text3d'
    },

    Inventory = {
        -- ox_inventory, gStash, custom, none
        provider = 'ox_inventory',

        -- Optional function table used only by the custom adapter.
        -- Supported keys: AddItem, RemoveItem, HasItem, GetItemCount, RegisterStash.
        custom = {}
    },

    UI = {
        -- tLib, ox_lib, custom, none
        provider = 'tLib',

        -- Optional function table used only by the custom adapter.
        -- Supported keys: Notify, ShowTextUI, HideTextUI, Progress, Input, ContextMenu.
        custom = {}
    },

    -- gCore owns appearance persistence so optional menu resources can save/load character data.
    CharacterCreation = {
        enabled = true,
        saveAppearance = true,
        maxComponents = 12,
        maxProps = 8,
        maxJsonLength = 8192
    }
}
