local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "GearSwap"
local GearSwap = ItruliaQoL:GetModule(moduleName)

function GearSwap:GetDefaults()
    return {
        enabled = false,
        point = { point = "CENTER", x = 0, y = -200 },
        slots = { [13] = true, [14] = true },
        orientation = "HORIZONTAL",
        flyoutDirection = "UP",
        openOn = GearSwap.openHover,
        iconSize = 36,
        spacing = 2,
        itemsPerLine = 6,
        showCooldownNumbers = true,
        filterMode = GearSwap.filterBlacklist,
        blacklist = {},
        whitelist = {},
    }
end
