GCore = GCore or {}
GCore.UIAdapters = GCore.UIAdapters or {}

local adapter = {}

local function available()
    return GetResourceState('ox_lib') == 'started' and lib ~= nil
end

local function safe(name, fn)
    if not available() or type(fn) ~= 'function' then
        return false
    end

    local success, result = pcall(fn)

    if not success then
        print(('[gCore] ox_lib %s failed: %s'):format(name, result))
        return false
    end

    return result
end

function adapter.IsAvailable()
    return available()
end

function adapter.Notify(data)
    data = type(data) == 'table' and data or {
        description = tostring(data or '')
    }

    return safe('notify', function()
        return lib.notify(data)
    end)
end

function adapter.ShowTextUI(data)
    data = type(data) == 'table' and data or {
        text = tostring(data or '')
    }

    return safe('showTextUI', function()
        return lib.showTextUI(data.text or data.message or data.label or '', data.options)
    end)
end

function adapter.HideTextUI()
    return safe('hideTextUI', function()
        return lib.hideTextUI()
    end)
end

function adapter.Progress(data)
    data = type(data) == 'table' and data or {}

    return safe('progress', function()
        if type(lib.progressCircle) == 'function' then
            return lib.progressCircle(data)
        end

        return lib.progressBar(data)
    end)
end

function adapter.Input(data)
    data = type(data) == 'table' and data or {}

    return safe('inputDialog', function()
        return lib.inputDialog(data.title or 'Input', data.rows or data.inputs or data.fields or {}, data.options)
    end)
end

function adapter.ContextMenu(data)
    data = type(data) == 'table' and data or {}

    return safe('context', function()
        lib.registerContext(data)
        return lib.showContext(data.id)
    end)
end

GCore.UIAdapters.ox_lib = adapter
