GCore = GCore or {}
GCore.InventoryAdapters = GCore.InventoryAdapters or {}

local adapter = {}

local function available()
    return GetResourceState('ox_inventory') == 'started'
end

local function callExport(name, ...)
    if not available() then
        return false
    end

    local success, result = pcall(function(...)
        return exports.ox_inventory[name](...)
    end, ...)

    if not success then
        print(('[gCore] ox_inventory %s failed: %s'):format(name, result))
        return false
    end

    return result
end

function adapter.IsAvailable()
    return available()
end

function adapter.AddItem(source, item, amount, metadata)
    return callExport('AddItem', source, item, amount, metadata) ~= false
end

function adapter.RemoveItem(source, item, amount, metadata)
    return callExport('RemoveItem', source, item, amount, metadata) ~= false
end

function adapter.GetItemCount(source, item)
    return tonumber(callExport('GetItemCount', source, item)) or 0
end

function adapter.HasItem(source, item, amount)
    return adapter.GetItemCount(source, item) >= (tonumber(amount) or 1)
end

function adapter.RegisterStash(id, label, slots, weight, owner)
    return callExport('RegisterStash', id, label, slots, weight, owner) ~= false
end

GCore.InventoryAdapters.ox_inventory = adapter
