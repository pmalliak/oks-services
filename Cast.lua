-- Cast.lua: on a portal request, the Link button's place holds a Portal
-- button that casts the portal they asked for. Casting needs a secure button,
-- so it sits on top of the Link button (parented to UIParent, so the panel's
-- own rows stay free to change in combat). In combat the Portal buttons hide
-- and the Link button shows; they come back after combat.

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
    b.city = city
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

-- Combat: hide every Portal button (the Link button shows again); redraw after.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        for _, b in ipairs(casts) do
            b:Hide()
            b:ClearAllPoints()
            if b.link then b.link:SetAlpha(1) end
        end
    else
        if ns.Changed then ns.Changed() end
    end
end)
