GCore = GCore or {}
GCore.InventoryAdapters = GCore.InventoryAdapters or {}

local adapter = {}

local function available()
    return GetResourceState('gStash') == 'started'
end

local function callExport(name, ...)
    if not available() then
        return false
    end

    local success, result = pcall(function(...)
        return exports.gStash[name](...)
    end, ...)

    if not success then
        print(('[gCore] gStash %s failed: %s'):format(name, result))
        return false
    end

    return result
end

function adapter.IsAvailable()
    return available()
end

function adapter.AddItem(source, item, amount, metadata)
    return callExport('AddItem', source, item, amount, metadata) == true
end

function adapter.RemoveItem(source, item, amount, metadata)
    return callExport('RemoveItem', source, item, amount, metadata) == true
end

function adapter.GetItemCount(source, item)
    return tonumber(callExport('GetItemCount', source, item)) or 0
end

function adapter.HasItem(source, item, amount)
    return callExport('HasItem', source, item, amount) == true
end

function adapter.RegisterStash(id, label, slots, weight, owner)
    return callExport('RegisterStash', id, {
        label = label,
        slots = slots,
        weight = weight,
        owner = owner == true
    }) == true
end

GCore.InventoryAdapters.gStash = adapter
