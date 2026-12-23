local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "GearSwap"
local GearSwap = ItruliaQoL:GetModule(moduleName)

local crop = (1 - 1 / 1.3) / 2
local iconCoords = { crop, 1 - crop, crop, 1 - crop }
local plusIcon = [[Interface\Buttons\UI-PlusButton-Up]]

local listNames = {
    blacklist = "Blacklist",
    whitelist = "Whitelist",
}

local listModes = {
    blacklist = GearSwap.filterBlacklist,
    whitelist = GearSwap.filterWhitelist,
}

local function itemArgs(listKey)
    local args = {}

    for index, itemId in ipairs(GearSwap:GetSortedListItems(listKey)) do
        args["item" .. itemId] = {
            order = index,
            type = "execute",
            name = function()
                return GearSwap:GetItemName(itemId)
            end,
            desc = "Click to remove.",
            dialogControl = "ItruliaMacroIcon",
            image = GearSwap:GetItemIcon(itemId),
            imageCoords = iconCoords,
            imageWidth = 36,
            imageHeight = 36,
            func = function()
                GearSwap:RemoveListItem(listKey, itemId)
            end,
        }
    end

    args.addItem = {
        order = 10000,
        type = "execute",
        name = "Add",
        desc = "Drop an item here, or click while holding one.",
        dialogControl = "ItruliaMacroIcon",
        image = plusIcon,
        imageWidth = 36,
        imageHeight = 36,
        func = function()
            GearSwap:AddListItemFromCursor(listKey)
        end,
    }

    return args
end

local function listGroup(listKey, order)
    return {
        order = order,
        type = "group",
        name = listNames[listKey],
        inline = true,
        hidden = function()
            return GearSwap.db.filterMode ~= listModes[listKey]
        end,
        args = {
            items = {
                order = 1,
                type = "group",
                name = "",
                inline = true,
                args = itemArgs(listKey),
            },
            addItem = {
                order = 2,
                type = "input",
                name = "Add item",
                desc = "An item ID, link or name.",
                get = function()
                    return ""
                end,
                set = function(_, value)
                    GearSwap:AddListItem(listKey, value)
                end,
            },
        },
    }
end

function GearSwap:BuildAceListArgs()
    local args = self.aceOptions.args.filterSettings.args

    args.blacklist = listGroup("blacklist", 2)
    args.whitelist = listGroup("whitelist", 3)
end

function GearSwap:GetOptions(onChange)
    local slotValues = {}
    local slotOrder = {}

    for index, slotInfo in ipairs(self.slots) do
        slotValues[slotInfo.id] = slotInfo.label
        slotOrder[index] = slotInfo.id
    end

    local options = {
        order = 2,
        type = "group",
        name = "Gear Swap",
        args = {
            description = {
                type = "description",
                name = "A bar of your equipped items with a flyout to swap in items from your bags.\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return GearSwap.db.enabled
                end,
                set = function(_, value)
                    GearSwap.db.enabled = value
                    GearSwap:RefreshConfig()
                end,
            },
            slots = {
                order = 3,
                type = "multiselect",
                dialogControl = "ItruliaMultiselect",
                arg = slotOrder,
                name = "Slots",
                values = slotValues,
                get = function(_, slotId)
                    return GearSwap.db.slots[slotId]
                end,
                set = function(_, slotId, value)
                    GearSwap.db.slots[slotId] = value or nil
                    onChange()
                end,
            },
            displaySettings = {
                order = 4,
                type = "group",
                name = "",
                inline = true,
                args = {
                    orientation = {
                        order = 1,
                        type = "select",
                        name = "Bar direction",
                        values = GearSwap.orientationValues,
                        sorting = GearSwap.orientationOrder,
                        get = function()
                            return GearSwap.db.orientation
                        end,
                        set = function(_, value)
                            GearSwap.db.orientation = value
                            onChange()
                        end,
                    },
                    flyoutDirection = {
                        order = 2,
                        type = "select",
                        name = "Flyout direction",
                        values = GearSwap.directionValues,
                        sorting = GearSwap.directionOrder,
                        get = function()
                            return GearSwap.db.flyoutDirection
                        end,
                        set = function(_, value)
                            GearSwap.db.flyoutDirection = value
                            onChange()
                        end,
                    },
                    openOn = {
                        order = 3,
                        type = "select",
                        name = "Open flyout",
                        values = GearSwap.openValues,
                        sorting = GearSwap.openOrder,
                        get = function()
                            return GearSwap.db.openOn
                        end,
                        set = function(_, value)
                            GearSwap.db.openOn = value
                        end,
                    },
                    iconSize = {
                        order = 4,
                        type = "range",
                        name = "Icon size",
                        min = 16,
                        max = 64,
                        step = 1,
                        get = function()
                            return GearSwap.db.iconSize
                        end,
                        set = function(_, value)
                            GearSwap.db.iconSize = value
                            onChange()
                        end,
                    },
                    flyoutIconSize = {
                        order = 4.5,
                        type = "range",
                        name = "Flyout icon size",
                        desc = "Size of the items in the flyout that opens over a slot.",
                        min = 16,
                        max = 64,
                        step = 1,
                        get = function()
                            return GearSwap:GetFlyoutIconSize()
                        end,
                        set = function(_, value)
                            GearSwap.db.flyoutIconSize = value
                            onChange()
                        end,
                    },
                    spacing = {
                        order = 5,
                        type = "range",
                        name = "Spacing",
                        min = 0,
                        max = 20,
                        step = 1,
                        get = function()
                            return GearSwap.db.spacing
                        end,
                        set = function(_, value)
                            GearSwap.db.spacing = value
                            onChange()
                        end,
                    },
                    itemsPerLine = {
                        order = 6,
                        type = "range",
                        name = "Flyout items per line",
                        desc = "Items past this number start a new line next to the first one.",
                        min = 1,
                        max = 20,
                        step = 1,
                        get = function()
                            return GearSwap.db.itemsPerLine
                        end,
                        set = function(_, value)
                            GearSwap.db.itemsPerLine = value
                            onChange()
                        end,
                    },
                    showCooldownNumbers = {
                        order = 7,
                        type = "toggle",
                        name = "Show cooldown numbers",
                        get = function()
                            return GearSwap.db.showCooldownNumbers
                        end,
                        set = function(_, value)
                            GearSwap.db.showCooldownNumbers = value
                            onChange()
                        end,
                    },
                },
            },
            filterSettings = {
                order = 5,
                type = "group",
                name = "Item filter",
                inline = true,
                args = {
                    filterMode = {
                        order = 1,
                        type = "select",
                        name = "Filter",
                        desc = "Alt-click an item in the flyout to hide it.",
                        width = "double",
                        values = GearSwap.filterValues,
                        sorting = GearSwap.filterOrder,
                        get = function()
                            return GearSwap.db.filterMode
                        end,
                        set = function(_, value)
                            GearSwap.db.filterMode = value
                            GearSwap:RefreshFlyout()
                        end,
                    },
                },
            },
        },
    }

    self.aceOptions = options
    self:BuildAceListArgs()

    return options
end
