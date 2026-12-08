local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PreventRelease"
local PreventRelease = ItruliaQoL:GetModule(moduleName)

function PreventRelease:GetEUIOptions()
    return {
        name = "Prevent Release",
        rows = {
            {
                text = "Disables the release button unless you hold down Ctrl.",
            },
            {
                type = "toggle",
                label = "Only in a raid",
                get = function()
                    return PreventRelease.db.raidOnly
                end,
                set = function(value)
                    PreventRelease.db.raidOnly = value
                    PreventRelease:RefreshConfig()
                end,
            },
        },
    }
end
