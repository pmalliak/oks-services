-- Style.lua: a flat look matching EllesmereUI: charcoal panels, 1 pixel grey
-- borders, dark buttons with light grey text, peach accent, pill switches.
local ADDON, ns = ...

local S = {}
ns.Style = S

local WHITE = "Interface\\Buttons\\WHITE8X8"
S.TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

-- Colours.
S.BG = { 0.055, 0.06, 0.065, 0.95 }      -- window
S.PANEL = { 0.085, 0.09, 0.1, 0.95 }     -- rows, header
S.BTN = { 0.1, 0.105, 0.115, 1 }         -- button fill
S.BTN_HOVER = { 0.15, 0.155, 0.17, 1 }
S.EDGE = { 0.22, 0.23, 0.25, 1 }         -- thin grey border
S.ACCENT = { 0.96, 0.66, 0.46, 1 }       -- peach
S.TEAL = { 0.27, 0.62, 0.66, 1 }
S.GOLD = { 0.85, 0.62, 0.25, 1 }
S.TEXT = { 0.86, 0.86, 0.86 }

local FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }

local function Fill(f, c, a)
    if f.SetBackdropColor then f:SetBackdropColor(c[1], c[2], c[3], a or c[4]) end
end
local function Edge(f, c)
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(c[1], c[2], c[3], c[4] or 1) end
end
S.Fill, S.Edge = Fill, Edge

-- Flat panel. With r, g, b, a it uses that fill; otherwise the row colour.
function S.Flat(f, r, g, b, a)
    if f.SetBackdrop then
        f:SetBackdrop(FLAT)
        if r then f:SetBackdropColor(r, g, b, a or 1) else Fill(f, S.PANEL) end
        Edge(f, S.EDGE)
    else
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetAllPoints()
        t:SetColorTexture(r or S.PANEL[1], g or S.PANEL[2], b or S.PANEL[3], a or S.PANEL[4])
    end
end

function S.Text(parent, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    fs:SetShadowOffset(1, -1)
    return fs
end

-- A flat button. `primary` gives it the gold border, like EllesmereUI's Close.
function S.Button(parent, label, width, height, onClick, tip, primary)
    local b = CreateFrame("Button", nil, parent, S.TEMPLATE)
    b:SetSize(width, height or 20)
    S.Flat(b)
    Fill(b, S.BTN)
    local rest = primary and S.GOLD or S.EDGE
    Edge(b, rest)
    b.text = S.Text(b, "GameFontHighlightSmall", "CENTER")
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetTextColor(S.TEXT[1], S.TEXT[2], S.TEXT[3])
    b.text:SetText(label)
    b.SetText = function(self, t) self.text:SetText(t) end
    b.GetText = function(self) return self.text:GetText() end
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        Fill(self, S.BTN_HOVER)
        Edge(self, S.ACCENT)
        if tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(label, 1, 1, 1)
            GameTooltip:AddLine(tip, nil, nil, nil, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        Fill(self, S.BTN)
        Edge(self, self.selected and S.ACCENT or rest)
        GameTooltip_Hide()
    end)
    b:SetScript("OnMouseDown", function(self) self.text:SetPoint("CENTER", 1, -1) end)
    b:SetScript("OnMouseUp", function(self) self.text:SetPoint("CENTER", 0, 0) end)
    b:HookScript("OnDisable", function(self) self.text:SetTextColor(0.45, 0.45, 0.45) end)
    b:HookScript("OnEnable", function(self) self.text:SetTextColor(S.TEXT[1], S.TEXT[2], S.TEXT[3]) end)
    return b
end

-- A tab: text with a peach line under it when selected.
function S.Tab(parent, label, onClick)
    local t = CreateFrame("Button", nil, parent)
    t.text = S.Text(t, "GameFontHighlight", "CENTER")
    t.text:SetPoint("CENTER", 0, 1)
    t.text:SetText(label)
    t:SetSize((t.text:GetStringWidth() or 60) + 20, 22)
    t.line = t:CreateTexture(nil, "OVERLAY")
    t.line:SetPoint("BOTTOMLEFT", 6, 0)
    t.line:SetPoint("BOTTOMRIGHT", -6, 0)
    t.line:SetHeight(2)
    t.line:SetColorTexture(S.ACCENT[1], S.ACCENT[2], S.ACCENT[3], 1)
    t.SetSelected = function(self, on)
        self.line:SetShown(on)
        if on then self.text:SetTextColor(1, 1, 1) else self.text:SetTextColor(0.6, 0.6, 0.6) end
    end
    t:SetScript("OnClick", onClick)
    t:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
    t:SetScript("OnLeave", function(self) self:SetSelected(self.line:IsShown()) end)
    t:SetSelected(false)
    return t
end

-- A pill switch with a label to its right. Works like a check box:
-- SetChecked, GetChecked, and onClick(self, checked).
function S.Toggle(parent, label, onClick)
    local c = CreateFrame("Button", nil, parent, S.TEMPLATE)
    c:SetSize(26, 14)
    S.Flat(c)
    c.knob = c:CreateTexture(nil, "OVERLAY")
    c.knob:SetSize(10, 10)
    c.label = S.Text(c, "GameFontHighlightSmall")
    c.label:SetPoint("LEFT", c, "RIGHT", 6, 0)
    c.label:SetText(label or "")
    c.label:SetTextColor(S.TEXT[1], S.TEXT[2], S.TEXT[3])
    local checked = false
    c.SetChecked = function(self, v)
        checked = v and true or false
        self.knob:ClearAllPoints()
        if checked then
            Fill(self, S.ACCENT)
            Edge(self, S.ACCENT)
            self.knob:SetPoint("RIGHT", -2, 0)
            self.knob:SetColorTexture(1, 1, 1, 1)
        else
            Fill(self, { 0.16, 0.165, 0.18, 1 })
            Edge(self, S.EDGE)
            self.knob:SetPoint("LEFT", 2, 0)
            self.knob:SetColorTexture(0.55, 0.55, 0.58, 1)
        end
    end
    c.GetChecked = function() return checked end
    c:SetScript("OnClick", function(self)
        self:SetChecked(not checked)
        if onClick then onClick(self, checked) end
    end)
    c:SetChecked(false)
    return c
end

-- A small grey icon with no border, white under the mouse: the buttons in
-- EllesmereUI's damage meter header. `glyph` is a texture path, or text.
function S.IconButton(parent, glyph, onClick, tip, title)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 16)
    local isTexture = glyph:find("\\", 1, true) ~= nil
    if isTexture then
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("CENTER")
        b.icon:SetSize(12, 12)
        b.icon:SetTexture(glyph)
        b.icon:SetDesaturated(true)
        b.icon:SetVertexColor(0.6, 0.6, 0.62)
    else
        b.text = S.Text(b, "GameFontHighlightSmall", "CENTER")
        b.text:SetPoint("CENTER")
        b.text:SetText(glyph)
        b.text:SetTextColor(0.6, 0.6, 0.62)
        b:SetWidth(math.max(16, (b.text:GetStringWidth() or 20) + 6))
        b.SetText = function(self, t)
            self.text:SetText(t)
            self:SetWidth(math.max(16, (self.text:GetStringWidth() or 20) + 6))
        end
    end
    local function Tint(v)
        if b.icon then b.icon:SetVertexColor(v, v, v + 0.02) end
        if b.text then b.text:SetTextColor(v, v, v + 0.02) end
    end
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        Tint(1)
        if tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(title or "", 1, 1, 1)
            GameTooltip:AddLine(tip, nil, nil, nil, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function() Tint(0.6); GameTooltip_Hide() end)
    return b
end

-- A soft dark shadow around a frame instead of a hard border, like
-- EllesmereUI's damage meter. Four gradient strips and four corner squares.
local function Grad(t, orient, a1, a2)
    if t.SetGradient and CreateColor then
        t:SetColorTexture(1, 1, 1, 1)
        t:SetGradient(orient, CreateColor(0, 0, 0, a1), CreateColor(0, 0, 0, a2))
    else
        t:SetColorTexture(0, 0, 0, (a1 + a2) / 2)
    end
end

function S.Shadow(f, size, alpha)
    size, alpha = size or 6, alpha or 0.7
    if f.shadow then return end
    local holder = CreateFrame("Frame", nil, f)
    holder:SetPoint("TOPLEFT", -size, size)
    holder:SetPoint("BOTTOMRIGHT", size, -size)
    holder:SetFrameLevel(math.max(0, (f:GetFrameLevel() or 1) - 1))
    local function T() return holder:CreateTexture(nil, "BACKGROUND") end
    local l, r, t, b = T(), T(), T(), T()
    l:SetPoint("TOPRIGHT", f, "TOPLEFT"); l:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT"); l:SetWidth(size)
    Grad(l, "HORIZONTAL", 0, alpha)
    r:SetPoint("TOPLEFT", f, "TOPRIGHT"); r:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT"); r:SetWidth(size)
    Grad(r, "HORIZONTAL", alpha, 0)
    t:SetPoint("BOTTOMLEFT", f, "TOPLEFT"); t:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT"); t:SetHeight(size)
    Grad(t, "VERTICAL", alpha, 0)
    b:SetPoint("TOPLEFT", f, "BOTTOMLEFT"); b:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT"); b:SetHeight(size)
    Grad(b, "VERTICAL", 0, alpha)
    -- Corners: a fainter square each, fading outward.
    local corners = {
        { "BOTTOMRIGHT", "TOPLEFT", "HORIZONTAL", 0, alpha * 0.45 },
        { "BOTTOMLEFT", "TOPRIGHT", "HORIZONTAL", alpha * 0.45, 0 },
        { "TOPRIGHT", "BOTTOMLEFT", "HORIZONTAL", 0, alpha * 0.45 },
        { "TOPLEFT", "BOTTOMRIGHT", "HORIZONTAL", alpha * 0.45, 0 },
    }
    for _, c in ipairs(corners) do
        local tx = T()
        tx:SetSize(size, size)
        tx:SetPoint(c[1], f, c[2])
        Grad(tx, c[3], c[4], c[5])
    end
    f.shadow = holder
    -- The hard edge becomes a thin black line, as on the damage meter.
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(0, 0, 0, 0.9) end
end
