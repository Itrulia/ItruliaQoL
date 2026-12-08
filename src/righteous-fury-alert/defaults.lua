local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "RighteousFuryAlert"
local RighteousFuryAlert = ItruliaQoL:GetModule(moduleName)

function RighteousFuryAlert:GetDefaults()
    return {
        enabled = true,
        showText = true,
        missingText = "Righteous Fury missing!",
        expiringText = "Righteous Fury expiring!",
        color = {r = 1, g = 1, b = 1, a = 1},
        showIcon = true,
        iconSize = 32,
        point = {point = "CENTER", x = 0, y = 150},

        font = {
            fontFamily = "Expressway",
            fontSize = 18,
            fontOutline = "OUTLINE",
            fontShadowColor = {r = 0, g = 0, b = 0, a = 1},
            fontShadowXOffset = 1,
            fontShadowYOffset = -1,
            frameStrata = ItruliaQoL.FrameStrataSettings.BACKGROUND,
            frameLevel = 1,
            justifyH = ItruliaQoL.JustifyHSettings.CENTER,
        }
    }
end
