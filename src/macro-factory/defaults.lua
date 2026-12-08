local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "MacroFactory"
local MacroFactory = ItruliaQoL:GetModule(moduleName)

function MacroFactory:GetDefaults()
    return {
        enabled = true,
    }
end