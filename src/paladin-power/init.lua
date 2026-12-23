local _, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "PaladinPower"

local PaladinPower = ItruliaQoL:NewModule(moduleName)

PaladinPower.isPaladin = ItruliaQoL.playerClass == "PALADIN"
PaladinPower.playerName = UnitName("player")
PaladinPower.paladins = {}
PaladinPower.roster = {}
PaladinPower.rosterByName = {}
PaladinPower.leaders = {}
PaladinPower.classMembers = {}

---@class PaladinPowerRighteousFury
---@field db table
---@field frame RighteousFuryAlertFrame?
---@field container any
---@field tracker Frame?
---@field containerError string?
---@field containerDisabled boolean?
---@field presenceKnown boolean?
---@field expirationTime number?
---@field active boolean?
local RighteousFury = {}
PaladinPower.RighteousFury = RighteousFury

local rosterDelay = 0.5
local helloDelay = 2
local tickInterval = 1

local ticker = nil

function PaladinPower:IsInCombat()
    if InCombatLockdown() then
        return true
    end

    local affectingCombat = UnitAffectingCombat("player")

    return canaccessvalue(affectingCombat) and affectingCombat or false
end

function PaladinPower:GetPlayerName()
    local name = GetUnitName("player", true)

    if not name or not canaccessvalue(name) then
        name = UnitName("player")
    end

    return name
end

function PaladinPower:ShortName(name)
    if not name then
        return ""
    end

    return (strsplit(" -", name))
end

-- Senders arrive as "Name-Realm" and, on Forever, sometimes with the surname in the
-- realm slot. Roster entries are keyed by GetUnitName(unit, true), so both get folded
-- onto the roster's spelling.
function PaladinPower:NormalizeName(name)
    if not name or not canaccessvalue(name) or name == "" then
        return nil
    end

    name = Ambiguate(name, "none")

    local realm = GetNormalizedRealmName()

    if realm and realm ~= "" then
        local suffix = "-" .. realm

        if name:sub(-#suffix) == suffix then
            name = name:sub(1, -#suffix - 1)
        end
    end

    if name == UnitName("player") then
        return self.playerName
    end

    if self.rosterByName[name] then
        return name
    end

    if name:find("-", 1, true) then
        local spaced = name:gsub("%-", " ")

        if self.rosterByName[spaced] then
            return spaced
        end
    end

    -- PallyPower's grid shows first names only on Forever, so a name taken from it
    -- may lack the surname. Only an unambiguous first name is resolved.
    local match = nil

    for rosterName in pairs(self.rosterByName) do
        if self:ShortName(rosterName) == name then
            if match then
                return name
            end

            match = rosterName
        end
    end

    return match or name
end

function PaladinPower:LoadProfile()
    local profile = ItruliaQoL.db.profile
    profile.PaladinPower = profile.PaladinPower or self:GetDefaults()

    local db = profile.PaladinPower

    if profile.RighteousFuryAlert then
        db.righteousFury = profile.RighteousFuryAlert
        profile.RighteousFuryAlert = nil
    end

    db.righteousFury = db.righteousFury or RighteousFury:GetDefaults()

    if db.showLabels == nil then
        db.showLabels = true
    end

    if db.showSealButton == nil then
        db.showSealButton = true
    end

    db.seal = db.seal or 0
    db.boxSpacing = db.boxSpacing or -1
    db.padding = db.padding or 4
    db.grow = db.grow or "DOWN"
    db.utilityPoint = nil

    self.db = db
    RighteousFury.db = db.righteousFury
end

function PaladinPower:LoadStore()
    local global = ItruliaQoL.db.global
    global.PaladinPower = global.PaladinPower or {}

    local store = global.PaladinPower
    store.assignments = store.assignments or {}
    store.normalAssignments = store.normalAssignments or {}
    store.auraAssignments = store.auraAssignments or {}

    self.store = store
end

-- PallyPower answers the group for this character when it is loaded too. Sending as
-- well would put conflicting rows on the wire under one name, so this module then
-- works on PallyPower's own tables and lets PallyPower send the messages.
function PaladinPower:IsPallyPowerLoaded()
    return C_AddOns.IsAddOnLoaded("PallyPower") and type(_G["PallyPower"]) == "table"
end

-- Switched off in its own settings PallyPower stops sending and drawing, so this
-- module takes over then, still on PallyPower's tables so nothing is lost when it is
-- switched back on.
function PaladinPower:IsPassive()
    if not self:IsPallyPowerLoaded() then
        return false
    end

    local options = _G["PallyPower"].opt

    return not (type(options) == "table" and options.enabled == false)
end

local passiveStore = {}

function PaladinPower:GetStore()
    if self:IsPallyPowerLoaded() then
        local assignments = _G["PallyPower_Assignments"]
        local normalAssignments = _G["PallyPower_NormalAssignments"]
        local auraAssignments = _G["PallyPower_AuraAssignments"]

        if type(assignments) == "table" and type(normalAssignments) == "table" and type(auraAssignments) == "table" then
            passiveStore.assignments = assignments
            passiveStore.normalAssignments = normalAssignments
            passiveStore.auraAssignments = auraAssignments

            return passiveStore
        end
    end

    return self.store
end

-- PallyPower edits its tables in place and fires no event, so in passive mode the
-- window and bar only learn about changes through its own refresh calls.
function PaladinPower:HookPallyPower()
    if self.pallyPowerHooked or not self:IsPallyPowerLoaded() then
        return
    end

    local pallyPower = _G["PallyPower"]

    if type(pallyPower) ~= "table" then
        return
    end

    self.pallyPowerHooked = true

    local function onPallyPowerChanged()
        if PaladinPower.db.enabled then
            PaladinPower:RequestUpdate()
        end
    end

    for _, method in ipairs({"UpdateLayout", "ParseMessage", "ClearAssignments", "SealAssign"}) do
        if type(pallyPower[method]) == "function" then
            hooksecurefunc(pallyPower, method, onPallyPowerChanged)
        end
    end
end

function PaladinPower:RequestUpdate()
    if self.updateQueued then
        return
    end

    self.updateQueued = true

    C_Timer.After(0.1, function()
        self.updateQueued = false

        if not self.db.enabled then
            return
        end

        self:RequestLayout()
        self:RefreshWindow()
    end)
end

function PaladinPower:QueueRosterUpdate()
    if self.rosterQueued then
        return
    end

    self.rosterQueued = true

    C_Timer.After(rosterDelay, function()
        self.rosterQueued = false

        if not self.db.enabled then
            return
        end

        self:UpdateRoster()
        self:RequestUpdate()
    end)
end

function PaladinPower:ScheduleHello()
    if self.helloQueued then
        return
    end

    self.helloQueued = true

    C_Timer.After(helloDelay, function()
        self.helloQueued = false

        if not self.db.enabled or not IsInGroup() then
            return
        end

        self:UpdateRoster()
        self:SendSelf()
        self:SendMessage("REQ")
        self:RequestUpdate()
    end)
end

function PaladinPower:QueueSpellScan()
    if self.spellScanQueued then
        return
    end

    self.spellScanQueued = true

    C_Timer.After(1, function()
        self.spellScanQueued = false

        if not self.db.enabled then
            return
        end

        if self:ScanSpells() then
            self:SendSelf()
        end

        self:RequestUpdate()
    end)
end

function PaladinPower:OnGroupJoined()
    for name in pairs(self.paladins) do
        if name ~= self.playerName then
            self.paladins[name] = nil
        end
    end

    self:ScheduleHello()
end

function PaladinPower:OnGroupLeft()
    for name in pairs(self.paladins) do
        if name ~= self.playerName then
            self.paladins[name] = nil
        end
    end

    if not self:IsPallyPowerLoaded() then
        local store = self:GetStore()

        wipe(store.normalAssignments)

        for name in pairs(store.assignments) do
            if name ~= self.playerName then
                store.assignments[name] = nil
            end
        end

        for name in pairs(store.auraAssignments) do
            if name ~= self.playerName then
                store.auraAssignments[name] = nil
            end
        end
    end

    self:UpdateRoster()
    self:RequestUpdate()
end

local auraProbeSpellId = 19740

function PaladinPower:AreAurasReadable()
    return ItruliaQoL:AreAurasReadable(auraProbeSpellId)
end

function PaladinPower:OnTick()
    self:ScanBuffs()
    self:UpdateBarState()
end

local function OnEvent(_, event, ...)
    if event == "CHAT_MSG_ADDON" then
        PaladinPower:OnAddonMessage(...)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if PaladinPower.refreshPending then
            PaladinPower:RefreshConfig()

            return
        end

        PaladinPower:ScanBuffs()
        PaladinPower:RequestLayout()
    elseif event == "PLAYER_REGEN_DISABLED" then
        PaladinPower:HidePopup()
        PaladinPower:UpdateBarState()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local _, _, spellId = ...

        PaladinPower:OnSpellCast(spellId)
    elseif event == "GROUP_JOINED" then
        PaladinPower:OnGroupJoined()
    elseif event == "GROUP_LEFT" then
        PaladinPower:OnGroupLeft()
    elseif event == "SPELLS_CHANGED" then
        PaladinPower:QueueSpellScan()
    elseif event == "PLAYER_ENTERING_WORLD" then
        PaladinPower.playerName = PaladinPower:GetPlayerName()
        PaladinPower:ScanSpells()
        PaladinPower:QueueRosterUpdate()

        if IsInGroup() then
            PaladinPower:ScheduleHello()
        end
    else
        PaladinPower:QueueRosterUpdate()
    end
end

function PaladinPower:OnInitialize()
    self:LoadProfile()
    self:LoadStore()
end

function PaladinPower:RefreshConfig()
    self:LoadProfile()

    if not self.eventFrame then
        self.eventFrame = CreateFrame("frame")
        self.eventFrame:SetScript("OnEvent", OnEvent)
    end

    local eventFrame = self.eventFrame

    if InCombatLockdown() then
        self.refreshPending = true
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
        self.playerName = self:GetPlayerName()

        C_ChatInfo.RegisterAddonMessagePrefix(self.commPrefix)
        self:HookPallyPower()

        eventFrame:RegisterEvent("CHAT_MSG_ADDON")
        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
        eventFrame:RegisterEvent("GROUP_JOINED")
        eventFrame:RegisterEvent("GROUP_LEFT")
        eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
        eventFrame:RegisterEvent("PARTY_LEADER_CHANGED")
        eventFrame:RegisterEvent("SPELLS_CHANGED")
        eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_ROLES_ASSIGNED")

        self:ScanSpells()
        self:UpdateRoster()
        self:EnsureBar()

        ticker = C_Timer.NewTicker(tickInterval, function()
            PaladinPower:OnTick()
        end)

        if IsInGroup() then
            self:ScheduleHello()
        end
    else
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

        if self.window then
            self.window:Hide()
        end
    end

    RighteousFury:Refresh()
    self:RequestLayout()
    self:RefreshWindow()
end

function PaladinPower:OnEnable()
    self:RefreshConfig()

    ItruliaQoL:RegisterChatCommand("blessings", function()
        self:ToggleWindow()
    end)
end

function PaladinPower:Restyle()
    if self.bar then
        self.bar:UpdateStyles()
    end

    RighteousFury:Restyle()
end

function PaladinPower:ApplyFontSettings(font)
    for _, target in ipairs({self.db.font, RighteousFury.db.font}) do
        target.fontFamily = font.fontFamily
        target.fontOutline = font.fontOutline
        target.fontShadowColor = font.fontShadowColor
        target.fontShadowXOffset = font.fontShadowXOffset
        target.fontShadowYOffset = font.fontShadowYOffset
        target.justifyH = font.justifyH
    end

    if self.db.enabled then
        self:Restyle()
    end
end

function PaladinPower:ToggleTestMode()
    if not self.db.enabled then
        return
    end

    self:RequestLayout()
    RighteousFury:ToggleTestMode()
end

function PaladinPower:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions(function()
        if self.db.enabled then
            self:Restyle()
        end

        ItruliaQoL:RefreshPreview(self)
    end)
end
