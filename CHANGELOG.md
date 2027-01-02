# Changelog

## 0.8.37

- Options, Messages: a text you changed in the message box was not saved (broken since 0.8.23). Fixed. Texts changed since then need to be typed in again.

## 0.8.36

- Fixed the game warning "OKSServices has been blocked from an action only available to the Blizzard UI" on a party invite with "Mark on me when I lead" set. The game does not let an addon set a raid mark by itself, so the addon no longer tries.
- Instead, while you lead a group and do not carry the mark you picked, a small mark button shows on the side list bar, left of the pause symbol. One click puts the mark on you, and the button goes away. The option (Options, Invites) is now called "Mark button when I lead".

## 0.8.35

- New option in Options, Invites: "Mark on me when I lead". Pick a raid mark (for example Diamond, the purple one) and the addon puts it on you when you lead a group, so the people you invited find you in the crowd. It is set once per group: take it off by hand and it stays off until your next group. Off by default.

## 0.8.34

- Link on a general request ("LF enchanter", "LF tailor", no recipe named) is no longer greyed out: a click sends your [Enchanting] or [Tailoring] link, the whole recipe list, with your line for that service. Shift-click sends just the link.
- On requests that do name a recipe, right-click Link has a new entry "My whole recipe list".
- The link is saved the last time you opened that profession window, so open it once per character.

## 0.8.33

- The automatic greeting on join was skipped after you used Link (or any other button of the addon) on that player, because the addon counted its own whisper as "you already wrote to them". Now only a greeting, or a line you typed yourself, skips the next greeting.

## 0.8.32

- Questions about how the game works are no longer listed: "can u use both [Thick Armor Kit] and an enchant on an item? or is it just one of them?", "do enchants stack with...", "does a new enchant replace the old one".
- "LF enchanter with arcanum of rapidity" is no longer a general Enchanter request: arcanum and libram name a specific head or leg enchant. If you switch on a libram enchant on the Services tab, it still matches that.

## 0.8.31

- "wtb enchant weapon spell power" was listed as your 2H Weapon - Mighty Spell Power. Plain "weapon" with no "2h" now means the one-hand enchant, so a two-hand recipe only matches when the line says 2h (or two hand), or gives that recipe's exact number ("25 agi wep").

## 0.8.30

- Offers are no longer listed as requests: "will provide Enchanting", "offering enchants", "enchants in return / in exchange". "Can anyone provide an enchant?" still counts as a request.

## 0.8.29

- The automatic greeting on join is skipped when you already wrote to that player in the last 5 minutes: a whisper (typed or from a button), an earlier greeting, or your own party chat while they were in your group. The minutes are in Options, Messages ("Skip Hi if I wrote them"); 0 greets always. The Hi button always sends.

## 0.8.28

- "LF enchanter [Enchanting: Enchant Cloak - Superior Defense]" was listed as a general Enchanter request although you do not know that enchant. A linked enchant is now read like typed words (slot, effect and rank), and a line that links a recipe you do not have is no longer a general "LF enchanter".

## 0.8.27

- A whisper that names an enchant you only have in another strength or rank ("+9 stam on shield" when yours gives 7) now opens a card with the closest enchants you know, marked "Not exact". It is never invited automatically. Public chat is unchanged: only exact matches are listed there.

## 0.8.26

- Party chat of someone already in your group now matches every recipe you know, also the ones switched off on the Services tab or by the preset in use. So with a preset like "Expensive" on, "haste on gloves" or a linked recipe in party chat still updates their card and readies the Link button. Public chat keeps following the switches.

## 0.8.25

- A request naming several enchants lost the ones without a rank word: in "Boots - Speed, Chest - Major Intellect, Bracer - Greater Spellpower" the words Major and Greater made Boots - Speed look like the wrong rank. A rank word now only counts for the enchant it stands in front of.

## 0.8.24

- Options, Ignored players: its own section. A box to add a name, then the list in alphabetical order with an x next to each name to stop ignoring them. No more comma separated text. With many names the list has pages.

## 0.8.23

- Options, Messages: one box instead of a long column of them. A dropdown picks which message you edit (Hi, Thanks, the line per service, the price lines, Not in my town), and the hint for it shows under the box.
- Options, Quick replies: its own section, one box per reply with an x to remove it and "+ Add a reply". No more ";" between them, so a reply can now contain a ";". Your current replies are carried over.
- Options, Adverts: the advert texts and the reminder moved to their own section.

## 0.8.22

- "can u do 7 ag boots and 5 ag cloak?" was not caught: "ag" now reads as agility.
- Several enchants with numbers in one line: each number goes with the slot next to it, so "7 ag boots and 5 ag cloak" picks the +7 boots and the +5 cloak enchant only.

## 0.8.21

- "LF ENCHANTER FOR [Idol of Swiftness]" was still listed as a general enchanter request. A linked idol, libram, totem or sigil is now told by its name too, and any linked weapon or armor item with no enchant slot counts the same way.

## 0.8.20

- Link adds your own line when the player is in your group but in another town: "I can teleport to where you are." Change or clear it in Options, Messages, "Not in my town" ({town} = where they are). Said once per request.

## 0.8.19

- Party chat typed in pieces is read together: "25 agi" and then "wep" from someone who joined now finds 2H Weapon - Agility, so Link is ready.
- "25 agi weapon" can mean the two-hand enchant: plain "weapon" names the 2H slot too (not with "1h"), and the number picks the right recipe.

## 0.8.18

- "Anyone with 165 mining? I need some steel smelt." no longer matches Gloves - Mining. Mining, herbalism, skinning, fishing and riding only count as an enchant with the slot ("mining on gloves") or an enchant word ("mining enchant").

## 0.8.17

- No wrong city check for people you invite yourself with the Invite button. It still runs for auto-invites.

## 0.8.16

- Services tab: two price buttons per recipe, each in its own column: "BoP mats" and "Fee".
- When both are set they are added and said as one fee: 10g BoP mats + 5g fee reads "15g fee". BoP mats alone still reads "10g for the BoP mats + optional tip."

## 0.8.15

- Link: the recipe is said once. The clickable link now stands where the name was: "[Enchant 2H Weapon - Spellblasting]: your mats + 10g fee" instead of the link followed by the name again.

## 0.8.14

- Two prices per recipe (Services tab, Mats+Fee column): left-click the button for your fee, right-click for what you ask for your own BoP mats. The button shows them as "10+5g".
- BoP mats price only: your line says "10g for the BoP mats + optional tip." Both: "10g BoP mats + 5g fee = 15g." Fee only: as before. All three lines can be changed in Options, Messages ({bop}, {fee}, {total}).
- The whisper menu shows the same prices in its lists, materials answer and order answer.

## 0.8.13

- Another enchanter's offer "lvling enchanting, if you need [Enchant Shield - Greater Stamina] lemme know, 2g (i have the mats)" is no longer listed. "if you need / if anyone wants ..." and "leveling enchanting / tailoring" now read as a seller.

## 0.8.12

- "LF Enchanter [Idol of Swiftness]" no longer counts as a general enchanter request: a linked idol, libram, totem, trinket or wand names gear that none of your enchants go on.

## 0.8.11

- A portal request with no city named ("LF mage port", "is there a tip for mage TP?") is never auto-invited. It stays in the list with the status "No city", and you can still invite by hand. If they whisper you a city, they are invited then.

## 0.8.10

- Thanks on a portal request thanks them and removes them from the group in one plain click (no shift). Other requests keep shift-click for the kick. Switch: Options, Messages.

## 0.8.9

- One-hand weapon enchants also match requests for a two-hander: "crusader on my 2h", "+15 agil on 2h weap" (your Weapon - Agility +15). A stat enchant needs its exact number there; a bare "2h agility" still means the two-hand enchant.

## 0.8.8

- Advert reminder: it only pings in a city or inn. On a flight path or out in the world it stays quiet and the Yell glow goes out; it pings again when you are back in a city.

## 0.8.7

- Side list: on a narrow list the title was squeezed into a dot at the left of the bar. It now shows "Services (3)" when it fits, just "(3)" when it does not, and nothing when even that has no room.

## 0.8.6

- Side list: the Pause button is now just the pause symbol (two bars), red while paused. No word.

## 0.8.5

- Side list: cards only. The Lines view, its Auto/Lines/Cards button on the bar and the "Line height" option are gone.

## 0.8.4

- Pause button on the side list bar (also /svc pause). While paused, requests are still listed but nothing is done on its own: no auto-invite, no greeting on join, no wrong city kick, no asking to join their group, no answers to the whisper menu. Your own clicks work as usual. Stays paused over /reload until you click it again.

## 0.8.3

- Libram enchants: "Add libram enchants" on the Services tab (next to "Add custom service") adds the head and leg arcanums as custom services, switched off: Focus, Protection, Rapidity, and the lesser Constitution, Resilience, Rumination, Tenacity and Voracity. Tick the ones you offer.
- Custom services have the Fee column too. A request for a service with a fee and no recipe to link gets a Price button where Link is: it whispers your fee line.

## 0.8.2

- Shift-click Thanks (thank and remove) with only that player in your party: the thank-you is whispered again. In party chat it was lost, because the kick ended the party first.

## 0.8.1

- Another enchanter's advert "Do you want to be like Rambo?! [Enchant 2H Weapon - Superior Impact] get this enchant on you!" was listed. Lines that talk to buyers ("do you want...", "do you need...", "get this enchant...") are now read as adverts and skipped. "Can I get this enchant" still counts as a request.

## 0.8.0

- Fees per recipe: the Services tab has a Fee column. Click the button in a recipe's row and type your price in gold (2.5 = 2g 50s; clear it for no fee).
- When a request matches a recipe with a fee, your whisper line (Whisper menu, Link) is the new "With a fee" line (Options, Messages; default "%s: bring the mats, + {fee} fee."), and quick replies about tips or "free" are left out of the menu for that player.
- Whisper menu: lists show the fee next to the enchant, the mats answer adds "My fee", and the order answer ends with the fee ({fee} also works in your own order text).

## 0.7.28

- New option "Hide and pause outside cities" (Options, Side list & button; off by default): when you leave a city or inn, the side list and the OKS button hide and chat is no longer read (no requests, no invites, no whisper menu). Back in a city or inn, everything returns on its own.

## 0.7.27

- Whisper and Thanks go to party chat, like Link already did, when the player is the only other one in your party. With more people in the group they stay whispers. One switch for all three in Options, Messages.

## 0.7.26

- Party chat of people who joined is read: when someone from your list is in your group and names an enchant, pattern or city in party or raid chat, it is added to their card and the Link button is ready. Other party talk changes nothing. Options, Invites, "Read party chat of people who joined" (on by default).

## 0.7.25

- "LF enchanter with crusader! <3 will tip" was skipped: the 3 of the heart was read as an enchant number. Numbers now only count for plain stat enchants (agility, stamina, spell power...), never for named ones like Crusader, and "<3" is never a number.

## 0.7.24

- Auto-invite per channel: Options, Channels has a second switch "auto-invite" next to each channel (Say, Yell, Whispers, Trade...). Off = requests from there are still listed, with the status Manual, and wait for your Invite click.

## 0.7.23

- A request naming several enchants is only auto-invited when you have all of them. When a named slot or effect is not covered by your matching recipes, the card reads "Not all" and waits for your click.

## 0.7.22

- A request naming several slots no longer matches an effect on the wrong slot: "Enchant Weapon - Spell Power and Bracer - Stamina" does not match your Bracer - Spellpower. "Healing on neck and wrist" still matches both.

## 0.7.21

- Side list: the icon left of the title is gone, so the title bar has more room.

## 0.7.20

- Link button: when the player is the only other one in your party, the link goes to party chat instead of a whisper. Switch in Options, Messages.

## 0.7.19

- A number in the request must be the number your enchant gives. "+7 agility on bracer" no longer matches your +9 or +3 agility (before, only a bigger number than yours was skipped). Prices such as "5g" or "5 gold" are not read as the enchant number.

## 0.7.18

- Rank words with a typo ("leser", "greter", "superor") now read as that rank, so "WTB leser agility for two hand" no longer matches your plain 2H Weapon - Agility.

## 0.7.17

- Link button swapped: a click whispers the link together with your line for their service, shift-click whispers just the link.

## 0.7.16

- Link shift-click sends the link together with your line for their service right away (party chat when they are in your group), instead of opening the chat box. "Edit in chat box" in the Link* right-click menu still lets you change it first.

## 0.7.15

- Chat about a service is no longer listed as a request. A line that talks about bots ("they have bots that invite anyone that types enchant") is skipped, and so is a single question that opens with what, why or how and has no clear ask in it ("what is an enchanting bot check?"). "How much for an enchant?" and lines with LF, need or WTB still count.

## 0.7.14

- "Advanced" is a rank word: "LF advanced skinning on gloves" no longer matches your Gloves - Skinning. Advanced Mining, Herbalism or Skinning still matches when you have that recipe.

## 0.7.13

- Thanks button: a click only whispers your thank-you line. Shift-click also removes them from the group. The "Thanks also removes them from the group" option is gone (shift-click does it when you want it).

## 0.7.12

- An enchant with a long, unusual one-word name matches without the slot: "LF enchanter for Revelation" now finds your Weapon - Revelation recipe (the Link button works). Short or common words (Holy Power, Fire...) still need the slot.
- Revelation is a known enchant name: if you don't have it, "LF enchanter for Revelation" is skipped, not invited as a general enchanter ask.

## 0.7.11

- Link button: a click whispers the matched recipe link at once. Shift-click puts the link and your line for their service in the chat box, so you can change it and press Enter.
- Link* (with a star) means the request could mean other ranks or recipes: right-click it for the menu (pick one, all of them, or edit in the chat box). Before, a click opened that menu.
- Shift-click when they are in your group goes to party chat (raid chat in a raid): on Link the chat box starts with /p, and Whisper opens the same menu of lines but says them in party chat.

## 0.7.10

- Wrong city kick: the game can quietly refuse a kick that no click started, so the addon said "kicking" and nothing happened. Two seconds later it now looks again. If they are still in the group, their card says "Wrong city, kick", you get a chat line and the alert sound, and one click on Kick removes them.
- The Kick button kicks by their party slot first (then by name), so a name with a realm or a hidden name no longer stops it.

## 0.7.9

- Go button (Scroll of Liminal Passage) shows for anyone in your group who is somewhere else, whatever the wrong city kick and I travel settings are. Before, it stayed hidden unless the kick was off or that service had I travel on.
- The scroll is also found in your bags by name, in case Forever gave it a different item ID than Season of Discovery.
- /svc where says, for each group member who asked you for something, whether the Go button shows and why not.
- Side list: Background opacity and Border opacity (Options, Side list & button, 0 to 100). At 0 only the rows and the title bar show.
- Side list: Grow upward. The title bar moves to the bottom, the newest request sits just above it, and the list grows up. The resize grip moves to the top right corner.

## 0.7.8

- Minimap button: the gold ring stays centred on the icon when a minimap button bar (EllesmereUI and others) resizes the button. It sat off to the bottom right before.

## 0.7.7

- People buying a recipe are skipped: "WTB [Formula: Enchant Weapon - Crusader]" is someone who wants the recipe scroll, not the enchant. A Formula or Pattern link only counts as an enchant or tailoring ask when the line also asks for the work ("LF enchant [Formula: ...]", "who can make [Pattern: ...]").

## 0.7.6

- A rank word asks for that exact rank: "LF bracer lesser heal power" no longer matches your Bracer - Healing Power, and "LF cloak lesser agility" no longer matches Cloak - Greater Agility. With no rank word ("LF bracer healing power"), any rank you have still matches.

## 0.7.5

- A linked piece of gear names its slot: "Anyone who can enchant [Darkmantle Cap] +8 agi?" is read as a head enchant, so it is not listed when you have no recipe for that slot (enchanters have no head enchants).
- Minimap button: round and small like the other addons' minimap buttons (icon in the gold ring), when it sits on the minimap. Floating free, it keeps the flat square look.

## 0.7.4

- "Stats" with no slot means the chest (it is the only stats enchant): "LF stats enchant" or "LF +3 stats" now match your Chest - Stats recipe, and "LF 4 stat enchant" is skipped when your best is +3.

## 0.7.3

- A line that names an enchant's effect without a slot ("LF 4 stat enchant", "LF agility enchant") is no longer read as a general "LF enchanter" ask. It is listed only when one of your recipes matches it, so you are not auto-invited for enchants you don't have.

## 0.7.2

- Target button on every request: Cards view (between Whisper and Link), Lines view ("T") and the main window. One click targets that player. Works out of combat only (the game blocks it in combat; the button tells you so).

## 0.7.1

- A recipe scroll link counts as the enchant it names: "LF ENCHANT [Formula: Enchant Chest - Major Stamina]" is read as asking for Chest - Major Stamina. If you know it, it is listed and invited as that recipe. If you don't, it is no longer listed as a general "Enchanter" ask (it used to be, because the link's words were skipped). Same for tailoring patterns.
- A card that was not auto-invited says why instead of "New": "Manual" when that service's Auto-invite switch is off (Services tab), "Invited before" when you invited them within the last 2 minutes (Options, Invites, "Invite again after").

## 0.7.0

- Profession link in adverts: write {ench} (or {tailor}) in your advert text and it is sent as your clickable [Enchanting] (or [Tailoring]) link. The link is saved when you open that profession window, so open it once per character. You can also shift-click any link into an advert box while you type in it.
- Advert reminder: the Yell button's menu has "Remind me every 2 min" (Enchanting or Portals and water). Picking one posts it now, then every 2 minutes the Yell button glows and your alert sound plays; one click on Yell posts it again. The game does not let addons post by themselves, so the click stays yours. Waits while you are in combat or in a dungeon, and is off again at each login.
- Minutes between reminders: Options, Messages, "Advert reminder (minutes)".
- Key binding: Key Bindings, AddOns, OKS Services, "Post your advert" (same as /svc ad, which now posts the reminder's advert).

## 0.6.0

- Presets: a Preset button next to Auto-inv/Manual (Requests tab and side list header). Set up the Services tab the way you want, then "Save current setup as..." and give it a name. Click a name to switch. A preset keeps which services and recipes are on, their Auto-invite and I travel switches, and the master auto-invite switch. A * after the name means you changed something since picking it ("Save changes" updates it). Rename and Delete are in the same menu. Macro: /svc preset Name.

## 0.5.9

- Typos are read: a word of 6 or more letters that is one slip away from a key word (swapped, missing, extra or wrong letter) counts as that word. "WTB Darnasus protal", "lf portla to stormwnid", "LF crusadr" now match.

## 0.5.8

- Ignore list: right-click (or shift-click) the x on a card to ignore that player. Their chat lines are never listed again; a whisper to you still counts. See or edit the list in Options, Invites, "Ignored players", or use /svc ignore Name, /svc unignore Name, /svc ignore.

## 0.5.7

- Enchanter adverts are skipped: a line that links a whole profession ("[Enchanting] ..."), says "get enchanted", or lists a menu of enchants with no slot ("Crusader, Agility, Fiery, Spellpower, Healing, etc").

## 0.5.6

- An order (!enchant ...) always lands on your list: no longer dropped for the 5 minutes after you removed that player's card, and an order from someone already listed moves their card to the top.

## 0.5.5

- Options: long notes get the room they need, so the Whisper menu note no longer runs into the first switch.

## 0.5.4

- Options: the whisper menu has its own "Whisper menu" section (on/off, hide from chat, order answer).
- The command words can be changed there: list, materials and order each take one or more words, split with commas. The first word is the one shown in the hints people get.

## 0.5.3

- Whisper menu: the order answer starts with "Order:" and is fully editable (Options, Messages, "Order answer"; {enchant} is the recipe link). A switch chooses whether the automatic text offers your own materials.
- Slot lists show the number for stat enchants: "1 Greater Agility +7, 2 Spirit +5".

## 0.5.2

- Whisper menu: option (on by default, Options, Messages) to keep the browsing out of your chat: the !enchants and !mats whispers and their answers are hidden. The order (!enchant ...) and its "Got it" answer still show.

## 0.5.1

- Whisper menu: the !mats answer and the "Got it" order whisper start with the clickable recipe link, followed by the materials and cost as text.

## 0.5.0

- Whisper menu for customers (Menu.lua, on by default, switch in Options, Messages):
  - `!enchants` lists your slots, `!enchants boots` lists that slot's enchants with numbers.
  - `!mats boots 2` (or `!mats boots agility`) gives the materials and an auction house estimate from Auctionator, TSM or Naowh prices.
  - `!enchant boots 2` orders it: it goes on your list like any request (auto-invite as usual) and they get a "Got it" whisper you can edit.
- Open your Enchanting window once after updating so the materials are saved.

## 0.4.29

- Lines asking for several enchants at once are caught: "WTB Healing on neck and wrist and insight on weapon" matches the neck, bracer and weapon ones. Naming another slot only rules an enchant out when its own slot is not named too.

## 0.4.28

- Adverts in Trade: the Yell menu now has Trade and Yell sections (Enchanting / Portals and water in each). Macros: /svc trade ench|port, /svc yell ench|port, and /svc ad ench|port uses your choice in Options, Messages (Trade by default).

## 0.4.27

- Services tab tidied: fixed columns with titles at the top (Auto-invite, I travel, Words), so each switch is always in the same place; profession and slot lines get a faint band.

## 0.4.26

- "Hide grey (trivial) recipes" only tidies the Services list now: grey recipes are still matched in chat (a grey neck enchant is still worth selling).

## 0.4.25

- Wrong city kick uses their party slot (party2, party3...) instead of the name. If the game still blocks the kick ("Interface action failed because of an AddOn"), the card says "Wrong city, kick" and chat tells you to click Kick; they already got your whisper.
- /svc recipes [word]: lists your saved recipes (e.g. /svc recipes neck) and why one is hidden (grey, best rank only, counted as rod/oil/wand).

## 0.4.24

- Services tab: recipes are grouped like the profession window (Boots, Bracer, Chest...), in its order. Each group has a box that turns all its recipes on or off, and + / - to show or hide them. Open the profession window once to load its order; until then enchants are grouped by slot.

## 0.4.23

- /svc why <chat line>: says what the line matches and, for each of your enchant recipes with a word in common, whether its words match, how much it gives, and whether it was skipped as asking for more.

## 0.4.22

- "I travel" switch on the Enchanting and Tailoring headers (Services tab, off by default): covers every recipe of that profession and "LF enchanter/tailor". Recipe rows show it as on while the profession switch is on.

## 0.4.21

- Mages are never listed or invited for portals, water or food (they make their own). Their other asks, like enchants, still count.
- More seller adverts skipped: "get your portals and water here", "portals here!", "tip what you want", "free water".

## 0.4.20

- "I travel" switch on Portals, Water and Food too (Services tab, off by default): people asking for those who join from another city are not kicked by the wrong city check, and the Go (Liminal Passage) button shows for them.

## 0.4.19

- Cards show the town of a player once they join your group, colored: green when they are in your town, orange when they are somewhere else, grey after they leave (last place seen). It updates every few seconds while they are in the group, so you see them arrive.

## 0.4.18

- Fix: names inside item links no longer count as words ("[Holy Bologna: ...]" matched Gloves - Holy Power).
- An enchant known by one plain word ("holy") now needs the slot too ("holy gloves") or its full name ("holy power"). Named ones like Crusader still match alone.
- More seller lines skipped: "any priests want ...", "cheaper than AH".
- The Hi button hides when "Greet automatically when they join" is on.

## 0.4.17

- Go is its own small button now (next to Hi in the window, next to the status in the side list). The Link button stays Link.

## 0.4.16

- Go button (Scroll of Liminal Passage): when someone who joined is elsewhere and the wrong city kick does not apply to them (kick off, or a recipe set to I travel), the Link button becomes "Go N" (N = scrolls in your bags). One click reads the scroll on them and you teleport to them. You both need to be resting (inn or city), out of combat.

## 0.4.15

- "Only auto-invite clear asks" is off by default (switch it on in Options, Invites).

## 0.4.14

- Options, Invites: "Only auto-invite clear asks" (on by default). Lines with LF, need, WTB, looking for, can someone..., whispers and recipe links are invited at once. Vaguer ones ("anyone water?", "water pls") are listed as Not sure and wait for your Invite click.

## 0.4.13

- Skips people offering a service instead of asking for one: "I can enchant it for ya", "I do ports", "anyone want their weapon enchanted?", "who needs water?". Buyers like "i will pay for a port" or "who can enchant crusader?" still count.

## 0.4.12

- Options, Messages: "Greet automatically when they join". Your greeting goes out by itself once they join (party chat or whisper, per the party chat switch), after the wrong city check, so nobody is greeted and then kicked.

## 0.4.11

- "I travel" switch on each recipe (Services tab): requests for that recipe are never kicked by the wrong city check, for recipes worth going to them.

## 0.4.10

- Wrong city whisper can say where you are: {city} becomes your city. New default "Sorry, I am in {city}." (the old default switches over by itself; your own text stays).

## 0.4.9

- Water and food requests: the Link button reads Trade and opens a trade with them (they need to be close).

## 0.4.8

- Portal button: on a request for a portal to a city you have, the Link button becomes Portal and casts it with one click (window and side list). In combat it goes back to Link until combat ends.

## 0.4.7

- Fix: wrong city check said "not in your group" for players who had joined. It now finds them by GUID, by name without the realm, or as the only other member of your party.

## 0.4.6

- Auto join: when an automatic invite finds the player already in a group and you are not in one, it asks to join their group (their leader accepts). Options, Invites, "Ask to join when they are already in a group". If the game blocks it, the Join button is still there.

## 0.4.5

- Wrong city check: when the game gives no map for a group member, it compares positions (another continent, or more than 700 yards away, is elsewhere).
- It now says in chat when it kicks someone, or when it could not tell where they are.
- /svc where: shows what the check sees for everyone in your group.

## 0.4.4

- Yell button (Requests tab and side list header): yells your Enchanting or Portals and water advert. Edit both lines in Options, Messages. Macros: /svc yell ench, /svc yell port.

## 0.4.3

- Options, Messages: "Greet in party chat (once they joined)". The Hi button says your greeting in party (or raid) chat when they are in your group; before that it still whispers.

## 0.4.2

- Whisper button opens a menu: your line for their service, then your quick replies ("What do you need?", "Whatever you want, all free, tips welcome!"...), sent with one click. "Type my own..." opens the chat box. Edit the quick replies in Options, Messages (split with ;).

## 0.4.1

- Fix: 0.4.0 had a typo in Match.lua that stopped the addon loading. Use this one.

## 0.4.0

- New History tab (also /svc history): every request you got and every one you could not take, with stats for Today, 7 days, 30 days or All.
- Stats: requests, invited, joined, done (closed with Thanks), no thanks (joined then left, or stayed half an hour, without Thanks), missed.
- Most asked of you, most missed (enchants you do not know, grouped like "boots agi 7"), and other professions people look for (blacksmith, alchemy, leatherworking, engineering, cooking, lockpicking, summons...) so you can tell your guildies.
- Filters: All, Mine, Done, No thanks, Missed. Hover a row for the full line. Shift-click Clear to delete the log.

## 0.3.11

- Wrong city check runs once, in the first seconds after someone joins. People already in your group are never checked again, so walking to or taking your portal is safe.

## 0.3.10

- An enchant request asking for more than you can do is skipped: a bigger number ("+7 agility boots" when yours gives +5) or a higher rank word ("greater agility" when you only know the plain one).

## 0.3.9

- Wrong city kick: while you are in a city, someone you invited who joins from another zone is kicked and gets your whisper (default "Sorry, wrong city."). Options, Invites. If the game cannot tell where they are, they stay.

## 0.3.8

- Invite button turns into Join when the game says the player is already in a group. Clicking it asks to join their group (their leader accepts).

## 0.3.7

- "LF enchanter crusader" (or Fiery, Mongoose, Lifestealing and other named enchants) is no longer listed or invited as a general Enchanter request when you do not know that enchant. If you know it, it still matches the recipe.

## 0.3.6

- Options sorted into sections: Chat, Channels, Invites, Messages, Side list & button, Sound.
- Whisper text per service (portal to a city, portal with no city, water, food, enchant, enchanter, tailoring, tailor), set in Options > Messages.
- When someone already in the list whispers you their answer ("IF", "bracer deflection"), their request is updated: the city or recipe replaces the vague one, the Link button is ready, and their reply shows on the card.
- New Hi button: whispers your greeting (default "Hi!").
- A request you remove stays hidden for 5 minutes if the same player repeats it (Options > Chat).
- The level is only shown when it is known (no more "Lv ?").

## 0.3.5

- Portal requests to the city you are standing in are skipped (in Stormwind, "LF port to SW" is ignored). Switch it off in Options: "Skip portals to the city I am in".

## 0.3.4

- Link menu: when a request does not say which rank ("gloves strength" could be Minor, Lesser or Greater Strength), clicking Link opens a menu with every rank you know. Pick one, or "All of these". With only one possible recipe, Link whispers it straight away.

## 0.3.3

- Fixed: the Link button stayed greyed out on real recipe requests (such as "Fiery Weapon") because the request did not keep the recipe it matched.

## 0.3.2

- Side list cards always show the Link button (greyed out when the request names no recipe), so it is easy to find.

## 0.3.1

- Teleport words: "tp", "teleport", "tele" and similar now count as a portal request ("LF tp to SW").
- Portals, Water and Food now have a **Words** button on the Services tab to add your own extra words. The popup shows the words already known.

## 0.3.0

- New **Link** button on enchanting and tailoring requests: whispers the player the link of the recipe they asked for, so they can see the mats. It is greyed out (or hidden on cards) for portals, food and water.

## 0.2.9

- Choose the sound for a new request in Options: click the sound button for the next one, right-click for the previous one, and each click plays it. Sounds shared by other addons through LibSharedMedia (EllesmereUI, ElvUI and others) are listed too.

## 0.2.8

First public release on CurseForge.

- Finds chat requests for mage portals (per city), water and food, your enchanting and tailoring recipes, "LF enchanter" / "LF tailor", and your own services.
- Auto-invite with a switch per service and a master switch you can click in the side list header.
- Skips sellers (LFW, WTS, portal menus) and group ads.
- Side list with Lines and Cards views, adjustable line height, resizable and lockable.
- OKS button you can drag anywhere or put on the minimap.
- Invite, Whisper, Thanks and Kick buttons; requester level with a water and food rank hint.
- Flat dark look that fits EllesmereUI.
