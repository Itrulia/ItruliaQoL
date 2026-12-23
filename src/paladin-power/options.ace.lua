local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)
local RighteousFury = PaladinPower.RighteousFury

PaladinPower.orientationValues = {
    HORIZONTAL = "Horizontal",
    VERTICAL = "Vertical",
}
PaladinPower.orientationOrder = {"HORIZONTAL", "VERTICAL"}

PaladinPower.growValues = {
    DOWN = "Down",
    UP = "Up",
}
PaladinPower.growOrder = {"DOWN", "UP"}
PaladinPower.growTooltip = "Which way the bar grows from where you place it. Down keeps its top edge in place with the seal, aura and Righteous Fury icons above it. Up keeps its bottom edge in place with the icons below it."

PaladinPower.assignmentHelp = {
    "Type /blessings to open the assignment window.",
    "Rows are paladins, columns are classes, the last column is the aura.",
    "Click or scroll a cell for the next blessing, right-click clears it.",
    "Shift-click or shift-scroll sets every class, ctrl-click picks per player.",
    "Leaders and assistants change every row, others only their own.",
    "Assignments sync with PallyPower users in your group.",
    "With PallyPower loaded, changes here are sent through PallyPower.",
}

local function barToggle(order, key, name, desc, onChange)
    return {
        order = order,
        type = "toggle",
        name = name,
        desc = desc,
        get = function()
            return PaladinPower.db[key]
        end,
        set = function(_, value)
            PaladinPower.db[key] = value
            onChange()
        end,
    }
end

local function barRange(order, key, name, desc, min, max, onChange)
    return {
        order = order,
        type = "range",
        name = name,
        desc = desc,
        min = min,
        max = max,
        step = 1,
        get = function()
            return PaladinPower.db[key]
        end,
        set = function(_, value)
            PaladinPower.db[key] = value
            onChange()
        end,
    }
end

function PaladinPower:GetBarOptions(onChange)
    return {
        order = 10,
        type = "group",
        name = self.pageBar,
        args = {
            preview = ItruliaQoL:CreatePreviewOption(PaladinPower, 0, nil, self.pageBar),
            buttons = {
                type = "group",
                name = "",
                order = 1,
                inline = true,
                args = {
                    showAutoButton = barToggle(1, "showAutoButton", "Auto button", "A button that buffs whoever needs one of your blessings most", onChange),
                    showRighteousFuryButton = barToggle(2, "showRighteousFuryButton", "Righteous Fury button", "Casts Righteous Fury on left-click and cancels it on right-click", onChange),
                    showAuraButton = barToggle(3, "showAuraButton", "Aura button", "Casts the aura assigned to you. Scroll on it to change your aura", onChange),
                    showSealButton = barToggle(3.5, "showSealButton", "Seal button", "Casts your chosen seal. Scroll on it to pick another seal", onChange),
                    showSolo = barToggle(4, "showSolo", "Show when solo", "Shows the bar outside of a group too", onChange),
                    showLabels = barToggle(5, "showLabels", "Show labels", "Shows the class and its buff status next to each icon. Off shows icons only", onChange),
                },
            },
            layout = {
                type = "group",
                name = "",
                order = 2,
                inline = true,
                args = {
                    orientation = {
                        order = 1,
                        type = "select",
                        name = "Orientation",
                        values = PaladinPower.orientationValues,
                        sorting = PaladinPower.orientationOrder,
                        get = function()
                            return PaladinPower.db.orientation
                        end,
                        set = function(_, value)
                            PaladinPower.db.orientation = value
                            onChange()
                        end,
                    },
                    grow = {
                        order = 1.5,
                        type = "select",
                        name = "Grow",
                        desc = PaladinPower.growTooltip,
                        values = PaladinPower.growValues,
                        sorting = PaladinPower.growOrder,
                        get = function()
                            return PaladinPower.db.grow
                        end,
                        set = function(_, value)
                            PaladinPower.db.grow = value
                            onChange()
                        end,
                    },
                    buttonSize = barRange(2, "buttonSize", "Button size", "Size of the seal, aura and Righteous Fury icons, and of the buff bar with labels off. With labels the font size and padding size the boxes", 16, 64, onChange),
                    padding = barRange(2.2, "padding", "Padding", "Space above and below the text in the boxes. Together with the font size it sets their height", 0, 20, onChange),
                    boxSpacing = barRange(2.5, "boxSpacing", "Box spacing", "Gap in pixels between the class boxes. -1 lets neighbours share one border line", -1, 20, onChange),
                    spacing = barRange(3, "spacing", "Icon spacing", "Gap between the seal, aura and Righteous Fury icons, and between them and the buff bar", 0, 20, onChange),
                    refreshMinutes = barRange(4, "refreshMinutes", "Refresh below (minutes)", "A blessing with less time left than this counts as running out", 1, 30, onChange),
                },
            },
            fontSettings = {
                type = "group",
                name = "",
                order = 3,
                inline = true,
                args = ItruliaQoL:createFontOptions(function() return PaladinPower.db.font end, function()
                    onChange()
                end),
            },
        },
    }
end

function PaladinPower:GetAssignmentOptions()
    local args = {
        open = {
            order = 1,
            type = "execute",
            name = "Open assignments",
            func = function()
                PaladinPower:ToggleWindow()
            end,
        },
        freeAssign = {
            order = 2,
            type = "toggle",
            width = "double",
            name = "Free assignment",
            desc = "Lets any paladin in the group change your blessings, not only leaders and assistants",
            get = function()
                return PaladinPower.db.freeAssign
            end,
            set = function(_, value)
                PaladinPower:SetFreeAssign(value)
            end,
        },
    }

    for index, line in ipairs(self.assignmentHelp) do
        args["help" .. index] = {
            order = 10 + index,
            type = "description",
            name = line .. "\n",
            width = "full",
        }
    end

    return {
        order = 20,
        type = "group",
        name = self.pageAssignments,
        args = args,
    }
end

function PaladinPower:GetRighteousFuryOptions(onChange)
    local function textDisabled()
        return not RighteousFury.db.showText
    end

    return {
        order = 30,
        type = "group",
        name = self.pageRighteousFury,
        args = {
            preview = ItruliaQoL:CreatePreviewOption(PaladinPower, 0, nil, self.pageRighteousFury),
            enable = {
                order = 1,
                type = "toggle",
                width = "full",
                name = "Show alert",
                desc = "Reminds you to cast Righteous Fury while you tank",
                get = function()
                    return RighteousFury.db.enabled
                end,
                set = function(_, value)
                    RighteousFury.db.enabled = value
                    RighteousFury:Refresh()
                    onChange()
                end,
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
                            return RighteousFury.db.showText
                        end,
                        set = function(_, value)
                            RighteousFury.db.showText = value
                            onChange()
                        end,
                    },
                    missingText = {
                        order = 2,
                        type = "input",
                        name = "Missing text",
                        disabled = textDisabled,
                        get = function()
                            return RighteousFury.db.missingText
                        end,
                        set = function(_, value)
                            RighteousFury.db.missingText = value
                            onChange()
                        end,
                    },
                    expiringText = {
                        order = 3,
                        type = "input",
                        name = "Expiring text",
                        desc = "Shown during the last 3 minutes of the buff",
                        disabled = textDisabled,
                        get = function()
                            return RighteousFury.db.expiringText
                        end,
                        set = function(_, value)
                            RighteousFury.db.expiringText = value
                            onChange()
                        end,
                    },
                    color = {
                        order = 4,
                        type = "color",
                        name = "Color",
                        width = 0.4,
                        hasAlpha = true,
                        get = function()
                            local color = RighteousFury.db.color
                            return color.r, color.g, color.b, color.a
                        end,
                        set = function(_, red, green, blue, alpha)
                            RighteousFury.db.color = {
                                r = red,
                                g = green,
                                b = blue,
                                a = alpha,
                            }
                            onChange()
                        end,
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
                            return RighteousFury.db.showIcon
                        end,
                        set = function(_, value)
                            RighteousFury.db.showIcon = value
                            onChange()
                        end,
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
                            return not RighteousFury.db.showIcon
                        end,
                        get = function()
                            return RighteousFury.db.iconSize
                        end,
                        set = function(_, value)
                            RighteousFury.db.iconSize = value
                            onChange()
                        end,
                    },
                },
            },
            fontSettings = {
                type = "group",
                name = "",
                order = 5,
                inline = true,
                args = ItruliaQoL:createFontOptions(function() return RighteousFury.db.font end, function()
                    onChange()
                end),
            },
        },
    }
end

function PaladinPower:GetOptions(onChange)
    return {
        order = 2,
        type = "group",
        name = "Paladin Power",
        childGroups = "tab",
        args = {
            description = {
                type = "description",
                name = "Blessing and aura assignments shared with PallyPower users, a bar that casts them on whoever needs one, and a Righteous Fury alert\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return PaladinPower.db.enabled
                end,
                set = function(_, value)
                    PaladinPower.db.enabled = value
                    PaladinPower:RefreshConfig()
                end,
            },
            bar = self:GetBarOptions(onChange),
            assignments = self:GetAssignmentOptions(),
            righteousFury = self:GetRighteousFuryOptions(onChange),
        },
    }
end
