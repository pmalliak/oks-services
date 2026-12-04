# OKS Services

A World of Warcraft: Forever addon from the One Knight Stands guild. It reads the
chat channels you pick, finds players asking for a service you offer, invites
them and lists each request with the original line.

- Mage: portals (each city on or off), water and food (separately).
- Enchanting and Tailoring: your known recipes, read when you open the
  profession window once. "LF enchanter" and "LF tailor" are separate switches.
- Your own services: a name plus the words people use.
- Auto-invite per service, plus a master switch.
- Side list (like the quest tracker) with Lines and Cards views, a movable
  OKS button (free or on the minimap), Thanks and Whisper buttons.

## Install

Get it from CurseForge, or copy this repository's files into
`World of Warcraft\_forever_\Interface\AddOns\OKSServices\`, then `/reload`.

## Commands

`/svc` opens the window. `/svc side` shows the side list. `/svc minimap` moves
the button to the minimap. `/svc lock` locks the side list. `/svc test <text>`
shows what a chat line would match. `/svc help` lists the rest.

## Releasing

Add a new `## X.Y.Z` section at the top of CHANGELOG.md and push to main. The
tag workflow creates tag vX.Y.Z and the CurseForge webhook builds the release.
