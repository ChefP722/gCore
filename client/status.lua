GCore = GCore or {}

local Config = (GCore.Config and GCore.Config.Status and GCore.Config.Status.Damage) or {}

local function isEnabled()
    return Config.enabled == true
end

local function getDamageAmount()
    return math.max(0, math.floor(tonumber(Config.amount) or 0))
end

local function getInterval()
    return math.max(1000, math.floor(tonumber(Config.interval) or 10000))
end

local function hasEmptyNeed()
    local statuses = Config.statuses or {}
    local state = LocalPlayer.state

    for status, enabled in pairs(statuses) do
        if enabled == true and tonumber(state[('gcore_status_%s'):format(status)]) == 0 then
            return true
        end
    end

    return false
end

local function applyNeedDamage()
    if LocalPlayer.state.gcore_loaded ~= true or not hasEmptyNeed() then
        return
    end

    local ped = PlayerPedId()

    if not ped or ped == 0 or IsEntityDead(ped) then
        return
    end

    local damage = getDamageAmount()

    if damage <= 0 then
        return
    end

    local health = GetEntityHealth(ped)

    if health <= 0 then
        return
    end

    SetEntityHealth(ped, math.max(0, health - damage))
end

CreateThread(function()
    if not isEnabled() then
        return
    end

    while true do
        Wait(getInterval())
        applyNeedDamage()
    end
end)
