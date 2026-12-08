local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PreventRelease"
local PreventRelease = ItruliaQoL:GetModule(moduleName)

function PreventRelease:GetDefaults()
    return {
        enabled = false,
        raidOnly = false,
    }
end