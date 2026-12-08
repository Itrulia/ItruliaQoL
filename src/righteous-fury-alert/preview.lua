local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "RighteousFuryAlert"
local RighteousFuryAlert = ItruliaQoL:GetModule(moduleName)

function RighteousFuryAlert:PreparePreview(frame)
    frame:ShowAlert("missing")
end
