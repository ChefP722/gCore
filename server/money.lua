GCore = GCore or {}
GCore.Money = GCore.Money or {}

local Money = GCore.Money
local Bridge = GCore.Bridge
local Config = GCore.Config or {}

local validAccounts = (Config.Money and Config.Money.Accounts) or {
    cash = true,
    bank = true
}

local defaultReason = (Config.Money and Config.Money.DefaultReason) or 'gCore transaction'

local function normalizeAccount(account)
    account = tostring(account or 'cash'):lower()

    if not validAccounts[account] then
        return nil
    end

    return account
end

local function normalizeAmount(amount)
    amount = tonumber(amount)

    if not amount or amount <= 0 then
        return nil
    end

    return math.floor(amount)
end

local function getStandalonePlayer(source)
    return GCore.Players and GCore.Players.GetPlayer(source) or nil
end

local function logTransaction(source, account, action, amount, balance, reason)
    local player = getStandalonePlayer(source)

    if not player or not player.character_id or not GCore.Database then
        TriggerEvent('gCore:server:moneyTransaction', source, account, action, amount, balance, reason)
        TriggerEvent('gCore:MoneyUpdated', source, account, balance, action, amount, reason)
        return
    end

    GCore.Database.Insert([[
        INSERT INTO gcore_money_transactions (character_id, account, action, amount, balance, reason)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        player.character_id,
        account,
        action,
        amount,
        balance,
        reason
    })

    TriggerEvent('gCore:server:moneyTransaction', source, account, action, amount, balance, reason)
    TriggerEvent('gCore:MoneyUpdated', source, account, balance, action, amount, reason)
end

local function saveStandalonePlayer(source)
    if GCore.Players and GCore.Players.SavePlayer then
        GCore.Players.SavePlayer(source)
    end
end

local function getQBoxMoney(player, account)
    if player and player.PlayerData and player.PlayerData.money then
        return tonumber(player.PlayerData.money[account]) or 0
    end

    return 0
end

local function callQBoxMoneyExport(method, source, account, amount, reason)
    if GetResourceState('qbx_core') ~= 'started' then
        return false
    end

    local success, result = pcall(function()
        if method == 'AddMoney' then
            return exports.qbx_core:AddMoney(source, account, amount, reason)
        end

        if method == 'RemoveMoney' then
            return exports.qbx_core:RemoveMoney(source, account, amount, reason)
        end

        return false
    end)

    return success and result ~= false
end

local function getQBCoreMoney(player, account)
    if player and player.Functions and player.Functions.GetMoney then
        return tonumber(player.Functions.GetMoney(account)) or 0
    end

    if player and player.PlayerData and player.PlayerData.money then
        return tonumber(player.PlayerData.money[account]) or 0
    end

    return 0
end

function Money.Get(source, account)
    account = normalizeAccount(account)

    if not account then
        return nil
    end

    local framework = Bridge.GetFramework()

    if framework == 'qbox' then
        return getQBoxMoney(Bridge.GetFrameworkPlayer(source), account)
    end

    if framework == 'qbcore' then
        return getQBCoreMoney(Bridge.GetFrameworkPlayer(source), account)
    end

    local player = getStandalonePlayer(source)

    return player and player[account] or nil
end

function Money.Set(source, account, amount, reason)
    if GCore.Security and not GCore.Security.CanMutate('SetMoney', source, true) then
        return false
    end

    account = normalizeAccount(account)
    amount = tonumber(amount)

    if not account or not amount or amount < 0 then
        return false
    end

    amount = math.floor(amount)
    reason = reason or defaultReason

    local framework = Bridge.GetFramework()

    if framework == 'qbox' then
        local current = Money.Get(source, account) or 0
        local delta = amount - current

        if delta > 0 then
            local success = callQBoxMoneyExport('AddMoney', source, account, delta, reason)

            if success then
                logTransaction(source, account, 'set', amount, amount, reason)
            end

            return success
        elseif delta < 0 then
            local success = callQBoxMoneyExport('RemoveMoney', source, account, math.abs(delta), reason)

            if success then
                logTransaction(source, account, 'set', amount, amount, reason)
            end

            return success
        end

        return true
    end

    if framework == 'qbcore' then
        local player = Bridge.GetFrameworkPlayer(source)

        if player and player.Functions and player.Functions.SetMoney then
            local success = player.Functions.SetMoney(account, amount, reason) ~= false

            if success then
                logTransaction(source, account, 'set', amount, amount, reason)
            end

            return success
        end

        return false
    end

    local player = getStandalonePlayer(source)

    if not player then
        return false
    end

    player[account] = amount
    saveStandalonePlayer(source)
    logTransaction(source, account, 'set', amount, amount, reason)

    return true
end

function Money.Add(source, account, amount, reason)
    if GCore.Security and not GCore.Security.CanMutate('AddMoney', source, true) then
        return false
    end

    account = normalizeAccount(account)
    amount = normalizeAmount(amount)

    if not account or not amount then
        return false
    end

    reason = reason or defaultReason

    local framework = Bridge.GetFramework()

    if framework == 'qbox' then
        local success = callQBoxMoneyExport('AddMoney', source, account, amount, reason)

        if success then
            logTransaction(source, account, 'add', amount, Money.Get(source, account), reason)
        end

        return success
    end

    if framework == 'qbcore' then
        local player = Bridge.GetFrameworkPlayer(source)

        if player and player.Functions and player.Functions.AddMoney then
            local success = player.Functions.AddMoney(account, amount, reason) ~= false

            if success then
                logTransaction(source, account, 'add', amount, Money.Get(source, account), reason)
            end

            return success
        end

        return false
    end

    local player = getStandalonePlayer(source)

    if not player then
        return false
    end

    player[account] = (tonumber(player[account]) or 0) + amount
    saveStandalonePlayer(source)
    logTransaction(source, account, 'add', amount, player[account], reason)

    return true
end

function Money.Remove(source, account, amount, reason)
    if GCore.Security and not GCore.Security.CanMutate('RemoveMoney', source, true) then
        return false
    end

    account = normalizeAccount(account)
    amount = normalizeAmount(amount)

    if not account or not amount then
        return false
    end

    reason = reason or defaultReason

    local framework = Bridge.GetFramework()

    if framework == 'qbox' then
        local success = callQBoxMoneyExport('RemoveMoney', source, account, amount, reason)

        if success then
            logTransaction(source, account, 'remove', amount, Money.Get(source, account), reason)
        end

        return success
    end

    if framework == 'qbcore' then
        local player = Bridge.GetFrameworkPlayer(source)

        if player and player.Functions and player.Functions.RemoveMoney then
            local success = player.Functions.RemoveMoney(account, amount, reason) ~= false

            if success then
                logTransaction(source, account, 'remove', amount, Money.Get(source, account), reason)
            end

            return success
        end

        return false
    end

    local player = getStandalonePlayer(source)

    if not player then
        return false
    end

    local current = tonumber(player[account]) or 0

    if current < amount then
        return false
    end

    player[account] = current - amount
    saveStandalonePlayer(source)
    logTransaction(source, account, 'remove', amount, player[account], reason)

    return true
end

exports('GetMoney', Money.Get)
exports('SetMoney', Money.Set)
exports('AddMoney', Money.Add)
exports('RemoveMoney', Money.Remove)
