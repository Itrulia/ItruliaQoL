local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

local blessingWisdom = 1
local blessingMight = 2
local blessingKings = 3
local blessingLight = 5
local blessingSanctuary = 6

-- Auto-assign preference per class slot: physical classes want Might, casters Wisdom,
-- hybrids both.
local classPreferences = {
    {blessingKings, blessingMight, blessingLight, blessingSanctuary},
    {blessingKings, blessingMight, blessingLight, blessingSanctuary},
    {blessingKings, blessingWisdom, blessingLight, blessingSanctuary},
    {blessingKings, blessingWisdom, blessingMight, blessingLight, blessingSanctuary},
    {blessingKings, blessingWisdom, blessingMight, blessingLight, blessingSanctuary},
    {blessingKings, blessingMight, blessingWisdom, blessingLight, blessingSanctuary},
    {blessingKings, blessingWisdom, blessingLight, blessingSanctuary},
    {blessingKings, blessingWisdom, blessingLight, blessingSanctuary},
    {blessingKings, blessingWisdom, blessingMight, blessingLight, blessingSanctuary},
}

local auraPreferences = {1, 2, 3, 6, 5, 4, 7}

function PaladinPower:GetClassAssignment(name, classId)
    local assignments = self:GetStore().assignments[name]

    return assignments and assignments[classId] or 0
end

function PaladinPower:GetNormalAssignment(name, classId, targetName)
    local byClass = self:GetStore().normalAssignments[name]
    local byTarget = byClass and byClass[classId]

    return byTarget and byTarget[targetName] or 0
end

function PaladinPower:GetAuraAssignment(name)
    return self:GetStore().auraAssignments[name] or 0
end

-- The blessing this character casts on one roster entry: a per-player override wins
-- over the class assignment.
function PaladinPower:GetAssignedBlessing(entry)
    if not entry.classId then
        return 0
    end

    local override = self:GetNormalAssignment(self.playerName, entry.classId, entry.name)

    if override > 0 then
        return override
    end

    return self:GetClassAssignment(self.playerName, entry.classId)
end

function PaladinPower:SetClassAssignment(name, classId, blessing)
    if not self:CanControl(name) then
        return
    end

    local store = self:GetStore()

    store.assignments[name] = store.assignments[name] or {}
    store.assignments[name][classId] = blessing

    self:QueueMessage("ASSIGN:" .. name .. ":" .. classId, function()
        return ("ASSIGN %s %d %d"):format(name, classId, self:GetClassAssignment(name, classId))
    end)

    self:RequestUpdate()
end

function PaladinPower:SetAllClassAssignments(name, blessing)
    if not self:CanControl(name) then
        return
    end

    local store = self:GetStore()

    store.assignments[name] = store.assignments[name] or {}

    for classId = 1, self.maxClasses do
        store.assignments[name][classId] = blessing
    end

    self:QueueMessage("MASSIGN:" .. name, function()
        return ("MASSIGN %s %d"):format(name, blessing)
    end)

    self:RequestUpdate()
end

function PaladinPower:SetNormalAssignment(name, classId, targetName, blessing)
    if not self:CanControl(name) then
        return
    end

    local store = self:GetStore()

    store.normalAssignments[name] = store.normalAssignments[name] or {}
    store.normalAssignments[name][classId] = store.normalAssignments[name][classId] or {}
    store.normalAssignments[name][classId][targetName] = blessing ~= 0 and blessing or nil

    self:QueueMessage("NASSIGN:" .. name .. ":" .. classId .. ":" .. targetName, function()
        return ("NASSIGN %s %d %s %d"):format(
            (name:gsub(" ", "_")),
            classId,
            (targetName:gsub(" ", "_")),
            self:GetNormalAssignment(name, classId, targetName)
        )
    end)

    self:RequestUpdate()
end

-- Every player of the class goes back to the class blessing, those currently out of
-- the group included.
function PaladinPower:ClearNormalAssignments(name, classId)
    local byClass = self:GetStore().normalAssignments[name]
    local targetNames = {}

    for targetName in pairs(byClass and byClass[classId] or {}) do
        targetNames[#targetNames + 1] = targetName
    end

    for _, targetName in ipairs(targetNames) do
        self:SetNormalAssignment(name, classId, targetName, 0)
    end
end

function PaladinPower:SetAuraAssignment(name, aura)
    if not self:CanControl(name) then
        return
    end

    self:GetStore().auraAssignments[name] = aura

    self:QueueMessage("AASSIGN:" .. name, function()
        return ("AASSIGN %s %d"):format(name, self:GetAuraAssignment(name))
    end)

    self:RequestUpdate()
end

-- The next (or, with a negative step, previous) blessing the paladin knows, wrapping
-- through "none" unless skipNone is set, as on the bar where "none" would remove the
-- button being scrolled.
function PaladinPower:CycleClassAssignment(name, classId, step, skipNone)
    local current = self:GetClassAssignment(name, classId)
    local count = #self.blessings

    for _ = 1, count + 1 do
        current = (current + step) % (count + 1)

        if (current == 0 and not skipNone) or (current > 0 and self:CanBuff(name, current)) then
            return current
        end
    end

    return self:GetClassAssignment(name, classId)
end

function PaladinPower:CycleAuraAssignment(name, step, skipNone)
    local current = self:GetAuraAssignment(name)
    local count = self.maxAuras

    for _ = 1, count + 1 do
        current = (current + step) % (count + 1)

        if (current == 0 and not skipNone) or (current > 0 and self:HasAura(name, current)) then
            return current
        end
    end

    return self:GetAuraAssignment(name)
end

-- Per player, "none" means the player gets the class blessing, so the class blessing
-- itself is skipped.
function PaladinPower:CycleNormalAssignment(name, classId, targetName, step)
    local current = self:GetNormalAssignment(name, classId, targetName)
    local classBlessing = self:GetClassAssignment(name, classId)
    local count = #self.blessings

    for _ = 1, count + 1 do
        current = (current + step) % (count + 1)

        if current == 0 or (current ~= classBlessing and self:CanBuff(name, current)) then
            return current
        end
    end

    return 0
end

-- PallyPower clears everyone's rows when the request comes from a leader, and only
-- the requester's own otherwise.
function PaladinPower:ClearAssignments(requester, skipAuras)
    local everyone = self:IsLeader(requester)
    local store = self:GetStore()

    for name, byClass in pairs(store.assignments) do
        if everyone or name == requester then
            for classId = 1, self.maxClasses do
                byClass[classId] = 0
            end
        end
    end

    for name, byClass in pairs(store.normalAssignments) do
        if everyone or name == requester then
            for _, byTarget in pairs(byClass) do
                wipe(byTarget)
            end
        end
    end

    if not skipAuras then
        for name in pairs(store.auraAssignments) do
            if everyone or name == requester then
                store.auraAssignments[name] = 0
            end
        end
    end

    self:RequestUpdate()
end

function PaladinPower:ClearFromWindow()
    if self:IsPassive() then
        local clearBlessings = _G["PallyPowerBlessings_Clear"]

        if type(clearBlessings) == "function" then
            clearBlessings()
        end

        return
    end

    if IsInGroup() and self:IsLeader(self.playerName) then
        self:ClearAssignments(self.playerName)
        self:SendMessage("CLEAR")
    else
        self:ClearAssignments(self.playerName)
        self:SendSelf()
    end
end

function PaladinPower:RefreshFromWindow()
    local refreshBlessings = _G["PallyPowerBlessings_Refresh"]

    if self:IsPassive() and type(refreshBlessings) == "function" then
        refreshBlessings()
    end

    self:UpdateRoster()
    self:ScanSpells()
    self:SendSelf()
    self:SendMessage("REQ")
    self:RequestUpdate()
end

-- Fills every class for each paladin this character controls, never handing a class
-- the same blessing twice and leaving rows it cannot change as they are.
function PaladinPower:AutoAssign()
    local names = self:GetPaladinNames()
    local store = self:GetStore()
    local taken = {}

    for classId = 1, self.maxClasses do
        taken[classId] = {}
    end

    local controlled = {}

    for _, name in ipairs(names) do
        if self:CanControl(name) then
            controlled[#controlled + 1] = name
        else
            for classId = 1, self.maxClasses do
                local blessing = self:GetClassAssignment(name, classId)

                if blessing > 0 then
                    taken[classId][blessing] = true
                end
            end
        end
    end

    for _, name in ipairs(controlled) do
        store.assignments[name] = store.assignments[name] or {}

        for classId = 1, self.maxClasses do
            local chosen = 0

            for _, blessing in ipairs(classPreferences[classId]) do
                if not taken[classId][blessing] and self:CanBuff(name, blessing) then
                    chosen = blessing

                    break
                end
            end

            store.assignments[name][classId] = chosen

            if chosen > 0 then
                taken[classId][chosen] = true
            end
        end

        self:SendAssignmentMessage("PASSIGN " .. name .. "@" .. self:BuildAssignmentString(name))
    end

    local auraTaken = {}

    for _, name in ipairs(names) do
        if not self:CanControl(name) then
            local aura = self:GetAuraAssignment(name)

            if aura > 0 then
                auraTaken[aura] = true
            end
        end
    end

    for _, name in ipairs(controlled) do
        local chosen = 0

        for _, aura in ipairs(auraPreferences) do
            if not auraTaken[aura] and self:HasAura(name, aura) then
                chosen = aura

                break
            end
        end

        store.auraAssignments[name] = chosen

        if chosen > 0 then
            auraTaken[chosen] = true
        end

        self:SendAssignmentMessage(("AASSIGN %s %d"):format(name, chosen))
    end

    self:RequestUpdate()
end
