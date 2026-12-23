local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)
local RighteousFury = PaladinPower.RighteousFury

PaladinPower.EUIPages = {
    PaladinPower.pageBar,
    PaladinPower.pageAssignments,
    PaladinPower.pageRighteousFury,
}

local function barToggle(key, label, tooltip, apply)
    return {
        type = "toggle",
        label = label,
        tooltip = tooltip,
        get = function()
            return PaladinPower.db[key]
        end,
        set = function(value)
            PaladinPower.db[key] = value
            apply()
        end,
    }
end

local function barSlider(key, label, min, max, apply)
    return {
        type = "slider",
        label = label,
        min = min,
        max = max,
        step = 1,
        get = function()
            return PaladinPower.db[key]
        end,
        set = function(value)
            PaladinPower.db[key] = value
            apply()
        end,
    }
end

function PaladinPower:GetEUIBarRows(apply)
    local refreshRow = barSlider("refreshMinutes", "Refresh below", 1, 30, apply)
    refreshRow.tooltip = "Minutes. A blessing with less time left than this counts as running out."

    local spacingRow = barSlider("spacing", "Icon spacing", 0, 20, apply)
    spacingRow.tooltip = "Gap between the seal, aura and Righteous Fury icons, and between them and the buff bar."

    local boxSpacingRow = barSlider("boxSpacing", "Box spacing", -1, 20, apply)
    boxSpacingRow.tooltip = "Gap in pixels between the class boxes. -1 lets neighbours share one border line."

    local buttonSizeRow = barSlider("buttonSize", "Button size", 16, 64, apply)
    buttonSizeRow.tooltip = "Size of the seal, aura and Righteous Fury icons, and of the buff bar with labels off. With labels the font size and padding size the boxes."

    local paddingRow = barSlider("padding", "Padding", 0, 20, apply)
    paddingRow.tooltip = "Space above and below the text in the boxes. Together with the font size it sets their height."

    return {
        { pair = {
            barToggle("showAutoButton", "Auto button", "A button that buffs whoever needs one of your blessings most", apply),
            barToggle("showRighteousFuryButton", "Righteous Fury", "Casts Righteous Fury on left-click and cancels it on right-click", apply),
        } },
        { pair = {
            barToggle("showAuraButton", "Aura button", "Casts the aura assigned to you", apply),
            barToggle("showSolo", "Show when solo", "Shows the bar outside of a group too", apply),
        } },
        { pair = {
            barToggle("showSealButton", "Seal button", "Casts your chosen seal. Scroll on it to pick another seal", apply),
            barToggle("showLabels", "Show labels", "Shows the class and its buff status next to each icon. Off shows icons only", apply),
        } },
        { pair = {
            {
                type = "select",
                label = "Orientation",
                values = PaladinPower.orientationValues,
                order = PaladinPower.orientationOrder,
                get = function()
                    return PaladinPower.db.orientation
                end,
                set = function(value)
                    PaladinPower.db.orientation = value
                    apply()
                end,
            },
            {
                type = "select",
                label = "Grow",
                tooltip = PaladinPower.growTooltip,
                values = PaladinPower.growValues,
                order = PaladinPower.growOrder,
                get = function()
                    return PaladinPower.db.grow
                end,
                set = function(value)
                    PaladinPower.db.grow = value
                    apply()
                end,
            },
        } },
        { pair = {
            buttonSizeRow,
            paddingRow,
        } },
        { pair = {
            boxSpacingRow,
            spacingRow,
        } },
        { pair = {
            refreshRow,
            { type = "empty" },
        } },
        { header = "Font", rows = ItruliaQoL:EUIFontRows(function() return PaladinPower.db.font end, apply) },
    }
end

function PaladinPower:GetEUIAssignmentRows()
    local rows = {
        { pair = {
            {
                type = "execute",
                label = "Open assignments",
                func = function()
                    PaladinPower:ToggleWindow()
                end,
            },
            {
                type = "toggle",
                label = "Free assignment",
                tooltip = "Lets any paladin in the group change your blessings, not only leaders and assistants",
                get = function()
                    return PaladinPower.db.freeAssign
                end,
                set = function(value)
                    PaladinPower:SetFreeAssign(value)
                end,
            },
        } },
        { spacer = 8 },
    }

    for _, line in ipairs(self.assignmentHelp) do
        rows[#rows + 1] = { text = line }
    end

    return rows
end

function PaladinPower:GetEUIRighteousFuryRows(apply)
    local function textDisabled()
        return not RighteousFury.db.showText
    end

    local enableRow = {
        type = "toggle",
        label = "Show alert",
        tooltip = "Reminds you to cast Righteous Fury while you tank",
        get = function()
            return RighteousFury.db.enabled
        end,
        set = function(value)
            RighteousFury.db.enabled = value
            RighteousFury:Refresh()
            apply()
        end,
    }

    local displayRow = {
        type = "color",
        label = "Display",
        hasAlpha = true,
        get = function()
            local color = RighteousFury.db.color
            return color.r, color.g, color.b, color.a
        end,
        set = function(red, green, blue, alpha)
            RighteousFury.db.color = {
                r = red,
                g = green,
                b = blue,
                a = alpha,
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
                        return RighteousFury.db.showText
                    end,
                    set = function(value)
                        RighteousFury.db.showText = value
                        apply()
                    end,
                },
                {
                    type = "input",
                    label = "Missing",
                    width = 120,
                    disabled = textDisabled,
                    get = function()
                        return RighteousFury.db.missingText or ""
                    end,
                    set = function(value)
                        RighteousFury.db.missingText = value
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
                        return RighteousFury.db.expiringText or ""
                    end,
                    set = function(value)
                        RighteousFury.db.expiringText = value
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
            return RighteousFury.db.showIcon
        end,
        set = function(value)
            RighteousFury.db.showIcon = value
            apply()
        end,
        cog = {
            title = "Icon",
            icon = ItruliaQoL.EUI and ItruliaQoL.EUI.RESIZE_ICON,
            disabled = function()
                return not RighteousFury.db.showIcon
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
                        return RighteousFury.db.iconSize
                    end,
                    set = function(value)
                        RighteousFury.db.iconSize = value
                        apply()
                    end,
                },
            },
        },
    }

    return ItruliaQoL:EUIFontRows(function() return RighteousFury.db.font end, apply, nil, { enableRow, displayRow, iconRow })
end

function PaladinPower:GetEUIOptions(pageName)
    local function apply()
        ItruliaQoL:ApplyModuleStyles(moduleName)

        if PaladinPower.db.enabled then
            RighteousFury:Restyle()
        end
    end

    if pageName == self.pageAssignments then
        return {
            name = "Paladin Power",
            rows = self:GetEUIAssignmentRows(),
        }
    end

    if pageName == self.pageRighteousFury then
        return {
            name = "Paladin Power",
            rows = self:GetEUIRighteousFuryRows(apply),
        }
    end

    return {
        name = "Paladin Power",
        rows = self:GetEUIBarRows(apply),
    }
end
