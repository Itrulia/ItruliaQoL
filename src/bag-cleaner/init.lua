local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "BagCleaner"

local BagCleaner = ItruliaQoL:NewModule(moduleName)

BagCleaner.actionDelete = "DELETE"
BagCleaner.actionSell = "SELL"
BagCleaner.conditionAlways = "ALWAYS"
BagCleaner.conditionLowSpace = "LOW_SPACE"

BagCleaner.actionValues = {
    [BagCleaner.actionDelete] = "Delete",
    [BagCleaner.actionSell] = "Sell at vendor",
}
BagCleaner.actionOrder = { BagCleaner.actionDelete, BagCleaner.actionSell }

BagCleaner.conditionValues = {
    [BagCleaner.conditionAlways] = "Always",
    [BagCleaner.conditionLowSpace] = "Low bag space",
}
BagCleaner.conditionOrder = { BagCleaner.conditionAlways, BagCleaner.conditionLowSpace }

local reagentBag = Enum.BagIndex and Enum.BagIndex.ReagentBag

local bagIds = {}

for bag = 0, NUM_BAG_SLOTS or 4 do
    bagIds[#bagIds + 1] = bag
end

if reagentBag then
    bagIds[#bagIds + 1] = reagentBag
end

BagCleaner.bagIds = bagIds

local pendingStacks = {}
local sellStacks = {}
local auctionStacks = {}
local soldSlots = {}
local approvedItems = {}
local declinedItems = {}
local askQueue = {}
local askDetails = {}
local askingItemId = nil

local function getSellValue(itemId, count)
    local sellPrice = select(11, C_Item.GetItemInfo(itemId))

    return (sellPrice or 0) * count
end

function BagCleaner:GetCategories()
    self.db.categories = self.db.categories or {}

    for _, category in ipairs(self.db.categories) do
        if category.action == "ASK" then
            category.action = self.actionDelete
            category.ask = true
        end
    end

    return self.db.categories
end

function BagCleaner:GetCategoryForItem(itemId)
    for _, category in ipairs(self:GetCategories()) do
        if category.items and category.items[itemId] then
            return category
        end
    end

    return nil
end

function BagCleaner:GetCategoriesForItem(itemId)
    local categories = {}

    for _, category in ipairs(self:GetCategories()) do
        if category.items and category.items[itemId] then
            categories[#categories + 1] = category
        end
    end

    return categories
end

function BagCleaner:HasCategory(category)
    for _, existing in ipairs(self:GetCategories()) do
        if existing == category then
            return true
        end
    end

    return false
end

function BagCleaner:GetSortedItems(category)
    local itemIds = {}

    for itemId in pairs(category.items or {}) do
        itemIds[#itemIds + 1] = itemId
    end

    table.sort(itemIds)

    return itemIds
end

function BagCleaner:GetItemName(itemId)
    return C_Item.GetItemNameByID(itemId) or ("Item " .. itemId)
end

function BagCleaner:GetItemIcon(itemId)
    return C_Item.GetItemIconByID(itemId) or 134400
end

function BagCleaner:AddCategory(name)
    name = strtrim(name or "")

    if name == "" then
        return
    end

    table.insert(self:GetCategories(), {
        name = name,
        action = self.actionDelete,
        ask = true,
        condition = self.conditionAlways,
        freeSlots = 5,
        items = {},
    })

    self:NotifyOptionsChanged()
end

function BagCleaner:RemoveCategory(category)
    local categories = self:GetCategories()

    for index, existing in ipairs(categories) do
        if existing == category then
            table.remove(categories, index)
            break
        end
    end

    self:NotifyOptionsChanged()
end

function BagCleaner:AddItem(category, value)
    local itemId = ItruliaQoL:ResolveItemId(value)

    if not itemId then
        ItruliaQoL:Print("|cffff0000Unknown item:|r " .. tostring(value))

        return false
    end

    category.items = category.items or {}
    category.items[itemId] = true
    declinedItems[itemId] = nil

    C_Item.RequestLoadItemDataByID(itemId)
    self:NotifyOptionsChanged()

    return true
end

function BagCleaner:RemoveItem(category, itemId)
    if category.items then
        category.items[itemId] = nil
    end

    self:NotifyOptionsChanged()
end

function BagCleaner:ToggleItem(category, itemId)
    if category.items and category.items[itemId] then
        self:RemoveItem(category, itemId)
    else
        self:AddItem(category, itemId)
    end
end

function BagCleaner:AddItemFromCursor(category)
    local cursorType, itemId = GetCursorInfo()

    if cursorType == "item" and itemId then
        ClearCursor()
        self:AddItem(category, itemId)

        return
    end

    self:OpenItemPicker(category)
end

function BagCleaner:NotifyOptionsChanged()
    if self.aceOptions then
        self:BuildAceCategoryArgs()

        local registry = LibStub("AceConfigRegistry-3.0")
        registry:NotifyChange(addonName)

        if ItruliaQoL.E then
            registry:NotifyChange("ElvUI")
        end
    end

    local EUI = ItruliaQoL.EUI

    if EUI and EUI.RefreshPage then
        EUI:RefreshPage(true)
    end

    self:RefreshItemPicker()
    self:Scan()
end

function BagCleaner:IsSlotSold(bag, slot)
    return soldSlots[bag .. ":" .. slot] or false
end

function BagCleaner:QueueAuctionSales(links)
    wipe(auctionStacks)

    if not self.merchantOpen then
        return
    end

    for _, bag in ipairs(bagIds) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)

            if info and info.hyperlink and links[info.hyperlink] and not info.isLocked and not soldSlots[bag .. ":" .. slot] then
                auctionStacks[#auctionStacks + 1] = { bag = bag, slot = slot, itemId = info.itemID }
            end
        end
    end

    if #auctionStacks > 0 and not self.selling then
        self:SellNextStack()
    end
end

function BagCleaner:CanApply(category, info, value, slotKey)
    if category.ask and declinedItems[info.itemID] then
        return false
    end

    if category.action == self.actionSell then
        return self.merchantOpen and not info.hasNoValue and value > 0 and not soldSlots[slotKey]
    end

    return true
end

-- An item can sit in several categories. Of those that can act on it right now, one
-- that always applies wins over one that waits for low bag space, then list order.
function BagCleaner:PickCategory(info, value, slotKey)
    local lowSpaceCategory = nil

    for _, category in ipairs(self:GetCategoriesForItem(info.itemID)) do
        if self:CanApply(category, info, value, slotKey) then
            if category.condition ~= self.conditionLowSpace then
                return category
            end

            lowSpaceCategory = lowSpaceCategory or category
        end
    end

    return lowSpaceCategory
end

function BagCleaner:CollectStacks()
    local stacks = {}
    local freeSlots = 0

    for _, bag in ipairs(bagIds) do
        local bagFree, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
        local isGeneralBag = bagFamily == 0 and bag ~= reagentBag

        if isGeneralBag and bagFree then
            freeSlots = freeSlots + bagFree
        end

        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)

            if info and info.itemID and not info.isLocked then
                local count = info.stackCount or 1
                local value = getSellValue(info.itemID, count)
                local category = self:PickCategory(info, value, bag .. ":" .. slot)

                if category then
                    stacks[#stacks + 1] = {
                        bag = bag,
                        slot = slot,
                        itemId = info.itemID,
                        count = count,
                        link = info.hyperlink,
                        category = category,
                        freesSlot = isGeneralBag,
                        value = value,
                    }
                end
            end
        end
    end

    return stacks, freeSlots
end

function BagCleaner:BuildPlan()
    local stacks, freeSlots = self:CollectStacks()
    local plan = {}
    local lowSpaceStacks = {}

    for _, stack in ipairs(stacks) do
        if stack.category.condition == self.conditionLowSpace then
            lowSpaceStacks[#lowSpaceStacks + 1] = stack
        else
            plan[#plan + 1] = stack

            if stack.freesSlot then
                freeSlots = freeSlots + 1
            end
        end
    end

    table.sort(lowSpaceStacks, function(left, right)
        if left.value ~= right.value then
            return left.value < right.value
        end

        return left.count < right.count
    end)

    for _, stack in ipairs(lowSpaceStacks) do
        if stack.freesSlot and freeSlots < (stack.category.freeSlots or 0) then
            plan[#plan + 1] = stack
            freeSlots = freeSlots + 1
        end
    end

    return plan
end

function BagCleaner:Scan()
    wipe(pendingStacks)
    wipe(sellStacks)

    if not self.db or not self.db.enabled or InCombatLockdown() or UnitIsDeadOrGhost("player") then
        return
    end

    local plannedItems = {}

    wipe(askQueue)
    wipe(askDetails)

    for _, stack in ipairs(self:BuildPlan()) do
        plannedItems[stack.itemId] = true

        if not stack.category.ask or approvedItems[stack.itemId] then
            if stack.category.action == self.actionSell then
                sellStacks[#sellStacks + 1] = stack
            else
                pendingStacks[#pendingStacks + 1] = stack
            end
        else
            local details = askDetails[stack.itemId]

            if not details then
                details = { link = stack.link, count = 0, category = stack.category }
                askDetails[stack.itemId] = details
                askQueue[#askQueue + 1] = stack.itemId
            end

            details.count = details.count + stack.count
        end
    end

    for itemId in pairs(approvedItems) do
        if not plannedItems[itemId] then
            approvedItems[itemId] = nil
        end
    end

    self:UpdateQuestion()

    if #sellStacks > 0 and not self.selling then
        self:SellNextStack()
    end
end

function BagCleaner:UpdateQuestion()
    if askingItemId and not askDetails[askingItemId] then
        askingItemId = nil
        self:HideQuestion()
    end

    if askingItemId then
        return
    end

    local itemId = askQueue[1]

    if not itemId then
        return
    end

    local details = askDetails[itemId]
    local link = details.link or self:GetItemName(itemId)

    if details.count > 1 then
        link = link .. " x" .. details.count
    end

    askingItemId = itemId

    local dialog = details.category.action == self.actionSell and "ITRULIAQOL_BAG_CLEANER_ASK_SELL" or "ITRULIAQOL_BAG_CLEANER_ASK"

    StaticPopup_Show(dialog, details.category.name, link, { itemId = itemId })
end

-- Taking a question down is not the player answering it.
local hidingQuestion = false

function BagCleaner:HideQuestion()
    hidingQuestion = true
    StaticPopup_Hide("ITRULIAQOL_BAG_CLEANER_ASK")
    StaticPopup_Hide("ITRULIAQOL_BAG_CLEANER_ASK_SELL")
    hidingQuestion = false
end

function BagCleaner:AnswerQuestion(itemId, approved)
    if hidingQuestion then
        return
    end

    if askingItemId == itemId then
        askingItemId = nil
    end

    if approved then
        approvedItems[itemId] = true
    else
        declinedItems[itemId] = true
    end

    C_Timer.After(0, function()
        self:Scan()
    end)
end

-- DeleteCursorItem only works inside a hardware event, so the deletion itself
-- waits for the next click into the world or key press.
function BagCleaner:DeleteNextStack()
    if #pendingStacks == 0 or InCombatLockdown() or GetCursorInfo() or UnitIsDeadOrGhost("player") then
        return
    end

    local stack = table.remove(pendingStacks, 1)
    local info = C_Container.GetContainerItemInfo(stack.bag, stack.slot)

    if not info or info.itemID ~= stack.itemId or info.isLocked then
        return
    end

    local category = stack.category

    if not self:HasCategory(category) or not (category.items and category.items[stack.itemId]) or category.action ~= self.actionDelete or (category.ask and not approvedItems[stack.itemId]) then
        return
    end

    C_Container.PickupContainerItem(stack.bag, stack.slot)

    local cursorType, cursorItemId = GetCursorInfo()

    if cursorType == "item" and cursorItemId == stack.itemId then
        DeleteCursorItem()

        if self.db.announce and not CursorHasItem() then
            local link = info.hyperlink or self:GetItemName(stack.itemId)
            local count = info.stackCount or 1

            ItruliaQoL:Print(("Deleted %s%s"):format(link, count > 1 and (" x" .. count) or ""))
        end
    end

    if CursorHasItem() then
        ClearCursor()
    end
end

-- Selling everything in one frame makes the server drop some of the sales.
function BagCleaner:SellNextStack()
    self.selling = false

    local stack = table.remove(sellStacks, 1) or table.remove(auctionStacks, 1)

    if not stack or not self.merchantOpen then
        return
    end

    local info = C_Container.GetContainerItemInfo(stack.bag, stack.slot)

    -- A sale the merchant refuses leaves the item in place, so each slot is only tried once per visit.
    if info and info.itemID == stack.itemId and not info.isLocked then
        soldSlots[stack.bag .. ":" .. stack.slot] = true
        C_Container.UseContainerItem(stack.bag, stack.slot)

        if self.db.announce then
            local link = info.hyperlink or self:GetItemName(stack.itemId)
            local count = info.stackCount or 1

            ItruliaQoL:Print(("Sold %s%s"):format(link, count > 1 and (" x" .. count) or ""))
        end
    end

    self.selling = true
    C_Timer.After(0.2, function()
        self:SellNextStack()
    end)
end

local function onInput()
    if #pendingStacks > 0 then
        BagCleaner:DeleteNextStack()
    end
end

-- A keyboard frame that lets every key through. SetPropagateKeyboardInput is
-- refused in combat, and a frame that takes the keyboard without propagating it
-- would swallow every key, so it is only ever set up out of combat.
function BagCleaner:SetupInputHooks()
    if self.inputFrame or InCombatLockdown() then
        return
    end

    local inputFrame = CreateFrame("frame")
    inputFrame:SetPropagateKeyboardInput(true)
    inputFrame:EnableKeyboard(true)
    inputFrame:SetScript("OnKeyDown", onInput)
    inputFrame:Hide()
    self.inputFrame = inputFrame

    WorldFrame:HookScript("OnMouseDown", function()
        if BagCleaner.db and BagCleaner.db.enabled then
            onInput()
        end
    end)
end

local function OnEvent(self, event)
    if event == "PLAYER_REGEN_ENABLED" then
        BagCleaner:SetupInputHooks()
        BagCleaner:UpdateInputFrame()
    end

    if event == "MERCHANT_SHOW" then
        BagCleaner.merchantOpen = true
        wipe(soldSlots)
        wipe(auctionStacks)
        BagCleaner:OpenAuctionSales()
    end

    if event == "MERCHANT_CLOSED" then
        BagCleaner.merchantOpen = false
        wipe(auctionStacks)
        BagCleaner:HideAuctionSales()
    end

    if event == "BAG_UPDATE_DELAYED" then
        BagCleaner:RefreshItemPicker()
        BagCleaner:RefreshAuctionSales()
    end

    BagCleaner:Scan()
end

function BagCleaner:UpdateInputFrame()
    if self.inputFrame then
        self.inputFrame:SetShown(self.db.enabled and true or false)
    end
end

function BagCleaner:OnInitialize()
    local profile = ItruliaQoL.db.profile
    profile.BagCleaner = profile.BagCleaner or self:GetDefaults()
    self.db = profile.BagCleaner
end

function BagCleaner:RefreshConfig()
    local profile = ItruliaQoL.db.profile
    profile.BagCleaner = profile.BagCleaner or self:GetDefaults()
    self.db = profile.BagCleaner

    if not self.eventFrame then
        self.eventFrame = CreateFrame("frame")
    end

    local eventFrame = self.eventFrame

    if self.db.enabled then
        self:SetupInputHooks()

        eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        eventFrame:RegisterEvent("PLAYER_UNGHOST")
        eventFrame:RegisterEvent("PLAYER_ALIVE")
        eventFrame:RegisterEvent("MERCHANT_SHOW")
        eventFrame:RegisterEvent("MERCHANT_CLOSED")
        eventFrame:SetScript("OnEvent", OnEvent)
    else
        eventFrame:UnregisterAllEvents()
        eventFrame:SetScript("OnEvent", nil)
        self.merchantOpen = false
        wipe(auctionStacks)
        askingItemId = nil
        self:HideQuestion()
        self:HideAuctionSales()
    end

    self:UpdateInputFrame()

    if self.aceOptions then
        self:BuildAceCategoryArgs()
    end

    if self.picker and self.picker:IsShown() and not self:HasCategory(self.picker.category) then
        self.picker:Hide()
    end

    self:Scan()
end

function BagCleaner:OnEnable()
    self:RefreshConfig()
end

function BagCleaner:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions()
end

StaticPopupDialogs["ITRULIAQOL_BAG_CLEANER_ASK"] = {
    text = "%s\n\nDelete %s?",
    button1 = DELETE,
    button2 = "Keep",
    OnAccept = function(self, data)
        BagCleaner:AnswerQuestion(data.itemId, true)
    end,
    OnCancel = function(self, data)
        BagCleaner:AnswerQuestion(data.itemId, false)
    end,
    timeout = 0,
    whileDead = false,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["ITRULIAQOL_BAG_CLEANER_ASK_SELL"] = CopyTable(StaticPopupDialogs["ITRULIAQOL_BAG_CLEANER_ASK"])
StaticPopupDialogs["ITRULIAQOL_BAG_CLEANER_ASK_SELL"].text = "%s\n\nSell %s?"
StaticPopupDialogs["ITRULIAQOL_BAG_CLEANER_ASK_SELL"].button1 = "Sell"
