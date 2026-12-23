local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "BagCleaner"
local BagCleaner = ItruliaQoL:GetModule(moduleName)

local pickerWidth = 340
local rowHeight = 26
local visibleRows = 12
local headerHeight = 36
local padding = 8

function BagCleaner:GetBagItems()
    local items = {}
    local byId = {}

    for _, bag in ipairs(self.bagIds) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)

            if info and info.itemID then
                local entry = byId[info.itemID]

                if not entry then
                    entry = {
                        itemId = info.itemID,
                        link = info.hyperlink,
                        icon = info.iconFileID,
                        quality = info.quality,
                        name = info.hyperlink and info.hyperlink:match("%[(.-)%]") or self:GetItemName(info.itemID),
                        count = 0,
                    }

                    byId[info.itemID] = entry
                    items[#items + 1] = entry
                end

                entry.count = entry.count + (info.stackCount or 1)
            end
        end
    end

    table.sort(items, function(left, right)
        return left.name < right.name
    end)

    return items
end

local function createRow(picker, index)
    ---@class BagCleanerPickerRow : Button
    ---@field entry { itemId: number }?
    local row = CreateFrame("Button", nil, picker.list)
    PixelUtil.SetHeight(row, rowHeight)
    PixelUtil.SetPoint(row, "TOPLEFT", picker.list, "TOPLEFT", 0, -(index - 1) * rowHeight)
    PixelUtil.SetPoint(row, "TOPRIGHT", picker.list, "TOPRIGHT", 0, -(index - 1) * rowHeight)

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    PixelUtil.SetSize(row.icon, rowHeight - 4, rowHeight - 4)
    PixelUtil.SetPoint(row.icon, "LEFT", row, "LEFT", 2, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.check = row:CreateTexture(nil, "OVERLAY")
    PixelUtil.SetSize(row.check, 20, 20)
    PixelUtil.SetPoint(row.check, "RIGHT", row, "RIGHT", -2, 0)
    row.check:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])

    row.count = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    PixelUtil.SetPoint(row.count, "RIGHT", row.check, "LEFT", -4, 0)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    PixelUtil.SetPoint(row.name, "LEFT", row.icon, "RIGHT", 6, 0)
    PixelUtil.SetPoint(row.name, "RIGHT", row.count, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row:SetScript("OnEnter", function()
        if not row.entry then
            return
        end

        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(row.entry.itemId)

        local others = {}

        for _, category in ipairs(BagCleaner:GetCategoriesForItem(row.entry.itemId)) do
            if category ~= picker.category then
                others[#others + 1] = category.name
            end
        end

        if #others > 0 then
            GameTooltip:AddLine(("Also in %s."):format(table.concat(others, ", ")), 1, 0.82, 0, true)
        end

        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function()
        if row.entry and picker.category then
            BagCleaner:ToggleItem(picker.category, row.entry.itemId)
        end
    end)

    return row
end

function BagCleaner:CreateItemPicker()
    local picker = CreateFrame("frame", addonName .. "BagCleanerPicker", UIParent)
    PixelUtil.SetSize(picker, pickerWidth, headerHeight + visibleRows * rowHeight + padding * 2)
    picker:SetPoint("CENTER")
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:SetToplevel(true)
    picker:SetClampedToScreen(true)
    picker:SetMovable(true)
    picker:EnableMouse(true)
    picker:EnableMouseWheel(true)
    picker:RegisterForDrag("LeftButton")
    picker:SetScript("OnDragStart", picker.StartMoving)
    picker:SetScript("OnDragStop", picker.StopMovingOrSizing)
    picker:Hide()

    ItruliaQoL:CreateBackground(picker, 0.06, 0.06, 0.06, 0.95)
    ItruliaQoL:CreateBorder(picker, 0, 0, 0, 1)

    picker.title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PixelUtil.SetPoint(picker.title, "TOPLEFT", picker, "TOPLEFT", padding + 2, -padding - 4)
    PixelUtil.SetPoint(picker.title, "RIGHT", picker, "RIGHT", -36, 0)
    picker.title:SetJustifyH("LEFT")
    picker.title:SetWordWrap(false)

    local closeButton = CreateFrame("Button", nil, picker, "UIPanelCloseButton")
    PixelUtil.SetPoint(closeButton, "TOPRIGHT", picker, "TOPRIGHT", -2, -2)

    picker.list = CreateFrame("frame", nil, picker)
    PixelUtil.SetPoint(picker.list, "TOPLEFT", picker, "TOPLEFT", padding, -headerHeight)
    PixelUtil.SetPoint(picker.list, "BOTTOMRIGHT", picker, "BOTTOMRIGHT", -padding, padding)

    picker.empty = picker:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    picker.empty:SetPoint("CENTER", picker.list, "CENTER")
    picker.empty:SetText("Your bags are empty.")

    picker.rows = {}

    for index = 1, visibleRows do
        picker.rows[index] = createRow(picker, index)
    end

    picker.offset = 0

    picker:SetScript("OnMouseWheel", function(_, delta)
        local maxOffset = math.max(0, #(picker.items or {}) - visibleRows)

        picker.offset = math.min(maxOffset, math.max(0, picker.offset - delta))
        BagCleaner:RenderItemPicker()
    end)

    tinsert(UISpecialFrames, picker:GetName())

    self.picker = picker

    return picker
end

function BagCleaner:RenderItemPicker()
    local picker = self.picker
    local items = picker.items or {}

    picker.empty:SetShown(#items == 0)

    for index, row in ipairs(picker.rows) do
        local entry = items[picker.offset + index]

        row.entry = entry

        if entry then
            local inCategory = picker.category and picker.category.items and picker.category.items[entry.itemId] or false
            local inAny = self:GetCategoryForItem(entry.itemId) ~= nil
            local red, green, blue = C_Item.GetItemQualityColor(entry.quality or 1)

            row.icon:SetTexture(entry.icon or self:GetItemIcon(entry.itemId))
            row.name:SetText(entry.name)
            row.name:SetTextColor(red, green, blue)
            row.count:SetText(entry.count > 1 and entry.count or "")
            row.check:SetShown(inAny)
            row.check:SetDesaturated(not inCategory)
            row.check:SetAlpha(inCategory and 1 or 0.4)
            row:Show()
        else
            row:Hide()
        end
    end
end

function BagCleaner:RefreshItemPicker()
    local picker = self.picker

    if not picker or not picker:IsShown() then
        return
    end

    if not self:HasCategory(picker.category) then
        picker:Hide()

        return
    end

    picker.items = self:GetBagItems()
    picker.offset = math.min(picker.offset, math.max(0, #picker.items - visibleRows))
    picker.title:SetText(("Add to %s"):format(picker.category.name))

    self:RenderItemPicker()
end

function BagCleaner:OpenItemPicker(category)
    local picker = self.picker or self:CreateItemPicker()

    if picker:IsShown() and picker.category == category then
        picker:Hide()

        return
    end

    picker.category = category
    picker.offset = 0
    picker:Show()
    picker:Raise()

    self:RefreshItemPicker()
end
