-- UI.lua: the panel. Tab 1 lists who asked for what, tab 2 picks your
-- services, tab 3 picks the chat channels and how the addon behaves.
local ADDON, ns = ...

local W, H = 740, 600
local REQ_ROW_H, REQ_ROWS, REQ_MAX = 46, 8, 20
local SVC_ROW_H, SVC_ROWS, SVC_MAX = 22, 16, 44
local SVC_COL_FEE = -222   -- right edge of the Fee button
local SVC_COL_BOP = -272   -- right edge of the BoP mats button
local SVC_COL_INVITE, SVC_COL_TRAVEL = -170, -90   -- right edge of the switch, from the row's right
local MIN_W, MIN_H, MAX_W, MAX_H = 680, 560, 1400, 1000
local RUNE_OF_PORTALS = 17032

local frame, pages, tabs
local ui = {}
local reqOffset, svcOffset = 0, 0

local STATUS_COLOR = {
    New = "ffffffff", Invited = "ff33bbff", Joined = "ff33ff66", ["In group"] = "ff33ff66",
    Declined = "ffff5555", ["In a group"] = "ffff9933", ["Join asked"] = "ff33bbff", ["Not sure"] = "ffbbbbbb", Paused = "ffff5555", ["Not all"] = "ffff9933", ["Not exact"] = "ffff9933", ["No city"] = "ffbbbbbb", Manual = "ffbbbbbb", ["Invited before"] = "ffbbbbbb", ["Wrong city"] = "ffff7744", ["Wrong city, kick"] = "ffff7744", ["Not found"] = "ffff5555", Left = "ff999999",
    ["Group full"] = "ffff9933", ["Raid full"] = "ffff9933", ["Not leader"] = "ffff9933", Error = "ffff5555",
    Thanked = "ffff80ff", Greeted = "ffffd100",
}

local function Text(parent, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end

-- Buttons and switches come from Style.lua (flat, EllesmereUI look).
local function Button(parent, label, width, onClick)
    return ns.Style.Button(parent, label, width, 20, onClick)
end

local function Check(parent, label, onClick)
    return ns.Style.Toggle(parent, label, onClick)
end

local function Tooltip(owner, title, body)
    owner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(title) == "function" and title() or title, 1, 1, 1)
        local b = type(body) == "function" and body() or body
        if b then GameTooltip:AddLine(b, nil, nil, nil, true) end
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", GameTooltip_Hide)
end

local function Ago(t)
    local s = time() - t
    if s < 60 then return s .. "s" end
    return math.floor(s / 60) .. "m"
end

local function ClassColor(class)
    local c = class and (C_ClassColor and C_ClassColor.GetClassColor(class) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
    if c and c.GenerateHexColor then return c:GenerateHexColor() end
    if c and c.colorStr then return c.colorStr end
    return "ffffffff"
end

-- Text input popup, for keywords and custom services.
StaticPopupDialogs.OKSSERVICES_INPUT = {
    text = "%s",
    button1 = ACCEPT or "Accept",
    button2 = CANCEL or "Cancel",
    hasEditBox = 1,
    editBoxWidth = 320,
    maxLetters = 400,
    OnShow = function(self, data)
        local eb = self.editBox or self.EditBox
        eb:SetText(data.value or "")
        eb:HighlightText()
        eb:SetFocus()
    end,
    OnAccept = function(self, data)
        local eb = self.editBox or self.EditBox
        data.set(eb:GetText())
    end,
    EditBoxOnEnterPressed = function(self, data)
        local parent = self:GetParent()
        data.set(self:GetText())
        parent:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function Ask(prompt, value, set)
    StaticPopup_Show("OKSSERVICES_INPUT", prompt, nil, { value = value, set = set })
end

-- Requests tab -------------------------------------------------------------

-- Which per-service whisper fits a request: the first thing they asked for.
local function WhisperKey(f)
    if f.id == "portal:any" then return "portalAny" end
    if f.group == "portal" or f.group == "water" or f.group == "food" or f.group == "enchanting"
        or f.group == "enchAny" or f.group == "tailoring" or f.group == "tailorAny" then return f.group end
end

local function Fill(fmt, req, what)
    fmt = (fmt or ""):gsub("{name}", req.name)
    if fmt:find("%%s") then fmt = fmt:gsub("%%s", (what:gsub("%%", "%%%%"))) end
    return fmt
end

-- The whisper line for this request's service, filled in.
local function ServiceLine(req, what)
    local db = ns.DB()
    local labels, fmt = {}, nil
    for _, f in ipairs(req.found) do
        -- "Portal: Stormwind" reads better as "Stormwind" in a sentence.
        labels[#labels + 1] = (f.label or ""):gsub("^Portal: ", ""):gsub("^Weapon %- ", "")
        local key = WhisperKey(f)
        local own = key and db.whispers and db.whispers[key]
        if not fmt and own and own ~= "" then fmt = own end
    end
    -- Something they ask has a fee (Services tab): the fee line replaces the usual one.
    -- BoP mats price only: its own line, tips still welcome. With a fee too:
    -- the two are added and said as one fee.
    local feeG, bopG = 0, 0
    if ns.ReqParts then feeG, bopG = ns.ReqParts(req) end
    local function Own(v, default) return (v and strtrim(v) ~= "") and v or default end
    if feeG > 0 then
        local fee = ns.FeeText(feeG + bopG)
        local line = Own(db.feeLine, "%s: bring the mats, + {fee} fee.")
        if not line:find("{fee}", 1, true) then line = line .. " Fee: {fee}." end
        fmt = line:gsub("{fee}", fee)
    elseif bopG > 0 then
        local line = Own(db.bopLine, "%s: {bop} for the BoP mats + optional tip.")
        if not line:find("{bop}", 1, true) then line = line .. " BoP mats: {bop}." end
        fmt = line:gsub("{bop}", ns.FeeText(bopG))
    end
    -- `what` (the recipe links) takes the place of the names; false when the line has no %s for it.
    local line = fmt or db.whisper
    if what and not (line or ""):find("%%s") then return nil end
    return Fill(line, req, what or table.concat(labels, ", ")), table.concat(labels, ", ")
end

-- Quick replies are a list (db.quickList), one entry per reply. Up to 0.8.22
-- they were one text split with ";": that text is read once to fill the list.
function ns.QuickList()
    local db = ns.DB()
    if type(db.quickList) ~= "table" then
        local list = {}
        for line in (db.quickReplies or ""):gmatch("[^;\n]+") do
            line = strtrim(line)
            if line ~= "" then list[#list + 1] = line end
        end
        db.quickList = list
    end
    return db.quickList
end

function ns.QuickReplies()
    local out = {}
    for _, line in ipairs(ns.QuickList()) do
        line = strtrim(line)
        if line ~= "" then out[#out + 1] = line end
    end
    return out
end

local Send

-- Shift held and they are in your group: party (or raid) chat instead of a
-- whisper. Returns the chat type and the slash prefix for the chat box.
-- They are the only other player in your party (not a raid)
local function OnlyThem(req)
    if not (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) then return false end
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    -- names with a realm (or hidden ones) can miss by name, so also by unit
    return n == 2 and ((UnitInParty and UnitInParty(req.name)) or (ns.UnitOf and ns.UnitOf(req))) and true or false
end

-- Link, Whisper and Thanks go to party chat when they are the only other
-- player in your party (switch in Options, Messages).
local function Channel(req, link)
    if ns.DB().linkParty ~= false and OnlyThem(req) then return "PARTY", "/p " end
    if IsShiftKeyDown and IsShiftKeyDown() and ns.InGroup(req.name) then
        local raid = IsInRaid and IsInRaid()
        return raid and "RAID" or "PARTY", raid and "/ra " or "/p "
    end
    return "WHISPER", "/w " .. req.full .. " "
end

-- The Whisper button: a menu of lines to send with one click (the line for
-- their service, then your quick replies), or type your own in the chat box.
-- Shift-click when they are in your group: the same menu, said in party chat.
local function Whisper(req, owner)
    local line, what = ServiceLine(req)
    local chan, prefix = Channel(req)
    if not (MenuUtil and MenuUtil.CreateContextMenu and owner) then
        if ChatFrame_OpenChat then ChatFrame_OpenChat(prefix .. line) end
        return
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(chan == "WHISPER" and ("Whisper " .. req.name) or (chan == "RAID" and "Say in raid" or "Say in party"))
        local seen = {}
        local function Add(text)
            if text == "" or seen[text] then return end
            seen[text] = true
            root:CreateButton(text, function() Send(req, text, chan) end)
        end
        Add(line)
        -- With a fee, quick replies about tips or "free" would say the opposite: left out.
        -- A BoP mats price alone still welcomes tips, so only "free" goes then.
        local fee, bop = 0, 0
        if ns.ReqParts then fee, bop = ns.ReqParts(req) end
        for _, q in ipairs(ns.QuickReplies()) do
            local low = q:lower()
            local wrong = (fee > 0 and low:find("tip", 1, true)) or (fee + bop > 0 and low:find("free", 1, true))
            if not wrong then Add(Fill(q, req, what)) end
        end
        root:CreateDivider()
        root:CreateButton("|cff999999Type my own...|r", function()
            if ChatFrame_OpenChat then ChatFrame_OpenChat(prefix) end
        end)
    end)
end

-- Sends a whisper (or party/raid line) from your click; if the game refuses,
-- it goes in the chat box.
function Send(req, msg, chan)
    if not msg or msg == "" then return end
    chan = chan or "WHISPER"
    local send = ns.SendChat
    local ok = send and pcall(send, msg, chan, nil, chan == "WHISPER" and req.full or nil)
    if not ok and ChatFrame_OpenChat then
        local prefix = chan == "WHISPER" and ("/w " .. req.full .. " ") or (chan == "RAID" and "/ra " or "/p ")
        ChatFrame_OpenChat(prefix .. msg)
    end
end

-- Greet: whispers, or says it in party/raid chat when that switch is on and
-- they are already in your group (until they join it stays a whisper).
-- `auto`: sent by the addon on join, so never falls back to the chat box.
local function Greet(req, auto)
    local db = ns.DB()
    local text = Fill(db.greet or "Hi!", req, "")
    if text == "" then return end
    local send = ns.SendChat
    if db.greetParty and ns.InGroup(req.name) then
        local chan = (IsInRaid and IsInRaid()) and "RAID" or "PARTY"
        local ok = send and pcall(send, text, chan)
        if not ok and not auto and ChatFrame_OpenChat then ChatFrame_OpenChat((chan == "RAID" and "/ra " or "/p ") .. text) end
    elseif auto then
        if send then pcall(send, text, "WHISPER", nil, req.full) end
    else
        Send(req, text)
    end
    req.greeted = true
    if ns.Talked then ns.Talked(req.name) end
    if req.status == "New" then req.status = "Greeted"; ns.Changed() end
end

-- Recipe links ---------------------------------------------------------------

local function RecipeLink(spell, item)
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink then
        local ok, l = pcall(C_TradeSkillUI.GetRecipeLink, spell)
        if ok and type(l) == "string" and l ~= "" then return l end
    end
    local get = (C_Spell and C_Spell.GetSpellLink) or GetSpellLink
    if get then
        local ok, l = pcall(get, spell)
        if ok and type(l) == "string" and l ~= "" then return l end
    end
    if item then
        local ok, _, l = pcall(GetItemInfo, item)
        if ok and type(l) == "string" then return l end
    end
end

-- The recipes a request could mean: each recipe it matched plus every other
-- rank of it you know (Minor, Lesser, Greater ... of Gloves - Strength).
-- Returns { {spell, item, name, matched}, ... }, best rank first.
local function Candidates(req)
    local out, seen = {}, {}
    local recipes = (ns.CharDB().recipes or {})
    for _, f in ipairs(req.found or {}) do
        if not f.spell and type(f.id) == "string" then f.spell = tonumber(f.id:match("^recipe:(%d+)$")) end
        if f.spell then
            local group = f.group
            local list = recipes[group] or {}
            local mine = list[f.spell]
            local fam = mine and mine.name and ns.Match.Family(group, mine.name)
            local found = {}
            if fam then
                for id, r in pairs(list) do
                    local rf, rank = ns.Match.Family(group, r.name or "")
                    if rf == fam then found[#found + 1] = { spell = id, item = r.item, name = r.name, rank = rank or 0, matched = id == f.spell } end
                end
            end
            if #found == 0 then
                found[1] = { spell = f.spell, item = f.item, name = mine and mine.name or f.label, rank = 0, matched = true }
            end
            table.sort(found, function(a, b) return a.rank > b.rank end)
            for _, c in ipairs(found) do
                if not seen[c.spell] then seen[c.spell] = true; out[#out + 1] = c end
            end
        end
    end
    return out
end

-- Whispers the links, from your click. Several links go out in as few messages
-- as fit (255 characters each). Falls back to the chat box.
local function SendLinks(req, cands)
    local msgs, cur = {}, ""
    for _, c in ipairs(cands) do
        local l = RecipeLink(c.spell, c.item)
        if l then
            if cur ~= "" and #cur + 1 + #l > 255 then msgs[#msgs + 1] = cur; cur = "" end
            cur = cur == "" and l or (cur .. " " .. l)
        end
    end
    if cur == "" and #msgs == 0 then return end
    if cur ~= "" then msgs[#msgs + 1] = cur end
    local chan, prefix = Channel(req, true)
    local send = ns.SendChat
    for _, m in ipairs(msgs) do
        local ok = send and pcall(send, m, chan, nil, chan == "WHISPER" and req.full or nil)
        if not ok then
            if ChatFrame_OpenChat then ChatFrame_OpenChat(prefix .. m) end
            return
        end
    end
end

-- The Link button. One possible recipe: whispers it. Several (other ranks, or
-- more than one recipe matched): a menu to pick one, or all of them.
-- Water and food go by trade: the button reads Trade and opens the trade window.
local function HasRecipe(req)
    for _, f in ipairs(req.found or {}) do
        if f.spell or (type(f.id) == "string" and f.id:match("^recipe:%d+$")) then return true end
    end
    return false
end

local function WantsTrade(req)
    if HasRecipe(req) then return false end
    for _, f in ipairs(req.found or {}) do
        if f.group == "water" or f.group == "food" then return true end
    end
    return false
end

local function Trade(req)
    local unit = ns.UnitOf and ns.UnitOf(req)
    local ok = InitiateTrade and pcall(InitiateTrade, unit or req.full)
    if not ok then ns.Print("Could not open a trade with %s (they need to be close to you).", req.name) end
end

-- Your [Enchanting] / [Tailoring] profession link (the whole recipe list),
-- for a request about that profession. Saved the last time you opened the
-- profession window; nil until then.
local function ProfLinks(req)
    local links = (ns.CharDB() or {}).profLinks or {}
    local out, seen = {}, {}
    for _, f in ipairs(req.found or {}) do
        local prof = (f.group == "enchAny" or f.group == "enchanting") and "enchanting"
            or (f.group == "tailorAny" or f.group == "tailoring") and "tailoring"
        if prof and links[prof] and not seen[prof] then
            seen[prof] = true
            out[#out + 1] = links[prof]
        end
    end
    return #out > 0 and table.concat(out, " ") or nil
end

-- Sends the profession link; with your line for their service unless shift is held.
local function SendProfLink(req)
    local link = ProfLinks(req)
    if not link then return end
    local chan = Channel(req, true)
    if IsShiftKeyDown and IsShiftKeyDown() then return Send(req, link, chan) end
    local one = ServiceLine(req, link)
    if one and #one <= 255 then return Send(req, one, chan) end
    local line = ServiceLine(req) or ""
    if line ~= "" and #link + 1 + #line <= 255 then return Send(req, link .. " " .. line, chan) end
    Send(req, link, chan)
end

-- "Link*": the request could mean more than one recipe or rank (right-click
-- for the menu).
local function LinkLabel(req)
    if WantsTrade(req) then return "Trade" end
    -- Nothing to link (a libram or other custom service) but it has a fee: the button says the price.
    if #Candidates(req) == 0 and ns.ReqFee and ns.ReqFee(req) then return "Price" end
    return #Candidates(req) > 1 and "Link*" or "Link"
end

-- The matched recipes (or the best rank when none is marked matched).
local function Picks(cands)
    local pick = {}
    for _, c in ipairs(cands) do if c.matched then pick[#pick + 1] = c end end
    return #pick > 0 and pick or { cands[1] }
end

-- Shift-click: the links and your line for their service go in the chat box
-- as a whisper, for you to change and send with Enter.
local function LinkToChat(req, cands)
    local parts = {}
    for _, c in ipairs(cands) do
        local l = RecipeLink(c.spell, c.item)
        if l then parts[#parts + 1] = l end
    end
    if #parts == 0 then return end
    local text = ServiceLine(req, table.concat(parts, " ")) or (table.concat(parts, " ") .. " " .. (ServiceLine(req) or ""))
    local _, prefix = Channel(req, true)
    if ChatFrame_OpenChat then ChatFrame_OpenChat(prefix .. text)
    elseif ChatFrameUtil and ChatFrameUtil.OpenChat then ChatFrameUtil.OpenChat(prefix .. text) end
end

-- Click: sends the links with your line for their service right away
-- (a whisper). Too long for one line: the links go first, then the line.
local function LinkWithLine(req, cands)
    local parts = {}
    for _, c in ipairs(cands) do
        local l = RecipeLink(c.spell, c.item)
        if l then parts[#parts + 1] = l end
    end
    if #parts == 0 then return end
    local links = table.concat(parts, " ")
    local chan = Channel(req, true)
    -- The link stands where the name would be, so the recipe is said once:
    -- "[Enchant Boots - Agility]: your mats + 10g fee".
    -- In your group but in another town (known only once they joined): your
    -- extra line goes with it, once per request.
    local extra
    local db = ns.DB()
    if req.townSame == false and not req.elsewhereSaid and ns.InGroup(req.name)
        and db.elsewhereLine and strtrim(db.elsewhereLine) ~= "" then
        local town = (req.town and req.town ~= "elsewhere" and req.town ~= "near you") and req.town or "your town"
        extra = strtrim(db.elsewhereLine):gsub("{town}", town):gsub("{name}", req.name)
        req.elsewhereSaid = true
    end
    local function Out(text)
        if extra and #text + 1 + #extra <= 255 then return Send(req, text .. " " .. extra, chan) end
        Send(req, text, chan)
        if extra then Send(req, extra, chan) end
    end
    local one = ServiceLine(req, links)
    if one and #one <= 255 then return Out(one) end
    local line = ServiceLine(req) or ""
    if line == "" then return Out(links) end
    if #links + 1 + #line <= 255 then return Out(links .. " " .. line) end
    Send(req, links, chan)
    Out(line)
end

-- Click: the matched link with your line. Shift-click: just the link.
-- Right-click (when the label reads Link*): pick another rank or recipe, all
-- of them, or edit in the chat box.
local function Link(req, owner, button)
    if WantsTrade(req) then return Trade(req) end
    local cands = Candidates(req)
    if #cands == 0 then
        if ns.ReqFee and ns.ReqFee(req) then Send(req, (ServiceLine(req)), (Channel(req)))
        -- "LF enchanter" with no enchant named: your whole [Enchanting] list.
        else SendProfLink(req) end
        return
    end
    local prof = ProfLinks(req)
    local menu = button == "RightButton" and (#cands > 1 or prof) and MenuUtil and MenuUtil.CreateContextMenu and owner
    if not menu then
        if IsShiftKeyDown and IsShiftKeyDown() then return SendLinks(req, Picks(cands)) end
        return LinkWithLine(req, Picks(cands))
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Link to " .. req.name)
        for _, c in ipairs(cands) do
            local label = (c.name or "?"):gsub("^Enchant ", "")
            if c.matched then label = label .. "  |cffffd100(matched)|r" end
            root:CreateButton(label, function()
                if IsShiftKeyDown and IsShiftKeyDown() then SendLinks(req, { c }) else LinkWithLine(req, { c }) end
            end)
        end
        root:CreateDivider()
        if prof then root:CreateButton("My whole recipe list", function() SendProfLink(req) end) end
        if #cands > 1 then root:CreateButton("All of these", function() SendLinks(req, cands) end) end
        root:CreateButton("|cff999999Edit in chat box (matched)...|r", function() LinkToChat(req, Picks(cands)) end)
    end)
end

local function HasLink(req)
    if ns.ReqFee and ns.ReqFee(req) then return true end   -- "Price" for services with a fee and no recipe
    if ProfLinks(req) then return true end                 -- "LF enchanter": your profession link
    for _, f in ipairs(req.found or {}) do
        if f.spell or (type(f.id) == "string" and f.id:match("^recipe:%d+$")) then return true end
    end
    return false
end

-- From a click. By their party unit (party2...) when we can find it, which
-- also works when the name has a realm or the game hides it; by name otherwise.
local function Kick(req)
    local kick = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
    if not kick then return end
    local unit = ns.UnitOf and ns.UnitOf(req)
    if not (unit and pcall(kick, unit)) then pcall(kick, req.full) end
end

-- Thank you: whispers your thank-you line. Only ever called from a click, so
-- the game sees a key press or click behind the message. If the send call is
-- missing or fails, the line goes into your chat box for you to press Enter.
local function Thank(req)
    local db = ns.DB()
    local msg = (db.thanks or "Thanks!"):gsub("{name}", req.name)
    local send = ns.SendChat
    -- Party chat only when they are alone with you (shift here means kick, not party chat).
    local chan, prefix = "WHISPER", "/w " .. req.full .. " "
    -- With shift it stays a whisper: the kick ends the party before a party line arrives.
    -- Portals: a plain click kicks too (they are done once the portal is up).
    local portalOnly = db.thankKickPortal ~= false and #(req.found or {}) > 0
    for _, f in ipairs(req.found or {}) do if f.group ~= "portal" then portalOnly = false end end
    local kick = ((IsShiftKeyDown and IsShiftKeyDown()) or portalOnly) and ns.InGroup(req.name)
    local kicking = kick
    if db.linkParty ~= false and not kicking and OnlyThem(req) then chan, prefix = "PARTY", "/p " end
    local ok = send and pcall(send, msg, chan, nil, chan == "WHISPER" and req.full or nil)
    if not ok and ChatFrame_OpenChat then ChatFrame_OpenChat(prefix .. msg) end
    req.status = "Thanked"
    -- Shift-click: also removes them from the group (the click is yours, so the game allows it).
    if kick then Kick(req) end
    if db.thankRemove then
        C_Timer.After(2, function() ns.RemoveRequest(req) end)
    end
    ns.Changed()
end

local function BuildRequestRow(page, i)
    local row = CreateFrame("Frame", nil, page, BackdropTemplateMixin and "BackdropTemplate" or nil)
    row:SetHeight(REQ_ROW_H - 2)
    row:SetPoint("TOPLEFT", 14, -58 - (i - 1) * REQ_ROW_H)
    row:SetPoint("RIGHT", page, "RIGHT", -22, 0)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.04 or 0.08)
    row:EnableMouse(true)

    row.name = Text(row, "GameFontNormal")
    row.name:SetPoint("TOPLEFT", 6, -5)
    row.name:SetPoint("RIGHT", row, "RIGHT", -410, 0)
    row.wants = Text(row, "GameFontHighlightSmall")
    row.wants:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
    row.wants:SetPoint("RIGHT", row, "RIGHT", -410, 0)
    row.wants:SetTextColor(1, 0.82, 0)
    row.msg = Text(row, "GameFontDisableSmall")
    row.msg:SetPoint("TOPLEFT", 6, -25)
    row.msg:SetPoint("RIGHT", row, "RIGHT", -410, 0)
    row.status = Text(row, "GameFontHighlightSmall", "RIGHT")
    row.status:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -5)
    row.status:SetWidth(100)
    row.meta = Text(row, "GameFontDisableSmall", "RIGHT")
    row.meta:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -25)
    row.meta:SetWidth(100)

    row.remove = Button(row, "X", 24, function(_, button) if row.req then ns.RemoveClick(row.req, button) end end)
    row.remove:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Tooltip(row.remove, "Remove", "Click: remove this request.\nRight-click or shift-click: also ignore this player, so their chat lines are never listed again (other enchanters, mages). Undo with /svc unignore Name or in Options.")
    row.remove:SetPoint("RIGHT", row, "RIGHT", -110, 0)
    row.kick = Button(row, "Kick", 42, function() if row.req then Kick(row.req) end end)
    row.kick:SetPoint("RIGHT", row.remove, "LEFT", -2, 0)
    row.thanks = Button(row, "Thanks", 56, function() if row.req then Thank(row.req) end end)
    row.thanks:SetPoint("RIGHT", row.kick, "LEFT", -2, 0)
    Tooltip(row.thanks, "Thank you", "Whispers your thank-you line (set it in Options). Shift-click: also removes them from the group.")
    row.link = Button(row, "Link", 40, function(self, button) if row.req then Link(row.req, self, button) end end)
    row.link:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.link:SetPoint("RIGHT", row.thanks, "LEFT", -2, 0)
    Tooltip(row.link, "Link / Trade / Portal", "A request for an enchanter or tailor with no recipe named: click sends your [Enchanting] or [Tailoring] list (open the profession window once so it is saved); on other requests it is in the right-click menu.\n\nRecipes: click whispers the matched link with your line for their service (party chat when they are the only one in your party). Shift-click sends just the link. Link* means there are other ranks or recipes: right-click to pick. Water and food: opens a trade. Portals you have: casts the portal.")
    row.target = Button(row, "Target", 46, function() ns.TargetBlocked() end)
    row.target:SetPoint("RIGHT", row.link, "LEFT", -2, 0)
    Tooltip(row.target, "Target", "Targets this player (out of combat).")
    row.whisper = Button(row, "Whisper", 60, function(self) if row.req then Whisper(row.req, self) end end)
    row.whisper:SetPoint("RIGHT", row.target, "LEFT", -2, 0)
    row.invite = Button(row, "Invite", 50, function() if row.req then ns.InviteOrJoin(row.req) end end)
    Tooltip(row.invite, "Invite", "Invites them. When they are already in a group, it says Join and asks to join theirs.")
    row.invite:SetPoint("RIGHT", row.whisper, "LEFT", -2, 0)
    row.greet = Button(row, "Hi", 30, function() if row.req then Greet(row.req) end end)
    row.greet:SetPoint("RIGHT", row.invite, "LEFT", -2, 0)
    Tooltip(row.greet, "Greet", "Whispers your greeting (Options, Messages).")

    Tooltip(row, function() return row.req and row.req.name or "" end, function()
        if not row.req then return end
        return row.req.text .. "\n\n|cffaaaaaa" .. row.req.source .. ", " .. Ago(row.req.time) .. " ago|r"
            .. (row.req.level and "" or "\n|cffaaaaaaClick to look up their level (/who).|r")
    end)
    row:SetScript("OnMouseUp", function() if row.req then ns.Who(row.req) end end)
    return row
end

local function RenderRequests()
    local page = pages[1]
    local list = ns.requests
    local max = math.max(0, #list - REQ_ROWS)
    if reqOffset > max then reqOffset = max end
    for i, row in ipairs(page.rows) do
        local req = i <= REQ_ROWS and list[i + reqOffset] or nil
        row.req = req
        row:SetShown(req ~= nil)
        if req then
            row.name:SetText(("|c%s%s|r  %s  %s"):format(ClassColor(req.class), req.name, ns.LevelText(req), ns.TownText(req)))
            local labels = {}
            for _, f in ipairs(req.found) do labels[#labels + 1] = f.label end
            row.wants:SetText("")
            local plain = req.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
            local reply = req.reply and ("   |cff69ccf0> " .. req.reply:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1") .. "|r") or ""
            row.msg:SetText("|cffffd100" .. table.concat(labels, ", ") .. "|r   " .. plain .. reply)
            row.status:SetText(("|c%s%s|r"):format(STATUS_COLOR[req.status] or "ffffffff", req.status))
            row.meta:SetText(req.source .. ", " .. Ago(req.time))
            local inGroup = ns.InGroup(req.name)
            row.kick:SetShown(inGroup and true or false)
            row.invite:SetEnabled(not inGroup)
            row.invite:SetText(ns.InviteLabel(req))
            row.link:SetEnabled(HasLink(req) or WantsTrade(req))
            row.link:SetText(LinkLabel(req))
            if ns.UpdateCast then ns.UpdateCast(row.link, req) end
            if ns.UpdateTarget then ns.UpdateTarget(row.target, req) end
            row.greet:SetShown(not ns.DB().greetOnJoin)   -- greeting on join: no Hi button
            if ns.UpdateGo then ns.UpdateGo(row, req, function(b) b:SetPoint("RIGHT", row.greet, "LEFT", -2, 0) end) end
        end
    end
    page.empty:SetShown(#list == 0)
    local db = ns.DB()
    ui.scan:SetText(db.enabled and "Scanning: on" or "Scanning: off")
    ui.auto:SetText(db.clickInvite and "Invite: by button" or (db.autoInvite and "Auto-invite: on" or "Auto-invite: off"))
    local runes = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(RUNE_OF_PORTALS) or (GetItemCount and GetItemCount(RUNE_OF_PORTALS)) or 0
    ui.runes:SetText(ns.CharDB().isMage and ("Runes of Portals: " .. runes) or "")
    ui.count:SetText(#list > 0 and (#list .. (#list == 1 and " request" or " requests")) or "")
end

local function BuildRequestsPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    ui.scan = Button(page, "", 110, function()
        ns.DB().enabled = not ns.DB().enabled
        ns.Changed()
    end)
    ui.scan:SetPoint("TOPLEFT", 14, -30)
    Tooltip(ui.scan, "Chat scan", "Turns reading chat on or off. Off means no new requests and no invites.")
    ui.auto = Button(page, "", 130, function()
        local db = ns.DB()
        if db.clickInvite then
            db.clickInvite = false
            ns.Print("Trying automatic invites again.")
        else
            db.autoInvite = not db.autoInvite
        end
        ns.Changed()
    end)
    ui.auto:SetPoint("LEFT", ui.scan, "RIGHT", 6, 0)
    Tooltip(ui.auto, "Invites", "On: players are invited as soon as they ask. Off: they are only listed, and you click Invite.\n\n\"By button\" means the game blocked an automatic invite; click to try automatic again.")
    local clear = Button(page, "Clear", 60, function() ns.ClearRequests() end)
    clear:SetPoint("TOPRIGHT", -14, -30)
    local sideBtn = Button(page, "Side list", 70, function()
        ns.DB().layout = "side"
        if ns.ShowTracker then ns.ShowTracker(true) end
        frame:Hide()
    end)
    sideBtn:SetPoint("RIGHT", clear, "LEFT", -4, 0)
    Tooltip(sideBtn, "Side list", "Switch to a narrow request list you can keep open while playing, like the quest tracker.")
    local yell = Button(page, "Yell", 50, function(self) ns.YellClick(self) end)
    yell:SetPoint("RIGHT", sideBtn, "LEFT", -4, 0)
    Tooltip(yell, "Advert", "Posts your enchanting or portals and water advert in Trade or as a yell (text in Options, Messages). The menu can also remind you every few minutes: the button glows, one click posts it. Macros: /svc ad, /svc trade ench, /svc trade port, /svc yell ench, /svc yell port")
    ns.AddAdvertButton(yell)
    ui.preset = Button(page, "Preset", 110, function(self) ns.Presets.Menu(self) end)
    ui.preset:SetPoint("LEFT", ui.auto, "RIGHT", 6, 0)
    Tooltip(ui.preset, "Presets", function() return ns.Presets.TIP end)
    ns.OnChange(function() ui.preset:SetText(ns.Presets.Label()) end)
    ui.runes = Text(page, "GameFontHighlightSmall", "RIGHT")
    ui.runes:SetPoint("RIGHT", yell, "LEFT", -10, 0)
    ui.count = Text(page, "GameFontDisableSmall")
    ui.count:SetPoint("LEFT", ui.preset, "RIGHT", 10, 0)

    page.rows = {}
    for i = 1, REQ_MAX do page.rows[i] = BuildRequestRow(page, i) end
    page.empty = Text(page, "GameFontDisable", "CENTER")
    page.empty:SetPoint("CENTER", 0, 0)
    page.empty:SetPoint("LEFT", 40, 0)
    page.empty:SetPoint("RIGHT", -40, 0)
    page.empty:SetWordWrap(true)
    page.empty:SetText("No requests yet.\nPlayers who ask in chat for a service you offer show up here.\nType /svc test LF port to IF to try one.")
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function(_, d)
        reqOffset = math.max(0, reqOffset - d)
        RenderRequests()
    end)
    -- Ages ("2m") move on their own.
    page.elapsed = 0
    page:SetScript("OnUpdate", function(self, e)
        self.elapsed = self.elapsed + e
        if self.elapsed > 5 then
            self.elapsed = 0
            RenderRequests()
        end
    end)
    return page
end

-- Services tab ---------------------------------------------------------------

local function SvcEntries()
    local db, c = ns.DB(), ns.CharDB()
    local s = db.services
    local list = {}
    local function Header(text, note) list[#list + 1] = { kind = "header", text = text, note = note } end
    local TOKEN = { portal = "PORT", water = "WATER", food = "FOOD" }
    local function Group(key, label, tip)
        local e = { kind = "toggle", label = label, tip = tip,
            get = function() return s[key].on end, set = function(v) s[key].on = v end,
            invite = function() return s[key].invite end, setInvite = function(v) s[key].invite = v end }
        if key == "portal" or key == "water" or key == "food" then
            db.travelGroups = db.travelGroups or {}
            e.travel = function() return db.travelGroups[key] end
            e.setTravel = function(v) db.travelGroups[key] = v or nil end
        end
        if TOKEN[key] then
            -- Extra words on top of the built-in ones.
            db.serviceKeys = db.serviceKeys or {}
            e.keys = function() return db.serviceKeys[key] end
            e.setKeys = function(v) v = strtrim(v); db.serviceKeys[key] = v ~= "" and v or nil end
            e.auto = function() return "" end
            e.prompt = ("Extra words for %s, comma separated, e.g. \"mage taxi, ride\". Each part needs all its words.\n\nAlready known: %s")
                :format(label, ns.Match.WordsFor(TOKEN[key]))
        end
        list[#list + 1] = e
    end

    Header("Mage", c.isMage == false and "(this character is not a mage)" or nil)
    Group("portal", "Portals", "People asking for a portal to a city you have switched on below.")
    for _, city in ipairs(ns.Known.Cities()) do
        local known = ns.Known.KnowsPortal(city)
        list[#list + 1] = { kind = "toggle", indent = 1, label = "Portal: " .. city .. (known and "" or " |cff888888(not learned)|r"),
            get = function()
                local v = s.portal.cities[city]
                if v == nil then return ns.Known.PortalDefault(city) end
                return v
            end,
            set = function(v) s.portal.cities[city] = v end }
    end
    list[#list + 1] = { kind = "toggle", indent = 1, label = "Portal asked without a city",
        tip = "\"LF mage port\" with no city named. Listed, never auto-invited: invites once they whisper a city.",
        get = function() return s.portal.anyCity end, set = function(v) s.portal.anyCity = v end }
    Group("water", "Water", "Conjured water requests. Separate from food.")
    Group("food", "Food", "Conjured food requests. Separate from water.")

    for _, prof in ipairs({ { "enchanting", "Enchanting", "enchAny", "\"LF enchanter\" (no enchant named)" },
                            { "tailoring", "Tailoring", "tailorAny", "\"LF tailor\" (no item named)" } }) do
        local key, title, anyKey, anyLabel = prof[1], prof[2], prof[3], prof[4]
        local recipes = c.recipes[key] or {}
        local total = 0
        for _ in pairs(recipes) do total = total + 1 end
        local ids = ns.VisibleRecipes(key)
        local has = ns.Known.HasProfession(key == "enchanting" and 333 or 197)
        local folded = db.collapsed[key]
        local note
        if total == 0 then
            note = "|cffff9933Open your " .. title .. " window once to load your recipes.|r"
        elseif has == false then
            note = "(not on this character)"
        else
            note = ("%d of %d recipes listed"):format(#ids, total)
        end
        -- The header's box turns the whole profession on or off.
        db.travelGroups = db.travelGroups or {}
        list[#list + 1] = { kind = "header", text = title, note = note, fold = key,
            get = function() return s[key].on or s[anyKey].on end,
            set = function(v) s[key].on = v; s[anyKey].on = v end,
            -- "I travel" for the whole profession: every recipe and "LF enchanter/tailor".
            travel = function() return db.travelGroups[key] end,
            setTravel = function(v) db.travelGroups[key] = v or nil; db.travelGroups[anyKey] = v or nil end }
        if s[key].on or s[anyKey].on then
            Group(anyKey, anyLabel, "Anyone asking for an " .. (key == "enchanting" and "enchanter" or "tailor") .. " in general.")
            Group(key, "Known " .. title:lower() .. " recipes", "People asking for one of your listed recipes, by its words or a link.")
            if not folded then
                local function Filter(field, label, tip)
                    list[#list + 1] = { kind = "toggle", indent = 1, label = "|cffaaaaaa" .. label .. "|r", tip = tip,
                        get = function() return s[key][field] end, set = function(v) s[key][field] = v end }
                end
                Filter("bestOnly", "Best rank only", "Of \"Minor\", \"Lesser\", \"Greater\" ... of the same enchant, list only your highest.")
                Filter("hideGrey", "Hide grey (trivial) recipes from this list", "Recipes that no longer give skill. Hidden here only: people asking for them are still caught in chat.")
                if key == "enchanting" then Filter("showOther", "Show rods, oils and wands") end
                -- One line per category (slot), like the profession window: its box turns
                -- all its recipes on or off, + / - shows or hides them.
                local byCat, catList = {}, {}
                for _, id in ipairs(ids) do
                    local cat = ns.RecipeCategory(key, recipes[id])
                    if not byCat[cat] then byCat[cat] = {}; catList[#catList + 1] = cat end
                    table.insert(byCat[cat], id)
                end
                for _, cat in ipairs(catList) do
                local catIds = byCat[cat]
                local foldKey = key .. ":" .. cat
                list[#list + 1] = { kind = "header", indent = 1, text = cat, note = ("%d"):format(#catIds), fold = foldKey, foldAlways = true,
                    get = function()
                        for _, id in ipairs(catIds) do if not db.recipeOff[id] then return true end end
                        return false
                    end,
                    set = function(v) for _, id in ipairs(catIds) do db.recipeOff[id] = (not v) or nil end end }
                if not db.collapsed[foldKey] then
                for _, id in ipairs(catIds) do
                    local r = recipes[id]
                    local label = key == "enchanting" and r.name:gsub("^Enchant ", "") or r.name
                    local function Auto()
                        if key ~= "enchanting" then return (r.name:lower()) end
                        local rules = ns.Match.EnchantRules(r.name)
                        if not rules then return (r.name:lower()) end
                        local parts = {}
                        for _, rule in ipairs(rules) do parts[#parts + 1] = table.concat(rule, " "):lower() end
                        return table.concat(parts, ", ")
                    end
                    list[#list + 1] = { kind = "toggle", indent = 2, label = label, recipe = id,
                        travel = function() return db.travelRecipes[id] or db.travelGroups[key] end,
                        setTravel = function(v) db.travelRecipes[id] = v or nil end,
                        get = function() return ns.RecipeOn(key, id, r.name) end,
                        set = function(v) db.recipeOff[id] = (not v) or nil end,
                        price = function() return ns.FeeOf(id) end,
                        setPrice = function(v) db.prices = db.prices or {}; db.prices[id] = (v and v > 0) and v or nil end,
                        bop = function() return ns.BopOf(id) end,
                        setBop = function(v) db.bop = db.bop or {}; db.bop[id] = (v and v > 0) and v or nil end,
                        keys = function() return db.recipeKeys[id] end,
                        setKeys = function(v)
                            v = strtrim(v)
                            db.recipeKeys[id] = (v ~= "" and v ~= Auto()) and v or nil
                        end,
                        auto = Auto }
                end
                end
                end
            end
        end
    end

    Header("Your own services", "Anything else: words people use, comma separated.")
    Group("custom", "Custom services", "Your own entries below.")
    for i, cs in ipairs(db.custom) do
        list[#list + 1] = { kind = "toggle", indent = 1, label = cs.label or ("Custom " .. i), custom = i,
            get = function() return cs.on ~= false end, set = function(v) cs.on = v end,
            keys = function() return cs.keys end, setKeys = function(v) cs.keys = strtrim(v) end,
            price = function() local v = tonumber(cs.price); return v and v > 0 and v or nil end,
            setPrice = function(v) cs.price = (v and v > 0) and v or nil end,
            bop = function() local v = tonumber(cs.bop); return v and v > 0 and v or nil end,
            setBop = function(v) cs.bop = (v and v > 0) and v or nil end,
            auto = function() return "" end }
    end
    list[#list + 1] = { kind = "add" }
    return list
end

local function BuildSvcRow(page, i)
    local row = CreateFrame("Frame", nil, page)
    row:SetHeight(SVC_ROW_H)
    row:SetPoint("TOPLEFT", 14, -50 - (i - 1) * SVC_ROW_H)
    -- Faint band behind group lines (profession, slot) so the list reads in blocks.
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.bg:SetColorTexture(1, 1, 1, 0)
    row:SetPoint("RIGHT", page, "RIGHT", -26, 0)
    row.header = Text(row, "GameFontNormal")
    row.header:SetPoint("LEFT", 2, 0)
    row.note = Text(row, "GameFontDisableSmall")
    row.note:SetPoint("LEFT", row.header, "RIGHT", 8, 0)
    row.check = Check(row, "", function(_, v)
        if row.entry and row.entry.set then
            row.entry.set(v)
            ns.Changed()
        end
    end)
    -- Fixed columns (titles above the list): Auto-invite | I travel | Words.
    row.invite = Check(row, "", function(_, v)
        if row.entry and row.entry.setInvite then
            row.entry.setInvite(v)
            ns.Changed()
        end
    end)
    row.invite:SetPoint("RIGHT", row, "RIGHT", SVC_COL_INVITE, 0)
    row.travel = Check(row, "", function(_, v)
        if row.entry and row.entry.setTravel then
            row.entry.setTravel(v)
            ns.Changed()
        end
    end)
    row.travel:SetPoint("RIGHT", row, "RIGHT", SVC_COL_TRAVEL, 0)
    Tooltip(row.travel, "I travel", "On: someone who asks for this and joins from another city is not kicked by the wrong city check. For services or recipes you go to them for.")
    Tooltip(row.invite, "Auto-invite", "On: people asking for this are invited right away. Off: they are only listed and you click Invite.\n\nNeeds \"Invite automatically\" on in Options (or the Auto-invite button on the Requests tab).")
    local function PriceButton(get, set, prompt)
        return Button(row, "-", 46, function()
            local e = row.entry
            if not (e and e[set]) then return end
            local cur = e[get]()
            Ask(prompt:format(e.label), cur and tostring(cur) or "", function(v)
                e[set](tonumber((v or ""):match("%d+%.?%d*")))
                ns.Changed()
            end)
        end)
    end
    row.price = PriceButton("price", "setPrice", "Your fee for %s, in gold (2.5 = 2g 50s). Clear it or type 0 for no fee.")
    row.price:SetPoint("RIGHT", row, "RIGHT", SVC_COL_FEE, 0)
    Tooltip(row.price, "Fee", "Your fee for this recipe. Your whisper line and the whisper menu then say the fee instead of tips. Click to set or clear.")
    row.bop = PriceButton("bop", "setBop", "What you ask for your own BoP mats in %s, in gold (2.5 = 2g 50s). Clear it or type 0 for none.")
    row.bop:SetPoint("RIGHT", row, "RIGHT", SVC_COL_BOP, 0)
    Tooltip(row.bop, "BoP mats", "What you ask for your own BoP mats in this recipe. Alone: your line says the mats price and that a tip is optional. With a fee too: the two are added and shown as one fee. Click to set or clear.")
    row.keys = Button(row, "Words", 60, function()
        local e = row.entry
        if not e then return end
        local own = e.keys()
        Ask(e.prompt or ("Words for %s, comma separated. Each part needs all its words, e.g. \"2h agi, 25 agi\". Clear it to go back to the automatic words.")
            :format(e.label), (own and own ~= "") and own or e.auto() or "", function(v)
                e.setKeys(v)
                ns.Changed()
            end)
    end)
    row.keys:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    row.del = Button(row, "X", 22, function()
        local e = row.entry
        if e and e.custom then
            table.remove(ns.DB().custom, e.custom)
            ns.Changed()
        end
    end)
    row.del:SetPoint("RIGHT", row.keys, "LEFT", -2, 0)
    row.add = Button(row, "Add custom service", 150, function()
        Ask("Name of the service (e.g. \"Lockpicking\" or \"Summons\"):", "", function(label)
            label = strtrim(label)
            if label == "" then return end
            Ask(("Words people use for %s, comma separated (e.g. \"lockpick, open box\"):"):format(label), "", function(keys)
                table.insert(ns.DB().custom, { label = label, keys = strtrim(keys), on = true })
                ns.Changed()
            end)
        end)
    end)
    row.add:SetPoint("LEFT", 2, 0)
    row.addLib = Button(row, "Add libram enchants", 150, function()
        local n = ns.AddLibrams and ns.AddLibrams() or 0
        ns.Print(n > 0 and ("%d libram enchants added under Custom services, switched off. Tick the ones you offer and set a fee."):format(n)
            or "The libram enchants are already in your custom services.")
    end)
    row.addLib:SetPoint("LEFT", row.add, "RIGHT", 6, 0)
    Tooltip(row.addLib, "Libram enchants", "Adds the head and leg arcanums (Focus, Protection, Rapidity and the lesser ones) as custom services, switched off. Tick the ones you offer and give each a fee: the Link button then reads Price and whispers it.")
    row.fold = Button(row, "+", 22, function()
        local e = row.entry
        if e and e.fold then
            local c = ns.DB().collapsed
            c[e.fold] = not c[e.fold]
            ns.Changed()
        end
    end)
    row.fold:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    Tooltip(row.fold, "Recipes", "Show or hide the recipe list.")
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local e = self.entry
        if not (e and (e.tip or e.recipe)) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(e.label, 1, 1, 1)
        if e.tip then GameTooltip:AddLine(e.tip, nil, nil, nil, true) end
        if e.recipe then
            local own = e.keys()
            GameTooltip:AddLine("Matches: " .. (own and ("|cff33ff66" .. own .. "|r (your words)") or e.auto()), nil, nil, nil, true)
            GameTooltip:AddLine("A link to this enchant or item always matches.", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function RenderServices()
    local page = pages[2]
    local list = SvcEntries()
    local max = math.max(0, #list - SVC_ROWS)
    if svcOffset > max then svcOffset = max end
    for i, row in ipairs(page.rows) do
        local e = i <= SVC_ROWS and list[i + svcOffset] or nil
        row.entry = e
        row:SetShown(e ~= nil)
        if e then
            local isHeader, isAdd = e.kind == "header", e.kind == "add"
            local headerCheck = isHeader and e.get ~= nil
            row.header:SetShown(isHeader)
            row.note:SetShown(isHeader)
            row.add:SetShown(isAdd)
            row.addLib:SetShown(isAdd)
            row.check:SetShown((not isHeader and not isAdd) or headerCheck)
            row.fold:SetShown(isHeader and e.fold ~= nil and (e.foldAlways or e.get()) and true or false)
            row.invite:SetShown(e.setInvite ~= nil)
            row.travel:SetShown(e.setTravel ~= nil)
            row.price:SetShown(e.setPrice ~= nil)
            row.bop:SetShown(e.setBop ~= nil)
            if e.setPrice then
                local fee = ns.FeeText(e.price())
                row.price:SetText(fee and ("|cffffd100" .. fee .. "|r") or "|cff777777-|r")
            end
            if e.setBop then
                local bop = ns.FeeText(e.bop())
                row.bop:SetText(bop and ("|cff66bbff" .. bop .. "|r") or "|cff777777-|r")
            end
            if e.setTravel then row.travel:SetChecked(e.travel() and true or false) end
            row.bg:SetColorTexture(1, 1, 1, isHeader and (e.indent and 0.035 or 0.07) or 0)
            row.keys:SetShown(e.setKeys ~= nil)
            row.del:SetShown(e.custom ~= nil)
            if isHeader then
                row.header:SetText(e.text)
                row.note:SetText(e.note or "")
                row.header:ClearAllPoints()
                row.header:SetFontObject(e.indent and "GameFontNormalSmall" or "GameFontNormal")
                if headerCheck then
                    row.check:ClearAllPoints()
                    row.check:SetPoint("LEFT", (e.indent or 0) * 20, 0)
                    row.check:SetChecked(e.get() and true or false)
                    row.check.label:SetText("")
                    row.header:SetPoint("LEFT", row.check, "RIGHT", 2, 1)
                else
                    row.header:SetPoint("LEFT", 2, 0)
                end
                if e.fold then row.fold:SetText(ns.DB().collapsed[e.fold] and "+" or "-") end
            elseif not isAdd then
                row.check:ClearAllPoints()
                row.check:SetPoint("LEFT", 4 + (e.indent or 0) * 20, 0)
                row.check:SetChecked(e.get() and true or false)
                row.check.label:SetText(e.label)
                row.check.label:SetFontObject(e.indent and "GameFontHighlightSmall" or "GameFontNormalSmall")
                if e.invite then row.invite:SetChecked(e.invite() and true or false) end
                if e.setKeys then row.keys:SetText(e.keys() and e.keys() ~= "" and "Words*" or "Words") end
            end
        end
    end
    page.scrollText:SetText(#list > SVC_ROWS and ("%d-%d of %d (scroll)"):format(svcOffset + 1, math.min(#list, svcOffset + SVC_ROWS), #list) or "")
end

local function BuildServicesPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page.rows = {}
    -- Column titles, lined up with the switches in every row.
    local function Col(text, x, tip)
        local f = CreateFrame("Frame", nil, page)
        f:SetSize(70, 14)
        f:SetPoint("TOPRIGHT", page, "TOPRIGHT", -26 + x, -34)
        f.text = Text(f, "GameFontNormalSmall", "CENTER")
        f.text:SetAllPoints()
        f.text:SetText(text)
        f:EnableMouse(true)
        Tooltip(f, text, tip)
    end
    Col("Fee", SVC_COL_FEE + 12, "Your fee per recipe. Click the button in a row to set it.")
    Col("BoP mats", SVC_COL_BOP + 12, "What you ask for your own BoP mats in a recipe. With a fee too, the two are added and shown as one fee.")
    Col("Auto-invite", SVC_COL_INVITE + 22, "People asking for this are invited right away. Off: only listed, you click Invite.")
    Col("I travel", SVC_COL_TRAVEL + 22, "No wrong city kick for this: you go to them.")
    Col("Words", 3, "The words that match it in chat. Click a row's Words to set your own.")
    for i = 1, SVC_MAX do page.rows[i] = BuildSvcRow(page, i) end
    page.scrollText = Text(page, "GameFontDisableSmall", "RIGHT")
    page.scrollText:SetPoint("BOTTOMRIGHT", -16, 10)
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function(_, d)
        svcOffset = math.max(0, svcOffset - d * 3)
        RenderServices()
    end)
    return page
end

-- Options tab --------------------------------------------------------------

local function Edit(parent, width, get, set)
    local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    eb:SetSize(width, 20)
    eb:SetAutoFocus(false)
    eb:SetScript("OnShow", function(self) self:SetText(tostring(get() or "")); self:SetCursorPosition(0) end)
    eb:SetScript("OnEnterPressed", function(self) set(self:GetText()); self:ClearFocus(); ns.Changed() end)
    eb:SetScript("OnEditFocusLost", function(self) set(self:GetText()); ns.Changed() end)
    eb:SetScript("OnEscapePressed", function(self) self:SetText(tostring(get() or "")); self:ClearFocus() end)
    eb.get = get
    ui.edits = ui.edits or {}
    ui.edits[#ui.edits + 1] = eb
    return eb
end

-- Shift-click on a link while an advert box has the cursor puts the link in
-- that box (the game only does this for the chat box by itself).
do
    local lastLink, lastAt
    local function OnInsertLink(link)
        local f = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
        if not (f and f.oksLinks and type(link) == "string") then return end
        local now = GetTime()
        if link == lastLink and lastAt == now then return end
        lastLink, lastAt = link, now
        f:Insert(link)
    end
    if ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" then
        hooksecurefunc(ChatFrameUtil, "InsertLink", OnInsertLink)
    end
    if type(ChatEdit_InsertLink) == "function" then
        hooksecurefunc("ChatEdit_InsertLink", OnInsertLink)
    end
end

local function RenderOptions()
    local page = pages[3]
    local db = ns.DB()
    -- Channels: the fixed ones, then every numbered channel seen so far.
    local keys = {}
    for _, s in ipairs(ns.FIXED_SOURCES) do
        keys[#keys + 1] = { label = s.label, get = function() return db.sources[s.key] end, set = function(v) db.sources[s.key] = v end, id = s.key }
    end
    local names = {}
    for name in pairs(db.channels) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        keys[#keys + 1] = { label = name, get = function() return db.channels[name] end, set = function(v) db.channels[name] = v end, id = name }
    end
    for i, k in ipairs(keys) do
        local c = page.chans[i]
        if not c then
            c = Check(page.chanSec, "", function(self, v) if self.k then self.k.set(v); ns.Changed() end end)
            c:SetPoint("TOPLEFT", page.chanX, -24 - (i - 1) * 22)
            page.chans[i] = c
        end
        c.k = k
        c.label:SetText(k.label)
        c:SetChecked(k.get() and true or false)
        c:Show()
        -- Second switch: auto-invite people who ask in this channel.
        db.noInvite = db.noInvite or {}
        local v = page.chanInv[i]
        if not v then
            v = Check(page.chanSec, "auto-invite", function(self, on)
                if self.id then ns.DB().noInvite[self.id] = (not on) or nil; ns.Changed() end
            end)
            v:SetPoint("TOPLEFT", page.chanX + 170, -24 - (i - 1) * 22)
            Tooltip(v, "Auto-invite from this channel", "Off: requests from this channel are still listed, with the status Manual, and wait for your Invite click.")
            page.chanInv[i] = v
        end
        v.id = k.id
        v:SetChecked(not db.noInvite[k.id])
        v:SetAlpha(k.get() and 1 or 0.4)
        v:Show()
    end
    for i = #keys + 1, #page.chans do page.chans[i]:Hide() end
    for i = #keys + 1, #page.chanInv do page.chanInv[i]:Hide() end
    page.chanNote:SetPoint("TOPLEFT", page.chanSec, "TOPLEFT", page.chanX + 2, -28 - #keys * 22)
    for _, c in ipairs(page.opts) do c:SetChecked(c.get() and true or false) end
    if page.RenderQuick then page.RenderQuick() end
    if page.RenderIgnored then page.RenderIgnored() end
    for _, eb in ipairs(ui.edits or {}) do
        if not eb:HasFocus() then
            eb:SetText(tostring(eb.get() or ""))
            eb:SetCursorPosition(0)
        end
    end
end

local function BuildOptionsPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    local db = ns.DB()
    page.opts = {}
    page.chans = {}

    -- Version, so it is easy to see which build the game loaded.
    local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ver = getMeta and getMeta(ADDON, "Version")
    local vt = Text(page, "GameFontDisableSmall", "RIGHT")
    vt:SetPoint("TOPRIGHT", -16, -34)
    vt:SetText(ver and ("v" .. ver) or "")

    -- Sections: a list on the left, one page of settings on the right.
    local NAV_W, LEFT = 130, 16
    local sections, navs = {}, {}
    local function Show(i)
        for j, sec in ipairs(sections) do
            sec:SetShown(j == i)
            navs[j].selected = j == i
            ns.Style.Edge(navs[j], j == i and ns.Style.ACCENT or ns.Style.EDGE)
            if j == i then navs[j].text:SetTextColor(1, 1, 1) else navs[j].text:SetTextColor(0.7, 0.7, 0.7) end
        end
        page.section = i
    end

    local function Section(title)
        local i = #sections + 1
        local nav = Button(page, title, NAV_W, function() Show(i) end)
        nav:SetHeight(24)
        nav:SetPoint("TOPLEFT", LEFT, -32 - (i - 1) * 28)
        navs[i] = nav
        local sec = CreateFrame("Frame", nil, page)
        sec:SetPoint("TOPLEFT", LEFT + NAV_W + 20, -32)
        sec:SetPoint("BOTTOMRIGHT", -16, 16)
        sec:Hide()
        sections[i] = sec
        local h = Text(sec, "GameFontNormal")
        h:SetPoint("TOPLEFT", 0, 0)
        h:SetText(title)
        sec.y = -24
        return sec
    end

    local function Note(sec, text)
        local n = Text(sec, "GameFontDisableSmall")
        n:SetPoint("TOPLEFT", 2, sec.y - 2)
        n:SetWidth(400)
        n:SetWordWrap(true)
        n:SetText(text)
        -- Room for however many lines the text wraps to (about 70 letters a line).
        sec.y = sec.y - math.max(30, 12 + 11 * math.ceil(#text / 70))
        return n
    end
    local function Sub(sec, text)
        sec.y = sec.y - 6
        local h = Text(sec, "GameFontHighlightSmall")
        h:SetPoint("TOPLEFT", 0, sec.y)
        h:SetText("|cff9a9a9a" .. text .. "|r")
        sec.y = sec.y - 18
    end
    local function Toggle(sec, label, get, set, tip)
        local c = Check(sec, label, function(_, v) set(v); ns.Changed() end)
        c:SetPoint("TOPLEFT", 0, sec.y)
        c.get = get
        if tip then Tooltip(c, label, tip) end
        page.opts[#page.opts + 1] = c
        sec.y = sec.y - 22
        return c
    end
    local function Opt(sec, key, label, tip)
        return Toggle(sec, label, function() return db[key] end, function(v) db[key] = v end, tip)
    end
    local function Field(sec, label, width, get, set, tip)
        local l = Text(sec, "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT", 4, sec.y - 6)
        l:SetText(label)
        local eb = Edit(sec, width, get, set)
        eb:SetPoint("TOPLEFT", 170, sec.y - 2)
        if tip then Tooltip(eb, label, tip) end
        sec.y = sec.y - 26
        return eb
    end
    local function Minutes(key, default, min)
        return function() return db[key] or default end,
            function(v) db[key] = math.max(min, tonumber(v) or db[key] or default) end
    end

    -- 1. Chat -----------------------------------------------------------------
    local chat = Section("Chat")
    Opt(chat, "enabled", "Scan chat", "Off: nothing is read, nobody is invited.")
    Opt(chat, "requireAsk", "Only lines that ask (LF, WTB, need, ?)", "Skips ads like \"Portals to all cities, PST\". Whispers always count.")
    Opt(chat, "skipHereCity", "Skip portals to the city I am in", "In Stormwind, \"LF port to SW\" is ignored. Other cities still count.")
    Opt(chat, "skipInstances", "Stop scanning in dungeons and raids")
    Sub(chat, "Words")
    Field(chat, "Request words", 230, function() return db.askWords end, function(v) db.askWords = v end,
        "A line must have one of these (or a ?) to count. Comma separated.")
    Field(chat, "Ignore lines with", 230, function() return db.ignoreWords end, function(v) db.ignoreWords = v end,
        "Lines with any of these are skipped (sellers, recruiters). LF2M style group ads are always skipped.")
    Sub(chat, "List")
    local kg, ks = Minutes("keepMinutes", 10, 1)
    Field(chat, "Keep requests (minutes)", 50, kg, ks)
    local mg, ms = Minutes("muteMinutes", 5, 0)
    Field(chat, "Hide removed (minutes)", 50, mg, ms,
        "After you remove a request (x), the same player saying the same thing again stays hidden this long. 0: off.")
    -- 2. Channels (filled in by RenderOptions) --------------------------------
    local chans = Section("Channels")
    page.chanX, page.chanSec = 0, chans
    page.chanInv = {}
    page.chanNote = Text(chans, "GameFontDisableSmall")
    page.chanNote:SetWidth(300)
    page.chanNote:SetWordWrap(true)
    page.chanNote:SetText("Trade, General, LookingForGroup and custom channels appear once someone talks in them.")

    -- 3. Invites --------------------------------------------------------------
    local inv = Section("Invites")
    Opt(inv, "autoInvite", "Invite automatically", "Master switch. Each service also has its own Auto-invite switch on the Services tab.")
    Opt(inv, "sureOnly", "Only auto-invite clear asks", "Auto-invites only lines with LF, need, WTB, looking for, can someone... (and whispers or recipe links). Others, like \"anyone?\" or \"pls\" alone, are listed as Not sure for you to click Invite.")
    Opt(inv, "partyFollow", "Read party chat of people who joined", "When someone from your list is in your group and names an enchant, pattern or city in party or raid chat, it is added to their card, so the Link button is ready. Works even with Party switched off in Channels.")
    Opt(inv, "convertToRaid", "Turn a full party into a raid")
    do
        local l = Text(inv, "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT", 4, inv.y - 6)
        l:SetText("Mark button when I lead")
        local mark
        local function Name() return (ns.MARKS[tonumber(db.markSelf) or 0] or "None") .. "  |cff9a9a9av|r" end
        mark = Button(inv, Name(), 170, function(self)
            local function Set(i)
                db.markSelf = i
                self:SetText(Name())
                ns.Changed()
            end
            if MenuUtil and MenuUtil.CreateContextMenu then
                MenuUtil.CreateContextMenu(self, function(_, root)
                    for i = 0, 8 do
                        if root.CreateRadio then
                            root:CreateRadio(ns.MARKS[i], function() return (tonumber(db.markSelf) or 0) == i end, function() Set(i) end)
                        else
                            root:CreateButton(ns.MARKS[i], function() Set(i) end)
                        end
                    end
                end)
            else
                Set(((tonumber(db.markSelf) or 0) + 1) % 9)
            end
        end)
        mark:SetPoint("TOPLEFT", 170, inv.y - 2)
        Tooltip(mark, "Mark on me when I lead", "While you lead a group and do not carry this mark, a small mark button shows on the side list bar, left of the pause symbol. One click puts the mark on you, so the people you invited find you in the crowd. The game does not let an addon set a mark by itself, so it needs that click.")
        inv.y = inv.y - 26
    end
    Field(inv, "Invite again after (sec)", 50, function() return db.cooldown end,
        function(v) db.cooldown = math.max(0, tonumber(v) or db.cooldown) end, "Stops repeat invites when someone asks twice.")
    Opt(inv, "autoJoin", "Ask to join when they are already in a group", "Only when you are not in a group yourself and the invite was automatic. Their leader accepts.")
    Opt(inv, "wrongCityKick", "Kick if they join from another zone", "Only while you are in a city. Checked a moment after they join; if the game cannot tell where they are, they stay.")
    Field(inv, "Wrong city whisper", 230, function() return db.wrongCityMsg end, function(v) db.wrongCityMsg = v end, "Sent when someone is kicked for being elsewhere. Empty = no whisper. {city} = the city you are in, {name} = their name.")
    Note(inv, "Per service: Services tab, Auto-invite switch on each row.")

    -- 4. Messages: one box, a dropdown picks which message it edits ----------
    local msg = Section("Messages")
    db.whispers = db.whispers or {}
    local function Key(k) return function() return db[k] end, function(v) db[k] = v end end
    local function Whisper(k) return function() return db.whispers[k] or "" end, function(v) db.whispers[k] = strtrim(v or "") end end
    local EMPTY = "Leave it empty to use the Default line. %s = what they asked for, {name} = their name."
    local MSGS = {
        { title = "Buttons" },
        { "Hi button (greeting)", "Sent by the Hi button, or on its own when they join (switch below).", Key("greet") },
        { "Thanks button", "Sent by the Thanks button. Shift-click Thanks to also remove them from the group.", Key("thanks") },
        { title = "Whisper and Link line" },
        { "Default", "Used for your own services, and for any service whose line is empty. %s = what they asked for, {name} = their name.", Key("whisper") },
        { "Portal to a city", EMPTY, Whisper("portal") },
        { "Portal, no city named", EMPTY, Whisper("portalAny") },
        { "Water", EMPTY, Whisper("water") },
        { "Food", EMPTY, Whisper("food") },
        { "Enchant (named)", EMPTY, Whisper("enchanting") },
        { "Enchanter (general)", EMPTY, Whisper("enchAny") },
        { "Tailoring (named)", EMPTY, Whisper("tailoring") },
        { "Tailor (general)", EMPTY, Whisper("tailorAny") },
        { title = "Prices" },
        { "With a fee", "Used instead of the service line when what they ask has a fee (Services tab, Fee column). A BoP mats price is added to the fee. %s = what they asked, {fee} = the fee, {name} = their name.", Key("feeLine") },
        { "With BoP mats", "Used when what they ask has a BoP mats price and no fee. %s = what they asked, {bop} = the mats price, {name} = their name.", Key("bopLine") },
        { title = "Other" },
        { "Not in my town", "Added to the Link line when they are in your group but in another town. Said once per request. {town} = where they are, {name} = their name. Empty: nothing is added.", Key("elsewhereLine") },
    }
    local cur = MSGS[2]
    local pickLabel = Text(msg, "GameFontHighlightSmall")
    pickLabel:SetPoint("TOPLEFT", 4, msg.y - 6)
    pickLabel:SetText("Message")
    local pick, box, hint
    local function Pick(m)
        if box:HasFocus() then box:ClearFocus() end   -- saves the text into the old message first
        cur = m
        pick:SetText(m[1] .. "  |cff9a9a9av|r")
        hint:SetText(m[2])
        box:SetText(tostring(m[3]() or ""))
        box:SetCursorPosition(0)
    end
    pick = Button(msg, "", 230, function(self)
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                for _, m in ipairs(MSGS) do
                    if m.title then
                        root:CreateTitle(m.title)
                    elseif root.CreateRadio then
                        root:CreateRadio(m[1], function() return cur == m end, function() Pick(m) end)
                    else
                        root:CreateButton(m[1], function() Pick(m) end)
                    end
                end
            end)
        else
            -- No menu on this client: each click steps to the next message.
            local at = 1
            for i, m in ipairs(MSGS) do if m == cur then at = i end end
            repeat at = at % #MSGS + 1 until not MSGS[at].title
            Pick(MSGS[at])
        end
    end)
    pick:SetPoint("TOPLEFT", 80, msg.y - 2)
    msg.y = msg.y - 28
    box = Edit(msg, 430, function() return cur[3]() end, function(v) cur[4](v) end)
    box:SetPoint("TOPLEFT", 8, msg.y - 2)
    msg.y = msg.y - 26
    hint = Text(msg, "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 4, msg.y - 2)
    hint:SetWidth(430)
    hint:SetWordWrap(true)
    hint:SetJustifyV("TOP")
    hint:SetHeight(48)
    msg.y = msg.y - 54
    pick:SetText(cur[1] .. "  |cff9a9a9av|r")
    hint:SetText(cur[2])
    Sub(msg, "Hi")
    Toggle(msg, "Greet automatically when they join (hides the Hi button)", function() return db.greetOnJoin end, function(v) db.greetOnJoin = v; ns.Changed() end)
    Toggle(msg, "Greet in party chat (once they joined)", function() return db.greetParty end, function(v) db.greetParty = v end)
    local skip = Field(msg, "Skip Hi if I wrote them (min)", 40, function() return db.greetSkipMin or 5 end, function(v)
        db.greetSkipMin = math.max(0, math.floor(tonumber(v) or db.greetSkipMin or 5))
    end, "The automatic greeting is skipped when you greeted that player, or typed them a whisper yourself, in the last this many minutes (also your own party chat while they were in your group). Lines the addon sends for you, like Link, do not count. 0: always greet. The Hi button always sends.")
    skip:SetNumeric(true)
    Sub(msg, "Thanks")
    Toggle(msg, "Thanks also clears the request", function() return db.thankRemove end, function(v) db.thankRemove = v end)
    Toggle(msg, "Thanks on a portal request also removes them from the group (no shift needed)", function() return db.thankKickPortal ~= false end, function(v) db.thankKickPortal = v end)
    Sub(msg, "Party chat")
    Toggle(msg, "Link, Whisper and Thanks in party chat when they are the only one in my party", function() return db.linkParty ~= false end, function(v) db.linkParty = v end)

    -- 5. Quick replies: one box per reply ---------------------------------------
    local quick = Section("Quick replies")
    Note(quick, "The Whisper button opens a menu with these lines; one click sends one. {name} = their name.")
    local QUICK_MAX = 12
    local qrows, qy = {}, quick.y
    local add
    local function RenderQuick()
        local list = ns.QuickList()
        for i = 1, math.max(#list, #qrows) do
            local row = qrows[i]
            if not row and list[i] then
                row = { n = Text(quick, "GameFontDisableSmall", "RIGHT") }
                row.n:SetPoint("TOPLEFT", 0, qy - 6 - (i - 1) * 26)
                row.n:SetWidth(16)
                row.n:SetText(i)
                row.eb = Edit(quick, 390, function() return ns.QuickList()[i] or "" end, function(v)
                    local l = ns.QuickList()
                    if l[i] ~= nil then l[i] = strtrim(v or "") end
                end)
                row.eb:SetPoint("TOPLEFT", 26, qy - 2 - (i - 1) * 26)
                row.x = Button(quick, "x", 22, function()
                    row.eb:ClearFocus()
                    table.remove(ns.QuickList(), i)
                    ns.Changed()
                end)
                row.x:SetPoint("LEFT", row.eb, "RIGHT", 6, 0)
                Tooltip(row.x, "Remove this reply")
                qrows[i] = row
            end
            if row then
                local on = list[i] ~= nil
                row.n:SetShown(on); row.eb:SetShown(on); row.x:SetShown(on)
            end
        end
        add:ClearAllPoints()
        add:SetPoint("TOPLEFT", 20, qy - 4 - #list * 26)
        add:SetShown(#list < QUICK_MAX)
    end
    add = Button(quick, "+ Add a reply", 120, function()
        local list = ns.QuickList()
        if #list >= QUICK_MAX then return end
        list[#list + 1] = ""
        RenderQuick()
        local row = qrows[#list]
        if row then row.eb:SetText(""); row.eb:SetFocus() end
    end)
    page.RenderQuick = RenderQuick

    -- Ignored players: a list, one name per line -------------------------------
    local ign = Section("Ignored players")
    Note(ign, "Chat lines of these players are never listed (other enchanters, mages). Their whispers to you still count. A right-click on a card's x also adds its player.")
    local IGN_ROWS, IGN_COLS, IGN_COLW = 12, 2, 215
    local irows, iy, ipage = {}, nil, 1
    local addBox, pager, prev, nextB, count
    local RenderIgnored
    local function AddIgnored()
        local name = strtrim(addBox:GetText() or "")
        addBox:SetText("")
        if name == "" then return end
        db.ignored[name:lower()] = name
        ns.Changed()
    end
    local l = Text(ign, "GameFontHighlightSmall")
    l:SetPoint("TOPLEFT", 4, ign.y - 6)
    l:SetText("Add a player")
    addBox = CreateFrame("EditBox", nil, ign, "InputBoxTemplate")
    addBox:SetSize(200, 20)
    addBox:SetAutoFocus(false)
    addBox:SetPoint("TOPLEFT", 100, ign.y - 2)
    addBox:SetScript("OnEnterPressed", AddIgnored)
    addBox:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    local addBtn = Button(ign, "Add", 50, AddIgnored)
    addBtn:SetPoint("LEFT", addBox, "RIGHT", 6, 0)
    Tooltip(addBox, "Add a player", "Type the name and press Enter. Upper or lower case does not matter.")
    ign.y = ign.y - 32
    count = Text(ign, "GameFontHighlightSmall")
    count:SetPoint("TOPLEFT", 0, ign.y)
    ign.y = ign.y - 20
    iy = ign.y
    RenderIgnored = function()
        local names = {}
        for _, n in pairs(db.ignored) do names[#names + 1] = n end
        table.sort(names, function(x, y) return x:lower() < y:lower() end)
        local per = IGN_ROWS * IGN_COLS
        local pages = math.max(1, math.ceil(#names / per))
        if ipage > pages then ipage = pages end
        count:SetText(#names == 0 and "|cff9a9a9aNobody is ignored.|r" or ("|cff9a9a9a%d ignored|r"):format(#names))
        for i = 1, per do
            local name = names[(ipage - 1) * per + i]
            local row = irows[i]
            if not row and name then
                local col, line = math.floor((i - 1) / IGN_ROWS), (i - 1) % IGN_ROWS
                row = { x = Button(ign, "x", 20, nil), t = Text(ign, "GameFontHighlightSmall") }
                row.x:SetPoint("TOPLEFT", col * IGN_COLW, iy - line * 22)
                row.x:SetScript("OnClick", function()
                    if row.name then db.ignored[row.name:lower()] = nil; ns.Changed() end
                end)
                Tooltip(row.x, "Stop ignoring this player")
                row.t:SetPoint("LEFT", row.x, "RIGHT", 6, 0)
                row.t:SetWidth(IGN_COLW - 34)
                irows[i] = row
            end
            if row then
                row.name = name
                row.t:SetText(name or "")
                row.x:SetShown(name ~= nil); row.t:SetShown(name ~= nil)
            end
        end
        pager:SetText(("Page %d of %d"):format(ipage, pages))
        pager:SetShown(pages > 1); prev:SetShown(pages > 1); nextB:SetShown(pages > 1)
    end
    prev = Button(ign, "<", 24, function() ipage = math.max(1, ipage - 1); RenderIgnored() end)
    prev:SetPoint("TOPLEFT", 0, iy - IGN_ROWS * 22 - 6)
    pager = Text(ign, "GameFontHighlightSmall", "CENTER")
    pager:SetPoint("LEFT", prev, "RIGHT", 6, 0)
    pager:SetWidth(90)
    nextB = Button(ign, ">", 24, function() ipage = ipage + 1; RenderIgnored() end)
    nextB:SetPoint("LEFT", pager, "RIGHT", 6, 0)
    page.RenderIgnored = RenderIgnored

    -- 6. Adverts --------------------------------------------------------------
    local ads = Section("Adverts")
    Note(ads, "Posted by the Yell button. Write {ench} or {tailor} for your clickable [Enchanting] or [Tailoring] link (open that profession window once so it is saved). You can also shift-click any link into a box while you type in it.")
    local adE = Field(ads, "Enchanting", 300, function() return db.yellEnch end, function(v) db.yellEnch = v end, "Advert button, Enchanting. {ench} = your [Enchanting] link. Macros: /svc trade ench, /svc yell ench")
    local adP = Field(ads, "Portals & water", 300, function() return db.yellPort end, function(v) db.yellPort = v end, "Advert button, Portals and water. Macros: /svc trade port, /svc yell port")
    adE.oksLinks, adP.oksLinks = true, true
    Sub(ads, "Reminder")
    local every = Field(ads, "Remind me every (minutes)", 40, function() return db.advertEvery or 2 end, function(v)
        db.advertEvery = math.max(1, math.floor(tonumber(v) or db.advertEvery or 2))
    end, "Turn the reminder on in the Yell button's menu. Every this many minutes the Yell button glows and your alert sound plays; one click on it (or your key in Key Bindings, AddOns, or /svc ad) posts the advert. Off again at each login.")
    every:SetNumeric(true)
    Toggle(ads, "/svc ad posts your advert in Trade (off: as a yell)", function() return db.advertTrade end, function(v) db.advertTrade = v end)

    -- 5. Look -----------------------------------------------------------------
    local menu = Section("Whisper menu")
    Note(menu, "People whisper you a command and get an answer: your enchants by slot, materials with an auction house estimate, and a way to order. A command can have several words, split with commas; the first is shown in the hints.")
    Toggle(menu, "Answer the commands below", function() return db.menuOn end, function(v) db.menuOn = v end)
    Toggle(menu, "Hide the browsing whispers and answers from my chat (orders still show)", function() return db.menuHide end, function(v) db.menuHide = v end)
    for _, c in ipairs({ { "list", "List command", "Lists your slots, or one slot: !enchants, !enchants boots" },
                         { "mats", "Materials command", "Materials and cost of one enchant: !mats boots 1" },
                         { "order", "Order command", "Orders one: !enchant boots 1. It goes on your list." } }) do
        local kind, key = c[1], ns.Menu.CMD_KEY[c[1]]
        Field(menu, c[2], 230, function() return ns.Menu.CommandText(kind) end, function(v)
            v = strtrim((v or ""):gsub("!", ""))
            db[key] = nil
            if v ~= "" and v:lower() ~= ns.Menu.CommandText(kind) then db[key] = v:lower() end
        end, c[3] .. "\n\nWords without the \"!\", split with commas. Clear it to go back to the usual words.")
    end
    Toggle(menu, "Order answer offers my own materials", function() return db.menuOwnMats end, function(v) db.menuOwnMats = v end)
    Field(menu, "Order answer", 300, function() return ns.Menu.OrderText() end, function(v)
        v = strtrim(v or "")
        db.menuOrderText = nil
        if v ~= "" and v ~= ns.Menu.OrderText() then db.menuOrderText = v end
    end, "The whisper someone gets after ordering. {enchant} becomes the recipe link. Clear it to go back to the automatic text.")

    local look = Section("Side list & button")
    Toggle(look, "Use the side list (like the quest tracker)", function() return db.layout == "side" end, function(v)
        db.layout = v and "side" or "window"
        if v and ns.ShowTracker then ns.ShowTracker(true) elseif ns.HideTracker then ns.HideTracker() end
    end, "A narrow list you keep open while you play. /svc side shows or hides it.")
    Opt(look, "showOnRequest", "Open it when a new request comes in")
    Toggle(look, "Hide and pause outside cities", function() return db.hideOutside end, function(v)
        db.hideOutside = v and true or false
        if ns.ApplyAway then ns.ApplyAway() end
    end, "Hides the side list and the OKS button when you are not in a city or inn (not resting), and stops reading chat (no requests, no invites, no whisper menu). Everything comes back on its own when you return. /svc opens the window anywhere.")
    Toggle(look, "Lock the side list", function() return db.trackerLocked end,
        function(v) if ns.SetTrackerLocked then ns.SetTrackerLocked(v) end end, "Also the lock icon in its title bar.")
    Field(look, "Background opacity (%)", 50, function() return db.trackerBgAlpha or 80 end, function(v)
        db.trackerBgAlpha = math.max(0, math.min(100, math.floor(tonumber(v) or 80)))
        if ns.TrackerLook then ns.TrackerLook() end
    end, "0 to 100. Default 80. At 0 only the rows and the title bar show.")
    Field(look, "Border opacity (%)", 50, function() return db.trackerEdgeAlpha or 100 end, function(v)
        db.trackerEdgeAlpha = math.max(0, math.min(100, math.floor(tonumber(v) or 100)))
        if ns.TrackerLook then ns.TrackerLook() end
    end, "0 to 100. Default 100. The thin line around the side list.")
    Toggle(look, "Grow upward (title bar at the bottom)", function() return db.trackerGrowUp end, function(v)
        db.trackerGrowUp = v and true or false
        if ns.TrackerLook then ns.TrackerLook() end
    end, "Newest request sits just above the title bar and the list grows up. Off: title bar on top, list grows down.")
    Sub(look, "OKS button")
    Toggle(look, "Show the OKS button", function() return not db.buttonHide end,
        function(v) if ns.ShowMinimapButton then ns.ShowMinimapButton(v) end end,
        "Left-click: side list. Right-click: full window. The number counts waiting requests.")
    Toggle(look, "Put it on the minimap", function() return db.buttonOnMinimap end,
        function(v) if ns.SetButtonOnMinimap then ns.SetButtonOnMinimap(v) end end)
    Opt(look, "buttonLocked", "Lock it in place")
    Field(look, "Button size", 50, function() return db.buttonSize or 24 end,
        function(v) if ns.SetButtonSize then ns.SetButtonSize(v) end end, "Pixels, 14 to 64. Default 24.")

    -- 6. Sound ----------------------------------------------------------------
    local snd = Section("Sound")
    Opt(snd, "sound", "Play a sound on a new request")
    local pick = Button(snd, ns.SoundName and ns.SoundName() or "Whisper", 170, nil)
    pick.text:SetWidth(160)
    pick:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pick:SetScript("OnClick", function(self, mouse)
        self:SetText(ns.CycleSound(mouse == "RightButton" and -1 or 1))
    end)
    pick:SetPoint("TOPLEFT", 4, snd.y - 4)
    Tooltip(pick, "Sound", "Left-click: next sound. Right-click: previous. Each click plays it.\n\nSounds marked LSM come from your other addons (EllesmereUI, ElvUI and others).")
    local play = Button(snd, "Play", 50, function() ns.PlayAlert() end)
    play:SetPoint("LEFT", pick, "RIGHT", 4, 0)
    snd.y = snd.y - 30
    Note(snd, "Click the sound name to step through the list.")

    -- Rescan, under the section list.
    local reset = Button(page, "Rescan spells", NAV_W, function()
        ns.Known.ScanSpells()
        ns.Print("Spellbook read again.")
    end)
    reset:SetPoint("TOPLEFT", LEFT, -32 - #sections * 28 - 12)
    Tooltip(reset, "Rescan spells", "Reads your portals and conjure spells again. Recipes load when you open the profession window.")

    Show(1)
    return page
end

-- Window -------------------------------------------------------------------

local TITLES = { "OKS Services: Requests", "OKS Services: Services", "OKS Services: Options", "OKS Services: History" }

local function Render()
    if not (frame and frame:IsShown()) then return end
    local tab = ns.DB().tab or 1
    if tab == 1 then RenderRequests() elseif tab == 2 then RenderServices()
    elseif tab == 4 then ns.History.Render() else RenderOptions() end
end

local function Build()
    frame = CreateFrame("Frame", "OKSServicesFrame", UIParent, ns.Style.TEMPLATE)
    frame:Hide()
    ns.Style.Flat(frame, unpack(ns.Style.BG))
    ns.Style.Shadow(frame, 8, 0.8)
    local size = ns.DB().size
    frame:SetSize(math.max(MIN_W, size and size[1] or W), math.max(MIN_H, size and size[2] or H))
    frame:SetPoint("CENTER")
    -- Resizable from the bottom-right corner; the lists show as many rows as fit.
    frame:SetResizable(true)
    if frame.SetResizeBounds then frame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    elseif frame.SetMinResize then frame:SetMinResize(MIN_W, MIN_H); frame:SetMaxResize(MAX_W, MAX_H) end
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 10)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        ns.DB().size = { math.floor(frame:GetWidth() + 0.5), math.floor(frame:GetHeight() + 0.5) }
        local p, _, rp, x, y = frame:GetPoint()
        ns.DB().pos = { p, rp, x, y }
    end)
    local function Fit()
        local h = frame:GetHeight() or H
        REQ_ROWS = math.max(3, math.min(REQ_MAX, math.floor((h - 70) / REQ_ROW_H)))
        SVC_ROWS = math.max(5, math.min(SVC_MAX, math.floor((h - 78) / SVC_ROW_H)))
    end
    frame:SetScript("OnSizeChanged", function()
        Fit()
        if pages then ns.Changed() end
    end)
    Fit()
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        ns.DB().pos = { p, rp, x, y }
    end)
    local pos = ns.DB().pos
    if pos then
        frame:ClearAllPoints()
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    tinsert(UISpecialFrames, "OKSServicesFrame")
    -- Title bar: name, tabs with a line under the open one, close at the right.
    local bar = CreateFrame("Frame", nil, frame, ns.Style.TEMPLATE)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", 0, 0)
    bar:SetHeight(26)
    ns.Style.Flat(bar, 0.04, 0.045, 0.05, 1)
    ns.Style.Edge(bar, { 0, 0, 0, 0.9 })
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() frame:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local p, _, rp, x, y = frame:GetPoint()
        ns.DB().pos = { p, rp, x, y }
    end)
    local icon = bar:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", 6, 0)
    icon:SetTexture("Interface\\Icons\\Spell_Arcane_PortalStormwind")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ui.title = Text(bar, "GameFontHighlight")
    ui.title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    ui.title:SetText("OKS Services")
    local close = ns.Style.IconButton(bar, "Interface\\Buttons\\UI-StopButton", function() frame:Hide() end, "Close this window.", "Close")
    close:SetPoint("RIGHT", -6, 0)
    ui.bar = bar

    pages = { BuildRequestsPage(frame), BuildServicesPage(frame), BuildOptionsPage(frame), ns.BuildHistoryPage(frame) }
    tabs = {}
    -- Shown in this order; History (page 4) sits before Options.
    local prev
    for _, i in ipairs({ 1, 2, 4, 3 }) do
        local label = ({ "Requests", "Services", "Options", "History" })[i]
        local t = ns.Style.Tab(ui.bar, label, function() ns.ShowTab(i) end)
        if not prev then t:SetPoint("LEFT", ui.title, "RIGHT", 18, -1)
        else t:SetPoint("LEFT", prev, "RIGHT", 2, 0) end
        tabs[i] = t
        prev = t
    end
    frame:SetScript("OnShow", function() ns.ShowTab(ns.DB().tab or 1) end)
    frame:RegisterEvent("BAG_UPDATE_DELAYED")
    frame:SetScript("OnEvent", Render)
    ns.OnChange(Render)
end

function ns.ShowTab(i)
    if not frame then Build() end
    ns.DB().tab = i
    for n, p in ipairs(pages) do p:SetShown(n == i) end
    for n, t in ipairs(tabs) do t:SetSelected(n == i) end
    Render()
end

-- `fromChat`: opened by a new request. Goes to the Requests tab but never
-- steals focus from a box you are typing in.
-- Helpers the side list (Tracker.lua) shares.
ns.UI = { ServiceLine = ServiceLine, Ask = Ask, RecipeLink = RecipeLink, WantsTrade = WantsTrade, LinkLabel = LinkLabel, Greet = Greet, Whisper = Whisper, Link = Link, HasLink = HasLink, Kick = Kick, Thank = Thank, ClassColor = ClassColor, Ago = Ago, STATUS_COLOR = STATUS_COLOR, Tooltip = Tooltip }

function ns.ShowPanel(fromChat)
    -- With the side list on, new requests show there instead of opening the big window.
    if fromChat and ns.DB().layout == "side" and ns.ShowTracker then return ns.ShowTracker() end
    if not frame then Build() end
    if fromChat then
        if frame:IsShown() then return end
        if InCombatLockdown() then return end
        ns.DB().tab = 1
    end
    frame:Show()
end

function ns.TogglePanel()
    if not frame then Build() end
    frame:SetShown(not frame:IsShown())
end
