local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "BagCleaner"
local BagCleaner = ItruliaQoL:GetModule(moduleName)

local dialogWidth = 300
local rowHeight = 26
local visibleRows = 10
local headerHeight = 58
local footerHeight = 40
local padding = 8

BagCleaner.auctionSellDefaultDifference = 10

---@class BagCleanerSale
---@field link string
---@field itemId number
---@field icon number?
---@field quality number?
---@field name string
---@field vendorPrice number
---@field auctionPrice number
---@field count number

local function formatMoney(copper)
    return C_CurrencyInfo.GetCoinTextureString(copper)
end

function BagCleaner:GetAuctionSellDifference()
    return self.db.auctionSellMaxDifference or self.auctionSellDefaultDifference
end

function BagCleaner:GetAuctionSellKept()
    self.db.auctionSellKeep = self.db.auctionSellKeep or {}

    return self.db.auctionSellKeep
end

function BagCleaner:IsAuctionSellKept(itemId)
    return self:GetAuctionSellKept()[itemId] or false
end

function BagCleaner:ToggleAuctionSellKept(itemId)
    local kept = self:GetAuctionSellKept()

    kept[itemId] = not kept[itemId] or nil
end

function BagCleaner:GetNeverSell()
    self.db.neverSell = self.db.neverSell or {}

    return self.db.neverSell
end

function BagCleaner:IsNeverSell(itemId)
    return self:GetNeverSell()[itemId] or false
end

function BagCleaner:GetSortedNeverSell()
    return self:GetSortedItems({ items = self:GetNeverSell() })
end

function BagCleaner:AddNeverSell(value)
    local itemId = ItruliaQoL:ResolveItemId(value)

    if not itemId then
        ItruliaQoL:Print("|cffff0000Unknown item:|r " .. tostring(value))

        return false
    end

    self:GetNeverSell()[itemId] = true
    self:GetAuctionSellKept()[itemId] = nil

    C_Item.RequestLoadItemDataByID(itemId)
    self:NotifyOptionsChanged()
    self:RefreshAuctionSales()

    return true
end

function BagCleaner:RemoveNeverSell(itemId)
    self:GetNeverSell()[itemId] = nil
    self:NotifyOptionsChanged()
end

function BagCleaner:AddNeverSellFromCursor()
    local cursorType, itemId = GetCursorInfo()

    if cursorType == "item" and itemId then
        ClearCursor()
        self:AddNeverSell(itemId)
    end
end

function BagCleaner:EvaluateAuctionSale(info)
    local vendorPrice = select(11, C_Item.GetItemInfo(info.hyperlink))

    if not vendorPrice or vendorPrice <= 0 then
        return nil
    end

    local auctionPrice = ItruliaQoL:GetAuctionPrice(info.itemID)

    if type(auctionPrice) ~= "number" or auctionPrice - vendorPrice > self:GetAuctionSellDifference() * 100 then
        return nil
    end

    ---@type BagCleanerSale
    local entry = {
        link = info.hyperlink,
        itemId = info.itemID,
        icon = info.iconFileID,
        quality = info.quality,
        name = info.hyperlink:match("%[(.-)%]") or self:GetItemName(info.itemID),
        vendorPrice = vendorPrice,
        auctionPrice = auctionPrice,
        count = 0,
    }

    return entry
end

function BagCleaner:GetAuctionSales()
    local entries = {}
    local byLink = {}

    for _, bag in ipairs(self.bagIds) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local eligible = info and info.itemID and info.hyperlink and not info.isLocked and not info.isBound
                and not info.hasNoValue and not self:GetCategoryForItem(info.itemID) and not self:IsNeverSell(info.itemID)
                and not self:IsSlotSold(bag, slot)

            if eligible then
                local entry = byLink[info.hyperlink]

                if entry == nil then
                    entry = self:EvaluateAuctionSale(info) or false
                    byLink[info.hyperlink] = entry

                    if entry then
                        entries[#entries + 1] = entry
                    end
                end

                if entry then
                    entry.count = entry.count + (info.stackCount or 1)
                end
            end
        end
    end

    table.sort(entries, function(left, right)
        return left.name < right.name
    end)

    return entries
end

local function createRow(dialog, index)
    ---@class BagCleanerSaleRow : Button
    ---@field entry BagCleanerSale?
    local row = CreateFrame("Button", nil, dialog.list)
    PixelUtil.SetHeight(row, rowHeight)
    PixelUtil.SetPoint(row, "TOPLEFT", dialog.list, "TOPLEFT", 0, -(index - 1) * rowHeight)
    PixelUtil.SetPoint(row, "TOPRIGHT", dialog.list, "TOPRIGHT", 0, -(index - 1) * rowHeight)

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)

    row.box = row:CreateTexture(nil, "ARTWORK")
    PixelUtil.SetSize(row.box, 22, 22)
    PixelUtil.SetPoint(row.box, "LEFT", row, "LEFT", 0, 0)
    row.box:SetTexture([[Interface\Buttons\UI-CheckBox-Up]])

    row.check = row:CreateTexture(nil, "OVERLAY")
    row.check:SetAllPoints(row.box)
    row.check:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])

    row.icon = row:CreateTexture(nil, "ARTWORK")
    PixelUtil.SetSize(row.icon, rowHeight - 4, rowHeight - 4)
    PixelUtil.SetPoint(row.icon, "LEFT", row.box, "RIGHT", 4, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.price = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    PixelUtil.SetPoint(row.price, "RIGHT", row, "RIGHT", -2, 0)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    PixelUtil.SetPoint(row.name, "LEFT", row.icon, "RIGHT", 6, 0)
    PixelUtil.SetPoint(row.name, "RIGHT", row.price, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row:SetScript("OnEnter", function()
        local entry = row.entry

        if not entry then
            return
        end

        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(entry.link)
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Vendor price", formatMoney(entry.vendorPrice), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine("Auction house price", formatMoney(entry.auctionPrice), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Right-click to never sell this item.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(_, mouseButton)
        local entry = row.entry

        if not entry then
            return
        end

        if mouseButton == "RightButton" then
            GameTooltip:Hide()
            BagCleaner:AddNeverSell(entry.itemId)

            return
        end

        BagCleaner:ToggleAuctionSellKept(entry.itemId)
        BagCleaner:RenderAuctionSales()
    end)

    return row
end

function BagCleaner:CreateAuctionSales()
    ---@class BagCleanerSaleDialog : Frame
    ---@field entries BagCleanerSale[]?
    local dialog = CreateFrame("frame", addonName .. "BagCleanerAuctionSell", UIParent)
    PixelUtil.SetSize(dialog, dialogWidth, headerHeight + visibleRows * rowHeight + footerHeight + padding * 2)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetToplevel(true)
    dialog:SetClampedToScreen(true)
    dialog:EnableMouse(true)
    dialog:EnableMouseWheel(true)
    dialog:Hide()

    ItruliaQoL:CreateBackground(dialog, 0.06, 0.06, 0.06, 0.95)
    ItruliaQoL:CreateBorder(dialog, 0, 0, 0, 1)

    dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PixelUtil.SetPoint(dialog.title, "TOPLEFT", dialog, "TOPLEFT", padding + 2, -padding - 4)
    dialog.title:SetText("Sell to vendor?")

    dialog.subtitle = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    PixelUtil.SetPoint(dialog.subtitle, "TOPLEFT", dialog.title, "BOTTOMLEFT", 0, -6)
    PixelUtil.SetPoint(dialog.subtitle, "RIGHT", dialog, "RIGHT", -padding - 2, 0)
    dialog.subtitle:SetJustifyH("LEFT")

    local closeButton = CreateFrame("Button", nil, dialog, "UIPanelCloseButton")
    PixelUtil.SetPoint(closeButton, "TOPRIGHT", dialog, "TOPRIGHT", -2, -2)

    dialog.list = CreateFrame("frame", nil, dialog)
    PixelUtil.SetPoint(dialog.list, "TOPLEFT", dialog, "TOPLEFT", padding, -headerHeight)
    PixelUtil.SetPoint(dialog.list, "BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -padding, padding + footerHeight)

    dialog.sellButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
    PixelUtil.SetSize(dialog.sellButton, 90, 24)
    PixelUtil.SetPoint(dialog.sellButton, "BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -padding, padding + 4)
    dialog.sellButton:SetText("Sell")
    dialog.sellButton:SetScript("OnClick", function()
        local links = {}

        for _, entry in ipairs(dialog.entries or {}) do
            if not BagCleaner:IsAuctionSellKept(entry.itemId) then
                links[entry.link] = true
            end
        end

        dialog:Hide()
        BagCleaner:QueueAuctionSales(links)
    end)

    local cancelButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
    PixelUtil.SetSize(cancelButton, 90, 24)
    PixelUtil.SetPoint(cancelButton, "RIGHT", dialog.sellButton, "LEFT", -6, 0)
    cancelButton:SetText(CANCEL)
    cancelButton:SetScript("OnClick", function()
        dialog:Hide()
    end)

    dialog.total = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    PixelUtil.SetPoint(dialog.total, "LEFT", dialog, "BOTTOMLEFT", padding + 2, padding + 16)
    PixelUtil.SetPoint(dialog.total, "RIGHT", cancelButton, "LEFT", -6, 0)
    dialog.total:SetJustifyH("LEFT")
    dialog.total:SetWordWrap(false)

    dialog.rows = {}

    for index = 1, visibleRows do
        dialog.rows[index] = createRow(dialog, index)
    end

    dialog.offset = 0

    dialog:SetScript("OnMouseWheel", function(_, delta)
        local maxOffset = math.max(0, #(dialog.entries or {}) - visibleRows)

        dialog.offset = math.min(maxOffset, math.max(0, dialog.offset - delta))
        BagCleaner:RenderAuctionSales()
    end)

    tinsert(UISpecialFrames, dialog:GetName())

    self.auctionDialog = dialog

    return dialog
end

function BagCleaner:RenderAuctionSales()
    local dialog = self.auctionDialog

    if not dialog then
        return
    end

    local entries = dialog.entries or {}
    local total = 0

    for _, entry in ipairs(entries) do
        if not self:IsAuctionSellKept(entry.itemId) then
            total = total + entry.vendorPrice * entry.count
        end
    end

    dialog.subtitle:SetText("Untick to keep. Right-click to never sell.")
    dialog.total:SetText(("Total: %s"):format(formatMoney(total)))
    dialog.sellButton:SetEnabled(total > 0)

    for index, row in ipairs(dialog.rows) do
        local entry = entries[dialog.offset + index]

        row.entry = entry

        if entry then
            local selected = not self:IsAuctionSellKept(entry.itemId)
            local red, green, blue = C_Item.GetItemQualityColor(entry.quality or 1)

            row.check:SetShown(selected)
            row.icon:SetTexture(entry.icon or self:GetItemIcon(entry.itemId))
            row.icon:SetDesaturated(not selected)
            row.name:SetText(entry.count > 1 and ("%s x%d"):format(entry.name, entry.count) or entry.name)
            row.name:SetTextColor(red, green, blue)
            row.name:SetAlpha(selected and 1 or 0.5)
            row.price:SetText(formatMoney(entry.vendorPrice * entry.count))
            row.price:SetAlpha(selected and 1 or 0.5)
            row:Show()
        else
            row:Hide()
        end
    end
end

function BagCleaner:RefreshAuctionSales()
    local dialog = self.auctionDialog

    if not dialog or not dialog:IsShown() then
        return
    end

    dialog.entries = self:GetAuctionSales()

    if #dialog.entries == 0 then
        dialog:Hide()

        return
    end

    dialog.offset = math.min(dialog.offset, math.max(0, #dialog.entries - visibleRows))

    self:RenderAuctionSales()
end

function BagCleaner:OpenAuctionSales()
    if not self.db.auctionSell or not self.merchantOpen or InCombatLockdown() or UnitIsDeadOrGhost("player") then
        return
    end

    local entries = self:GetAuctionSales()

    if #entries == 0 then
        return
    end

    local dialog = self.auctionDialog or self:CreateAuctionSales()

    dialog.entries = entries
    dialog.offset = 0

    dialog:ClearAllPoints()

    if MerchantFrame then
        dialog:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 8, 0)
    else
        dialog:SetPoint("CENTER")
    end

    dialog:Show()
    dialog:Raise()

    self:RenderAuctionSales()
end

function BagCleaner:HideAuctionSales()
    if self.auctionDialog then
        self.auctionDialog:Hide()
    end
end
