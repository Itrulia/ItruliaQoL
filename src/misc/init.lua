local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "Misc"

local Misc = ItruliaQoL:NewModule(moduleName)

Misc.AuctionHouseFilters = {
    [Enum.AuctionHouseFilter.UsableOnly] = true,
    [Enum.AuctionHouseFilter.CurrentExpansionOnly] = true,
    [Enum.AuctionHouseFilter.UpgradesOnly] = false,
    [Enum.AuctionHouseFilter.UncollectedOnly] = false,

    [Enum.AuctionHouseFilter.PoorQuality] = true,
    [Enum.AuctionHouseFilter.CommonQuality] = true,
    [Enum.AuctionHouseFilter.UncommonQuality] = true,
    [Enum.AuctionHouseFilter.RareQuality] = true,
    [Enum.AuctionHouseFilter.EpicQuality] = true,
    [Enum.AuctionHouseFilter.LegendaryQuality] = true,
    [Enum.AuctionHouseFilter.ArtifactQuality] = true,
}

local blizzardAuctionHouseFilters

local frame = CreateFrame("frame", addonName .. moduleName)
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("AUCTION_HOUSE_SHOW")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")

frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == "Blizzard_AuctionHouseUI" then
        Misc:SwapAuctionHouseDefaults()
    elseif event == "AUCTION_HOUSE_SHOW" then
        Misc:ApplyAuctionHouseFilters()
        Misc:ApplySyncedFavorites()
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
        Misc:CollectFavoritesFromBrowseResults()
    end
end)

local function GetItemKeyId(itemKey)
    return table.concat({
        itemKey.itemID or 0,
        itemKey.itemLevel or 0,
        itemKey.itemSuffix or 0,
        itemKey.battlePetSpeciesID or 0,
    }, ":")
end

function Misc:IsAuctionHouseFavoritesActive()
    return self.db and self.db.enabled and self.db.auctionHouseFavorites.enabled
end

function Misc:GetSyncedFavorites()
    local global = ItruliaQoL.db.global
    global.auctionHouseFavorites = global.auctionHouseFavorites or {}

    return global.auctionHouseFavorites
end

function Misc:StoreFavorite(itemKey, isFavorite)
    if not itemKey or not itemKey.itemID then
        return
    end

    local favorites = self:GetSyncedFavorites()
    local itemKeyId = GetItemKeyId(itemKey)

    if isFavorite then
        favorites[itemKeyId] = {
            itemID = itemKey.itemID,
            itemLevel = itemKey.itemLevel,
            itemSuffix = itemKey.itemSuffix,
            battlePetSpeciesID = itemKey.battlePetSpeciesID,
        }
    else
        favorites[itemKeyId] = nil
    end
end

function Misc:CollectFavoritesFromBrowseResults()
    if not self:IsAuctionHouseFavoritesActive() then
        return
    end

    for _, result in ipairs(C_AuctionHouse.GetBrowseResults()) do
        if C_AuctionHouse.IsFavoriteItem(result.itemKey) then
            self:StoreFavorite(result.itemKey, true)
        end
    end
end

function Misc:ApplySyncedFavorites()
    if not self:IsAuctionHouseFavoritesActive() or not C_AuctionHouse.FavoritesAreAvailable() then
        return
    end

    for _, itemKey in pairs(self:GetSyncedFavorites()) do
        if C_AuctionHouse.HasMaxFavorites() then
            return
        end

        if not C_AuctionHouse.IsFavoriteItem(itemKey) then
            C_AuctionHouse.SetFavoriteItem(itemKey, true)
        end
    end
end

hooksecurefunc(C_AuctionHouse, "SetFavoriteItem", function(itemKey, setFavorite)
    if Misc:IsAuctionHouseFavoritesActive() then
        Misc:StoreFavorite(itemKey, setFavorite)
    end
end)

function Misc:IsAuctionHouseFiltersActive()
    return self.db.enabled and self.db.auctionHouseFilters.enabled
end

function Misc:SwapAuctionHouseDefaults()
    if not AUCTION_HOUSE_DEFAULT_FILTERS then
        return
    end

    if self:IsAuctionHouseFiltersActive() then
        blizzardAuctionHouseFilters = blizzardAuctionHouseFilters or AUCTION_HOUSE_DEFAULT_FILTERS
        AUCTION_HOUSE_DEFAULT_FILTERS = self.AuctionHouseFilters
    elseif blizzardAuctionHouseFilters then
        AUCTION_HOUSE_DEFAULT_FILTERS = blizzardAuctionHouseFilters
    end
end

function Misc:ApplyAuctionHouseFilters()
    if not self:IsAuctionHouseFiltersActive() then
        return
    end

    self:SwapAuctionHouseDefaults()

    -- A frame later, so the search bar is done setting itself up for this visit.
    C_Timer.After(0, function()
        local searchBar = AuctionHouseFrame and AuctionHouseFrame.SearchBar
        local filterButton = searchBar and searchBar.FilterButton

        if not filterButton or not filterButton.GetFilters or not filterButton.ToggleFilter then
            return
        end

        local filters = filterButton:GetFilters()

        for filter, value in pairs(self.AuctionHouseFilters) do
            if (filters[filter] or false) ~= value then
                filterButton:ToggleFilter(filter)
            end
        end

        if filterButton.UpdateSelections then
            filterButton:UpdateSelections()
        end

        if filterButton.ValidateResetState then
            filterButton:ValidateResetState()
        end
    end)
end

function Misc:LoadProfile()
    local profile = ItruliaQoL.db.profile
    profile.Misc = profile.Misc or Misc:GetDefaults()
    profile.Misc.auctionHouseFavorites = profile.Misc.auctionHouseFavorites or { enabled = false }
    self.db = profile.Misc
end

function Misc:OnInitialize()
    self:LoadProfile()
end

function Misc:RefreshConfig()
    self:LoadProfile()

    self:ApplyAuctionHouseFilters()

    if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
        self:CollectFavoritesFromBrowseResults()
        self:ApplySyncedFavorites()
    end
end

function Misc:OnEnable()
    self:RefreshConfig()
end

function Misc:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions(function()
    end);
end