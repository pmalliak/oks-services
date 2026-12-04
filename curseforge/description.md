# OKS Services

A guild addon from **One Knight Stands** for WoW Forever. It reads the chat channels you choose, spots players asking for a service you offer, invites them and lists each request with who asked, what they want and their original line.

## Features

- **Mage services**: portals with each city on or off, plus water and food as separate switches. Your known portals are read from your spellbook.
- **Enchanting and Tailoring**: open your profession window once and your recipes load. Requests are matched by their words or a link. Show only your best rank, hide grey recipes, or switch off single recipes or a whole profession. "LF enchanter" and "LF tailor" are their own switches.
- **Your own services**: add a name and the words people use for it.
- **Auto-invite per service**: for example, invite for portals and water right away but only list enchanting requests. One click in the header switches auto-invite on or off for everything.
- **Skips sellers**: lines like "LFW", "WTS" or a portal menu listing every city are ignored, and so are group ads.
- **Requester level**: shown when the addon can see it, with a hint for which water and food rank fits. Click a request to look them up with /who.
- **Side list**: a narrow list like the quest tracker. It has a one-line Lines view for a short, wide box under your chat and a bigger Cards view. You can resize it and lock it in place.
- **OKS button**: a small button you can drag anywhere or put on the minimap. Left-click opens the side list, right-click opens the full window, and a number shows waiting requests.
- **Invite, Whisper, Thanks and Kick** buttons on every request. Thanks can also remove them from the group and clear the request.
- **Flat, dark look** that fits EllesmereUI and similar UIs.

## Commands

`/svc` window · `/svc side` side list · `/svc minimap` button on the minimap · `/svc lock` lock the side list · `/svc invite` auto-invite on or off · `/svc test <text>` see what a chat line matches · `/svc help`

## Notes

- WoW Forever lets addons invite straight from chat. If the game ever blocks it, the addon switches to invite-by-button and tells you.
- Sending whispers is restricted, so the Whisper button puts your text in the chat box for you to send. Thanks sends from your click.
- Scanning stops inside dungeons and raids by default.
