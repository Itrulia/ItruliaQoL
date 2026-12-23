local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "BagCleaner"
local BagCleaner = ItruliaQoL:GetModule(moduleName)

local waylaidCrates = {
    248682, 248683, 248684, 248685,
    248686, 248687, 248688, 248689,
    248690, 248691, 248692, 248693, 248694,
    248695, 248696, 248697, 248698, 248699,
    248702, 248703, 248704,
    248705, 248706, 248707,
    248708, 248709, 248710,
    248711, 248712, 248713,
}

local function toSet(itemIds)
    local set = {}

    for _, itemId in ipairs(itemIds) do
        set[itemId] = true
    end

    return set
end

function BagCleaner:GetDefaults()
    return {
        enabled = false,
        announce = true,
        auctionSell = false,
        auctionSellMaxDifference = 10,
        auctionSellKeep = {},
        neverSell = {},
        categories = {
            {
                name = "Waylaid Crates",
                action = BagCleaner.actionDelete,
                condition = BagCleaner.conditionAlways,
                freeSlots = 5,
                items = toSet(waylaidCrates),
            },
        },
    }
end
