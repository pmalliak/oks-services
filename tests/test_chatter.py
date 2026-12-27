# Chat lines that must or must not become requests. Needs: pip install lupa. Run: python3 tests/test_chatter.py
import lupa.lua51 as lupa, sys
L = lupa.LuaRuntime()
src = open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', 'Match.lua')).read()
L.execute('strtrim=function(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end; ns = {}; issecretvalue=function() return false end')
f, _ = L.eval('function(src) local c, e = loadstring(src); return c or error(e), 0 end')(src)
f('OKSServices', L.eval('ns'))
L.execute('''
ns.Match.SetWords("lf, looking for, wtb, need, needs, needed, anyone, anybody, someone, somebody, pls, plz, please, buy, buying, want, sell me, can i get, can someone, can anyone", "")
svc = { enchAny = true, tailorAny = true, water = true, food = true,
  portal = { cities = { Ironforge = true, Stormwind = true, Darnassus = true }, anyCity = true },
  recipes = {}, custom = {} }
function check(t)
  local line = ns.Match.Read(t)
  if ns.Match.Ignored(line) then return "IGNORED" end
  if not ns.Match.Asking(line) then return "no ask" end
  local f = ns.Match.Find(line, svc); local o = {}
  for _, x in ipairs(f) do o[#o+1] = x.label end
  return #o > 0 and table.concat(o, ", ") or "none"
end''')
cases = [("what is an enchanting bot check?", False),
 ("LF enchanter with arcanum of rapidity", False), ("lf enchanter for libram of focus", False),
 ("can u use both |cffffffff|Hitem:8173::::::::60:::::|h[Thick Armor Kit]|h|r and an enchant on an item? or is it just one of them?", False),
 ("do enchants stack with sharpening stones?", False), ("does a new enchant replace the old one", False),
 ("can u enchant for me?", True), ("can u do both enchants?", True), ("can someone do both enchants", True), ("is any enchanter around?", True),
 ('Anyone wanna trade services? Need help with a quest (twinking), will provide Enchanting "Forever"', False),
 ("offering enchants, pst", False), ("will do enchanting in return for a summon", False),
 ("can anyone provide an enchanter?", True), ("LF someone offering enchants", True),
 ("yeah. they have bots that invite anyone that types enchant", False),
 ("yeah. they have bots that invite anyone that types...", False),
 ("why is enchanting so expensive?", False),
 ("how does enchanting work", False),
 ("LF enchanter", True), ("anyone enchanting?", True), ("need enchanter pls", True),
 ("how much for an enchanter? lf enchanter", True),
 ("how much for enchant?", True), ("any enchanter around?", True),
 ("what enchanter can do this? need one", True),
 ("how do i get to IF? any mage port pls", True),
 ("LF portal to IF", True), ("WTB water", True), ("LF tailor", True),
 ("whats up, anyone have water?", True),
 ("Do you want ot be like Rambo ?! |cffffd000|Henchant:20030|h[Enchant 2H Weapon - Superior Impact]|h|r get this enchant on you!", False),
 ("do you need enchants? pst", False), ("Get this enchant today, cheap", False),
 ("can i get this enchant pls? need enchanter", True), ("want to get this enchant, lf enchanter", True),
 ("LF enchanter, do you have time?", True),
 # Listed as "Portal (no city named)", which Core.lua never auto-invites (0.8.11).
 ("is there a proper tip for mages for TP to capital citys?", True)]
bad=0
for t, want in cases:
    r = L.eval('check')(t); got = r not in ("IGNORED","no ask","none")
    flag = "ok " if got==want else "BAD"; bad += got!=want
    print(flag, repr(t), "->", r)
# Rank words with typos read as the rank ("leser" = lesser), so a plain recipe is too weak/strong.
too = L.eval('function(t, rank) return ns.Match.TooStrong(ns.Match.Read(t), { group = "enchanting", rank = rank }) end')
for t, rank, want in [("WTB Leser agility for two hand", 3, True), ("WTB lesser agility 2h", 3, True),
                      ("WTB agility for two hand", 3, False), ("LF greter agility 2h", 3, True),
                      ("LF leser agility 2h", 2, False), ("need superor stamina", 3, True),
                      ("need agility on 2h lesson", 3, False)]:
    got = too(t, rank); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "too strong", repr(t), rank, "->", got)
# A linked enchant you do not have is not a general "LF enchanter".
L.execute('svc5 = { enchAny = true, recipes = { { id = 1, group = "enchanting", label = "Cloak - Greater Defense", rank = select(2, ns.Match.Family("enchanting", "Enchant Cloak - Greater Defense")), rules = ns.Match.EnchantRules("Enchant Cloak - Greater Defense") } }, custom = {} }; function lnk(t) local f = ns.Match.Find(ns.Match.Read(t), svc5); return f[1] and f[1].label or "none" end')
for t, want in [("LF enchanter |cffffd000|Henchant:13746|h[Enchanting: Enchant Cloak - Superior Defense]|h|r", "none"),
                ("LF enchanter |cffffd000|Henchant:13746|h[Enchanting: Enchant Cloak - Greater Defense]|h|r", "Cloak - Greater Defense"),
                ("LF enchanter", "Enchanter")]:
    got = L.eval('lnk')(t); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "linked", repr(t), "->", got)
# Plain "weapon" is the one-hand enchant: a two-hand recipe needs "2h" or its exact number.
L.execute('svc6 = { enchAny = true, recipes = { { id = 1, group = "enchanting", label = "2H SP", amount = 30, effect = { SP = true }, rules = ns.Match.EnchantRules("Enchant 2H Weapon - Mighty Spell Power") }, { id = 2, group = "enchanting", label = "2H Agi", amount = 25, effect = { AGI = true }, rules = ns.Match.EnchantRules("Enchant 2H Weapon - Agility") } }, custom = {} }; function wpn(t) local f = ns.Match.Find(ns.Match.Read(t), svc6); return f[1] and f[1].label or "none" end')
for t, want in [("wtb enchant weapon spell power", "none"), ("wtb enchant 2h weapon spell power", "2H SP"),
                ("lf 2h spell power", "2H SP"), ("lf 25 agi wep", "2H Agi"), ("lf agi weapon", "none")]:
    got = L.eval('wpn')(t); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "weapon", repr(t), "->", got)
# A rank word right before another enchant's effect does not count for this recipe.
too2 = L.eval('function(t, rank, eff) return ns.Match.TooStrong(ns.Match.Read(t), { group = "enchanting", rank = rank, effect = { [eff] = true } }) end')
for t, rank, effn, want in [("LF Enchanter: Boots - Speed (+8% MS), Chest - Major Intellect (+10 Int), Bracer - Greater Spellpower (+16 SP)", 3, "SPEED", False),
                            ("LF chest major intellect", 3, "INT", True), ("LF greater boots agility", 3, "AGI", True)]:
    got = too2(t, rank, effn); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "rank binding", repr(t), "->", got)
# A number next to the effect must be the recipe's own amount.
amt = L.eval('function(t, a) return ns.Match.TooStrong(ns.Match.Read(t), { group = "enchanting", amount = a, effect = { AGI = true } }) end')
eff = L.eval('function(t) local l = ns.Match.Read(t); local o = {}; for i, c in ipairs(l.canon) do o[#o+1] = c end; return table.concat(o, " ") end')
print(eff("Does any enchanter know +7 agility enchant on bracer"))
for t, a, want in [("Does any enchanter know +7 agility enchant on bracer", 9, True),
                   ("Does any enchanter know +7 agility enchant on bracer", 3, True),
                   ("Does any enchanter know +7 agility enchant on bracer", 7, False),
                   ("LF agility on bracer", 9, False), ("LF 9 agi bracer", 9, False),
                   ("LF agility bracer 5 gold tip", 9, False), ("LF +7 or +9 agi bracer", 9, False)]:
    got = amt(t, a); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "amount", repr(t), a, "->", got)
cru = L.eval('function(t) return ns.Match.TooStrong(ns.Match.Read(t), { group = "enchanting", amount = 100, effect = { crusader = true } }) end')
for t, a, want in [("LF enchanter with crusader! <3 will tip", 0, False), ("LF crusader 2 times", 0, False)]:
    got = cru(t); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "named", repr(t), "->", got)
for t, a, want in [("LF agi <3 on bracer", 9, False), ("LF 7 agi bracer <3", 9, True)]:
    got = amt(t, a); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "heart", repr(t), a, "->", got)
# Several slots named: an effect goes with its own slot.
L.execute("""
local rules = ns.Match.EnchantRules("Enchant Bracer - Greater Spellpower")
svc2 = { recipes = { { id = 1, group = "enchanting", label = "Bracer SP", rules = rules } }, custom = {} }
function slots(t) return #ns.Match.Find(ns.Match.Read(t), svc2) > 0 end""")
for t, want in [("If enchanter with Enchant Weapon - Spell Power and Bracer - Stamina pst", False),
                ("wtb spellpower on weapon and agility on bracer", False),
                ("LF spellpower bracer", True), ("LF weapon crusader and bracer spellpower", True),
                ("WTB spellpower on bracer and weapon", True), ("WTB agility on boots and spellpower on bracer", True)]:
    got = L.eval('slots')(t); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "slots", repr(t), "->", got)
# Several enchants asked: missing = named slots/effects no matched recipe covers.
L.execute('function miss(t) return ns.Match.Find(ns.Match.Read(t), svc2).missing end')
for t, want in [("LF weapon crusader and bracer spellpower", True), ("LF spellpower bracer", False),
                ("WTB spellpower on bracer and weapon", True), ("WTB agility on boots and spellpower on bracer", True),
                ("LF enchanter for bracer spell power pls", False), ("lf ench bracer sp and bracer stam", True)]:
    got = L.eval('miss')(t) is not None; flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "missing", repr(t), "->", L.eval('miss')(t))
# Sellers talking to buyers: "if you need X lemme know", "lvling enchanting".
for t, want in [("SW, lvling enchanting, if you need |cffffd000|Henchant:13933|h[Enchanting: Enchant Shield - Greater Stamina]|h|r lemme know, 2g (i have the mats)", True),
                ("if anyone needs a port to IF pst", True), ("leveling my tailoring, cheap bags", True),
                ("LF enchanter crusader, i bring mats if you need more", False),
                ("LF enchanter shield stamina, will tip", False)]:
    got = bool(L.eval('ns.Match.Ignored')(L.eval('ns.Match.Read')(t), "")); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "seller", repr(t), "->", got)
# Skill words: "165 mining" is the profession, not the glove enchant.
L.execute("""
svc3 = { recipes = { { id = 1, group = "enchanting", label = "Gloves - Mining", rules = ns.Match.EnchantRules("Enchant Gloves - Mining") },
  { id = 2, group = "enchanting", label = "Gloves - Advanced Mining", rules = ns.Match.EnchantRules("Enchant Gloves - Advanced Mining") } }, custom = {} }
function skill(t) return #ns.Match.Find(ns.Match.Read(t), svc3) > 0 end""")
for t, want in [("Anyone with 165 mining? I need some steel smelt.", False), ("LF miner with mining 200", False),
                ("LF mining on gloves", True), ("WTB mining enchant", True), ("lf enchanter gloves advanced mining", True)]:
    got = L.eval('skill')(t); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "skill", repr(t), "->", got)
# A linked relic is not a plain "LF enchanter", even with no item info from the game.
L.execute('svc4 = { enchAny = true, recipes = {}, custom = {} }; function gen(t) return #ns.Match.Find(ns.Match.Read(t), svc4) > 0 end')
for t, want in [("LF ENCHANTER FOR |cffa335ee|Hitem:22398::::::::60:::::|h[Idol of Swiftness]|h|r", False),
                ("LF Enchanter |cffa335ee|Hitem:23201::::::::60:::::|h[Libram of Divinity]|h|r", False),
                ("LF Enchanter", True), ("LF enchanter |cff0070dd|Hitem:14344::::::::60:::::|h[Large Brilliant Shard]|h|r have mats", True)]:
    got = L.eval('gen')(t); flag = "ok " if got == want else "BAD"; bad += got != want
    print(flag, "relic", repr(t), "->", got)
sys.exit(1 if bad else 0)
