local _, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "MacroFactory"
local MacroFactory = ItruliaQoL:GetModule(moduleName)

if ItruliaQoL.playerClass ~= "PRIEST" then
    return
end

-- PI
MacroFactory:RegisterMacro({
    group = "Priest",
    name = "PI",
    icon = 10060, -- Power Infusion
    create = function(name)
        local body = table.concat({
            "#showtooltip Power Infusion",
            "/cast [@mouseover,help,nodead][@player] Power Infusion",
        }, "\n")

        MacroFactory:CreateOrUpdateMacro(name, body, true)
    end
})

MacroFactory:RegisterMouseoverMacros("Priest", {
    { subgroup = "Dispels", name = "Dispel Magic", spellId = 527 },     -- Dispel Magic
    { subgroup = "Dispels", name = "Cure Disease", spellId = 528 },     -- Cure Disease
    { subgroup = "Dispels", name = "Abolish Disease", spellId = 552 },  -- Abolish Disease
})

-- PI:Set
MacroFactory:RegisterMacro({
    group = "Priest",
    name = "PI:Set",
    desc = "Updates the `PI` macro with your target's name, so your focus stays free for interrupts. Requires a macro called `PI` that contains `] Power Infusion`",
    icon = 10060, -- Power Infusion
    create = function(name)
        -- Long string so the literal \n in the pattern is preserved for the macro.
        local body = [[/run local i=GetMacroIndexByName("PI")local t=",help,nodead"local x,y,b=GetMacroInfo(i)local n=UnitName("target")or"player"EditMacro(i,nil,nil,(b:gsub("[^\n]*%] ?Power Infusion","/cast [@mouseover"..t.."][@"..n..t.."][] Power Infusion")))print("PI "..n)]]

        MacroFactory:CreateOrUpdateMacro(name, body, true)
    end
})
