-- Tracker.lua: the side list. A narrow list of requests you can keep open at
-- the edge of the screen while you play, like the quest tracker.
local ADDON, ns = ...

local W, H = 280, 380
local MIN_W, MIN_H, MAX_W, MAX_H = 230, 150, 520, 1000
local ROW_H, ROW_GAP, ROW_MAX = 70, 3, 16
local HEADER_H = 20
local BTN_H = 18

local frame
local rows = {}
local crows = {}           -- one-line rows for the compact view
local CROW_H, CROW_MAX = 30, 30   -- CROW_H follows db.lineHeight (default 30)
local CROW_GAP = 3
local compact = false
local offset = 0
local visible = 4

local S = ns.Style
local Text = S.Text

local function Hex(hex)
    hex = hex or "ffffffff"
    return tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255
end

local function Btn(parent, label, width, onClick, tip)
    return S.Button(parent, label, width, BTN_H, onClick, tip)
end

local function SavePlace()
    local db = ns.DB()
    local p, _, rp, x, y = frame:GetPoint()
    db.trackerPos = { p, rp, x, y }
    db.trackerSize = { math.floor(frame:GetWidth() + 0.5), math.floor(frame:GetHeight() + 0.5) }
end

-- Locks or unlocks the side list: no dragging the title, no resize grip.
function ns.SetTrackerLocked(on)
    ns.DB().trackerLocked = on and true or false
    if not frame then return end
    if frame.grip then frame.grip:SetShown(not on) end
    if frame.lock and frame.lock.icon then frame.lock.icon:SetAlpha(on and 1 or 0.35) end
end

local function BuildRow(i)
    local row = CreateFrame("Frame", nil, frame, S.TEMPLATE)
    row.index = i
    row:SetHeight(ROW_H)
    S.Flat(row)
    S.Edge(row, { 0.12, 0.125, 0.135, 1 })
    row:EnableMouse(true)

    -- A strip on the left in the player's class colour.
    row.accent = row:CreateTexture(nil, "ARTWORK")
    row.accent:SetPoint("TOPLEFT", 1, -1)
    row.accent:SetPoint("BOTTOMLEFT", 1, 1)
    row.accent:SetWidth(2)
    row.hover = row:CreateTexture(nil, "HIGHLIGHT")
    row.hover:SetPoint("TOPLEFT", 1, -1)
    row.hover:SetPoint("BOTTOMRIGHT", -1, 1)
    row.hover:SetColorTexture(1, 1, 1, 0.05)

    row.name = Text(row, "GameFontNormalSmall")
    row.name:SetPoint("TOPLEFT", 10, -6)
    row.status = Text(row, "GameFontHighlightSmall", "RIGHT")
    row.status:SetPoint("TOPRIGHT", -6, -6)
    row.name:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.wants = Text(row, "GameFontHighlightSmall")
    row.wants:SetPoint("TOPLEFT", 10, -20)
    row.wants:SetPoint("RIGHT", -6, 0)
    row.wants:SetTextColor(1, 0.82, 0)
    row.msg = Text(row, "GameFontHighlightSmall")
    row.msg:SetPoint("TOPLEFT", 10, -33)
    row.msg:SetPoint("RIGHT", -6, 0)
    row.msg:SetTextColor(0.65, 0.65, 0.65)

    -- Buttons along the bottom, sharing the width.
    row.greet = Btn(row, "Hi", 40, function() if row.req then ns.UI.Greet(row.req) end end,
        "Whispers your greeting (Options, Messages).")
    row.invite = Btn(row, "Invite", 60, function()
        if not row.req then return end
        if ns.InGroup(row.req.name) then ns.UI.Kick(row.req) else ns.InviteOrJoin(row.req) end
    end)
    row.whisper = Btn(row, "Whisper", 60, function(self) if row.req then ns.UI.Whisper(row.req, self) end end,
        "Menu of whisper lines: your line for their service and your quick replies, sent with one click. Shift-click when they are in your group: the same lines in party chat.")
    row.link = Btn(row, "Link", 50, function(self, button) if row.req then ns.UI.Link(row.req, self, button) end end,
        "Recipes: click whispers the link with your line (party chat when only they are in your party), shift-click just the link, right-click on Link* picks another rank. Water and food: opens a trade. Portals you have: casts the portal.")
    row.link:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.thanks = Btn(row, "Thanks", 60, function() if row.req then ns.UI.Thank(row.req) end end,
        "Whispers your thank-you line (set it in Options). Shift-click: also removes them from the group. Portal requests: a plain click removes them too.")
    row.target = Btn(row, "Target", 50, function() ns.TargetBlocked() end, "Targets this player (out of combat).")
    row.remove = Btn(row, "x", 20, function(_, button) if row.req then ns.RemoveClick(row.req, button) end end, "Click: remove this request. Right-click or shift-click: also ignore this player (their chat lines are never listed again).")
    row.remove:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.remove:SetPoint("BOTTOMRIGHT", -5, 5)
    row.greet:SetPoint("BOTTOMLEFT", 9, 5)
    row.invite:SetPoint("LEFT", row.greet, "RIGHT", 2, 0)
    row.whisper:SetPoint("LEFT", row.invite, "RIGHT", 2, 0)
    row.link:SetPoint("LEFT", row.whisper, "RIGHT", 2, 0)
    row.thanks:SetPoint("LEFT", row.link, "RIGHT", 2, 0)
    row.target:SetPoint("LEFT", row.whisper, "RIGHT", 2, 0)
    row.link:ClearAllPoints()
    row.link:SetPoint("LEFT", row.target, "RIGHT", 2, 0)

    row:SetScript("OnEnter", function(self)
        local r = self.req
        if not r then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(r.name, 1, 1, 1)
        GameTooltip:AddLine(r.text, nil, nil, nil, true)
        GameTooltip:AddLine(r.source .. ", " .. ns.UI.Ago(r.time) .. " ago", 0.6, 0.6, 0.6)
        if not r.level then GameTooltip:AddLine("Click to look up their level (/who).", 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    row:SetScript("OnMouseUp", function(self) if self.req then ns.Who(self.req) end end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

-- The four main buttons stretch with the list's width. Link is greyed out
-- when the request names no recipe (portals, water, "LF enchanter").
-- The Hi button hides when greeting on join is on (Options, Messages).
local function HiShown() return not ns.DB().greetOnJoin end

local function LayoutButtons(row)
    local hi = HiShown()
    row.greet:SetShown(hi)
    row.invite:ClearAllPoints()
    if hi then row.invite:SetPoint("LEFT", row.greet, "RIGHT", 2, 0)
    else row.invite:SetPoint("BOTTOMLEFT", 9, 5) end
    local width = (row:GetWidth() or (W - 12)) - 9 - 5 - 20 - 2 * 6 - (hi and 32 or 0)
    local each = math.max(40, math.floor(width / 5))
    row.target:SetWidth(each)
    row.greet:SetWidth(30)
    row.invite:SetWidth(each)
    row.whisper:SetWidth(each)
    row.link:SetWidth(each)
    row.thanks:SetWidth(each)
end

-- Compact view: one line per request with small buttons at the end. Used when
-- you pick it, or (auto) when the list is wide and short, like a chat box.
local function BuildCompactRow(i)
    local row = CreateFrame("Frame", nil, frame, S.TEMPLATE)
    row.index = i
    S.Flat(row)
    S.Edge(row, { 0.12, 0.125, 0.135, 1 })
    row:EnableMouse(true)
    row.accent = row:CreateTexture(nil, "ARTWORK")
    row.accent:SetPoint("TOPLEFT", 1, -1)
    row.accent:SetPoint("BOTTOMLEFT", 1, 1)
    row.accent:SetWidth(2)
    row.hover = row:CreateTexture(nil, "HIGHLIGHT")
    row.hover:SetPoint("TOPLEFT", 1, -1)
    row.hover:SetPoint("BOTTOMRIGHT", -1, 1)
    row.hover:SetColorTexture(1, 1, 1, 0.05)
    local function B(label, w, fn, tip) return S.Button(row, label, w, 20, fn, tip) end
    row.remove = B("x", 22, function(_, button) if row.req then ns.RemoveClick(row.req, button) end end, "Click: remove this request. Right-click or shift-click: also ignore this player (their chat lines are never listed again).")
    row.remove:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.remove:SetPoint("RIGHT", -5, 0)
    row.thanks = B("Thanks", 52, function() if row.req then ns.UI.Thank(row.req) end end, "Whispers your thank-you line. Shift-click: also removes them from the group. Portal requests: a plain click removes them too.")
    row.thanks:SetPoint("RIGHT", row.remove, "LEFT", -3, 0)
    row.link = B("Link", 36, function(self, button) if row.req then ns.UI.Link(row.req, self, button) end end, "Recipes: click whispers the link with your line (party chat when only they are in your party), shift-click just the link, right-click on Link* picks another rank. Water and food: opens a trade. Portals you have: casts the portal.")
    row.link:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.link:SetPoint("RIGHT", row.thanks, "LEFT", -3, 0)
    row.whisper = B("W", 26, function(self) if row.req then ns.UI.Whisper(row.req, self) end end, "Menu of whisper lines: your line for their service and your quick replies. Shift-click when they are in your group: party chat.")
    row.target = B("T", 22, function() ns.TargetBlocked() end, "Target: targets this player (out of combat).")
    row.target:SetPoint("RIGHT", row.link, "LEFT", -3, 0)
    row.whisper:SetPoint("RIGHT", row.target, "LEFT", -3, 0)
    row.invite = B("Invite", 48, function()
        if not row.req then return end
        if ns.InGroup(row.req.name) then ns.UI.Kick(row.req) else ns.InviteOrJoin(row.req) end
    end)
    row.invite:SetPoint("RIGHT", row.whisper, "LEFT", -3, 0)
    row.greet = B("Hi", 26, function() if row.req then ns.UI.Greet(row.req) end end, "Whispers your greeting (party chat once they joined, if that is on in Options).")
    row.greet:SetPoint("RIGHT", row.invite, "LEFT", -3, 0)
    row.status = Text(row, "GameFontHighlightSmall", "RIGHT")
    row.status:SetPoint("RIGHT", row.greet, "LEFT", -6, 0)
    row.status:SetWidth(56)
    row.line = Text(row, "GameFontHighlight")
    row.line:SetPoint("LEFT", 9, 0)
    row.line:SetPoint("RIGHT", row.status, "LEFT", -4, 0)
    row:SetScript("OnEnter", function(self)
        local r = self.req
        if not r then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(r.name, 1, 1, 1)
        GameTooltip:AddLine(r.text, nil, nil, nil, true)
        GameTooltip:AddLine(r.source .. ", " .. ns.UI.Ago(r.time) .. " ago", 0.6, 0.6, 0.6)
        if not r.level then GameTooltip:AddLine("Click to look up their level (/who).", 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnMouseUp", function(self) if self.req then ns.Who(self.req) end end)
    return row
end

-- Cards only: Panos dropped the Lines view (0.8.5). The one-line rows stay unused.
local function IsCompact()
    return false
end

-- Places the one-line rows for the current line height; buttons scale with it.
local function LayoutCompact()
    CROW_H = math.max(20, math.min(44, tonumber(ns.DB().lineHeight) or 30))
    local bh = math.max(16, math.min(26, CROW_H - 8))
    for i, row in ipairs(crows) do
        row:ClearAllPoints()
        row:SetHeight(CROW_H)
        for _, b in ipairs({ row.remove, row.thanks, row.link, row.target, row.whisper, row.invite, row.greet }) do b:SetHeight(bh) end
    end
    if ns.TrackerLook then ns.TrackerLook() end
end

-- Growth direction: down = title bar on top, newest request under it. Up =
-- title bar at the bottom, newest request just above it, the list grows up.
local function Place(row, i, h, gap, pad)
    row:ClearAllPoints()
    if ns.DB().trackerGrowUp then
        row:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 4, HEADER_H + pad + (i - 1) * (h + gap))
    else
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -HEADER_H - pad - (i - 1) * (h + gap))
    end
    row:SetPoint("RIGHT", frame, "RIGHT", -4, 0)
end

-- Background and border see-through (Options, Side list), growth direction.
-- Rows keep their own look, so with both at 0 only the rows and title bar show.
function ns.TrackerLook()
    if not frame then return end
    local db = ns.DB()
    local bg = math.max(0, math.min(100, tonumber(db.trackerBgAlpha) or 80)) / 100
    local edge = math.max(0, math.min(100, tonumber(db.trackerEdgeAlpha) or 100)) / 100
    frame:SetBackdropColor(0.03, 0.035, 0.04, bg)
    local e = S.EDGE
    frame:SetBackdropBorderColor(e[1], e[2], e[3], edge)
    if frame.shadow then frame.shadow:SetAlpha(math.min(1, bg / 0.8)) end
    local up = db.trackerGrowUp
    local header = frame.header
    if header then
        header:ClearAllPoints()
        header:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT", 0, 0)
        header:SetPoint(up and "BOTTOMRIGHT" or "TOPRIGHT", 0, 0)
    end
    for i, row in ipairs(rows) do Place(row, i, ROW_H, ROW_GAP, 3) end
    for i, row in ipairs(crows) do Place(row, i, CROW_H, CROW_GAP, 4) end
    if frame.more then
        frame.more:ClearAllPoints()
        frame.more:SetPoint(up and "TOPRIGHT" or "BOTTOMRIGHT", -22, up and -7 or 7)
    end
    if frame.empty then
        frame.empty:ClearAllPoints()
        if up then frame.empty:SetPoint("BOTTOMLEFT", 12, HEADER_H + 20)
        else frame.empty:SetPoint("TOPLEFT", 12, -HEADER_H - 20) end
        frame.empty:SetPoint("RIGHT", -12, 0)
    end
    if frame.grip then
        local corner = up and "TOPRIGHT" or "BOTTOMRIGHT"
        frame.grip:ClearAllPoints()
        frame.grip:SetPoint(corner, -3, up and -3 or 3)
        frame.grip.corner = corner
        local tex = frame.grip:GetNormalTexture()
        for _, t in ipairs({ tex, frame.grip:GetHighlightTexture(), frame.grip:GetPushedTexture() }) do
            if t then
                if up then t:SetTexCoord(0, 1, 1, 0) else t:SetTexCoord(0, 1, 0, 1) end
            end
        end
    end
end

function ns.SetLineHeight(v)
    ns.DB().lineHeight = math.max(20, math.min(44, tonumber(v) or 30))
    if frame then LayoutCompact(); frame:GetScript("OnSizeChanged")() end
end

local function Fit()
    local h = frame:GetHeight() or H
    compact = IsCompact()
    if compact then
        visible = math.max(1, math.min(CROW_MAX, math.floor((h - HEADER_H - 16) / (CROW_H + CROW_GAP))))
    else
        visible = math.max(1, math.min(ROW_MAX, math.floor((h - HEADER_H - 18) / (ROW_H + ROW_GAP))))
    end
    for _, row in ipairs(rows) do LayoutButtons(row) end
    if frame.mode then
        local m = ns.DB().trackerMode or "auto"
        frame.mode:SetText(m == "auto" and "Auto" or (m == "compact" and "Lines" or "Cards"))
    end
end

-- Their message, plus their whispered answer when they sent one.
local function Said(req)
    local function Plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")) end
    local out = Plain(req.text)
    if req.reply then out = out .. "  |cff69ccf0> " .. Plain(req.reply) .. "|r" end
    return out
end

local function RenderCompact(list, colors)
    for _, row in ipairs(rows) do row:Hide() end
    for i, row in ipairs(crows) do
        local req = i <= visible and list[i + offset] or nil
        row.req = req
        row:SetShown(req ~= nil)
        if req then
            local cc = ns.UI.ClassColor(req.class)
            row.accent:SetColorTexture(Hex(cc))
            local labels = {}
            for _, f in ipairs(req.found) do labels[#labels + 1] = f.label end
            local msg = Said(req)
            local town = ns.TownText(req)
            row.line:SetText(("|c%s%s|r %s%s  |cffffd100%s|r  |cff909090%s|r"):format(cc, req.name, ns.LevelText(req),
                town ~= "" and ("  " .. town) or "", table.concat(labels, ", "), msg))
            row.status:SetText(("|c%s%s|r"):format(colors[req.status] or "ffffffff", req.status))
            local hi = HiShown()
            row.greet:SetShown(hi)
            row.status:ClearAllPoints()
            row.status:SetPoint("RIGHT", hi and row.greet or row.invite, "LEFT", -6, 0)
            row.invite:SetText(ns.InviteLabel(req))
            row.link:SetEnabled(ns.UI.HasLink(req) or ns.UI.WantsTrade(req))
            row.link:SetText(ns.UI.LinkLabel(req))
            if ns.UpdateCast then ns.UpdateCast(row.link, req) end
            if ns.UpdateGo then ns.UpdateGo(row, req, function(b) b:SetPoint("RIGHT", row.status, "LEFT", -4, 0) end) end
            if ns.UpdateTarget then ns.UpdateTarget(row.target, req) end
        end
    end
end

local function Render()
    if not (frame and frame:IsShown()) then return end
    local list = ns.requests
    local max = math.max(0, #list - visible)
    if offset > max then offset = max end
    local colors = ns.UI.STATUS_COLOR
    if compact then
        RenderCompact(list, colors)
    else
        for _, row in ipairs(crows) do row:Hide() end
    end
    for i, row in ipairs(rows) do
        if compact then break end
        local req = i <= visible and list[i + offset] or nil
        row.req = req
        row:SetShown(req ~= nil)
        if req then
            local cc = ns.UI.ClassColor(req.class)
            row.accent:SetColorTexture(Hex(cc))
            local town = ns.TownText(req)
            row.name:SetText(("|c%s%s|r  %s  %s|cff808080%s, %s|r"):format(cc, req.name, ns.LevelText(req), town ~= "" and (town .. "  ") or "", req.source, ns.UI.Ago(req.time)))
            row.status:SetText(("|c%s%s|r"):format(colors[req.status] or "ffffffff", req.status))
            local labels = {}
            for _, f in ipairs(req.found) do labels[#labels + 1] = f.label end
            row.wants:SetText(table.concat(labels, ", "))
            row.msg:SetText(Said(req))
            LayoutButtons(row)
            local inGroup = ns.InGroup(req.name)
            row.invite:SetText(ns.InviteLabel(req))
            row.link:SetEnabled(ns.UI.HasLink(req) or ns.UI.WantsTrade(req))
            row.link:SetText(ns.UI.LinkLabel(req))
            if ns.UpdateCast then ns.UpdateCast(row.link, req) end
            if ns.UpdateGo then ns.UpdateGo(row, req, function(b) b:SetPoint("RIGHT", row.status, "LEFT", -4, 0) end) end
            if ns.UpdateTarget then ns.UpdateTarget(row.target, req) end
        end
    end
    local db = ns.DB()
    local flag = not db.enabled and "  |cffff5555(off)|r" or ""
    -- The title only shows when it fits: a narrow list used to squeeze it into a dot.
    local full = ("Services  |cff9a9a9a(%d)|r%s"):format(#list, flag)
    local short = ("|cff9a9a9a(%d)|r%s"):format(#list, flag)
    -- The mark button, while you lead a group without your mark.
    local want = ns.WantsMark and ns.WantsMark()
    if frame.mark then
        if want then frame.mark.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. want) end
        frame.mark:SetShown(want and true or false)
        if ns.UpdateMark then ns.UpdateMark(frame.mark, want) end
    end
    local edge = (want and frame.mark) or frame.pause
    local room = (edge and edge:GetLeft() and frame.header:GetLeft())
        and (edge:GetLeft() - frame.header:GetLeft() - 12) or 999
    local function Wide(t)
        frame.title:SetText(t)
        local w = frame.title.GetUnboundedStringWidth and frame.title:GetUnboundedStringWidth()
        return w or (#t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") * 6)
    end
    if Wide(full) > room then
        if Wide(short) > room then frame.title:SetText("") end
    end
    if frame.preset and ns.Presets then frame.preset:SetText(ns.Presets.Label()) end
    if frame.pause then frame.pause:Paint() end
    if frame.inv then
        frame.inv:SetText((db.clickInvite or not db.autoInvite) and "|cffff9933Manual|r" or "|cff66cc66Auto-inv|r")
    end
    frame.empty:SetShown(#list == 0)
    frame.more:SetText(#list > visible and ("%d-%d of %d  (scroll)"):format(offset + 1, math.min(#list, offset + visible), #list) or "")
end

local function Build()
    local db = ns.DB()
    frame = CreateFrame("Frame", "OKSServicesTracker", UIParent, S.TEMPLATE)
    frame:Hide()
    local size = db.trackerSize
    frame:SetSize(math.max(MIN_W, size and size[1] or W), math.max(MIN_H, size and size[2] or H))
    local pos = db.trackerPos
    if pos then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("RIGHT", UIParent, "RIGHT", -40, 80)
    end
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    if frame.SetResizeBounds then frame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    elseif frame.SetMinResize then frame:SetMinResize(MIN_W, MIN_H); frame:SetMaxResize(MAX_W, MAX_H) end
    S.Flat(frame, 0.03, 0.035, 0.04, 0.8)
    S.Shadow(frame, 6, 0.75)

    -- Title bar like EllesmereUI's damage meter: dark bar, white title, grey icons.
    local header = CreateFrame("Frame", nil, frame, S.TEMPLATE)
    frame.header = header
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    header:SetHeight(HEADER_H)
    S.Flat(header, 0.04, 0.045, 0.05, 0.95)
    S.Edge(header, { 0, 0, 0, 0.9 })
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if ns.DB().trackerLocked then return end
        frame:StartMoving()
    end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing(); SavePlace() end)
    frame.title = Text(header, "GameFontHighlightSmall")
    frame.title:SetPoint("LEFT", 6, 0)

    local close = S.IconButton(header, "Interface\\Buttons\\UI-StopButton", function() ns.HideTracker() end,
        "Hide the side list. The OKS button brings it back.", "Hide")
    close:SetPoint("RIGHT", -4, 0)
    local open = S.IconButton(header, "Interface\\Buttons\\UI-OptionsButton", function() ns.TogglePanel() end,
        "Opens the full window with Services and Options.", "Settings")
    open:SetPoint("RIGHT", close, "LEFT", -3, 0)
    local clear = S.IconButton(header, "Interface\\Buttons\\UI-RefreshButton", function() ns.ClearRequests() end,
        "Removes every request from the list.", "Clear")
    clear:SetPoint("RIGHT", open, "LEFT", -3, 0)
    -- Lock: stops moving and resizing. Bright when locked, faint when not.
    frame.lock = S.IconButton(header, "Interface\\PetBattles\\PetBattle-LockIcon", function()
        ns.SetTrackerLocked(not ns.DB().trackerLocked)
    end, "Locked: the side list cannot be moved or resized. Click to switch.", "Lock")
    frame.lock:SetPoint("RIGHT", clear, "LEFT", -3, 0)
    -- Click to switch auto-invite on or off (the same master switch as in Options).
    frame.inv = S.IconButton(header, "Auto-inv", function()
        local db = ns.DB()
        if db.clickInvite then
            db.clickInvite = false
            db.autoInvite = true
            ns.Print("Trying automatic invites again.")
        else
            db.autoInvite = not db.autoInvite
            ns.Print(db.autoInvite and "Auto-invite on." or "Auto-invite off: click Invite yourself.")
        end
        ns.Changed()
        Render()
    end, "Auto-inv: people are invited as soon as they ask (for services with Auto-invite on). Manual: they are only listed and you click Invite. Click to switch.", "Invites")
    frame.inv:SetPoint("RIGHT", frame.lock, "LEFT", -6, 0)
    local yell = S.IconButton(header, "Yell", function(self) ns.YellClick(self) end,
        "Posts your enchanting or portals and water advert in Trade or as a yell (text in Options, Messages). Glows when the advert reminder is due: one click posts it.", "Advert")
    ns.AddAdvertButton(yell)
    yell:SetPoint("RIGHT", frame.inv, "LEFT", -6, 0)
    frame.preset = S.IconButton(header, "Preset", function(self) ns.Presets.Menu(self) end, ns.Presets and ns.Presets.TIP or "Named setups of the Services tab.", "Presets")
    frame.preset:SetPoint("RIGHT", yell, "LEFT", -6, 0)
    -- Pause: two bars, no word. Grey while running, red while paused.
    do
        local b = CreateFrame("Button", nil, header)
        b:SetSize(16, 16)
        b.bars = {}
        for k = 1, 2 do
            local t = b:CreateTexture(nil, "ARTWORK")
            t:SetSize(3, 10)
            t:SetPoint("CENTER", k == 1 and -3 or 3, 0)
            b.bars[k] = t
        end
        function b:Paint()
            local on = ns.DB().paused
            for _, t in ipairs(self.bars) do
                if on then t:SetColorTexture(1, 0.33, 0.33, 1)
                elseif self.over then t:SetColorTexture(1, 1, 1, 1)
                else t:SetColorTexture(0.6, 0.6, 0.62, 1) end
            end
        end
        b:SetScript("OnClick", function() ns.SetPaused(not ns.Paused()) end)
        b:SetScript("OnEnter", function(self)
            self.over = true; self:Paint()
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns.DB().paused and "Paused" or "Pause", 1, 1, 1)
            GameTooltip:AddLine("Paused (red): requests are still listed, but nothing happens on its own: no auto-invite, no greeting, no wrong city kick, no answers to the whisper menu. Your own clicks work as usual. Click again to resume.", nil, nil, nil, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self) self.over = nil; self:Paint(); GameTooltip_Hide() end)
        frame.pause = b
        b:Paint()
    end
    frame.pause:SetPoint("RIGHT", frame.preset, "LEFT", -6, 0)
    -- Mark: shows while you lead a group without the mark picked in Options;
    -- one click puts it on you (Cast.lua lays a secure button over it).
    do
        local b = CreateFrame("Button", nil, header)
        b:SetSize(16, 16)
        b:SetPoint("RIGHT", frame.pause, "LEFT", -6, 0)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Mark me", 1, 1, 1)
            GameTooltip:AddLine("Puts your mark on you, so the people you invited find you. The game only allows this from a click. Pick the mark in Options, Invites.", nil, nil, nil, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        b:SetScript("OnClick", function() ns.Print("Marking works out of combat only.") end)
        b:Hide()
        frame.mark = b
    end
    frame.title:SetPoint("RIGHT", frame.pause, "LEFT", -4, 0)

    frame.empty = Text(frame, "GameFontDisableSmall", "CENTER")
    frame.empty:SetPoint("TOPLEFT", 12, -HEADER_H - 20)
    frame.empty:SetPoint("RIGHT", -12, 0)
    frame.empty:SetWordWrap(true)
    frame.empty:SetText("No requests yet.\nPeople asking for your services show up here.")
    frame.more = Text(frame, "GameFontDisableSmall", "RIGHT")
    frame.more:SetPoint("BOTTOMRIGHT", -22, 7)

    for i = 1, ROW_MAX do rows[i] = BuildRow(i) end
    for i = 1, CROW_MAX do crows[i] = BuildCompactRow(i) end
    LayoutCompact()

    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -3, 3)
    grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 10)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function(self) frame:StartSizing(self.corner or "BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function() frame:StopMovingOrSizing(); SavePlace() end)
    frame.grip = grip
    ns.SetTrackerLocked(ns.DB().trackerLocked)
    ns.TrackerLook()

    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, d)
        offset = math.max(0, offset - d)
        Render()
    end)
    frame:SetScript("OnSizeChanged", function() Fit(); Render() end)
    frame:SetScript("OnShow", function() Fit(); Render() end)
    frame.elapsed = 0
    frame:SetScript("OnUpdate", function(self, e)
        self.elapsed = self.elapsed + e
        if self.elapsed > 5 then
            self.elapsed = 0
            Render()
        end
    end)
    Fit()
    ns.OnChange(Render)
end

-- "Hide outside cities" is on and you are not in a city or inn (not resting).
function ns.Away()
    local db = ns.DB()
    return (db and db.hideOutside and IsResting and not IsResting()) and true or false
end

-- `byHand`: you asked for it (click, /svc side), so it opens even outside cities.
function ns.ShowTracker(byHand)
    if not frame then Build() end
    ns.DB().trackerShown = true
    if ns.Away() and not byHand then return end
    frame:Show()
    Render()
end

-- Entering or leaving a city: hide or bring back the side list and the button.
function ns.ApplyAway()
    local db = ns.DB()
    if not db then return end
    local away = ns.Away()
    if ns.ButtonAway then ns.ButtonAway(away) end
    if away then
        if frame then frame:Hide() end
    elseif db.layout == "side" and db.trackerShown then
        ns.ShowTracker()
    end
end

function ns.HideTracker()
    if frame then frame:Hide() end
    ns.DB().trackerShown = false
end

function ns.ToggleTracker()
    if frame and frame:IsShown() then
        ns.HideTracker()
    else
        ns.DB().layout = "side"
        ns.ShowTracker(true)
    end
end

-- Back where you left it after a login or /reload.
local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:RegisterEvent("PLAYER_UPDATE_RESTING")
boot:RegisterEvent("PLAYER_ENTERING_WORLD")
boot:RegisterEvent("ZONE_CHANGED_NEW_AREA")
boot:SetScript("OnEvent", function(_, event)
    local db = ns.DB()
    if event == "PLAYER_LOGIN" then
        if db and db.layout == "side" and db.trackerShown then ns.ShowTracker() end
        return
    end
    if db and (db.hideOutside or boot.wasAway) then
        boot.wasAway = ns.Away()
        ns.ApplyAway()
    end
end)
