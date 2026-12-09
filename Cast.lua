-- Cast.lua: secure buttons over the Link button of a request. Portal casts
-- the portal they asked for; Go reads a Scroll of Liminal Passage on a group
-- member you travel to. Parented to UIParent so the panel rows stay free to
-- change in combat. In combat they hide and Link shows; they come back after.

local ADDON, ns = ...

local casts = {}   -- every Portal button made

local function InCombat() return InCombatLockdown and InCombatLockdown() end

local PORTAL_IDS = {
    Stormwind = { 10059 }, Ironforge = { 11416 }, Darnassus = { 11419 },
    Orgrimmar = { 11417 }, Undercity = { 11418 }, ["Thunder Bluff"] = { 11420 },
    Exodar = { 32266 }, Silvermoon = { 32267 }, Shattrath = { 33691, 35717 },
    Theramore = { 49360 }, Stonard = { 49361 }, Dalaran = { 53142 },
}

local function Knows(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown then
        local ok, k = pcall(IsSpellKnown, id)
        if ok and k then return true end
    end
    return false
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and type(n) == "string" then return n end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok and type(n) == "string" then return n end
    end
end

-- The portal spell for a request: the first city it names that you have the
-- portal for. Returns spell id, city.
function ns.PortalFor(req)
    for _, f in ipairs(req and req.found or {}) do
        local city = type(f.id) == "string" and f.id:match("^portal:(.+)$")
        if city and city ~= "any" then
            for _, id in ipairs(PORTAL_IDS[city] or {}) do
                if Knows(id) then return id, city end
            end
        end
    end
end

local function Make(link)
    local b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:Hide()
    b.look = ns.Style.Button(b, "Portal", 40, 20)
    b.look:EnableMouse(false)
    b.look:SetAllPoints(b)
    b.look.text:SetTextColor(0.6, 0.85, 1)
    b:SetScript("OnEnter", function(self)
        local enter = self.look:GetScript("OnEnter")
        if enter then enter(self.look) end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Portal: " .. (self.city or "?"), 1, 1, 1)
        GameTooltip:AddLine("Casts the portal they asked for.", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        local leave = self.look:GetScript("OnLeave")
        if leave then leave(self.look) end
        GameTooltip:Hide()
    end)
    -- Follow the Link button: gone when it is gone.
    link:HookScript("OnHide", function() if not InCombat() then b:Hide() end end)
    casts[#casts + 1] = b
    rawset(link, "oksCast", b)
    b.link = link
    return b
end

-- Scroll of Liminal Passage (Forever, mage): teleports you to a party member
-- when you are both resting in an inn or city. Item 213548.
local LIMINAL = 213548

function ns.LiminalCount()
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not count then return 0 end
    local ok, n = pcall(count, LIMINAL)
    return ok and tonumber(n) or 0
end

-- Whether to offer the scroll for this request: they are in your group, the
-- wrong city kick does not apply to them (off, or a recipe/service you travel for),
-- they are not where you are, and you have a scroll.
function ns.LiminalFor(req)
    if not req or not ns.InGroup(req.name) then return nil end
    local db = ns.DB()
    local travel = not db.wrongCityKick or ns.Travels(req)
    if not travel then return nil end
    local unit = ns.UnitOf and ns.UnitOf(req)
    if not unit then return nil end
    if ns.SameZone and ns.SameZone(req) == true then return nil end
    local n = ns.LiminalCount()
    if n <= 0 then return nil end
    return unit, n
end

-- Called when a row shows a request: puts the Portal button over `link`
-- for a portal request you can cast, or takes it away.
function ns.UpdateCast(link, req)
    if not link or InCombat() then return end
    local id, city = ns.PortalFor(req)
    local b = rawget(link, "oksCast")
    if not id then
        if b then b:Hide(); b:ClearAllPoints() end
        link:SetAlpha(1)
        return
    end
    b = b or Make(link)
    b.city, b.mode = city, "portal"
    b:SetAttribute("type", "spell")
    b:SetAttribute("spell", SpellName(id) or id)
    b.look:SetText(city == "Thunder Bluff" and "TB" or "Portal")
    b:ClearAllPoints()
    b:SetAllPoints(link)
    b:SetFrameStrata(link:GetFrameStrata() or "HIGH")
    b:SetFrameLevel((link:GetFrameLevel() or 1) + 5)
    if link:IsVisible() then
        b:Show()
        link:SetAlpha(0)
    else
        b:Hide()
        link:SetAlpha(1)
    end
end

-- The Go button: its own small button on the row (Link stays Link). Reads a
-- Scroll of Liminal Passage on a group member you travel to. `place(b)`
-- anchors it on the row.
local gos = {}
local function MakeGo(row)
    local b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:Hide()
    b:SetSize(40, 20)
    b.look = ns.Style.Button(b, "Go", 40, 20)
    b.look:EnableMouse(false)
    b.look:SetAllPoints(b)
    b.look.text:SetTextColor(0.75, 0.6, 1)
    b:SetScript("OnEnter", function(self)
        local enter = self.look:GetScript("OnEnter")
        if enter then enter(self.look) end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Liminal Passage to " .. (self.target or "?"), 1, 1, 1)
        GameTooltip:AddLine(("Reads a Scroll of Liminal Passage on them: you teleport to them. You both need to be resting (inn or city), out of combat. Scrolls left: %d."):format(ns.LiminalCount()), nil, nil, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        local leave = self.look:GetScript("OnLeave")
        if leave then leave(self.look) end
        GameTooltip:Hide()
    end)
    row:HookScript("OnHide", function() if not InCombat() then b:Hide() end end)
    rawset(row, "oksGo", b)
    gos[#gos + 1] = b
    return b
end

function ns.UpdateGo(row, req, place)
    if not row or InCombat() then return end
    local unit, scrolls = ns.LiminalFor(req)
    local b = rawget(row, "oksGo")
    if not unit then
        if b then b:Hide(); b:ClearAllPoints() end
        return
    end
    b = b or MakeGo(row)
    b.target = req.name
    b:SetAttribute("type", "item")
    b:SetAttribute("item", "item:" .. LIMINAL)
    b:SetAttribute("unit", unit)
    b.look:SetText(("Go %d"):format(scrolls))
    b:ClearAllPoints()
    place(b)
    b:SetFrameStrata(row:GetFrameStrata() or "HIGH")
    b:SetFrameLevel((row:GetFrameLevel() or 1) + 8)
    b:SetShown(row:IsVisible() and true or false)
end

-- The Target button: an invisible secure button over the row's Target
-- button that runs /targetexact Name (only a click may target). In combat it
-- hides and the button under it says so.
local tars = {}
local function MakeTarget(over)
    local b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:Hide()
    b:SetScript("OnEnter", function()
        local enter = over:GetScript("OnEnter")
        if enter then enter(over) end
    end)
    b:SetScript("OnLeave", function()
        local leave = over:GetScript("OnLeave")
        if leave then leave(over) end
    end)
    over:HookScript("OnHide", function() if not InCombat() then b:Hide() end end)
    rawset(over, "oksTarget", b)
    tars[#tars + 1] = b
    return b
end

function ns.UpdateTarget(over, req)
    if not over or InCombat() then return end
    local b = rawget(over, "oksTarget")
    if not req or not req.name then
        if b then b:Hide(); b:ClearAllPoints() end
        return
    end
    b = b or MakeTarget(over)
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "/targetexact " .. req.name)
    b:ClearAllPoints()
    b:SetAllPoints(over)
    b:SetFrameStrata(over:GetFrameStrata() or "HIGH")
    b:SetFrameLevel((over:GetFrameLevel() or 1) + 6)
    b:SetShown(over:IsVisible() and true or false)
end

-- The Target button itself is only clicked when the secure one is away (combat).
function ns.TargetBlocked()
    ns.Print("Targeting from the list works out of combat only.")
end

-- Combat: hide every Portal button (the Link button shows again); redraw after.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        for _, b in ipairs(casts) do
            b:Hide()
            b:ClearAllPoints()
            if b.link then b.link:SetAlpha(1) end
        end
        for _, b in ipairs(gos) do
            b:Hide()
            b:ClearAllPoints()
        end
        for _, b in ipairs(tars) do
            b:Hide()
            b:ClearAllPoints()
        end
    else
        if ns.Changed then ns.Changed() end
    end
end)
