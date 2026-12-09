-- Known.lua: what this character can do: portals and conjured food and water
-- from the spellbook, and enchanting and tailoring recipes from the
-- profession window (the game only lists recipes while that window is open).
local ADDON, ns = ...

local K = {}
ns.Known = K

local ENCHANTING, TAILORING = 333, 197

-- Portal spells by city, as a fallback for reading the spellbook by name.
local PORTAL_SPELLS = {
    [10059] = "Stormwind", [11416] = "Ironforge", [11419] = "Darnassus",
    [11417] = "Orgrimmar", [11418] = "Undercity", [11420] = "Thunder Bluff",
    [32266] = "Exodar", [32267] = "Silvermoon", [33691] = "Shattrath", [35717] = "Shattrath",
    [49360] = "Theramore", [49361] = "Stonard", [53142] = "Dalaran",
}
local WATER_SPELLS = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 }
local FOOD_SPELLS = { 587, 597, 990, 6129, 10144, 10145, 28612 }
K.ALLIANCE_CITIES = { "Stormwind", "Ironforge", "Darnassus" }
K.HORDE_CITIES = { "Orgrimmar", "Undercity", "Thunder Bluff" }

local function Knows(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, id)
        if ok and known then return true end
    end
    return false
end

local function Char() return ns.CharDB() end

-- Calls fn(name, spellID) for every spell in the player's spellbook.
local function EachSpell(fn)
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info and info.itemIndexOffset and info.numSpellBookItems then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                    if item and item.name and item.spellID and not item.isPassive then fn(item.name, item.spellID) end
                end
            end
        end
    elseif GetNumSpellTabs then
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, count = GetSpellTabInfo(tab)
            for i = offset + 1, offset + count do
                local name = GetSpellBookItemName(i, BOOKTYPE_SPELL or "spell")
                local _, id = GetSpellBookItemInfo(i, BOOKTYPE_SPELL or "spell")
                if name then fn(name, id) end
            end
        end
    end
end

function K.ScanSpells()
    local c = Char()
    local cities, water, food = {}, false, false
    local ok = pcall(EachSpell, function(name, id)
        local city = name:match("^Portal: (.+)$")
        if city then cities[city] = id or true end
        if name:find("^Conjure Water") or name:find("^Conjure Refreshment") then water = true end
        if name:find("^Conjure Food") or name:find("^Conjure Refreshment") then food = true end
    end)
    for id, city in pairs(PORTAL_SPELLS) do
        if not cities[city] and Knows(id) then cities[city] = id end
    end
    for _, id in ipairs(WATER_SPELLS) do if Knows(id) then water = true end end
    for _, id in ipairs(FOOD_SPELLS) do if Knows(id) then food = true end end
    c.portals, c.water, c.food = {}, water, food
    for city in pairs(cities) do c.portals[city] = true end
    c.isMage = select(2, UnitClass("player")) == "MAGE"
    if not ok then ns.Debug("spellbook scan failed") end
    ns.Changed()
end

-- Every portal city the Services tab lists: known ones, plus your faction's
-- classic cities so you can switch them on before you learn them.
function K.Cities()
    local c, list, seen = Char(), {}, {}
    local faction = UnitFactionGroup("player")
    local base = faction == "Horde" and K.HORDE_CITIES or K.ALLIANCE_CITIES
    local function Add(city)
        if not seen[city] then seen[city] = true; list[#list + 1] = city end
    end
    for _, city in ipairs(base) do Add(city) end
    local extra = {}
    for city in pairs(c.portals or {}) do if not seen[city] then extra[#extra + 1] = city end end
    table.sort(extra)
    for _, city in ipairs(extra) do Add(city) end
    return list
end

function K.KnowsPortal(city) return (Char().portals or {})[city] == true end

-- Whether a city starts switched on: known portals, and for a level 50+ mage
-- also your faction's classic cities (in case the spellbook read misses them).
function K.PortalDefault(city)
    if K.KnowsPortal(city) then return true end
    if select(2, UnitClass("player")) ~= "MAGE" or (UnitLevel("player") or 0) < 50 then return false end
    local base = UnitFactionGroup("player") == "Horde" and K.HORDE_CITIES or K.ALLIANCE_CITIES
    for _, c in ipairs(base) do if c == city then return true end end
    return false
end

-- Professions --------------------------------------------------------------

function K.HasProfession(line)
    if not GetProfessions then return nil end
    for _, index in pairs({ GetProfessions() }) do
        if index then
            local _, _, _, _, _, _, skillLine = GetProfessionInfo(index)
            if skillLine == line then return true end
        end
    end
    return false
end

local function OwnWindow()
    if C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked() then return false end
    if C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild() then return false end
    if C_TradeSkillUI.IsNPCCrafting and C_TradeSkillUI.IsNPCCrafting() then return false end
    return true
end

local function WindowProfession()
    local info = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
    if not info then return end
    local id = info.professionID
    local name = info.professionName or ""
    if id == ENCHANTING or name == "Enchanting" then return "enchanting" end
    if id == TAILORING or name == "Tailoring" then return "tailoring" end
    -- Some clients give the child line (an expansion tier) here.
    local parent = info.parentProfessionID
    if parent == ENCHANTING then return "enchanting" end
    if parent == TAILORING then return "tailoring" end
end

local function OutputItem(id)
    if C_TradeSkillUI.GetRecipeOutputItemData then
        local ok, data = pcall(C_TradeSkillUI.GetRecipeOutputItemData, id)
        if ok and type(data) == "table" and data.itemID then return data.itemID end
    end
    if C_TradeSkillUI.GetRecipeSchematic then
        local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, id, false)
        if ok and type(s) == "table" and s.outputItemID then return s.outputItemID end
    end
end

-- The required materials of a recipe: { { itemID, count }, ... }.
function K.Mats(id)
    if not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic) then return nil end
    local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, id, false)
    if not ok or type(s) ~= "table" or type(s.reagentSlotSchematics) ~= "table" then return nil end
    local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
    local out = {}
    for _, slot in ipairs(s.reagentSlotSchematics) do
        local first = type(slot.reagents) == "table" and slot.reagents[1]
        if slot.reagentType == basic and slot.required ~= false and first and first.itemID then
            out[#out + 1] = { first.itemID, slot.quantityRequired or 1 }
        end
    end
    return #out > 0 and out or nil
end

-- Saves the clickable [Enchanting] / [Tailoring] link of your own open
-- profession window, for {ench} / {tailor} in your adverts. The game only
-- hands it out while the window is open, so it is kept per character.
function K.SaveLink(prof)
    if not C_TradeSkillUI.GetTradeSkillListLink then return end
    local ok, link = pcall(C_TradeSkillUI.GetTradeSkillListLink)
    if not ok or type(link) ~= "string" or (issecretvalue and issecretvalue(link)) then return end
    if not link:find("|H", 1, true) then return end
    local c = Char()
    c.profLinks = c.profLinks or {}
    c.profLinks[prof] = link
end

-- Reads the recipes the open profession window shows as learned.
function K.ScanRecipes()
    if not (C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs) or not OwnWindow() then return end
    local prof = WindowProfession()
    if not prof then return end
    K.SaveLink(prof)
    local list = {}
    local n = 0
    -- Categories as the profession window groups them (Boots, Bracer...), in its order.
    local cats, catSeen = {}, 0
    local function Cat(catID)
        if not catID then return nil end
        if cats[catID] then return cats[catID] end
        local name, order
        if C_TradeSkillUI.GetCategoryInfo then
            local ok, ci = pcall(C_TradeSkillUI.GetCategoryInfo, catID)
            if ok and type(ci) == "table" then name, order = ci.name, ci.uiOrder end
        end
        catSeen = catSeen + 1
        cats[catID] = { name = type(name) == "string" and name or nil, order = tonumber(order) or catSeen }
        return cats[catID]
    end
    for index, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
        local info = C_TradeSkillUI.GetRecipeInfo(id)
        if info and info.learned and info.name then
            local trivial = Enum and Enum.TradeskillRelativeDifficulty and Enum.TradeskillRelativeDifficulty.Trivial or 3
            local cat = Cat(info.categoryID)
            list[id] = { name = info.name, item = OutputItem(id), trivial = info.relativeDifficulty == trivial or nil,
                cat = cat and cat.name, catOrder = cat and cat.order, order = index, mats = K.Mats(id) }
            n = n + 1
        end
    end
    if n == 0 then return end
    local c = Char()
    local before = 0
    for _ in pairs(c.recipes[prof] or {}) do before = before + 1 end
    c.recipes[prof] = list
    if n ~= before then
        ns.Print("Loaded %d %s recipes.", n, prof == "enchanting" and "Enchanting" or "Tailoring")
    end
    ns.Changed()
end

local pending = false
local function Later()
    if pending then return end
    pending = true
    C_Timer.After(0.5, function()
        pending = false
        pcall(K.ScanRecipes)
    end)
end

local spellPending = false
local function SpellsLater()
    if spellPending then return end
    spellPending = true
    C_Timer.After(1, function()
        spellPending = false
        K.ScanSpells()
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("TRADE_SKILL_SHOW")
events:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
events:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" or event == "SPELLS_CHANGED" then
        SpellsLater()
    else
        Later()
    end
end)
