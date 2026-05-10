GCore = GCore or {}
GCore.Players = GCore.Players or {}

local Database = GCore.Database
local PlayerCache = {}

GCore.PlayerCache = PlayerCache

local DEFAULT_CHARACTER = {
    cash = 0,
    bank = 0,
    dirty = 0,
    job = 'unemployed',
    job_grade = 0,
    duty = false,
    metadata = {}
}

local defaultGroup = (GCore.Config and GCore.Config.Permissions and GCore.Config.Permissions.DefaultGroup) or 'user'
local statusDefaults = (GCore.Config and GCore.Config.Status and GCore.Config.Status.Defaults) or {}
local adminGroups = {
    admin = true,
    owner = true
}

local function decodeJson(value, fallback)
    if type(value) ~= 'string' or value == '' then
        return fallback
    end

    local success, decoded = pcall(json.decode, value)

    if not success or type(decoded) ~= 'table' then
        return fallback
    end

    return decoded
end

local function applyDefaultMetadata(metadata)
    metadata = metadata or {}

    for key, value in pairs(statusDefaults) do
        if metadata[key] == nil then
            metadata[key] = value
        end
    end

    return metadata
end

local function getIdentifier(source, identifierType)
    local prefix = ('%s:'):format(identifierType)

    for _, identifier in ipairs(GetPlayerIdentifiers(source)) do
        if identifier:sub(1, #prefix) == prefix then
            return identifier
        end
    end

    return nil
end

local function isAdminGroup(group)
    return adminGroups[tostring(group or ''):lower()] == true
end

local function getCharacterName(source, user)
    return (user and user.display_name)
        or (user and user.name)
        or GetPlayerName(source)
        or 'Default Character'
end

local function fetchUser(license)
    local result = Database.Fetch('SELECT * FROM gcore_users WHERE license = ? LIMIT 1', {
        license
    })

    return result and result[1] or nil
end

local function createUser(source, identifiers)
    local name = GetPlayerName(source) or 'Unknown'

    local userId = Database.Insert([[
        INSERT INTO gcore_users (license, discord, steam, fivem, name, display_name, admin, `group`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        identifiers.license,
        identifiers.discord,
        identifiers.steam,
        identifiers.fivem,
        name,
        name,
        isAdminGroup(defaultGroup) and 1 or 0,
        defaultGroup
    })

    return {
        id = userId,
        license = identifiers.license,
        discord = identifiers.discord,
        steam = identifiers.steam,
        fivem = identifiers.fivem,
        name = name,
        display_name = name,
        admin = isAdminGroup(defaultGroup) and 1 or 0,
        group = defaultGroup
    }
end

local function fetchCharacter(userId)
    local result = Database.Fetch('SELECT * FROM gcore_characters WHERE user_id = ? LIMIT 1', {
        userId
    })

    return result and result[1] or nil
end

local function fetchPermissions(characterId)
    local permissions = {}

    if not characterId then
        return permissions
    end

    local rows = Database.Fetch('SELECT permission FROM gcore_permissions WHERE character_id = ?', {
        characterId
    }) or {}

    for _, row in ipairs(rows) do
        if row.permission then
            permissions[row.permission] = true
        end
    end

    return permissions
end

local function createDefaultCharacter(source, user)
    local characterName = getCharacterName(source, user)
    local admin = isAdminGroup(user.group) and 1 or 0

    local characterId = Database.Insert([[
        INSERT INTO gcore_characters
            (user_id, license, discord, steam, player_name, character_name, admin, cash, bank, dirty, job, job_grade, duty, metadata)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        user.id,
        user.license,
        user.discord,
        user.steam,
        user.name,
        characterName,
        admin,
        DEFAULT_CHARACTER.cash,
        DEFAULT_CHARACTER.bank,
        DEFAULT_CHARACTER.dirty,
        DEFAULT_CHARACTER.job,
        DEFAULT_CHARACTER.job_grade,
        DEFAULT_CHARACTER.duty and 1 or 0,
        json.encode(DEFAULT_CHARACTER.metadata)
    })

    return {
        id = characterId,
        user_id = user.id,
        license = user.license,
        discord = user.discord,
        steam = user.steam,
        player_name = user.name,
        character_name = characterName,
        admin = admin,
        cash = DEFAULT_CHARACTER.cash,
        bank = DEFAULT_CHARACTER.bank,
        dirty = DEFAULT_CHARACTER.dirty,
        job = DEFAULT_CHARACTER.job,
        job_grade = DEFAULT_CHARACTER.job_grade,
        duty = DEFAULT_CHARACTER.duty,
        metadata = json.encode(DEFAULT_CHARACTER.metadata)
    }
end

local function applyStatebags(source, player)
    local state = Player(source).state

    state:set('gcore_loaded', true, true)
    state:set('gcore_user_id', player.user_id, true)
    state:set('gcore_character_id', player.character_id, true)
    state:set('gcore_group', player.group, true)
    state:set('gcore_job', player.job, true)
    state:set('gcore_job_grade', player.job_grade, true)
    state:set('gcore_duty', player.duty, true)

    for key in pairs(statusDefaults) do
        state:set(('gcore_status_%s'):format(key), player.metadata and player.metadata[key], true)
    end
end

local function buildPlayerData(source, user, character)
    -- Keep only the core values other resources need without forcing extra systems.
    return {
        source = source,
        user_id = user.id,
        character_id = character.id,
        license = user.license,
        discord = user.discord,
        steam = user.steam,
        fivem = user.fivem,
        name = user.name or GetPlayerName(source) or 'Unknown',
        display_name = user.display_name,
        character_name = character.character_name or getCharacterName(source, user),
        admin = character.admin == true or character.admin == 1 or isAdminGroup(user.group),
        group = user.group or defaultGroup,
        cash = tonumber(character.cash) or DEFAULT_CHARACTER.cash,
        bank = tonumber(character.bank) or DEFAULT_CHARACTER.bank,
        dirty = tonumber(character.dirty) or DEFAULT_CHARACTER.dirty,
        job = character.job or DEFAULT_CHARACTER.job,
        job_grade = tonumber(character.job_grade) or DEFAULT_CHARACTER.job_grade,
        duty = character.duty == true or character.duty == 1,
        metadata = applyDefaultMetadata(decodeJson(character.metadata, {})),
        permissions = fetchPermissions(character.id),
        appearance = character.appearance
    }
end

local function syncReadableIdentity(source, user, character)
    local playerName = GetPlayerName(source) or user.name or 'Unknown'
    local characterName = character.character_name or getCharacterName(source, user)
    local admin = isAdminGroup(user.group) and 1 or 0

    Database.Execute([[
        UPDATE gcore_users
        SET discord = ?, steam = ?, fivem = ?, name = ?, display_name = COALESCE(display_name, ?), admin = ?
        WHERE id = ?
    ]], {
        user.discord,
        user.steam,
        user.fivem,
        playerName,
        playerName,
        admin,
        user.id
    })

    Database.Execute([[
        UPDATE gcore_characters
        SET license = ?, discord = ?, steam = ?, player_name = ?, character_name = ?, admin = ?
        WHERE id = ?
    ]], {
        user.license,
        user.discord,
        user.steam,
        playerName,
        characterName,
        admin,
        character.id
    })

    user.name = playerName
    user.display_name = user.display_name or playerName
    user.admin = admin
    character.license = user.license
    character.discord = user.discord
    character.steam = user.steam
    character.player_name = playerName
    character.character_name = characterName
    character.admin = admin
end

local function savePlayer(source)
    local player = PlayerCache[source]

    if not player or not player.character_id then
        return false
    end

    -- Persist only stored character values. Job behavior is intentionally handled elsewhere later.
    Database.Execute([[
        UPDATE gcore_characters
        SET player_name = ?, character_name = ?, admin = ?, cash = ?, bank = ?, dirty = ?, job = ?, job_grade = ?, duty = ?, metadata = ?
        WHERE id = ?
    ]], {
        player.name,
        player.character_name,
        player.admin and 1 or 0,
        player.cash,
        player.bank,
        player.dirty,
        player.job,
        player.job_grade,
        player.duty and 1 or 0,
        json.encode(player.metadata or {}),
        player.character_id
    })

    return true
end

local function loadPlayer(source, playerName)
    local identifiers = {
        license = getIdentifier(source, 'license'),
        discord = getIdentifier(source, 'discord'),
        steam = getIdentifier(source, 'steam'),
        fivem = getIdentifier(source, 'fivem')
    }

    if not identifiers.license then
        return nil, 'Missing Rockstar license identifier.'
    end

    local user = fetchUser(identifiers.license)

    if not user then
        user = createUser(source, identifiers)
    else
        user.discord = identifiers.discord
        user.steam = identifiers.steam
        user.fivem = identifiers.fivem
    end

    local character = fetchCharacter(user.id)

    if not character then
        character = createDefaultCharacter(source, user)
    end

    syncReadableIdentity(source, user, character)

    local player = buildPlayerData(source, user, character)
    player.name = playerName or player.name

    PlayerCache[source] = player
    applyStatebags(source, player)
    TriggerEvent('gCore:server:playerLoaded', source, player)

    return player
end

local function waitForSchemaReady(timeoutMs)
    local expiresAt = GetGameTimer() + (tonumber(timeoutMs) or 30000)

    while not (GCore.Database and GCore.Database.IsSchemaReady and GCore.Database.IsSchemaReady()) do
        if GetGameTimer() >= expiresAt then
            return false
        end

        Wait(250)
    end

    return true
end

AddEventHandler('playerConnecting', function(playerName, setKickReason, deferrals)
    local source = source

    deferrals.defer()
    Wait(0)
    deferrals.update('Loading gCore player data...')

    if not waitForSchemaReady(30000) then
        deferrals.done('gCore database schema is not ready yet. Please try again shortly.')
        return
    end

    local success, player, errorMessage = pcall(loadPlayer, source, playerName)

    if not success then
        print(('[gCore] Failed to load player %s: %s'):format(source, player))
        deferrals.done('Failed to load gCore player data. Check the server console.')
        return
    end

    if not player then
        deferrals.done(errorMessage or 'Failed to load gCore player data.')
        return
    end

    deferrals.done()
end)

AddEventHandler('playerDropped', function()
    local source = source

    savePlayer(source)
    TriggerEvent('gCore:server:playerDropped', source, PlayerCache[source])
    PlayerCache[source] = nil
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    local saved = GCore.Players.SaveAll()
    print(('[gCore] Saved %s cached players before resource stop.'):format(saved))
end)

local function canLoadActivePlayer(source)
    return source
        and GetPlayerName(source) ~= nil
        and GCore.Database
        and GCore.Database.IsSchemaReady
        and GCore.Database.IsSchemaReady() == true
end

function GCore.Players.LoadPlayer(source, playerName)
    source = tonumber(source)

    if not canLoadActivePlayer(source) then
        return nil
    end

    if PlayerCache[source] then
        return PlayerCache[source]
    end

    local success, player = pcall(loadPlayer, source, playerName or GetPlayerName(source))

    if not success then
        print(('[gCore] Failed to load active player %s: %s'):format(source, player))
        return nil
    end

    return player
end

function GCore.Players.GetPlayer(source)
    source = tonumber(source)

    if not source then
        return nil
    end

    return PlayerCache[source] or GCore.Players.LoadPlayer(source)
end

function GCore.Players.GetPlayerByIdentifier(identifier)
    if type(identifier) ~= 'string' or identifier == '' then
        return nil
    end

    for _, player in pairs(PlayerCache) do
        if player.license == identifier
            or player.discord == identifier
            or player.steam == identifier
            or player.fivem == identifier
            or tostring(player.user_id) == identifier
            or tostring(player.character_id) == identifier then
            return player
        end
    end

    return nil
end

function GCore.Players.SavePlayer(source)
    if GCore.Security and not GCore.Security.CanMutate('SavePlayer', source, true) then
        return false
    end

    return savePlayer(source)
end

function GCore.Players.SaveAll()
    if GCore.Security and not GCore.Security.CanMutate('SaveAllPlayers') then
        return 0
    end

    local saved = 0

    for source in pairs(PlayerCache) do
        if savePlayer(source) then
            saved = saved + 1
        end
    end

    return saved
end

function GCore.Players.GetIdentifier(source, identifierType)
    return getIdentifier(source, identifierType)
end

CreateThread(function()
    while not (GCore.Database and GCore.Database.IsSchemaReady and GCore.Database.IsSchemaReady()) do
        Wait(250)
    end

    Wait(500)

    local loaded = 0

    for _, playerId in ipairs(GetPlayers()) do
        local source = tonumber(playerId)

        if source and not PlayerCache[source] and GCore.Players.LoadPlayer(source) then
            loaded = loaded + 1
        end
    end

    if loaded > 0 then
        print(('[gCore] Loaded %s active players after resource start.'):format(loaded))
    end
end)

exports('GetPlayer', GCore.Players.GetPlayer)
exports('GetPlayerByIdentifier', GCore.Players.GetPlayerByIdentifier)
exports('LoadPlayer', GCore.Players.LoadPlayer)
exports('SavePlayer', GCore.Players.SavePlayer)
exports('SaveAllPlayers', GCore.Players.SaveAll)
exports('GetIdentifier', GCore.Players.GetIdentifier)
