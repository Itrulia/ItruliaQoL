local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "BagCleaner"
local BagCleaner = ItruliaQoL:GetModule(moduleName)

local crop = (1 - 1 / 1.3) / 2
local iconCoords = { crop, 1 - crop, crop, 1 - crop }
local plusIcon = [[Interface\Buttons\UI-PlusButton-Up]]

local function itemArgs(category)
    local args = {}

    for index, itemId in ipairs(BagCleaner:GetSortedItems(category)) do
        args["item" .. itemId] = {
            order = index,
            type = "execute",
            name = function()
                return BagCleaner:GetItemName(itemId)
            end,
            desc = "Click to remove.",
            dialogControl = "ItruliaMacroIcon",
            image = BagCleaner:GetItemIcon(itemId),
            imageCoords = iconCoords,
            imageWidth = 36,
            imageHeight = 36,
            func = function()
                BagCleaner:RemoveItem(category, itemId)
            end,
        }
    end

    args.addItem = {
        order = 10000,
        type = "execute",
        name = "Add",
        desc = "Drop an item here, or click to pick one from your bags.",
        dialogControl = "ItruliaMacroIcon",
        image = plusIcon,
        imageWidth = 36,
        imageHeight = 36,
        func = function()
            BagCleaner:AddItemFromCursor(category)
        end,
    }

    return args
end

local function neverSellArgs()
    local args = {}

    for index, itemId in ipairs(BagCleaner:GetSortedNeverSell()) do
        args["item" .. itemId] = {
            order = index,
            type = "execute",
            name = function()
                return BagCleaner:GetItemName(itemId)
            end,
            desc = "Click to remove.",
            dialogControl = "ItruliaMacroIcon",
            image = BagCleaner:GetItemIcon(itemId),
            imageCoords = iconCoords,
            imageWidth = 36,
            imageHeight = 36,
            func = function()
                BagCleaner:RemoveNeverSell(itemId)
            end,
        }
    end

    args.addItem = {
        order = 10000,
        type = "execute",
        name = "Add",
        desc = "Drop an item here.",
        dialogControl = "ItruliaMacroIcon",
        image = plusIcon,
        imageWidth = 36,
        imageHeight = 36,
        func = function()
            BagCleaner:AddNeverSellFromCursor()
        end,
    }

    return args
end

local function categoryGroup(category, index)
    return {
        order = 10 + index,
        type = "group",
        name = function()
            return category.name
        end,
        args = {
            name = {
                order = 1,
                type = "input",
                name = "Name",
                get = function()
                    return category.name
                end,
                set = function(_, value)
                    value = strtrim(value or "")

                    if value ~= "" then
                        category.name = value
                        BagCleaner:NotifyOptionsChanged()
                    end
                end,
            },
            remove = {
                order = 2,
                type = "execute",
                name = "Delete category",
                confirm = true,
                confirmText = "Delete this category? Its items will no longer be cleaned up.",
                func = function()
                    BagCleaner:RemoveCategory(category)
                end,
            },
            action = {
                order = 3,
                type = "select",
                name = "Action",
                desc = "What happens to the items in this category.",
                values = BagCleaner.actionValues,
                sorting = BagCleaner.actionOrder,
                get = function()
                    return category.action
                end,
                set = function(_, value)
                    category.action = value
                    BagCleaner:Scan()
                end,
            },
            ask = {
                order = 4,
                type = "toggle",
                name = "Ask first",
                desc = "Asks before an item is deleted or sold.",
                get = function()
                    return category.ask
                end,
                set = function(_, value)
                    category.ask = value
                    BagCleaner:Scan()
                end,
            },
            condition = {
                order = 5,
                type = "select",
                name = "When",
                desc = "When the items in this category get cleaned up.",
                values = BagCleaner.conditionValues,
                sorting = BagCleaner.conditionOrder,
                get = function()
                    return category.condition
                end,
                set = function(_, value)
                    category.condition = value
                    BagCleaner:Scan()
                end,
            },
            freeSlots = {
                order = 6,
                type = "range",
                name = "Free slots below",
                desc = "Cleans up once your bags have fewer free slots than this.",
                min = 1,
                max = 40,
                step = 1,
                disabled = function()
                    return category.condition ~= BagCleaner.conditionLowSpace
                end,
                get = function()
                    return category.freeSlots or 5
                end,
                set = function(_, value)
                    category.freeSlots = value
                    BagCleaner:Scan()
                end,
            },
            items = {
                order = 7,
                type = "group",
                name = "Items",
                inline = true,
                args = itemArgs(category),
            },
            addItem = {
                order = 8,
                type = "input",
                name = "Add item",
                desc = "An item ID, link or name.",
                get = function()
                    return ""
                end,
                set = function(_, value)
                    BagCleaner:AddItem(category, value)
                end,
            },
            pickFromBags = {
                order = 9,
                type = "execute",
                name = "Select from bags",
                func = function()
                    BagCleaner:OpenItemPicker(category)
                end,
            },
        },
    }
end

function BagCleaner:BuildAceCategoryArgs()
    local args = self.aceOptions.args

    for key in pairs(args) do
        if key:find("^category") then
            args[key] = nil
        end
    end

    for index, category in ipairs(self:GetCategories()) do
        args["category" .. index] = categoryGroup(category, index)
    end

    args.auctionSellSettings.args.neverSell.args = neverSellArgs()
end

function BagCleaner:GetOptions()
    local options = {
        order = 2,
        type = "group",
        name = "Bag Cleaner",
        args = {
            description = {
                type = "description",
                name = "Deletes or sells the items you pick from your bags.\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return BagCleaner.db.enabled
                end,
                set = function(_, value)
                    BagCleaner.db.enabled = value
                    BagCleaner:RefreshConfig()
                end,
            },
            announce = {
                order = 3,
                type = "toggle",
                width = "full",
                name = "Print deleted items to chat",
                desc = "Prints every deleted stack to chat.",
                get = function()
                    return BagCleaner.db.announce
                end,
                set = function(_, value)
                    BagCleaner.db.announce = value
                end,
            },
            newCategory = {
                order = 4,
                type = "input",
                name = "New category",
                desc = "Name of the new category.",
                get = function()
                    return ""
                end,
                set = function(_, value)
                    BagCleaner:AddCategory(value)
                end,
            },
            auctionSellSettings = {
                order = 5,
                type = "group",
                name = "Auction house",
                inline = true,
                args = {
                    auctionSell = {
                        order = 1,
                        type = "toggle",
                        width = "full",
                        name = "Sell items worth little on the auction house",
                        desc = "Asks at merchants whether to sell items that are worth little more on the auction house than at a vendor.",
                        get = function()
                            return BagCleaner.db.auctionSell
                        end,
                        set = function(_, value)
                            BagCleaner.db.auctionSell = value
                        end,
                    },
                    auctionSellMaxDifference = {
                        order = 2,
                        type = "range",
                        name = "Max difference (silver)",
                        desc = "How much more an item can be worth on the auction house and still be sold.",
                        min = 0,
                        max = 99,
                        step = 1,
                        disabled = function()
                            return not BagCleaner.db.auctionSell
                        end,
                        get = function()
                            return BagCleaner:GetAuctionSellDifference()
                        end,
                        set = function(_, value)
                            BagCleaner.db.auctionSellMaxDifference = value
                        end,
                    },
                    neverSell = {
                        order = 3,
                        type = "group",
                        name = "Never sell",
                        inline = true,
                        args = {},
                    },
                    addNeverSell = {
                        order = 4,
                        type = "input",
                        name = "Add item",
                        desc = "An item ID, link or name.",
                        get = function()
                            return ""
                        end,
                        set = function(_, value)
                            BagCleaner:AddNeverSell(value)
                        end,
                    },
                },
            },
        },
    }

    self.aceOptions = options
    self:BuildAceCategoryArgs()

    return options
end
