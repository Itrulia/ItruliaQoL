local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

-- Class slots, blessing slots and aura slots are PallyPower's wire format on Forever,
-- so their order must never change.
PaladinPower.classFiles = {"WARRIOR", "ROGUE", "PRIEST", "DRUID", "PALADIN", "HUNTER", "MAGE", "WARLOCK", "SHAMAN"}
PaladinPower.classIdByFile = {}

for classId, classFile in ipairs(PaladinPower.classFiles) do
    PaladinPower.classIdByFile[classFile] = classId
end

PaladinPower.maxClasses = #PaladinPower.classFiles
PaladinPower.maxSkills = 6
PaladinPower.maxAuras = 7

-- Ranks are {minimum target level, spell id}, highest rank first. Salvation stacks with
-- the other blessings on Forever and Sacrifice was never assignable, so neither is
-- offered or announced.
PaladinPower.blessings = {
    {
        key = "wisdom",
        ranks = {{55, 27142}, {50, 25290}, {44, 19854}, {34, 19853}, {24, 19852}, {14, 19850}, {4, 19742}},
        greater = {{55, 27143}, {50, 25918}, {44, 25894}},
    },
    {
        key = "might",
        ranks = {{60, 27140}, {50, 25291}, {42, 19838}, {32, 19837}, {22, 19836}, {12, 19835}, {4, 19834}, {0, 19740}},
        greater = {{60, 27141}, {50, 25916}, {42, 25782}},
    },
    {
        key = "kings",
        ranks = {{10, 20217}},
        greater = {{50, 25898}},
        unranked = true,
    },
    {
        key = "salvation",
        ranks = {{16, 1038}},
        greater = {{50, 25895}},
        unranked = true,
        unassignable = true,
    },
    {
        key = "light",
        ranks = {{59, 27144}, {50, 19979}, {40, 19978}, {30, 19977}},
        greater = {{59, 27145}, {50, 25890}},
    },
    {
        key = "sanctuary",
        ranks = {{60, 27168}, {50, 20914}, {40, 20913}, {30, 20912}, {20, 20911}},
        greater = {{60, 27169}, {50, 25899}},
    },
    {
        key = "sacrifice",
        ranks = {{60, 27148}, {52, 27147}, {44, 20729}, {36, 6940}},
        unassignable = true,
    },
}

PaladinPower.auras = {
    {key = "devotion", ranks = {10293, 10292, 1032, 10291, 643, 10290, 465}},
    {key = "retribution", ranks = {10301, 10300, 10299, 10298, 7294}},
    {key = "concentration", ranks = {19746}},
    {key = "shadowResistance", ranks = {19896, 19895, 19876}},
    {key = "frostResistance", ranks = {19898, 19897, 19888}},
    {key = "fireResistance", ranks = {19900, 19899, 19891}},
    {key = "sanctity", ranks = {20218}},
}

PaladinPower.seals = {20166, 20165, 21084, 20375, 21082, 20164, 1311656}

PaladinPower.righteousFurySpellId = 25780
PaladinPower.symbolOfKingsItemId = 21177
PaladinPower.cooldownSpells = {
    {633, 2800, 10310},
    {19752},
}

PaladinPower.spellToBlessing = {}
PaladinPower.spellToAura = {}

for index, blessing in ipairs(PaladinPower.blessings) do
    for _, rank in ipairs(blessing.ranks) do
        PaladinPower.spellToBlessing[rank[2]] = {blessing = index, greater = false}
    end

    for _, rank in ipairs(blessing.greater or {}) do
        PaladinPower.spellToBlessing[rank[2]] = {blessing = index, greater = true}
    end
end

for index, aura in ipairs(PaladinPower.auras) do
    for _, spellId in ipairs(aura.ranks) do
        PaladinPower.spellToAura[spellId] = index
    end
end

local function knows(spellId)
    return ItruliaQoL:IsSpellKnown(spellId)
end

local function parseRank(spellId)
    local ok, subtext = pcall(C_Spell.GetSpellSubtext, spellId)

    if not ok or type(subtext) ~= "string" then
        return nil
    end

    return tonumber(subtext:match("(%d+)"))
end

-- "Rank N" from the spellbook when it has one, otherwise the position in the list,
-- which counts up from the lowest rank.
local function highestKnownRank(spellIds)
    for position, spellId in ipairs(spellIds) do
        if knows(spellId) then
            return parseRank(spellId) or (#spellIds - position + 1), spellId
        end
    end

    return nil
end

local function rankIds(ranks)
    local spellIds = {}

    for _, rank in ipairs(ranks) do
        spellIds[#spellIds + 1] = rank[2]
    end

    return spellIds
end

for _, blessing in ipairs(PaladinPower.blessings) do
    blessing.spellIds = rankIds(blessing.ranks)
end

function PaladinPower:GetClassName(classId)
    local classFile = self.classFiles[classId]

    return classFile and (LOCALIZED_CLASS_NAMES_MALE[classFile] or classFile) or ""
end

function PaladinPower:GetClassIcon(classId)
    local classFile = self.classFiles[classId]

    if not classFile then
        return nil
    end

    return "Interface\\Icons\\ClassIcon_" .. classFile:sub(1, 1) .. classFile:sub(2):lower()
end

function PaladinPower:GetClassColor(classId)
    local color = RAID_CLASS_COLORS[self.classFiles[classId] or ""]

    if color then
        return color.r, color.g, color.b
    end

    return 1, 1, 1
end

local function baseSpellId(blessing)
    return blessing and blessing.ranks[#blessing.ranks][2]
end

function PaladinPower:GetBlessingName(index)
    local spellId = baseSpellId(self.blessings[index])

    return spellId and C_Spell.GetSpellName(spellId)
end

function PaladinPower:GetGreaterBlessingName(index)
    local blessing = self.blessings[index]
    local greater = blessing and blessing.greater

    return greater and C_Spell.GetSpellName(greater[#greater][2])
end

function PaladinPower:GetBlessingIcon(index)
    local spellId = baseSpellId(self.blessings[index])

    return spellId and C_Spell.GetSpellTexture(spellId)
end

function PaladinPower:GetAuraName(index)
    local aura = self.auras[index]

    return aura and C_Spell.GetSpellName(aura.ranks[#aura.ranks])
end

function PaladinPower:GetAuraIcon(index)
    local aura = self.auras[index]

    return aura and C_Spell.GetSpellTexture(aura.ranks[#aura.ranks])
end

function PaladinPower:IsBlessingAssignable(index)
    local blessing = self.blessings[index]

    return blessing ~= nil and not blessing.unassignable
end

-- Forever resolves a spell by name only when the character knows it, which covers a
-- rank whose id differs from the vanilla one.
local function knownByName(spellName)
    if not spellName then
        return nil
    end

    local ok, info = pcall(C_Spell.GetSpellInfo, spellName)

    if not ok or type(info) ~= "table" or not info.spellID then
        return nil
    end

    return parseRank(info.spellID) or 1
end

function PaladinPower:GetBlessingRank(index)
    local blessing = self.blessings[index]

    if not blessing or blessing.unassignable then
        return nil
    end

    return highestKnownRank(blessing.spellIds) or knownByName(self:GetBlessingName(index))
end

function PaladinPower:GetAuraRank(index)
    local aura = self.auras[index]

    if not aura then
        return nil
    end

    return highestKnownRank(aura.ranks) or knownByName(self:GetAuraName(index))
end

function PaladinPower:GetSealName(index)
    local spellId = self.seals[index]

    return spellId and C_Spell.GetSpellName(spellId)
end

function PaladinPower:GetSealIcon(index)
    local spellId = self.seals[index]

    return spellId and C_Spell.GetSpellTexture(spellId)
end

function PaladinPower:KnowsSeal(index)
    local spellId = self.seals[index]

    if not spellId then
        return false
    end

    return knows(spellId) or knownByName(self:GetSealName(index)) ~= nil
end

-- PallyPower numbers its seals differently: 1 Justice, 2 Light, 3 Wisdom,
-- 4 Righteousness, 5 Crusader, 6 Command and 11 Fury. 7 to 10 are later expansions.
local pallyPowerSealIds = {[1] = 20164, [2] = 20165, [3] = 20166, [4] = 21084, [5] = 21082, [6] = 20375, [11] = 1311656}

local function getPallyPowerOptions()
    local pallyPower = _G["PallyPower"]

    if PaladinPower:IsPassive() and type(pallyPower) == "table" and type(pallyPower.opt) == "table" then
        return pallyPower
    end

    return nil
end

local function sealIndexBySpellId(spellId)
    for index, sealSpellId in ipairs(PaladinPower.seals) do
        if sealSpellId == spellId then
            return index
        end
    end

    return 0
end

local function readStoredSeal()
    local pallyPower = getPallyPowerOptions()

    if pallyPower then
        return sealIndexBySpellId(pallyPowerSealIds[pallyPower.opt.seal or 0])
    end

    return PaladinPower.db.seal or 0
end

-- With PallyPower loaded the choice lives in its settings, so its own seal button and
-- this bar always cast the same seal.
local function storeSeal(index)
    local pallyPower = getPallyPowerOptions()

    if not pallyPower then
        PaladinPower.db.seal = index

        return
    end

    for pallyPowerIndex, spellId in pairs(pallyPowerSealIds) do
        if spellId == PaladinPower.seals[index] then
            if type(pallyPower.SealAssign) == "function" and not InCombatLockdown() then
                pallyPower:SealAssign(pallyPowerIndex)
            else
                pallyPower.opt.seal = pallyPowerIndex
            end

            return
        end
    end
end

-- The chosen seal, or the first one this character knows when none is chosen yet or
-- the chosen one was unlearned.
function PaladinPower:GetSelectedSeal()
    local selected = readStoredSeal()

    if selected > 0 and self:KnowsSeal(selected) then
        return selected
    end

    for index in ipairs(self.seals) do
        if self:KnowsSeal(index) then
            return index
        end
    end

    return 0
end

function PaladinPower:CycleSeal(step)
    local current = self:GetSelectedSeal()
    local count = #self.seals

    for _ = 1, count do
        current = (current - 1 + step) % count + 1

        if self:KnowsSeal(current) then
            storeSeal(current)

            return current
        end
    end

    return current
end

function PaladinPower:GetFirstKnownAura()
    for index = 1, self.maxAuras do
        if self:KnowsAura(index) then
            return index
        end
    end

    return 0
end

function PaladinPower:KnowsAura(index)
    return self:GetAuraRank(index) ~= nil
end

function PaladinPower:KnowsGreaterBlessing(index)
    local blessing = self.blessings[index]

    for _, rank in ipairs(blessing and blessing.greater or {}) do
        if knows(rank[2]) then
            return true
        end
    end

    return false
end

local function formatRankedSpell(spellId, unranked)
    local name = C_Spell.GetSpellName(spellId)

    if not name or unranked then
        return name
    end

    local ok, subtext = pcall(C_Spell.GetSpellSubtext, spellId)

    if ok and type(subtext) == "string" and subtext ~= "" then
        return name .. "(" .. subtext .. ")"
    end

    return name
end

-- A blessing whose rank is too high for the target fails to land, so low level targets
-- get the highest rank they accept, the way PallyPower picks it.
function PaladinPower:GetBlessingSpell(index, targetLevel, greater)
    local blessing = self.blessings[index]
    local ranks = blessing and (greater and blessing.greater or blessing.ranks)

    if not ranks then
        return nil
    end

    if greater and targetLevel and targetLevel < 50 then
        return nil
    end

    for _, rank in ipairs(ranks) do
        local spellId = rank[2]

        if knows(spellId) then
            if not targetLevel or targetLevel >= 60 then
                return C_Spell.GetSpellName(spellId)
            end

            if targetLevel >= rank[1] then
                return formatRankedSpell(spellId, blessing.unranked)
            end
        end
    end

    if not greater and not targetLevel and knownByName(self:GetBlessingName(index)) then
        return self:GetBlessingName(index)
    end

    return nil
end

-- Bit for bit what PallyPower's ScanSpells reports, so a "SELF" built from it reads the
-- same on either addon. Returns whether anything changed.
function PaladinPower:ScanSpells()
    if not self.isPaladin then
        return false
    end

    local info = self.paladins[self.playerName] or {}
    local signature = {}

    info.skills = {}
    info.auras = {}

    for index = 1, self.maxSkills do
        local rank = self:GetBlessingRank(index)

        if rank then
            info.skills[index] = {rank = rank, talent = 0}
        end

        signature[#signature + 1] = rank or "n"
    end

    for index = 1, self.maxAuras do
        local rank = self:GetAuraRank(index)

        if rank then
            info.auras[index] = {rank = rank, talent = 0}
        end

        signature[#signature + 1] = rank or "n"
    end

    info.freeAssign = self.db.freeAssign
    self.paladins[self.playerName] = info

    local joined = table.concat(signature, ",")
    local changed = joined ~= self.spellSignature

    self.spellSignature = joined

    return changed
end

function PaladinPower:CanBuff(name, index)
    local info = self.paladins[name]
    local skill = info and info.skills and info.skills[index]

    return skill ~= nil and skill.rank ~= 0 and self:IsBlessingAssignable(index)
end

function PaladinPower:HasAura(name, index)
    local info = self.paladins[name]
    local aura = info and info.auras and info.auras[index]

    return aura ~= nil and aura.rank ~= 0
end

function PaladinPower:GetCooldownInfo()
    local result = {}

    for slot, spellIds in ipairs(self.cooldownSpells) do
        for _, spellId in ipairs(spellIds) do
            if knows(spellId) then
                local ok, cooldown = pcall(C_Spell.GetSpellCooldown, spellId)
                local entry = {}

                if ok and type(cooldown) == "table" and canaccessvalue(cooldown.startTime) and canaccessvalue(cooldown.duration) then
                    local duration = cooldown.duration or 0
                    local remaining = 0

                    if duration > 0 then
                        remaining = math.max(0, cooldown.startTime + duration - GetTime())
                    end

                    entry.duration = math.floor(duration)
                    entry.remaining = math.floor(remaining)
                end

                result[slot] = entry

                break
            end
        end
    end

    return result
end
