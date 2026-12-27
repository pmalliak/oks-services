-- Match.lua: reads a chat line and works out which of your services it asks for.
local ADDON, ns = ...

local M = {}
ns.Match = M

-- Words ----------------------------------------------------------------------
-- Every word of a chat line is lowercased and mapped to a "canon" token, so
-- "agi", "agil" and "agility" all read as AGI. Words that are not listed stay
-- as they are.

local CANON = {}
local function Canon(token, ...)
    for i = 1, select("#", ...) do CANON[select(i, ...)] = token end
end

Canon("PORT", "port", "ports", "portal", "portals", "prt", "porta", "portl", "pport", "portt",
    "teleport", "teleports", "tele", "tp", "tps", "telly")
Canon("WATER", "water", "waters", "h2o", "drink", "drinks", "wata", "watter", "wather", "woter", "watr", "wtr")
Canon("FOOD", "food", "foods", "bread", "breads", "fud", "foood", "muffin", "muffins")
Canon("ENCH", "ench", "enchant", "enchants", "enchanter", "enchanters", "enchanting", "enchnt", "enchat", "enchanteur")
Canon("TAILOR", "tailor", "tailors", "tailoring", "taylor", "tailer")

-- Enchant slots.
Canon("2H", "2h", "2hander", "2handed", "twohand", "twohanded", "2hand")
Canon("WEAPON", "weapon", "weapons", "wep", "weap", "wpn", "1h", "mh", "1hand")
Canon("BOOTS", "boots", "boot", "feet", "foot")
Canon("BRACER", "bracer", "bracers", "wrist", "wrists", "bracelet", "bracelets", "bracers")
Canon("GLOVES", "gloves", "glove", "hands", "hand", "gauntlets")
Canon("CHEST", "chest", "robe", "chestpiece", "cheast", "chesst")
Canon("CLOAK", "cloak", "cloack", "clok", "cape", "back")
Canon("SHIELD", "shield", "shld", "sheild")
Canon("NECK", "neck", "necklace", "neckle", "neckless", "necklase", "amulet", "ammy", "amu", "pendant")
Canon("RING", "ring", "rings", "finger")
Canon("HEAD", "head", "helm", "helmet", "hat")
Canon("SHOULDER", "shoulder", "shoulders", "shoulderpads", "spaulders")
Canon("LEGS", "legs", "leg", "pants", "leggings")
Canon("BELT", "belt", "waist", "girdle")
Canon("OFFHAND", "offhand", "oh")

-- Stats and other effects.
Canon("AGI", "agi", "agil", "agility", "agy", "agili", "ag")
Canon("STR", "str", "stre", "stren", "strength", "strenght", "strengh")
Canon("STAM", "sta", "stam", "stamina")
Canon("INT", "int", "intel", "intellect", "inte", "intelect")
Canon("SPI", "spi", "spirit", "spr", "spir")
Canon("STATS", "stats", "stat", "allstats")
Canon("HEALTH", "health", "hp")
Canon("MANA", "mana", "mp")
Canon("DEF", "def", "defense", "defence")
Canon("HEAL", "heal", "healing", "heals")
Canon("SP", "sp", "spell", "spellpower", "spelldamage")
Canon("RESIST", "resist", "resistance", "resistances", "res", "resi")
Canon("ARMOR", "armor", "armour", "protection")
Canon("SPEED", "speed", "runspeed", "ms")

-- Words that never decide what an enchant is ("Greater Agility" is asked as "agi").
local QUALIFIER = {
    minor = true, lesser = true, greater = true, major = true, superior = true, excellent = true,
    mighty = true, advanced = true, power = true, enchant = true, the = true, of = true,
}
local RANK_WORD = { minor = true, lesser = true, greater = true, major = true, superior = true, excellent = true, advanced = true }
-- Effects that need the slot too: "agi" alone could be a cloak, boots or a weapon.
local NEEDS_SLOT = {
    AGI = true, STR = true, STAM = true, INT = true, SPI = true, STATS = true, HEALTH = true,
    MANA = true, DEF = true, HEAL = true, SP = true, RESIST = true, ARMOR = true,
}
local SLOT = {
    ["2h weapon"] = "2H", weapon = "WEAPON", boots = "BOOTS", bracer = "BRACER", gloves = "GLOVES",
    chest = "CHEST", cloak = "CLOAK", shield = "SHIELD", neck = "NECK", ring = "RING", head = "HEAD",
    shoulder = "SHOULDER", shoulders = "SHOULDER", legs = "LEGS", belt = "BELT", ["off-hand"] = "OFFHAND",
    offhand = "OFFHAND", bracers = "BRACER", glove = "GLOVES", feet = "BOOTS", back = "CLOAK", wrist = "BRACER",
}
-- Every slot token: a line that names another slot is not asking for this enchant
-- ("neck deflection" is not "Bracer - Deflection").
local ALL_SLOTS = { "2H", "WEAPON", "BOOTS", "BRACER", "GLOVES", "CHEST", "CLOAK", "SHIELD",
    "NECK", "RING", "HEAD", "SHOULDER", "LEGS", "BELT", "OFFHAND" }

-- Equip slot of a linked item, as a slot token.
local EQUIP_SLOT = {
    INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER", INVTYPE_CHEST = "CHEST",
    INVTYPE_ROBE = "CHEST", INVTYPE_WAIST = "BELT", INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "BOOTS",
    INVTYPE_WRIST = "BRACER", INVTYPE_HAND = "GLOVES", INVTYPE_FINGER = "RING", INVTYPE_CLOAK = "CLOAK",
    INVTYPE_SHIELD = "SHIELD", INVTYPE_HOLDABLE = "OFFHAND", INVTYPE_2HWEAPON = "2H",
    INVTYPE_WEAPON = "WEAPON", INVTYPE_WEAPONMAINHAND = "WEAPON", INVTYPE_WEAPONOFFHAND = "WEAPON",
}

local NOT_GEAR = { INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_BAG = true,
    INVTYPE_QUIVER = true, INVTYPE_AMMO = true, INVTYPE_PROFESSION_TOOL = true, INVTYPE_PROFESSION_GEAR = true }

-- Portal cities. Short names that are also English words ("if") only count
-- next to a portal word or "to": "port to if" yes, "pst if you can" no.
local CITY_WORDS = {
    ["Stormwind"] = { "sw", "stormwind", "storm", "stormwnd", "stromwind", "stw" },
    ["Ironforge"] = { "if", "ironforge", "forge", "ironforg", "ifr" },
    ["Darnassus"] = { "darn", "darna", "darnassus", "darnasus", "darnas", "darnasis", "darnassos", "darnasos", "dar" },
    ["Orgrimmar"] = { "org", "orgri", "orgrimar", "orgrimmar", "ogri", "og", "orgr" },
    ["Undercity"] = { "uc", "undercity", "undercit" },
    ["Thunder Bluff"] = { "tb", "thunderbluff", "thunder", "bluff" },
    ["Exodar"] = { "exodar", "exo" },
    ["Silvermoon"] = { "silvermoon", "smc", "silvermon" },
    ["Shattrath"] = { "shatt", "shattrath", "shat", "shatrath" },
    ["Dalaran"] = { "dala", "dalaran", "dal", "dalaram" },
    ["Theramore"] = { "theramore", "thera", "theramor" },
    ["Stonard"] = { "stonard" },
}
local AMBIGUOUS = { ["if"] = true, oh = true, head = true, og = true, dar = true, dal = true, back = true, ms = true, res = true, hand = true }
M.CITY_WORDS = CITY_WORDS

-- The city a token names, for every city we know a portal to.
local cityByWord = {}
function M.SetCities(list)
    wipe(cityByWord)
    -- Every city we have words for, so "port to org" on an Alliance mage reads
    -- as a city you do not offer, not as "no city named".
    for city, words in pairs(CITY_WORDS) do
        for _, w in ipairs(words) do cityByWord[w] = city end
    end
    for _, city in ipairs(list) do
        local words = CITY_WORDS[city]
        if words then
            for _, w in ipairs(words) do cityByWord[w] = city end
        end
        -- A city we have no words for (new on this server): its own name and its first word.
        local low = city:lower()
        cityByWord[low:gsub("[^%w]", "")] = city
        local first = low:match("^(%w+)")
        if first and #first >= 4 then cityByWord[first] = city end
    end
end

-- Typos -------------------------------------------------------------------
-- A word of 6+ letters that is one slip away from a key word (a letter swapped
-- with its neighbour, missing, extra or wrong) reads as that word: "protal",
-- "darnasuss", "enchnater", "crusadr". The first letter must be right.
local FUZZY = {}
for w in ([[portal portals teleport enchant enchanter enchanting enchants tailor tailoring
    stormwind ironforge darnassus orgrimmar undercity thunderbluff silvermoon shattrath dalaran theramore exodar
    crusader agility stamina strength intellect spirit spellpower healing necklace bracer bracers
    weapon gloves shield shoulder]]):gmatch("%S+") do FUZZY[#FUZZY + 1] = w end

local function OneSlip(a, b)
    local la, lb = #a, #b
    if math.abs(la - lb) > 1 then return false end
    local i = 1
    while i <= la and i <= lb and a:byte(i) == b:byte(i) do i = i + 1 end
    if la == lb then
        -- one wrong letter, or two neighbours swapped
        if a:sub(i + 1) == b:sub(i + 1) then return true end
        return a:byte(i) == b:byte(i + 1) and a:byte(i + 1) == b:byte(i) and a:sub(i + 2) == b:sub(i + 2)
    end
    if la > lb then a, b = b, a end
    return a:sub(i) == b:sub(i + 1)   -- one letter missing
end

local fuzzyCache = {}
local function Unslip(w)
    if #w < 6 or w:find("%d") then return w end
    local hit = fuzzyCache[w]
    if hit == nil then
        hit = false
        for _, target in ipairs(FUZZY) do
            if target:byte(1) == w:byte(1) and target ~= w and OneSlip(w, target) then hit = target break end
        end
        fuzzyCache[w] = hit
    end
    return hit or w
end

-- Rank words with a typo ("leser", "greter", "superor", "minr" is too short)
-- read as the rank, so a lesser ask is not taken for the normal recipe.
local RANK_FUZZY = { "minor", "lesser", "greater", "major", "superior", "excellent", "advanced", "mighty" }
local rankCache = {}
local function UnslipRank(w)
    if #w < 5 or w:find("%d") or RANK_WORD[w] then return w end
    local hit = rankCache[w]
    if hit == nil then
        hit = false
        for _, target in ipairs(RANK_FUZZY) do
            if target:byte(1) == w:byte(1) and OneSlip(w, target) then hit = target break end
        end
        rankCache[w] = hit
    end
    return hit or w
end

-- Reading a line ----------------------------------------------------------

-- Turns a chat line into plain lowercased words, and collects the item and
-- spell links in it (a link names exactly what is asked for).
function M.Read(text)
    local items, spells = {}, {}
    for id in text:gmatch("|Hitem:(%d+)") do items[tonumber(id)] = true end
    for id in text:gmatch("|Henchant:(%d+)") do spells[tonumber(id)] = true end
    for id in text:gmatch("|Hspell:(%d+)") do spells[tonumber(id)] = true end
    for id in text:gmatch("|Htrade:[^:]*:(%d+)") do spells[tonumber(id)] = true end
    local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
    plain = plain:gsub("<3+", " ")   -- a heart, not a number
    plain = plain:gsub("|T.-|t", ""):gsub("{.-}", " ")
    -- Item and spell names in links ("[Holy Bologna: ...]") are not words of
    -- the ask; the link itself is read above.
    -- A recipe scroll link with no ask for the work around it ("WTB [Formula:
    -- ...]") is someone buying the recipe itself, not an enchant.
    local scroll = plain:find("%[Formula:") or plain:find("%[Pattern:")
    local buysRecipe = false
    if scroll then
        buysRecipe = true
        local outside = plain:gsub("%[.-%]", " "):lower()
        for w in outside:gmatch("%a+") do
            w = Unslip(w)
            if CANON[w] == "ENCH" or CANON[w] == "TAILOR" or w == "craft" or w == "make" or w == "made"
                or w == "crafter" or w == "tailor" then
                buysRecipe = false
            end
        end
    end
    -- A recipe scroll link ("[Formula: Enchant Chest - Major Stamina]") names
    -- what they want made, so its words do count.
    local low = plain:gsub("%[(.-)%]", function(name)
        local made = name:match("^Formula:%s*(.+)$") or name:match("^Pattern:%s*(.+)$")
            -- A linked enchant ("[Enchanting: Enchant Cloak - Superior Defense]")
            -- names the slot and the effect they want.
            or name:match("^Enchanting:%s*(Enchant%s.+)$") or name:match("^(Enchant%s.+%s%-%s.+)$")
        return made and (" " .. made .. " ") or " "
    end):lower()
    low = low:gsub("two[%s%-]?hand[a-z]*", "2h"):gsub("2[%s%-]hand[a-z]*", "2h")
    low = low:gsub("thunder%s+bluff", "thunderbluff"):gsub("spell%s+power", "spellpower")
    low = low:gsub("run%s+speed", "runspeed"):gsub("all%s+stats", "allstats")
    -- "15agi" reads as "15 agi"; "2h" stays one word.
    low = low:gsub("(%d)(%a%a+)", "%1 %2")
    local words, canon = {}, {}
    for w in low:gmatch("[%w']+") do
        w = w:gsub("'", "")
        if w ~= "" then
            if not CANON[w] and not cityByWord[w] then w = UnslipRank(Unslip(w)) end
            words[#words + 1] = w
            canon[#canon + 1] = CANON[w] or w
        end
    end
    local set = {}
    for i, c in ipairs(canon) do
        -- An ambiguous short word counts only next to a portal word, "to" or "for".
        local w = words[i]
        if not AMBIGUOUS[w] or (canon[i - 1] == "PORT" or words[i - 1] == "to" or words[i - 1] == "for"
            or canon[i + 1] == "PORT" or NEEDS_SLOT[canon[i + 1] or ""]
            or NEEDS_SLOT[canon[i - 1] or ""]) then
            set[c] = true
            set[w] = true
        end
    end
    -- A linked piece of gear names its slot: "enchant [Darkmantle Cap] +8 agi"
    -- asks for a head enchant.
    local function AnySlot()
        for _, t in ipairs(ALL_SLOTS) do if set[t] then return true end end
        return false
    end
    if not AnySlot() and next(items) then
        local info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
        for id in pairs(items) do
            local ok, _, _, _, loc, _, class = pcall(info or error, id)
            local slot = ok and EQUIP_SLOT[loc or ""]
            if slot then set[slot] = true
            -- Gear in a slot no enchant of yours can go on (idol, libram, totem,
            -- trinket, wand...): still a slot, so not a plain "LF enchanter".
            -- Told by its equip slot, or by being a weapon or armor item at all.
            elseif ok and ((type(loc) == "string" and loc:find("^INVTYPE_") and not NOT_GEAR[loc])
                or class == 2 or class == 4) then set.OTHERSLOT = true end
        end
    end
    -- The same by name, whatever the game says about the item: "[Idol of
    -- Swiftness]", "[Libram of Hope]", "[Totem of ...]" are relics.
    if not AnySlot() then
        for name in plain:gmatch("%[(.-)%]") do
            local n = name:lower()
            if n:find("^idol of ") or n:find("^libram of ") or n:find("^totem of ") or n:find("^sigil of ")
                or n:find(" idol$") or n:find(" totem$") then set.OTHERSLOT = true end
        end
    end
    -- "4 stat enchant": all stats is only ever a chest enchant, so it names the chest.
    if set.STATS then
        local slot = false
        for _, t in ipairs(ALL_SLOTS) do if set[t] then slot = true end end
        if not slot then set.CHEST = true end
    end
    return {
        raw = text, plain = plain, low = " " .. table.concat(words, " ") .. " ",
        words = words, canon = canon, set = set, items = items, spells = spells,
        question = plain:find("?", 1, true) ~= nil,
        -- A link to a whole profession ("[Enchanting]"): what a seller posts.
        profLink = text:find("|Htrade:", 1, true) ~= nil,
        buysRecipe = buysRecipe,
    }
end

local function Has(line, token) return line.set[token] == true end

-- A rule is a list of tokens that must all be in the line (and optionally a list
-- that must not be). A phrase like "2h agi" makes the rule { "2H", "AGI" }.
local function RuleFromPhrase(phrase)
    local rule = {}
    local low = phrase:lower():gsub("two[%s%-]?hand[a-z]*", "2h")
    low = low:gsub("(%d)(%a%a+)", "%1 %2")
    for w in low:gmatch("[%w']+") do
        w = w:gsub("'", "")
        if w ~= "" then rule[#rule + 1] = CANON[w] or w end
    end
    return #rule > 0 and rule or nil
end

-- The built-in words for a token (PORT, WATER, FOOD), sorted, for the Words popup.
function M.WordsFor(token)
    local out = {}
    for w, t in pairs(CANON) do if t == token then out[#out + 1] = w end end
    table.sort(out)
    return table.concat(out, ", ")
end

function M.RulesFromText(text)
    local rules = {}
    for phrase in (text or ""):gmatch("[^,;]+") do
        local r = RuleFromPhrase(phrase)
        if r then rules[#rules + 1] = r end
    end
    return rules
end

-- A line naming several slots: true when this rule's effect clearly goes with
-- another slot. "Weapon - Spell Power and Bracer - Stamina" (slot first) does
-- not ask for spell power on bracer; "healing on neck and wrist and insight on
-- weapon" (effect first) asks for healing on both neck and wrist. When the
-- order is unclear it answers false.
local SLOT_SET
local function BoundElsewhere(line, rule)
    if not SLOT_SET then
        SLOT_SET = {}
        for _, t in ipairs(ALL_SLOTS) do SLOT_SET[t] = true end
    end
    local mine = {}
    for _, t in ipairs(rule) do if not SLOT_SET[t] then mine[t] = true end end
    local canon, words = line.canon, line.words
    local kind, n = {}, #canon          -- "s" own slot, "o" other slot, "e" own effect, "f" other effect
    local firstSlot, firstEffect, anyMine, anyOwn
    for i = 1, n do
        local c = canon[i]
        if SLOT_SET[c] then
            kind[i] = (c == rule.slot) and "s" or "o"
            if c == rule.slot then anyOwn = true end
            firstSlot = firstSlot or i
        elseif mine[c] then
            kind[i] = "e"; anyMine = true
            firstEffect = firstEffect or i
        elseif NEEDS_SLOT[c] or (M.IsNamedEnchant and M.IsNamedEnchant(words[i])) then
            kind[i] = "f"
            firstEffect = firstEffect or i
        end
    end
    if not (anyMine and anyOwn and firstSlot and firstEffect) then return false end
    if firstSlot < firstEffect then
        -- Slot first: an effect goes with the slot named before it.
        local last, ownTaken = nil, false
        for i = 1, n do
            local k = kind[i]
            if k == "s" or k == "o" then last = k
            elseif k == "e" and last == "s" then return false
            elseif k == "f" and last == "s" then ownTaken = true end
        end
        return ownTaken
    end
    -- Effect first: an effect goes with the slots after it, up to the next effect.
    local after, blocked = false, false
    for i = 1, n do
        local k = kind[i]
        if k == "e" then after = true
        elseif k == "f" then if after then blocked = true end after = false
        elseif k == "s" and after then return false end
    end
    return blocked
end

local function RuleHits(line, rule)
    for _, t in ipairs(rule) do
        -- A one-hand weapon enchant also goes on a two-hander: "2h" names its slot.
        -- And "25 agi wep" can mean the two-hand enchant: plain "weapon" names
        -- its slot too, unless they say one-hand. The number then picks the right one.
        if not Has(line, t) and not (t == "WEAPON" and rule.slot == "WEAPON" and Has(line, "2H"))
            and not (t == "2H" and rule.slot == "2H" and Has(line, "WEAPON")
                and not (line.set["1h"] or line.set.mh or line.set["1hand"] or line.set.onehand or line.set.dagger or line.set.dual)) then return false end
    end
    -- Another slot named only blocks it when its own slot is not named too:
    -- "healing on neck and wrist" still asks for the bracer one.
    local own = rule.slot and Has(line, rule.slot) and not (rule.slot == "WEAPON" and Has(line, "2H"))
    if rule.no then
        for _, t in ipairs(rule.no) do
            if Has(line, t) then
                if not own then return false end
                -- Several slots named: the effect must belong to this rule's slot.
                return not BoundElsewhere(line, rule)
            end
        end
    end
    return true
end

local function AnyRule(line, rules)
    for _, r in ipairs(rules) do
        if RuleHits(line, r) then return true end
    end
    return false
end

-- Words too common to name an enchant alone: they still need the slot.
local COMMON = {}
for w in ([[holy shadow fire frost nature arcane power damage spell spells attack weapon
    minor lesser greater superior major speed resistance protection blocking
    mining herbalism skinning fishing riding]]):gmatch("%S+") do COMMON[w] = true end
-- Profession and skill words: "anyone with 165 mining?" is about the skill.
-- They name the glove enchant only with the slot or an enchant word.
local SKILL_WORD = { mining = true, herbalism = true, skinning = true, fishing = true, riding = true }
local function DistinctName(t)
    return type(t) == "string" and #t >= 6 and t == t:lower() and not COMMON[t] and not NEEDS_SLOT[t]
end

-- Rules for an enchant, from its name: "Enchant Cloak - Greater Agility" is
-- asked as "cloak agi"; "Enchant Weapon - Crusader" just as "crusader".
function M.EnchantRules(name)
    local slotName, effect = name:match("^Enchant ([^%-]+) %- (.+)$")
    if not slotName then return nil end
    slotName = strtrim(slotName:lower())
    local slot = SLOT[slotName] or CANON[slotName] or slotName:gsub("[^%w]", "")
    local tokens, needsSlot = {}, false
    for w in effect:lower():gmatch("[%w']+") do
        w = w:gsub("'", "")
        local c = CANON[w] or w
        if not QUALIFIER[w] and c ~= slot and c ~= "WEAPON" and w ~= "skill" then
            tokens[#tokens + 1] = c
            if NEEDS_SLOT[c] then needsSlot = true end
        end
    end
    if #tokens == 0 then tokens = { (effect:lower():gsub("[^%w]", "")) } end
    -- One plain word ("Holy Power" -> "holy") is too loose alone: it needs the
    -- slot too, unless it is a well-known enchant name (crusader, fiery...).
    -- A long, unusual word ("Revelation") is a name on its own too.
    if #tokens == 1 and not (M.IsNamedEnchant and M.IsNamedEnchant(tokens[1])) and not DistinctName(tokens[1]) then needsSlot = true end
    local r = {}
    if needsSlot then r[1] = slot end
    for _, t in ipairs(tokens) do r[#r + 1] = t end
    -- Not when the line names another slot. A 2H enchant may be asked as "2h weapon".
    r.no, r.slot = {}, slot
    for _, other in ipairs(ALL_SLOTS) do
        if other ~= slot and not (slot == "2H" and other == "WEAPON") and not (slot == "WEAPON" and other == "2H") then r.no[#r.no + 1] = other end
    end
    local rules = { r }
    -- The whole effect name also works without the slot: "holy power".
    local full = {}
    for w in effect:lower():gmatch("[%w']+") do
        w = w:gsub("'", "")
        if not RANK_WORD[w] and w ~= "enchant" and w ~= "of" and w ~= "the" then full[#full + 1] = CANON[w] or w end
    end
    if #full >= 2 and needsSlot then
        full.no, full.slot = r.no, slot
        rules[2] = full
    end
    -- "LF mining enchant": a skill word with an enchant word, no slot needed.
    if #tokens == 1 and SKILL_WORD[tokens[1]] then
        rules[#rules + 1] = { "ENCH", tokens[1], no = r.no, slot = slot }
    end
    return rules
end

-- Ranks of the same enchant: "Minor Agility" < "Lesser" < plain < "Greater" ...
local RANK = { minor = 1, lesser = 2, greater = 4, advanced = 4, superior = 5, major = 6, excellent = 7, mighty = 7 }

-- The family a recipe belongs to, and its rank in it. For enchants the family is
-- slot plus effect ("cloak agility"); for crafted items the name without rank words.
function M.Family(group, name)
    local slotName, effect = name:match("^Enchant ([^%-]+) %- (.+)$")
    if group == "enchanting" and not slotName then return nil end
    local rank, words = 3, {}
    for w in (effect or name):lower():gmatch("[%w']+") do
        if RANK[w] then rank = RANK[w] else words[#words + 1] = w end
    end
    if not slotName then
        -- Tailoring: only items whose name has a rank word share a family.
        if rank == 3 then return nil end
        return "item:" .. table.concat(words, " "), rank
    end
    return slotName:lower() .. ":" .. table.concat(words, " "), rank
end

-- Rules for a crafted item: its whole name as a phrase.
function M.ItemPhrase(name)
    local low = (name or ""):lower():gsub("[^%w%s]", ""):gsub("%s+", " ")
    return " " .. strtrim(low) .. " "
end

-- Request words and ignore words ---------------------------------------------

local function WordSet(text)
    local set = {}
    for w in (text or ""):lower():gmatch("[^,]+") do
        w = strtrim(w)
        if w ~= "" then set[w] = true end
    end
    return set
end

local askWords, ignoreWords = {}, {}
function M.SetWords(ask, ignore)
    askWords, ignoreWords = WordSet(ask), WordSet(ignore)
end

local function HasWordOrPhrase(line, set)
    for w in pairs(set) do
        if w:find(" ", 1, true) then
            if line.low:find(" " .. w .. " ", 1, true) then return w end
        elseif line.set[w] then
            return w
        end
    end
end

-- LF2M, LFM and the like are groups looking for players, not people asking for a service.
local function GroupAd(line)
    for _, w in ipairs(line.words) do
        if w:match("^lf%d+m$") or w == "lfm" then return true end
    end
    return false
end

-- A seller lists their menu: two or more portal cities, or portals plus food
-- or water ("Ports SW/IF/Darn, water too"). A buyer asks for one thing.
local function MenuAd(line)
    local cities, seen = 0, {}
    for _, c in ipairs(line.canon) do
        local city = cityByWord[c]
        if city and line.set[c] and not seen[city] then
            seen[city] = true
            cities = cities + 1
        end
    end
    if cities >= 2 then return true end
    return false
end

-- A seller offers: "I can enchant it for ya", "I do ports", "anyone want
-- their weapon enchanted?", "who needs water?". A buyer asks for one thing.
local OFFER_VERB = { can = true, will = true, ["do"] = true, make = true, craft = true, offer = true,
    sell = true, selling = true, offering = true }
local SERVICE_TOKEN = { ENCH = true, TAILOR = true, PORT = true, WATER = true, FOOD = true }
local BUYER_WORD = { pay = true, tip = true, buy = true, give = true, need = true, get = true, use = true }
local WANT = { want = true, wants = true, need = true, needs = true, ["wanna"] = true }
local MATS_WORD = { mats = true, materials = true, mat = true, tip = true, gold = true, more = true }
local LEVELING = { lvling = true, leveling = true, levelling = true, lvlling = true, lvlin = true, skilling = true }
local function OfferAd(line)
    local w, c = line.words, line.canon
    for i = 1, #w do
        -- "i can enchant", "i do ports", "ill make water", "i can do enchants"
        if (w[i] == "i" or w[i] == "ill" or w[i] == "im") and OFFER_VERB[w[i + 1] or ""] then
            for k = i + 2, math.min(#w, i + 4) do
                if BUYER_WORD[w[k]] then break end    -- "i will pay for a port", "i can tip"
                if SERVICE_TOKEN[c[k]] then return true end
            end
        end
        -- "ill enchant it", "ill port you"
        if w[i] == "ill" and SERVICE_TOKEN[c[i + 1] or ""] then return true end
        -- "any priests want ...", "cheaper than ah": selling
        if w[i] == "any" and (w[i + 2] == "want" or w[i + 2] == "wants") then return true end
        if w[i] == "cheaper" and w[i + 1] == "than" then return true end
        -- "get your portals and water here", "ur ports": a service that is yours to get
        if (w[i] == "your" or w[i] == "ur") and (SERVICE_TOKEN[c[i + 1] or ""] or SERVICE_TOKEN[c[i + 2] or ""]) then return true end
        -- "portals here!", "water here"
        if SERVICE_TOKEN[c[i]] and w[i + 1] == "here" then return true end
        -- "tip what you want", "free portals"
        if (w[i] == "tip" or w[i] == "tips") and w[i + 1] == "what" then return true end
        if w[i] == "free" and SERVICE_TOKEN[c[i + 1] or ""] then return true end
        -- "do you want to be like Rambo?", "do you need enchants?": talking to buyers
        if w[i] == "do" and (w[i + 1] == "you" or w[i + 1] == "u") and WANT[w[i + 2] or ""] then return true end
        -- "if you need [enchant] lemme know", "if anyone wants a port": an offer
        if w[i] == "if" and (w[i + 1] == "you" or w[i + 1] == "u" or w[i + 1] == "anyone" or w[i + 1] == "any1"
            or w[i + 1] == "anybody" or w[i + 1] == "some1" or w[i + 1] == "someone") and WANT[w[i + 2] or ""]
            and not (MATS_WORD[w[i + 3] or ""] or MATS_WORD[w[i + 4] or ""]) then return true end
        -- "will provide enchanting", "offering ports", "enchants in return": their
        -- own service, offered. Not "can anyone provide an enchant".
        if w[i] == "provide" or w[i] == "provides" or w[i] == "providing" or w[i] == "offer" or w[i] == "offers" or w[i] == "offering" then
            local asked = false
            for k = math.max(1, i - 3), i - 1 do
                if w[k] == "anyone" or w[k] == "any1" or w[k] == "anybody" or w[k] == "someone" or w[k] == "some1"
                    or w[k] == "you" or w[k] == "u" or w[k] == "who" then asked = true end
            end
            if not asked then
                for k = i + 1, math.min(#w, i + 3) do
                    if SERVICE_TOKEN[c[k]] then return true end
                end
            end
        end
        if SERVICE_TOKEN[c[i]] and w[i + 1] == "in" and (w[i + 2] == "return" or w[i + 2] == "exchange") then return true end
        -- "lvling enchanting", "leveling my tailoring": a crafter looking for customers
        if LEVELING[w[i]] and (SERVICE_TOKEN[c[i + 1] or ""] or SERVICE_TOKEN[c[i + 2] or ""]) then return true end
        -- "get this enchant on you!", "get these enchants": an offer. Not "can i get this enchant".
        if w[i] == "get" and (w[i + 1] == "this" or w[i + 1] == "these") and SERVICE_TOKEN[c[i + 2] or ""] then
            local p = w[i - 1] or ""
            if not (p == "i" or p == "we" or p == "to" or p == "can" or p == "could" or p == "wanna") then return true end
        end
        -- "anyone want / anybody need / who needs" followed by a service or "their/your"
        if (w[i] == "anyone" or w[i] == "anybody" or w[i] == "who" or w[i] == "whos") and WANT[w[i + 1] or ""] then
            for k = i + 2, math.min(#w, i + 6) do
                if SERVICE_TOKEN[c[k]] or w[k] == "their" or w[k] == "your" or w[k] == "ur" then return true end
            end
        end
    end
    return false
end
M.OfferAd = OfferAd

-- An enchanter's advert: links their profession, or lists a menu of enchants
-- ("Crusader, Agility, Fiery, Spellpower, Healing, etc... choose"). A buyer
-- names one or two, usually with a slot.
local function EnchantAd(line)
    if line.profLink then return true end
    if line.low:find(" get enchanted ", 1, true) then return true end
    -- Someone naming slots ("stats chest, agi boots, str bracer") is shopping.
    for _, slot in ipairs(ALL_SLOTS) do if line.set[slot] then return false end end
    local n, seen = 0, {}
    for i, w in ipairs(line.words) do
        local c = line.canon[i]
        if (M.IsNamedEnchant(w) or NEEDS_SLOT[c]) and not seen[c] then
            seen[c] = true
            n = n + 1
        end
    end
    if n >= 4 then return true end
    return n >= 3 and (line.set.etc or line.set.choose or not M.SureAsk(line)) and true or false
end
M.EnchantAd = EnchantAd

-- Talk about a service, not an ask for one: "what is an enchanting bot
-- check?", "they have bots that invite anyone that types enchant".
local BOT_WORD = { bot = true, bots = true, botting = true, botter = true, botters = true, boting = true }
local QUESTION_OPENER = { what = true, whats = true, wat = true, wut = true, why = true, how = true,
    hows = true, whys = true }
local PRICE_WORD = { much = true, many = true, cost = true, costs = true, price = true, prices = true,
    charge = true, charging = true, gold = true, tip = true, g = true }
-- "can u use both an armor kit and an enchant?", "do enchants stack with
-- oils?": a question about how the game works, not an ask for the service.
local MECH_OPENER = { can = true, could = true, ["do"] = true, does = true, is = true, are = true, will = true, would = true }
local MECH_WORD = { both = true, stack = true, stacks = true, stacking = true, stackable = true, overwrite = true,
    overwrites = true, replace = true, replaces = true, together = true }
local function Mechanics(line)
    local w = line.words
    if not MECH_OPENER[w[1] or ""] then return false end
    -- "can someone do both enchants" is an ask: "both" needs a using word.
    local uses = line.set.use or line.set.have or line.set.put or line.set.apply or line.set.keep or line.set.wear
    for i = 2, #w do
        if MECH_WORD[w[i]] and (w[i] ~= "both" or uses) then return true end
        if w[i] == "same" and w[i + 1] == "time" then return true end
        if w[i] == "or" and (w[i + 1] == "is" or w[i + 1] == "just" or w[i + 1] == "only") then return true end
    end
    return false
end

local function Chatter(line)
    if Mechanics(line) then return true end
    -- A link names exactly what they want made: always an ask.
    if next(line.spells) or next(line.items) then return false end
    -- Bots come up when people talk about chat, never when they ask for a service.
    for _, w in ipairs(line.words) do if BOT_WORD[w] then return true end end
    -- One sentence that opens with "what/why/how" and has no clear ask in it
    -- is a question about the service ("what is enchanting good for?").
    -- "How much for crusader?" asks for a price, so it stays.
    if QUESTION_OPENER[line.words[1] or ""] then
        local body = line.plain:gsub("^%s+", ""):gsub("[%s%p]+$", "")
        if body:find("[%?%!%.,;]%s*%S") then return false end
        for _, w in ipairs(line.words) do if PRICE_WORD[w] then return false end end
        if M.SureAsk(line) then return false end
        return true
    end
    return false
end
M.Chatter = Chatter

function M.Ignored(line)
    if line.buysRecipe then return true end
    return HasWordOrPhrase(line, ignoreWords) ~= nil or GroupAd(line) or MenuAd(line) or OfferAd(line) or EnchantAd(line)
        or Chatter(line)
end

-- A clear ask: "LF", "need", "WTB", "looking for", "can someone"... or a
-- recipe link. "anyone?", "pls" or a bare question are less sure.
local SURE = {}
for _, p in ipairs({ "lf", "looking for", "wtb", "need", "needs", "needed", "can i get", "can i have",
    "can someone", "can anyone", "can somebody", "can anybody", "anyone can", "who can", "could someone",
    "could anyone", "could i get" }) do SURE[p] = true end
function M.SureAsk(line)
    if next(line.spells) or next(line.items) then return true end
    return HasWordOrPhrase(line, SURE) ~= nil
end

function M.Asking(line)
    return line.question or HasWordOrPhrase(line, askWords) ~= nil
end

-- What a line is about, for the History tab: your own services and the other
-- professions (so you can tell guildies what people look for).
local OTHER_PROFS = {
    { "Blacksmithing", "blacksmith blacksmiths blacksmithing bs smith armorsmith weaponsmith" },
    { "Alchemy", "alch alchemist alchemists alchemy alchy transmute transmutes xmute" },
    { "Leatherworking", "lw leatherworker leatherworkers leatherworking leatherwork" },
    { "Engineering", "engi engineer engineers engineering engy" },
    { "Cooking", "cook cooks cooking" },
    { "Jewelcrafting", "jc jewelcrafter jewelcrafting jeweler" },
    { "Lockpicking", "lockpick lockpicking lockbox lockboxes lockpicker" },
    { "Summon", "summon summons summ sumon summoning" },
    { "First Aid", "firstaid bandage bandages" },
}
local PROF_WORD = {}
for _, p in ipairs(OTHER_PROFS) do
    for w in p[2]:gmatch("%S+") do PROF_WORD[w] = p[1] end
end
local TOPIC_OF = { ENCH = "Enchanting", TAILOR = "Tailoring", PORT = "Portal", WATER = "Water", FOOD = "Food" }

-- The first topic the line names, or nil when it names none.
function M.Topic(line)
    for i, w in ipairs(line.words) do
        local t = TOPIC_OF[line.canon[i]] or PROF_WORD[w]
        if t then return t end
    end
    for _, slot in ipairs(ALL_SLOTS) do
        if line.set[slot] then return "Enchanting" end
    end
end

local FILLER = {}
for w in ([[lf lfm lfg looking for need needs needed wtb buy buying any anyone anybody someone
    who whos pls please plz plx can could i me my a an the to on of in at and or with w have got
    up some pay paying tip tips will mats mat own here now asap still is are u you ur do does make
    making craft crafting crafter it this that one x + mage mages lock warlock service services]]):gmatch("%S+") do FILLER[w] = true end

-- A short "what they want" key, so the same ask from different players groups
-- together: "+7 agility on boots" -> "boots agi 7".
function M.WantKey(line)
    local parts, seen = {}, {}
    for i, w in ipairs(line.words) do
        local c = line.canon[i]
        if not FILLER[w] and not TOPIC_OF[c] and not PROF_WORD[w] then
            local k = c:lower()
            if not seen[k] then
                seen[k] = true
                parts[#parts + 1] = k
                if #parts >= 4 then break end
            end
        end
    end
    return table.concat(parts, " ")
end

-- The match ------------------------------------------------------------------

-- Returns the list of services the line asks for, each { id, label, group }.
-- `services` is the table ns.Services() builds from your settings.
-- Names of well-known enchants. When a line names one of these and none of
-- your recipes matched, it asks for an enchant you cannot do, so it is not a
-- general "LF enchanter" request either ("LF enchanter crusader").
local NAMED_ENCHANTS = {}
for w in ([[crusader fiery lifesteal lifestealing icy chill unholy demonslaying demonslayer
    mongoose executioner soulfrost sunfire battlemaster spellsurge savagery potency
    winters mighty riding striking impact beastslayer beastslaying
    dodge deflection threat stealth vitality surefooted cats swiftness boar
    healing spellpower runspeed allstats revelation
    arcanum arcanums libram librams rapidity]]):gmatch("%S+") do NAMED_ENCHANTS[w] = true end

local function NamesEnchant(line)
    for _, w in ipairs(line.words) do
        if NAMED_ENCHANTS[w] then return true end
    end
    return false
end
M.NamesEnchant = NamesEnchant
function M.IsNamedEnchant(w) return NAMED_ENCHANTS[(w or ""):lower()] == true end

-- A plain stat (agility, stamina, spell power...): its enchants give a number.
function M.IsStat(t) return NEEDS_SLOT[t] == true end

function M.IsSlot(t)
    for _, s in ipairs(ALL_SLOTS) do if s == t then return true end end
    return false
end

-- True when the line asks for another enchant than this one: a different rank
-- word ("greater agility" when you know plain Agility) or a different number
-- next to the effect ("+7 agility" when yours gives 9 or 5).
local function TooStrong(line, r)
    if r.group ~= "enchanting" or M.loose then return false end
    -- A rank word asks for that rank: "lesser healing power" is not your
    -- Healing Power (higher or lower). No rank word = any of yours.
    if r.rank then
        local named, same = false, false
        for i, w in ipairs(line.words) do
            if RANK[w] and w ~= "mighty" then
                -- "Boots - Speed, Chest - Major Intellect": a rank word right
                -- before another enchant's effect says nothing about this one.
                local nxt = line.canon[i + 1]
                local others = nxt and nxt:match("^%u[%u%d]*$") and not M.IsSlot(nxt)
                    and r.effect and not r.effect[nxt]
                if not others then
                    named = true
                    if RANK[w] == r.rank then same = true end
                end
            end
        end
        if named and not same then return true end
    end
    -- A number next to the effect asks for exactly that enchant: "+7 agility"
    -- is neither your +9 nor your +3. Prices ("5g", "5 gold") do not count.
    if r.amount and r.effect then
        local canon, words = line.canon, line.words
        local other = false
        -- Several enchants in one line ("7 ag boots and 5 ag cloak"): the number
        -- that counts is the one at the effect word nearest to this recipe's slot.
        local allowed
        local slot = r.rules and r.rules[1] and r.rules[1].slot
        if slot then
            local best
            for i = 1, #canon do
                if r.effect[canon[i]] and NEEDS_SLOT[canon[i]] then
                    for k = 1, #canon do
                        if canon[k] == slot or (slot == "WEAPON" and canon[k] == "2H") or (slot == "2H" and canon[k] == "WEAPON") then
                            local dist = math.abs(i - k)
                            if not best or dist < best then best, allowed = dist, { [i] = true }
                            elseif dist == best then allowed[i] = true end
                        end
                    end
                end
            end
        end
        for i, w in ipairs(words) do
            local n = tonumber(w)
            local nxt = words[i + 1]
            if n and n > 0 and n < 1000 and not (nxt == "g" or nxt == "gold" or nxt == "s" or nxt == "silver") then
                for d = -2, 2 do
                    -- Only plain stats carry a number ("+7 agility"); Crusader does not.
                    if d ~= 0 and r.effect[canon[i + d] or ""] and NEEDS_SLOT[canon[i + d]] and (not allowed or allowed[i + d]) then
                        if n == r.amount then return false end
                        other = true
                    end
                end
            end
        end
        if other then return true end
        -- A one-hand stat enchant on a two-hander ("15 agi on 2h") only counts
        -- with its exact number: a bare "2h agility" means the two-hand enchant.
        if line.set["2H"] and r.rules and r.rules[1] and r.rules[1].slot == "WEAPON" then
            for t in pairs(r.effect) do if NEEDS_SLOT[t] then return true end end
        end
    end
    -- Plain "weapon" with no "2h" asks for the one-hand enchant: a two-hand
    -- recipe only counts with its exact number ("25 agi wep"), handled above.
    if r.rules and r.rules[1] and r.rules[1].slot == "2H" and line.set.WEAPON and not line.set["2H"] then
        return true
    end
    return false
end
M.TooStrong = TooStrong

-- /svc why <line>: for each of your enchant recipes that shares a word with
-- the line, say whether its words match and whether it was skipped as too strong.
function M.Why(line, services)
    local out = {}
    for _, r in ipairs(services.recipes or {}) do
        if r.group == "enchanting" then
            local words = r.rules and AnyRule(line, r.rules)
            local near = words
            if not near and r.rules then
                for _, rule in ipairs(r.rules) do
                    for _, t in ipairs(rule) do if line.set[t] then near = true end end
                end
            end
            if near then
                local strong = words and TooStrong(line, r)
                out[#out + 1] = { label = r.label, words = words and true or false, strong = strong,
                    amount = r.amount, rules = r.rules }
            end
        end
    end
    return out
end

-- A line asking for several enchants: the slots and effects it names that none
-- of the matched recipes cover ("weapon crusader and bracer spellpower" when
-- you only have the bracer one). nil when everything named is covered.
function M.Missing(line, matched)
    local covered, ench = {}, false
    for _, r in ipairs(matched) do
        if r.group == "enchanting" and r.rules then
            ench = true
            for _, rule in ipairs(r.rules) do
                for _, t in ipairs(rule) do covered[t] = true end
                if rule.slot then covered[rule.slot] = true end
            end
        end
    end
    if not ench then return nil end
    if covered["2H"] then covered.WEAPON = true end
    local out, seen = {}, {}
    for i, c in ipairs(line.canon) do
        local w = line.words[i]
        if (M.IsSlot(c) or NEEDS_SLOT[c] or NAMED_ENCHANTS[w]) and not covered[c] and not covered[w] and not seen[c] then
            seen[c] = true
            out[#out + 1] = w
        end
    end
    if #out > 0 then return table.concat(out, ", ") end
end

function M.Find(line, services)
    local found = {}
    local function Add(id, label, group, spell, item)
        found[#found + 1] = { id = id, label = label, group = group, spell = spell, item = item }
    end

    local function Extra(rules) return rules and #rules > 0 and AnyRule(line, rules) end
    if services.portal and (Has(line, "PORT") or Extra(services.portalRules)) then
        local any = false
        local seen = {}
        for _, c in ipairs(line.canon) do
            local city = cityByWord[c]
            if city and line.set[c] and not seen[city] then
                seen[city] = true
                any = true
                if services.portal.cities[city] then Add("portal:" .. city, "Portal: " .. city, "portal") end
            end
        end
        if not any and services.portal.anyCity then Add("portal:any", "Portal (no city named)", "portal") end
    end
    if services.water and (Has(line, "WATER") or Extra(services.waterRules)) then Add("water", "Water", "water") end
    if services.food and (Has(line, "FOOD") or Extra(services.foodRules)) then Add("food", "Food", "food") end

    local crafted = false
    local matched = {}
    for _, r in ipairs(services.recipes) do
        local hit = (r.spell and line.spells[r.spell]) or (r.item and line.items[r.item])
            or (((r.rules and AnyRule(line, r.rules))
            or (r.phrase and #r.phrase > 4 and line.low:find(r.phrase, 1, true))) and not TooStrong(line, r))
        if hit then
            crafted = true
            matched[#matched + 1] = r
            Add("recipe:" .. r.id, r.label, r.group, r.spell or r.id, r.item)
        end
    end
    found.missing = M.Missing(line, matched)
    for _, c in ipairs(services.custom) do
        if c.rules and AnyRule(line, c.rules) then Add("custom:" .. c.index, c.label, "custom") end
    end
    -- "LF enchanter" in general, but not "LF enchant neck deflection" when you have
    -- no neck enchant: a line that names a slot asks for that slot.
    local namesSlot = false
    for _, slot in ipairs(ALL_SLOTS) do if Has(line, slot) then namesSlot = true end end
    if Has(line, "OTHERSLOT") then namesSlot = true end
    -- Same for a line that names an effect ("4 stat enchant", "lf agility
    -- enchant"): they want that enchant, and none of yours matched it.
    local namesEffect = false
    for t in pairs(NEEDS_SLOT) do if Has(line, t) then namesEffect = true end end
    -- A linked recipe that is not one of yours is not a general ask either.
    local linked = next(line.spells) ~= nil
    if services.enchAny and Has(line, "ENCH") and not crafted and not namesSlot and not namesEffect and not linked and not NamesEnchant(line) then
        Add("enchAny", "Enchanter", "enchAny")
    end
    if services.tailorAny and Has(line, "TAILOR") and not crafted then Add("tailorAny", "Tailor", "tailorAny") end
    return found
end
