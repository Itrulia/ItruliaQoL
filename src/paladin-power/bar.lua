local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "PaladinPower"

local LSM = ItruliaQoL.LSM
local LEM = ItruliaQoL.LEM
local E = ItruliaQoL.E

local PaladinPower = ItruliaQoL:GetModule(moduleName)
local RighteousFury = PaladinPower.RighteousFury

local iconCrop = {0.08, 0.92, 0.08, 0.92}
local fallbackIcon = 134400
local kingsBlessing = 3
local labelGap = 6
local titleSizeOffset = -2

local stateColors = {
    missing = {1, 0.2, 0.2, 1},
    expiring = {1, 0.82, 0, 1},
    ok = {0, 0, 0, 1},
    idle = {0, 0, 0, 1},
}

local backgroundColors = {
    missing = {0.7, 0.1, 0.1, 0.6},
    expiring = {0.7, 0.1, 0.1, 0.6},
    single = {0.1, 0.35, 0.85, 0.6},
    ok = {0.1, 0.55, 0.1, 0.6},
    idle = {0, 0, 0, 0.45},
}

local statusColors = {
    missing = {1, 0.3, 0.3},
    expiring = {1, 0.82, 0},
    ok = {0.6, 1, 0.6},
    idle = {0.6, 0.6, 0.6},
}

local function formatRemaining(seconds)
    if not seconds or seconds == math.huge then
        return ""
    end

    if seconds >= 3600 then
        return ("%dh"):format(math.floor(seconds / 3600))
    end

    if seconds >= 60 then
        return ("%dm"):format(math.floor(seconds / 60))
    end

    return ("%ds"):format(math.max(0, math.floor(seconds)))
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

local function createButton(bar, key, secure)
    local barName = bar:GetName()

    ---@class PaladinPowerButton : Button
    ---@field key string
    ---@field kind string
    ---@field classId number?
    ---@field secure boolean
    ---@field targets table<string, table>
    ---@field painted boolean?
    local button = CreateFrame("Button", barName and (barName .. key) or nil, bar, secure and "SecureActionButtonTemplate" or nil)
    button.key = key
    button.secure = secure
    button.targets = {}

    if secure then
        button:RegisterForClicks("AnyUp", "AnyDown")
    end

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetAllPoints()
    button.background:SetColorTexture(0, 0, 0, 0.45)

    button.tileBorder = ItruliaQoL:CreateBorder(button, 0, 0, 0, 1)

    button.iconFrame = CreateFrame("frame", nil, button)

    button.icon = button.iconFrame:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(unpack(iconCrop))

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button.iconFrame)
    highlight:SetColorTexture(1, 1, 1, 0.15)

    button.border = ItruliaQoL:CreateBorder(button.iconFrame, 0, 0, 0, 1)

    button.classIcon = button.border:CreateTexture(nil, "OVERLAY")
    button.classIcon:SetTexCoord(unpack(iconCrop))
    button.classIcon:SetPoint("TOPLEFT", button.iconFrame, "TOPLEFT", 1, -1)

    button.timer = button.border:CreateFontString(nil, "OVERLAY")
    button.timer:SetPoint("BOTTOM", button.iconFrame, "BOTTOM", 0, 2)

    button.count = button.border:CreateFontString(nil, "OVERLAY")
    button.count:SetPoint("TOPRIGHT", button.iconFrame, "TOPRIGHT", -2, -2)

    button.title = button:CreateFontString(nil, "OVERLAY")
    button.title:SetWordWrap(false)

    button.status = button:CreateFontString(nil, "OVERLAY")
    button.status:SetWordWrap(false)

    for _, fontString in ipairs({button.timer, button.count, button.title, button.status}) do
        applyFont(fontString, PaladinPower.db.font)
    end

    button:SetScript("OnEnter", function()
        if secure and button.kind == "class" and not InCombatLockdown() then
            PaladinPower:ShowClassPopup(button)

            return
        end

        PaladinPower:ShowButtonTooltip(button)
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    if secure then
        button:EnableMouseWheel(true)
        button:SetScript("OnMouseWheel", function(_, delta)
            PaladinPower:OnBarWheel(button, delta)
        end)
        button:SetScript("PreClick", function()
            PaladinPower:PrepareButton(button)
        end)
        button:SetScript("PostClick", function(_, mouseButton)
            PaladinPower:OnButtonClicked(button, mouseButton)
        end)
    end

    return button
end

-- Sizes of one button for the current settings. With labels the name and status sit
-- to the right of the icon on a vertical bar and under it on a horizontal one.
local function getButtonMetrics(db)
    local size = db.buttonSize
    local vertical = db.orientation == "VERTICAL"
    local labels = db.showLabels ~= false
    local lineHeight = db.font.fontSize
    local textHeight = lineHeight * 2 + titleSizeOffset
    local padding = db.padding or 4
    local metrics = {
        size = size,
        vertical = vertical,
        labels = labels,
        padding = padding,
        titleHeight = lineHeight + titleSizeOffset,
        statusHeight = lineHeight,
    }

    -- With labels the font and the padding size the box, and the icon matches the
    -- height of the text block. The button size is left to plain icons.
    if not labels then
        metrics.width = size
        metrics.height = size
    elseif vertical then
        metrics.height = textHeight + padding * 2
        metrics.iconSize = metrics.height
        metrics.textWidth = math.max(84, metrics.height * 2)
        metrics.width = metrics.iconSize + labelGap + metrics.textWidth + 4
    else
        metrics.iconSize = textHeight + padding * 2
        metrics.textWidth = math.max(metrics.iconSize, 60)
        metrics.width = metrics.textWidth
        metrics.height = metrics.iconSize + padding * 2 + textHeight
    end

    return metrics
end

local function layoutButton(button, metrics, font)
    local size = metrics.size
    local labels = metrics.labels

    button:SetSize(metrics.width, metrics.height)

    local iconSize = metrics.iconSize or size

    button.iconFrame:ClearAllPoints()
    button.iconFrame:SetSize(iconSize, iconSize)
    button.title:ClearAllPoints()
    button.status:ClearAllPoints()

    if metrics.titleHeight then
        button.title:SetHeight(metrics.titleHeight)
        button.status:SetHeight(metrics.statusHeight)
        button.title:SetJustifyV("MIDDLE")
        button.status:SetJustifyV("MIDDLE")
    end

    if labels and metrics.vertical then
        button.iconFrame:SetPoint("LEFT", button, "LEFT", 0, 0)
        local centerOffset = (metrics.statusHeight - metrics.titleHeight) / 2
        button.title:SetPoint("BOTTOMLEFT", button.iconFrame, "RIGHT", labelGap, centerOffset)
        button.status:SetPoint("TOPLEFT", button.title, "BOTTOMLEFT", 0, 0)
        button.title:SetJustifyH("LEFT")
        button.status:SetJustifyH("LEFT")
    else
        button.iconFrame:SetPoint("TOP", button, "TOP", 0, 0)
        button.title:SetPoint("TOP", button.iconFrame, "BOTTOM", 0, -(metrics.padding or 0))
        button.status:SetPoint("TOP", button.title, "BOTTOM", 0, 0)
        button.title:SetJustifyH("CENTER")
        button.status:SetJustifyH("CENTER")
    end

    button.title:SetWidth(metrics.textWidth or size)
    button.status:SetWidth(metrics.textWidth or size)
    button.title:SetShown(labels)
    button.status:SetShown(labels)
    button.timer:SetShown(not labels)
    button.count:SetShown(not labels)

    button.classIcon:SetSize(math.floor(size * 0.4), math.floor(size * 0.4))
    button.border:UpdateSize()
    button.tileBorder:UpdateSize()

    applyFont(button.timer, font)
    applyFont(button.count, font)
    applyFont(button.title, font, titleSizeOffset)
    applyFont(button.status, font)
end

-- The utility bar holds seal, aura and fury, the main bar Auto and the classes. The
-- preview draws both kinds on one bar, with the utility row on top.
function PaladinPower:CreateBar(name, parent, isPreview, isUtility)
    ---@class PaladinPowerBuffBar : Frame
    ---@field buttons table<string, PaladinPowerButton>
    ---@field shown PaladinPowerButton[]
    ---@field isPreview boolean
    ---@field isUtility boolean
    local bar = CreateFrame("frame", name, parent or UIParent)
    bar.buttons = {}
    bar.shown = {}
    bar.isPreview = isPreview and true or false
    bar.isUtility = isUtility and true or false
    PixelUtil.SetSize(bar, 36, 36)

    if not isPreview then
        PixelUtil.SetPoint(bar, "CENTER", UIParent, "CENTER", 0, 0)
    end

    function bar:GetButton(entry)
        local button = self.buttons[entry.key]

        if not button then
            button = createButton(self, entry.key, not self.isPreview)
            self.buttons[entry.key] = button
        end

        button.kind = entry.kind
        button.classId = entry.classId

        return button
    end

    -- Chained buttons are placed with plain offsets: PixelUtil rounds each one on its
    -- own and the gaps would drift.
    -- Compact entries (seal, aura, fury) share one icon-only row across the bar ahead
    -- of the rest, so the row runs sideways on a vertical bar and downwards on a
    -- horizontal one. The box spacing counts physical pixels, so its default of -1
    -- lets neighbouring boxes share a single border line at any UI scale.
    function bar:Layout(entries)
        local db = PaladinPower.db
        local metrics = getButtonMetrics(db)
        local spacing = (db.boxSpacing or -1) * PixelUtil.GetNearestPixelSize(1, self:GetEffectiveScale(), 1)
        local vertical = metrics.vertical
        local compactMetrics = {size = metrics.size, vertical = vertical, labels = false, width = metrics.size, height = metrics.size}
        local step = (vertical and metrics.height or metrics.width) + spacing
        local compactStep = metrics.size + db.spacing
        local used = {}
        local compactCount = 0
        local compactIndex = 0
        local mainCount = 0

        for _, entry in ipairs(entries) do
            if entry.compact then
                compactCount = compactCount + 1
            end
        end

        local mainStart = compactCount > 0 and compactStep or 0
        local placements = {}

        wipe(self.shown)

        for index, entry in ipairs(entries) do
            local button = self:GetButton(entry)
            local along, across, height

            used[entry.key] = true
            self.shown[index] = button

            if entry.compact then
                layoutButton(button, compactMetrics, db.font)
                across = compactIndex * compactStep
                along = 0
                height = metrics.size
                compactIndex = compactIndex + 1
            else
                layoutButton(button, metrics, db.font)
                along = mainStart + mainCount * step
                across = 0
                height = metrics.height
                mainCount = mainCount + 1
            end

            if vertical then
                placements[index] = {button = button, x = across, y = along, height = height}
            else
                placements[index] = {button = button, x = along, y = across, height = height}
            end

            button:Show()
        end

        for key, button in pairs(self.buttons) do
            if not used[key] then
                button:Hide()
            end
        end

        local length = mainCount > 0 and (mainStart + mainCount * step - spacing) or metrics.size
        local compactWidth = compactCount * compactStep - db.spacing
        local breadth = math.max(mainCount > 0 and (vertical and metrics.width or metrics.height) or 0, compactWidth, metrics.size)

        local totalHeight = vertical and length or breadth

        if vertical then
            self:SetSize(breadth, length)
        else
            self:SetSize(length, breadth)
        end

        -- Growing up mirrors the bar top to bottom, so the first box sits at the
        -- anchored bottom edge and the icon row ends up below the boxes.
        local growUp = db.grow == "UP"

        for _, placement in ipairs(placements) do
            local offsetY = placement.y

            if growUp then
                offsetY = totalHeight - placement.y - placement.height
            end

            placement.button:ClearAllPoints()
            placement.button:SetPoint("TOPLEFT", self, "TOPLEFT", placement.x, -offsetY)
        end
    end

    -- The buttons are secure, so their parent cannot be moved, resized or hidden in combat.
    function bar:UpdateStyles()
        local db = PaladinPower.db

        if self.isPreview then
            local samples = PaladinPower:GetPreviewEntries()

            self:Layout(samples)

            for index, sample in ipairs(samples) do
                PaladinPower:PaintButton(self.shown[index], sample)
            end

            return
        end

        if InCombatLockdown() then
            PaladinPower.layoutPending = true

            return
        end

        PaladinPower.layoutPending = false

        local growUp = db.grow == "UP"

        -- The utility bar has no mover of its own: it rides on the end the buff bar
        -- grows away from, or in front of it on a horizontal one.
        if self.isUtility then
            self:ClearAllPoints()

            if db.orientation == "VERTICAL" then
                if growUp then
                    self:SetPoint("TOPLEFT", PaladinPower.bar, "BOTTOMLEFT", 0, -db.spacing)
                else
                    self:SetPoint("BOTTOMLEFT", PaladinPower.bar, "TOPLEFT", 0, db.spacing)
                end
            elseif growUp then
                self:SetPoint("BOTTOMRIGHT", PaladinPower.bar, "BOTTOMLEFT", -db.spacing, 0)
            else
                self:SetPoint("TOPRIGHT", PaladinPower.bar, "TOPLEFT", -db.spacing, 0)
            end
        else
            -- The movers move a fixed anchor the size of one box, and the bar hangs off
            -- its top or bottom edge, so adding or removing boxes never shifts that edge.
            local anchor = PaladinPower.anchor
            local metrics = getButtonMetrics(db)

            anchor:SetSize(metrics.width, metrics.height)

            if not E then
                anchor:ClearAllPoints()
                PixelUtil.SetPoint(anchor, db.point.point, UIParent, db.point.point, db.point.x, db.point.y)
            end

            self:ClearAllPoints()

            if growUp then
                self:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", 0, 0)
            else
                self:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
            end
        end

        self:SetFrameStrata(db.font.frameStrata or "MEDIUM")
        self:SetFrameLevel(db.font.frameLevel or 1)

        local entries = PaladinPower:GetBarEntries(self.isUtility)

        self:Layout(entries)
        self:SetShown(PaladinPower:ShouldShowBar(entries))

        -- EllesmereUI's apply only reaches the main bar, through its global name, so
        -- the utility bar anchored to it is restyled from here.
        local utilityBar = PaladinPower.utilityBar

        if not self.isUtility and utilityBar then
            utilityBar:UpdateStyles()
        end

        PaladinPower:UpdateBarState()
    end

    return bar
end

function PaladinPower:EnsureBar()
    if self.bar then
        return self.bar
    end

    if not self.isPaladin then
        return nil
    end

    ---@class PaladinPowerAnchor : Frame
    local anchor = CreateFrame("frame", addonName .. moduleName .. "Anchor", UIParent)
    local metrics = getButtonMetrics(self.db)

    anchor:SetSize(metrics.width, metrics.height)
    anchor:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    self.anchor = anchor

    local bar = self:CreateBar(addonName .. moduleName, UIParent, false, false)
    self.bar = bar
    self.utilityBar = self:CreateBar(addonName .. moduleName .. "Utility", UIParent, false, true)

    function anchor:UpdateStyles()
        bar:UpdateStyles()
    end

    -- The mover keeps the name it had when it moved the bar itself, so ElvUI keeps
    -- the saved position.
    if E then
        E:CreateMover(anchor, bar:GetName() .. "Mover", moduleName, nil,
            nil,
            nil,
            "ALL,ITRULIA",
            function()
                return self.db.enabled
            end,
            addonName .. "," .. moduleName
        )
    elseif ItruliaQoL.EUI then
        ItruliaQoL:CreateEUIMover(self, anchor, moduleName)
    else
        LEM:AddFrame(anchor, function(_, _, point, x, y)
            self.db.point = {point = point, x = x, y = y}
        end, self:GetDefaults().point)
    end

    return bar
end

function PaladinPower:GetLiveBars()
    local bars = {}

    if self.bar then
        bars[#bars + 1] = self.bar
    end

    if self.utilityBar then
        bars[#bars + 1] = self.utilityBar
    end

    return bars
end

function PaladinPower:RequestLayout()
    if InCombatLockdown() then
        self.layoutPending = true

        return
    end

    if not self.bar then
        if not self.db.enabled or not self:EnsureBar() then
            return
        end
    end

    if self.db.enabled then
        self.bar:UpdateStyles()

        return
    end

    self.layoutPending = false

    for _, bar in ipairs(self:GetLiveBars()) do
        bar:Hide()
    end
end

-- Seal, aura and fury on the utility bar, Auto and the classes on the main one.
function PaladinPower:GetBarEntries(utility)
    local entries = {}

    if not self.isPaladin then
        return entries
    end

    local db = self.db

    if utility then
        if db.showSealButton and self:GetSelectedSeal() > 0 then
            entries[#entries + 1] = {key = "Seal", kind = "seal", compact = true}
        end

        if db.showAuraButton and self:GetFirstKnownAura() > 0 then
            entries[#entries + 1] = {key = "Aura", kind = "aura", compact = true}
        end

        if db.showRighteousFuryButton and RighteousFury:IsKnown() then
            entries[#entries + 1] = {key = "RighteousFury", kind = "righteousFury", compact = true}
        end

        return entries
    end

    if db.showAutoButton then
        entries[#entries + 1] = {key = "Auto", kind = "auto"}
    end

    for classId = 1, self.maxClasses do
        if #(self.classMembers[classId] or {}) > 0 then
            entries[#entries + 1] = {key = "Class" .. classId, kind = "class", classId = classId}
        end
    end

    return entries
end

function PaladinPower:ShouldShowBar(entries)
    if not self.db.enabled or not self.isPaladin or #entries == 0 then
        return false
    end

    return IsInGroup() or self.db.showSolo or ItruliaQoL.testMode
end

function PaladinPower:GetPreviewEntries()
    local db = self.db
    local entries = {}

    if db.showSealButton then
        entries[#entries + 1] = {key = "Seal", kind = "seal", compact = true, icon = self:GetSealIcon(3), state = "idle"}
    end

    if db.showAuraButton then
        entries[#entries + 1] = {key = "Aura", kind = "aura", compact = true, icon = self:GetAuraIcon(1), state = "ok"}
    end

    if db.showRighteousFuryButton then
        entries[#entries + 1] = {key = "RighteousFury", kind = "righteousFury", compact = true, icon = C_Spell.GetSpellTexture(RighteousFury.spellId), timer = "24m", state = "ok"}
    end

    if db.showAutoButton then
        entries[#entries + 1] = {key = "Auto", kind = "auto", icon = self:GetBlessingIcon(kingsBlessing), count = "2", state = "missing", title = "Auto", status = "2 missing"}
    end

    local samples = {
        {classId = 1, blessing = 2, timer = "52m", state = "ok"},
        {classId = 3, blessing = 1, count = "1", timer = "38m", state = "missing", status = "1 missing"},
        {classId = 7, blessing = kingsBlessing, count = "1", timer = "41m", state = "single", status = "1 missing"},
    }

    for _, sample in ipairs(samples) do
        entries[#entries + 1] = {
            key = "Class" .. sample.classId,
            kind = "class",
            classId = sample.classId,
            icon = self:GetBlessingIcon(sample.blessing),
            count = sample.count,
            timer = sample.timer,
            state = sample.state,
            title = self:GetClassName(sample.classId),
            titleColor = {self:GetClassColor(sample.classId)},
            status = sample.status or sample.timer,
        }
    end

    return entries
end

function PaladinPower:HasOwnBlessing(entry)
    if not entry.classId then
        return false
    end

    local override = self:GetNormalAssignment(self.playerName, entry.classId, entry.name)

    return override > 0 and override ~= self:GetClassAssignment(self.playerName, entry.classId)
end

-- A member the class's Greater Blessing takes care of: no blessing of their own and a
-- class blessing this paladin knows the greater rank of.
function PaladinPower:IsCoveredByGreater(entry)
    if not entry.classId or self:HasOwnBlessing(entry) then
        return false
    end

    local classBlessing = self:GetClassAssignment(self.playerName, entry.classId)

    return classBlessing > 0 and self:KnowsGreaterBlessing(classBlessing)
end

-- The member most in need within one pass, missing first, then the shortest time
-- left. "greater" covers the class through its Greater Blessing, "single" everyone the
-- greater pass leaves out (their own blessing, or no greater rank known), and "normal"
-- everyone with the plain blessing they are assigned.
function PaladinPower:PickTarget(classId, pass)
    local members = classId and self.classMembers[classId] or self.roster
    local greater = pass == "greater"
    local best = nil

    for _, entry in ipairs(members or {}) do
        local blessing = 0

        if greater then
            if self:IsCoveredByGreater(entry) then
                blessing = self:GetClassAssignment(self.playerName, entry.classId)
            end
        elseif pass == "normal" or not self:IsCoveredByGreater(entry) then
            blessing = self:GetAssignedBlessing(entry)
        end

        if blessing > 0 then
            local spell = self:GetBlessingSpell(blessing, self:GetUnitLevel(entry.unit), greater)
            local rangeSpell = greater and self:GetGreaterBlessingName(blessing) or self:GetBlessingName(blessing)

            if spell and self:IsUnitTargetable(entry.unit, rangeSpell) then
                local remaining = self:GetBuffRemaining(entry.name, blessing) or 0

                if not best or remaining < best.remaining then
                    best = {entry = entry, spell = spell, blessing = blessing, greater = greater, remaining = remaining}
                end
            end
        end
    end

    return best
end

-- Greater Blessings first, then the single blessings. Once nothing is missing or
-- running out, a click refreshes whichever buff is oldest.
function PaladinPower:PickPrimaryTarget(classId)
    local threshold = (self.db.refreshMinutes or 5) * 60
    local greaterPick = self:PickTarget(classId, "greater")
    local singlePick = self:PickTarget(classId, "single")

    if greaterPick and greaterPick.remaining < threshold then
        return greaterPick
    end

    if singlePick and singlePick.remaining < threshold then
        return singlePick
    end

    if greaterPick and singlePick then
        return singlePick.remaining < greaterPick.remaining and singlePick or greaterPick
    end

    return greaterPick or singlePick
end

local function setTarget(button, suffix, pick)
    if pick then
        button:SetAttribute("type" .. suffix, "spell")
        button:SetAttribute("spell" .. suffix, pick.spell)
        button:SetAttribute("unit" .. suffix, pick.entry.unit)
    else
        button:SetAttribute("type" .. suffix, nil)
    end

    button.targets[suffix] = pick
end

-- Attributes only change out of combat. In combat a button keeps the target it was
-- last prepared with, which the ticker keeps current until the pull.
function PaladinPower:PrepareButton(button)
    if InCombatLockdown() or not button.secure then
        return
    end

    if button.kind == "righteousFury" then
        local spellName = RighteousFury:GetSpellName()

        button:SetAttribute("type1", spellName and "spell" or nil)
        button:SetAttribute("spell1", spellName)
        button:SetAttribute("unit1", "player")
        button:SetAttribute("type2", spellName and "macro" or nil)
        button:SetAttribute("macrotext2", spellName and ("/cancelaura " .. spellName) or nil)

        return
    end

    if button.kind == "aura" then
        local spellName = self:GetAuraName(self:GetAuraAssignment(self.playerName))

        button:SetAttribute("type", spellName and "spell" or nil)
        button:SetAttribute("spell", spellName)
        button:SetAttribute("unit", "player")

        return
    end

    if button.kind == "seal" then
        local spellName = self:GetSealName(self:GetSelectedSeal())

        button:SetAttribute("type", spellName and "spell" or nil)
        button:SetAttribute("spell", spellName)
        button:SetAttribute("unit", "player")

        return
    end

    local classId = button.kind == "class" and button.classId or nil
    setTarget(button, "1", self:PickPrimaryTarget(classId))
    setTarget(button, "2", self:PickTarget(classId, "normal"))
end

function PaladinPower:PrepareAllButtons()
    if InCombatLockdown() then
        return
    end

    for _, bar in ipairs(self:GetLiveBars()) do
        for _, button in ipairs(bar.shown) do
            self:PrepareButton(button)
        end
    end
end

function PaladinPower:OnButtonClicked(button, mouseButton)
    local suffix = mouseButton == "RightButton" and "2" or "1"
    local pick = button.targets and button.targets[suffix]

    if not pick then
        return
    end

    self.pendingCast = {
        name = pick.entry.name,
        classId = pick.entry.classId,
        blessing = pick.blessing,
        greater = pick.greater,
        time = GetTime(),
    }
end

function PaladinPower:SummarizeMembers(members)
    local threshold = (self.db.refreshMinutes or 5) * 60
    local total = 0
    local missing = 0
    local lowest = nil

    local classNeeds = false
    local singleNeeds = false

    for _, entry in ipairs(members or {}) do
        local blessing = self:IsUnitOnline(entry.unit) and self:GetAssignedBlessing(entry) or 0

        if blessing > 0 then
            total = total + 1

            local remaining = self:GetBuffRemaining(entry.name, blessing)
            local needs = not remaining or remaining < threshold

            if not remaining then
                missing = missing + 1
            elseif not lowest or remaining < lowest then
                lowest = remaining
            end

            if needs then
                if self:HasOwnBlessing(entry) then
                    singleNeeds = true
                else
                    classNeeds = true
                end
            end
        end
    end

    local state = "ok"

    if classNeeds then
        state = "missing"
    elseif singleNeeds then
        state = "single"
    end

    return state, missing, lowest, total
end

function PaladinPower:GetButtonVisual(button)
    if button.kind == "righteousFury" then
        local remaining = RighteousFury:GetRemaining()
        local relevant = RighteousFury:IsRelevant()
        local state = "ok"

        if not remaining then
            state = relevant and "missing" or "idle"
        elseif relevant and RighteousFury:IsExpiring(remaining) then
            state = "expiring"
        end

        local status = formatRemaining(remaining)

        if not remaining then
            status = relevant and "missing" or "off"
        elseif status == "" then
            status = "active"
        end

        return {
            icon = C_Spell.GetSpellTexture(RighteousFury.spellId),
            timer = formatRemaining(remaining),
            state = state,
            dim = not remaining,
            title = "Fury",
            status = status,
            statusState = state,
        }
    end

    if button.kind == "aura" then
        local aura = self:GetAuraAssignment(self.playerName)

        if aura == 0 then
            return {
                icon = self:GetAuraIcon(self:GetFirstKnownAura()),
                state = "idle",
                dim = true,
            }
        end

        local active = self:IsAuraActive(aura)

        return {
            icon = self:GetAuraIcon(aura),
            state = active and "ok" or "missing",
            dim = not active,
        }
    end

    if button.kind == "seal" then
        return {
            icon = self:GetSealIcon(self:GetSelectedSeal()),
            state = "idle",
        }
    end

    local classId = button.kind == "class" and button.classId or nil
    local members = classId and self.classMembers[classId] or self.roster
    local state, missing, lowest, total = self:SummarizeMembers(members)
    local blessing = classId and self:GetClassAssignment(self.playerName, classId) or 0
    local pick = button.targets["1"]

    if blessing == 0 then
        blessing = pick and pick.blessing or kingsBlessing
    end

    if not classId then
        blessing = pick and pick.blessing or kingsBlessing
    end

    local status = formatRemaining(lowest)
    local statusState = state

    if total == 0 then
        if classId and self:GetClassAssignment(self.playerName, classId) > 0 then
            status = "offline"
        else
            status = classId and "scroll to assign" or "nothing assigned"
        end

        state = "idle"
        statusState = "idle"
    elseif missing > 0 then
        status = missing .. " missing"
    elseif status == "" then
        status = "active"
    end

    local title = "Auto"
    local titleColor = nil

    if classId then
        title = self:GetClassName(classId)
        titleColor = {self:GetClassColor(classId)}
    end

    return {
        icon = self:GetBlessingIcon(blessing),
        classId = classId,
        count = missing > 0 and tostring(missing) or "",
        timer = formatRemaining(lowest),
        state = state,
        dim = total == 0 or (not InCombatLockdown() and button.targets["2"] == nil),
        title = title,
        titleColor = titleColor,
        status = status,
        statusState = statusState,
    }
end

function PaladinPower:PaintButton(button, visual)
    if not button then
        return
    end

    button.icon:SetTexture(visual.icon or fallbackIcon)
    button.icon:SetDesaturated(visual.dim or false)

    local labels = self.db.showLabels ~= false

    if visual.classId and not labels then
        button.classIcon:SetTexture(self:GetClassIcon(visual.classId))
        button.classIcon:Show()
    else
        button.classIcon:Hide()
    end

    button.timer:SetText(visual.timer or "")
    button.count:SetText(visual.count or "")
    button.title:SetText(visual.title or "")
    button.status:SetText(visual.status or "")

    local titleColor = visual.titleColor

    if titleColor then
        button.title:SetTextColor(titleColor[1], titleColor[2], titleColor[3])
    else
        button.title:SetTextColor(1, 0.82, 0)
    end

    if visual.state == "idle" then
        button.status:SetTextColor(0.6, 0.6, 0.6)
    else
        button.status:SetTextColor(1, 1, 1)
    end

    local background = backgroundColors[visual.state] or backgroundColors.idle

    button.background:SetColorTexture(background[1], background[2], background[3], background[4])
end

function PaladinPower:UpdateBarState()
    self:PrepareAllButtons()

    -- In combat nothing can be read, so the bars keep the look they had before it. Out
    -- of combat they paint from the remembered buffs even while auras are secret, as
    -- they are for a whole battleground. A button that was never painted is always
    -- painted, so it never shows up blank.
    local readable = self:AreAurasReadable()

    local affectingCombat = UnitAffectingCombat("player")
    local inCombat = InCombatLockdown() or (canaccessvalue(affectingCombat) and affectingCombat or false)
    local frozen = inCombat and not readable

    for _, bar in ipairs(self:GetLiveBars()) do
        if bar:IsShown() then
            for _, button in ipairs(bar.shown) do
                if not frozen or not button.painted then
                    self:PaintButton(button, self:GetButtonVisual(button))
                    button.painted = true
                end
            end
        end
    end

    self:RefreshPopup()
end

local function addMemberLines(members)
    local playerName = PaladinPower.playerName

    for _, entry in ipairs(members or {}) do
        local blessing = PaladinPower:GetAssignedBlessing(entry)

        if blessing > 0 then
            local remaining = PaladinPower:GetBuffRemaining(entry.name, blessing)
            local red, green, blue = PaladinPower:GetClassColor(entry.classId)
            local status
            local statusRed, statusGreen, statusBlue = 1, 1, 1

            if not PaladinPower:IsUnitOnline(entry.unit) then
                status = "offline"
                statusRed, statusGreen, statusBlue = 0.5, 0.5, 0.5
            elseif not remaining then
                status = "missing"
                statusRed, statusGreen, statusBlue = 1, 0.3, 0.3
            else
                status = remaining == math.huge and "active" or formatRemaining(remaining)
            end

            if PaladinPower:GetNormalAssignment(playerName, entry.classId, entry.name) > 0 then
                status = (PaladinPower:GetBlessingName(blessing) or "") .. ", " .. status
            end

            GameTooltip:AddDoubleLine(PaladinPower:ShortName(entry.name), status, red, green, blue, statusRed, statusGreen, statusBlue)
        end
    end
end

function PaladinPower:ShowButtonTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")

    if button.kind == "righteousFury" then
        local remaining = RighteousFury:GetRemaining()

        GameTooltip:SetText(RighteousFury:GetSpellName() or "Righteous Fury")
        GameTooltip:AddLine(remaining and ("Active, %s left."):format(formatRemaining(remaining)) or "Not active.", 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click: cast", 0.3, 1, 0.3)
        GameTooltip:AddLine("Right-click: cancel", 0.3, 1, 0.3)
    elseif button.kind == "aura" then
        local aura = self:GetAuraAssignment(self.playerName)

        if aura > 0 then
            GameTooltip:SetText(self:GetAuraName(aura) or "Aura")
            GameTooltip:AddLine(self:IsAuraActive(aura) and "Active." or "Not active.", 1, 1, 1)
        else
            GameTooltip:SetText("Aura")
            GameTooltip:AddLine("No aura assigned to you.", 1, 1, 1)
        end

        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click: cast your assigned aura", 0.3, 1, 0.3)
        GameTooltip:AddLine("Scroll: change your aura", 0.3, 1, 0.3)
    elseif button.kind == "seal" then
        GameTooltip:SetText(self:GetSealName(self:GetSelectedSeal()) or "Seal")
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click: cast", 0.3, 1, 0.3)
        GameTooltip:AddLine("Scroll: change seal", 0.3, 1, 0.3)
    elseif button.kind == "class" then
        local red, green, blue = self:GetClassColor(button.classId)
        local blessing = self:GetClassAssignment(self.playerName, button.classId)

        GameTooltip:SetText(self:GetClassName(button.classId), red, green, blue)

        if blessing > 0 then
            GameTooltip:AddLine(self:GetBlessingName(blessing) or "", 1, 1, 1)
        end

        GameTooltip:AddLine(" ")
        addMemberLines(self.classMembers[button.classId])
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click: Greater Blessing first, then each player's own", 0.3, 1, 0.3)
        GameTooltip:AddLine("Right-click: whoever needs it most, never a Greater Blessing", 0.3, 1, 0.3)
        GameTooltip:AddLine("Scroll: change the blessing for this class", 0.3, 1, 0.3)
        GameTooltip:AddLine("Shift-scroll: same, and drop every player's own pick", 0.3, 1, 0.3)
    else
        GameTooltip:SetText("Auto Blessing")
        GameTooltip:AddLine("Buffs whoever needs one of your blessings most.", 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        addMemberLines(self.roster)
    end

    if InCombatLockdown() and (button.kind == "class" or button.kind == "auto") then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Targets are locked in combat.", 1, 0.82, 0)
    end

    GameTooltip:Show()
end

function PaladinPower:OnBarWheel(button, delta)
    if InCombatLockdown() then
        return
    end

    local step = delta > 0 and -1 or 1
    local playerName = self.playerName

    if button.kind == "class" and button.classId then
        local classId = button.classId

        self:SetClassAssignment(playerName, classId, self:CycleClassAssignment(playerName, classId, step, true))

        if IsShiftKeyDown() then
            self:ClearNormalAssignments(playerName, classId)
        end
    elseif button.kind == "aura" then
        self:SetAuraAssignment(playerName, self:CycleAuraAssignment(playerName, step, true))
    elseif button.kind == "seal" then
        self:CycleSeal(step)
    else
        return
    end

    self:UpdateBarState()

    if GameTooltip:IsOwned(button) then
        self:ShowButtonTooltip(button)
    end
end

local popupWidth = 230
local popupPadding = 6
local popupTitleHeight = 22
local popupRowHeight = 30
local popupIconSize = 24
local popupHideDelay = 0.25

local function shortBlessingName(index)
    local name = PaladinPower:GetBlessingName(index)

    return name and (name:gsub("^Blessing of ", "")) or "None"
end

local function createPopupRow(popup)
    ---@class PaladinPowerPopupRow : Button
    ---@field entry table?
    ---@field blessing number?
    local row = CreateFrame("Button", nil, popup, "SecureActionButtonTemplate")
    row:SetSize(popupWidth - popupPadding * 2, popupRowHeight)
    row:RegisterForClicks("AnyUp", "AnyDown")
    row:EnableMouseWheel(true)

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)

    row.iconFrame = CreateFrame("frame", nil, row)
    row.iconFrame:SetSize(popupIconSize, popupIconSize)
    row.iconFrame:SetPoint("LEFT", row, "LEFT", 2, 0)

    row.icon = row.iconFrame:CreateTexture(nil, "ARTWORK")
    row.icon:SetAllPoints()
    row.icon:SetTexCoord(unpack(iconCrop))

    row.border = ItruliaQoL:CreateBorder(row.iconFrame, 0, 0, 0, 1)

    row.status = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.status:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.status:SetJustifyH("RIGHT")

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("TOPLEFT", row.iconFrame, "TOPRIGHT", 6, 1)
    row.name:SetPoint("RIGHT", row, "RIGHT", -52, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("BOTTOMLEFT", row.iconFrame, "BOTTOMRIGHT", 6, -1)
    row.detail:SetPoint("RIGHT", row, "RIGHT", -52, 0)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)

    row:SetScript("OnMouseWheel", function(_, delta)
        PaladinPower:OnPopupWheel(row, delta)
    end)
    row:SetScript("PostClick", function(_, mouseButton)
        PaladinPower:OnPopupClick(row, mouseButton)
    end)

    return row
end

function PaladinPower:EnsurePopup()
    if self.popup then
        return self.popup
    end

    ---@class PaladinPowerPopup : Frame
    ---@field rows PaladinPowerPopupRow[]
    ---@field owner PaladinPowerButton?
    ---@field classId number?
    ---@field leaveTime number?
    local popup = CreateFrame("frame", addonName .. moduleName .. "Popup", UIParent)
    popup:SetFrameStrata("DIALOG")
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:Hide()
    popup.rows = {}

    ItruliaQoL:CreateBackground(popup, 0.06, 0.06, 0.06, 0.95)
    ItruliaQoL:CreateBorder(popup, 0, 0, 0, 1)

    popup.title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    popup.title:SetPoint("TOPLEFT", popup, "TOPLEFT", popupPadding + 2, -popupPadding)
    popup.title:SetPoint("RIGHT", popup, "RIGHT", -popupPadding, 0)
    popup.title:SetJustifyH("LEFT")
    popup.title:SetWordWrap(false)

    popup.hint = popup:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    popup.hint:SetPoint("BOTTOMLEFT", popup, "BOTTOMLEFT", popupPadding + 2, popupPadding)
    popup.hint:SetWidth(popupWidth - popupPadding * 2 - 4)
    popup.hint:SetJustifyH("LEFT")
    popup.hint:SetText("Scroll a player to pick their blessing. Click casts it, right-click goes back to the class blessing.")

    popup:SetScript("OnUpdate", function(_, elapsed)
        PaladinPower:OnPopupUpdate(elapsed)
    end)

    self.popup = popup

    return popup
end

function PaladinPower:HidePopup()
    if self.popup and not InCombatLockdown() then
        self.popup:Hide()
    end
end

-- The rows are secure, which makes the whole popup protected: it is only shown,
-- moved, filled and hidden out of combat, and closed as combat starts.
function PaladinPower:ShowClassPopup(button)
    local classId = button.classId
    local members = classId and self.classMembers[classId]

    if InCombatLockdown() or not members or #members == 0 then
        self:ShowButtonTooltip(button)

        return
    end

    GameTooltip:Hide()

    local popup = self:EnsurePopup()
    popup.owner = button
    popup.classId = classId
    popup.leaveTime = nil
    popup:Show()

    self:ScanBuffs()
    self:RefreshPopup()

    popup:ClearAllPoints()

    if self.db.orientation == "VERTICAL" then
        local fitsRight = (button:GetRight() or 0) + popupWidth + 4 <= UIParent:GetRight()

        if fitsRight then
            popup:SetPoint("TOPLEFT", button.iconFrame, "TOPRIGHT", 4, 0)
        else
            popup:SetPoint("TOPRIGHT", button.iconFrame, "TOPLEFT", -4, 0)
        end
    else
        local fitsBelow = (button:GetBottom() or 0) - popup:GetHeight() - 4 >= 0

        if fitsBelow then
            popup:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -4)
        else
            popup:SetPoint("BOTTOMLEFT", button, "TOPLEFT", 0, 4)
        end
    end
end

function PaladinPower:RefreshPopup()
    local popup = self.popup

    if not popup or not popup:IsShown() or InCombatLockdown() then
        return
    end

    local classId = popup.classId
    local members = self.classMembers[classId] or {}
    local playerName = self.playerName
    local classBlessing = self:GetClassAssignment(playerName, classId)
    local red, green, blue = self:GetClassColor(classId)
    local threshold = (self.db.refreshMinutes or 5) * 60

    popup.title:SetText(("%s, %s"):format(
        CreateColor(red, green, blue):WrapTextInColorCode(self:GetClassName(classId)),
        classBlessing > 0 and shortBlessingName(classBlessing) or "nothing assigned"
    ))

    for index, entry in ipairs(members) do
        local row = popup.rows[index] or createPopupRow(popup)
        local override = self:GetNormalAssignment(playerName, classId, entry.name)
        local blessing = override > 0 and override or classBlessing

        popup.rows[index] = row
        row.entry = entry
        row.blessing = blessing

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", popup, "TOPLEFT", popupPadding, -(popupPadding + popupTitleHeight + (index - 1) * popupRowHeight))

        row.icon:SetTexture(blessing > 0 and self:GetBlessingIcon(blessing) or fallbackIcon)
        row.icon:SetDesaturated(blessing == 0)
        row.name:SetText(self:ShortName(entry.name))
        row.name:SetTextColor(red, green, blue)

        if override > 0 then
            row.detail:SetText(shortBlessingName(override) .. ", own pick")
            row.detail:SetTextColor(0.6, 0.8, 1)
        elseif blessing > 0 then
            row.detail:SetText(shortBlessingName(blessing) .. ", class blessing")
            row.detail:SetTextColor(0.6, 0.6, 0.6)
        else
            row.detail:SetText("Nothing assigned")
            row.detail:SetTextColor(0.6, 0.6, 0.6)
        end

        local state = "idle"

        if not self:IsUnitOnline(entry.unit) then
            row.status:SetText("offline")
        elseif blessing > 0 then
            local remaining = self:GetBuffRemaining(entry.name, blessing)

            if not remaining then
                state = "missing"
                row.status:SetText("missing")
            elseif remaining == math.huge then
                state = "ok"
                row.status:SetText("active")
            else
                state = remaining < threshold and "expiring" or "ok"
                row.status:SetText(formatRemaining(remaining))
            end
        else
            row.status:SetText("")
        end

        local statusColor = statusColors[state]
        local borderColor = stateColors[state]

        row.status:SetTextColor(statusColor[1], statusColor[2], statusColor[3])
        row.border:SetBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4])

        local spell = blessing > 0 and self:GetBlessingSpell(blessing, self:GetUnitLevel(entry.unit), false) or nil

        row:SetAttribute("type1", spell and "spell" or nil)
        row:SetAttribute("spell1", spell)
        row:SetAttribute("unit1", entry.unit)
        row:Show()
    end

    for index = #members + 1, #popup.rows do
        popup.rows[index].entry = nil
        popup.rows[index]:Hide()
    end

    local hintHeight = popup.hint:GetStringHeight()

    popup:SetSize(popupWidth, popupPadding * 2 + popupTitleHeight + #members * popupRowHeight + 6 + hintHeight)
end

function PaladinPower:OnPopupUpdate(elapsed)
    local popup = self.popup

    if not popup or InCombatLockdown() then
        return
    end

    local owner = popup.owner

    if popup:IsMouseOver() or (owner and owner:IsVisible() and owner:IsMouseOver()) then
        popup.leaveTime = nil

        return
    end

    popup.leaveTime = (popup.leaveTime or 0) + elapsed

    if popup.leaveTime >= popupHideDelay then
        popup:Hide()
    end
end

function PaladinPower:OnPopupWheel(row, delta)
    local entry = row.entry

    if InCombatLockdown() or not entry or not entry.classId then
        return
    end

    local step = delta > 0 and -1 or 1
    local blessing = self:CycleNormalAssignment(self.playerName, entry.classId, entry.name, step)

    self:SetNormalAssignment(self.playerName, entry.classId, entry.name, blessing)
    self:RefreshPopup()
    self:UpdateBarState()
end

function PaladinPower:OnPopupClick(row, mouseButton)
    local entry = row.entry

    if not entry then
        return
    end

    if mouseButton == "RightButton" then
        if not InCombatLockdown() and entry.classId then
            self:SetNormalAssignment(self.playerName, entry.classId, entry.name, 0)
            self:RefreshPopup()
            self:UpdateBarState()
        end

        return
    end

    if row.blessing and row.blessing > 0 then
        self.pendingCast = {
            name = entry.name,
            classId = entry.classId,
            blessing = row.blessing,
            greater = false,
            time = GetTime(),
        }
    end
end
