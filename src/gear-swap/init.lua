local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "GearSwap"

local LEM = ItruliaQoL.LEM
local E = ItruliaQoL.E

local GearSwap = ItruliaQoL:NewModule(moduleName)

GearSwap.slots = {
    { id = 1, key = "HeadSlot", label = "Head" },
    { id = 2, key = "NeckSlot", label = "Neck" },
    { id = 3, key = "ShoulderSlot", label = "Shoulders" },
    { id = 15, key = "BackSlot", label = "Back" },
    { id = 5, key = "ChestSlot", label = "Chest" },
    { id = 9, key = "WristSlot", label = "Wrists" },
    { id = 10, key = "HandsSlot", label = "Hands" },
    { id = 6, key = "WaistSlot", label = "Waist" },
    { id = 7, key = "LegsSlot", label = "Legs" },
    { id = 8, key = "FeetSlot", label = "Feet" },
    { id = 11, key = "Finger0Slot", label = "Ring 1" },
    { id = 12, key = "Finger1Slot", label = "Ring 2" },
    { id = 13, key = "Trinket0Slot", label = "Trinket 1" },
    { id = 14, key = "Trinket1Slot", label = "Trinket 2" },
    { id = 16, key = "MainHandSlot", label = "Main Hand" },
    { id = 17, key = "SecondaryHandSlot", label = "Off Hand" },
    { id = 18, key = "RangedSlot", label = "Ranged" },
}

GearSwap.filterBlacklist = "BLACKLIST"
GearSwap.filterWhitelist = "WHITELIST"
GearSwap.filterValues = {
    [GearSwap.filterBlacklist] = "Hide blacklisted items",
    [GearSwap.filterWhitelist] = "Only show whitelisted items",
}
GearSwap.filterOrder = { GearSwap.filterBlacklist, GearSwap.filterWhitelist }

GearSwap.openHover = "HOVER"
GearSwap.openRightClick = "RIGHT_CLICK"
GearSwap.openValues = {
    [GearSwap.openHover] = "On mouseover",
    [GearSwap.openRightClick] = "On right click",
}
GearSwap.openOrder = { GearSwap.openHover, GearSwap.openRightClick }

GearSwap.orientationValues = {
    HORIZONTAL = "Horizontal",
    VERTICAL = "Vertical",
}
GearSwap.orientationOrder = { "HORIZONTAL", "VERTICAL" }

GearSwap.directionValues = {
    UP = "Up",
    DOWN = "Down",
    LEFT = "Left",
    RIGHT = "Right",
}
GearSwap.directionOrder = { "UP", "DOWN", "LEFT", "RIGHT" }

local combatSwappableSlots = { [16] = true, [17] = true, [18] = true }

local equipLocSlots = {
    INVTYPE_HEAD = { 1 },
    INVTYPE_NECK = { 2 },
    INVTYPE_SHOULDER = { 3 },
    INVTYPE_CLOAK = { 15 },
    INVTYPE_CHEST = { 5 },
    INVTYPE_ROBE = { 5 },
    INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 },
    INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 },
    INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_2HWEAPON = { 16 },
    INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 },
    INVTYPE_THROWN = { 18 },
    INVTYPE_RELIC = { 18 },
}

local iconCrop = { 0.08, 0.92, 0.08, 0.92 }
local flyoutCloseDelay = 0.3

local band, rshift, lshift = bit.band, bit.rshift, bit.lshift
local useInventoryLocations = GetInventoryItemsForSlot and ITEM_INVENTORY_LOCATION_PLAYER and ITEM_INVENTORY_LOCATION_BAGS and ITEM_INVENTORY_LOCATION_BANK and ITEM_INVENTORY_BAG_BIT_OFFSET and true or false
local locationResults = {}

local pendingSwaps = {}

local function isOnUseTrinket(itemId)
    if not itemId then
        return false
    end

    local _, _, _, equipLocation = C_Item.GetItemInfoInstant(itemId)

    return equipLocation == "INVTYPE_TRINKET" and C_Item.GetItemSpell(itemId) ~= nil
end

local function setCooldown(cooldown, start, duration, enable)
    if start and duration and canaccessvalue(start) and canaccessvalue(duration) and canaccessvalue(enable) then
        CooldownFrame_Set(cooldown, start, duration, enable)
    else
        cooldown:Clear()
    end
end

local function equip(slotId, entry)
    if C_Item.EquipItemByName then
        C_Item.EquipItemByName(entry.link, slotId)

        return
    end

    if GetCursorInfo() then
        return
    end

    if entry.bag then
        C_Container.PickupContainerItem(entry.bag, entry.slot)
    else
        PickupInventoryItem(entry.slot)
    end

    PickupInventoryItem(slotId)
end

local function decodeLocation(location)
    if location < 0 or band(location, ITEM_INVENTORY_LOCATION_BANK) ~= 0 then
        return nil, nil
    end

    local slot = location

    if band(location, ITEM_INVENTORY_LOCATION_PLAYER) ~= 0 then
        slot = slot - ITEM_INVENTORY_LOCATION_PLAYER
    end

    if band(location, ITEM_INVENTORY_LOCATION_BAGS) ~= 0 then
        slot = slot - ITEM_INVENTORY_LOCATION_BAGS

        local bag = rshift(slot, ITEM_INVENTORY_BAG_BIT_OFFSET)

        return bag, slot - lshift(bag, ITEM_INVENTORY_BAG_BIT_OFFSET)
    end

    return nil, slot
end

local function readItem(bag, slot)
    if bag then
        local info = C_Container.GetContainerItemInfo(bag, slot)

        if info then
            return info.itemID, info.hyperlink, info.iconFileID, info.quality
        end

        return nil
    end

    local link = GetInventoryItemLink("player", slot)

    if link then
        return GetInventoryItemID("player", slot), link, GetInventoryItemTexture("player", slot), GetInventoryItemQuality("player", slot)
    end

    return nil
end

local function sortEntries(left, right)
    if left.quality ~= right.quality then
        return left.quality > right.quality
    end

    return left.name < right.name
end

function GearSwap:GetItemName(itemId)
    return C_Item.GetItemNameByID(itemId) or ("Item " .. itemId)
end

function GearSwap:GetItemIcon(itemId)
    return C_Item.GetItemIconByID(itemId) or 134400
end

function GearSwap:IsItemAllowed(itemId)
    if self.db.filterMode == self.filterWhitelist then
        return self.db.whitelist[itemId] and true or false
    end

    return not self.db.blacklist[itemId]
end

function GearSwap:GetSlotItems(slotId)
    local entries = {}

    local function add(bag, slot)
        if not bag and slot == slotId then
            return
        end

        local itemId, link, icon, quality = readItem(bag, slot)

        if itemId and link and self:IsItemAllowed(itemId) then
            entries[#entries + 1] = {
                itemId = itemId,
                link = link,
                icon = icon or self:GetItemIcon(itemId),
                quality = quality or 1,
                name = link:match("%[(.-)%]") or "",
                bag = bag,
                slot = slot,
            }
        end
    end

    if useInventoryLocations then
        wipe(locationResults)
        GetInventoryItemsForSlot(slotId, locationResults)

        for location in pairs(locationResults) do
            local bag, slot = decodeLocation(location)

            if slot then
                add(bag, slot)
            end
        end
    else
        for bag = 0, NUM_BAG_SLOTS or 4 do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local itemId = C_Container.GetContainerItemID(bag, slot)
                local equipLoc = itemId and select(4, C_Item.GetItemInfoInstant(itemId))

                if equipLoc and tContains(equipLocSlots[equipLoc] or {}, slotId) then
                    add(bag, slot)
                end
            end
        end
    end

    table.sort(entries, sortEntries)

    return entries
end

function GearSwap:EquipItem(slotId, entry)
    if InCombatLockdown() and not combatSwappableSlots[slotId] then
        pendingSwaps[slotId] = entry
    else
        pendingSwaps[slotId] = nil
        equip(slotId, entry)
    end

    self:UpdateSlotButtons()
end

function GearSwap:CancelPendingSwap(slotId)
    pendingSwaps[slotId] = nil
    self:UpdateSlotButtons()
end

function GearSwap:ApplyPendingSwaps()
    for slotId, entry in pairs(pendingSwaps) do
        equip(slotId, entry)
    end

    wipe(pendingSwaps)
    self:UpdateSlotButtons()
end

function GearSwap:GetSortedListItems(listKey)
    local itemIds = {}

    for itemId in pairs(self.db[listKey]) do
        itemIds[#itemIds + 1] = itemId
    end

    table.sort(itemIds)

    return itemIds
end

function GearSwap:AddListItem(listKey, value)
    local itemId = ItruliaQoL:ResolveItemId(value)

    if not itemId then
        ItruliaQoL:Print("|cffff0000Unknown item:|r " .. tostring(value))

        return
    end

    self.db[listKey][itemId] = true
    C_Item.RequestLoadItemDataByID(itemId)
    self:NotifyOptionsChanged()
end

function GearSwap:AddListItemFromCursor(listKey)
    local cursorType, itemId = GetCursorInfo()

    if cursorType == "item" and itemId then
        ClearCursor()
        self:AddListItem(listKey, itemId)
    end
end

function GearSwap:RemoveListItem(listKey, itemId)
    self.db[listKey][itemId] = nil
    self:NotifyOptionsChanged()
end

function GearSwap:HideItemFromFlyout(itemId)
    if self.db.filterMode == self.filterWhitelist then
        self.db.whitelist[itemId] = nil
    else
        self.db.blacklist[itemId] = true
    end

    self:NotifyOptionsChanged()
end

function GearSwap:NotifyOptionsChanged()
    if self.aceOptions then
        self:BuildAceListArgs()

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

    self:RefreshFlyout()
end

local function createFlyoutButton(flyout)
    ---@class GearSwapFlyoutButton : Button
    ---@field entry { itemId: number, link: string, bag: number?, slot: number }?
    local button = CreateFrame("Button", nil, flyout)
    button:RegisterForClicks("LeftButtonUp")

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(unpack(iconCrop))

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.15)

    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints()
    button.cooldown:SetDrawEdge(false)

    button.border = ItruliaQoL:CreateBorder(button, 0, 0, 0, 1)

    button:SetScript("OnEnter", function()
        local entry = button.entry

        if not entry then
            return
        end

        GameTooltip_SetDefaultAnchor(GameTooltip, button)

        if entry.bag then
            GameTooltip:SetBagItem(entry.bag, entry.slot)
        else
            GameTooltip:SetInventoryItem("player", entry.slot)
        end

        GameTooltip:AddLine("Alt-click to hide this item from the flyout.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("OnClick", function()
        local entry = button.entry

        if not entry then
            return
        end

        GameTooltip:Hide()

        if IsAltKeyDown() then
            GearSwap:HideItemFromFlyout(entry.itemId)
        else
            GearSwap:EquipItem(flyout.slotId, entry)
            flyout:Hide()
        end
    end)

    return button
end

function GearSwap:IsMouseOverFlyout()
    local flyout = self.flyout

    if flyout.anchor and flyout.anchor:IsMouseOver() then
        return true
    end

    for _, button in ipairs(flyout.buttons) do
        if button:IsShown() and button:IsMouseOver() then
            return true
        end
    end

    return false
end

function GearSwap:CreateFlyout()
    local flyout = CreateFrame("frame", addonName .. moduleName .. "Flyout", UIParent)
    flyout:SetFrameStrata("DIALOG")
    flyout:SetSize(1, 1)
    flyout:SetPoint("CENTER")
    flyout:Hide()
    flyout.buttons = {}
    flyout.leaveTime = 0

    flyout:SetScript("OnUpdate", function(_, elapsed)
        if GearSwap:IsMouseOverFlyout() then
            flyout.leaveTime = 0

            return
        end

        flyout.leaveTime = flyout.leaveTime + elapsed

        if flyout.leaveTime > flyoutCloseDelay then
            flyout:Hide()
        end
    end)
    flyout:SetScript("OnHide", function()
        flyout.anchor = nil
        flyout.slotId = nil
    end)

    self.flyout = flyout

    return flyout
end

function GearSwap:UpdateFlyoutCooldowns()
    local flyout = self.flyout

    if not flyout or not flyout:IsShown() then
        return
    end

    for _, button in ipairs(flyout.buttons) do
        local entry = button.entry

        if button:IsShown() and entry then
            if entry.bag then
                setCooldown(button.cooldown, C_Container.GetContainerItemCooldown(entry.bag, entry.slot))
            else
                setCooldown(button.cooldown, GetInventoryItemCooldown("player", entry.slot))
            end
        end
    end
end

function GearSwap:GetFlyoutIconSize()
    return self.db.flyoutIconSize or self.db.iconSize
end

function GearSwap:RenderFlyout(entries)
    local flyout = self.flyout
    local size = self:GetFlyoutIconSize()
    local step = size + self.db.spacing
    local firstOffset = self.db.iconSize / 2 + self.db.spacing + size / 2
    local perLine = math.max(1, self.db.itemsPerLine)
    local direction = self.db.flyoutDirection

    for index, entry in ipairs(entries) do
        local button = flyout.buttons[index] or createFlyoutButton(flyout)
        flyout.buttons[index] = button

        local line = math.floor((index - 1) / perLine)
        local along = firstOffset + ((index - 1) % perLine) * step
        local across = line * step
        local offsetX, offsetY

        if direction == "DOWN" then
            offsetX, offsetY = across, -along
        elseif direction == "LEFT" then
            offsetX, offsetY = -along, -across
        elseif direction == "RIGHT" then
            offsetX, offsetY = along, -across
        else
            offsetX, offsetY = across, along
        end

        button.entry = entry
        button:ClearAllPoints()
        button:SetSize(size, size)
        button:SetPoint("CENTER", flyout.anchor, "CENTER", offsetX, offsetY)
        button.icon:SetTexture(entry.icon)
        button.cooldown:SetHideCountdownNumbers(not self.db.showCooldownNumbers)

        if isOnUseTrinket(entry.itemId) then
            button.border:SetBorderColor(0, 1, 0, 1)
        else
            button.border:SetBorderColor(0, 0, 0, 1)
        end

        button:Show()
    end

    for index = #entries + 1, #flyout.buttons do
        flyout.buttons[index].entry = nil
        flyout.buttons[index]:Hide()
    end

    self:UpdateFlyoutCooldowns()
end

function GearSwap:ShowFlyout(slotButton)
    local flyout = self.flyout or self:CreateFlyout()
    local slotId = slotButton.slotInfo.id
    local entries = self:GetSlotItems(slotId)

    if #entries == 0 then
        flyout:Hide()

        return
    end

    flyout.anchor = slotButton
    flyout.slotId = slotId
    flyout.leaveTime = 0
    flyout:Show()

    self:RenderFlyout(entries)
end

function GearSwap:ToggleFlyout(slotButton)
    local flyout = self.flyout

    if flyout and flyout:IsShown() and flyout.anchor == slotButton then
        flyout:Hide()
    else
        self:ShowFlyout(slotButton)
    end
end

function GearSwap:RefreshFlyout()
    local flyout = self.flyout

    if flyout and flyout:IsShown() and flyout.anchor then
        self:ShowFlyout(flyout.anchor)
    end
end

function GearSwap:OnSlotEnter(slotButton)
    local slotInfo = slotButton.slotInfo

    GameTooltip_SetDefaultAnchor(GameTooltip, slotButton)

    if GetInventoryItemLink("player", slotInfo.id) then
        GameTooltip:SetInventoryItem("player", slotInfo.id)
    else
        GameTooltip:SetText(slotInfo.label)
    end

    local pending = pendingSwaps[slotInfo.id]

    if pending then
        GameTooltip:AddLine(("Swaps to %s once combat ends. Shift right-click to cancel."):format(pending.link), 1, 0.82, 0, true)
    end

    GameTooltip:Show()

    if self.db.openOn == self.openHover then
        self:ShowFlyout(slotButton)
    end
end

local function createSlotButton(container, slotInfo)
    ---@class GearSwapSlotButton : Button
    ---@field slotInfo { id: number, key: string, label: string }
    ---@field emptyTexture (string|number)?
    local button = CreateFrame("Button", container:GetName() .. slotInfo.key, container, "SecureActionButtonTemplate")
    button.slotInfo = slotInfo
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type1", "item")
    button:SetAttribute("item", tostring(slotInfo.id))

    local ok, _, emptyTexture = pcall(GetInventorySlotInfo, slotInfo.key)
    button.emptyTexture = ok and emptyTexture or nil

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(unpack(iconCrop))

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.15)

    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints()
    button.cooldown:SetDrawEdge(false)

    button.border = ItruliaQoL:CreateBorder(button, 0, 0, 0, 1)

    button.pending = button.border:CreateTexture(nil, "OVERLAY")
    button.pending:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    button.pending:SetTexCoord(unpack(iconCrop))
    button.pending:Hide()

    button:SetScript("OnEnter", function()
        GearSwap:OnSlotEnter(button)
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("PostClick", function(_, mouseButton, down)
        if mouseButton ~= "RightButton" or down then
            return
        end

        if IsShiftKeyDown() and pendingSwaps[slotInfo.id] then
            GearSwap:CancelPendingSwap(slotInfo.id)
        elseif GearSwap.db.openOn == GearSwap.openRightClick then
            GearSwap:ToggleFlyout(button)
        end
    end)

    return button
end

function GearSwap:UpdateSlotButtons()
    local frame = self.frame

    if not frame then
        return
    end

    for slotId, button in pairs(frame.buttons) do
        if button:IsShown() then
            local texture = GetInventoryItemTexture("player", slotId)
            local pending = pendingSwaps[slotId]

            button.icon:SetTexture(texture or button.emptyTexture)
            button.icon:SetDesaturated(not texture)
            setCooldown(button.cooldown, GetInventoryItemCooldown("player", slotId))

            if pending then
                button.pending:SetTexture(pending.icon)
                button.pending:Show()
            else
                button.pending:Hide()
            end
        end
    end
end

function GearSwap:DeferUntilCombatEnds(refresh)
    if refresh then
        self.refreshPending = true
    else
        self.layoutPending = true
    end

    self.eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end

function GearSwap:GenerateFrame()
    local frame = CreateFrame("frame", addonName .. moduleName, UIParent)
    PixelUtil.SetPoint(frame, "CENTER", UIParent, "CENTER", 0, 0)
    PixelUtil.SetSize(frame, 36, 36)
    frame.buttons = {}

    -- The slot buttons are secure, so their parent cannot be moved, resized or
    -- hidden in combat either.
    function frame:UpdateStyles()
        if InCombatLockdown() then
            GearSwap:DeferUntilCombatEnds(false)

            return
        end

        GearSwap.layoutPending = false

        local db = GearSwap.db
        local size = db.iconSize
        local step = size + db.spacing
        local horizontal = db.orientation ~= "VERTICAL"
        local count = 0

        if not E then
            self:ClearAllPoints()
            PixelUtil.SetPoint(self, db.point.point, UIParent, db.point.point, db.point.x, db.point.y)
        end

        for _, slotInfo in ipairs(GearSwap.slots) do
            local button = self.buttons[slotInfo.id]

            if db.slots[slotInfo.id] then
                button = button or createSlotButton(self, slotInfo)
                self.buttons[slotInfo.id] = button

                button:ClearAllPoints()
                button:SetSize(size, size)

                if horizontal then
                    button:SetPoint("TOPLEFT", self, "TOPLEFT", count * step, 0)
                else
                    button:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -count * step)
                end

                button.pending:SetSize(math.floor(size * 0.45), math.floor(size * 0.45))
                button.cooldown:SetHideCountdownNumbers(not db.showCooldownNumbers)
                button:Show()

                count = count + 1
            elseif button then
                button:Hide()
            end
        end

        local length = math.max(count, 1) * step - db.spacing

        if horizontal then
            self:SetSize(length, size)
        else
            self:SetSize(size, length)
        end

        if GearSwap.flyout then
            GearSwap.flyout:Hide()
        end

        GearSwap:UpdateSlotButtons()
    end

    return frame
end

function GearSwap:EnsureFrame()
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
    if event == "PLAYER_REGEN_ENABLED" then
        if GearSwap.refreshPending then
            GearSwap:RefreshConfig()
        elseif GearSwap.layoutPending and GearSwap.frame then
            GearSwap.frame:UpdateStyles()
        end

        if not GearSwap.db.enabled then
            GearSwap.eventFrame:UnregisterAllEvents()

            return
        end

        GearSwap:ApplyPendingSwaps()

        return
    end

    if event == "BAG_UPDATE_COOLDOWN" then
        GearSwap:UpdateSlotButtons()
        GearSwap:UpdateFlyoutCooldowns()

        return
    end

    GearSwap:UpdateSlotButtons()
    GearSwap:RefreshFlyout()
end

function GearSwap:OnInitialize()
    local profile = ItruliaQoL.db.profile
    profile.GearSwap = profile.GearSwap or self:GetDefaults()
    self.db = profile.GearSwap
end

function GearSwap:RefreshConfig()
    local profile = ItruliaQoL.db.profile
    profile.GearSwap = profile.GearSwap or self:GetDefaults()
    self.db = profile.GearSwap

    if not self.eventFrame then
        self.eventFrame = CreateFrame("frame")
        self.eventFrame:SetScript("OnEvent", OnEvent)
    end

    local eventFrame = self.eventFrame

    if InCombatLockdown() then
        self:DeferUntilCombatEnds(true)

        return
    end

    self.refreshPending = false
    eventFrame:UnregisterAllEvents()

    if self.db.enabled then
        local frame = self:EnsureFrame()

        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
        eventFrame:RegisterEvent("BAG_UPDATE_COOLDOWN")
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

        frame:Show()
        frame:UpdateStyles()
    else
        wipe(pendingSwaps)

        if self.frame then
            self.frame:Hide()
        end

        if self.flyout then
            self.flyout:Hide()
        end
    end

    if self.aceOptions then
        self:BuildAceListArgs()
    end
end

function GearSwap:OnEnable()
    self:RefreshConfig()
end

function GearSwap:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions(function()
        if self.frame then
            self.frame:UpdateStyles()
        end
    end)
end
