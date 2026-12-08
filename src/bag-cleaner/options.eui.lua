local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "BagCleaner"
local BagCleaner = ItruliaQoL:GetModule(moduleName)

StaticPopupDialogs["ITRULIAQOL_BAG_CLEANER_REMOVE_CATEGORY"] = {
    text = "Delete the category \"%s\"? Its items will no longer be cleaned up.",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self, data)
        BagCleaner:RemoveCategory(data.category)
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function itemIcons(category)
    local items = {}

    for _, itemId in ipairs(BagCleaner:GetSortedItems(category)) do
        items[#items + 1] = {
            icon = BagCleaner:GetItemIcon(itemId),
            label = BagCleaner:GetItemName(itemId),
            itemId = itemId,
            tooltip = "Click to remove.",
            onClick = function()
                BagCleaner:RemoveItem(category, itemId)
            end,
        }
    end

    local function addFromCursor()
        BagCleaner:AddItemFromCursor(category)
    end

    items[#items + 1] = {
        glyph = "+",
        label = "Add",
        tooltip = "Drop an item here, or click while holding one. Clicking with an empty cursor opens a list of your bag items.",
        onClick = addFromCursor,
        onReceiveDrag = addFromCursor,
    }

    return items
end

local function categoryRows(category)
    return {
        { header = category.name },
        { pair = {
            {
                type = "input",
                label = "Name",
                get = function()
                    return category.name
                end,
                set = function(value)
                    value = strtrim(value or "")

                    if value ~= "" then
                        category.name = value
                        BagCleaner:NotifyOptionsChanged()
                    end
                end,
            },
            {
                type = "execute",
                label = "Delete category",
                func = function()
                    StaticPopup_Show("ITRULIAQOL_BAG_CLEANER_REMOVE_CATEGORY", category.name, nil, { category = category })
                end,
            },
        } },
        { pair = {
            {
                type = "select",
                label = "Action",
                tooltip = "Sell at vendor sells the items the next time you open a merchant. Items without a sell price are left alone.",
                values = BagCleaner.actionValues,
                order = BagCleaner.actionOrder,
                get = function()
                    return category.action
                end,
                set = function(value)
                    category.action = value
                    BagCleaner:Scan()
                end,
            },
            {
                type = "select",
                label = "When",
                tooltip = "Low bag space only deletes enough stacks to get back to the free slot threshold, cheapest first.",
                values = BagCleaner.conditionValues,
                order = BagCleaner.conditionOrder,
                refresh = true,
                get = function()
                    return category.condition
                end,
                set = function(value)
                    category.condition = value
                    BagCleaner:Scan()
                end,
                cog = {
                    title = "Low Bag Space",
                    disabled = function()
                        return category.condition ~= BagCleaner.conditionLowSpace
                    end,
                    disabledTooltip = "Only Low bag space has a threshold.",
                    rows = {
                        {
                            type = "slider",
                            label = "Free slots below",
                            tooltip = "Only free slots in your regular bags count. Quivers, ammo pouches, soul bags and the reagent bag are ignored, and only stacks in regular bags are deleted to make room.",
                            min = 1,
                            max = 40,
                            step = 1,
                            get = function()
                                return category.freeSlots or 5
                            end,
                            set = function(value)
                                category.freeSlots = value
                                BagCleaner:Scan()
                            end,
                        },
                    },
                },
            },
        } },
        { pair = {
            {
                type = "toggle",
                label = "Ask first",
                tooltip = "Shows a prompt for each item before it is deleted or sold. Choosing Keep stops the prompts for that item until you reload.",
                get = function()
                    return category.ask
                end,
                set = function(value)
                    category.ask = value
                    BagCleaner:Scan()
                end,
            },
            { type = "empty" },
        } },
        { type = "icons", items = itemIcons(category) },
        { pair = {
            {
                type = "input",
                label = "Add item",
                tooltip = "An item ID, an item link (shift-click an item into the box) or the name of an item you have seen this session.",
                width = 140,
                get = function()
                    return ""
                end,
                set = function(value)
                    BagCleaner:AddItem(category, value)
                end,
            },
            {
                type = "execute",
                label = "Select from bags",
                func = function()
                    BagCleaner:OpenItemPicker(category)
                end,
            },
        } },
        { spacer = 12 },
    }
end

function BagCleaner:GetEUIOptions()
    local rows = {
        { pair = {
            {
                type = "toggle",
                label = "Print deleted items",
                tooltip = "Prints every deleted stack to chat.",
                get = function()
                    return BagCleaner.db.announce
                end,
                set = function(value)
                    BagCleaner.db.announce = value
                end,
            },
            {
                type = "input",
                label = "New category",
                tooltip = "Name of the new category.",
                width = 140,
                get = function()
                    return ""
                end,
                set = function(value)
                    BagCleaner:AddCategory(value)
                end,
            },
        } },
        { spacer = 8 },
    }

    for _, category in ipairs(self:GetCategories()) do
        rows[#rows + 1] = { rows = categoryRows(category) }
    end

    return {
        name = "Bag Cleaner",
        rows = rows,
    }
end
