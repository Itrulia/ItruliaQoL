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
        desc = "Drop an item here, or click while holding one. Clicking with an empty cursor opens a list of your bag items.",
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
                desc = "Sell at vendor sells the items the next time you open a merchant. Items without a sell price are left alone.",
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
                desc = "Shows a prompt for each item before it is deleted or sold. Choosing Keep stops the prompts for that item until you reload.",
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
                desc = "Low bag space only deletes enough stacks to get back to the free slot threshold, cheapest first.",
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
                desc = "Only free slots in your regular bags count. Quivers, ammo pouches, soul bags and the reagent bag are ignored, and only stacks in regular bags are deleted to make room.",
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
                desc = "An item ID, an item link (shift-click an item into the box) or the name of an item you have seen this session.",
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
end

function BagCleaner:GetOptions()
    local options = {
        order = 2,
        type = "group",
        name = "Bag Cleaner",
        args = {
            description = {
                type = "description",
                name = "Deletes the items in your categories from your bags and reagent bag, either always or only when bag space runs low, and either right away or after asking you. The game only allows deleting items on a key press or a click into the world, so they are deleted on your next one. Your bank is never touched.\n\n",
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
        },
    }

    self.aceOptions = options
    self:BuildAceCategoryArgs()

    return options
end
