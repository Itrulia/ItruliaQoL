local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "Consumables"
local Consumables = ItruliaQoL:GetModule(moduleName)

local pickerWidth = 340
local rowHeight = 26
local visibleRows = 14
local headerHeight = 36
local padding = 8

---@class ConsumablePickerEntry
---@field header string?
---@field itemId number?

function Consumables:GetPickerEntries()
    local entries = {}

    for _, group in ipairs(self.groups) do
        entries[#entries + 1] = { header = group.label }

        for _, entry in ipairs(group.items) do
            entries[#entries + 1] = { itemId = entry.itemId }
        end
    end

    return entries
end

local function createRow(picker, index)
    ---@class ConsumablePickerRow : Button
    ---@field entry ConsumablePickerEntry?
    local row = CreateFrame("Button", nil, picker.list)
    PixelUtil.SetHeight(row, rowHeight)
    PixelUtil.SetPoint(row, "TOPLEFT", picker.list, "TOPLEFT", 0, -(index - 1) * rowHeight)
    PixelUtil.SetPoint(row, "TOPRIGHT", picker.list, "TOPRIGHT", 0, -(index - 1) * rowHeight)

    row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.highlight:SetAllPoints()
    row.highlight:SetColorTexture(1, 1, 1, 0.08)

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
    PixelUtil.SetPoint(row.name, "RIGHT", row.count, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row:SetScript("OnEnter", function()
        local entry = row.entry

        if not entry or not entry.itemId then
            return
        end

        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(entry.itemId)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function()
        local entry = row.entry

        if entry and entry.itemId then
            Consumables:ToggleItem(entry.itemId, picker.column)
        end
    end)

    return row
end

function Consumables:CreateItemPicker()
    ---@class ConsumablePicker : Frame
    ---@field column number?
    ---@field entries ConsumablePickerEntry[]?
    ---@field refreshQueued boolean
    local picker = CreateFrame("frame", addonName .. "ConsumablesPicker", UIParent)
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

    picker.rows = {}

    for index = 1, visibleRows do
        picker.rows[index] = createRow(picker, index)
    end

    picker.offset = 0
    picker.refreshQueued = false

    picker:SetScript("OnShow", function()
        picker:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    end)
    picker:SetScript("OnHide", function()
        picker:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
    end)
    picker:SetScript("OnEvent", function()
        if picker.refreshQueued then
            return
        end

        picker.refreshQueued = true

        C_Timer.After(0.2, function()
            picker.refreshQueued = false
            Consumables:RefreshItemPicker()
        end)
    end)

    picker:SetScript("OnMouseWheel", function(_, delta)
        local maxOffset = math.max(0, #(picker.entries or {}) - visibleRows)

        picker.offset = math.min(maxOffset, math.max(0, picker.offset - delta * 3))
        Consumables:RenderItemPicker()
    end)

    tinsert(UISpecialFrames, picker:GetName())

    self.picker = picker

    return picker
end

function Consumables:RenderItemPicker()
    local picker = self.picker
    local entries = picker.entries or {}

    for index, row in ipairs(picker.rows) do
        local entry = entries[picker.offset + index]

        row.entry = entry
        row.name:ClearAllPoints()
        PixelUtil.SetPoint(row.name, "RIGHT", row.count, "LEFT", -6, 0)

        if entry and entry.header then
            PixelUtil.SetPoint(row.name, "LEFT", row, "LEFT", 2, 0)
            row.name:SetText(entry.header)
            row.name:SetTextColor(1, 0.82, 0)
            row.icon:Hide()
            row.check:Hide()
            row.count:SetText("")
            row.highlight:Hide()
            row:Show()
        elseif entry and entry.itemId then
            local itemId = entry.itemId
            local quality = C_Item.GetItemQualityByID(itemId)
            local red, green, blue = C_Item.GetItemQualityColor(quality or 1)
            local count = C_Item.GetItemCount(itemId) or 0

            PixelUtil.SetPoint(row.name, "LEFT", row.icon, "RIGHT", 6, 0)
            row.icon:SetTexture(self:GetItemIcon(itemId))
            row.icon:Show()
            row.name:SetText(self:GetItemName(itemId))
            row.name:SetTextColor(red, green, blue)
            row.count:SetText(count > 0 and count or "")
            row.check:SetShown(self:HasItem(itemId))
            row.highlight:Show()
            row:Show()
        else
            row:Hide()
        end
    end
end

function Consumables:RefreshItemPicker()
    local picker = self.picker

    if not picker or not picker:IsShown() then
        return
    end

    picker.entries = self:GetPickerEntries()
    picker.offset = math.min(picker.offset, math.max(0, #picker.entries - visibleRows))

    if picker.column and picker.column <= #self:GetColumns() then
        picker.title:SetText(("Add to column %d"):format(picker.column))
    else
        picker.title:SetText("Add to a new column")
    end

    self:RenderItemPicker()
end

function Consumables:OpenItemPicker(columnIndex)
    local picker = self.picker or self:CreateItemPicker()

    if picker:IsShown() and picker.column == columnIndex then
        picker:Hide()

        return
    end

    for _, itemId in ipairs(self:GetCatalogItems()) do
        C_Item.RequestLoadItemDataByID(itemId)
    end

    picker.column = columnIndex
    picker.offset = 0
    picker:Show()
    picker:Raise()

    self:RefreshItemPicker()
end
