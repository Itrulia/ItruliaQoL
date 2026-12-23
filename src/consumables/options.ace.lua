local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "Consumables"
local Consumables = ItruliaQoL:GetModule(moduleName)

local crop = (1 - 1 / 1.3) / 2
local iconCoords = { crop, 1 - crop, crop, 1 - crop }
local plusIcon = [[Interface\Buttons\UI-PlusButton-Up]]

local function addSlot(order, columnIndex, name, desc)
    return {
        order = order,
        type = "execute",
        name = name,
        desc = desc,
        dialogControl = "ItruliaMacroIcon",
        image = plusIcon,
        imageWidth = 36,
        imageHeight = 36,
        func = function()
            Consumables:AddItemToColumn(columnIndex)
        end,
    }
end

local function columnArgs(columnIndex, column)
    local args = {}

    for index, itemId in ipairs(column) do
        args["item" .. itemId] = {
            order = index,
            type = "execute",
            name = function()
                return Consumables:GetItemName(itemId)
            end,
            desc = Consumables.itemIconTooltip,
            dialogControl = "ItruliaDragIcon",
            image = Consumables:GetItemIcon(itemId),
            imageCoords = iconCoords,
            imageWidth = 36,
            imageHeight = 36,
            func = function(_, action)
                if action == "DragStart" then
                    Consumables:StartItemDrag(itemId)
                else
                    Consumables:OnItemIconClick(itemId)
                end
            end,
        }
    end

    args.addItem = addSlot(10000, columnIndex, "Add", "Drop an item here to put it at the end of this column, or click to pick one from the list.")

    return args
end

function Consumables:BuildAceColumnArgs()
    local args = {}
    local columns = self:GetColumns()

    for columnIndex, column in ipairs(columns) do
        args["column" .. columnIndex] = {
            order = columnIndex,
            type = "group",
            name = ("Column %d"):format(columnIndex),
            inline = true,
            args = columnArgs(columnIndex, column),
        }
    end

    args.newColumn = addSlot(10000, #columns + 1, "New column", "Drop an item here to start a new column with it, or click to pick one from the list.")

    self.aceOptions.args.items.args = args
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
            return Consumables.db[key]
        end,
        set = function(_, value)
            Consumables.db[key] = value
            onChange()
        end,
    }
end

function Consumables:GetOptions(onChange)
    local options = {
        order = 2,
        type = "group",
        name = "Consumables",
        args = {
            description = {
                type = "description",
                name = "Tracks your consumables and whether their buffs are active. Each column under Items is a column on the bar, its items top to bottom. Drag an item onto another to move it there.\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return Consumables.db.enabled
                end,
                set = function(_, value)
                    Consumables.db.enabled = value
                    Consumables:RefreshConfig()
                end,
            },
            displaySettings = {
                order = 3,
                type = "group",
                name = "",
                inline = true,
                args = {
                    showLabels = {
                        order = 1,
                        type = "toggle",
                        name = "Show labels",
                        desc = "Shows the item name and its buff status next to each icon. Off shows icons only.",
                        get = function()
                            return Consumables.db.showLabels
                        end,
                        set = function(_, value)
                            Consumables.db.showLabels = value
                            onChange()
                        end,
                    },
                    iconPosition = {
                        order = 2,
                        type = "select",
                        name = "Icon position",
                        desc = "Which side of the labels the icon sits on.",
                        values = Consumables.iconPositionValues,
                        sorting = Consumables.iconPositionOrder,
                        get = function()
                            return Consumables.db.iconPosition
                        end,
                        set = function(_, value)
                            Consumables.db.iconPosition = value
                            onChange()
                        end,
                    },
                    iconSize = barRange(3, "iconSize", "Icon size", nil, 16, 64, onChange),
                    textWidth = barRange(4, "textWidth", "Label width", "Width of the item name and status. Longer names are cut off.", 40, 300, onChange),
                    spacing = barRange(5, "spacing", "Row spacing", "Gap between the items of a column.", 0, 20, onChange),
                    columnSpacing = barRange(6, "columnSpacing", "Column spacing", "Gap between the columns.", 0, 40, onChange),
                    expiringMinutes = barRange(7, "expiringMinutes", "Expiring below (minutes)", "Buffs count as about to run out below this.", 1, 30, onChange),
                },
            },
            fontSettings = {
                type = "group",
                name = "",
                order = 3.5,
                inline = true,
                args = ItruliaQoL:createFontOptions(function() return Consumables.db.font end, function()
                    onChange()
                end),
            },
            weaponSlot = {
                order = 4,
                type = "select",
                name = "Weapon",
                desc = "The weapon that oils and stones go on.",
                values = Consumables.weaponSlotValues,
                sorting = Consumables.weaponSlotOrder,
                get = function()
                    return Consumables.db.weaponSlot or 16
                end,
                set = function(_, value)
                    Consumables.db.weaponSlot = value
                    onChange()
                end,
            },
            addItem = {
                order = 5,
                type = "input",
                name = "Add item",
                desc = "An item ID, link or name. It goes to the end of the last column.",
                get = function()
                    return ""
                end,
                set = function(_, value)
                    Consumables:AddItem(value)
                end,
            },
            items = {
                order = 6,
                type = "group",
                name = "Items",
                inline = true,
                args = {},
            },
        },
    }

    self.aceOptions = options
    self:BuildAceColumnArgs()

    return options
end