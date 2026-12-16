# Trailnotes Wisp Watch: changelog

## 0.1.50
- Fixed: in the Places view, the note under "Known places" said "57 have a map pin (amber); the rest are listed by name only." The 57 counted entries, including Dire Maul and Valley of Bones twice, and every known place has a pin. The note now counts distinct places, the same way as the totals, and every number in it is computed from the bundled list when the view is drawn. When every place has a pin it says "All 55 have a map pin (amber)."; otherwise "N have a map pin (amber); the rest are listed by name only." The rest of the text and the font are unchanged.
- A /reload is enough.

## 0.1.49
- New: 15 more known places, shared by Mico27, are bundled with the addon, each credited to Mico27: Ashenvale: Bathran's Haunt, The Ruins of Ordil'Aran; Darkshore: Grove of the Ancients; Feralas: Feathermoon Stronghold, Oneiros, Ruins of Ravenwind, Ruins of Solarsal; The Hinterlands: Quel'Danil Lodge (a new zone group, with its map pin); Mount Hyjal: Malorne's Retreat, Summit of Eternity; Shen'dralas: Bristleback Retreat, Evenshade's Overlook, Forlorn Gardens, Magram Front, Outcast Hideaway. The bundled list now has 55 distinct known places.
- Thanks to Mico27 for sharing 15 wisp places.
- Fixed: the wisp reacts anywhere in a subzone, so Import now treats a place as already listed when the same zone and subzone is a known place, one of your own finds, a shared spot or an imported place, whatever the distance (before, only within 1.5 map units, so the same subzone recorded further away was imported again). Places with no subzone are still skipped. The Export list leaves out repeats of the same subzone the same way. Names are compared ignoring case and a leading "The ".
- Fixed: places imported by 0.1.48 as duplicates no longer inflate the counts. The Imported count and the "Imported places" sections and pins only show imported subzones that are not already known, found or shared, once each. The stored imported list is not changed; Remove imported still deletes all imported places.
- Fixed: the bundled list has Dire Maul (Feralas) and Valley of Bones (Shen'dralas) twice. Both map pins stay, but each counts once in Known places, Places visited, the zone headers and the progress bar.
- Fixed: visit marks saved by older versions under older place ids (for example "Twin Colossals / Dream Bough" or "Ruins of Isildien" with old coordinates) count again when their zone and subzone match a known place. Marks that match nothing are ignored and never deleted.
- A /reload is enough.

## 0.1.48
- New: the Import box also accepts a full Wisp Watch export, as copied with "Copy as text" or /ww export and pasted by another player. The format is detected automatically, there is no toggle, and plain place lines keep working as before, also mixed with export rows. Every export the addon has written is read: the finds rows "time | character | zone | subzone | map id | x, y | seen on | spell id | spot" (all versions, with or without the extra "found Nx, last ..." column from 0.1.25), and the "zone | place | reported by" list of bundled known places at the end of "Copy as text" (from 0.1.12), which comes in without coordinates. Columns are found from the export's header line when it is included, otherwise from the known layout. Lines starting with -- and blank lines are skipped; rows with no subzone, an unknown subzone, coordinates outside 0 to 100 or nonsense are skipped. The subzone is checked against the game client's area names exactly as for place lines, and duplicates are skipped. The character name and the times from an export are never stored or shown; only the place is saved, with source = "import". Chat still prints "Added X, skipped Y"; a skipped export row is listed by its subzone only.
- Changed: the instruction above the Import box now says it accepts place lines or a full Wisp Watch export. The grey example column on the right is unchanged.
- A /reload is enough.

## 0.1.47
- Changed: the Import window shows the example as a grey column to the right of the box, top-aligned with it: "Example:" with Everlook 52.3, 40.1 / Astranaar 35.0 48.2 / Nighthaven on separate lines under it, one place per line as they would be pasted.
- Changed: the text box in the Import and Export windows is narrower, about 40 characters plus the scrollbar, and sits on the left. The instruction text stays across the top. Import and Cancel stay centred under the window.
- A /reload is enough.

## 0.1.46
- Fixed: the Import and Export places boxes were a black area with no visible edge. Both now have a bordered box with a slightly lighter background, inset from the window edges.
- New: the empty Import box shows a light grey hint "Paste places here, one per line", hidden as soon as there is text or the box has focus. The Import window opens with the box not focused, so the hint is visible; click the box to type or paste.
- Changed: the scrollbar on the right of both boxes has a visible track inside the box and is hidden when there is nothing to scroll.
- New: clicking anywhere inside the bordered box puts the cursor in the text.
- New: the Import window shows a grey example line under the instruction: "Example: Everlook 52.3, 40.1 · Astranaar 35.0 48.2 · Nighthaven".
- New: the Finds view shows a collapsible "Imported places (N)" section between "Shared by other players" and "Ancient Wisdom received", grouped by zone. It is hidden when nothing is imported. The stats line shows "Imported: N". The Places view lists imported places as before.
- A /reload is enough.

## 0.1.45
- Changed: the bundled known places are now the 42 places collected in game through Wisp Watch: the places it logged itself plus the spots other Wisp Watch players shared, merged where they are the same spot. All 42 have a map position. Only the subzone, zone and coordinates are kept.
- Changed: known places show "Reported by Wisp Watch", and the Places view calls them known places.
- A /reload is enough.

## 0.1.44
- Changed: the bundled known places are now only the 17 places Wisp Watch itself logged in game (7 zones, each with its map position). The earlier bundled list is no longer included.
- Fixed: if KnownPlaces.lua is missing, the addon now runs with no known places instead of showing an error in the Places view.
- New: Export, Import and Remove imported buttons next to Finds / Places. Export opens a box with every place as text, one per line: subzone and coordinates (one decimal), or the subzone alone when there is no position. Import opens a paste box: each line is a subzone, optionally followed by coordinates as "45.2, 61.8" or "45.2 61.8". Only real subzone names are accepted, checked against the game client's own area names and the subzones Wisp Watch has seen; coordinates must be between 0 and 100. Empty and comment lines are ignored; unknown subzones, bad coordinates, junk and places already listed (same subzone, within 1.5 map units, or a name-only line for a subzone already listed) are skipped. Chat shows "Added X, skipped Y" and up to 5 skipped lines. Imported places are stored apart from your own finds with source = "import", listed in the Places view under "Imported places", and drawn as light-blue pins when their subzone can be placed on a map. Remove imported asks for confirmation and removes only imported places. /ww import and /ww placesexport open the same boxes.
- A /reload is enough.

## 0.1.43
- Fixed: a wisp reaction that was shown but never logged. The wisp's own buff can only be read while the wisp is your target, focus, mouseover or on a nameplate, so the 0.1.38 early signal (the Ancient Wisdom buff, spell 1315067, on the player) was meant to catch reactions without any of that. It never worked: it called C_UnitAuras.GetPlayerAuraBySpellID(unit, spellId), but that function takes the spell id only, so the game read the unit token as the spell id and always answered "no such buff". It now uses GetUnitAuraBySpellID(unit, spellId) or GetPlayerAuraBySpellID(spellId) as the game offers them, and scans the aura list by spell id when no lookup exists, fails, or says "not there" (the player's list, at most every 2 seconds). The "Ancient Wisdom received" log fills with the same fix.
- Fixed: a reaction that began while the character was loading in (the buff starts before the world is entered) was thrown away by the 0.1.40 rule "already on before login". That rule now only skips a buff whose reaction was already saved before the reload (same end time, or a saved alert made during that very buff).
- Fixed: right after login, a find is no longer dropped when the map position is not ready yet. It waits for the position (up to 10 seconds) and, if it never comes, is logged with the zone and subzone text only and marked "position unsure". A find that cannot be placed at all is still not logged, and its buff period is forgotten so the buff, if still on, can be read again.
- New: /ww debug on prints one line [stage] reason for every decision about a sighting: a new buff period, why a repeat was skipped, why a unit was not taken for your wisp, a find waiting for the place, a find counted into an existing spot or saved as a new row, and the player-buff reads. It stays on after a relog until /ww debug off, and the lines are saved so /ww debug trace shows them afterwards. /ww debug log still shows the quiet session log, which now has the same reasons.
- New: /ww status shows which lookup reads the player buff and whether the map position is readable where you stand.
- Tests: tests/test_wispwatch_missed.lua uses stubs that have only the calls the real game has.
- A /reload is enough.

## 0.1.42
- Fixed: the world map pins still grew when the map was zoomed in. Since 0.1.26 the pins were counter-scaled with the canvas scale reported by the scroll container (GetCanvasScale). That call reports the scale the map controller wants, and it can answer 1 while the canvas is drawn zoomed, so the pins were left unscaled. The pins are now counter-scaled with the scale the canvas is really drawn with: the canvas frame's effective scale divided by the map frame's effective scale. The pin size is now 20 for every kind, about the size of a quest icon. The ring and the icon are parts of the pin, so they scale together. /ww debug pins shows the measured values.
- A /reload is enough.

## 0.1.41
- New: a one-time chat hint. The first time Wisp Watch loads for an account, about 6 seconds after login, one chat line is printed: "Enjoying this? Check out Trailnotes, a full toolkit for WoW Forever, on CurseForge from Northtrail Studio." The account-wide flag toolkitHintShown (in the addon's account saved variables) makes sure it never shows again. If Trailnotes is already loaded, the hint is skipped and the flag is set. No popup, no frame, no reminder.
- /ww hint prints the line again, for testing only. It changes nothing.
- A /reload is enough.

## 0.1.40
- Fixed: right after login the best map could still be the continent (Kalimdor) and the zone and subzone texts empty, so a find was logged as "Kalimdor (40.7, 66.4)" with no subzone, did not match the known place and was tagged NEW spot. A find is no longer logged while the best map is a continent, world or cosmic map, or while the zone name is unknown. It waits and is checked every 0.25 s, for up to 10 s, and is then logged with the real zone, subzone and zone coordinates. If the zone never becomes known, the find is not logged with a wrong place.
- Fixed: a buff that was already on the wisp before login or reload (its start is before the world was entered) is no longer logged again as a new find.
- The position trail no longer keeps samples whose map is not a zone.
- A /reload is enough.

## 0.1.39
- Fixed: right after /reload the game showed "Trailnotes_WispWatch has been blocked from an action only available to the Blizzard UI". 0.1.38 registered the combat log event (COMBAT_LOG_EVENT_UNFILTERED) as an early signal, and the combat log is blocked for addons in WoW Forever. The combat log listener and its /ww status line are removed completely. The combat log must never be registered or read by this addon.
- The other 0.1.38 changes were checked for protected calls: the map zoom hooks use hooksecurefunc only and scale only Wisp Watch's own pins, and the note popup is its own plain frame. None of them changes a Blizzard frame.
- A /reload is enough.

## 0.1.38
- Early detection: the first reaction at a place could be missed or logged late, because the wisp's buff is only read while the wisp is your target, focus, mouseover, pet or on a nameplate. No dedupe rule swallowed it. Wisp Watch now also starts a find at once from the player's Ancient Wisdom buff (spell 1315067, read on the very next frame after the aura event) and from the combat log (aura applied with spell 1315056 or 1315067 where you are the source or the target). Both are guarded and fall back to the old way when the game does not give them; /ww status shows how often each was seen. A find from these signals uses the position where the buff started (aura end time minus duration, or the buff length of 10 s when only the end is readable). An early find and a later read of the wisp for the same buff are one find, in either order.
- Known places: two Feralas places got map positions taken from real finds. Two older Feralas entries were removed, and nothing here is unconfirmed any more.
- Matching: a find that matches a known place by name or by position is no longer tagged NEW spot. The name match ignores a leading "The" (the game's "The Twin Colossals" is the list's "Twin Colossals"). A place that is a single point is matched by position only and never by the subzone name. The find is then shown under the matched known place's name, and the tooltip names that place.
- New: right-click a find under Finds to add or edit a private note (max 120 characters; empty clears it). It is stored in the find, shown on its own line and in the map pin tooltip, kept when equal finds fold together and never shared. Left-click (show on map) and Ctrl+right-click (settings) are unchanged.
- Pins: the Wisp Watch map pins keep a constant on-screen size at every zoom level. The pin scale is now updated at once from the map's own zoom calls and checked every frame. New /ww debug pins prints the numbers.
- A /reload is enough.

## 0.1.37
- Fixed: a find was logged at the player's position when the buff was noticed. The wisp can only be read while it is your target, focus, mouseover or on a nameplate, so the buff can be noticed a few seconds after it started. If you moved on in that time, the find got the later position and subzone, could be flagged "NEW spot", and did not match a known place. Wisp Watch now keeps a short trail of your position (in memory only) and uses the aura's own start time (end time minus duration) to log the place where the buff started.
- If the buff was noticed late and no trail position from its start exists, the find is marked "position unsure" instead of "NEW spot". If the aura's times cannot be read, the position is read as before.
- A /reload is enough.

## 0.1.36
- Docs: example names updated.
- A /reload is enough.

## 0.1.35
- Fixed: the normal wisp watch matches the buff by name, including your own buffs, so the other Ancient Wisdom buff (spell 1315067) could be logged as a wisp find, stored as another spell id and give the note "Another spell id was read for the buff". When the spell id is readable, the wisp watch now ignores 1315067, and it goes only to the "Ancient Wisdom received" log. When the spell id cannot be read, the name match works as before.
- A /reload is enough.

## 0.1.34
- New: Wisp Watch checks whether you receive the Ancient Wisdom buff with spell id 1315067 (buff text "Your Shen'dorei Wisp is reacting to something nearby."). Your wisp is checked too when it can be read through your pet, target, focus, mouseover or a nameplate. The check matches the spell id only, because spell 1315056, which the wisp watch already logs, has the same name.
- Each time the buff is received, Wisp Watch saves the date and time, zone, subzone, map position, who received it (you or the wisp) and the nearest known place, own find or shared spot on that map. Saved in the addon's own saved variables. A short chat note is printed.
- The check uses spell id 1315067 only, with no name fallback. If the spell id cannot be read, or while you are in combat, nothing is decided, and the check runs again once you are out of combat.
- One entry per application: the same buff read again, or a small refresh, does not add another entry. Values the game hides are skipped without errors.
- Finds view: a new section "Ancient Wisdom received (n)" at the bottom lists the entries, newest first. It folds like the other sections. Each entry has the red delete button, and clicking it shows the spot on the map.
- A new file was added, so restart the game once after installing.

## 0.1.33
- New: shares from 0.1.33 carry the sender's ruleset (PvE, PvP, RP, RP PvP, Hardcore). The spot message keeps its old format, so older versions still read it; the ruleset goes in a separate small message that older versions ignore.
- New: under "Shared by other players", a player header shows the sharer's ruleset in light blue, with the name in brown, for example "Wanderer Druid · PvE (12)". No tag when the ruleset is unknown (older shares, older versions, or a ruleset that could not be read).
- New: right-clicking a sharer whose ruleset is known and differs from yours prints "Can't whisper <name>: they're on <ruleset> and you're on <ruleset>. Whispers don't cross rulesets." and does not open the whisper. Same or unknown ruleset: the whisper works as before. The header tooltip says which.
- A ruleset tag belongs to the player who sent it. A spot that someone else passed on does not get the relay's ruleset; it gets the original reporter's only if that reporter's own tag was received.
- Your own ruleset is read from the realm-name string the game returns (on WoW Forever it names the ruleset), with Hardcore from the game's Hardcore flag. If it cannot be read, no ruleset is sent and nothing is blocked.
- New: in the Finds view, "Your finds" is grouped by zone, like the shared list: foldable zone headers sorted A to Z, each with a count, the fold state saved, and the newest find first inside each zone. Entry lines drop the "Zone - " prefix and keep the coords, "On the wisp", "By", Spell, NEW spot, seen Nx and the red delete button.
- Fixed: in the Places view, a find near a known place in the same zone but with a different subzone name was listed as a separate place and did not count as a visit. Places were matched by subzone name only. A find within 2.5 map units of a known place with a position in the same zone now counts as that place, unless its subzone names another known place there. It shows under the place as your find, marks it visited, and no longer gets the "NEW spot" tag. No coordinates in the data were changed.
- A new file was added, so restart the game once after installing.

## 0.1.32
- Fixed: the right-click whisper on a player header under "Shared by other players" no longer adds a realm. WoW Forever has no realms. It now uses the reporter string exactly as it was received, which new shares store in a separate field; older shares use the stored name, which is the same text without a realm.
- Player headers show the name and count only, without a realm.
- The whisper opens through the game's own tell function when it exists, the way another Trailnotes addon whispers two-part names, and otherwise through the chat box as before. Nothing is sent until you press Enter.
- A /reload is enough.

## 0.1.31
- Finds view: in "Shared by other players", a player header shows the reporter's realm when it is known, for example "Wanderer Druid - Realmname (14)". The dash is brown and the realm light blue; the name and count keep the shared colour. Shares received from 0.1.31 on store the realm in a separate field; the name keys stay as before. A sender without a realm is on your own realm, and your realm is shown too. A reporter whose spot was passed on by someone else, without a realm in the name, has an unknown realm, so none is stored. Shares received before 0.1.31 have no realm, so their headers show the name alone.
- Right-click a player header under "Shared by other players" opens the chat edit box with "/w <exact stored name>", plus "-Realm" when the realm is known and differs from your own, ready to type. Nothing is sent until you press Enter. Left-click still folds, Shift+click still asks to ignore, Ctrl+right-click still opens the settings. The header tooltip says "Right-click: whisper".
- A /reload is enough.

## 0.1.30
- Finds view: in "Shared by other players", each player's shared spots are grouped by zone: player (count), then zone (count), then the spots. Zones go from A to Z, and the newest spot is first in each zone. A zone header folds with the same +/- sign as the other headers, one step further in than the player name, and its folded state is saved like theirs. The same zone under two players folds separately.
- A shared spot under a zone header no longer starts with "Zone - ". It keeps the time, the place name, "unconfirmed", the coordinates and the red X. The tooltip still names the zone.
- A /reload is enough.

## 0.1.29
- New: a quiet session log. The addon always keeps the last 30 decisions of the watch in memory: the time, which unit the wisp was read through (or that no unit showed it), whether you were in combat, how many of its buffs could not be read (hidden by the game), whether Ancient Wisdom was found, why an alert did or did not happen, and known places you entered with the wisp out (also in combat). Repeats of the same decision are counted on one line. /wispwatch debug log prints it, oldest first. It prints nothing by itself, is never saved, and starts empty after a login or /reload. /wispwatch debug on|off works as before. Listed in /ww help.
- Places view: under Known places, a zone header's count, for example "Eastern Plaguelands (1/1)", turns green (the green of "Your find") when every place in that zone is visited. The "Known places (x/57)" count turns green when all known places are visited. The rest of the header keeps its normal colour.
- A /reload is enough.

## 0.1.28
- Fixed: since 0.1.26 the world map pins kept their size when zooming, but they moved away from their spot as you zoomed in or out, and sat on the right spot at only one zoom level. For example, a known-place pin in Eastern Plaguelands was drawn away from its coordinates. The pins are now anchored with the offset adjusted for their own scale, the same way the game's own map pins do it. They sit on their exact coordinates at every zoom level and keep the same on-screen size. This also applies to the gold pulse and the temporary marker.
- A /reload is enough.

## 0.1.27
- Changed: a known place only counts as visited while your Shen'dorei Wisp is summoned (your choice: "Only with wisp out"). This applies to places matched by their subzone name, places matched by coordinates, and the extra positions (also points). Flying on a flight path still counts, as long as the wisp is out. The wisp counts as out when the summoned companion is the wisp (its remembered pet journal id, or its name in the pet journal).
- Places already marked visited stay as they are. A place visited earlier, such as Ruins of Eldarath in Azshara, cannot be told apart afterwards as visited with or without the wisp.
- One of your own finds at a known place still counts as visited, since the wisp had to be there to react.
- A /reload is enough.

## 0.1.26
- Fixed: the world map pins (own finds, spots shared by others, known places, the temporary marker and the gold pulse) grew when you zoomed in on the world map. They are drawn on the map canvas, which the game enlarges when you zoom. They now keep the same on-screen size at every zoom level. There are no minimap pins, so the minimap is not affected.
- A /reload is enough.

## 0.1.25
- New: /wispwatch debug on (and off). Until you log out, the chat shows which unit the wisp was read through (target, focus, mouseover, a nameplate, a soft target), which buffs it had, and what the watch decided (alerted, or why not). Every 10 seconds it also lists which units exist (target, focus, mouseover, nameplates) and when the wisp was last read, and it reports an aura change on a unit token the addon does not watch. Your own buffs are listed when they change. Nothing is saved.
- Changed: the Finds list has ONE row per spot. When the wisp lights up again at a spot that is already in your list (same zone and subzone, or within the usual same-spot distance), the row keeps its first-found time and position and shows how often and when you last found it, for example "seen 2x, last 23:20". Rows that already were duplicates in your saved list are merged when the addon starts. The Places view, the map pins and the places visited count are unchanged (the pin tooltip and the Places view add the repeats up).
- Reminder: the wisp can only be read while the game gives it a unit: your target, focus, mouseover, a nameplate or a soft target. A companion has no unit of its own.
- A /reload is enough.

## 0.1.24
- In the Places view, under Known places, each zone header shows how many of its places this character has visited, for example "Ashenvale (1/11)". The "Known places" header shows the same as the top line, for example "Known places (2/57)".
- Every visited known place gets a green check mark at the end of its row, whether you stood there or logged a find there. Own finds keep their green "Your find" style. Hover the row: the tooltip says "Visited <date>", or "Visited (your find here)" when it counts because of one of your finds.
- A /reload is enough.

## 0.1.23
- The bundled known places were updated. There are now 57 places (was 53).
- Dire Maul: some entries were replaced or added.
- Hyjal: two entries without a name were replaced by one named entry with a position. One entry was added.
- Feralas: one place got a map pin.
- Felwood: one entry that covered two subzones was split into two entries.
- Zephra's Isle: one entry was changed.
- Unconfirmed places show "(unconfirmed)" in orange after the name in the Places list, and the map pin tooltip says so too.
- A /reload is enough.

## 0.1.22
- Fixed: the chat line for new spots from other players said "Wisp Watch:" twice ("Wisp Watch: Wisp Watch: 1 new spot from other players"). It now reads "Wisp Watch: 1 new spot from other players". Every other chat message was checked, and none repeats the name.
- A /reload is enough.

## 0.1.21
- Fixed: clicking "Your Shen'dorei Wisp is not summoned. Click to summon" said the wisp could not be summoned. The addon only remembered the wisp's pet id in a way that did not work for this companion, so it often had no id to summon. When the id is not remembered, it now looks the wisp up in the pet journal by name ("Shen'dorei Wisp") and summons it.
- A /reload is enough.

## 0.1.20
- Fixed: the new-version note said "Wisp Watch" twice ("Wisp Watch: Wisp Watch 0.1.20 is available ..."). It now reads "Wisp Watch: 0.1.20 is available (you have 0.1.19). Update on CurseForge." The test line from /ww versiontest keeps "(test, nothing sent)".
- A /reload is enough.

## 0.1.19
- New: when at least two other players run a newer Wisp Watch, one chat line per session says so, for example "Wisp Watch 0.1.20 is available (you have 0.1.19). Update on CurseForge." Each client sends its version once per login as a tiny hello that versions 0.1.13 to 0.1.18 quietly ignore. Versions that are malformed or far ahead are ignored, and ignored players do not count.
- New setting "Tell me about new versions" (on by default), also /ww versions on|off. /ww versiontest shows what the line looks like.
- A /reload is enough.

## 0.1.18
- In the Finds and Places views, each row is now only as tall as its text plus a little padding, so there is no empty space below the text. Rows still grow when a line wraps, for example a long name or an "also:" line. The red X sits in the vertical middle of its row.
- A /reload is enough.

## 0.1.17
- In the Places view, a shared place now shows who shared it: "Shared by Wanderer Druid", or "Shared by Wanderer Druid +2" when more players reported it. The first reporter is named, the same one the Finds view groups by. Hover the row to see every name. A long name wraps onto the next line instead of being cut off.
- A /reload is enough.

## 0.1.16
- In the Finds view, the spots under "Shared by other players" are now grouped by the player who reported each spot first, for example "Wanderer Druid (5)". Click a player's name to fold or unfold that player's spots; this is remembered until you log out. The players with the newest spots come first, and each player's spots are newest first.
- A spot reported by several players sits under the player who reported it first, and the line lists the others as "also: X, Y".
- Shift+click a player's name to ignore that player (the same "Ignore <name>?" box as before). Hover the name for an explanation. The red X on each spot works as before.
- A /reload is enough.

## 0.1.15
- New: "Places visited: 3/53" at the top of the Wisp Watch window, with a thin gold progress bar under it. A known place counts as visited for this character when you have stood in it (its subzone, or near its coordinates), or when the wisp reacted for you there. Only the bundled known places are counted, separately for each character. Hover the bar for an explanation and the places not visited yet in your current zone.
- The window is a little taller, so the list keeps its size.
- A /reload is enough. The new per-character saved data is created by the game.

## 0.1.14
- You can now ignore a player who shares spots. Shift+click the red X on a shared spot, then confirm, or type /ww ignore <name>. Spots only that player reported are removed, and the name is taken off spots that other players reported too. New spots from that player, or carrying that player's name, are no longer accepted. /ww ignored lists the ignored players, and /ww unignore <name> undoes it.
- A /reload is enough.

## 0.1.13
- Sync is stricter: only real wisp spots are accepted, and one player can't flood your list.
- A spot from another player is only accepted with the wisp buff's spell id (or no spell id, which older versions send when the id could not be read).
- One player can add at most 5 new spots to your list per hour, and at most 25 of your shared spots can come from one player. When the list is full, spots that only one player reported are removed before spots that several players reported.
- Older versions of Wisp Watch keep working with this version.
- A /reload is enough.

## 0.1.12
- Known places now show their source: "Reported by Community" under each known place in the Places view, in the map pin tooltip and in Copy as text. A future place with a known finder can show that finder's name instead.
- A /reload is enough.

## 0.1.11
- Fixed: sync answers whispered to another Wisp Watch player could show the yellow system line "No player named '...' is currently playing." when that player had logged off before the answer went out. Queued whispers older than 45 seconds are dropped, waiting digest answers older than 45 seconds are dropped, and a peer not heard from for 2 minutes is not whispered.
- The line "No player named '...' is currently playing." is hidden when it is about a name Wisp Watch addon-whispered in the last 10 seconds. Whispers you type yourself still show the error. That player is treated as offline and everything still queued for them is cancelled, until they are heard from again.
- A /reload is enough.

## 0.1.10
- The reminder that the wisp is not summoned is now a small movable box: "Your Shen'dorei Wisp is not summoned. Click to summon". It stays on screen until the wisp is summoned or you close it with the X or Esc, so it no longer fades away.
- Click the box to summon the wisp. If summoning is not possible or does not work, a note under the text and a chat line say why and how to summon it by hand from the pet journal.
- The box hides in combat and comes back after combat if the wisp is still missing. Drag it to move it; the position is remembered. Ctrl+right-click opens the settings.
- The once-per-loss rule, the sound and the existing toggles are unchanged.
- A /reload is enough.

## 0.1.9
- Spots now stay in sync between everyone who is online. About every 15 minutes (a random 12 to 18) your game sends a tiny digest (a count and a hash of the spots it knows) over the hidden channel and your guild. A player who holds spots you are missing whispers just those to you, at most 20 at a time, never one you were already sent, and never in combat or inside an instance.
- Spots from other players are passed on too, always together with the player who originally reported them, so the reporter list stays honest. They stay unconfirmed until the wisp reacts for you at that spot. Your own finds go out under your name; the built-in known places are never sent; a spot that comes back to you with you (or one of your characters) as the reporter is recognised and dropped.
- New protocol version 3 (an optional reporter name on a spot, and the digest). Versions 1 and 2 are still understood.
- Optional chat line, off by default: one summary such as "Wisp Watch: 4 new spots from other players" per batch (settings checkbox or /wispwatch notify on|off).
- New reminder, on by default (settings checkbox or /wispwatch missing on|off): when your wisp is not summoned (after a death, a dismount, a loading screen) you get one message in the style of the alert, with the ready check sound (a second checkbox turns the sound off). It comes again after you resurrect or land if the wisp is still missing, and stays quiet in combat and wherever you cannot summon. It uses the game's own companion state, no spell id.
- /wispwatch status shows the sync counters and whether the wisp is summoned.
- Made for WoW Forever only (the Classic Era wording is gone from the settings page and the readme).
- A /reload is enough.

## 0.1.8
- Known places: the Winterspring entry got the name the subzone has in game. Name only, no coordinates.
- Places tab: the Known places part now also shows your own finds under their zone, in green and marked "Your find", with coordinates and date. An own find whose subzone matches a known place is merged into one row that says "Your find" and "also a known place". Zones that only have own finds get a group, and the zone counts include them. A click on a row with coordinates opens the map as before. Display only: the bundled data and sharing are unchanged.
- A /reload is enough.

## 0.1.7
- Fixed: your own shared find could come back to you as "Shared by other players". In WoW Forever a character has a first and a last name, and the addon compared only the first name with the full sender name, so your own broadcast was not recognised. Names are now compared in full, without a realm suffix, ignoring case and extra spaces.
- Shares from your other characters that have run Wisp Watch on this account are ignored too.
- On load, shared spots that only you (or your other characters) reported are removed, and your name is taken out of spots that others also reported. This runs in the game; nothing else is changed.
- The "By" field of a find now shows the full character name ("Bow Vyne" instead of "Bow").
- A /reload is enough.

## 0.1.6
- Known places were updated to 53 places in 14 zones, 11 of them with a map position. Entries that did not belong to the list were removed.
- A /reload is enough.

## 0.1.5
- Wisp Watch now always does everything itself: it spots the wisp, shows the alert, saves the find, draws the pins and shares. The old "Stay quiet when Tourguide's wisp watch is on" setting is gone, so a find can never be left out because another addon was loaded.
- The watch looks for the wisp in more places: besides your target, mouseover, focus and nameplates it now also checks the soft-target units (soft friend, soft interact, soft enemy) and any unit the game assigns to your summoned companion.
- /wispwatch status now says whether the wisp could be read this session and through which unit, and shows the two friendly nameplate settings, so a missed trigger can be explained. The wisp still cannot be read when the game gives it no unit at all; target it, mouse over it or turn on friendly NPC nameplates.

## 0.1.4
- Fixed: the settings page (Options > AddOns > Trailnotes Wisp Watch) was taller than the options panel, so the Window section and its buttons drew below the panel. The page now scrolls inside the panel, with the scrollbar and the mouse wheel, at every UI scale. No font was made smaller.

## 0.1.3
- Safer saving: a find is now saved first, before the alert, the sharing or any redraw, and every step after it is guarded, so one problem can never keep a find out of the log or the counts from updating. A caught problem is shown in chat once and in /wispwatch status.
- New: click a find, place or known place in the list to open the world map at its zone, with the Wisp Watch pins; the spot pulses in gold for a few seconds. Out of combat only.
- New pin icon: the wisp icon in a ring (green yours, violet shared, amber known places) instead of the spell icon, and larger so it reads when the map is zoomed in.
- The pin tooltip shows "Ctrl+right-click: settings" once, at the bottom.
- The "Ruins" button is now "Places", since not every spot is a ruin. Places marked "not a ruin" keep that mark.
- Zone headers fold and unfold with a click (both views, and Known places). The state is remembered.
- The minimise arrow sits clear of the X. The five bottom buttons fit inside the window (it is a little wider).
- The blue hover glow on list rows is replaced by a subtle neutral highlight.

## 0.1.2
- New: Known places. The places where the wisp reacts are now built in, listed in the Ruins view (Places view since 0.1.3) by zone ("Known places"), apart from your own finds and shared spots.
- Places with a map position get an amber pin on the world map; the rest are listed by name only. Pins can be turned off in Options > AddOns > Trailnotes Wisp Watch or with /wispwatch known.
- Your own finds and spots shared by other players are still never bundled, and nothing you find is added to the known places.
- A new file is included: restart the game once after updating.

## 0.1.1
- New Wisp Watch icon in the addon list and in the window title bars.
- New round minimap button: left-click opens the wisp log, right-click opens the settings, drag moves it around the minimap. Can be hidden in Options > AddOns > Trailnotes Wisp Watch or with /wispwatch minimap.

## 0.1.0
- First release. The Shen'dorei Wisp watch as its own addon, made for WoW Forever and also working in WoW Classic Era (including Season of Discovery).
- Alerts you (screen message, sound, chat line) when the wisp gains Ancient Wisdom, and logs zone, subzone, position, spell id and character.
- The same subzone counts as one spot (first position kept, plus a count).
- World map pins, a Finds view, and a Ruins view grouped by zone and subzone with trigger counts.
- Optional spot sharing with other players (on by default; turn it off in Options > AddOns > Trailnotes Wisp Watch). Hidden addon channel, your guild and your group; never in visible chat.
- Stays quiet when Trailnotes Tourguide's own wisp watch is on.
- A new addon: restart the game once.
- Northtrail Studio
