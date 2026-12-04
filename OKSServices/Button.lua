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
    return cx * (w + 5), cy * (h + 5)
end

local function Place()
    local db = ns.DB()
    button:ClearAllPoints()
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
    button = CreateFrame("Button", "OKSServicesButton", UIParent, ns.Style.TEMPLATE)
    local size = db.buttonSize or 24
    button:SetSize(size, size)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)
    button:SetMovable(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    Place()

    -- Flat square icon with a 1 pixel black border, like EllesmereUI and ElvUI buttons.
    ns.Style.Flat(button, 0, 0, 0, 1)
    ns.Style.Shadow(button, 4, 0.7)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture("Interface\\Icons\\Spell_Arcane_PortalStormwind")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local hl = button:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", -1, 1)
    hl:SetColorTexture(1, 1, 1, 0.15)

    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.count:SetPoint("BOTTOMRIGHT", -1, 1)
    button.count:SetTextColor(1, 0.82, 0)
    button.badge = button:CreateTexture(nil, "OVERLAY")
    button.badge:SetSize(1, 1)
    button.badge:SetColorTexture(0, 0, 0, 0)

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
    button:SetShown(not db.buttonHide)
    ns.OnChange(Update)
    Update()
end

function ns.SetButtonSize(size)
    size = math.max(14, math.min(64, tonumber(size) or 24))
    ns.DB().buttonSize = size
    if button then button:SetSize(size, size) end
end

-- Puts the button on the minimap rim (true) or back to floating free (false).
function ns.SetButtonOnMinimap(on)
    ns.DB().buttonOnMinimap = on and true or false
    if button then Place() end
end

function ns.ShowMinimapButton(show)
    ns.DB().buttonHide = not show
    if button then button:SetShown(show) end
end
