local _, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "MacroFactory"
local MacroFactory = ItruliaQoL:GetModule(moduleName)

if ItruliaQoL.playerClass ~= "DRUID" then
    return
end

MacroFactory:RegisterMouseoverMacros("Druid", {
    { subgroup = "Dispels", name = "Remove Curse", spellId = 2782 },   -- Remove Curse
    { subgroup = "Dispels", name = "Cure Poison", spellId = 8946 },    -- Cure Poison
    { subgroup = "Dispels", name = "Abolish Poison", spellId = 2893 }, -- Abolish Poison
})
