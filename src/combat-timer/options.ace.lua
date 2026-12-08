local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "CombatTimer"
local CombatTimer = ItruliaQoL:GetModule(moduleName)

function CombatTimer:GetOptions(onChange)
    return {
        order = 2,
        type = "group",
        name = "Combat Timer",
        args = {
            preview = ItruliaQoL:CreatePreviewOption(CombatTimer),
            description = {
                type = "description",
                name = "Shows how long you have been in combat.\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return CombatTimer.db.enabled
                end,
                set = function(_, value)
                    CombatTimer.db.enabled = value
                    CombatTimer:RefreshConfig()
                end
            },
            displaySettings = {
                type = "group",
                name = "",
                order = 4,
                inline = true,
                args = {
                    timeformat = {
                        order = 1,
                        type = "select",
                        name = "Time format",
                        values = {
                            SECONDS = CombatTimer.timeFormats.SECONDS.display,
                            SECONDS_BRACKET = CombatTimer.timeFormats.SECONDS_BRACKET.display,
                            CLOCK = CombatTimer.timeFormats.CLOCK.display,
                            CLOCK_BRACKET = CombatTimer.timeFormats.CLOCK_BRACKET.display,
                        },
                        get = function()
                            return CombatTimer.db.timeFormat
                        end,
                        set = function(_, value)
                            CombatTimer.db.timeFormat = value
                            onChange()
                        end,
                    },
                    color = {
                        order = 2,
                        type = "color",
                        name = "Color",
                        hasAlpha = true,
                        get = function()
                            local color = CombatTimer.db.color
                            return color.r, color.g, color.b, color.a
                        end,
                        set = function(_, r, g, b, a)
                            CombatTimer.db.color = {
                                r = r,
                                g = g,
                                b = b,
                                a = a
                            }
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
                args = ItruliaQoL:createFontOptions(function() return CombatTimer.db.font end, function()
                    onChange()
                end)
            },
        }
    }
end