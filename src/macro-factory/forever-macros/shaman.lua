local _, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "MacroFactory"
local MacroFactory = ItruliaQoL:GetModule(moduleName)

if ItruliaQoL.playerClass ~= "SHAMAN" then
    return
end

MacroFactory:RegisterMouseoverMacros("Shaman", {
    { subgroup = "Dispels", name = "Cure Poison", spellId = 526 },   -- Cure Poison
    { subgroup = "Dispels", name = "Cure Disease", spellId = 2870 }, -- Cure Disease
})
