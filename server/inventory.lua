GCore = GCore or {}
GCore.Inventory = GCore.Inventory or {}

local Inventory = GCore.Inventory
local provider = ((GCore.Config and GCore.Config.Inventory and GCore.Config.Inventory.provider) or 'none')
local warnedMissing = false

local function getAdapter()
    local adapters = GCore.InventoryAdapters or {}
    return adapters[provider] or adapters.none
end

local function providerResource()
    if provider == 'ox_inventory' then
        return 'ox_inventory'
    end

    if provider == 'gStash' then
        return 'gStash'
    end

    return nil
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
        print(('[gCore] Inventory provider %s selected but resource/functionality is unavailable. Inventory calls will fail safely.'):format(resourceName))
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

function Inventory.GetProvider()
    return provider
end

function Inventory.AddItem(source, item, amount, metadata)
    if GCore.Security and not GCore.Security.CanMutate('Inventory.AddItem', source, true) then
        return false
    end

    return call('AddItem', false, source, item, amount, metadata)
end

function Inventory.RemoveItem(source, item, amount, metadata)
    if GCore.Security and not GCore.Security.CanMutate('Inventory.RemoveItem', source, true) then
        return false
    end

    return call('RemoveItem', false, source, item, amount, metadata)
end

function Inventory.HasItem(source, item, amount)
    return call('HasItem', false, source, item, amount)
end

function Inventory.GetItemCount(source, item)
    return call('GetItemCount', 0, source, item)
end

function Inventory.RegisterStash(id, label, slots, weight, owner)
    if GCore.Security and not GCore.Security.CanMutate('Inventory.RegisterStash') then
        return false
    end

    return call('RegisterStash', false, id, label, slots, weight, owner)
end

CreateThread(function()
    Wait(0)

    print(('[gCore] Inventory provider: %s'):format(provider))

    local uiProvider = (GCore.Config and GCore.Config.UI and GCore.Config.UI.provider) or 'none'
    print(('[gCore] UI provider: %s'):format(uiProvider))

    local resourceName = providerResource()

    if resourceName and GetResourceState(resourceName) ~= 'started' then
        print(('[gCore] Warning: inventory provider %s is selected, but resource %s is not started.'):format(provider, resourceName))
    end

    if uiProvider == 'tLib' and GetResourceState('tLib') ~= 'started' then
        print('[gCore] Warning: UI provider tLib is selected, but resource tLib is not started.')
    elseif uiProvider == 'ox_lib' and GetResourceState('ox_lib') ~= 'started' then
        print('[gCore] Warning: UI provider ox_lib is selected, but resource ox_lib is not started.')
    end
end)

exports('GetInventoryProvider', Inventory.GetProvider)
exports('AddItem', Inventory.AddItem)
exports('RemoveItem', Inventory.RemoveItem)
exports('HasItem', Inventory.HasItem)
exports('GetItemCount', Inventory.GetItemCount)
exports('RegisterStash', Inventory.RegisterStash)
