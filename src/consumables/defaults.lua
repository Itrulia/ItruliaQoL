local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "Consumables"
local Consumables = ItruliaQoL:GetModule(moduleName)

function Consumables:GetDefaults()
    return {
        enabled = false,
        point = { point = "CENTER", x = 0, y = -260 },
        iconSize = 32,
        spacing = 2,
        columnSpacing = 8,
        showLabels = true,
        iconPosition = "LEFT",
        textWidth = 110,
        expiringMinutes = 5,
        font = {
            fontFamily = "Expressway",
            fontSize = 12,
            fontOutline = "OUTLINE",
            fontShadowColor = { r = 0, g = 0, b = 0, a = 1 },
            fontShadowXOffset = 1,
            fontShadowYOffset = -1,
            frameStrata = ItruliaQoL.FrameStrataSettings.MEDIUM,
            frameLevel = 1,
            justifyH = ItruliaQoL.JustifyHSettings.LEFT,
        },
        weaponSlot = 16,
        columns = {},
    }
end
