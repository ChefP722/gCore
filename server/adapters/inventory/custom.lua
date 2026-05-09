GCore = GCore or {}
GCore.InventoryAdapters = GCore.InventoryAdapters or {}

local adapter = {}

local function custom()
    return (GCore.Config and GCore.Config.Inventory and GCore.Config.Inventory.custom) or {}
end

local function callCustom(name, ...)
    local fn = custom()[name]

    if type(fn) ~= 'function' then
        print(('[gCore] Custom inventory provider missing Config.Inventory.custom.%s.'):format(name))
        return false
    end

    local success, result = pcall(fn, ...)

    if not success then
        print(('[gCore] Custom inventory %s failed: %s'):format(name, result))
        return false
    end

    return result
end

function adapter.IsAvailable()
    return true
end

function adapter.AddItem(source, item, amount, metadata)
    return callCustom('AddItem', source, item, amount, metadata) ~= false
end

function adapter.RemoveItem(source, item, amount, metadata)
    return callCustom('RemoveItem', source, item, amount, metadata) ~= false
end

function adapter.HasItem(source, item, amount)
    return callCustom('HasItem', source, item, amount) == true
end

function adapter.GetItemCount(source, item)
    return tonumber(callCustom('GetItemCount', source, item)) or 0
end

function adapter.RegisterStash(id, label, slots, weight, owner)
    return callCustom('RegisterStash', id, label, slots, weight, owner) ~= false
end

GCore.InventoryAdapters.custom = adapter
