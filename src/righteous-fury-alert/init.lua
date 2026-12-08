local addonName, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "RighteousFuryAlert"

local LSM = ItruliaQoL.LSM
local LEM = ItruliaQoL.LEM
local E = ItruliaQoL.E

local RighteousFuryAlert = ItruliaQoL:NewModule(moduleName)

local righteousFurySpellId = 25780
RighteousFuryAlert.spellId = righteousFurySpellId
RighteousFuryAlert.clipMargin = 4
local righteousFuryDuration = 1800
local improvedRighteousFuryTalents = {20468, 20469, 20470}
local expiringThreshold = 180
local iconGap = 4
local iconZoom = (1 - 1 / 1.3) / 2
local tickInterval = 0.5

-- Aura reads throw or quietly return nil in combat on Forever, so a read only counts
-- out of combat. In combat the last known expiration stands, moved forward by casts.
-- nil means missing, 0 means present without an expiration.
RighteousFuryAlert.expirationTime = nil

local function safeRegisterEvent(frame, event)
    pcall(frame.RegisterEvent, frame, event)
end

function RighteousFuryAlert:ReadAura()
    if UnitAffectingCombat("player") then
        return
    end

    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, righteousFurySpellId)

    if not ok or issecretvalue(aura) then
        return
    end

    if not aura then
        self.expirationTime = nil

        return
    end

    local expirationTime = aura.expirationTime

    if issecretvalue(expirationTime) or type(expirationTime) ~= "number" then
        return
    end

    self.expirationTime = expirationTime
end

function RighteousFuryAlert:IsRelevant()
    if ItruliaQoL.playerClass ~= "PALADIN" then
        return false
    end

    if not ItruliaQoL:IsSpellKnown(righteousFurySpellId) then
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

-- "missing", "expiring" or nil when nothing should show. With a container, "missing"
-- is only a candidate: the engine hides it while the buff is up.
function RighteousFuryAlert:GetState()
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

function RighteousFuryAlert:GetText(state)
    if not self.db.showText then
        return ""
    end

    if state == "expiring" then
        return self.db.expiringText or ""
    end

    return self.db.missingText or ""
end

local function OnEvent(self, event, unit, castGUID, spellId)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not issecretvalue(spellId) and spellId == righteousFurySpellId then
            RighteousFuryAlert.expirationTime = GetTime() + righteousFuryDuration
        end
    elseif event == "PLAYER_DEAD" then
        RighteousFuryAlert.expirationTime = nil
    elseif event == "SPELLS_CHANGED" then
        RighteousFuryAlert:UpdateContainerFilters()
        RighteousFuryAlert:ReadAura()
    else
        RighteousFuryAlert:ReadAura()
    end

    self:UpdateAlert()
end

local function OnUpdate(self, elapsed)
    self.timeSinceLastUpdate = (self.timeSinceLastUpdate or 0) + elapsed

    if self.timeSinceLastUpdate < tickInterval then
        return
    end

    self.timeSinceLastUpdate = 0
    self:UpdateAlert()
end

function RighteousFuryAlert:GenerateFrame(name, parent)
    local frame = CreateFrame("frame", name, parent or UIParent)
    PixelUtil.SetPoint(frame, "CENTER", frame:GetParent() or UIParent, "CENTER", 0, 150)
    PixelUtil.SetSize(frame, 28, 28)

    frame.clip = CreateFrame("frame", nil, frame)
    frame.clip:SetPoint("TOPLEFT", frame, "TOPLEFT", -RighteousFuryAlert.clipMargin, RighteousFuryAlert.clipMargin)
    frame.clip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", RighteousFuryAlert.clipMargin, -RighteousFuryAlert.clipMargin)
    frame.clip:SetClipsChildren(true)

    frame.display = CreateFrame("frame", nil, frame.clip)
    frame.display:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.display:Hide()

    frame.icon = CreateFrame("frame", nil, frame.display)
    frame.icon.texture = frame.icon:CreateTexture(nil, "ARTWORK")
    frame.icon.texture:SetAllPoints()
    frame.icon.texture:SetTexCoord(iconZoom, 1 - iconZoom, iconZoom, 1 - iconZoom)
    frame.icon.border = ItruliaQoL:CreateBorder(frame.icon, 0, 0, 0, 1)

    frame.text = frame.display:CreateFontString(nil, "OVERLAY")
    frame.text:SetFont(LSM:Fetch("font", "Expressway"), 14, "OUTLINE")
    frame.text:SetJustifyH("CENTER")

    function frame:Layout(state)
        local db = RighteousFuryAlert.db
        local text = RighteousFuryAlert:GetText(state)
        local showText = text ~= ""
        local showIcon = db.showIcon
        local textWidth = 0
        local textHeight = 0

        self.text:SetText(text)
        self.text:SetShown(showText)
        self.icon:SetShown(showIcon)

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

        self.icon:ClearAllPoints()
        self.text:ClearAllPoints()

        if showIcon then
            PixelUtil.SetPoint(self.icon, "LEFT", self.display, "LEFT", 0, 0)
        end

        if showText and showIcon then
            PixelUtil.SetPoint(self.text, "LEFT", self.icon, "RIGHT", iconGap, 0)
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
            RighteousFuryAlert:AnchorDisplay(self, gated)
        end

        self.display:Show()
    end

    function frame:UpdateAlert()
        if ItruliaQoL.testMode then
            self:ShowAlert("missing", false)

            return
        end

        local state = RighteousFuryAlert:GetState()

        if state then
            self:ShowAlert(state, state == "missing")
        else
            self.display:Hide()
        end
    end

    function frame:UpdateStyles()
        local db = RighteousFuryAlert.db
        local font = db.font

        if not E then
            self:ClearAllPoints()
            PixelUtil.SetPoint(self, db.point.point, self:GetParent() or UIParent, db.point.point, db.point.x, db.point.y)
        end

        self:SetFrameStrata(font.frameStrata or "BACKGROUND")
        self:SetFrameLevel(font.frameLevel or 1)

        self.icon.texture:SetTexture(C_Spell.GetSpellTexture(righteousFurySpellId))
        PixelUtil.SetSize(self.icon, db.iconSize, db.iconSize)
        self.icon.border:SetFrameStrata(self.icon:GetFrameStrata())
        self.icon.border:SetFrameLevel(self.icon:GetFrameLevel() + 2)
        self.icon.border:UpdateSize()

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

function RighteousFuryAlert:EnsureFrame()
    if self.frame then
        return self.frame
    end

    local frame = self:GenerateFrame(addonName .. moduleName)
    self.frame = frame

    if ItruliaQoL.playerClass == "PALADIN" then
        frame:RegisterEvent("PLAYER_ENTERING_WORLD")
        frame:RegisterEvent("PLAYER_REGEN_ENABLED")
        frame:RegisterEvent("PLAYER_DEAD")
        frame:RegisterEvent("PLAYER_ALIVE")
        frame:RegisterEvent("PLAYER_UNGHOST")
        frame:RegisterEvent("SPELLS_CHANGED")
        frame:RegisterEvent("GROUP_ROSTER_UPDATE")
        frame:RegisterUnitEvent("UNIT_AURA", "player")
        frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        frame:RegisterUnitEvent("UNIT_ENTERED_VEHICLE", "player")
        frame:RegisterUnitEvent("UNIT_EXITED_VEHICLE", "player")
        safeRegisterEvent(frame, "PLAYER_ROLES_ASSIGNED")
        safeRegisterEvent(frame, "PLAYER_TALENT_UPDATE")
        safeRegisterEvent(frame, "TRAIT_CONFIG_UPDATED")

        self:EnsureContainer()
    end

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
        LEM:AddFrame(frame, function(_, layoutName, point, x, y)
            self.db.point = {point = point, x = x, y = y}
        end, self:GetDefaults().point)
    end

    return frame
end

function RighteousFuryAlert:OnInitialize()
    local profile = ItruliaQoL.db.profile
    profile.RighteousFuryAlert = profile.RighteousFuryAlert or self:GetDefaults()
    self.db = profile.RighteousFuryAlert
end

function RighteousFuryAlert:RefreshConfig()
    local profile = ItruliaQoL.db.profile
    profile.RighteousFuryAlert = profile.RighteousFuryAlert or self:GetDefaults()
    self.db = profile.RighteousFuryAlert

    if self.db.enabled then
        local frame = self:EnsureFrame()

        frame:UpdateStyles()
        frame:SetScript("OnEvent", OnEvent)

        if ItruliaQoL.playerClass == "PALADIN" then
            frame:SetScript("OnUpdate", OnUpdate)
        end

        self:ReadAura()
        frame:UpdateAlert()
    elseif self.frame then
        self.frame:SetScript("OnEvent", nil)
        self.frame:SetScript("OnUpdate", nil)
        self.frame.display:Hide()
    end
end

function RighteousFuryAlert:ApplyFontSettings(font)
    self.db.font.fontFamily = font.fontFamily
    self.db.font.fontOutline = font.fontOutline
    self.db.font.fontShadowColor = font.fontShadowColor
    self.db.font.fontShadowXOffset = font.fontShadowXOffset
    self.db.font.fontShadowYOffset = font.fontShadowYOffset
    self.db.font.justifyH = font.justifyH

    if self.frame then
        self.frame:UpdateStyles()
    end
end

function RighteousFuryAlert:OnEnable()
    self:RefreshConfig()
end

function RighteousFuryAlert:ToggleTestMode()
    if not self.db.enabled or not self.frame then
        return
    end

    self.frame:UpdateAlert()
end

function RighteousFuryAlert:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions(function()
        if self.frame then
            self.frame:UpdateStyles()
        end

        ItruliaQoL:RefreshPreview(self)
    end)
end
