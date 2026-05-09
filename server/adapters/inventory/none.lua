GCore = GCore or {}
GCore.InventoryAdapters = GCore.InventoryAdapters or {}

local adapter = {}

local function warn(name)
    print(('[gCore] Inventory provider is none; %s was skipped.'):format(name))
end

function adapter.IsAvailable()
    return true
end

function adapter.AddItem()
    warn('AddItem')
    return false
end

function adapter.RemoveItem()
    warn('RemoveItem')
    return false
end

function adapter.HasItem()
    warn('HasItem')
    return false
end

function adapter.GetItemCount()
    warn('GetItemCount')
    return 0
end

function adapter.RegisterStash()
    warn('RegisterStash')
    return false
end

GCore.InventoryAdapters.none = adapter
