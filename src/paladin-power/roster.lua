local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

local function readable(value)
    return value ~= nil and canaccessvalue(value)
end

local function readBool(value)
    return readable(value) and value and true or false
end

---@class PaladinPowerRosterEntry
---@field unit string
---@field name string
---@field classFile string
---@field classId number?
---@field isLeader boolean
---@field isTank boolean
---@field subgroup number

local function sortByName(left, right)
    return left.name < right.name
end

function PaladinPower:BuildRosterEntry(unit, raidIndex)
    if not readBool(UnitExists(unit)) then
        return nil
    end

    local name = GetUnitName(unit, true)

    if not name or not canaccessvalue(name) or name == "" or name == UNKNOWNOBJECT then
        return nil
    end

    local _, classFile = UnitClass(unit)

    if not classFile or not canaccessvalue(classFile) then
        return nil
    end

    ---@type PaladinPowerRosterEntry
    local entry = {
        unit = unit,
        name = name,
        classFile = classFile,
        classId = self.classIdByFile[classFile],
        isLeader = false,
        isTank = false,
        subgroup = 1,
    }

    if raidIndex then
        local _, rank, subgroup, _, _, _, _, _, _, role = GetRaidRosterInfo(raidIndex)

        entry.isLeader = rank ~= nil and canaccessvalue(rank) and rank > 0 or false
        entry.subgroup = subgroup ~= nil and canaccessvalue(subgroup) and subgroup or 1
        entry.isTank = role ~= nil and canaccessvalue(role) and role == "MAINTANK" or false
    else
        entry.isLeader = readBool(UnitIsGroupLeader(unit))
    end

    local groupRole = UnitGroupRolesAssigned(unit)

    if groupRole and canaccessvalue(groupRole) and groupRole == "TANK" then
        entry.isTank = true
    end

    return entry
end

function PaladinPower:UpdateRoster()
    local roster = {}
    local byName = {}
    local leaders = {}
    local classMembers = {}

    for classId = 1, self.maxClasses do
        classMembers[classId] = {}
    end

    local units = {}

    if IsInRaid() then
        for index = 1, GetNumGroupMembers() do
            units[#units + 1] = {unit = "raid" .. index, raidIndex = index}
        end
    else
        units[1] = {unit = "player"}

        for index = 1, GetNumSubgroupMembers() do
            units[#units + 1] = {unit = "party" .. index}
        end
    end

    local trackLeaders = not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)

    for _, unitInfo in ipairs(units) do
        local entry = self:BuildRosterEntry(unitInfo.unit, unitInfo.raidIndex)

        if entry and not byName[entry.name] then
            roster[#roster + 1] = entry
            byName[entry.name] = entry

            if entry.isLeader and trackLeaders then
                leaders[entry.name] = true
            end

            if entry.classId then
                table.insert(classMembers[entry.classId], entry)
            end
        end
    end

    for classId = 1, self.maxClasses do
        table.sort(classMembers[classId], sortByName)
    end

    self.roster = roster
    self.rosterByName = byName
    self.leaders = leaders
    self.classMembers = classMembers

    for name in pairs(self.paladins) do
        if name ~= self.playerName and not byName[name] then
            self.paladins[name] = nil
        end
    end
end

function PaladinPower:IsLeader(name)
    return name ~= nil and self.leaders[name] == true
end

function PaladinPower:IsPlayerLeader()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and IsInInstance() then
        return false
    end

    return readBool(UnitIsGroupLeader("player")) or readBool(UnitIsGroupAssistant("player"))
end

-- PallyPower's rule: leaders and assistants control everyone, anyone else only
-- themselves and paladins who turned on free assignment.
function PaladinPower:CanControl(name)
    if name == self.playerName then
        return true
    end

    if self:IsPassive() then
        local pallyPower = _G["PallyPower"]

        if type(pallyPower) == "table" and type(pallyPower.CanControl) == "function" then
            return pallyPower:CanControl(name) and true or false
        end

        return false
    end

    local info = self.paladins[name]

    if info and info.freeAssign then
        return true
    end

    return IsInGroup() and self:IsPlayerLeader()
end

-- Paladins that announced themselves, plus this character, sorted with this
-- character first.
function PaladinPower:GetPaladinNames()
    local names = {}

    for name in pairs(self.paladins) do
        if name ~= self.playerName then
            names[#names + 1] = name
        end
    end

    table.sort(names)

    if self.paladins[self.playerName] then
        table.insert(names, 1, self.playerName)
    end

    return names
end

function PaladinPower:GetUnitLevel(unit)
    local level = UnitLevel(unit)

    if not level or not canaccessvalue(level) or level <= 0 then
        return nil
    end

    return level
end

function PaladinPower:IsUnitOnline(unit)
    return unit ~= nil and readBool(UnitIsConnected(unit))
end

function PaladinPower:IsUnitTargetable(unit, spellName)
    if not readBool(UnitIsConnected(unit)) then
        return false
    end

    if readBool(UnitIsDeadOrGhost(unit)) then
        return false
    end

    if not readBool(UnitIsVisible(unit)) then
        return false
    end

    if spellName then
        local ok, inRange = pcall(C_Spell.IsSpellInRange, spellName, unit)

        if ok and inRange ~= nil and canaccessvalue(inRange) and inRange == false then
            return false
        end
    end

    return true
end
