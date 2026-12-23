local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "GearSwap"
local GearSwap = ItruliaQoL:GetModule(moduleName)

local listNames = {
    blacklist = "Blacklist",
    whitelist = "Whitelist",
}

local function itemIcons(listKey)
    local items = {}

    for _, itemId in ipairs(GearSwap:GetSortedListItems(listKey)) do
        items[#items + 1] = {
            icon = GearSwap:GetItemIcon(itemId),
            label = GearSwap:GetItemName(itemId),
            itemId = itemId,
            tooltip = "Click to remove.",
            onClick = function()
                GearSwap:RemoveListItem(listKey, itemId)
            end,
        }
    end

    local function addFromCursor()
        GearSwap:AddListItemFromCursor(listKey)
    end

    items[#items + 1] = {
        glyph = "+",
        label = "Add",
        tooltip = "Drop an item here, or click while holding one.",
        onClick = addFromCursor,
        onReceiveDrag = addFromCursor,
    }

    return items
end

local function listRows(listKey)
    return {
        { header = listNames[listKey] },
        { type = "icons", items = itemIcons(listKey) },
        { pair = {
            {
                type = "input",
                label = "Add item",
                tooltip = "An item ID, link or name.",
                width = 140,
                get = function()
                    return ""
                end,
                set = function(value)
                    GearSwap:AddListItem(listKey, value)
                end,
            },
            { type = "empty" },
        } },
    }
end

function GearSwap:GetEUIOptions()
    local function apply() ItruliaQoL:ApplyModuleStyles(moduleName) end

    local slotItems = {}

    for index, slotInfo in ipairs(GearSwap.slots) do
        slotItems[index] = { key = slotInfo.id, label = slotInfo.label }
    end

    local rows = {
        { pair = {
            {
                type = "multiselect",
                label = "Slots",
                tooltip = "The equipment slots shown on the bar.",
                items = slotItems,
                maxVisible = 17,
                get = function(slotId)
                    return GearSwap.db.slots[slotId]
                end,
                set = function(slotId, value)
                    GearSwap.db.slots[slotId] = value or nil
                    apply()
                end,
            },
            {
                type = "select",
                label = "Open flyout",
                values = GearSwap.openValues,
                order = GearSwap.openOrder,
                get = function()
                    return GearSwap.db.openOn
                end,
                set = function(value)
                    GearSwap.db.openOn = value
                end,
            },
        } },
        { pair = {
            {
                type = "select",
                label = "Bar direction",
                values = GearSwap.orientationValues,
                order = GearSwap.orientationOrder,
                get = function()
                    return GearSwap.db.orientation
                end,
                set = function(value)
                    GearSwap.db.orientation = value
                    apply()
                end,
            },
            {
                type = "select",
                label = "Flyout direction",
                values = GearSwap.directionValues,
                order = GearSwap.directionOrder,
                get = function()
                    return GearSwap.db.flyoutDirection
                end,
                set = function(value)
                    GearSwap.db.flyoutDirection = value
                    apply()
                end,
            },
        } },
        { pair = {
            {
                type = "slider",
                label = "Icon size",
                min = 16,
                max = 64,
                step = 1,
                get = function()
                    return GearSwap.db.iconSize
                end,
                set = function(value)
                    GearSwap.db.iconSize = value
                    apply()
                end,
            },
            {
                type = "slider",
                label = "Flyout icon size",
                tooltip = "Size of the items in the flyout that opens over a slot.",
                min = 16,
                max = 64,
                step = 1,
                get = function()
                    return GearSwap:GetFlyoutIconSize()
                end,
                set = function(value)
                    GearSwap.db.flyoutIconSize = value
                    apply()
                end,
            },
        } },
        {
            type = "slider",
            label = "Spacing",
            min = 0,
            max = 20,
            step = 1,
            get = function()
                return GearSwap.db.spacing
            end,
            set = function(value)
                GearSwap.db.spacing = value
                apply()
            end,
        },
        { pair = {
            {
                type = "slider",
                label = "Items per line",
                tooltip = "Flyout items past this number start a new line next to the first one.",
                min = 1,
                max = 20,
                step = 1,
                get = function()
                    return GearSwap.db.itemsPerLine
                end,
                set = function(value)
                    GearSwap.db.itemsPerLine = value
                    apply()
                end,
            },
            {
                type = "toggle",
                label = "Cooldown numbers",
                tooltip = "Shows the remaining cooldown as a number on the icons.",
                get = function()
                    return GearSwap.db.showCooldownNumbers
                end,
                set = function(value)
                    GearSwap.db.showCooldownNumbers = value
                    apply()
                end,
            },
        } },
        { header = "Item Filter" },
        { pair = {
            {
                type = "select",
                label = "Filter",
                tooltip = "Alt-click an item in the flyout to hide it.",
                values = GearSwap.filterValues,
                order = GearSwap.filterOrder,
                rebuild = true,
                get = function()
                    return GearSwap.db.filterMode
                end,
                set = function(value)
                    GearSwap.db.filterMode = value
                    GearSwap:RefreshFlyout()
                end,
            },
            { type = "empty" },
        } },
    }

    local listKey = GearSwap.db.filterMode == GearSwap.filterWhitelist and "whitelist" or "blacklist"

    rows[#rows + 1] = { rows = listRows(listKey) }

    return {
        name = "Gear Swap",
        rows = rows,
    }
end
