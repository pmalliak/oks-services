-- Menu.lua: whisper commands for customers.
--   !enchants            your enchants by slot
--   !enchants boots      the boots enchants, numbered
--   !mats boots 2        materials of one, with an auction house estimate
--   !enchant boots 2     orders it: goes on your list like any request
-- Answers go back as whispers, short enough to read in one look.

local ADDON, ns = ...
local Menu = {}
ns.Menu = Menu

-- Answers we sent, so the chat filter below can hide their "To [name]:" lines.
local sentTexts = {}

local function Send(to, text, show)
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if not send then return end
    if not show then sentTexts[text] = (GetTime and GetTime() or 0) end
    pcall(send, text, "WHISPER", nil, to)
end

-- The command words (Options, Whisper menu): each setting is a comma list,
-- the first word is the one shown in the hints. "!" is optional when typing them.
local CMD_DEFAULT = { list = "enchants, ench, list", mats = "mats, price, cost", order = "enchant, order" }
local CMD_KEY = { list = "menuCmdList", mats = "menuCmdMats", order = "menuCmdOrder" }
local function Words(kind)
    local db = ns.DB()
    local text = db and db[CMD_KEY[kind]]
    if type(text) ~= "string" or not text:find("%w") then text = CMD_DEFAULT[kind] end
    local out = {}
    for w in text:lower():gmatch("[%w_]+") do out[#out + 1] = w end
    return out
end
local function Cmd(kind) return "!" .. Words(kind)[1] end
function Menu.CommandText(kind) return table.concat(Words(kind), ", ") end
Menu.CMD_KEY = CMD_KEY

-- "list", "mats" or "order" for a command word. The order word wins when a word is in two lists.
local function Kind(cmd)
    for _, kind in ipairs({ "order", "mats", "list" }) do
        for _, w in ipairs(Words(kind)) do
            if w == cmd then return kind end
        end
    end
end

local function Parse(text)
    local cmd, args = text:match("^!([%w_]+)%s*(.-)%s*$")
    if not cmd then return nil end
    return Kind(cmd:lower()), args:lower()
end

-- Keep the menu traffic out of your chat windows (Options, Messages): the "!"
-- whispers people send and the answers that go back. Orders show on your list.
local function Clean(v) return type(v) == "string" and not (issecretvalue and issecretvalue(v)) end
local function HideIn(_, _, text)
    local db = ns.DB()
    -- The order itself ("!enchant boots 2") stays visible, with its "Got it" answer.
    if db and db.menuOn and db.menuHide and Clean(text) then
        local kind, args = Parse(text)
        if not kind then return false end
        if kind == "order" and args ~= "" then return false end
        return true
    end
    return false
end
local function HideOut(_, _, text)
    local db = ns.DB()
    if not (db and db.menuHide and Clean(text)) then return false end
    local at = sentTexts[text]
    if at and (GetTime and GetTime() or 0) - at < 30 then return true end
    return false
end
local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if addFilter then
    pcall(addFilter, "CHAT_MSG_WHISPER", HideIn)
    pcall(addFilter, "CHAT_MSG_WHISPER_INFORM", HideOut)
end
Menu.HideIn, Menu.HideOut = HideIn, HideOut

-- Long answers are cut at ", " into whispers of at most 250 characters (4 at most).
local function Reply(to, text, show)
    local sent = 0
    while #text > 0 and sent < 4 do
        local part = text
        if #part > 250 then
            local cut = 250
            for i = 250, 120, -1 do
                if text:sub(i, i + 1) == ", " then cut = i break end
            end
            part, text = text:sub(1, cut), text:sub(cut + 2)
        else
            text = ""
        end
        Send(to, part, show)
        sent = sent + 1
    end
end

-- Nobody gets more than one answer a second or 30 in ten minutes.
local seen = {}
local function Allowed(key)
    local now = GetTime and GetTime() or time()
    local s = seen[key]
    if not s or now - s.first > 600 then s = { first = now, n = 0, last = -10 }; seen[key] = s end
    if now - s.last < 1 or s.n >= 30 then return false end
    s.last, s.n = now, s.n + 1
    return true
end

-- Your listed enchants, grouped by slot in the profession window's order.
-- Returns slots = { { token, name, list = { entry... } } }.
local function Slots()
    local slots, by = {}, {}
    for _, e in ipairs(ns.Services().recipes or {}) do
        local rule = e.group == "enchanting" and e.rules and e.rules[1]
        local token = rule and rule.slot
        local name = e.label:match("^(.-) %- ")
        if token and name then
            if not by[token] then
                by[token] = { token = token, name = name, list = {} }
                slots[#slots + 1] = by[token]
            end
            table.insert(by[token].list, e)
        end
    end
    return slots, by
end

-- The clickable recipe link, or its plain name when the game gives none.
local function Named(e)
    local link = ns.UI and ns.UI.RecipeLink and ns.UI.RecipeLink(e.spell or e.id, e.item)
    return link or e.label
end

-- "Greater Agility +7": the number for plain stat enchants, when the game gives it.
local function Fee(e)
    -- A BoP mats price is added to the fee and said as one fee.
    local fee = ns.FeeOf and ns.FeeOf(e.id)
    return fee and ns.FeeText(fee + (ns.BopOf(e.id) or 0))
end

local function Cost(e)
    return ns.CostText and ns.CostText(ns.FeeOf(e.id), ns.BopOf(e.id))
end

local function Short(e)
    local name = e.label:gsub("^.- %- ", "")
    local fee = ns.CostText and ns.CostText(ns.FeeOf(e.id), ns.BopOf(e.id))
    fee = fee and (" (" .. fee .. ")") or ""
    if e.amount and e.effect then
        for t in pairs(e.effect) do
            if ns.Match.IsStat(t) then return ("%s +%d%s"):format(name, e.amount, fee) end
        end
    end
    return name .. fee
end

-- The whisper someone gets when they order. Your own text (Options, Messages)
-- or the automatic one, which offers your materials or not.
function Menu.OrderText()
    local db = ns.DB()
    local own = db.menuOrderText
    if own and strtrim(own) ~= "" then return own end
    return db.menuOwnMats and "Order: {enchant}. Bring the materials, or tell me if you want me to use mine."
        or "Order: {enchant}. Please bring the materials."
end

-- The slot a customer named ("boots", "wrist", "2h"), from their words.
local function SlotIn(line, by)
    -- "2h weapon" names both: the two-hander wins.
    if line.set["2H"] and by["2H"] then return by["2H"] end
    for _, c in ipairs(line.canon) do
        if by[c] then return by[c] end
    end
end

-- The enchant they mean: "boots 2", or words like "boots agility".
local function Pick(args, by)
    local line = ns.Match.Read(args)
    local slot = SlotIn(line, by)
    local n = tonumber(args:match("(%d+)%s*$"))
    if slot and n and slot.list[n] then return slot.list[n], slot, n end
    local found = ns.Match.Find(line, ns.Services())
    for _, f in ipairs(found) do
        if f.group == "enchanting" then
            for _, s in pairs(by) do
                for i, e in ipairs(s.list) do
                    if "recipe:" .. e.id == f.id then return e, s, i end
                end
            end
        end
    end
    return nil, slot
end

-- Auction price of one item in copper, from whichever price addon you run.
local function Price(item)
    local function Pos(v) return type(v) == "number" and v > 0 and v or nil end
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.GetAuctionPriceByItemID then
        local ok, v = pcall(api.GetAuctionPriceByItemID, "OKS Services", item)
        if ok and Pos(v) then return v end
    end
    if TSM_API and TSM_API.GetCustomPriceValue then
        for _, source in ipairs({ "dbminbuyout", "dbmarket" }) do
            local ok, v = pcall(TSM_API.GetCustomPriceValue, source, "i:" .. item)
            if ok and Pos(v) then return v end
        end
    end
    local nf = _G.NaowhForever
    if type(nf) == "table" and type(nf.AuctionPrice) == "function" then
        local ok, v = pcall(nf.AuctionPrice, item)
        if ok and Pos(v) then return v end
    end
end

local function Gold(copper)
    local g, s = math.floor(copper / 10000), math.floor(copper % 10000 / 100)
    if g >= 10 then return ("%dg"):format(math.floor(copper / 10000 + 0.5)) end
    if g > 0 then return ("%dg %ds"):format(g, s) end
    return ("%ds"):format(math.max(1, s))
end

local function ItemName(id)
    local get = (C_Item and C_Item.GetItemNameByID) or GetItemInfo
    local ok, name = pcall(get, id)
    if ok and type(name) == "string" and name ~= "" then return name end
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end

-- "2x Large Brilliant Shard, 4x Illusion Dust" and the total at auction prices
-- (nil when no price addon knows every material).
function Menu.Mats(e)
    local r = (ns.CharDB().recipes.enchanting or {})[e.id]
    local mats = r and r.mats
    if not mats or #mats == 0 then mats = ns.Known.Mats and ns.Known.Mats(e.id) end
    if not mats or #mats == 0 then return nil end
    local parts, total, complete = {}, 0, true
    for _, m in ipairs(mats) do
        parts[#parts + 1] = ("%dx %s"):format(m[2], ItemName(m[1]) or ("item " .. m[1]))
        local p = Price(m[1])
        if p then total = total + p * m[2] else complete = false end
    end
    return table.concat(parts, ", "), (complete and total > 0) and total or nil
end

local function Help() return ("Whisper %s for my list, %s boots for one slot."):format(Cmd("list"), Cmd("list")) end

-- A whisper that starts with "!": true when it was one of ours.
function Menu.Handle(text, sender, guid)
    local db = ns.DB()
    if not db.menuOn or db.paused then return false end
    local kind, args = Parse(text)
    if not kind then return false end
    local mats = kind == "mats"
    local order = kind == "order" and args ~= ""
    if not Allowed(sender:lower()) then return true end

    local slots, by = Slots()
    if #slots == 0 then Reply(sender, "No enchants listed right now, sorry.") return true end

    -- !enchants: the slots.
    if args == "" and not mats then
        local parts = {}
        for _, s in ipairs(slots) do parts[#parts + 1] = ("%s (%d)"):format(s.name, #s.list) end
        Reply(sender, "My enchants: " .. table.concat(parts, ", "))
        Reply(sender, ("Pick a slot, e.g. %s "):format(Cmd("list")) .. slots[1].name:lower():gsub("%s.*", ""))
        return true
    end
    if args == "" then Reply(sender, ("Which one? e.g. %s boots 1. "):format(Cmd("mats")) .. Help()) return true end

    local e, slot, n = Pick(args, by)

    -- !enchants boots: the list of one slot (also "!enchant boots" with no pick).
    if not e and slot and not mats then
        local parts = {}
        for i, x in ipairs(slot.list) do parts[#parts + 1] = ("%d %s"):format(i, Short(x)) end
        local word = slot.name:lower():gsub("%s.*", "")
        Reply(sender, slot.name .. ": " .. table.concat(parts, ", "))
        Reply(sender, ("Mats and cost: %s %s 1   To order: %s %s 1"):format(Cmd("mats"), word, Cmd("order"), word))
        return true
    end
    if not e then Reply(sender, "I did not find that one. " .. Help()) return true end

    local word = slot.name:lower():gsub("%s.*", "")
    if mats or not order then
        local line, total = Menu.Mats(e)
        if not line then
            Reply(sender, Named(e) .. ": I do not have the materials list at hand, ask me.")
        else
            Reply(sender, ("%s: %s%s%s"):format(Named(e), line, total and ("  (about " .. Gold(total) .. " at the auction house)") or "",
                Cost(e) and ("  My price: " .. Cost(e) .. ".") or ""))
        end
        Reply(sender, ("To order: %s %s %d"):format(Cmd("order"), word, n))
        return true
    end

    -- !enchant boots 2: on the list, like any request (auto-invite as usual).
    ns.Order(sender, guid, text, e)
    local text = Menu.OrderText()
    if not text:find("{enchant}", 1, true) then text = "{enchant}: " .. text end
    local fee = Fee(e)
    if text:find("{fee}", 1, true) then
        text = text:gsub("{fee}", fee or "no")
        if not fee and Cost(e) then text = text .. " Price: " .. Cost(e) .. "." end
    elseif Cost(e) then
        text = text .. " Price: " .. Cost(e) .. "."
    end
    Reply(sender, (text:gsub("{enchant}", (Named(e):gsub("%%", "%%%%")))), true)
    return true
end
