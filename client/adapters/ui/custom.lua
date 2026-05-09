GCore = GCore or {}
GCore.UIAdapters = GCore.UIAdapters or {}

local adapter = {}

local function custom()
    return (GCore.Config and GCore.Config.UI and GCore.Config.UI.custom) or {}
end

local function callCustom(name, ...)
    local fn = custom()[name]

    if type(fn) ~= 'function' then
        return false
    end

    local success, result = pcall(fn, ...)

    if not success then
        print(('[gCore] Custom UI %s failed: %s'):format(name, result))
        return false
    end

    return result
end

function adapter.IsAvailable()
    return true
end

function adapter.Notify(data)
    return callCustom('Notify', data)
end

function adapter.ShowTextUI(data)
    return callCustom('ShowTextUI', data)
end

function adapter.HideTextUI()
    return callCustom('HideTextUI')
end

function adapter.Progress(data)
    return callCustom('Progress', data)
end

function adapter.Input(data)
    return callCustom('Input', data)
end

function adapter.ContextMenu(data)
    return callCustom('ContextMenu', data)
end

GCore.UIAdapters.custom = adapter
