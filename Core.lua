-- Core.lua: settings, the chat scan, invites and the request list.
local ADDON, ns = ...

local PREFIX = "|cffffd100OKS|r |cff69ccf0Services|r: "
local MAX_REQUESTS = 60

-- Channels you can scan. Numbered channels (General, Trade, LookingForGroup
-- and any custom ones) are added to the Options tab the first time a line
-- from them is seen.
ns.CHAT_EVENTS = {
    CHAT_MSG_CHANNEL = "CHANNEL",
    CHAT_MSG_SAY = "SAY",
    CHAT_MSG_YELL = "YELL",
    CHAT_MSG_WHISPER = "WHISPER",
    CHAT_MSG_GUILD = "GUILD",
    CHAT_MSG_OFFICER = "GUILD",
    CHAT_MSG_PARTY = "PARTY",
    CHAT_MSG_PARTY_LEADER = "PARTY",
    CHAT_MSG_RAID = "RAID",
    CHAT_MSG_RAID_LEADER = "RAID",
    CHAT_MSG_EMOTE = "EMOTE",
}
ns.FIXED_SOURCES = {
    { key = "SAY", label = "Say" },
    { key = "YELL", label = "Yell" },
    { key = "WHISPER", label = "Whispers" },
    { key = "GUILD", label = "Guild" },
    { key = "PARTY", label = "Party" },
    { key = "RAID", label = "Raid" },
    { key = "EMOTE", label = "Emotes" },
}
local CHANNEL_DEFAULT_OFF = { LocalDefense = true, WorldDefense = true, GuildRecruitment = true }

local DEFAULTS = {
    enabled = true,          -- scan chat at all
    autoInvite = true,       -- master switch for invites; each service also has its own
    requireAsk = true,       -- a line must have a request word (LF, WTB, need, anyone, ?) unless it is a whisper
    askWords = "lf, looking for, wtb, need, needs, needed, anyone, anybody, someone, somebody, pls, plz, please, buy, buying, want, sell me, can i get, can someone, can anyone",
    ignoreWords = "lfw, lf work, looking for work, wts, wtt, selling, offering, lfg, recruiting, recruit, guild, pst, whisper me, whisper for, w me, msg me, pm me, hit me up, your mats, ur mats, own mats, tips, tips appreciated, free, open for, all cities, any city, porting, portals to, ports to",
    wordsVersion = 2,
    sources = { SAY = true, YELL = true, WHISPER = true, GUILD = true, PARTY = true, RAID = false, EMOTE = false },
    channels = {},           -- [channel base name] = true/false
    prices = {},             -- [recipe id] = your fee in gold for that recipe
    elsewhereLine = "I can teleport to where you are.",   -- added to the Link line when they are in another town
    bop = {},                -- [recipe id] = gold you ask for your own BoP mats in that recipe
    bopLine = "%s: {bop} for the BoP mats + optional tip.",       -- BoP mats price, no fee
    feeLine = "%s: bring the mats, + {fee} fee.",   -- whisper line when what they ask has a fee
    hideOutside = false,     -- hide the side list and button when not resting (outside cities and inns)
    partyFollow = true,      -- read party/raid chat of listed players in your group as follow-ups
    noInvite = {},           -- [source key or channel name] = true: listed, never auto-invited
    cooldown = 120,          -- seconds before the same player is invited again
    keepMinutes = 15,        -- requests older than this drop off the list
    layout = "window",       -- "side": requests show in the narrow side list (Tracker.lua)
    showOnRequest = true,    -- open the panel when a new request comes in
    sound = true,
    skipHereCity = true,     -- skip portal requests to the city you are in
    skipInstances = true,    -- no scanning inside dungeons and raids (chat is hidden there anyway)
    convertToRaid = false,   -- turn a full party into a raid to invite more
    markSelf = 0,            -- raid mark put on you when you lead a group (0: none, 3: purple diamond)
    whisper = "Hi! Invite sent for %s, come find me.",
    -- Whisper button text per service (%s = what they asked for). Empty: the line above.
    whispers = {
        portal = "Hi! Portal to %s, invite sent. Come find me.",
        portalAny = "Hi! Where do you want to go?",
        water = "Hi! Invite sent for water, how many do you need?",
        food = "Hi! Invite sent for food, how many do you need?",
        enchanting = "Hi! I can do %s, bring your mats.",
        enchAny = "Hi! Which enchant do you need?",
        tailoring = "Hi! I can make %s, bring your mats.",
        tailorAny = "Hi! What do you need made?",
    },
    greet = "Hi!",
    greetOnJoin = false,     -- greet by itself when someone you invited joins
    greetSkipMin = 5,        -- no automatic greeting when you wrote to them in the last N minutes (0: always greet)
    presets = {},            -- { name, data }: named Services setups (Presets.lua); activePreset = name
    ignored = {},            -- [name lowercase] = name: never listed from public chat (other enchanters, mages)
    menuOn = true,           -- answer "!enchants", "!mats", "!enchant" whispers (Menu.lua)
    menuHide = true,         -- keep the "!" whispers and their answers out of your chat
    menuOwnMats = true,      -- the order answer offers your own materials
    -- menuOrderText: your own order answer ({enchant} = the link); nil = automatic
    advertTrade = true,      -- adverts (Yell button) go to the Trade channel; false = /yell
    advertEvery = 2,         -- advert reminder: minutes between glows of the Yell button
    greetParty = false,      -- Hi button: party chat instead of a whisper once they are in your group
    yellEnch = "Enchanter here! All free, tips welcome. Whisper me what you need.",
    yellPort = "Mage portals to all cities and free water! Tips welcome. Whisper me \"port\" and the city, or \"water\".",
    quickReplies = "What do you need?; Whatever you want, all free, tips welcome!; Bring your mats and come to me.; Invite sent, accept please.",
    muteMinutes = 5,         -- a removed request stays hidden this long if they repeat it
    thanks = "Thanks {name}, have fun!",
    thankKick = false,
    thankRemove = false,
    history = {},            -- History tab log (History.lua)
    histPeriod = 2,
    histFilter = "all",
    sureOnly = false,        -- auto-invite only clear asks ("LF", "need", "WTB", whispers); others wait for your click
    autoJoin = true,         -- auto-invite found them already in a group and you are solo: ask to join theirs
    wrongCityKick = true,
    travelGroups = {},       -- ["portal"|"water"|"food"] = true: same, for a whole service
    travelRecipes = {},      -- [recipe id] = true: you go to them, no wrong city kick    -- when you are in a city: kick a new member who is somewhere else
    wrongCityMsg = "Sorry, I am in {city}.",
    clickInvite = false,     -- set when the game blocks invites from chat: invite with the panel button only
    services = {
        portal = { on = true, invite = true, cities = {}, anyCity = true },
        water = { on = true, invite = true },
        food = { on = true, invite = true },
        enchanting = { on = true, invite = true, bestOnly = true, hideGrey = false, showOther = false },
        enchAny = { on = true, invite = true },
        tailoring = { on = true, invite = true, bestOnly = true, hideGrey = true },
        tailorAny = { on = true, invite = true },
        custom = { on = true, invite = true },
    },
    collapsed = { enchanting = true, tailoring = true },  -- recipe lists folded on the Services tab
    serviceKeys = {},        -- [portal|water|food] = your extra words, comma separated
    recipeOff = {},          -- [recipeID] = true when you switched a recipe off
    recipeOn = {},           -- [recipeID] = true when you switched on one that starts off (rods, oils)
    recipeKeys = {},         -- [recipeID] = "your own words, comma separated"
    custom = {},             -- { label, keys, on }
    debug = false,
}

function ns.Print(fmt, ...)
    print(PREFIX .. (select("#", ...) > 0 and fmt:format(...) or fmt))
end

function ns.Debug(fmt, ...)
    if OKSServicesDB and OKSServicesDB.debug then ns.Print("|cff888888" .. fmt .. "|r", ...) end
end

function ns.DB() return OKSServicesDB end

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

function ns.CharDB()
    local db = OKSServicesDB
    db.chars = db.chars or {}
    local key = CharKey()
    local c = db.chars[key]
    if not c then
        c = {}
        db.chars[key] = c
    end
    c.recipes = c.recipes or {}
    c.portals = c.portals or {}
    return c
end

local function Fill(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then
            if type(v) == "table" then
                dst[k] = {}
                Fill(dst[k], v)
            else
                dst[k] = v
            end
        elseif type(v) == "table" and type(dst[k]) == "table" then
            Fill(dst[k], v)
        end
    end
end

local function InitDB()
    if type(OKSServicesDB) ~= "table" then OKSServicesDB = {} end
    -- 0.1.0 counted "lfw" (looking for work, a seller) as a request word: reset the word lists.
    if (OKSServicesDB.wordsVersion or 1) < DEFAULTS.wordsVersion then
        OKSServicesDB.askWords, OKSServicesDB.ignoreWords = nil, nil
        OKSServicesDB.wordsVersion = DEFAULTS.wordsVersion
    end
    -- 0.4.10: the wrong city whisper says where you are.
    if OKSServicesDB.wrongCityMsg == "Sorry, wrong city." then OKSServicesDB.wrongCityMsg = nil end
    -- 0.4.15: "only clear asks" starts off (0.4.14 had it on).
    if not OKSServicesDB.sureOnlyReset then OKSServicesDB.sureOnly = false; OKSServicesDB.sureOnlyReset = true end
    Fill(OKSServicesDB, DEFAULTS)
end

-- Listeners: the panel redraws when anything changes.
local listeners = {}
function ns.OnChange(fn) listeners[#listeners + 1] = fn end
local changeQueued = false
function ns.Changed()
    ns.servicesCache = nil
    ns.servicesAllCache = nil
    if changeQueued then return end
    changeQueued = true
    C_Timer.After(0, function()
        changeQueued = false
        for _, fn in ipairs(listeners) do pcall(fn) end
    end)
end

-- The services you offer, ready for Match.Find --------------------------------

-- How much an enchant gives, from its tooltip text ("... Agility by 7").
-- nil until the game has the text loaded.
local amountCache = {}
local function EnchantAmount(id)
    if amountCache[id] then return amountCache[id] end
    local get = (C_Spell and C_Spell.GetSpellDescription) or GetSpellDescription
    if not get then return nil end
    local ok, text = pcall(get, id)
    if not ok or type(text) ~= "string" or (issecretvalue and issecretvalue(text)) or text == "" then
        if C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, id) end
        return nil
    end
    local n = tonumber(text:match("by (%d+)") or text:match("%+(%d+)") or text:match("(%d+)"))
    amountCache[id] = n
    return n
end

local function RecipeLabel(group, name)
    if group == "enchanting" then return (name:gsub("^Enchant ", "")) end
    return name
end

-- A recipe that does not start with "Enchant" (rods, oils, wands) starts off,
-- since nobody asks for those in trade.
function ns.RecipeOn(group, id, name)
    local db = ns.DB()
    if db.recipeOff[id] then return false end
    return true
end

-- The recipes a profession offers after its filters: best rank of each enchant
-- only, no grey (trivial) recipes, no rods/oils/wands unless asked for.
function ns.VisibleRecipes(group, matching)
    local s = ns.DB().services[group]
    local recipes = ns.CharDB().recipes[group] or {}
    local best = {}
    local ids = {}
    for id, r in pairs(recipes) do
        local other = group == "enchanting" and not r.name:find("^Enchant ")
        -- Grey recipes are hidden from the list only: they still match chat.
        local keep = not (other and not s.showOther) and not (s.hideGrey and r.trivial and not matching)
        if keep and s.bestOnly then
            local fam, rank = ns.Match.Family(group, r.name)
            if fam then
                local b = best[fam]
                if b and b.rank >= rank then
                    keep = false
                else
                    best[fam] = { rank = rank, id = id }
                end
            end
        end
        if keep then ids[#ids + 1] = id end
    end
    local out = {}
    for _, id in ipairs(ids) do
        local fam = s.bestOnly and ns.Match.Family(group, recipes[id].name)
        if not fam or best[fam].id == id then out[#out + 1] = id end
    end
    -- Profession window order: by category (slot), then as the window lists them.
    table.sort(out, function(a, b)
        local ra, rb = recipes[a], recipes[b]
        local ca, cb = ns.RecipeCategory(group, ra), ns.RecipeCategory(group, rb)
        if ca ~= cb then
            local oa, ob = ra.catOrder or 999, rb.catOrder or 999
            if oa ~= ob then return oa < ob end
            return ca < cb
        end
        if ra.order and rb.order and ra.order ~= rb.order then return ra.order < rb.order end
        return ra.name < rb.name
    end)
    return out
end

-- The group a recipe is listed under: the profession window's category, or
-- for enchants scanned before that, the slot from the name ("Boots").
function ns.RecipeCategory(group, r)
    if r.cat and r.cat ~= "" then return r.cat end
    if group == "enchanting" then
        local slot = r.name:match("^Enchant ([^%-]+) %- ")
        if slot then return strtrim(slot) end
    end
    return "Other"
end

-- all = true: every recipe you know, also the ones switched off (by hand or
-- by a preset). Used for people already in your group.
function ns.Services(all)
    if all and ns.servicesAllCache then return ns.servicesAllCache end
    if not all and ns.servicesCache then return ns.servicesCache end
    local db, c = ns.DB(), ns.CharDB()
    local s = db.services
    local out = { recipes = {}, custom = {} }
    if s.portal.on then
        local cities = {}
        for _, city in ipairs(ns.Known.Cities()) do
            -- A city is on when you switched it on, or by default when you know the portal.
            local v = s.portal.cities[city]
            if v == nil then v = ns.Known.PortalDefault(city) end
            cities[city] = v
        end
        out.portal = { cities = cities, anyCity = s.portal.anyCity }
        ns.Match.SetCities(ns.Known.Cities())
    end
    out.water = s.water.on
    out.food = s.food.on
    -- Your extra words for portals, water and food (Services tab, Words).
    local extra = db.serviceKeys or {}
    out.portalRules = extra.portal and ns.Match.RulesFromText(extra.portal) or nil
    out.waterRules = extra.water and ns.Match.RulesFromText(extra.water) or nil
    out.foodRules = extra.food and ns.Match.RulesFromText(extra.food) or nil
    out.enchAny = s.enchAny.on
    out.tailorAny = s.tailorAny.on
    for _, group in ipairs({ "enchanting", "tailoring" }) do
        if s[group].on or all then
            for _, id in ipairs(ns.VisibleRecipes(group, true)) do
                local r = c.recipes[group][id]
                if all or ns.RecipeOn(group, id, r.name) then
                    local entry = { id = id, group = group, label = RecipeLabel(group, r.name), spell = id, item = r.item }
                    local keys = db.recipeKeys[id]
                    if keys and strtrim(keys) ~= "" then
                        entry.rules = ns.Match.RulesFromText(keys)
                    elseif group == "enchanting" then
                        entry.rules = ns.Match.EnchantRules(r.name)
                        if not entry.rules then entry.phrase = ns.Match.ItemPhrase(r.name) end
                        local _, rank = ns.Match.Family(group, r.name)
                        entry.rank = rank
                        entry.amount = EnchantAmount(id)
                        if entry.rules then
                            entry.effect = {}
                            for i, t in ipairs(entry.rules[1]) do
                                if not ns.Match.IsSlot(t) then entry.effect[t] = true end
                            end
                        end
                    else
                        entry.phrase = ns.Match.ItemPhrase(r.name)
                    end
                    out.recipes[#out.recipes + 1] = entry
                end
            end
        end
    end
    if s.custom.on then
        for i, cs in ipairs(db.custom) do
            if cs.on ~= false and cs.keys and cs.keys ~= "" then
                out.custom[#out.custom + 1] = { index = i, label = cs.label or ("Custom " .. i), rules = ns.Match.RulesFromText(cs.keys) }
            end
        end
    end
    ns.Match.SetWords(db.askWords, db.ignoreWords)
    if all then ns.servicesAllCache = out else ns.servicesCache = out end
    return out
end

-- Does this service send an invite?
local function GroupInvites(group)
    local s = ns.DB().services
    if group == "portal" then return s.portal.invite end
    local g = s[group]
    return g and g.invite
end

-- Fees ---------------------------------------------------------------------
-- Your price per recipe (Services tab, Fee column), in gold. "2.5" = 2g 50s.
function ns.FeeOf(id)
    local db = ns.DB()
    local v = db and db.prices and tonumber(db.prices[id])
    if v and v > 0 then return v end
end

-- What you ask for your own BoP mats in a recipe (right-click the Fee button).
function ns.BopOf(id)
    local db = ns.DB()
    local v = db and db.bop and tonumber(db.bop[id])
    if v and v > 0 then return v end
end

-- "15g fee" (fee, with any BoP mats price added), "10g BoP mats"; nil when free.
function ns.CostText(fee, bop)
    if fee and fee > 0 then return ns.FeeText(fee + (bop or 0)) .. " fee" end
    local b = ns.FeeText(bop)
    if b then return b .. " BoP mats" end
end

function ns.FeeText(gold)
    if not gold or gold <= 0 then return nil end
    local g = math.floor(gold)
    local sv = math.floor((gold - g) * 100 + 0.5)
    if g > 0 and sv > 0 then return g .. "g " .. sv .. "s" end
    if g > 0 then return g .. "g" end
    return sv .. "s"
end

-- Fee and BoP mats price for everything a request matched, each summed.
function ns.ReqParts(req)
    local fee, bop = 0, 0
    for _, f in ipairs(req.found or {}) do
        local id = f.spell or (type(f.id) == "string" and tonumber(f.id:match("^recipe:(%d+)$")))
        local a, b = id and ns.FeeOf(id), id and ns.BopOf(id)
        -- Custom services (librams...) keep their prices on the entry itself.
        local ci = type(f.id) == "string" and tonumber(f.id:match("^custom:(%d+)$"))
        local cs = ci and ns.DB().custom[ci]
        if cs then
            if tonumber(cs.price) and tonumber(cs.price) > 0 then a = tonumber(cs.price) end
            if tonumber(cs.bop) and tonumber(cs.bop) > 0 then b = tonumber(cs.bop) end
        end
        fee, bop = fee + (a or 0), bop + (b or 0)
    end
    return fee, bop
end

-- Everything they pay for a request (fee + BoP mats); nil when nothing has a price.
function ns.ReqFee(req)
    local fee, bop = ns.ReqParts(req)
    if fee + bop > 0 then return fee + bop end
end

-- Head and leg enchants from librams (not a profession): added as custom
-- services from the Services tab, each with its own words and fee.
ns.LIBRAMS = {
    { "Arcanum of Focus", "libram focus, arcanum focus, focus head, focus helm, focus legs" },
    { "Arcanum of Protection", "libram protection, arcanum protection" },
    { "Arcanum of Rapidity", "libram rapidity, arcanum rapidity, rapidity head, rapidity helm, rapidity legs" },
    { "Lesser Arcanum of Constitution", "libram constitution, arcanum constitution" },
    { "Lesser Arcanum of Resilience", "libram resilience, arcanum resilience" },
    { "Lesser Arcanum of Rumination", "libram rumination, arcanum rumination" },
    { "Lesser Arcanum of Tenacity", "libram tenacity, arcanum tenacity" },
    { "Lesser Arcanum of Voracity", "libram voracity, arcanum voracity" },
}
function ns.AddLibrams()
    local db, have, n = ns.DB(), {}, 0
    for _, c in ipairs(db.custom) do if c.label then have[c.label:lower()] = true end end
    for _, l in ipairs(ns.LIBRAMS) do
        if not have[l[1]:lower()] then
            table.insert(db.custom, { label = l[1], keys = l[2], on = false })
            n = n + 1
        end
    end
    ns.Changed()
    return n
end

-- Requests -----------------------------------------------------------------

ns.requests = {}       -- newest first: { key, name, full, guid, class, source, text, found, time, status }
local byKey = {}
local lastInvite = {}  -- [name] = time of our last invite

local function ShortName(full) return Ambiguate(full, "none") end

local function ClassOf(guid)
    if type(guid) ~= "string" or guid == "" or issecretvalue(guid) then return end
    local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
    if ok and type(class) == "string" and not issecretvalue(class) then return class end
end

function ns.InGroup(name)
    return UnitInParty(name) or UnitInRaid(name)
end

local function SetStatus(req, status)
    req.status = status
    ns.Changed()
end

function ns.FindRequest(name)
    return byKey[(name or ""):lower()]
end

local function Trim()
    local cutoff = time() - ns.DB().keepMinutes * 60
    for i = #ns.requests, 1, -1 do
        local r = ns.requests[i]
        if i > MAX_REQUESTS or (r.time < cutoff and not ns.InGroup(r.name)) then
            byKey[r.key] = nil
            table.remove(ns.requests, i)
        end
    end
end

-- Requests you removed: [key] = { till, text, ids }. The same player saying the
-- same thing again (or asking for the same things) stays hidden until `till`.
local muted = {}

local function PlainText(text)
    return (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):lower():gsub("%s+", " ")
end

local function IdSet(found)
    local ids = {}
    for _, f in ipairs(found or {}) do ids[#ids + 1] = f.id end
    table.sort(ids)
    return table.concat(ids, ",")
end

function ns.RemoveRequest(req)
    for i, r in ipairs(ns.requests) do
        if r == req then table.remove(ns.requests, i) break end
    end
    byKey[req.key] = nil
    local mins = tonumber(ns.DB().muteMinutes) or 5
    if mins > 0 then
        muted[req.key] = { till = time() + mins * 60, text = PlainText(req.firstText or req.text), ids = IdSet(req.found) }
    end
    ns.Changed()
end

-- Ignore list: players whose public chat lines are never listed (other
-- enchanters and mages advertising). Their whispers to you still count.
function ns.Ignore(name)
    name = strtrim(name or ""):gsub("%-.*$", "")
    if name == "" then return end
    local db = ns.DB()
    db.ignored[name:lower()] = name
    local req = byKey[name:lower()]
    if req then
        for i, r in ipairs(ns.requests) do
            if r == req then table.remove(ns.requests, i) break end
        end
        byKey[req.key] = nil
    end
    ns.Print("%s is ignored: their chat lines will not be listed. Undo: /svc unignore %s", name, name)
    ns.Changed()
end

function ns.Unignore(name)
    name = strtrim(name or ""):gsub("%-.*$", "")
    local db = ns.DB()
    if db.ignored[name:lower()] then
        db.ignored[name:lower()] = nil
        ns.Print("%s is no longer ignored.", name)
    else
        ns.Print("%s was not on the ignore list.", name)
    end
    ns.Changed()
end

-- The x button: click removes the card, right-click or shift-click also ignores the player.
function ns.RemoveClick(req, button)
    if button == "RightButton" or (IsShiftKeyDown and IsShiftKeyDown()) then return ns.Ignore(req.name) end
    ns.RemoveRequest(req)
end

local function IsMuted(key, text, found)
    local m = muted[key]
    if not m then return false end
    if time() > m.till then muted[key] = nil return false end
    return PlainText(text) == m.text or IdSet(found) == m.ids
end

function ns.ClearRequests()
    wipe(ns.requests)
    wipe(byKey)
    ns.Changed()
end

-- Invites ------------------------------------------------------------------

local function CanInviteNow()
    if not IsInGroup() then return true end
    if not (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then return false, "Not leader" end
    if not IsInRaid() and GetNumGroupMembers() >= 5 then
        if ns.DB().convertToRaid and UnitIsGroupLeader("player") then
            local convert = (C_PartyInfo and C_PartyInfo.ConvertToRaid) or ConvertToRaid
            if convert and pcall(convert) then return true end
        end
        return false, "Group full"
    end
    if IsInRaid() and GetNumGroupMembers() >= 40 then return false, "Raid full" end
    return true
end

-- Sends the invite. `byHand` is true for the panel button.
function ns.Invite(req, byHand)
    if ns.InGroup(req.name) then return SetStatus(req, "In group") end
    local ok, why = CanInviteNow()
    if not ok then return SetStatus(req, why) end
    local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    ns.inviting = req.name
    local called, err = pcall(invite, req.full)
    ns.inviting = nil
    if not called then
        ns.Debug("invite error: %s", tostring(err))
        return SetStatus(req, "Error")
    end
    lastInvite[req.key] = time()
    req.invited = time()
    -- Invited by your own click: no wrong city check for them (you chose to).
    req.byHand = byHand and true or nil
    SetStatus(req, "Invited")
end

-- Asks to join their group (they are already in one). From a click only.
function ns.RequestJoin(req, auto)
    local fail = auto and "In a group" or "Error"   -- automatic try failed: the Join button is still there
    local ask = (C_PartyInfo and C_PartyInfo.RequestInviteFromUnit) or RequestInviteFromUnit
    if not ask then return SetStatus(req, fail) end
    local ok = pcall(ask, req.full)
    SetStatus(req, ok and "Join asked" or fail)
end

-- The Invite button: invite them, or ask to join their group once the game
-- said they are already in one.
function ns.InviteOrJoin(req)
    if req.status == "In a group" then return ns.RequestJoin(req) end
    ns.Invite(req, true)
end

function ns.InviteLabel(req)
    if ns.InGroup(req.name) then return "Kick" end
    if req.status == "In a group" then return "Join" end
    return "Invite"
end

-- Pause (side list bar, /svc pause): requests are still listed, but nothing is
-- done on its own: no invite, no greeting, no wrong city kick, no menu answers.
function ns.Paused() local db = ns.DB(); return db and db.paused and true or false end
function ns.SetPaused(on)
    ns.DB().paused = on and true or false
    ns.Print(on and "Paused: requests are listed, nothing is done automatically." or "Running again.")
    ns.Changed()
end

local function AutoInvite(req)
    local db = ns.DB()
    if db.paused then
        if req.status == "New" then SetStatus(req, "Paused") end
        return
    end
    if not db.autoInvite or db.clickInvite then return end
    local wants, noCity = false, false
    for _, f in ipairs(req.found) do
        -- "Portal" with no city named is often a question ("is there a tip for
        -- mage TP?"): never an invite. It stays listed, and a whisper back that
        -- names a city invites them then.
        if f.id == "portal:any" then noCity = true
        elseif GroupInvites(f.group) then wants = true end
    end
    if not wants and noCity then
        if req.status == "New" then SetStatus(req, "No city") end
        return
    end
    -- Their service has its Auto-invite switch off (Services tab): say so on
    -- the card, so it does not look like a missed invite.
    if not wants then
        if req.status == "New" then SetStatus(req, "Manual") end
        return
    end
    -- A whisper naming an enchant you only have in another strength: your call.
    if req.close then
        if req.status == "New" then SetStatus(req, "Not exact") end
        return
    end
    -- Auto-invite is switched off for the channel they asked in (Options, Channels).
    if req.srcKey and db.noInvite and db.noInvite[req.srcKey] then
        if req.status == "New" then SetStatus(req, "Manual") end
        return
    end
    if ns.InGroup(req.name) then return SetStatus(req, "In group") end
    -- They ask for several enchants and you do not have all of them: no invite.
    if req.missing then
        if req.status == "New" then SetStatus(req, "Not all") end
        return
    end
    if db.sureOnly and not req.sure then
        if req.status == "New" then SetStatus(req, "Not sure") end
        return
    end
    local last = lastInvite[req.key]
    if last and time() - last < db.cooldown then
        if req.status == "New" then SetStatus(req, "Invited before") end
        return
    end
    req.autoInvited = true
    ns.Invite(req, false)
end

-- Yell ----------------------------------------------------------------------
-- Your advert for enchanting or portals, in /yell. The game only lets a yell
-- go out from a click or key press, so this runs from a button or /svc yell.
-- The Trade channel's number, or nil when you are not in it (outside cities).
local function TradeChannel()
    if not GetChannelName then return nil end
    for i = 1, 20 do
        local id, name = GetChannelName(i)
        if type(name) == "string" and not (issecretvalue and issecretvalue(name)) and name:lower():find("^trade") then return id end
    end
end

-- Profession links in adverts: {ench} / {enchanting} and {tailor} / {tailoring}
-- become your clickable [Enchanting] / [Tailoring] link, saved the last time
-- you opened that profession window (Known.lua). Not saved yet = plain word.
local PROF_TOKENS = {
    ench = { "enchanting", "Enchanting" }, enchanting = { "enchanting", "Enchanting" },
    tailor = { "tailoring", "Tailoring" }, tailoring = { "tailoring", "Tailoring" },
}

function ns.AdvertText(text)
    local links = (ns.CharDB() or {}).profLinks or {}
    local missing
    text = (text or ""):gsub("{(%a+)}", function(word)
        local t = PROF_TOKENS[word:lower()]
        if not t then return nil end
        local link = links[t[1]]
        if link then return link end
        missing = t[2]
        return t[2]
    end)
    return text, missing
end

-- Timed reminder: every few minutes (Options, Messages) the Yell buttons glow
-- and your alert sound plays; one click on Yell (or your key, or /svc ad)
-- then posts it. The game does not let an addon post by itself, so a click
-- or key press is always the last step. Off at every login.
ns.advert = { kind = nil, due = 0, ready = false, buttons = {} }

function ns.AdvertEvery()
    return math.max(1, tonumber(ns.DB().advertEvery) or 2)
end

function ns.SetAdvertGlow(on)
    for _, b in ipairs(ns.advert.buttons) do
        if b.adGlow then
            if on then b.adGlow:Show(); b.adAnim:Play() else b.adAnim:Stop(); b.adGlow:Hide() end
        end
    end
end

-- A Yell button that glows when the reminder is due.
function ns.AddAdvertButton(b)
    local g = b:CreateTexture(nil, "BACKGROUND", nil, -1)
    g:SetPoint("TOPLEFT", -3, 3)
    g:SetPoint("BOTTOMRIGHT", 3, -3)
    g:SetColorTexture(1, 0.82, 0, 0.45)
    g:Hide()
    local anim = g:CreateAnimationGroup()
    anim:SetLooping("BOUNCE")
    local fade = anim:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.25)
    fade:SetDuration(0.6)
    b.adGlow, b.adAnim = g, anim
    local list = ns.advert.buttons
    list[#list + 1] = b
    if ns.advert.ready then ns.SetAdvertGlow(true) end
end

-- Starts (kind "ench"/"port") or stops (nil) the reminder.
function ns.SetAdvertTimer(kind)
    local a = ns.advert
    a.kind, a.ready = kind, false
    a.due = time() + ns.AdvertEvery() * 60
    ns.SetAdvertGlow(false)
    if kind then
        ns.Print("Advert reminder on: every %d min the Yell button glows; click it (or /svc ad) to post.", ns.AdvertEvery())
    end
end

local function AdvertSent()
    local a = ns.advert
    a.ready = false
    a.due = time() + ns.AdvertEvery() * 60
    ns.SetAdvertGlow(false)
end

if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(1, function()
        local a = ns.advert
        if not a.kind or not OKSServicesDB then return end
        -- Only in a city or inn, and not on a flight path: outside it waits,
        -- and a glow that was already on goes out until you are back.
        local away = (IsResting and not IsResting()) or (UnitOnTaxi and UnitOnTaxi("player"))
        if a.ready then
            if away then a.ready = false; ns.SetAdvertGlow(false) end
            return
        end
        if away or time() < a.due then return end
        -- Not while fighting or inside a dungeon: it waits until you are out.
        if UnitAffectingCombat and UnitAffectingCombat("player") then return end
        if IsInInstance and IsInInstance() then return end
        a.ready = true
        ns.SetAdvertGlow(true)
        if ns.PlayAlert then ns.PlayAlert() end
        ns.Print("Time for your %s advert: click Yell (or /svc ad).", a.kind == "port" and "portals" or "enchanting")
    end)
end

-- Your advert in Trade or as a yell. where: "trade", "yell" or nil (your setting).
-- Both need a click behind them (button, menu, key or macro).
function ns.Yell(kind, where)
    local db = ns.DB()
    local raw = kind == "port" and db.yellPort or db.yellEnch
    if not raw or strtrim(raw) == "" then return end
    local text, missing = ns.AdvertText(raw)
    if #text > 255 then
        return ns.Print("Your advert is %d letters long with its links; chat takes 255. Shorten it in Options, Messages.", #text)
    end
    if missing then
        ns.Print("Open your %s window once so the addon can save its link. Sent as plain text this time.", missing)
    end
    where = where or (db.advertTrade and "trade" or "yell")
    local send = ns.SendChat
    if where == "trade" then
        local id = TradeChannel()
        if not id then return ns.Print("You are not in the Trade channel here (only in cities).") end
        local ok = send and pcall(send, text, "CHANNEL", nil, id)
        if not ok and ChatFrame_OpenChat then ChatFrame_OpenChat("/" .. id .. " " .. text) end
        AdvertSent()
        return
    end
    local ok = send and pcall(send, text, "YELL")
    if not ok and ChatFrame_OpenChat then ChatFrame_OpenChat("/y " .. text) end
    AdvertSent()
end

-- Left click on a Yell button: the due advert when it glows, else the menu.
function ns.YellClick(owner)
    if ns.advert.ready and ns.advert.kind then return ns.Yell(ns.advert.kind) end
    ns.YellMenu(owner)
end

-- Key binding (Options, Key Bindings, AddOns, OKS Services) and /svc ad.
function OKSServices_Advert()
    ns.Yell(ns.advert.kind or "ench")
end
BINDING_HEADER_OKSSERVICES = "OKS Services"
BINDING_NAME_OKSSERVICES_ADVERT = "Post your advert"

function ns.YellMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu and owner) then return ns.Yell("ench") end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Trade")
        root:CreateButton("Enchanting", function() ns.Yell("ench", "trade") end)
        root:CreateButton("Portals and water", function() ns.Yell("port", "trade") end)
        root:CreateTitle("Yell")
        root:CreateButton("Enchanting", function() ns.Yell("ench", "yell") end)
        root:CreateButton("Portals and water", function() ns.Yell("port", "yell") end)
        local where = ns.DB().advertTrade and "Trade" or "yell"
        root:CreateTitle(("Remind me every %d min (%s)"):format(ns.AdvertEvery(), where))
        local function Is(k) return function() return ns.advert.kind == k end end
        local function Set(k) return function()
            ns.SetAdvertTimer(k)
            if k then ns.Yell(k) end
        end end
        if root.CreateRadio then
            root:CreateRadio("Off", Is(nil), Set(nil))
            root:CreateRadio("Enchanting", Is("ench"), Set("ench"))
            root:CreateRadio("Portals and water", Is("port"), Set("port"))
        else
            root:CreateButton("Off", Set(nil))
            root:CreateButton("Enchanting", Set("ench"))
            root:CreateButton("Portals and water", Set("port"))
        end
    end)
end

-- Wrong city -----------------------------------------------------------------
-- When you stand in a city and someone you invited joins from somewhere else,
-- they are kicked and get your "wrong city" whisper. Unknown zone = left alone.

local function Clean(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

local function BaseName(n)
    return type(n) == "string" and (n:match("^([^%-]+)") or n):lower() or nil
end

-- The party/raid unit of a request. Matches by GUID first, then by name
-- without the realm (chat writes "Name-Realm", the group may say "Name" or
-- a realm spelled differently).
local function UnitFor(req)
    local raid = IsInRaid and IsInRaid()
    local n = raid and 40 or 4
    local want = BaseName(req.name) or BaseName(req.full)
    for i = 1, n do
        local unit = (raid and "raid" or "party") .. i
        if UnitExists(unit) then
            local guid = UnitGUID and Clean(UnitGUID(unit))
            if guid and req.guid and guid == req.guid then return unit, i end
            local name = Clean((UnitName(unit)))
            if name and BaseName(name) == want then return unit, i end
            if UnitIsUnit then
                local ok, same = pcall(UnitIsUnit, unit, req.full)
                if ok and Clean(same) then return unit, i end
            end
        end
    end
    -- The game hid every name: if they are the only other member, it is them.
    if not raid and UnitExists("party1") and not UnitExists("party2") and ns.InGroup(req.name) then
        return "party1", 1
    end
end

local function MapOf(unit)
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
    local ok, id = pcall(C_Map.GetBestMapForUnit, unit)
    id = ok and Clean(id) or nil
    if type(id) ~= "number" then return nil end
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    return id, info and Clean(info.name)
end

-- World position (x, y, continent) or nil when the game hides it.
local function PosOf(unit)
    if not UnitPosition then return nil end
    local ok, y, x, _, inst = pcall(UnitPosition, unit)
    if not ok then return nil end
    y, x, inst = Clean(y), Clean(x), Clean(inst)
    if type(x) ~= "number" or type(y) ~= "number" then return nil end
    return x, y, inst
end

local NEAR = 700   -- yards: farther than this from you is not in your city

function ns.UnitOf(req) return UnitFor(req) end

-- true = same place, false = somewhere else, nil = cannot tell yet.
-- Also returns how it decided and where they are, for /svc where.
function ns.SameZone(req)
    local unit, index = UnitFor(req)
    if not unit then return nil, "not in your group yet" end
    local myId, myName = MapOf("player")
    local id, name = MapOf(unit)
    if myId and id then return myId == id or (myName ~= nil and myName == name), "map", name or tostring(id) end
    if IsInRaid and IsInRaid() and GetRaidRosterInfo then
        local zone = Clean(select(7, GetRaidRosterInfo(index)))
        local here = Clean(GetRealZoneText and GetRealZoneText())
        if type(zone) == "string" and zone ~= "" and type(here) == "string" and here ~= "" then return zone == here, "raid list", zone end
    end
    -- No map for them: compare positions (another continent, or far away).
    local x1, y1, i1 = PosOf("player")
    local x2, y2, i2 = PosOf(unit)
    if x1 and x2 then
        if i1 and i2 and i1 ~= i2 then return false, "position", "another continent" end
        local d = math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
        return d <= NEAR, "position", ("%d yards away"):format(d)
    end
    if UnitIsVisible and Clean(UnitIsVisible(unit)) then return true, "in sight", "near you" end
    return nil, "the game does not say where they are"
end

-- Where a group member is, for the card: their town (map name) and whether
-- it is yours. Kept on the request (req.town, req.townSame); true if it changed.
function ns.LookTown(req)
    local same, how, where = ns.SameZone(req)
    if same == nil then return false end
    local town
    if (how == "map" or how == "raid list") and type(where) == "string" then town = where
    elseif where == "another continent" then town = "another continent"
    else town = same and "near you" or "elsewhere" end
    if req.town == town and req.townSame == same then return false end
    req.town, req.townSame = town, same
    return true
end

-- Colored town text for a card: green in your town, orange elsewhere, grey
-- once they have left the group (last place seen).
function ns.TownText(req)
    if not req or not req.town then return "" end
    local color = not ns.InGroup(req.name) and "ff808080" or (req.townSame and "ff5fd35f" or "ffff8c3f")
    return ("|c%s%s|r"):format(color, req.town)
end

-- Every few seconds while you are in a group, look where the members you
-- invited are (they move: walking over, taking your portal).
if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(3, function()
        if not (IsInGroup and IsInGroup()) or not ns.requests then return end
        local changed = false
        for _, r in ipairs(ns.requests) do
            if ns.InGroup(r.name) and ns.LookTown(r) then changed = true end
        end
        if changed then ns.Changed() end
    end)
end

-- /svc where: what the zone check sees for everyone in your group.
function ns.WhereReport()
    local raid = IsInRaid and IsInRaid()
    local n = raid and 40 or 4
    ns.Print("You: %s (map %s, city: %s)", tostring(GetRealZoneText and GetRealZoneText()), tostring(MapOf("player")), tostring(ns.CityHere()))
    local any = false
    for i = 1, n do
        local unit = (raid and "raid" or "party") .. i
        if UnitExists(unit) then
            any = true
            local raw = UnitName(unit)
            local nm = Clean(raw) or (unit .. ((raw ~= nil and issecretvalue and issecretvalue(raw)) and " (name hidden)" or ""))
            local same, how, where = ns.SameZone({ name = nm, full = nm })
            ns.Print("%s: %s (%s, %s)", nm, same == nil and "unknown" or (same and "same place" or "elsewhere"), tostring(how), tostring(where or "-"))
            local req = ns.FindRequest(nm)
            if req and ns.LiminalFor then
                local u, why = ns.LiminalFor(req)
                ns.Print("  Go button: %s", u and ("shown (" .. tostring(why) .. " scrolls)") or ("hidden, " .. tostring(why)))
            end
        end
    end
    if not any then ns.Print("Nobody in your group.") end
end

-- "I travel": a recipe (Services tab, recipe row) or a whole service (Portals,
-- Water, Food) you go to them for. No wrong city kick for those requests.
function ns.Travels(req)
    local db = ns.DB()
    for _, f in ipairs(req and req.found or {}) do
        local id = type(f.id) == "string" and tonumber(f.id:match("^recipe:(%d+)$"))
        if id and db.travelRecipes and db.travelRecipes[id] then return true end
        if f.group and db.travelGroups and db.travelGroups[f.group] then return true end
    end
    return false
end

function ns.CheckCity(req, tries)
    local db = ns.DB()
    if db.paused then req.cityChecked = true return end
    -- One look only, in the first seconds after they join. Once they are in
    -- (and maybe walking to your portal) nothing here runs for them again.
    if not db.wrongCityKick or req.cityChecked then return end
    if req.joined and time() - req.joined > 10 then req.cityChecked = true return end
    if not ns.CityHere() or not ns.InGroup(req.name) then req.cityChecked = true return end
    -- Recipes you travel for (Services tab, "I travel"): never kicked for being elsewhere.
    if ns.Travels(req) then req.cityChecked = true return end
    if req.byHand then req.cityChecked = true return end
    local same, how, where = ns.SameZone(req)
    ns.LookTown(req)
    if same == nil then
        tries = (tries or 0) + 1
        if tries < 6 then C_Timer.After(1, function() ns.CheckCity(req, tries) end)
        else
            req.cityChecked = true
            ns.Print("Wrong city check: could not tell where %s is (%s), left in the group.", req.name, tostring(how))
        end
        return
    end
    req.cityChecked = true
    ns.Debug("city check %s: %s via %s (%s)", req.name, same and "same" or "elsewhere", tostring(how), tostring(where))
    if same then return end
    ns.Print("%s is not in your city (%s): trying to kick.", req.name, tostring(where))
    local kick = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
    -- Kick by their party unit (party2...), which works with others in the group
    -- too; by name if we cannot find the unit. If the game blocks it (it can want a
    -- click), OnBlocked turns the status into "Wrong city, kick": click Kick.
    ns.kicking = req
    local unit = UnitFor(req)
    local kicked = kick and pcall(kick, unit or req.full)
    C_Timer.After(1, function() if ns.kicking == req then ns.kicking = nil end end)
    local msg = db.wrongCityMsg or ""
    if msg ~= "" then
        local send = ns.SendChat
        local here = (GetRealZoneText and GetRealZoneText()) or ns.CityHere() or ""
        if issecretvalue and issecretvalue(here) then here = ns.CityHere() or "" end
        msg = msg:gsub("{name}", (req.name:gsub("%%", "%%%%"))):gsub("{city}", (here:gsub("%%", "%%%%")))
        if send then pcall(send, msg, "WHISPER", nil, req.full) end
    end
    if req.status ~= "Wrong city, kick" then req.status = kicked and "Wrong city" or "Wrong city, kick" end
    ns.Changed()
    -- The game can drop a kick that no click started without any error (the
    -- call returns fine, nothing happens). Look again: still here = click Kick.
    C_Timer.After(2, function()
        if not ns.InGroup(req.name) then return end
        if req.status == "Wrong city, kick" and req.kickTold then return end
        req.status = "Wrong city, kick"
        req.kickTold = true
        ns.Print("The game did not let the addon kick %s on its own: click Kick on their card (they got your whisper).", req.name)
        if ns.PlayAlert then pcall(ns.PlayAlert) end
        ns.Changed()
    end)
end

-- Greet on join: once the wrong city check is done (so nobody is greeted and
-- then kicked), say your greeting. Waits up to 10 seconds for the check.
-- Every chat line this addon sends goes through here, so its own lines (Link,
-- menu answers, Thanks) can be told from what you typed yourself.
ns.autoSent = {}
function ns.SendChat(text, ...)
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if type(text) == "string" then ns.autoSent[text] = GetTime() end
    return send(text, ...)
end
local function SentByAddon(text)
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return false end
    local t = ns.autoSent[text]
    return t ~= nil and GetTime() - t < 15
end

-- Who you wrote to and when: what you typed yourself (whispers, party chat
-- while they are in your group) and greetings. Lines the addon sent for you
-- (Link, prices) do not count. This session only.
ns.talked = {}
function ns.Talked(name)
    if type(name) ~= "string" or (issecretvalue and issecretvalue(name)) or name == "" then return end
    ns.talked[Ambiguate(name, "none"):lower()] = time()
end
function ns.TalkedRecently(name)
    local mins = tonumber(ns.DB().greetSkipMin) or 5
    local t = ns.talked[(name or ""):lower()]
    return mins > 0 and t ~= nil and time() - t < mins * 60
end

function ns.GreetOnJoin(req, tries)
    local db = ns.DB()
    if db.paused or not db.greetOnJoin or req.greeted or not ns.UI then return end
    -- You already wrote to them a moment ago: no second "hi".
    if ns.TalkedRecently(req.name) then req.greeted = true return end
    tries = (tries or 0) + 1
    if db.wrongCityKick and not req.cityChecked and tries < 10 then
        return C_Timer.After(1, function() ns.GreetOnJoin(req, tries) end)
    end
    if not ns.InGroup(req.name) or (req.status or ""):find("^Wrong city") then return end
    ns.UI.Greet(req, true)
end

-- Chat ---------------------------------------------------------------------

-- The portal city you are in now (nil outside the portal cities).
function ns.CityHere()
    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
    if type(zone) ~= "string" or zone == "" or (issecretvalue and issecretvalue(zone)) then return nil end
    zone = zone:lower()
    for _, city in ipairs(ns.Known.Cities()) do
        if zone:find(city:lower(), 1, true) then return city end
    end
end

local function ChannelName(channelString, baseName)
    local name = type(baseName) == "string" and baseName ~= "" and baseName or nil
    if not name and type(channelString) == "string" then
        name = channelString:gsub("^%d+%.%s*", "")
    end
    if not name then return end
    -- "Trade - City" and "General - Elwynn Forest" are one channel each.
    name = name:gsub("%s+%-%s+.*$", "")
    return name
end

function ns.SourceOn(source, channel)
    local db = ns.DB()
    if source == "CHANNEL" then
        if not channel then return false end
        local v = db.channels[channel]
        if v == nil then
            v = not CHANNEL_DEFAULT_OFF[channel]
            db.channels[channel] = v
            ns.Changed()
        end
        return v
    end
    return db.sources[source] == true
end

local function SourceLabel(source, channel)
    if source == "CHANNEL" then return channel or "Channel" end
    for _, s in ipairs(ns.FIXED_SOURCES) do
        if s.key == source then return s.label end
    end
    return source
end

local function Merge(req, found)
    local have = {}
    for _, f in ipairs(req.found) do have[f.id] = true end
    for _, f in ipairs(found) do
        if not have[f.id] then req.found[#req.found + 1] = f end
    end
end

-- Adds what a follow-up whisper names to their request. A real recipe or city
-- replaces the vague "Enchanter" / "Portal (no city named)".
function ns.FollowUp(req, more, text)
    local specific = { enchAny = false, tailorAny = false, portalAny = false }
    for _, f in ipairs(more) do
        if f.group == "enchanting" then specific.enchAny = true end
        if f.group == "tailoring" then specific.tailorAny = true end
        if f.group == "portal" and f.id ~= "portal:any" then specific.portalAny = true end
    end
    for i = #req.found, 1, -1 do
        local id = req.found[i].id
        if (id == "enchAny" and specific.enchAny) or (id == "tailorAny" and specific.tailorAny)
            or (id == "portal:any" and specific.portalAny) then
            table.remove(req.found, i)
        end
    end
    for i = #more, 1, -1 do
        local id = more[i].id
        if (id == "enchAny" or id == "tailorAny" or id == "portal:any") then table.remove(more, i) end
    end
    Merge(req, more)
    req.reply = text
    req.time = time()
    -- They named the city now: invite as for a fresh request.
    if req.status == "No city" then
        req.status = "New"
        AutoInvite(req)
    end
    ns.Changed()
end

-- An order from the whisper menu ("!enchant boots 2"): the request is this
-- recipe, whatever the words were.
local forced
function ns.Order(sender, guid, text, entry)
    forced = { { id = "recipe:" .. entry.id, label = entry.label, group = entry.group, spell = entry.spell or entry.id, item = entry.item } }
    local ok, err = pcall(ns.OnChat, "CHAT_MSG_WHISPER", text, sender, nil, nil, nil, nil, nil, nil, nil, nil, nil, guid)
    forced = nil
    if not ok then ns.Debug("order error: %s", tostring(err)) end
end

function ns.OnChat(event, text, sender, _, channelString, _, _, _, _, baseName, _, _, guid)
    local db = ns.DB()
    if not (db and db.enabled) then return end
    -- Hide outside cities: no reading either, until you are back in a city or inn.
    if ns.Away and ns.Away() then return end
    -- In Forever the game can hide chat from addons (a "secret" value). Never touch those.
    if issecretvalue and (issecretvalue(text) or issecretvalue(sender)) then return end
    if type(text) ~= "string" or type(sender) ~= "string" or sender == "" then return end
    local source = ns.CHAT_EVENTS[event]
    if not source then return end
    if db.skipInstances and IsInInstance() then return end
    local channel = source == "CHANNEL" and ChannelName(channelString, baseName) or nil
    local name = ShortName(sender)
    if name == UnitName("player") then
        -- Your own party or raid line counts as talking to the listed people in your group.
        if (source == "PARTY" or source == "RAID") and not SentByAddon(text) then
            for _, r in ipairs(ns.requests) do
                if ns.InGroup(r.name) then ns.Talked(r.name) end
            end
        end
        return
    end
    -- "!enchants", "!mats boots 1"...: answered by Menu.lua, never read as a request.
    if source == "WHISPER" and not forced and text:sub(1, 1) == "!" and ns.Menu then
        local ok, handled = pcall(ns.Menu.Handle, text, sender, guid)
        if not ok then ns.Debug("menu error: %s", tostring(handled)) end
        if not ok or handled then return end
    end
    local key = name:lower()
    local req = byKey[key]
    -- Party or raid chat from a listed player who is in your group: they often
    -- name the enchant only after joining. Read even when Party is switched off.
    local grouped = req and not forced and (source == "PARTY" or source == "RAID") and db.partyFollow ~= false
        and ns.InGroup(name) and true or false
    if not forced and not grouped and not ns.SourceOn(source, channel) then return end
    if source ~= "WHISPER" and not grouped and db.ignored and db.ignored[name:lower()] then return end

    local services = ns.Services()

    -- A whisper from someone already in the list is their answer ("IF",
    -- "bracer stamina"): read it with what they asked for in mind and add it
    -- to their request, so the Link button is ready.
    if req and (source == "WHISPER" or grouped) and not forced then
        local context = ""
        for _, f in ipairs(req.found) do
            if f.group == "portal" then context = context .. "port " end
            if f.group == "enchAny" or f.group == "enchanting" then context = context .. "enchant " end
            if f.group == "tailorAny" or f.group == "tailoring" then context = context .. "tailor " end
        end
        -- They are already in your group: any recipe you know counts, also the
        -- ones switched off on the Services tab or by the preset in use.
        if grouped then services = ns.Services(true) end
        local more = ns.Match.Find(ns.Match.Read(context .. text), services)
        if grouped then
            -- Group chatter ("ty", "omw") changes nothing: only a named recipe or city counts.
            local named = false
            for _, f in ipairs(more) do
                if f.id ~= "enchAny" and f.id ~= "tailorAny" and f.id ~= "portal:any" then named = true end
            end
            -- People type it in pieces ("25 agi", then "wep"): read the last few
            -- lines of theirs together too.
            local now = time()
            req.partyBuf = req.partyBuf or {}
            local buf = req.partyBuf
            while buf[1] and (now - buf[1].t > 90 or #buf >= 4) do table.remove(buf, 1) end
            buf[#buf + 1] = { t = now, text = text }
            if not named and #buf > 1 then
                local parts = {}
                for _, b in ipairs(buf) do parts[#parts + 1] = b.text end
                local joined = table.concat(parts, " ")
                local both = ns.Match.Find(ns.Match.Read(context .. joined), services)
                for _, f in ipairs(both) do
                    if f.id ~= "enchAny" and f.id ~= "tailorAny" and f.id ~= "portal:any" then named = true end
                end
                if named then more, text = both, joined end
            end
            if not named then return end
            req.partyBuf = nil
        end
        ns.FollowUp(req, more, text)
        return
    end

    local line = ns.Match.Read(text)
    if not forced and ns.Match.Ignored(line) then return end
    if db.requireAsk and source ~= "WHISPER" and not ns.Match.Asking(line) then return end
    local found = forced or ns.Match.Find(line, services)
    local hereOnly = false
    if db.skipHereCity ~= false then
        -- Nobody needs a portal to the city you are both standing in.
        local here = ns.CityHere()
        if here then
            for i = #found, 1, -1 do
                if found[i].id == "portal:" .. here then table.remove(found, i); hereOnly = true end
            end
        end
    end
    -- Mages make their own portals and water: never list or invite them for those.
    if type(guid) == "string" and not issecretvalue(guid) and ClassOf(guid) == "MAGE" then
        for i = #found, 1, -1 do
            local g = found[i].group
            if g == "portal" or g == "water" or g == "food" then table.remove(found, i); hereOnly = true end
        end
    end
    -- A whisper to you that names an enchant you only have in another strength
    -- ("+9 stam on shield", yours gives 7): still a card, marked Not exact and
    -- never invited by itself.
    if #found == 0 and source == "WHISPER" and not forced then
        ns.Match.loose = true
        local ok, near = pcall(ns.Match.Find, line, ns.Services(true))
        ns.Match.loose = nil
        if ok and type(near) == "table" then
            for _, f in ipairs(near) do
                if f.group == "enchanting" then found[#found + 1] = f end
            end
            if #found > 0 then found.close = true end
        end
    end
    if #found == 0 then
        if not hereOnly and ns.History then pcall(ns.History.Missed, name, text, line) end
        return
    end
    -- An order (!enchant ...) always lands, even right after you removed their card.
    if not req and not forced and IsMuted(key, text, found) then return end

    local isNew = not req
    local sure = source == "WHISPER" or ns.Match.SureAsk(line)
    if req then
        Merge(req, found)
        req.text, req.time, req.source = text, time(), SourceLabel(source, channel)
        -- Move it to the top.
        for i, r in ipairs(ns.requests) do
            if r == req then table.remove(ns.requests, i) break end
        end
        table.insert(ns.requests, 1, req)
    else
        req = { key = key, name = name, full = sender, found = found, text = text, firstText = text, time = time(),
            source = SourceLabel(source, channel), status = "New" }
        byKey[key] = req
        table.insert(ns.requests, 1, req)
    end
    if not req.guid and type(guid) == "string" and not issecretvalue(guid) then
        req.guid = guid
        req.class = ClassOf(guid)
    end
    if ns.InGroup(name) then req.status = "In group" end
    if ns.UpdateLevels then pcall(ns.UpdateLevels) end
    Trim()
    if sure then req.sure = true end
    req.missing = found.missing
    if isNew then req.close = found.close end
    req.srcKey = (source == "CHANNEL") and channel or source
    if isNew and ns.History then pcall(ns.History.Add, req) end
    AutoInvite(req)
    if isNew then
        if db.sound then
            if ns.PlayAlert then ns.PlayAlert() else PlaySound(SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081, "Master") end
        end
        if db.showOnRequest and ns.ShowPanel then ns.ShowPanel(true) end
    end
    ns.Changed()
end

-- What the game says back about an invite: declined, already grouped, joined.
local systemPatterns
local function Pattern(fmt)
    if type(fmt) ~= "string" then return end
    local p = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)")
    return "^" .. p .. "$"
end

local function BuildPatterns()
    systemPatterns = {}
    local list = {
        { ERR_DECLINE_GROUP_S, "Declined" },
        { ERR_ALREADY_IN_GROUP_S, "In a group" },
        { ERR_JOINED_GROUP_S, "Joined" },
        { ERR_RAID_MEMBER_ADDED_S, "Joined" },
        { ERR_BAD_PLAYER_NAME_S, "Not found" },
        { ERR_LEFT_GROUP_S, "Left" },
        { ERR_RAID_MEMBER_REMOVED_S, "Left" },
        { ERR_INVITE_PLAYER_S, "Invited" },
    }
    for _, e in ipairs(list) do
        local p = Pattern(e[1])
        if p then systemPatterns[#systemPatterns + 1] = { p, e[2] } end
    end
end

function ns.OnSystem(text)
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return end
    if not systemPatterns then BuildPatterns() end
    for _, e in ipairs(systemPatterns) do
        local who = text:match(e[1])
        if who then
            who = who:gsub("|H.-|h%[?(.-)%]?|h", "%1")
            local req = byKey[ShortName(who):lower()] or byKey[(who:match("^([^%-]+)") or who):lower()]
            if req then
                req.status = e[2]
                -- Our automatic invite hit someone already in a group. When you are
                -- solo, ask to join their group instead (once per request).
                if e[2] == "In a group" and req.autoInvited and not req.joinAsked then
                    local db = ns.DB()
                    if db.autoJoin and db.autoInvite and not db.paused and not (IsInGroup and IsInGroup()) then
                        req.joinAsked = true
                        C_Timer.After(0.3, function() ns.RequestJoin(req, true) end)
                    end
                end
                if e[2] == "Joined" then
                    req.joined = time()
                    C_Timer.After(1, function() if ns.LookTown(req) then ns.Changed() end end)
                    C_Timer.After(1, function() ns.CheckCity(req) end)
                    C_Timer.After(1.5, function() ns.GreetOnJoin(req) end)
                end
                ns.Changed()
            end
            return
        end
    end
end

-- If the game blocks our invite (it wants a key press or click behind it),
-- switch to invite-by-button and say so once.
local function OnBlocked(addon, func)
    if addon ~= ADDON then return end
    -- The wrong city kick was blocked: they stay until you click Kick.
    if type(func) == "string" and func:lower():find("uninvite") and ns.kicking then
        local req = ns.kicking
        ns.kicking = nil
        req.status = "Wrong city, kick"
        req.kickTold = true
        ns.Print("The game blocked the kick of %s: click Kick on their card (they got your whisper).", req.name)
        ns.Changed()
        return
    end
    if type(func) == "string" and func:lower():find("invite") and not func:lower():find("uninvite") and not func:lower():find("request") then
        local db = ns.DB()
        if not db.clickInvite then
            db.clickInvite = true
            ns.Print("The game blocked an automatic invite. Switched to invite by button: click Invite in the panel.")
            ns.Changed()
        end
    end
end

-- Your own raid mark, so people who join find you in the crowd. The game
-- only lets a click set a mark (an addon doing it by itself is blocked), so
-- this only says when the mark button on the side list bar should show:
-- you lead a group and do not carry the mark you picked.
ns.MARKS = { [0] = "None", "Star (yellow)", "Circle (orange)", "Diamond (purple)", "Triangle (green)",
    "Moon (white)", "Square (blue)", "Cross (red)", "Skull (white)" }
local markTold
function ns.WantsMark()
    local want = tonumber(ns.DB().markSelf) or 0
    if want < 1 or want > 8 then return nil end
    if not (IsInGroup and IsInGroup()) then markTold = nil return nil end
    if not (UnitIsGroupLeader and UnitIsGroupLeader("player")) then return nil end
    local have = GetRaidTargetIndex and GetRaidTargetIndex("player")
    if issecretvalue and issecretvalue(have) then return nil end
    if have == want then return nil end
    return want
end
function ns.MarkSelf()
    if ns.WantsMark() and not markTold then
        markTold = true
        ns.Print("Click the mark on the side list bar to put it on you.")
    end
end

-- Events ---------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("CHAT_MSG_SYSTEM")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
events:RegisterEvent("RAID_TARGET_UPDATE")
events:RegisterEvent("PARTY_LEADER_CHANGED")
for event in pairs(ns.CHAT_EVENTS) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... == ADDON then
            InitDB()
            if ns.BuildMinimap then ns.BuildMinimap() end
        end
    elseif ns.CHAT_EVENTS[event] then
        if not OKSServicesDB then return end
        local ok, err = pcall(ns.OnChat, event, ...)
        if not ok then ns.Debug("chat error: %s", tostring(err)) end
    elseif event == "RAID_TARGET_UPDATE" or event == "PARTY_LEADER_CHANGED" then
        pcall(ns.MarkSelf)
        ns.Changed()
    elseif event == "CHAT_MSG_WHISPER_INFORM" then
        -- A whisper you sent (typed, or by a button of this addon).
        local sent, target = ...
        if not SentByAddon(sent) then pcall(ns.Talked, target) end
    elseif event == "CHAT_MSG_SYSTEM" then
        pcall(ns.OnSystem, ...)
    elseif event == "GROUP_ROSTER_UPDATE" then
        pcall(ns.MarkSelf)
        for _, r in ipairs(ns.requests) do
            if ns.InGroup(r.name) then
                if r.status ~= "Joined" and r.status ~= "In group" then
                    r.status = "Joined"
                    r.joined = r.joined or time()
                    C_Timer.After(1, function() if ns.LookTown(r) then ns.Changed() end end)
                    C_Timer.After(1, function() ns.CheckCity(r) end)
                    C_Timer.After(1.5, function() ns.GreetOnJoin(r) end)
                end
            elseif r.status == "Joined" or r.status == "In group" then
                r.status = "Left"
            end
        end
        ns.Changed()
    else
        OnBlocked(...)
    end
end)

-- Slash command --------------------------------------------------------------

local function Toggle(key, label)
    local db = ns.DB()
    db[key] = not db[key]
    ns.Print("%s %s.", label, db[key] and "on" or "off")
    ns.Changed()
end

SLASH_OKSSERVICES1 = "/svc"
SLASH_OKSSERVICES2 = "/oksservices"
SlashCmdList.OKSSERVICES = function(msg)
    local raw = msg or ""
    msg = strtrim((msg or ""):lower())
    if msg == "on" or msg == "off" then
        ns.DB().enabled = msg == "on"
        ns.Print("Chat scan %s.", msg)
        ns.Changed()
    elseif msg == "invite" then
        Toggle("autoInvite", "Auto-invite")
    elseif msg == "clear" then
        ns.ClearRequests()
    elseif msg == "options" or msg == "config" then
        if ns.ShowTab then ns.ShowPanel(); ns.ShowTab(3) end
    elseif msg == "side" or msg == "list" then
        if ns.ToggleTracker then ns.ToggleTracker() end
    elseif msg == "minimap" then
        local on = not ns.DB().buttonOnMinimap
        if ns.SetButtonOnMinimap then ns.SetButtonOnMinimap(on) end
        if on and ns.ShowMinimapButton then ns.ShowMinimapButton(true) end
        ns.Print(on and "OKS button is on the minimap now. /svc minimap again puts it back." or "OKS button floats free again.")
    elseif msg == "pause" then
        ns.SetPaused(not ns.Paused())
    elseif msg == "lock" then
        local on = not ns.DB().trackerLocked
        if ns.SetTrackerLocked then ns.SetTrackerLocked(on) end
        ns.Print(on and "Side list locked." or "Side list unlocked.")
    elseif msg:match("^yell ") or msg:match("^trade ") or msg:match("^ad ") or msg == "ad" then
        -- /svc ad ench|port (your setting), /svc trade ench|port, /svc yell ench|port
        local where = msg:match("^yell ") and "yell" or (msg:match("^trade ") and "trade" or nil)
        local kind = msg:find("port") and "port" or (msg:find("ench") and "ench" or ns.advert.kind or "ench")
        ns.Yell(kind, where)
    elseif msg == "where" then
        ns.WhereReport()
    elseif msg:match("^preset") then
        -- /svc preset Name: switch to it. /svc preset: list them.
        local who = strtrim(raw:match("^%s*%a+%s*(.-)%s*$") or "")
        if who == "" then
            local names = {}
            for _, p in ipairs(ns.DB().presets) do names[#names + 1] = p.name end
            ns.Print("Presets: %s", #names > 0 and table.concat(names, ", ") or "none yet")
        else
            ns.Presets.Apply(who)
        end
    elseif msg:match("^ignore") or msg:match("^unignore") then
        -- /svc ignore Name, /svc unignore Name, /svc ignore (shows the list)
        local un, who = raw:match("^%s*(%a+)%s*(.-)%s*$")
        if who == "" then
            local names = {}
            for _, n in pairs(ns.DB().ignored) do names[#names + 1] = n end
            table.sort(names)
            ns.Print("Ignored: %s", #names > 0 and table.concat(names, ", ") or "nobody")
        elseif un:lower() == "unignore" then ns.Unignore(who) else ns.Ignore(who) end
    elseif msg:match("^recipes") then
        -- /svc recipes [word]: every saved recipe (with the word), and why one is hidden.
        local want = strtrim(msg:sub(8))
        local c = ns.CharDB()
        local n = 0
        for _, prof in ipairs({ "enchanting", "tailoring" }) do
            local shown = {}
            for _, id in ipairs(ns.VisibleRecipes(prof)) do shown[id] = true end
            local s = ns.DB().services[prof]
            for id, r in pairs(c.recipes[prof] or {}) do
                if want == "" or r.name:lower():find(want, 1, true) then
                    n = n + 1
                    local why = shown[id] and "listed"
                        or (r.trivial and s.hideGrey and "hidden from the list: grey (still matched in chat)")
                        or (prof == "enchanting" and not r.name:find("^Enchant ") and "hidden: counted as rod/oil/wand")
                        or (s.bestOnly and "hidden: Best rank only") or "hidden"
                    ns.Print("%s [%s] %s%s", r.name, ns.RecipeCategory(prof, r), why, ns.DB().recipeOff[id] and ", switched off" or "")
                end
            end
        end
        if n == 0 then ns.Print("No saved recipe%s. Open your profession window once.", want ~= "" and (" with \"" .. want .. "\"") or "") end
    elseif msg:match("^why ") then
        local line = ns.Match.Read(msg:sub(5))
        local found = ns.Match.Find(line, ns.Services())
        local labels = {}
        for _, f in ipairs(found) do labels[#labels + 1] = f.label end
        ns.Print("Matches: %s%s", #labels > 0 and table.concat(labels, ", ") or "none",
            ns.Match.Ignored(line) and " (ignored as a seller/advert line)" or "")
        local why = ns.Match.Why(line, ns.Services())
        if #why == 0 then ns.Print("None of your listed enchant recipes share a word with it.") end
        for _, w in ipairs(why) do
            local parts = {}
            for _, rule in ipairs(w.rules or {}) do parts[#parts + 1] = table.concat(rule, " ") end
            ns.Print("%s (gives %s, words: %s): %s", w.label, tostring(w.amount or "?"), table.concat(parts, " / "),
                not w.words and "words do not all match" or (w.strong and "skipped, they ask for more than it gives" or "matches"))
        end
    elseif msg == "history" or msg == "stats" then
        if ns.ShowTab then ns.ShowPanel(); ns.ShowTab(4) end
    elseif msg == "services" then
        if ns.ShowTab then ns.ShowPanel(); ns.ShowTab(2) end
    elseif msg == "debug" then
        Toggle("debug", "Debug")
    elseif msg:find("^test ") then
        -- Try a line without waiting for someone to say it: /svc test LF port to IF
        local text = msg:sub(6)
        local line = ns.Match.Read(text)
        local found = ns.Match.Find(line, ns.Services())
        local labels = {}
        for _, f in ipairs(found) do labels[#labels + 1] = f.label end
        ns.Print("ask word: %s, ignored: %s, matches: %s", tostring(ns.Match.Asking(line)),
            tostring(ns.Match.Ignored(line)), #labels > 0 and table.concat(labels, ", ") or "none")
    elseif msg == "help" then
        ns.Print("/svc opens the panel. /svc on|off scans chat or stops. /svc invite turns auto-invite on or off. /svc minimap puts the OKS button on the minimap or back. /svc lock locks the side list. /svc side shows or hides the side list (also left-click the OKS button; right-click it opens this window). /svc services, /svc options open those tabs. /svc clear empties the list. /svc test <text> shows what a chat line would match.")
    else
        if ns.TogglePanel then ns.TogglePanel() end
    end
end

-- The addon list button on the minimap (compartment): left side list, right full window.
function OKSServices_OnCompartmentClick(_, mouse)
    if ns.Click then ns.Click(mouse) elseif ns.TogglePanel then ns.TogglePanel() end
end
