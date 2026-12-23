local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "Misc"
local Misc = ItruliaQoL:GetModule(moduleName)

function Misc:GetOptions(onChange)
    return {
        order = 50,
        type = "group",
        name = "Misc",
        args = {
            description = {
                type = "description",
                name = "Small tweaks that don't need a module of their own.\n\n",
                width = "full",
                order = 1,
            },
            enable = {
                order = 2,
                type = "toggle",
                width = "full",
                name = "Enable",
                get = function()
                    return Misc.db.enabled
                end,
                set = function(_, value)
                    Misc.db.enabled = value
                    Misc:RefreshConfig()
                end,
            },
            auctionHouseFilters = {
                order = 10,
                type = "toggle",
                width = "full",
                name = "Auction house filter defaults",
                desc = "Preselects 'Current expansion only' and 'Usable items only' in the auction house browse filters.",
                disabled = function()
                    return not Misc.db.enabled
                end,
                get = function()
                    return Misc.db.auctionHouseFilters.enabled
                end,
                set = function(_, value)
                    Misc.db.auctionHouseFilters.enabled = value
                    Misc:RefreshConfig()
                end,
            },
            auctionHouseFavorites = {
                order = 11,
                type = "toggle",
                width = "full",
                name = "Sync auction house favorites",
                desc = "Shares auction house favorites between all your characters. Existing favorites are added to the shared list, and only unfavoriting an item removes it everywhere.",
                disabled = function()
                    return not Misc.db.enabled
                end,
                get = function()
                    return Misc.db.auctionHouseFavorites.enabled
                end,
                set = function(_, value)
                    Misc.db.auctionHouseFavorites.enabled = value
                    Misc:RefreshConfig()
                end,
            },
        }
    }
end
