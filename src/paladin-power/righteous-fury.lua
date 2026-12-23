local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "PaladinPower"

local LSM = ItruliaQoL.LSM
local LEM = ItruliaQoL.LEM
local E = ItruliaQoL.E

local PaladinPower = ItruliaQoL:GetModule(moduleName)
local RighteousFury = PaladinPower.RighteousFury

-- The frame and mover keep the names the standalone Righteous Fury Alert had, so
-- positions saved by ElvUI, EllesmereUI and Edit Mode carry over.
local frameName = addonName .. "RighteousFuryAlert"
local moverName = "RighteousFuryAlert"

local righteousFurySpellId = 25780
RighteousFury.spellId = righteousFurySpellId
RighteousFury.clipMargin = 4
local righteousFuryDuration = 1800
local improvedRighteousFuryTalents = {20468, 20469, 20470}
local expiringThreshold = 180
local iconGap = 4
local iconZoom = (1 - 1 / 1.3) / 2
local tickInterval = 0.5

-- Secret auras read as missing on Forever, in combat and for whole battlegrounds. A
-- found buff always counts, a miss only while auras are readable. Otherwise the last
-- known expiration stands, moved forward by casts.
-- nil means missing, 0 means present without an expiration.
RighteousFury.expirationTime = nil

function RighteousFury:GetSpellName()
    return C_Spell.GetSpellName(righteousFurySpellId)
end

function RighteousFury:IsKnown()
    return PaladinPower.isPaladin and ItruliaQoL:IsSpellKnown(righteousFurySpellId)
end

function RighteousFury:ReadAura()
    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, righteousFurySpellId)

    if not ok or issecretvalue(aura) then
        return
    end

    if not aura then
        if ItruliaQoL:AreAurasReadable(righteousFurySpellId) then
            self.expirationTime = nil
        end

        return
    end

    local expirationTime = aura.expirationTime

    if issecretvalue(expirationTime) or type(expirationTime) ~= "number" then
        return
    end

    self.expirationTime = expirationTime
end

function RighteousFury:IsRelevant()
    if not self:IsKnown() then
        return false
    end

    if UnitGroupRolesAssigned("player") == "TANK" then
        return true
    end

    for _, talentId in ipairs(improvedRighteousFuryTalents) do
        if ItruliaQoL:IsSpellKnown(talentId) then
            return true
        end
    end

    return false
end

-- Seconds left, math.huge without an expiration, nil when missing.
function RighteousFury:GetRemaining()
    if not self.expirationTime then
        return nil
    end

    if self.expirationTime == 0 then
        return math.huge
    end

    local remaining = self.expirationTime - GetTime()

    if remaining <= 0 then
        return nil
    end

    return remaining
end

function RighteousFury:IsExpiring(remaining)
    return remaining ~= nil and remaining <= expiringThreshold
end

-- "missing", "expiring" or nil when nothing should show. With a container, "missing"
-- is only a candidate: the engine hides it while the buff is up.
function RighteousFury:GetState()
    if not self:IsRelevant() then
        return nil
    end

    if UnitIsDeadOrGhost("player") or UnitInVehicle("player") then
        return nil
    end

    local remaining = self.expirationTime and self.expirationTime > 0 and self.expirationTime - GetTime()

    if remaining and remaining > 0 and remaining <= expiringThreshold then
        return "expiring"
    end

    if self.container then
        return "missing"
    end

    if not self.expirationTime or (remaining and remaining <= 0) then
        return "missing"
    end

    return nil
end

function RighteousFury:GetText(state)
    if not self.db.showText then
        return ""
    end

    if state == "expiring" then
        return self.db.expiringText or ""
    end

    return self.db.missingText or ""
end

function RighteousFury:OnStateChanged()
    if self.active and self.frame then
        self.frame:UpdateAlert()
    end

    PaladinPower:UpdateBarState()
end

local function OnTrackerEvent(_, event, _, _, spellId)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not issecretvalue(spellId) and spellId == righteousFurySpellId then
            RighteousFury.expirationTime = GetTime() + righteousFuryDuration
        end
    elseif event == "PLAYER_DEAD" then
        RighteousFury.expirationTime = nil
    elseif event == "SPELLS_CHANGED" then
        RighteousFury:UpdateContainerFilters()
        RighteousFury:ReadAura()
    else
        RighteousFury:ReadAura()
    end

    RighteousFury:OnStateChanged()
end

local function OnAlertUpdate(self, elapsed)
    self.timeSinceLastUpdate = (self.timeSinceLastUpdate or 0) + elapsed

    if self.timeSinceLastUpdate < tickInterval then
        return
    end

    self.timeSinceLastUpdate = 0
    self:UpdateAlert()
end

function RighteousFury:SetTracking(enabled)
    if enabled and not self.tracker then
        local tracker = CreateFrame("frame")

        tracker:RegisterEvent("PLAYER_ENTERING_WORLD")
        tracker:RegisterEvent("PLAYER_REGEN_ENABLED")
        tracker:RegisterEvent("PLAYER_DEAD")
        tracker:RegisterEvent("PLAYER_ALIVE")
        tracker:RegisterEvent("PLAYER_UNGHOST")
        tracker:RegisterEvent("SPELLS_CHANGED")
        tracker:RegisterEvent("GROUP_ROSTER_UPDATE")
        tracker:RegisterUnitEvent("UNIT_AURA", "player")
        tracker:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        tracker:RegisterUnitEvent("UNIT_ENTERED_VEHICLE", "player")
        tracker:RegisterUnitEvent("UNIT_EXITED_VEHICLE", "player")
        pcall(tracker.RegisterEvent, tracker, "PLAYER_ROLES_ASSIGNED")
        pcall(tracker.RegisterEvent, tracker, "PLAYER_TALENT_UPDATE")
        pcall(tracker.RegisterEvent, tracker, "TRAIT_CONFIG_UPDATED")

        self.tracker = tracker
    end

    if self.tracker then
        self.tracker:SetScript("OnEvent", enabled and OnTrackerEvent or nil)
    end

    if enabled then
        self:ReadAura()
    end
end

function RighteousFury:GenerateFrame(name, parent)
    ---@class RighteousFuryAlertFrame : Frame
    ---@field clip Frame
    ---@field display Frame
    ---@field icon Frame
    ---@field text FontString
    ---@field state string?
    ---@field gated boolean?
    ---@field timeSinceLastUpdate number?
    local frame = CreateFrame("frame", name, parent or UIParent)
    PixelUtil.SetPoint(frame, "CENTER", frame:GetParent() or UIParent, "CENTER", 0, 150)
    PixelUtil.SetSize(frame, 28, 28)

    frame.clip = CreateFrame("frame", nil, frame)
    frame.clip:SetPoint("TOPLEFT", frame, "TOPLEFT", -RighteousFury.clipMargin, RighteousFury.clipMargin)
    frame.clip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", RighteousFury.clipMargin, -RighteousFury.clipMargin)
    frame.clip:SetClipsChildren(true)

    frame.display = CreateFrame("frame", nil, frame.clip)
    frame.display:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.display:Hide()

    ---@class RighteousFuryAlertIcon : Frame
    ---@field texture Texture
    local icon = CreateFrame("frame", nil, frame.display)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(iconZoom, 1 - iconZoom, iconZoom, 1 - iconZoom)
    icon.border = ItruliaQoL:CreateBorder(icon, 0, 0, 0, 1)
    frame.icon = icon

    frame.text = frame.display:CreateFontString(nil, "OVERLAY")
    frame.text:SetFont(LSM:Fetch("font", "Expressway"), 14, "OUTLINE")
    frame.text:SetJustifyH("CENTER")

    function frame:Layout(state)
        local db = RighteousFury.db
        local text = RighteousFury:GetText(state)
        local showText = text ~= ""
        local showIcon = db.showIcon
        local textWidth = 0
        local textHeight = 0

        self.text:SetText(text)
        self.text:SetShown(showText)
        icon:SetShown(showIcon)

        if showText then
            textWidth = self.text:GetStringWidth()
            textHeight = self.text:GetStringHeight()
        end

        local width = 0

        if showIcon then
            width = db.iconSize
        end

        if showText then
            width = width + textWidth

            if showIcon then
                width = width + iconGap
            end
        end

        local height = math.max(showIcon and db.iconSize or 0, textHeight)

        PixelUtil.SetSize(self, math.max(width, 1), math.max(height, 1))
        PixelUtil.SetSize(self.display, math.max(width, 1), math.max(height, 1))

        icon:ClearAllPoints()
        self.text:ClearAllPoints()

        if showIcon then
            PixelUtil.SetPoint(icon, "LEFT", self.display, "LEFT", 0, 0)
        end

        if showText and showIcon then
            PixelUtil.SetPoint(self.text, "LEFT", icon, "RIGHT", iconGap, 0)
        elseif showText then
            self.text:SetPoint(db.font.justifyH or "CENTER")
        end
    end

    function frame:ShowAlert(state, gated)
        if self.state ~= state then
            self.state = state
            self:Layout(state)
        end

        if self.gated ~= gated then
            self.gated = gated
            RighteousFury:AnchorDisplay(self, gated)
        end

        self.display:Show()
    end

    function frame:UpdateAlert()
        if ItruliaQoL.testMode then
            self:ShowAlert("missing", false)

            return
        end

        local state = RighteousFury:GetState()

        if state then
            self:ShowAlert(state, state == "missing")
        else
            self.display:Hide()
        end
    end

    function frame:UpdateStyles()
        local db = RighteousFury.db
        local font = db.font

        if not E then
            self:ClearAllPoints()
            PixelUtil.SetPoint(self, db.point.point, self:GetParent() or UIParent, db.point.point, db.point.x, db.point.y)
        end

        self:SetFrameStrata(font.frameStrata or "BACKGROUND")
        self:SetFrameLevel(font.frameLevel or 1)

        icon.texture:SetTexture(C_Spell.GetSpellTexture(righteousFurySpellId))
        PixelUtil.SetSize(icon, db.iconSize, db.iconSize)
        icon.border:SetFrameStrata(icon:GetFrameStrata())
        icon.border:SetFrameLevel(icon:GetFrameLevel() + 2)
        icon.border:UpdateSize()

        self.text:SetFont(LSM:Fetch("font", font.fontFamily), font.fontSize, font.fontOutline)
        self.text:SetJustifyH(font.justifyH or "CENTER")
        self.text:SetTextColor(db.color.r, db.color.g, db.color.b, db.color.a)

        if font.fontOutline ~= "OUTLINESLUG" then
            self.text:SetShadowColor(font.fontShadowColor.r, font.fontShadowColor.g, font.fontShadowColor.b, font.fontShadowColor.a)
            self.text:SetShadowOffset(font.fontShadowXOffset, font.fontShadowYOffset)
        else
            self.text:SetShadowColor(0, 0, 0, 0)
            self.text:SetShadowOffset(0, 0)
        end

        self:Layout(self.state or "missing")
    end

    return frame
end

function RighteousFury:EnsureFrame()
    if self.frame then
        return self.frame
    end

    local frame = self:GenerateFrame(frameName)
    self.frame = frame

    if PaladinPower.isPaladin then
        self:EnsureContainer()
    end

    if E then
        E:CreateMover(frame, frame:GetName() .. "Mover", moverName, nil,
            nil,
            nil,
            "ALL,ITRULIA",
            function()
                return PaladinPower.db.enabled and self.db.enabled
            end,
            addonName .. "," .. moduleName
        )
    elseif ItruliaQoL.EUI then
        ItruliaQoL:CreateEUIMover(self, frame, moverName)
    else
        LEM:AddFrame(frame, function(_, _, point, x, y)
            self.db.point = {point = point, x = x, y = y}
        end, self:GetDefaults().point)
    end

    return frame
end

function RighteousFury:Refresh()
    local moduleEnabled = PaladinPower.db.enabled

    self:SetTracking(moduleEnabled and PaladinPower.isPaladin)
    self.active = moduleEnabled and self.db.enabled

    if self.active then
        local frame = self:EnsureFrame()

        frame:UpdateStyles()

        if PaladinPower.isPaladin then
            frame:SetScript("OnUpdate", OnAlertUpdate)
        end

        self:ReadAura()
        frame:UpdateAlert()
    elseif self.frame then
        self.frame:SetScript("OnUpdate", nil)
        self.frame.display:Hide()
    end
end

function RighteousFury:Restyle()
    if self.active and self.frame then
        self.frame:UpdateStyles()
    end
end

function RighteousFury:ToggleTestMode()
    if not self.active or not self.frame then
        return
    end

    self.frame:UpdateAlert()
end
