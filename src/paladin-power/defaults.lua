local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

function PaladinPower:GetDefaults()
    return {
        enabled = true,
        point = {point = "CENTER", x = 0, y = -200},
        showSolo = true,
        orientation = "HORIZONTAL",
        grow = "DOWN",
        showLabels = true,
        buttonSize = 36,
        padding = 4,
        spacing = 2,
        boxSpacing = -1,
        showAutoButton = true,
        showAuraButton = true,
        showSealButton = true,
        seal = 0,
        showRighteousFuryButton = true,
        refreshMinutes = 5,
        freeAssign = false,

        font = {
            fontFamily = "Expressway",
            fontSize = 12,
            fontOutline = "OUTLINE",
            fontShadowColor = {r = 0, g = 0, b = 0, a = 1},
            fontShadowXOffset = 1,
            fontShadowYOffset = -1,
            frameStrata = ItruliaQoL.FrameStrataSettings.MEDIUM,
            frameLevel = 1,
            justifyH = ItruliaQoL.JustifyHSettings.CENTER,
        },

        righteousFury = PaladinPower.RighteousFury:GetDefaults(),
    }
end

function PaladinPower.RighteousFury:GetDefaults()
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
