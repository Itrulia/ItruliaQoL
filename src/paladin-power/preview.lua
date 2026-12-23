local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)

PaladinPower.pageBar = "Buff Bar"
PaladinPower.pageAssignments = "Assignments"
PaladinPower.pageRighteousFury = "Righteous Fury"

-- The live bar is secure and the alert has its own home, so the preview builds a
-- plain bar and an alert of its own and shows whichever the open tab configures.
function PaladinPower:GenerateFrame(name, parent)
    ---@class PaladinPowerPreviewFrame : Frame
    local frame = CreateFrame("frame", name, parent or UIParent)
    frame.bar = self:CreateBar(nil, frame, true)
    frame.righteousFury = self.RighteousFury:GenerateFrame(nil, frame)

    function frame:UpdateStyles()
        self.bar:UpdateStyles()
        self.righteousFury:UpdateStyles()
    end

    return frame
end

function PaladinPower:PreparePreview(frame, page)
    local showFury = page == self.pageRighteousFury
    local shown = showFury and frame.righteousFury or frame.bar

    frame.bar:SetShown(not showFury)
    frame.righteousFury:SetShown(showFury)

    if showFury then
        frame.righteousFury:ShowAlert("missing", false)
    end

    -- The alert sets its own BACKGROUND strata in UpdateStyles and borders pin theirs
    -- at creation, which would put them behind the config window.
    local host = frame:GetParent()

    if host then
        local strata = host:GetFrameStrata()

        shown:SetFrameStrata(strata)
        shown:SetFrameLevel(host:GetFrameLevel() + 2)

        if showFury then
            local icon = frame.righteousFury.icon

            icon.border:SetFrameStrata(strata)
            icon.border:SetFrameLevel(icon:GetFrameLevel() + 2)
        else
            for _, button in ipairs(frame.bar.shown) do
                button.border:SetFrameStrata(strata)
                button.border:SetFrameLevel(button.iconFrame:GetFrameLevel() + 2)
                button.tileBorder:SetFrameStrata(strata)
                button.tileBorder:SetFrameLevel(button:GetFrameLevel() + 2)
            end
        end
    end

    shown:ClearAllPoints()
    shown:SetPoint("CENTER", frame, "CENTER", 0, 0)
    frame:SetSize(math.max(shown:GetWidth(), 1), math.max(shown:GetHeight(), 1))
end
