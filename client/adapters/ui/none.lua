GCore = GCore or {}
GCore.UIAdapters = GCore.UIAdapters or {}

local adapter = {}

function adapter.IsAvailable()
    return true
end

function adapter.Notify()
    return false
end

function adapter.ShowTextUI()
    return false
end

function adapter.HideTextUI()
    return false
end

function adapter.Progress()
    return false
end

function adapter.Input()
    return false
end

function adapter.ContextMenu()
    return false
end

GCore.UIAdapters.none = adapter
