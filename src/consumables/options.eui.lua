local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "Consumables"
local Consumables = ItruliaQoL:GetModule(moduleName)

local function addSlot(columnIndex, label, tooltip)
    local function addFromCursor()
        Consumables:AddItemToColumn(columnIndex)
    end

    return {
        glyph = "+",
        label = label,
        tooltip = tooltip,
        onClick = addFromCursor,
        onReceiveDrag = addFromCursor,
    }
end

local function columnIcons()
    local columns = {}

    for columnIndex, column in ipairs(Consumables:GetColumns()) do
        local icons = {}

        for _, itemId in ipairs(column) do
            icons[#icons + 1] = {
                icon = Consumables:GetItemIcon(itemId),
                label = Consumables:GetItemName(itemId),
                itemId = itemId,
                tooltip = Consumables.itemIconTooltip,
                onClick = function()
                    Consumables:OnItemIconClick(itemId)
                end,
                onDragStart = function()
                    Consumables:StartItemDrag(itemId)
                end,
                onReceiveDrag = function()
                    Consumables:DropOnItem(itemId)
                end,
            }
        end

        icons[#icons + 1] = addSlot(columnIndex, "Add", "Drop an item here to put it at the end of this column, or click to pick one from the list.")
        columns[#columns + 1] = icons
    end

    columns[#columns + 1] = { addSlot(#columns + 1, "New column", "Drop an item here to start a new column with it, or click to pick one from the list.") }

    return columns
end
local function barSlider(key, label, tooltip, min, max, apply)
    return {
        type = "slider",
        label = label,
        tooltip = tooltip,
        min = min,
        max = max,
        step = 1,
        get = function()
            return Consumables.db[key]
        end,
        set = function(value)
            Consumables.db[key] = value
            apply()
        end,
    }
end

function Consumables:GetEUIOptions()
    local function apply() ItruliaQoL:ApplyModuleStyles(moduleName) end

    local rows = {
        { pair = {
            {
                type = "toggle",
                label = "Show labels",
                tooltip = "Shows the item name and its buff status next to each icon. Off shows icons only.",
                get = function()
                    return Consumables.db.showLabels
                end,
                set = function(value)
                    Consumables.db.showLabels = value
                    apply()
                end,
            },
            {
                type = "select",
                label = "Icon position",
                tooltip = "Which side of the labels the icon sits on.",
                values = Consumables.iconPositionValues,
                order = Consumables.iconPositionOrder,
                get = function()
                    return Consumables.db.iconPosition
                end,
                set = function(value)
                    Consumables.db.iconPosition = value
                    apply()
                end,
            },
        } },
        { pair = {
            barSlider("iconSize", "Icon size", nil, 16, 64, apply),
            barSlider("textWidth", "Label width", "Width of the item name and status. Longer names are cut off.", 40, 300, apply),
        } },
        { pair = {
            barSlider("spacing", "Row spacing", "Gap between the items of a column.", 0, 20, apply),
            barSlider("columnSpacing", "Column spacing", "Gap between the columns.", 0, 40, apply),
        } },
        { pair = {
            barSlider("expiringMinutes", "Expiring below (min)", "Buffs count as about to run out below this.", 1, 30, apply),
            { type = "empty" },
        } },
        { header = "Font", rows = ItruliaQoL:EUIFontRows(function() return Consumables.db.font end, apply) },
        { header = "Items" },
        { text = "Each column here is a column on the bar, its items top to bottom. Drag an item onto another to move it there." },
        { type = "columns", columns = columnIcons() },
        { pair = {
            {
                type = "input",
                label = "Add item",
                tooltip = "An item ID, link or name. It goes to the end of the last column.",
                width = 140,
                get = function()
                    return ""
                end,
                set = function(value)
                    Consumables:AddItem(value)
                end,
            },
            {
                type = "select",
                label = "Weapon",
                tooltip = "The weapon that oils and stones go on.",
                values = Consumables.weaponSlotValues,
                order = Consumables.weaponSlotOrder,
                get = function()
                    return Consumables.db.weaponSlot or 16
                end,
                set = function(value)
                    Consumables.db.weaponSlot = value
                    apply()
                end,
            },
        } },
    }

    return {
        name = "Consumables",
        rows = rows,
    }
end