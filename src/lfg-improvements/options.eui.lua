local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "LFGImprovements"
local LFGImprovements = ItruliaQoL:GetModule(moduleName)

function LFGImprovements:GetEUIOptions()
    local dungeonValues, dungeonOrder = self:GetDifficultyOptions("dungeon")
    local raidValues, raidOrder = self:GetDifficultyOptions("raid")

    return {
        name = "LFG Improvements",
        rows = {
            {
                pair = {
                    {
                        type = "toggle",
                        label = "Automatically accept the role call when signing up",
                        get = function()
                            return LFGImprovements.db.autoAcceptRole.enabled
                        end,
                        set = function(value)
                            LFGImprovements.db.autoAcceptRole.enabled = value
                            LFGImprovements:RefreshConfig()
                        end,
                    },
                    {
                        type = "toggle",
                        label = "Remind you in chat which Mythic+ key you joined",
                        get = function()
                            return LFGImprovements.db.groupJoinedReminder.enabled
                        end,
                        set = function(value)
                            LFGImprovements.db.groupJoinedReminder.enabled = value
                            LFGImprovements:RefreshConfig()
                        end,
                    },
                },
            },
            {
                pair = {
                    {
                        type = "select",
                        label = "Auto dungeon difficulty",
                        values = dungeonValues,
                        order = dungeonOrder,
                        get = function()
                            return LFGImprovements:GetDifficulty("dungeon")
                        end,
                        set = function(value)
                            LFGImprovements:SaveDifficulty("dungeon", value)
                            LFGImprovements:RefreshConfig()
                        end,
                    },
                    {
                        type = "select",
                        label = "Auto raid difficulty",
                        values = raidValues,
                        order = raidOrder,
                        get = function()
                            return LFGImprovements:GetDifficulty("raid")
                        end,
                        set = function(value)
                            LFGImprovements:SaveDifficulty("raid", value)
                            LFGImprovements:RefreshConfig()
                        end,
                    },
                },
            },
            {
                pair = {
                    {
                        type = "toggle",
                        label = "Auto transmog/greed",
                        tooltip = "Rolls transmog or greed on items you can't need. Does nothing while RCLootCouncil handles the group's loot.",
                        get = function()
                            return LFGImprovements.db.autoLootRoll.enabled
                        end,
                        set = function(value)
                            LFGImprovements.db.autoLootRoll.enabled = value
                            LFGImprovements:RefreshConfig()
                        end,
                    },
                    {
                        type = "empty",
                    },
                },
            },
        },
    }
end
