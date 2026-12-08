local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "RighteousFuryAlert"
local RighteousFuryAlert = ItruliaQoL:GetModule(moduleName)

function RighteousFuryAlert:GetEUIOptions()
    local function apply() ItruliaQoL:ApplyModuleStyles(moduleName) end

    local function textDisabled()
        return not RighteousFuryAlert.db.showText
    end

    local displayRow = {
        type = "color",
        label = "Display",
        hasAlpha = true,
        get = function()
            local color = RighteousFuryAlert.db.color
            return color.r, color.g, color.b, color.a
        end,
        set = function(r, g, b, a)
            RighteousFuryAlert.db.color = {
                r = r,
                g = g,
                b = b,
                a = a,
            }
            apply()
        end,
        cog = {
            title = "Alert Text",
            rows = {
                {
                    type = "toggle",
                    label = "Show text",
                    tooltip = "Shows the reminder text next to the icon",
                    refresh = true,
                    get = function()
                        return RighteousFuryAlert.db.showText
                    end,
                    set = function(value)
                        RighteousFuryAlert.db.showText = value
                        apply()
                    end,
                },
                {
                    type = "input",
                    label = "Missing",
                    width = 120,
                    disabled = textDisabled,
                    get = function()
                        return RighteousFuryAlert.db.missingText or ""
                    end,
                    set = function(value)
                        RighteousFuryAlert.db.missingText = value
                        apply()
                    end,
                },
                {
                    type = "input",
                    label = "Expiring",
                    tooltip = "Shown during the last 3 minutes of the buff",
                    width = 120,
                    disabled = textDisabled,
                    get = function()
                        return RighteousFuryAlert.db.expiringText or ""
                    end,
                    set = function(value)
                        RighteousFuryAlert.db.expiringText = value
                        apply()
                    end,
                },
            },
        },
    }

    local iconRow = {
        type = "toggle",
        label = "Show icon",
        tooltip = "Shows the Righteous Fury icon to the left of the text",
        refresh = true,
        get = function()
            return RighteousFuryAlert.db.showIcon
        end,
        set = function(value)
            RighteousFuryAlert.db.showIcon = value
            apply()
        end,
        cog = {
            title = "Icon",
            icon = ItruliaQoL.EUI and ItruliaQoL.EUI.RESIZE_ICON,
            disabled = function()
                return not RighteousFuryAlert.db.showIcon
            end,
            disabledTooltip = "Turn on Show icon to change its size.",
            rows = {
                {
                    type = "slider",
                    label = "Size",
                    min = 8,
                    max = 120,
                    step = 1,
                    get = function()
                        return RighteousFuryAlert.db.iconSize
                    end,
                    set = function(value)
                        RighteousFuryAlert.db.iconSize = value
                        apply()
                    end,
                },
            },
        },
    }

    return {
        name = "Righteous Fury Alert",
        rows = ItruliaQoL:EUIFontRows(function() return RighteousFuryAlert.db.font end, apply, nil, { displayRow, iconRow }),
    }
end
