GCore = GCore or {}
GCore.Database = GCore.Database or {}

local Database = GCore.Database

local schemaReady = false

-- Runs a SELECT query and returns all matching rows.
function Database.Fetch(query, params)
    return MySQL.query.await(query, params or {})
end

-- Runs an UPDATE/DELETE query and returns the number of affected rows.
function Database.Execute(query, params)
    return MySQL.update.await(query, params or {})
end

-- Runs an INSERT query and returns the inserted row id when oxmysql provides one.
function Database.Insert(query, params)
    return MySQL.insert.await(query, params or {})
end

function Database.IsSchemaReady()
    return schemaReady
end

local function initializeSchema()
    -- Minimal user identity table. Extra systems can extend this later without being required.
    Database.Execute([[
        CREATE TABLE IF NOT EXISTS gcore_users (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            license VARCHAR(64) NOT NULL,
            discord VARCHAR(64) NULL,
            steam VARCHAR(64) NULL,
            fivem VARCHAR(64) NULL,
            name VARCHAR(64) NOT NULL,
            display_name VARCHAR(64) NULL,
            admin TINYINT(1) NOT NULL DEFAULT 0,
            `group` VARCHAR(50) NOT NULL DEFAULT 'user',
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            UNIQUE KEY uq_gcore_users_license (license)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    -- Default character storage only. No jobs, inventory, phone, radio, or UI behavior lives here.
    Database.Execute([[
        CREATE TABLE IF NOT EXISTS gcore_characters (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            user_id INT UNSIGNED NOT NULL,
            license VARCHAR(64) NULL,
            discord VARCHAR(64) NULL,
            steam VARCHAR(64) NULL,
            player_name VARCHAR(64) NULL,
            character_name VARCHAR(100) NOT NULL DEFAULT 'Default Character',
            admin TINYINT(1) NOT NULL DEFAULT 0,
            cash INT UNSIGNED NOT NULL DEFAULT 0,
            bank INT UNSIGNED NOT NULL DEFAULT 0,
            dirty INT UNSIGNED NOT NULL DEFAULT 0,
            job VARCHAR(50) NOT NULL DEFAULT 'unemployed',
            job_grade INT UNSIGNED NOT NULL DEFAULT 0,
            duty TINYINT(1) NOT NULL DEFAULT 0,
            metadata LONGTEXT NULL,
            appearance LONGTEXT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            KEY idx_gcore_characters_user_id (user_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    Database.Execute([[
        ALTER TABLE gcore_users
        ADD COLUMN IF NOT EXISTS steam VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_users
        ADD COLUMN IF NOT EXISTS fivem VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_users
        ADD COLUMN IF NOT EXISTS display_name VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_users
        ADD COLUMN IF NOT EXISTS admin TINYINT(1) NOT NULL DEFAULT 0
    ]])

    Database.Execute([[
        ALTER TABLE gcore_users
        ADD COLUMN IF NOT EXISTS `group` VARCHAR(50) NOT NULL DEFAULT 'user'
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS license VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS discord VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS steam VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS player_name VARCHAR(64) NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS character_name VARCHAR(100) NOT NULL DEFAULT 'Default Character'
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS admin TINYINT(1) NOT NULL DEFAULT 0
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS dirty INT UNSIGNED NOT NULL DEFAULT 0
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS metadata LONGTEXT NULL
    ]])

    Database.Execute([[
        ALTER TABLE gcore_characters
        ADD COLUMN IF NOT EXISTS appearance LONGTEXT NULL
    ]])

    Database.Execute([[
        CREATE TABLE IF NOT EXISTS gcore_money_transactions (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            character_id INT UNSIGNED NULL,
            account VARCHAR(32) NOT NULL,
            action VARCHAR(16) NOT NULL,
            amount INT UNSIGNED NOT NULL,
            balance INT UNSIGNED NULL,
            reason VARCHAR(255) NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            KEY idx_gcore_money_transactions_character_id (character_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    Database.Execute([[
        CREATE TABLE IF NOT EXISTS gcore_vehicles (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            character_id INT UNSIGNED NOT NULL,
            plate VARCHAR(16) NOT NULL,
            model VARCHAR(64) NOT NULL,
            garage VARCHAR(64) NULL,
            state VARCHAR(32) NOT NULL DEFAULT 'stored',
            props LONGTEXT NULL,
            metadata LONGTEXT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            UNIQUE KEY uq_gcore_vehicles_plate (plate),
            KEY idx_gcore_vehicles_character_id (character_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    Database.Execute([[
        CREATE TABLE IF NOT EXISTS gcore_licenses (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            character_id INT UNSIGNED NOT NULL,
            type VARCHAR(64) NOT NULL,
            data LONGTEXT NULL,
            issued_by INT UNSIGNED NULL,
            issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            expires_at TIMESTAMP NULL,
            PRIMARY KEY (id),
            UNIQUE KEY uq_gcore_licenses_character_type (character_id, type),
            KEY idx_gcore_licenses_character_id (character_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    Database.Execute([[
        CREATE TABLE IF NOT EXISTS gcore_permissions (
            id INT UNSIGNED NOT NULL AUTO_INCREMENT,
            character_id INT UNSIGNED NOT NULL,
            permission VARCHAR(100) NOT NULL,
            granted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            UNIQUE KEY uq_gcore_permissions_character_permission (character_id, permission),
            KEY idx_gcore_permissions_character_id (character_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])

    Database.Execute([[DROP VIEW IF EXISTS gcore_player_directory]])

    Database.Execute([[
        CREATE VIEW gcore_player_directory AS
        SELECT
            c.id AS character_id,
            u.id AS user_id,
            u.license,
            u.discord,
            u.steam,
            u.fivem,
            u.name AS server_name,
            c.character_name,
            CASE WHEN u.admin = 1 OR c.admin = 1 THEN 'yes' ELSE 'no' END AS admin,
            u.`group`,
            c.job,
            c.job_grade,
            c.duty,
            c.cash,
            c.bank,
            c.dirty,
            c.created_at,
            c.updated_at
        FROM gcore_characters c
        INNER JOIN gcore_users u ON u.id = c.user_id
    ]])

    schemaReady = true
    print('[gCore] Database schema ready.')
end

MySQL.ready(function()
    local success, errorMessage = pcall(initializeSchema)

    if not success then
        print(('[gCore] Database schema setup failed: %s'):format(errorMessage))
    end
end)

exports('Fetch', Database.Fetch)
exports('Execute', Database.Execute)
exports('Insert', Database.Insert)
