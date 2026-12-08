local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "RighteousFuryAlert"
local RighteousFuryAlert = ItruliaQoL:GetModule(moduleName)

function RighteousFuryAlert:GetOptions(onChange)
    return {
        order = 2,
        type = "group",
        name = "Righteous Fury Alert",
        args = {
            preview = ItruliaQoL:CreatePreviewOption(RighteousFuryAlert),
            description = {
                type = "description",
                name = "Reminds you to cast Righteous Fury when it is missing or has less than 3 minutes left. Only shows while your group role is tank or you have Improved Righteous Fury\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return RighteousFuryAlert.db.enabled
                end,
                set = function(_, value)
                    RighteousFuryAlert.db.enabled = value
                    RighteousFuryAlert:RefreshConfig()
                end
            },
            displaySettings = {
                type = "group",
                name = "",
                order = 4,
                inline = true,
                args = {
                    showText = {
                        order = 1,
                        type = "toggle",
                        width = 0.75,
                        name = "Show text",
                        desc = "Shows the reminder text next to the icon",
                        get = function()
                            return RighteousFuryAlert.db.showText
                        end,
                        set = function(_, value)
                            RighteousFuryAlert.db.showText = value
                            onChange()
                        end
                    },
                    missingText = {
                        order = 2,
                        type = "input",
                        name = "Missing text",
                        disabled = function()
                            return not RighteousFuryAlert.db.showText
                        end,
                        get = function()
                            return RighteousFuryAlert.db.missingText
                        end,
                        set = function(_, value)
                            RighteousFuryAlert.db.missingText = value
                            onChange()
                        end
                    },
                    expiringText = {
                        order = 3,
                        type = "input",
                        name = "Expiring text",
                        desc = "Shown during the last 3 minutes of the buff",
                        disabled = function()
                            return not RighteousFuryAlert.db.showText
                        end,
                        get = function()
                            return RighteousFuryAlert.db.expiringText
                        end,
                        set = function(_, value)
                            RighteousFuryAlert.db.expiringText = value
                            onChange()
                        end
                    },
                    color = {
                        order = 4,
                        type = "color",
                        name = "Color",
                        width = 0.4,
                        hasAlpha = true,
                        get = function()
                            local color = RighteousFuryAlert.db.color
                            return color.r, color.g, color.b, color.a
                        end,
                        set = function(_, r, g, b, a)
                            RighteousFuryAlert.db.color = {
                                r = r,
                                g = g,
                                b = b,
                                a = a
                            }
                            onChange()
                        end
                    },
                    spacer = {
                        order = 5,
                        type = "description",
                        name = "",
                        width = "full",
                    },
                    showIcon = {
                        order = 6,
                        type = "toggle",
                        width = 0.75,
                        name = "Show icon",
                        desc = "Shows the Righteous Fury icon to the left of the text",
                        get = function()
                            return RighteousFuryAlert.db.showIcon
                        end,
                        set = function(_, value)
                            RighteousFuryAlert.db.showIcon = value
                            onChange()
                        end
                    },
                    iconSize = {
                        order = 7,
                        type = "range",
                        width = 0.75,
                        name = "Icon size",
                        min = 8,
                        max = 120,
                        step = 1,
                        disabled = function()
                            return not RighteousFuryAlert.db.showIcon
                        end,
                        get = function()
                            return RighteousFuryAlert.db.iconSize
                        end,
                        set = function(_, value)
                            RighteousFuryAlert.db.iconSize = value
                            onChange()
                        end
                    },
                }
            },
            fontSettings = {
                type = "group",
                name = "",
                order = 5,
                inline = true,
                args = ItruliaQoL:createFontOptions(function() return RighteousFuryAlert.db.font end, function()
                    onChange()
                end)
            }
        }
    }
end
