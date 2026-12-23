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
        tooltip = "Drop an item here, or click to pick one from your bags.",
        onClick = addFromCursor,
        onReceiveDrag = addFromCursor,
    }

    return items
end

local function neverSellIcons()
    local items = {}

    for _, itemId in ipairs(BagCleaner:GetSortedNeverSell()) do
        items[#items + 1] = {
            icon = BagCleaner:GetItemIcon(itemId),
            label = BagCleaner:GetItemName(itemId),
            itemId = itemId,
            tooltip = "Click to remove.",
            onClick = function()
                BagCleaner:RemoveNeverSell(itemId)
            end,
        }
    end

    local function addFromCursor()
        BagCleaner:AddNeverSellFromCursor()
    end

    items[#items + 1] = {
        glyph = "+",
        label = "Add",
        tooltip = "Drop an item here.",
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
                tooltip = "What happens to the items in this category.",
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
                tooltip = "When the items in this category get cleaned up.",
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
                            tooltip = "Cleans up once your bags have fewer free slots than this.",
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
                tooltip = "Asks before an item is deleted or sold.",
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
                tooltip = "An item ID, link or name.",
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
        { header = "Auction House" },
        { pair = {
            {
                type = "toggle",
                label = "Sell low value items",
                tooltip = "Asks at merchants whether to sell items that are worth little more on the auction house than at a vendor.",
                refresh = true,
                get = function()
                    return BagCleaner.db.auctionSell
                end,
                set = function(value)
                    BagCleaner.db.auctionSell = value
                end,
            },
            {
                type = "slider",
                label = "Max difference (silver)",
                tooltip = "How much more an item can be worth on the auction house and still be sold.",
                min = 0,
                max = 99,
                step = 1,
                disabled = function()
                    return not BagCleaner.db.auctionSell
                end,
                get = function()
                    return BagCleaner:GetAuctionSellDifference()
                end,
                set = function(value)
                    BagCleaner.db.auctionSellMaxDifference = value
                end,
            },
        } },
        { header = "Never Sell" },
        { type = "icons", items = neverSellIcons() },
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
                    BagCleaner:AddNeverSell(value)
                end,
            },
            { type = "empty" },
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
