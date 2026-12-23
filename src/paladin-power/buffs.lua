local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

-- Aura reads are denied in combat on Forever, so what a scan finds out of combat is
-- remembered and counted down. Casts from the bar move it forward in combat too.
-- name -> blessing -> expiration time, 0 for a buff without one.
local memory = {}
local durations = {}
local greaterDurations = {}
local auraActive = {}

local defaultDuration = 3600
local pendingCastWindow = 10

local function readBool(value)
    return value ~= nil and canaccessvalue(value) and value and true or false
end

-- true, expiration, duration when the buff is up; false when it is not; nil when the
-- client would not say.
local function readAura(unit, spellName)
    if not spellName then
        return false
    end

    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, spellName, "HELPFUL")

    if not ok or not canaccessvalue(aura) then
        return nil
    end

    if aura == nil then
        return false
    end

    local expiration = aura.expirationTime
    local duration = aura.duration

    if not canaccessvalue(expiration) or not canaccessvalue(duration) then
        return true, 0, 0
    end

    return true, expiration or 0, duration or 0
end

local function remember(name, blessing, expiration)
    memory[name] = memory[name] or {}
    memory[name][blessing] = expiration
end

local function forget(name, blessing)
    if memory[name] then
        memory[name][blessing] = nil
    end
end

function PaladinPower:ReadUnitBlessing(unit, blessing)
    local found, expiration, duration = readAura(unit, self:GetBlessingName(blessing))

    if found then
        return true, expiration, duration, false
    end

    local greaterFound, greaterExpiration, greaterDuration = readAura(unit, self:GetGreaterBlessingName(blessing))

    if greaterFound then
        return true, greaterExpiration, greaterDuration, true
    end

    if found == nil or greaterFound == nil then
        return nil
    end

    return false
end

-- Seconds left, math.huge for a buff without an expiration, nil when missing.
function PaladinPower:GetBuffRemaining(name, blessing)
    local byBlessing = memory[name]
    local expiration = byBlessing and byBlessing[blessing]

    if not expiration then
        return nil
    end

    if expiration == 0 then
        return math.huge
    end

    local remaining = expiration - GetTime()

    if remaining <= 0 then
        return nil
    end

    return remaining
end

function PaladinPower:IsAuraActive(index)
    return auraActive[index] == true
end

-- A buff that is found is real even while auras are secret, but a miss is only
-- believed while they are readable, since secret auras read as missing.
function PaladinPower:ScanBuffs()
    if not self.db.enabled then
        return
    end

    local readable = self:AreAurasReadable()

    for _, entry in ipairs(self.roster) do
        local blessing = self:GetAssignedBlessing(entry)

        if readBool(UnitIsDeadOrGhost(entry.unit)) then
            memory[entry.name] = nil
        elseif blessing > 0 and readBool(UnitIsVisible(entry.unit)) then
            local found, expiration, duration, greater = self:ReadUnitBlessing(entry.unit, blessing)

            if found then
                remember(entry.name, blessing, expiration)

                if duration and duration > 0 then
                    local learned = greater and greaterDurations or durations

                    learned[blessing] = duration
                end
            elseif found == false and readable then
                forget(entry.name, blessing)
            end
        end
    end

    for index = 1, self.maxAuras do
        if auraActive[index] ~= nil or index == self:GetAuraAssignment(self.playerName) then
            local found = readAura("player", self:GetAuraName(index))

            if found or (found == false and readable) then
                auraActive[index] = found
            end
        end
    end
end

function PaladinPower:ForgetAllBuffs()
    wipe(memory)
end

-- Spell ids for Forever's ranks are not guaranteed to match vanilla, so a cast that
-- misses the id tables is matched by name.
function PaladinPower:ResolveCast(spellId)
    local blessingInfo = self.spellToBlessing[spellId]

    if blessingInfo then
        return "blessing", blessingInfo.blessing, blessingInfo.greater
    end

    local auraIndex = self.spellToAura[spellId]

    if auraIndex then
        return "aura", auraIndex
    end

    local spellName = C_Spell.GetSpellName(spellId)

    if not spellName then
        return nil
    end

    for index in ipairs(self.blessings) do
        if spellName == self:GetBlessingName(index) then
            return "blessing", index, false
        end

        if spellName == self:GetGreaterBlessingName(index) then
            return "blessing", index, true
        end
    end

    for index = 1, self.maxAuras do
        if spellName == self:GetAuraName(index) then
            return "aura", index
        end
    end

    return nil
end

function PaladinPower:OnSpellCast(spellId)
    if not canaccessvalue(spellId) or not spellId then
        return
    end

    local kind, index, greater = self:ResolveCast(spellId)

    if kind == "aura" then
        wipe(auraActive)
        auraActive[index] = true
    elseif kind == "blessing" then
        local pending = self.pendingCast

        if pending and pending.blessing == index and GetTime() - pending.time < pendingCastWindow then
            local duration = (greater and greaterDurations or durations)[index] or defaultDuration
            local expiration = GetTime() + duration

            if greater and pending.classId then
                for _, entry in ipairs(self.classMembers[pending.classId] or {}) do
                    remember(entry.name, index, expiration)
                end
            elseif pending.name then
                remember(pending.name, index, expiration)
            end

            self.pendingCast = nil
        end
    else
        return
    end

    self:UpdateBarState()
end
