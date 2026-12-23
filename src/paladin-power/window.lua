local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

local padding = 10
local headerHeight = 34
local nameWidth = 130
local cellSize = 28
local cellGap = 2
local auraGap = 10
local footerHeight = 64
local iconCrop = {0.08, 0.92, 0.08, 0.92}

local function columnOffset(column)
    local offset = nameWidth + (column - 1) * (cellSize + cellGap)

    if column > PaladinPower.maxClasses then
        offset = offset + auraGap
    end

    return offset
end

local function createIcon(parent)
    ---@class PaladinPowerWindowCell : Button
    ---@field paladin string?
    ---@field classId number?
    ---@field isAura boolean
    local cell = CreateFrame("Button", nil, parent)
    cell:SetSize(cellSize, cellSize)
    cell.isAura = false

    ItruliaQoL:CreateBackground(cell, 0, 0, 0, 0.5)

    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.icon:SetAllPoints()
    cell.icon:SetTexCoord(unpack(iconCrop))

    local highlight = cell:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.15)

    cell.border = ItruliaQoL:CreateBorder(cell, 0, 0, 0, 1)

    cell.badge = cell.border:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    cell.badge:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -1, 1)

    return cell
end

local function createRow(window, index)
    ---@class PaladinPowerWindowRow : Frame
    ---@field cells PaladinPowerWindowCell[]
    local row = CreateFrame("frame", nil, window.grid)
    row:SetHeight(cellSize)
    row:SetPoint("TOPLEFT", window.grid, "TOPLEFT", 0, -(index - 1) * (cellSize + cellGap))
    row:SetPoint("RIGHT", window.grid, "RIGHT", 0, 0)
    row.cells = {}

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.name:SetWidth(nameWidth - 6)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    for column = 1, PaladinPower.maxClasses + 1 do
        local cell = createIcon(row)

        cell:SetPoint("LEFT", row, "LEFT", columnOffset(column), 0)
        cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        cell:EnableMouseWheel(true)
        cell.isAura = column > PaladinPower.maxClasses
        cell.classId = not cell.isAura and column or nil

        cell:SetScript("OnClick", function(_, mouseButton)
            PaladinPower:OnCellClick(cell, mouseButton)
        end)
        cell:SetScript("OnMouseWheel", function(_, delta)
            PaladinPower:OnCellWheel(cell, delta)
        end)
        cell:SetScript("OnEnter", function()
            PaladinPower:ShowCellTooltip(cell)
        end)
        cell:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        row.cells[column] = cell
    end

    return row
end

local function createFooterButton(window, label, onClick)
    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    button:SetSize(96, 22)
    button:SetText(label)
    button:SetScript("OnClick", onClick)

    return button
end

function PaladinPower:CreateWindow()
    local width = padding * 2 + columnOffset(self.maxClasses + 1) + cellSize

    ---@class PaladinPowerWindow : Frame
    ---@field rows PaladinPowerWindowRow[]
    ---@field grid Frame
    local window = CreateFrame("frame", addonName .. moduleName .. "Window", UIParent)
    window:SetSize(width, 200)
    window:SetPoint("CENTER")
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:Hide()
    window.rows = {}

    ItruliaQoL:CreateBackground(window, 0.06, 0.06, 0.06, 0.95)
    ItruliaQoL:CreateBorder(window, 0, 0, 0, 1)

    window.title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    window.title:SetPoint("TOPLEFT", window, "TOPLEFT", padding + 2, -padding - 4)
    window.title:SetText("Blessing Assignments")

    local closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    closeButton:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)

    window.header = CreateFrame("frame", nil, window)
    window.header:SetPoint("TOPLEFT", window, "TOPLEFT", padding, -headerHeight)
    window.header:SetPoint("RIGHT", window, "RIGHT", -padding, 0)
    window.header:SetHeight(cellSize)

    for column = 1, self.maxClasses + 1 do
        local isAura = column > self.maxClasses
        local icon = window.header:CreateTexture(nil, "ARTWORK")

        icon:SetSize(cellSize - 6, cellSize - 6)
        icon:SetPoint("LEFT", window.header, "LEFT", columnOffset(column) + 3, 0)
        icon:SetTexCoord(unpack(iconCrop))
        icon:SetTexture(isAura and self:GetAuraIcon(1) or self:GetClassIcon(column))
    end

    window.grid = CreateFrame("frame", nil, window)
    window.grid:SetPoint("TOPLEFT", window.header, "BOTTOMLEFT", 0, -6)
    window.grid:SetPoint("RIGHT", window, "RIGHT", -padding, 0)
    window.grid:SetHeight(cellSize)

    window.empty = window.grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    window.empty:SetPoint("TOPLEFT", window.grid, "TOPLEFT", 0, -6)
    window.empty:SetText("No paladins found. Join a group, or press Refresh.")

    window.autoButton = createFooterButton(window, "Auto-Assign", function()
        PaladinPower:AutoAssign()
    end)
    window.autoButton:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", padding, padding)

    window.clearButton = createFooterButton(window, "Clear", function()
        PaladinPower:ClearFromWindow()
    end)
    window.clearButton:SetPoint("LEFT", window.autoButton, "RIGHT", 4, 0)

    window.refreshButton = createFooterButton(window, "Refresh", function()
        PaladinPower:RefreshFromWindow()
    end)
    window.refreshButton:SetPoint("LEFT", window.clearButton, "RIGHT", 4, 0)

    window.freeAssign = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
    window.freeAssign:SetSize(24, 24)
    window.freeAssign:SetPoint("BOTTOMLEFT", window.autoButton, "TOPLEFT", -4, 4)
    window.freeAssign:SetScript("OnClick", function(checkButton)
        PaladinPower:SetFreeAssign(checkButton:GetChecked())
    end)

    local freeAssignLabel = window.freeAssign:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    freeAssignLabel:SetPoint("LEFT", window.freeAssign, "RIGHT", 2, 0)
    freeAssignLabel:SetText("Free assignment: anyone may change my blessings")

    window.notice = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    window.notice:SetPoint("RIGHT", closeButton, "LEFT", -4, 0)
    window.notice:SetPoint("LEFT", window.title, "RIGHT", 8, 0)
    window.notice:SetJustifyH("RIGHT")
    window.notice:SetWordWrap(false)

    tinsert(UISpecialFrames, window:GetName())

    self.window = window

    return window
end

function PaladinPower:SetFreeAssign(value)
    self.db.freeAssign = value and true or false

    if self.paladins[self.playerName] then
        self.paladins[self.playerName].freeAssign = self.db.freeAssign
    end

    self:SendSelf()
    self:RefreshWindow()
end

function PaladinPower:ToggleWindow()
    if not self.db.enabled then
        ItruliaQoL:Print("Paladin Power is disabled.")

        return
    end

    local window = self.window or self:CreateWindow()

    if window:IsShown() then
        window:Hide()

        return
    end

    self:UpdateRoster()
    self:ScanSpells()

    if IsInGroup() then
        self:SendSelf()
        self:SendMessage("REQ")
    end

    window:Show()
    window:Raise()
    self:RefreshWindow()
end

local function paintCell(cell, texture, badge, editable)
    if texture then
        cell.icon:SetTexture(texture)
        cell.icon:Show()
    else
        cell.icon:Hide()
    end

    cell.badge:SetText(badge or "")
    cell:SetAlpha(editable and 1 or 0.6)
end

function PaladinPower:CountOverrides(name, classId)
    local byClass = self:GetStore().normalAssignments[name]
    local byTarget = byClass and byClass[classId]
    local count = 0

    for targetName in pairs(byTarget or {}) do
        if self.rosterByName[targetName] then
            count = count + 1
        end
    end

    return count
end

function PaladinPower:RefreshWindow()
    local window = self.window

    if not window or not window:IsShown() then
        return
    end

    local names = self:GetPaladinNames()

    for index, name in ipairs(names) do
        local row = window.rows[index] or createRow(window, index)
        local editable = self:CanControl(name)
        local info = self.paladins[name]

        window.rows[index] = row

        row.name:SetText(self:ShortName(name) .. ((info and info.freeAssign) and " |cff40a1af*|r" or ""))
        row.name:SetTextColor(self:GetClassColor(self.classIdByFile.PALADIN))

        for column, cell in ipairs(row.cells) do
            cell.paladin = name

            if cell.isAura then
                local aura = self:GetAuraAssignment(name)

                paintCell(cell, aura > 0 and self:GetAuraIcon(aura) or nil, nil, editable)
            else
                local blessing = self:GetClassAssignment(name, column)
                local overrides = self:CountOverrides(name, column)

                paintCell(cell, blessing > 0 and self:GetBlessingIcon(blessing) or nil, overrides > 0 and ("+" .. overrides) or nil, editable)
            end
        end

        row:Show()
    end

    for index = #names + 1, #window.rows do
        window.rows[index]:Hide()
    end

    window.empty:SetShown(#names == 0)

    local gridHeight = math.max(#names, 1) * (cellSize + cellGap)

    window.grid:SetHeight(gridHeight)
    window:SetHeight(headerHeight + cellSize + 6 + gridHeight + footerHeight)

    local passive = self:IsPassive()

    window.freeAssign:SetChecked(self.db.freeAssign)
    window.freeAssign:SetShown(self.isPaladin and not passive)

    if passive then
        window.notice:SetText("Synced through PallyPower")
    elseif not IsInGroup() then
        window.notice:SetText("Not in a group")
    else
        window.notice:SetText("")
    end
end

function PaladinPower:OnCellClick(cell, mouseButton)
    local name = cell.paladin

    if not name or not self:CanControl(name) then
        return
    end

    if cell.isAura then
        if mouseButton == "RightButton" then
            self:SetAuraAssignment(name, 0)
        else
            self:SetAuraAssignment(name, self:CycleAuraAssignment(name, 1))
        end

        return
    end

    local classId = cell.classId

    if not classId then
        return
    end

    if IsControlKeyDown() then
        self:OpenOverrideMenu(cell)

        return
    end

    local blessing = 0

    if mouseButton ~= "RightButton" then
        blessing = self:CycleClassAssignment(name, classId, 1)
    end

    if IsShiftKeyDown() then
        self:SetAllClassAssignments(name, blessing)
    else
        self:SetClassAssignment(name, classId, blessing)
    end
end

function PaladinPower:OnCellWheel(cell, delta)
    local name = cell.paladin

    if not name or not self:CanControl(name) then
        return
    end

    local step = delta > 0 and -1 or 1

    if cell.isAura then
        self:SetAuraAssignment(name, self:CycleAuraAssignment(name, step))
    elseif cell.classId then
        local blessing = self:CycleClassAssignment(name, cell.classId, step)

        if IsShiftKeyDown() then
            self:SetAllClassAssignments(name, blessing)
        else
            self:SetClassAssignment(name, cell.classId, blessing)
        end
    end
end

function PaladinPower:OpenOverrideMenu(cell)
    local paladin = cell.paladin
    local classId = cell.classId

    if not paladin or not classId or not (MenuUtil and MenuUtil.CreateContextMenu) then
        return
    end

    MenuUtil.CreateContextMenu(cell, function(_, root)
        root:CreateTitle(("%s, %s"):format(self:ShortName(paladin), self:GetClassName(classId)))

        local members = self.classMembers[classId] or {}

        if #members == 0 then
            root:CreateTitle("|cff808080Nobody of this class in the group|r")

            return
        end

        for _, entry in ipairs(members) do
            local targetName = entry.name
            local submenu = root:CreateButton(self:ShortName(targetName))

            local function isSelected(value)
                return self:GetNormalAssignment(paladin, classId, targetName) == value
            end

            local function setSelected(value)
                self:SetNormalAssignment(paladin, classId, targetName, value)
            end

            submenu:CreateRadio("Class assignment", isSelected, setSelected, 0)

            for index in ipairs(self.blessings) do
                if self:CanBuff(paladin, index) then
                    submenu:CreateRadio(self:GetBlessingName(index) or tostring(index), isSelected, setSelected, index)
                end
            end
        end
    end)
end

function PaladinPower:ShowCellTooltip(cell)
    local name = cell.paladin

    if not name then
        return
    end

    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")

    if cell.isAura then
        local aura = self:GetAuraAssignment(name)

        GameTooltip:SetText(self:ShortName(name) .. ", aura")
        GameTooltip:AddLine(aura > 0 and self:GetAuraName(aura) or "None", 1, 1, 1)

        if self:CanControl(name) then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Left-click or wheel: next aura", 0.3, 1, 0.3)
            GameTooltip:AddLine("Right-click: clear", 0.3, 1, 0.3)
        end

        GameTooltip:Show()

        return
    end

    local classId = cell.classId
    local blessing = self:GetClassAssignment(name, classId)
    local red, green, blue = self:GetClassColor(classId)

    GameTooltip:SetText(self:ShortName(name) .. ", " .. CreateColor(red, green, blue):WrapTextInColorCode(self:GetClassName(classId)))
    GameTooltip:AddLine(blessing > 0 and self:GetBlessingName(blessing) or "None", 1, 1, 1)

    local byClass = self:GetStore().normalAssignments[name]

    for targetName, override in pairs(byClass and byClass[classId] or {}) do
        if self.rosterByName[targetName] then
            GameTooltip:AddDoubleLine(self:ShortName(targetName), self:GetBlessingName(override) or "", 1, 1, 1, 0.6, 0.8, 1)
        end
    end

    if self:CanControl(name) then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click or wheel: next blessing", 0.3, 1, 0.3)
        GameTooltip:AddLine("Right-click: clear", 0.3, 1, 0.3)
        GameTooltip:AddLine("Shift-click or shift-wheel: every class", 0.3, 1, 0.3)
        GameTooltip:AddLine("Ctrl-click: per player", 0.3, 1, 0.3)
    end

    GameTooltip:Show()
end
