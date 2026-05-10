GCore = GCore or {}

GCore.Config = {
    ---------------------------------------------------------------------------
    -- Core
    ---------------------------------------------------------------------------

    -- Framework compatibility mode:
    -- auto       = detect QBox/QBCore compatibility when their core resource is present.
    -- standalone = gCore only; no external framework compatibility lookup.
    -- qbox/qbcore = force compatibility mode for resources expecting that framework.
    Framework = 'auto',

    -- Set true when you want extra development logging from selected modules.
    Debug = false,

    ---------------------------------------------------------------------------
    -- Security Tuning
    ---------------------------------------------------------------------------

    -- Security itself is enforced in code. These are only safe tuning values:
    -- trusted resources may call protected mutation exports; cooldowns define
    -- how quickly players may repeat sensitive client-driven events.
    Security = {
        TrustedResources = {
            gCore = true,
            gMenu = true,
            gHud = true,
            gStash = true,
            gTarget = true,
            tLib = true,
            ERS = true,
            tRadio = true,
            gBridge_qbcore = true,
            gBridge_qbox = true,
            ['qb-core'] = true,
            qbx_core = true
        },

        Cooldowns = {
            defaultEvent = 1000,
            callback = 500,
            appearanceSave = 10000,
            discordSync = 30000
        }
    },

    ---------------------------------------------------------------------------
    -- Permissions
    ---------------------------------------------------------------------------

    -- Group permissions are intentionally small. ACE permissions and trusted
    -- resources can still be used for server-specific administration.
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

    ---------------------------------------------------------------------------
    -- Player Data
    ---------------------------------------------------------------------------

    -- Money accounts are the account names gCore will accept and persist/log.
    Money = {
        Accounts = {
            cash = true,
            bank = true,
            dirty = true
        },

        DefaultReason = 'gCore transaction'
    },

    -- Status values are stored in metadata and mirrored to state bags.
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

    -- gCore owns appearance persistence so optional menus/creators can save
    -- and load characters without owning the data model.
    CharacterCreation = {
        enabled = true,
        saveAppearance = true,
        maxComponents = 12,
        maxProps = 8,
        maxJsonLength = 8192
    },

    ---------------------------------------------------------------------------
    -- Jobs
    ---------------------------------------------------------------------------

    -- Jobs are data only. Job resources own gameplay loops, zones, payouts,
    -- menus, and duty flow; gCore stores job/grade/duty and checks eligibility.
    Jobs = {
        -- When false, non-unemployed jobs must be configured and granted.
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

    ---------------------------------------------------------------------------
    -- Optional Integrations
    ---------------------------------------------------------------------------

    -- Discord is optional. When enabled, role mappings can grant job
    -- eligibility; active powers still come from gCore job/permission checks.
    Discord = {
        Enabled = false,
        BotToken = '',
        GuildId = '',
        CacheDuration = 300,
        SyncOnJoin = true,
        SyncOnDutyChange = true,

        RoleMap = {
            -- leo = {
            --     discordRoles = { 'ROLE_ID_HERE' },
            --     grants = {
            --         jobs = { 'police' }
            --     }
            -- }
        }
    },

    -- Admin command namespace. Commands still require gCore/ACE permissions.
    Admin = {
        enabled = true,
        commandPrefix = 'gcore'
    },

    -- Interaction mode lets resources ask gCore whether target or 3D text
    -- should be used without hardcoding a target library.
    Interaction = {
        -- auto: use a supported target resource when one is started.
        -- target: prefer target, falling back only if configured below.
        -- text3d: always use manual 3D text style interactions.
        mode = 'auto',

        TargetResources = {
            'gTarget',
            'ox_target',
            'qb-target'
        },

        fallback = 'text3d'
    },

    ---------------------------------------------------------------------------
    -- Provider Adapters
    ---------------------------------------------------------------------------

    -- Inventory provider selected by gCore's internal wrapper API.
    -- Supported: ox_inventory, gStash, custom, none.
    Inventory = {
        provider = 'ox_inventory',

        -- custom adapter function keys:
        -- AddItem, RemoveItem, HasItem, GetItemCount, RegisterStash.
        custom = {}
    },

    -- UI provider selected by gCore's client wrapper API.
    -- Supported: tLib, ox_lib, custom, none.
    UI = {
        provider = 'tLib',

        -- custom adapter function keys:
        -- Notify, ShowTextUI, HideTextUI, Progress, Input, ContextMenu.
        custom = {}
    }
}
