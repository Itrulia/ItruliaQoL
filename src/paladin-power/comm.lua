local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

-- PallyPower's addon channel and message grammar. Every message here is read and
-- written exactly the way PallyPower Forever does, so both addons share one set of
-- assignments in a group.
PaladinPower.commPrefix = "PLPWR"

local acceptedChannels = {
    PARTY = true,
    RAID = true,
    INSTANCE_CHAT = true,
    WHISPER = true,
}

local queuedMessages = {}

-- Forever names carry a space ("First Last") and NASSIGN splits its fields on spaces.
local function wireName(name)
    return (name:gsub(" ", "_"))
end

local function unwireName(name)
    return (name:gsub("_", " "))
end

function PaladinPower:CanSend()
    return self.db.enabled and IsInGroup() and not self:IsPassive() and not ItruliaQoL:IsChatLocked()
end

function PaladinPower:GetGroupChannel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and IsInInstance() then
        return "INSTANCE_CHAT"
    end

    if IsInRaid() then
        return "RAID"
    end

    return "PARTY"
end

function PaladinPower:SendMessage(message, target)
    if not self:CanSend() then
        return
    end

    local channel = target and "WHISPER" or self:GetGroupChannel()

    if ChatThrottleLib then
        ChatThrottleLib:SendAddonMessage("NORMAL", self.commPrefix, message, channel, target)
    else
        C_ChatInfo.SendAddonMessage(self.commPrefix, message, channel, target)
    end
end

-- Cycling a cell with the mouse wheel changes it many times a second; only the value
-- it settles on is announced.
function PaladinPower:QueueMessage(key, build)
    if queuedMessages[key] then
        queuedMessages[key]:Cancel()
    end

    queuedMessages[key] = C_Timer.NewTimer(0.5, function()
        queuedMessages[key] = nil

        local message = build()

        if message then
            self:SendAssignmentMessage(message)
        end
    end)
end

-- With PallyPower loaded the edits land in its tables, so it announces them itself and
-- redraws its own frames. Sending from here as well would duplicate the message.
function PaladinPower:SendAssignmentMessage(message)
    if not self:IsPassive() then
        self:SendMessage(message)

        return
    end

    local pallyPower = _G["PallyPower"]

    if type(pallyPower) ~= "table" then
        return
    end

    if IsInGroup() and not ItruliaQoL:IsChatLocked() then
        pallyPower:SendMessage(message)
    end

    pallyPower:UpdateLayout()
end

function PaladinPower:BuildSkillString(entries, count)
    local parts = {}

    for index = 1, count do
        local entry = entries and entries[index]

        if entry then
            parts[#parts + 1] = ("%x%x"):format(math.min(entry.rank or 0, 15), math.min(entry.talent or 0, 15))
        else
            parts[#parts + 1] = "nn"
        end
    end

    return table.concat(parts)
end

function PaladinPower:BuildAssignmentString(name)
    local assignments = self:GetStore().assignments[name] or {}
    local parts = {}

    for classId = 1, self.maxClasses do
        local value = assignments[classId]

        parts[#parts + 1] = (not value or value == 0) and "n" or tostring(value)
    end

    return table.concat(parts)
end

function PaladinPower:BuildCooldownString()
    local cooldowns = self:GetCooldownInfo()
    local parts = {}

    for slot = 1, 2 do
        local entry = cooldowns[slot]

        if entry and entry.duration then
            parts[#parts + 1] = (":%d:%d"):format(entry.duration, entry.remaining)
        else
            parts[#parts + 1] = ":n:n"
        end
    end

    return table.concat(parts)
end

-- Answers a "REQ" by whisper unless the requester leads, like PallyPower.
function PaladinPower:SendSelf(requester)
    if not IsInGroup() or self:IsPassive() then
        return
    end

    local whisperTarget = nil

    if requester and not self:IsLeader(requester) then
        whisperTarget = requester
    end

    if self:IsLeader(self.playerName) then
        self:SendMessage("PPLEADER " .. self.playerName)
    end

    if not self.isPaladin then
        return
    end

    if not self.paladins[self.playerName] then
        self:ScanSpells()
    end

    local info = self.paladins[self.playerName]
    local store = self:GetStore()
    local playerName = self.playerName

    self:SendMessage("SELF " .. self:BuildSkillString(info.skills, self.maxSkills) .. "@" .. self:BuildAssignmentString(playerName), whisperTarget)
    self:SendMessage("ASELF " .. self:BuildSkillString(info.auras, self.maxAuras) .. "@" .. (store.auraAssignments[playerName] or 0), whisperTarget)

    local normalList = {}

    for classId, targets in pairs(store.normalAssignments[playerName] or {}) do
        for targetName, blessing in pairs(targets) do
            normalList[#normalList + 1] = ("%s %s %s %s"):format(wireName(playerName), classId, wireName(targetName), blessing)
        end
    end

    for offset = 1, #normalList, 5 do
        self:SendMessage("NASSIGN " .. table.concat(normalList, "@", offset, math.min(offset + 4, #normalList)), whisperTarget)
    end

    local symbols = C_Item.GetItemCount(self.symbolOfKingsItemId) or 0

    self:SendMessage(("FREEASSIGN %s | SYMCOUNT %d | COOLDOWNS%s"):format(
        self.db.freeAssign and "YES" or "NO",
        symbols,
        self:BuildCooldownString()
    ), whisperTarget)
end

function PaladinPower:OnAddonMessage(prefix, message, channel, sender)
    if not canaccessvalue(prefix) or prefix ~= self.commPrefix then
        return
    end

    if not canaccessvalue(message) or not canaccessvalue(channel) or not canaccessvalue(sender) then
        return
    end

    if not acceptedChannels[channel] or type(message) ~= "string" then
        return
    end

    self:ParseMessage(self:NormalizeName(sender), message)
end

local function parseSkills(numbers, count)
    local skills = {}

    for index = 1, count do
        local rank = numbers:sub((index - 1) * 2 + 1, (index - 1) * 2 + 1)
        local talent = numbers:sub((index - 1) * 2 + 2, (index - 1) * 2 + 2)

        if rank ~= "n" and rank ~= "" then
            skills[index] = {rank = tonumber(rank, 16) or 0, talent = tonumber(talent) or 0}
        end
    end

    return skills
end

local function parseClassAssignments(assign, count)
    local assignments = {}

    for classId = 1, count do
        assignments[classId] = tonumber(assign:sub(classId, classId)) or 0
    end

    return assignments
end

function PaladinPower:ParseMessage(sender, message)
    if not sender or sender == self.playerName then
        return
    end

    local leader = self:IsLeader(sender)
    local readOnly = self:IsPassive()
    local store = self:GetStore()

    local function allowed(name)
        return not readOnly and name ~= nil and (name == sender or leader or self.db.freeAssign)
    end

    if message == "REQ" then
        if IsInRaid() and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and IsInInstance() then
            self:SendSelf()
        else
            self:SendSelf(sender)
        end
    end

    if message:find("^SELF") then
        local previous = self.paladins[sender]
        local numbers, assign = message:match("^SELF ([0-9a-fn]*)@([0-9n]*)")

        self.paladins[sender] = {
            skills = parseSkills(numbers or "", self.maxSkills),
            auras = previous and previous.auras or {},
            freeAssign = previous and previous.freeAssign or false,
            symbols = previous and previous.symbols or 0,
        }

        if not readOnly then
            store.normalAssignments[sender] = store.normalAssignments[sender] or {}

            if assign then
                store.assignments[sender] = parseClassAssignments(assign, self.maxClasses)
            end
        end
    end

    if message:find("^ASSIGN") then
        local name, classId, blessing = message:match("^ASSIGN (.*) (.*) (.*)")

        name = self:NormalizeName(name)
        classId = tonumber(classId)
        blessing = tonumber(blessing)

        if classId and blessing and allowed(name) then
            store.assignments[name] = store.assignments[name] or {}
            store.assignments[name][classId] = blessing
        end
    end

    if message:find("^PASSIGN") then
        local name, assign = message:match("^PASSIGN (.*)@([0-9n]*)")

        name = self:NormalizeName(name)

        if assign and allowed(name) then
            store.assignments[name] = parseClassAssignments(assign, self.maxClasses)
        end
    end

    if message:find("^NASSIGN") then
        for paladinName, classId, targetName, blessing in message:sub(9):gmatch("([^@]*) ([^@]*) ([^@]*) ([^@]*)") do
            local name = self:NormalizeName(unwireName(paladinName))

            classId = tonumber(classId)
            blessing = tonumber(blessing)

            if classId and blessing and allowed(name) then
                store.normalAssignments[name] = store.normalAssignments[name] or {}
                store.normalAssignments[name][classId] = store.normalAssignments[name][classId] or {}
                store.normalAssignments[name][classId][unwireName(targetName)] = blessing ~= 0 and blessing or nil
            end
        end
    end

    if message:find("^MASSIGN") then
        local name, blessing = message:match("^MASSIGN (.*) (.*)")

        name = self:NormalizeName(name)
        blessing = tonumber(blessing)

        if blessing and allowed(name) then
            store.assignments[name] = store.assignments[name] or {}

            for classId = 1, self.maxClasses do
                store.assignments[name][classId] = blessing
            end
        end
    end

    local info = self.paladins[sender]

    if info and message:find("SYMCOUNT") then
        info.symbols = tonumber(message:match("SYMCOUNT ([0-9]*)")) or 0
    end

    if info and message:find("FREEASSIGN YES") then
        info.freeAssign = true
    elseif info and message:find("FREEASSIGN NO") then
        info.freeAssign = false
    end

    if message:find("^CLEAR") and not readOnly then
        local skipAuras = message:find("SKIP") ~= nil

        if leader then
            self:ClearAssignments(sender, skipAuras)
        elseif self.db.freeAssign then
            self:ClearAssignments(self.playerName, skipAuras)
        end
    end

    if message:find("^ASELF") then
        local numbers, assign = message:match("^ASELF ([0-9a-fn]*)@([0-9n]*)")

        if not readOnly then
            store.auraAssignments[sender] = tonumber(assign or "") or 0
        end

        if info then
            info.auras = parseSkills(numbers or "", self.maxAuras)
        end
    end

    if message:find("^AASSIGN") then
        local name, aura = message:match("^AASSIGN (.*) (.*)")

        name = self:NormalizeName(name)
        aura = tonumber(aura)

        if aura and allowed(name) then
            store.auraAssignments[name] = aura
        end
    end

    self:RequestUpdate()
end
