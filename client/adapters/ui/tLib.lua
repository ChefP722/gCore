GCore = GCore or {}
GCore.UIAdapters = GCore.UIAdapters or {}

local adapter = {}

local function available()
    return GetResourceState('tLib') == 'started'
end

local function callExport(name, ...)
    if not available() then
        return false
    end

    local success, result = pcall(function(...)
        return exports.tLib[name](...)
    end, ...)

    if not success then
        print(('[gCore] tLib %s failed: %s'):format(name, result))
        return false
    end

    return result
end

function adapter.IsAvailable()
    return available()
end

function adapter.Notify(data)
    data = type(data) == 'table' and data or {
        title = tostring(data or '')
    }

    return callExport(
        'ShowToast',
        data.id,
        data.type or data.status or 'info',
        data.title or data.message or '',
        data.description,
        data.duration,
        data.theme
    )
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

function adapter.Input(data)
    data = type(data) == 'table' and data or {}
    return callExport('ShowDialog', data.id, data, data.onSubmit, data.onCancel)
end

function adapter.ContextMenu(data)
    data = type(data) == 'table' and data or {}

    local menuId = data.id or ('gcore_context_%s'):format(GetGameTimer())
    local created = callExport('CreateMenu', menuId, data.title or 'Menu', data.description, data.opts or {}, data.onOpen, data.onClose)

    if not created then
        return false
    end

    for index, option in ipairs(data.options or {}) do
        callExport('AddButton', menuId, option.id or tostring(index), option.title or option.label or tostring(index), option.description, option.opts or option, option.onSelect)
    end

    callExport('RefreshMenu', menuId)
    callExport('OpenMenu', menuId)

    return menuId
end

GCore.UIAdapters.tLib = adapter
