local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "Consumables"

local LSM = ItruliaQoL.LSM
local LEM = ItruliaQoL.LEM
local E = ItruliaQoL.E

local Consumables = ItruliaQoL:NewModule(moduleName)

Consumables.iconPositionValues = {
    LEFT = "Left",
    RIGHT = "Right",
}
Consumables.iconPositionOrder = { "LEFT", "RIGHT" }

Consumables.weaponSlotValues = {
    [16] = "Main hand",
    [17] = "Off hand",
}
Consumables.weaponSlotOrder = { 16, 17 }

local iconCrop = { 0.08, 0.92, 0.08, 0.92 }
local labelGap = 6
local titleSizeOffset = -2

local statusColors = {
    missing = { 1, 0.3, 0.3 },
    expiring = { 1, 0.82, 0 },
    ok = { 0.6, 1, 0.6 },
}

local itemSpellIds = {}
local ticker = nil

local auraProbeSpellId = 17626

local function isInCombat()
    if InCombatLockdown() then
        return true
    end

    local affectingCombat = UnitAffectingCombat("player")

    return canaccessvalue(affectingCombat) and affectingCombat or false
end

local function formatRemaining(seconds)
    if seconds >= 3600 then
        return ("%dh"):format(math.floor(seconds / 3600))
    end

    if seconds >= 60 then
        return ("%dm"):format(math.floor(seconds / 60))
    end

    return ("%ds"):format(math.max(0, math.floor(seconds)))
end

local function findAura(spellId)
    if not spellId then
        return nil
    end

    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellId)

    if not ok or not aura or not canaccessvalue(aura) or not canaccessvalue(aura.expirationTime) then
        return nil
    end

    return aura.expirationTime
end

function Consumables:GetItemName(itemId)
    return C_Item.GetItemNameByID(itemId) or ("Item " .. itemId)
end

function Consumables:GetItemIcon(itemId)
    return C_Item.GetItemIconByID(itemId) or 134400
end

function Consumables:GetItemBuffSpellId(itemId)
    local buffSpellId = self:GetBuffSpellId(itemId) or itemSpellIds[itemId]

    if buffSpellId then
        return buffSpellId
    end

    local _, spellId = C_Item.GetItemSpell(itemId)

    if spellId then
        itemSpellIds[itemId] = spellId
    else
        C_Item.RequestLoadItemDataByID(itemId)
    end

    return spellId
end

function Consumables:FindFoodBuff()
    local latest = nil

    for spellId in pairs(self:GetFoodBuffSpells()) do
        local expirationTime = findAura(spellId)

        if expirationTime and (not latest or expirationTime > latest) then
            latest = expirationTime
        end
    end

    return latest
end

function Consumables:HasFoodBuff()
    return self:FindFoodBuff() ~= nil
end

function Consumables:ReadBuff(itemId, weaponSlot)
    local group = self:GetGroup(itemId)

    if group and group.buff == self.buffWeapon then
        local info = C_PaperDollInfo.GetTemporaryEnchantmentInfo(weaponSlot)
        local remaining = info and info.remainingTimeMs

        if remaining and canaccessvalue(remaining) then
            return true, GetTime() + remaining / 1000
        end

        return false, 0
    end

    local expirationTime

    if group and group.buff == self.buffFood then
        expirationTime = self:FindFoodBuff()
    else
        expirationTime = findAura(self:GetItemBuffSpellId(itemId))
    end

    if expirationTime then
        return true, expirationTime
    end

    return false, 0
end

function Consumables:GetColumns()
    self.db.columns = self.db.columns or {}

    return self.db.columns
end

function Consumables:FindItem(itemId)
    for columnIndex, column in ipairs(self:GetColumns()) do
        for rowIndex, existing in ipairs(column) do
            if existing == itemId then
                return columnIndex, rowIndex
            end
        end
    end

    return nil, nil
end

function Consumables:HasItem(itemId)
    return self:FindItem(itemId) ~= nil
end

local function removeEmptyColumns(columns)
    for index = #columns, 1, -1 do
        if #columns[index] == 0 then
            table.remove(columns, index)
        end
    end
end

-- Puts the item at a row of a column, taking it out of wherever it was. A column
-- index past the last column starts a new one, and a nil row appends it.
function Consumables:PlaceItem(columnIndex, itemId, rowIndex)
    local columns = self:GetColumns()
    local currentColumn, currentRow = self:FindItem(itemId)

    columnIndex = math.max(1, math.min(columnIndex or #columns + 1, #columns + 1))
    columns[columnIndex] = columns[columnIndex] or {}

    local target = columns[columnIndex]

    if currentColumn then
        table.remove(columns[currentColumn], currentRow)

        if currentColumn == columnIndex and rowIndex and currentRow < rowIndex then
            rowIndex = rowIndex - 1
        end
    end

    rowIndex = math.max(1, math.min(rowIndex or #target + 1, #target + 1))
    table.insert(target, rowIndex, itemId)
    removeEmptyColumns(columns)

    C_Item.RequestLoadItemDataByID(itemId)
    self:NotifyOptionsChanged()
end

function Consumables:AddItem(value, columnIndex)
    local itemId = ItruliaQoL:ResolveItemId(value)

    if not itemId then
        ItruliaQoL:Print("|cffff0000Unknown item:|r " .. tostring(value))

        return false
    end

    if not self:HasItem(itemId) then
        self:PlaceItem(columnIndex or math.max(#self:GetColumns(), 1), itemId)
    end

    return true
end

function Consumables:RemoveItem(itemId)
    local columns = self:GetColumns()
    local columnIndex, rowIndex = self:FindItem(itemId)

    if columnIndex then
        table.remove(columns[columnIndex], rowIndex)
        removeEmptyColumns(columns)
    end

    self:NotifyOptionsChanged()
end

local function getCursorItemId()
    local cursorType, itemId = GetCursorInfo()

    if cursorType == "item" and itemId then
        return itemId
    end

    return nil
end

function Consumables:DropOnItem(targetItemId)
    local itemId = getCursorItemId()

    if not itemId then
        return false
    end

    ClearCursor()

    if itemId ~= targetItemId then
        local columnIndex, rowIndex = self:FindItem(targetItemId)

        self:PlaceItem(columnIndex, itemId, rowIndex)
    end

    return true
end

function Consumables:StartItemDrag(itemId)
    ClearCursor()
    C_Item.PickupItem(itemId)
end

function Consumables:OnItemIconClick(itemId)
    if not self:DropOnItem(itemId) then
        self:RemoveItem(itemId)
    end
end

Consumables.itemIconTooltip = "Drag onto another item to move it there. Click to remove."

function Consumables:ToggleItem(itemId, columnIndex)
    if self:HasItem(itemId) then
        self:RemoveItem(itemId)
    else
        self:PlaceItem(columnIndex, itemId)
    end
end

function Consumables:AddItemToColumn(columnIndex)
    local itemId = getCursorItemId()

    if itemId then
        ClearCursor()
        self:PlaceItem(columnIndex, itemId)

        return
    end

    self:OpenItemPicker(columnIndex)
end

function Consumables:NotifyOptionsChanged()
    if self.aceOptions then
        self:BuildAceColumnArgs()

        local registry = LibStub("AceConfigRegistry-3.0")
        registry:NotifyChange(addonName)

        if E then
            registry:NotifyChange("ElvUI")
        end
    end

    local EUI = ItruliaQoL.EUI

    if EUI and EUI.RefreshPage then
        EUI:RefreshPage(true)
    end

    self:RefreshItemPicker()

    if self.frame then
        self.frame:UpdateStyles()
    end
end

function Consumables:GetStatusText(button)
    if not button.active then
        return "Buff missing.", 1, 0.3, 0.3
    end

    if button.expirationTime > 0 then
        return ("%s left."):format(formatRemaining(button.expirationTime - GetTime())), 1, 1, 1
    end

    return "Buff active.", 1, 1, 1
end

function Consumables:OnButtonEnter(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(button.itemId)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(self:GetStatusText(button))

    if isInCombat() then
        GameTooltip:AddLine("Can't be used in combat.", 1, 0.82, 0)
    elseif button.blockedReason then
        GameTooltip:AddLine(button.blockedReason, 1, 0.82, 0)
    elseif button.usable then
        GameTooltip:AddLine("Click to use.", 0.3, 1, 0.3)
    end

    GameTooltip:Show()
end

local function applyFont(fontString, font, sizeOffset)
    fontString:SetFont(LSM:Fetch("font", font.fontFamily), math.max(font.fontSize + (sizeOffset or 0), 1), font.fontOutline)

    if font.fontOutline ~= "OUTLINESLUG" then
        fontString:SetShadowColor(font.fontShadowColor.r, font.fontShadowColor.g, font.fontShadowColor.b, font.fontShadowColor.a)
        fontString:SetShadowOffset(font.fontShadowXOffset, font.fontShadowYOffset)
    else
        fontString:SetShadowColor(0, 0, 0, 0)
        fontString:SetShadowOffset(0, 0)
    end
end

local function createButton(container, index)
    ---@class ConsumableButton : Button
    ---@field itemId number
    ---@field weaponSlot number
    ---@field active boolean
    ---@field expirationTime number
    ---@field usable boolean
    ---@field blockedReason string?
    local button = CreateFrame("Button", container:GetName() .. "Button" .. index, container, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyUp", "AnyDown")
    button.active = false
    button.expirationTime = 0
    button.usable = false

    button.iconFrame = CreateFrame("frame", nil, button)

    button.icon = button.iconFrame:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(unpack(iconCrop))

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button.iconFrame)
    highlight:SetColorTexture(1, 1, 1, 0.15)

    button.border = ItruliaQoL:CreateBorder(button.iconFrame, 0, 0, 0, 1)

    button.count = button.border:CreateFontString(nil, "OVERLAY")
    button.count:SetPoint("BOTTOMRIGHT", button.iconFrame, "BOTTOMRIGHT", -2, 2)

    button.timer = button.border:CreateFontString(nil, "OVERLAY")
    button.timer:SetPoint("TOP", button.iconFrame, "TOP", 0, -2)

    button.title = button:CreateFontString(nil, "OVERLAY")
    button.title:SetWordWrap(false)
    button.title:SetJustifyV("MIDDLE")

    button.status = button:CreateFontString(nil, "OVERLAY")
    button.status:SetWordWrap(false)
    button.status:SetJustifyV("MIDDLE")

    button:SetScript("OnEnter", function()
        Consumables:OnButtonEnter(button)
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return button
end

local function getButtonMetrics(db)
    local size = db.iconSize
    local labels = db.showLabels ~= false
    local fontSize = db.font.fontSize
    local metrics = {
        size = size,
        labels = labels,
        iconRight = db.iconPosition == "RIGHT",
        titleHeight = fontSize + titleSizeOffset,
        statusHeight = fontSize,
        textWidth = db.textWidth or 110,
        height = size,
        width = size,
    }

    if labels then
        metrics.width = size + labelGap + metrics.textWidth
    end

    return metrics
end

local function layoutButton(button, metrics, font)
    local size = metrics.size
    local labels = metrics.labels
    local centerOffset = (metrics.statusHeight - metrics.titleHeight) / 2

    button:SetSize(metrics.width, metrics.height)

    button.iconFrame:ClearAllPoints()
    button.iconFrame:SetSize(size, size)
    button.title:ClearAllPoints()
    button.status:ClearAllPoints()
    button.title:SetSize(metrics.textWidth, metrics.titleHeight)
    button.status:SetSize(metrics.textWidth, metrics.statusHeight)

    if metrics.iconRight then
        button.iconFrame:SetPoint("RIGHT", button, "RIGHT", 0, 0)
        button.title:SetPoint("BOTTOMRIGHT", button.iconFrame, "LEFT", -labelGap, centerOffset)
        button.status:SetPoint("TOPRIGHT", button.title, "BOTTOMRIGHT", 0, 0)
        button.title:SetJustifyH("RIGHT")
        button.status:SetJustifyH("RIGHT")
    else
        button.iconFrame:SetPoint("LEFT", button, "LEFT", 0, 0)
        button.title:SetPoint("BOTTOMLEFT", button.iconFrame, "RIGHT", labelGap, centerOffset)
        button.status:SetPoint("TOPLEFT", button.title, "BOTTOMLEFT", 0, 0)
        button.title:SetJustifyH("LEFT")
        button.status:SetJustifyH("LEFT")
    end

    button.title:SetShown(labels)
    button.status:SetShown(labels)
    button.timer:SetShown(not labels)
    button.border:UpdateSize()

    applyFont(button.count, font)
    applyFont(button.timer, font)
    applyFont(button.title, font, titleSizeOffset)
    applyFont(button.status, font)
end

function Consumables:SetButtonItem(button, itemId, weaponSlot)
    button.itemId = itemId
    button.weaponSlot = weaponSlot
    button.active = false
    button.expirationTime = 0

    local group = self:GetGroup(itemId)

    if group and group.buff == self.buffWeapon then
        button:SetAttribute("macrotext1", ("/use item:%d\n/use %d"):format(itemId, weaponSlot))
    else
        button:SetAttribute("macrotext1", ("/use [@player] item:%d"):format(itemId))
    end

    button:SetAttribute("type1", nil)
    button.usable = false
end

function Consumables:LockButtons()
    local frame = self.frame

    if not frame or InCombatLockdown() then
        return
    end

    for _, button in ipairs(frame.buttons) do
        button:SetAttribute("type1", nil)
        button.usable = false
    end
end

function Consumables:UpdateButtons()
    local frame = self.frame

    if not frame or not frame:IsShown() then
        return
    end

    for index = 1, frame.usedButtons do
        local button = frame.buttons[index]
        local count = C_Item.GetItemCount(button.itemId) or 0

        button.icon:SetTexture(self:GetItemIcon(button.itemId))
        button.title:SetText(self:GetItemName(button.itemId))
        button.count:SetText(tostring(count))

        if count == 0 then
            button.count:SetTextColor(1, 0.3, 0.3)
        else
            button.count:SetTextColor(1, 1, 1)
        end
    end

    -- While auras are secret every buff reads as missing, so the buttons keep the look
    -- they had when auras were last readable. Only the item details above still update.
    if not ItruliaQoL:AreAurasReadable(auraProbeSpellId) then
        return
    end

    local now = GetTime()
    local threshold = (self.db.expiringMinutes or 5) * 60
    local hasFood = self:HasFoodBuff()
    local canConfigure = not InCombatLockdown()

    for index = 1, frame.usedButtons do
        local button = frame.buttons[index]
        local itemId = button.itemId
        local group = self:GetGroup(itemId)

        button.active, button.expirationTime = self:ReadBuff(itemId, button.weaponSlot)

        local count = C_Item.GetItemCount(itemId) or 0
        local remaining = button.active and button.expirationTime > 0 and button.expirationTime - now or nil
        local expiring = remaining ~= nil and remaining <= threshold
        local needsFood = group and group.requiresFood and not hasFood
        local state, statusText

        button.icon:SetDesaturated(count == 0)

        if not button.active then
            state = "missing"

            if count == 0 then
                statusText = "None in bags"
            elseif needsFood then
                statusText = "Needs food"
            else
                statusText = "Missing"
            end
        elseif expiring then
            state = "expiring"
            statusText = ("%s left"):format(formatRemaining(remaining))
        else
            state = "ok"
            statusText = remaining and ("%s left"):format(formatRemaining(remaining)) or "Active"
        end

        if state == "missing" then
            button.border:SetBorderColor(1, 0.2, 0.2, 1)
            button.timer:SetText("")
        elseif state == "expiring" then
            button.border:SetBorderColor(1, 0.82, 0, 1)
            button.timer:SetText(formatRemaining(remaining))
            button.timer:SetTextColor(1, 0.82, 0)
        else
            button.border:SetBorderColor(0, 0, 0, 1)
            button.timer:SetText(remaining and formatRemaining(remaining) or "")
            button.timer:SetTextColor(1, 1, 1)
        end

        button.status:SetText(statusText)
        button.status:SetTextColor(unpack(statusColors[state]))

        if canConfigure then
            local blockedReason

            if count == 0 then
                blockedReason = "None in your bags."
            elseif button.active and not expiring then
                blockedReason = "Usable once the buff is about to run out."
            elseif needsFood then
                blockedReason = "Needs a food buff first."
            end

            button.blockedReason = blockedReason
            button.usable = blockedReason == nil
            button:SetAttribute("type1", button.usable and "macro" or nil)
        end
    end
end

function Consumables:DeferUntilCombatEnds(refresh)
    if refresh then
        self.refreshPending = true
    else
        self.layoutPending = true
    end
end

function Consumables:GenerateFrame()
    ---@class ConsumablesFrame : Frame
    ---@field buttons ConsumableButton[]
    ---@field usedButtons number
    local frame = CreateFrame("frame", addonName .. moduleName, UIParent)
    PixelUtil.SetPoint(frame, "CENTER", UIParent, "CENTER", 0, 0)
    PixelUtil.SetSize(frame, 36, 36)
    frame.buttons = {}
    frame.usedButtons = 0

    -- The buttons are secure, so their parent cannot be moved, resized or hidden in combat either.
    function frame:UpdateStyles()
        if InCombatLockdown() then
            Consumables:DeferUntilCombatEnds(false)

            return
        end

        Consumables.layoutPending = false

        local db = Consumables.db
        local metrics = getButtonMetrics(db)
        local rowStep = metrics.height + db.spacing
        local columnStep = metrics.width + (db.columnSpacing or 8)
        local columns = Consumables:GetColumns()
        local used = 0
        local longest = 0

        if not E then
            self:ClearAllPoints()
            PixelUtil.SetPoint(self, db.point.point, UIParent, db.point.point, db.point.x, db.point.y)
        end

        for columnIndex, column in ipairs(columns) do
            for rowIndex, itemId in ipairs(column) do
                used = used + 1

                local button = self.buttons[used] or createButton(self, used)
                self.buttons[used] = button

                Consumables:SetButtonItem(button, itemId, db.weaponSlot or 16)
                layoutButton(button, metrics, db.font)

                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", self, "TOPLEFT", (columnIndex - 1) * columnStep, -(rowIndex - 1) * rowStep)
                button:Show()
            end

            longest = math.max(longest, #column)
        end

        for index = used + 1, #self.buttons do
            self.buttons[index]:Hide()
        end

        self.usedButtons = used

        local columnCount = math.max(1, #columns)

        self:SetSize(
            math.max(columnCount * columnStep - (db.columnSpacing or 8), 1),
            math.max(math.max(longest, 1) * rowStep - db.spacing, 1)
        )

        Consumables:UpdateButtons()
    end

    return frame
end

function Consumables:EnsureFrame()
    if self.frame then
        return self.frame
    end

    local frame = self:GenerateFrame()
    self.frame = frame

    if E then
        E:CreateMover(frame, frame:GetName() .. "Mover", moduleName, nil,
            nil,
            nil,
            "ALL,ITRULIA",
            function()
                return self.db.enabled
            end,
            addonName .. "," .. moduleName
        )
    elseif ItruliaQoL.EUI then
        ItruliaQoL:CreateEUIMover(self, frame, moduleName)
    else
        LEM:AddFrame(frame, function(_, _, point, x, y)
            self.db.point = { point = point, x = x, y = y }
        end, self:GetDefaults().point)
    end

    return frame
end

local function OnEvent(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        Consumables:LockButtons()
        Consumables:UpdateButtons()

        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        if Consumables.refreshPending then
            Consumables:RefreshConfig()

            return
        end

        if Consumables.layoutPending and Consumables.frame then
            Consumables.frame:UpdateStyles()

            return
        end
    end

    Consumables:UpdateButtons()
end

function Consumables:LoadProfile()
    local profile = ItruliaQoL.db.profile
    profile.Consumables = profile.Consumables or self:GetDefaults()

    local db = profile.Consumables
    local defaults = self:GetDefaults()

    if db.showLabels == nil then
        db.showLabels = true
    end

    db.iconPosition = db.iconPosition or defaults.iconPosition
    db.textWidth = db.textWidth or defaults.textWidth
    db.columnSpacing = db.columnSpacing or defaults.columnSpacing
    db.font = db.font or defaults.font
    db.orientation = nil
    db.rows = nil
    db.justify = nil

    if db.categories then
        local columns = {}
        local seen = {}

        db.weaponSlot = db.weaponSlot or (db.categories[1] and db.categories[1].weaponSlot)

        for _, category in ipairs(db.categories) do
            local column = {}

            for _, itemId in ipairs(category.items or {}) do
                if not seen[itemId] then
                    seen[itemId] = true
                    column[#column + 1] = itemId
                end
            end

            if #column > 0 then
                columns[#columns + 1] = column
            end
        end

        db.columns = columns
        db.categories = nil
    end

    db.columns = db.columns or {}
    db.weaponSlot = db.weaponSlot or defaults.weaponSlot

    self.db = db
end

function Consumables:ApplyFontSettings(font)
    local target = self.db.font

    target.fontFamily = font.fontFamily
    target.fontOutline = font.fontOutline
    target.fontShadowColor = font.fontShadowColor
    target.fontShadowXOffset = font.fontShadowXOffset
    target.fontShadowYOffset = font.fontShadowYOffset

    if self.db.enabled and self.frame then
        self.frame:UpdateStyles()
    end
end

function Consumables:OnInitialize()
    self:LoadProfile()
end

function Consumables:RefreshConfig()
    self:LoadProfile()

    if not self.eventFrame then
        self.eventFrame = CreateFrame("frame")
        self.eventFrame:SetScript("OnEvent", OnEvent)
    end

    local eventFrame = self.eventFrame

    if InCombatLockdown() then
        self:DeferUntilCombatEnds(true)
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

        return
    end

    self.refreshPending = false
    eventFrame:UnregisterAllEvents()

    if ticker then
        ticker:Cancel()
        ticker = nil
    end

    if self.db.enabled then
        local frame = self:EnsureFrame()

        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
        eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
        eventFrame:RegisterUnitEvent("UNIT_AURA", "player")
        eventFrame:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")

        ticker = C_Timer.NewTicker(1, function()
            Consumables:UpdateButtons()
        end)

        frame:Show()
        frame:UpdateStyles()
    else
        self:LockButtons()

        if self.frame then
            self.frame:Hide()
        end
    end

    if self.aceOptions then
        self:BuildAceColumnArgs()
    end

    self:RefreshItemPicker()
end

function Consumables:OnEnable()
    self:RefreshConfig()
end

function Consumables:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions(function()
        if self.frame then
            self.frame:UpdateStyles()
        end
    end)
end
