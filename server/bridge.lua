GCore = GCore or {}
GCore.Bridge = GCore.Bridge or {}

local Bridge = GCore.Bridge
local Config = GCore.Config or {}

local detectedFramework = nil
local qbCore = nil

local function isStarted(resourceName)
    return GetResourceState(resourceName) == 'started'
end

local function detectFramework()
    local configured = Config.Framework or 'auto'

    if configured ~= 'auto' then
        return configured
    end

    if isStarted('qbx_core') or isStarted('gBridge_qbox') then
        return 'qbox'
    end

    if isStarted('qb-core') or isStarted('gBridge_qbcore') then
        return 'qbcore'
    end

    return 'standalone'
end

local function getQBCore()
    if qbCore then
        return qbCore
    end

    if isStarted('qb-core') then
        local success, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)

        if success then
            qbCore = core
        end
    elseif isStarted('gBridge_qbcore') then
        local success, core = pcall(function()
            return exports.gBridge_qbcore:GetCoreObject()
        end)

        if success then
            qbCore = core
        end
    end

    return qbCore
end

function Bridge.GetFramework()
    if not detectedFramework then
        detectedFramework = detectFramework()
        print(('[gCore] Framework compatibility mode: %s'):format(detectedFramework))
    end

    return detectedFramework
end

function Bridge.IsStandalone()
    return Bridge.GetFramework() == 'standalone'
end

function Bridge.GetFrameworkPlayer(source)
    local framework = Bridge.GetFramework()

    if framework == 'qbox' and isStarted('qbx_core') then
        local success, player = pcall(function()
            return exports.qbx_core:GetPlayer(source)
        end)

        return success and player or nil
    elseif framework == 'qbox' and isStarted('gBridge_qbox') then
        local success, player = pcall(function()
            return exports.gBridge_qbox:GetPlayer(source)
        end)

        return success and player or nil
    end

    if framework == 'qbcore' then
        local core = getQBCore()

        if core and core.Functions then
            return core.Functions.GetPlayer(source)
        end
    end

    return nil
end

exports('GetFramework', Bridge.GetFramework)
exports('GetFrameworkPlayer', Bridge.GetFrameworkPlayer)
