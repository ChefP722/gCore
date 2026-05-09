GCore = GCore or {}
GCore.UI = GCore.UI or {}

local UI = GCore.UI
local provider = ((GCore.Config and GCore.Config.UI and GCore.Config.UI.provider) or 'none')
local warnedMissing = false

local function providerResource()
    if provider == 'tLib' then
        return 'tLib'
    end

    if provider == 'ox_lib' then
        return 'ox_lib'
    end

    return nil
end

local function getAdapter()
    local adapters = GCore.UIAdapters or {}
    return adapters[provider] or adapters.none
end

local function ensureAvailable()
    local adapter = getAdapter()

    if not adapter then
        return nil
    end

    if adapter.IsAvailable and adapter.IsAvailable() then
        return adapter
    end

    if not warnedMissing then
        local resourceName = providerResource() or provider
        print(('[gCore] UI provider %s selected but resource/functionality is unavailable. UI calls will fail safely.'):format(resourceName))
        warnedMissing = true
    end

    return nil
end

local function call(name, fallback, ...)
    local adapter = ensureAvailable()

    if not adapter or type(adapter[name]) ~= 'function' then
        return fallback
    end

    return adapter[name](...)
end

function UI.GetProvider()
    return provider
end

function UI.Notify(data)
    return call('Notify', false, data)
end

function UI.ShowTextUI(data)
    return call('ShowTextUI', false, data)
end

function UI.HideTextUI()
    return call('HideTextUI', false)
end

function UI.Progress(data)
    return call('Progress', false, data)
end

function UI.Input(data)
    return call('Input', false, data)
end

function UI.ContextMenu(data)
    return call('ContextMenu', false, data)
end

CreateThread(function()
    Wait(0)

    print(('[gCore] UI provider: %s'):format(provider))

    local resourceName = providerResource()

    if resourceName and GetResourceState(resourceName) ~= 'started' then
        print(('[gCore] Warning: UI provider %s is selected, but resource %s is not started.'):format(provider, resourceName))
    end
end)

exports('GetUIProvider', UI.GetProvider)
exports('Notify', UI.Notify)
exports('SendNotify', UI.Notify)
exports('ShowTextUI', UI.ShowTextUI)
exports('HideTextUI', UI.HideTextUI)
exports('Progress', UI.Progress)
exports('Input', UI.Input)
exports('ContextMenu', UI.ContextMenu)
