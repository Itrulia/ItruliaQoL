local _, ItruliaQoL = ... ---@type string, ItruliaQoL
local moduleName = "MacroFactory"
local MacroFactory = ItruliaQoL:GetModule(moduleName)

if ItruliaQoL.playerClass ~= "PALADIN" then
    return
end

MacroFactory:RegisterMouseoverMacros("Paladin", {
    { subgroup = "Blessings", name = "BoM", spellId = 19740 },  -- Blessing of Might
    { subgroup = "Blessings", name = "BoW", spellId = 19742 },  -- Blessing of Wisdom
    { subgroup = "Blessings", name = "BoK", spellId = 20217 },  -- Blessing of Kings
    { subgroup = "Blessings", name = "BoF", spellId = 1044 },   -- Blessing of Freedom
    { subgroup = "Blessings", name = "BoP", spellId = 1022 },   -- Blessing of Protection
    { subgroup = "Blessings", name = "BoSac", spellId = 6940 }, -- Blessing of Sacrifice

    { subgroup = "Greater Blessings", name = "GBoM", spellId = 25782 }, -- Greater Blessing of Might
    { subgroup = "Greater Blessings", name = "GBoW", spellId = 25894 }, -- Greater Blessing of Wisdom
    { subgroup = "Greater Blessings", name = "GBoK", spellId = 25898 }, -- Greater Blessing of Kings

    { subgroup = "Dispels", name = "Purify", spellId = 1152 },  -- Purify
    { subgroup = "Dispels", name = "Cleanse", spellId = 4987 }, -- Cleanse
})
