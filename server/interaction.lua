GCore = GCore or {}
GCore.Interaction = GCore.Interaction or {}

local Interaction = GCore.Interaction
local Config = (GCore.Config and GCore.Config.Interaction) or {}

local function getStartedTarget()
    for _, resourceName in ipairs(Config.TargetResources or {}) do
        if GetResourceState(resourceName) == 'started' then
            return resourceName
        end
    end

    return nil
end

function Interaction.GetTargetResource()
    local mode = Config.mode or 'auto'

    if mode == 'text3d' then
        return nil
    end

    return getStartedTarget()
end

function Interaction.HasTargetResource()
    return Interaction.GetTargetResource() ~= nil
end

function Interaction.GetMode()
    local mode = Config.mode or 'auto'

    if mode == 'text3d' then
        return 'text3d'
    end

    if mode == 'target' then
        return Interaction.HasTargetResource() and 'target' or (Config.fallback or 'text3d')
    end

    return Interaction.HasTargetResource() and 'target' or (Config.fallback or 'text3d')
end

exports('GetInteractionMode', Interaction.GetMode)
exports('GetTargetResource', Interaction.GetTargetResource)
exports('HasTargetResource', Interaction.HasTargetResource)
