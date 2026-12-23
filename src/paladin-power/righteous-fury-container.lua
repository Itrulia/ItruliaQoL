local _, ItruliaQoL = ... ---@type string, ItruliaQoL

local moduleName = "PaladinPower"
local PaladinPower = ItruliaQoL:GetModule(moduleName)
local RighteousFury = PaladinPower.RighteousFury

-- Aura reads are denied in combat, so the engine decides whether the buff is up. A group
-- container shrinks to 1px when empty and grows to fit its button, so the missing alert
-- hangs off the container's right edge inside a clipping frame. With the buff up, a
-- button wider than any alert pushes it out of the clip. No Lua read is involved.
local emptyContainerWidth = 1
local presenceButtonWidth = 4096

-- An empty include map matches every buff. Spell id 0 never matches.
local noMatchIds = {[0] = true}

function RighteousFury:GetPresenceFilters()
    if ItruliaQoL:IsSpellKnown(self.spellId) then
        return {includeSpellIDs = {[self.spellId] = true}}
    end

    return {includeSpellIDs = noMatchIds}
end

-- Only legal in the creation window: post-creation writes on the button are denied
-- while auras are secret.
local function initialiseButton(button)
    pcall(button.SetMouseClickEnabled, button, false)

    if button.SetMouseMotionEnabled then
        pcall(button.SetMouseMotionEnabled, button, false)
    end

    pcall(button.SetScale, button, 1)
    pcall(button.SetSize, button, presenceButtonWidth, 1)

    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:Hide()

    pcall(button.SetIcon, button, icon)
end

function RighteousFury:EnsureContainer()
    if self.container or self.containerDisabled or not self.frame then
        return self.container
    end

    if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
        C_AddOns.LoadAddOn("Blizzard_AuraContainer")
    end

    local clip = self.frame.clip
    local ok, container = pcall(CreateFrame, "AuraContainer", nil, clip, "CustomAuraContainerTemplate")

    if not ok or not container then
        self.containerError = container or "CreateFrame failed"

        return nil
    end

    container:SetScale(1)
    container:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
    container:SetSize(emptyContainerWidth, emptyContainerWidth)

    if container.SetFlowLayoutAnchorPoint then
        pcall(container.SetFlowLayoutAnchorPoint, container, "TOPLEFT")
    end

    if container.SetFlowLayoutGrowthDirection and AnchorUtil and AnchorUtil.FlowDirection then
        pcall(container.SetFlowLayoutGrowthDirection, container, AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
    end

    local added, err = pcall(container.AddAuraGroup, container, "presence", "HELPFUL", {
        maxFrameCount = 1,
        candidateFilters = self:GetPresenceFilters(),
        initializeFrame = initialiseButton,
    })

    if not added then
        self.containerError = err

        return nil
    end

    pcall(container.SetUnit, container, "player")
    pcall(container.UpdateAllAuras, container)

    self.container = container
    self.presenceKnown = ItruliaQoL:IsSpellKnown(self.spellId)

    return container
end

function RighteousFury:UpdateContainerFilters()
    if not self.container then
        return
    end

    local known = ItruliaQoL:IsSpellKnown(self.spellId)

    if known == self.presenceKnown then
        return
    end

    self.presenceKnown = known

    pcall(self.container.SetAuraGroupCandidateFilters, self.container, "presence", self:GetPresenceFilters())
    pcall(self.container.UpdateAllAuras, self.container)
end

-- gated: the alert follows the container and vanishes while the buff is up.
function RighteousFury:AnchorDisplay(frame, gated)
    local display = frame.display

    display:ClearAllPoints()

    if gated and self.container and frame == self.frame then
        local anchored = pcall(display.SetPoint, display, "TOPLEFT", self.container, "TOPRIGHT", -emptyContainerWidth, 0)

        if anchored then
            return
        end

        self:DisableContainer("anchoring to the aura container is not allowed")
        display:ClearAllPoints()
    end

    display:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
end

-- Newer clients refuse anchoring to an aura container, so the alert falls back to
-- the Lua tracked expiration instead of being gated by the engine.
function RighteousFury:DisableContainer(reason)
    self.containerError = reason
    self.containerDisabled = true

    if self.container then
        pcall(self.container.Hide, self.container)
        self.container = nil
    end
end
