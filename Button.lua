-- Button.lua: a small square button you can drag anywhere on screen, or
-- keep on the minimap rim (Options).
-- Left-click shows or hides the side list, right-click opens the full window.
-- The yellow number on it is how many requests are waiting.
local ADDON, ns = ...

local button

local function Save()
    local p, _, rp, x, y = button:GetPoint()
    ns.DB().buttonPos = { p, rp, x, y }
end

-- On the minimap the button sits on the rim at db.minimapAngle (degrees),
-- following a square rim when the minimap is square (EllesmereUI, ElvUI).
local function MinimapSpot(angle)
    local w = (Minimap:GetWidth() or 140) / 2
    local h = (Minimap:GetHeight() or 140) / 2
    local r = math.rad(angle)
    local cx, cy = math.cos(r), math.sin(r)
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    if shape == "SQUARE" then
        local m = math.max(math.abs(cx), math.abs(cy))
        return cx / m * w, cy / m * h
    end
    return cx * (w + 10), cy * (h + 10)
end

-- On the minimap: the round look other addons' minimap buttons have (small
-- icon in the gold ring, 31 px). Floating: the flat square look.
local function SetLook(round)
    button.sq:SetShown(not round)
    button.sqHl:SetShown(not round)
    button.round:SetShown(round)
    button.roundHl:SetShown(round)
    if round then
        button:SetSize(31, 31)
        button.count:ClearAllPoints()
        button.count:SetPoint("BOTTOMRIGHT", -3, 4)
    else
        local size = ns.DB().buttonSize or 24
        button:SetSize(size, size)
        button.count:ClearAllPoints()
        button.count:SetPoint("BOTTOMRIGHT", -1, 1)
    end
end

local function Place()
    local db = ns.DB()
    button:ClearAllPoints()
    if button.sq then SetLook(db.buttonOnMinimap and Minimap and true or false) end
    if db.buttonOnMinimap and Minimap then
        button:SetParent(Minimap)
        button:SetFrameStrata("MEDIUM")
        button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
        local x, y = MinimapSpot(db.minimapAngle or 225)
        button:SetPoint("CENTER", Minimap, "CENTER", x, y)
    else
        button:SetParent(UIParent)
        button:SetFrameStrata("MEDIUM")
        local pos = db.buttonPos
        if pos then
            button:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        else
            button:SetPoint("RIGHT", UIParent, "RIGHT", -40, 280)
        end
    end
end

-- While dragging on the minimap, slide the button around the rim.
local function FollowCursor(self)
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / scale, cy / scale
    ns.DB().minimapAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
    Place()
end

function ns.Click(mouse)
    if mouse == "RightButton" then
        ns.TogglePanel()
    else
        ns.ToggleTracker()
    end
end

local function Update()
    if not button then return end
    local n = #ns.requests
    button.count:SetText(n > 0 and n or "")
    button.badge:SetShown(n > 0)
end

function ns.BuildMinimap()
    if button then return end
    local db = ns.DB()
    button = CreateFrame("Button", "OKSServicesButton", UIParent)
    local size = db.buttonSize or 24
    button:SetSize(size, size)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)
    button:SetMovable(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local ICON = "Interface\\Icons\\Spell_Arcane_PortalStormwind"

    -- Floating: flat square icon with a 1 pixel black border, like EllesmereUI and ElvUI buttons.
    local sq = CreateFrame("Frame", nil, button, ns.Style.TEMPLATE)
    sq:SetAllPoints()
    ns.Style.Flat(sq, 0, 0, 0, 1)
    ns.Style.Shadow(sq, 4, 0.7)
    local icon = sq:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.sq = sq
    button.sqHl = button:CreateTexture(nil, "HIGHLIGHT")
    button.sqHl:SetPoint("TOPLEFT", 1, -1)
    button.sqHl:SetPoint("BOTTOMRIGHT", -1, 1)
    button.sqHl:SetColorTexture(1, 1, 1, 0.15)

    -- Minimap: the same parts and sizes as OKS Loot's round minimap button.
    local round = CreateFrame("Frame", nil, button)
    round:SetAllPoints()
    local bg = round:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local ricon = round:CreateTexture(nil, "ARTWORK")
    ricon:SetSize(18, 18)
    ricon:SetPoint("CENTER")
    ricon:SetTexture(ICON)
    ricon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if round.CreateMaskTexture and ricon.AddMaskTexture then
        local mask = round:CreateMaskTexture()
        if mask then
            mask:SetAllPoints(ricon)
            mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            ricon:AddMaskTexture(mask)
        end
    end
    local ring = round:CreateTexture(nil, "OVERLAY")
    ring:SetSize(50, 50)
    ring:SetPoint("TOPLEFT")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button.round = round
    -- Minimap button bars (EllesmereUI and others) resize the button: keep the
    -- ring, background and icon centred and scaled with it. The ring texture's
    -- circle sits 15.5 px in from its top left corner at the normal 31 px.
    local function FitRound(w)
        local k = (tonumber(w) or 31) / 31
        if k <= 0 then return end
        ring:SetSize(50 * k, 50 * k)
        ring:ClearAllPoints()
        ring:SetPoint("TOPLEFT", button, "CENTER", -15.5 * k, 15.5 * k)
        bg:SetSize(24 * k, 24 * k)
        ricon:SetSize(18 * k, 18 * k)
    end
    button:HookScript("OnSizeChanged", function(_, w) FitRound(w) end)
    FitRound(31)
    button.roundHl = button:CreateTexture(nil, "HIGHLIGHT")
    button.roundHl:SetAllPoints()
    button.roundHl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button.roundHl:SetBlendMode("ADD")

    local top = CreateFrame("Frame", nil, button)
    top:SetAllPoints()
    top:SetFrameLevel(button:GetFrameLevel() + 5)
    button.count = top:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.count:SetPoint("BOTTOMRIGHT", -1, 1)
    button.count:SetTextColor(1, 0.82, 0)
    button.badge = top:CreateTexture(nil, "OVERLAY")
    button.badge:SetSize(1, 1)
    button.badge:SetColorTexture(0, 0, 0, 0)
    Place()

    -- A drag must not count as a click when the mouse is let go.
    button:SetScript("OnDragStart", function(self)
        if ns.DB().buttonLocked then return end
        self.dragging = true
        if ns.DB().buttonOnMinimap and Minimap then
            self:SetScript("OnUpdate", FollowCursor)
        else
            self:StartMoving()
        end
    end)
    button:SetScript("OnDragStop", function(self)
        if self:GetScript("OnUpdate") then
            self:SetScript("OnUpdate", nil)
        else
            self:StopMovingOrSizing()
            Save()
        end
        self.dragEnded = GetTime()
        self.dragging = false
    end)
    button:SetScript("OnClick", function(self, mouse)
        if self.dragEnded and GetTime() - self.dragEnded < 0.2 then return end
        ns.Click(mouse)
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("OKS Services", 1, 1, 1)
        GameTooltip:AddLine("Left-click: side list")
        GameTooltip:AddLine("Right-click: full window")
        local db = ns.DB()
        GameTooltip:AddLine(db.buttonLocked and "Locked (unlock in Options)"
            or (db.buttonOnMinimap and "Drag: move it around the minimap" or "Drag: move this button"), 0.6, 0.6, 0.6)
        local n = #ns.requests
        if n > 0 then GameTooltip:AddLine(n .. (n == 1 and " request" or " requests"), 1, 0.82, 0) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetShown(not db.buttonHide and not (ns.Away and ns.Away()))
    ns.OnChange(Update)
    Update()
end

function ns.SetButtonSize(size)
    size = math.max(14, math.min(64, tonumber(size) or 24))
    ns.DB().buttonSize = size
    if button and not ns.DB().buttonOnMinimap then button:SetSize(size, size) end
end

-- Puts the button on the minimap rim (true) or back to floating free (false).
function ns.SetButtonOnMinimap(on)
    ns.DB().buttonOnMinimap = on and true or false
    if button then Place() end
end

function ns.ShowMinimapButton(show)
    ns.DB().buttonHide = not show
    if button then button:SetShown(show and not (ns.Away and ns.Away())) end
end

-- Shows or hides the button without touching your setting (hide outside cities).
function ns.ButtonAway(away)
    if button then button:SetShown(not away and not ns.DB().buttonHide) end
end
