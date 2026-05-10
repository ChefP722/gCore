GCore = GCore or {}
GCore.Money = GCore.Money or {}

local Money = GCore.Money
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

function Money.Get(source, account)
    account = normalizeAccount(account)

    if not account then
        return nil
    end

    local player = getStandalonePlayer(source)

    return player and player[account] or nil
end

function Money.Set(source, account, amount, reason)
    if not GCore.Security.CanMutate('SetMoney', source, true) then
        return false
    end

    account = normalizeAccount(account)
    amount = tonumber(amount)

    if not account or not amount or amount < 0 then
        return false
    end

    amount = math.floor(amount)
    reason = reason or defaultReason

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
    if not GCore.Security.CanMutate('AddMoney', source, true) then
        return false
    end

    account = normalizeAccount(account)
    amount = normalizeAmount(amount)

    if not account or not amount then
        return false
    end

    reason = reason or defaultReason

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
    if not GCore.Security.CanMutate('RemoveMoney', source, true) then
        return false
    end

    account = normalizeAccount(account)
    amount = normalizeAmount(amount)

    if not account or not amount then
        return false
    end

    reason = reason or defaultReason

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
