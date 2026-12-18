# Trailnotes Wisp Watch

> **Get the latest build on [Wisp Watch by Trailnotes on CurseForge](https://www.curseforge.com/wow/addons/trailnotes-wispwatch).**
> GitHub builds have been retired. This page is kept for reference and for old links.

**Made for WoW Forever only.** The Shen'dorei Wisp secret exists only in WoW Forever, so Wisp Watch works only there.

The Shen'dorei Wisp gives you Ancient Wisdom, but it is hard to tell where it happens. Wisp Watch notices the moment it does, tells you, and remembers the place.

![Import places window in Trailnotes Wisp Watch 0.1.47](docs/wispwatch-import.png)

## What it does
- **Tells you.** A large on-screen message, a sound and a chat line: "Shen'dorei Wisp gained Ancient Wisdom: Zone - Subzone (x, y) - NEW spot". Each one can be switched off.
- **Remembers where.** Zone, subzone, position, spell id and character. The same subzone counts as one spot; the first position is kept plus a count of how often it happened.
- **Finds and Places.** A Finds list (newest first) and a Places view (not every spot is a ruin) grouped by zone and subzone, with trigger counts. Click a zone header to fold or unfold it. Click a line to open the world map at that place, with the pins; the spot pulses in gold. Delete a row with the forbidden icon.
- **World map pins** for your spots: the wisp icon in a coloured ring (green yours, violet shared, amber known place), with the subzone in the tooltip.
- **Optional sharing.** Spots can be shared with other Wisp Watch players through a hidden addon channel, your guild and your group. Shared spots show in a different colour and are marked unconfirmed until you trigger it there yourself. It is on by default and can be turned off in Options > AddOns > Trailnotes Wisp Watch (Share my spots / Receive shared spots / Show shared spots on map). Nothing is ever written to visible chat, and only the map, position, spell id and subzone name are sent (players who receive a spot see your character name as its finder).
- **Stays in sync (0.1.9).** About every 15 minutes the addon sends a tiny digest of the spots it knows. A player who holds spots you are missing whispers you just those, never the same spot twice, and never in combat or inside an instance. Spots from other players are passed on too, always together with the player who originally found them, so the list of finders stays honest; they stay unconfirmed until the wisp reacts for you there. Your own finds go out under your name, the built-in known places are never sent or shared, and a spot that comes back to you as your own is recognised and ignored. An optional chat line (off by default) sums up a batch: "Wisp Watch: 4 new spots from other players".
- **Reminder when the wisp is not summoned (0.1.9, click to summon in 0.1.10).** After a death, a dismount or zoning, you get one message in the style of the alert and a sound (ready check). Since 0.1.10 it is a small movable box, "Your Shen'dorei Wisp is not summoned. Click to summon", that stays until the wisp is summoned or you close it with the X or Esc. Click it to summon the wisp; if that is not possible, a note says how to summon it by hand. The box hides in combat and comes back afterwards if the wisp is still missing, and the reminder stays quiet wherever you cannot summon. On by default; the message and the sound each have a checkbox.
- **Known places.** 55 places where the wisp reacts, collected in game through Wisp Watch, come built in and are listed in the Places view by zone ("Known places"), apart from your own finds. Each one has a map position and shows as an amber pin ("Reported by Wisp Watch"). Pins can be switched off with `/ww known`.
- **Your own list starts empty.** Your finds and the spots other players share are never bundled; the known places are read-only and are never shared.
- **Standalone.** Needs no other addon. It does the whole job itself (alert, log, pins, sharing); if Trailnotes Tourguide is installed too, Tourguide's own wisp watch stays silent so you get one alert.

## Import and export places (new in 0.1.44)
Share places with friends as plain text.
- **Import.** Click **Import** in the window (or type `/ww import`) and paste places into the box, one place per line.
- **Full exports (new in 0.1.48).** You can also paste a full Wisp Watch export from another player, copied with "Copy as text" or `/ww export`. The format is detected automatically, and plain place lines keep working, also mixed with export rows. Only the places are taken from an export, never character names or times.
- **Format.** Each line is a subzone, optionally followed by coordinates, written as `45.2, 61.8` or `45.2 61.8`. A subzone on its own means somewhere in that subzone.
- **Only known subzones are accepted.** Lines with unknown subzones, nonsense, coordinates outside 0 to 100 and duplicates are skipped. Chat tells you how many were added and skipped: "Added X, skipped Y".
- **Listed separately.** Imported places show under "Imported places" in the Finds and Places views and get light-blue map pins. **Remove imported** deletes only the imported places, after a confirmation.
- **Export.** Click **Export** (or type `/ww placesexport`) to get your places in the same format, ready to copy and share.

Example:

    Everlook 52.3, 40.1
    Astranaar 35.0 48.2
    Nighthaven

## Commands
`/wispwatch` or `/ww` opens the list. `/ww settings`, `/ww share`, `/ww receive`, `/ww notify`, `/ww missing`, `/ww pins`, `/ww test`, `/ww export`, `/ww import`, `/ww placesexport`, `/ww status`, `/ww minimap`, `/ww known`.

## Minimap button
A round button on the minimap: left-click opens the wisp log, right-click opens the settings, drag moves it. Hide it in Options > AddOns > Trailnotes Wisp Watch.

## Buttons and mouse
- Every button: **Ctrl+right-click** opens the settings page.
- Windows have a padlock (Esc lock), minimise, and optional fade.

## Install
Install Wisp Watch from [Wisp Watch by Trailnotes on CurseForge](https://www.curseforge.com/wow/addons/trailnotes-wispwatch), with the CurseForge app or by downloading the file there and extracting it into `World of Warcraft\_forever_\Interface\AddOns`, so you get a `Trailnotes_WispWatch` folder. Restart the game once after installing a new addon.

Wisp Watch is part of the [Trailnotes](https://www.curseforge.com/wow/addons/trailnotes) addons by Northtrail Studio. Trailnotes was made for WoW Forever, and it also works in WoW Classic Era (including Season of Discovery).

Enjoying Wisp Watch? Support it on [Ko-fi](https://ko-fi.com/northtrailstudio).

Made by Northtrail Studio. Questions and bugs: https://discord.gg/t7HJtqAMc

## Credits
- Thanks to Mico27 for sharing 15 wisp places.
