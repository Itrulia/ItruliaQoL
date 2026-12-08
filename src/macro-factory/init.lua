local _, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "MacroFactory"

local MacroFactory = ItruliaQoL:NewModule(moduleName)

-- Macros registered by the per-class files; used to build the options buttons.
MacroFactory.macros = {}

--[[ Example usage:
    MacroFactory:RegisterMacro({
        group = "Death Knight",       -- section heading in the options
        subgroup = "Frost",           -- optional sub-section within the group
        name = "Frostbane",           -- button label and in-game macro name
        desc = "What the macro does", -- optional hover tooltip
        icon = 194913,                -- spell id, texture, or function returning one
        create = MacroFactory.CreateFrostbaneMacro,
    })
]]
function MacroFactory:RegisterMacro(def)
    table.insert(self.macros, def)
end

-- Registers a `/cast [@mouseover,help,nodead][] <spell>` macro per entry of
-- { subgroup = "Dispels", name = "Cleanse", spellId = 4987 }. The spell name is
-- resolved from the id at create time so the macro matches the client locale.
-- Macro names are capped at 16 characters.
function MacroFactory:RegisterMouseoverMacros(group, spells)
    for _, def in ipairs(spells) do
        self:RegisterMacro({
            group = group,
            subgroup = def.subgroup,
            name = def.name,
            desc = "Casts " .. (C_Spell.GetSpellName(def.spellId) or def.name) .. " on your mouseover, otherwise on your target",
            icon = def.spellId,
            create = function(name)
                local spell = C_Spell.GetSpellName(def.spellId)

                if not spell then
                    return
                end

                local body = table.concat({
                    "#showtooltip",
                    "/cast [@mouseover,help,nodead][] " .. spell,
                }, "\n")

                self:CreateOrUpdateMacro(name, body, true)
            end
        })
    end
end

function MacroFactory:ResolveIcon(icon)
    if type(icon) == "function" then
        icon = icon()
    end

    if type(icon) == "number" then
        return C_Spell.GetSpellTexture(icon) or icon
    end

    if type(icon) == "string" then
        return icon
    end

    return 134400 -- question mark
end

-- Groups the registered macros by section and optional sub-section, preserving
-- registration order. Both option hosts (AceConfig and EllesmereUI) build their
-- layout from this so they stay in sync. Returns an ordered list of:
--   { name = "Death Knight", macros = { <direct macros> },
--     subgroups = { { name = "Frost", macros = { ... } }, ... } }
function MacroFactory:GetGroupedMacros()
    local groups, byName = {}, {}

    for _, macro in ipairs(self.macros) do
        local groupName = macro.group or "Macros"
        local group = byName[groupName]

        if not group then
            group = { name = groupName, macros = {}, subgroups = {}, subByName = {} }
            byName[groupName] = group
            groups[#groups + 1] = group
        end

        if macro.subgroup then
            local sub = group.subByName[macro.subgroup]

            if not sub then
                sub = { name = macro.subgroup, macros = {} }
                group.subByName[macro.subgroup] = sub
                group.subgroups[#group.subgroups + 1] = sub
            end

            sub.macros[#sub.macros + 1] = macro
        else
            group.macros[#group.macros + 1] = macro
        end
    end

    return groups
end

function MacroFactory:OnInitialize()
    local profile = ItruliaQoL.db.profile
    profile.MacroFactory = profile.MacroFactory or self:GetDefaults()
    self.db = profile.MacroFactory
end

function MacroFactory:RefreshConfig()
    local profile = ItruliaQoL.db.profile
    profile.MacroFactory = profile.MacroFactory or self:GetDefaults()
    self.db = profile.MacroFactory
end

function MacroFactory:RegisterOptions(parentOptions)
    parentOptions.args[moduleName] = self:GetOptions(function()
    end)
end

-- Confirmation shown before an existing macro gets overwritten.
StaticPopupDialogs["ITRULIAQOL_MACRO_OVERRIDE"] = {
    text = "A macro named \"%s\" already exists.\n\nDo you want to overwrite it?",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self)
        local data = self.data

        if data and data.onAccept then
            data.onAccept()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function MacroFactory:WriteMacro(name, body, perCharacter, icon, slotIndex)
    if InCombatLockdown() then
        ItruliaQoL:Print("|cffff0000Can't create macros in combat.|r")
        return
    end

    local ok, err = pcall(function()
        if slotIndex then
            EditMacro(slotIndex, name, icon, body)
        else
            CreateMacro(name, icon, body, perCharacter)
        end
    end)

    if not ok then
        ItruliaQoL:Print("|cffff0000Failed to create macro|r " .. name .. ": " .. tostring(err))
    end
end

function MacroFactory:CreateOrUpdateMacro(name, body, perCharacter, icon)
    if InCombatLockdown() then
        ItruliaQoL:Print("|cffff0000Can't create macros in combat.|r")
        return
    end

    icon = icon or 134400

    local slotIndex = GetMacroIndexByName(name)

    if slotIndex and slotIndex > 0 then
        StaticPopup_Show("ITRULIAQOL_MACRO_OVERRIDE", name, nil, {
            onAccept = function()
                self:WriteMacro(name, body, perCharacter, icon, slotIndex)
            end,
        })

        return
    end

    self:WriteMacro(name, body, perCharacter, icon)
end

function MacroFactory:GetClassInterruptSpellNames()
    local names, seen = {}, {}

    for _, spellId in ipairs(ItruliaQoL:GetClassInterruptSpells()) do
        local name = C_Spell.GetSpellName(spellId)

        if name and not seen[name] then
            seen[name] = true
            table.insert(names, name)
        end
    end

    return names
end

function MacroFactory:BuildInterruptCast(conditions)
    local names = self:GetClassInterruptSpellNames()

    if #names == 0 then
        return nil
    end

    if #names == 1 then
        if conditions then
            return ("/cast [%s] %s"):format(conditions, names[1])
        end

        return "/cast " .. names[1]
    end

    local clauses = {}
    for _, name in ipairs(names) do
        local cond = conditions and (conditions .. ",known:" .. name) or ("known:" .. name)
        table.insert(clauses, ("[%s] %s"):format(cond, name))
    end

    return "/cast " .. table.concat(clauses, "; ")
end