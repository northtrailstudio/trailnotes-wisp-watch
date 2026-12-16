# Trailnotes Wisp Watch

**Made for WoW Forever only.**

Your Shen'dorei Wisp sometimes lights up with **Ancient Wisdom** in certain places. Wisp Watch tells you the moment it happens and remembers where, so you can build a map of the places that make it react. It needs no other addon.

## What it does
- **Alerts you.** A large message on the screen, a sound you can pick, and a line in your own chat window. Each can be switched off.
- **Logs every find.** Zone, subzone, map position, spell id and which character, in its own saved variables. Your own list starts empty: none of your spots, and none that other players share, are ever bundled.
- **The same subzone is one spot.** The first position is kept and the rest is a count.
- **Map pins.** A green-ringed pin on the world map for each of your spots (violet ring: shared by another player, amber ring: known place), each showing the wisp icon. Hover for the zone, subzone, the count and the spell id.
- **Places visited (new in 0.1.15).** The top of the window shows how many of the known places this character has stood in, with a progress bar.
- **Credits (new in 0.1.12).** Each known place shows "Reported by Wisp Watch".
- **Known places (new in 0.1.2).** 55 places where the wisp reacts, collected in game through Wisp Watch and bundled with the addon. They are listed in the Places view under "Known places", grouped by zone and kept apart from your own finds and shared spots. Each comes with a map position and gets an **amber** pin on the world map. Turn the pins off in Options > AddOns > Trailnotes Wisp Watch or with `/wispwatch known`.
- **Export and import places (new in 0.1.44).** The **Export** button in the window puts the known and imported places into a box you can copy, one place per line: the subzone name and, when known, its coordinates. The **Import** button opens a box where you paste such lines, or a full Wisp Watch export copied with "Copy as text" (only the places are taken from it, never character names or times). A line is a subzone name, optionally followed by coordinates (`45.2, 61.8` or `45.2 61.8`); a name alone means somewhere in that subzone. Only names the game knows as subzones are accepted, coordinates must be between 0 and 100, and empty, nonsense and duplicate lines are skipped. The chat says how many lines were added and skipped. Imported places are listed under "Imported places" and get a light-blue pin; **Remove imported** deletes all of them after a confirmation.
- **Finds and Places views.** Finds is every time it reacted for you. Places (not every spot is a ruin) groups your spots by zone and subzone, with how often it triggered and whether the spot is confirmed (you triggered it) or only shared by other players.
- **Click a place to see it on the map (0.1.3).** A click on a find, a place or a known place opens the world map at its zone with the Wisp Watch pins and pulses the spot in gold for a few seconds (out of combat). Zone headers fold and unfold with a click; the state is remembered.
- **Shares spots (on by default, easy to turn off).** When you find a NEW spot, its map, position, subzone name and spell id are sent quietly to other Wisp Watch players through a hidden addon channel, your guild and your party or raid. Nothing is ever written to visible chat, and no free text is sent. Spots from other players appear in a different colour (violet) and are marked **unconfirmed** until the wisp reacts for you at that spot. Turn sharing and receiving off in Options > AddOns > Trailnotes Wisp Watch.
- **Stays in sync (new in 0.1.9).** About every 15 minutes your game sends a tiny digest (a count and a hash of the spots it knows) over the hidden channel and your guild. A player who holds spots you are missing whispers you just those: at most 20 at a time, never a spot you were already sent, never in combat or inside an instance. Spots from other players are passed on too, always with the player who ORIGINALLY reported them attached, so the reporter list stays honest; they stay unconfirmed until the wisp reacts for you there. Your own finds go out under your name, the built-in known places are never sent, and a spot that comes back to you as your own find is recognised and dropped. An optional chat line (off by default) sums up a batch: "Wisp Watch: 4 new spots from other players".
- **Click to summon (new in 0.1.10).** The reminder is a small movable box that stays until the wisp is summoned or you close it with the X or Esc. Click it to summon the wisp; if that is not possible, a note says how to summon it by hand. It hides in combat and comes back afterwards if the wisp is still missing.
- **Wisp reminder (new in 0.1.9, on by default).** When your wisp is not summoned (after a death, a dismount, a loading screen) you get one message in the style of the alert and the ready check sound. It comes again after you resurrect or land if the wisp is still missing, and stays quiet in combat and wherever you cannot summon. It reads the game's own companion state; no spell id is involved.

## Commands
`/wispwatch` (or `/ww`) opens the wisp log. `/wisp` works too when Trailnotes Tourguide is not installed.

| Command | Does |
|---|---|
| `/wispwatch` | open or close the wisp log |
| `/wispwatch settings` | open Options > AddOns > Trailnotes Wisp Watch |
| `/wispwatch share on` / `off` | share my spots with other players |
| `/wispwatch receive on` / `off` | accept spots from other players |
| `/wispwatch notify on` / `off` | one chat line when new spots from other players arrive (off by default) |
| `/wispwatch missing on` / `off` | remind me when my wisp is not summoned |
| `/wispwatch pins` | world map pins on or off |
| `/wispwatch known` | pins for the known places on or off |
| `/wispwatch test` | show a test alert (nothing is logged or shared) |
| `/wispwatch export` | your own finds as text you can copy |
| `/ww placesexport` | known and imported places as text you can copy, one place per line |
| `/ww import` | open the import box and paste places, one per line |
| `/wispwatch status` | what the watch and the sharing are doing |

## Buttons and mouse
- Every button: **Ctrl+right-click opens the settings**. The tooltips say so. (Not in combat.)
- Each window has a padlock (locks the position and stops Esc closing it) and a minimise button. Optional fade when the mouse is away.
- Delete a row with the forbidden-icon button on its right. "Clear my finds" and "Clear shared" need two clicks.

## With Trailnotes Tourguide
Wisp Watch does the whole job itself (alert, log, pins, sharing). If Trailnotes Tourguide is installed too, Tourguide's own wisp watch stays silent while Wisp Watch is on, so you get one alert and one set of pins.

## Good to know
- The known places are read-only: they are never shared, never counted as your finds, and nothing you find is ever added to them.
- **One row per spot (new in 0.1.25).** Finding a spot again does not add a row: the row keeps the first-found time and position and shows \"seen 2x, last 23:20\". Duplicate rows from older versions are merged when the addon starts.
- **Map pins stay on their spot (0.1.28).** The world map pins, the gold pulse and the temporary marker sit on their exact coordinates at every zoom level and keep the same on-screen size.
- **Visited only with the wisp out (0.1.27).** A known place only counts as visited while your Shen'dorei Wisp is summoned. Flight paths still count as long as the wisp is out.
- **Map pins (0.1.26).** The world map pins keep the same on-screen size at every zoom level.
- **Session log (new in 0.1.29).** `/wispwatch debug log` shows the last 30 decisions the watch made this session, kept quietly even when debug is off. Nothing is saved.
- **Green counts (new in 0.1.29).** In the Places view, a Known places zone count turns green when every place in the zone is visited.
- **Debug (new in 0.1.25, extended in 0.1.43).** `/wispwatch debug on` prints in chat which unit the wisp was read through and which buffs it had, and, since 0.1.43, one line `[stage] reason` for every decision about a sighting: why it was logged, counted into an existing spot, waited for, or skipped. It stays on after a relog until `/wispwatch debug off`, and the lines are saved so `/wispwatch debug trace` can show them after a relog. The wisp is read in combat too.
- The buff is only visible while the game gives the wisp a unit: your target, your mouseover, your focus, a nameplate, a soft-target unit (or on you). If it never glows in the log, target it or turn on friendly NPC nameplates; `/wispwatch status` shows whether the wisp could be read. Scanning waits while you are in combat.
- The position logged is yours: the wisp follows within a few yards, and the thing it reacts to is within about 100 yards.
- Sharing uses a hidden channel named TNWispNet. It never shows in any chat window.
- Spots from other players are never trusted blindly: each message is checked, each sender is rate limited, and spots passed on keep their original reporter.

Bugs, feedback and finds: https://discord.gg/t7HJtqAMc
- **Zones under each sharer (new in 0.1.30).** In the Finds view, under "Shared by other players", each player's shared spots are grouped by zone (A to Z, newest first in a zone). Zone headers fold and stay folded like the other headers. Spot lines under a zone leave out the zone name.
- **Realm in the player header (new in 0.1.31).** Under "Shared by other players", a player header shows the reporter's realm when a share received from 0.1.31 on tells it. Older shares show the name alone.
- **Whisper a sharer (new in 0.1.31).** Right-click a player header under "Shared by other players" to open the chat box with "/w" and that player's name, ready to type.
- **Ancient Wisdom received (new in 0.1.34).** Wisp Watch registers when you (or your wisp) receive the Ancient Wisdom buff (spell 1315067), with time and place, and lists these events in the Finds view under "Ancient Wisdom received".
- **Rulesets (new in 0.1.33).** Shares carry the sender's ruleset. Under "Shared by other players", a player header shows it in light blue, for example "Wanderer Druid · PvE (12)", when known. Right-clicking a sharer on a different ruleset prints a note instead of opening a whisper, because whispers don't cross rulesets.
- **Your finds by zone (new in 0.1.33).** In the Finds view, "Your finds" is grouped under foldable zone headers, A to Z, newest first in each zone.
- **Whisper fix (0.1.32).** The right-click whisper uses the name exactly as received and never adds a realm. Player headers show the name alone.
- **Notes on finds (new in 0.1.38).** Right-click a find under Finds to add or edit a private note (max 120 characters; empty clears it). It shows on its own line and in the map pin tooltip and is never shared. Left-click still shows the find on the map, and Ctrl+right-click still opens the settings.

## Credits
- Thanks to Mico27 for sharing 15 wisp places.
