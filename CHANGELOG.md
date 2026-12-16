## Trailnotes Wisp Watch 0.1.50
Made for WoW Forever.

### 0.1.50
- Fixed: in the Places view, the note under "Known places" said "57 have a map pin (amber); the rest are listed by name only." The 57 counted entries, including Dire Maul and Valley of Bones twice, and every known place has a pin. The note now counts distinct places, the same way as the totals, and every number in it is computed from the bundled list when the view is drawn. When every place has a pin it says "All 55 have a map pin (amber)."; otherwise "N have a map pin (amber); the rest are listed by name only." The rest of the text and the font are unchanged.
- A /reload is enough.

### 0.1.49
- New: 15 more known places, shared by Mico27, are bundled with the addon, each credited to Mico27: Ashenvale: Bathran's Haunt, The Ruins of Ordil'Aran; Darkshore: Grove of the Ancients; Feralas: Feathermoon Stronghold, Oneiros, Ruins of Ravenwind, Ruins of Solarsal; The Hinterlands: Quel'Danil Lodge (a new zone group, with its map pin); Mount Hyjal: Malorne's Retreat, Summit of Eternity; Shen'dralas: Bristleback Retreat, Evenshade's Overlook, Forlorn Gardens, Magram Front, Outcast Hideaway. The bundled list now has 55 distinct known places.
- Thanks to Mico27 for sharing 15 wisp places.
- Fixed: the wisp reacts anywhere in a subzone, so Import now treats a place as already listed when the same zone and subzone is a known place, one of your own finds, a shared spot or an imported place, whatever the distance (before, only within 1.5 map units, so the same subzone recorded further away was imported again). Places with no subzone are still skipped. The Export list leaves out repeats of the same subzone the same way. Names are compared ignoring case and a leading "The ".
- Fixed: places imported by 0.1.48 as duplicates no longer inflate the counts. The Imported count and the "Imported places" sections and pins only show imported subzones that are not already known, found or shared, once each. The stored imported list is not changed; Remove imported still deletes all imported places.
- Fixed: the bundled list has Dire Maul (Feralas) and Valley of Bones (Shen'dralas) twice. Both map pins stay, but each counts once in Known places, Places visited, the zone headers and the progress bar.
- Fixed: visit marks saved by older versions under older place ids (for example "Twin Colossals / Dream Bough" or "Ruins of Isildien" with old coordinates) count again when their zone and subzone match a known place. Marks that match nothing are ignored and never deleted.
- A /reload is enough.

### 0.1.48
- New: the Import box also accepts a full Wisp Watch export, as copied with "Copy as text" or /ww export and pasted by another player. The format is detected automatically, there is no toggle, and plain place lines keep working as before, also mixed with export rows. Every export the addon has written is read: the finds rows "time | character | zone | subzone | map id | x, y | seen on | spell id | spot" (all versions, with or without the extra "found Nx, last ..." column from 0.1.25), and the "zone | place | reported by" list of bundled known places at the end of "Copy as text" (from 0.1.12), which comes in without coordinates. Columns are found from the export's header line when it is included, otherwise from the known layout. Lines starting with -- and blank lines are skipped; rows with no subzone, an unknown subzone, coordinates outside 0 to 100 or nonsense are skipped. The subzone is checked against the game client's area names exactly as for place lines, and duplicates are skipped. The character name and the times from an export are never stored or shown; only the place is saved, with source = "import". Chat still prints "Added X, skipped Y"; a skipped export row is listed by its subzone only.
- Changed: the instruction above the Import box now says it accepts place lines or a full Wisp Watch export. The grey example column on the right is unchanged.
- A /reload is enough.

### 0.1.47
- Changed: the Import window shows the example as a grey column to the right of the box, top-aligned with it: "Example:" with Everlook 52.3, 40.1 / Astranaar 35.0 48.2 / Nighthaven on separate lines under it, one place per line as they would be pasted.
- Changed: the text box in the Import and Export windows is narrower, about 40 characters plus the scrollbar, and sits on the left. The instruction text stays across the top. Import and Cancel stay centred under the window.
- A /reload is enough.

### 0.1.46
- Fixed: the Import and Export places boxes were a black area with no visible edge. Both now have a bordered box with a slightly lighter background, inset from the window edges.
- New: the empty Import box shows a light grey hint "Paste places here, one per line", hidden as soon as there is text or the box has focus. The Import window opens with the box not focused, so the hint is visible; click the box to type or paste.
- Changed: the scrollbar on the right of both boxes has a visible track inside the box and is hidden when there is nothing to scroll.
- New: clicking anywhere inside the bordered box puts the cursor in the text.
- New: the Import window shows a grey example line under the instruction: "Example: Everlook 52.3, 40.1 · Astranaar 35.0 48.2 · Nighthaven".
- New: the Finds view shows a collapsible "Imported places (N)" section between "Shared by other players" and "Ancient Wisdom received", grouped by zone. It is hidden when nothing is imported. The stats line shows "Imported: N". The Places view lists imported places as before.
- A /reload is enough.

### 0.1.45
- Changed: the bundled known places are now the 42 places collected in game through Wisp Watch: the places it logged itself plus the spots other Wisp Watch players shared, merged where they are the same spot. All 42 have a map position. Only the subzone, zone and coordinates are kept.
- Changed: known places show "Reported by Wisp Watch", and the Places view calls them known places.
- A /reload is enough.

### 0.1.44
- Changed: the bundled known places are now only the 17 places Wisp Watch itself logged in game (7 zones, each with its map position). The earlier bundled list is no longer included.
- Fixed: if KnownPlaces.lua is missing, the addon now runs with no known places instead of showing an error in the Places view.
- New: Export, Import and Remove imported buttons next to Finds / Places. Export opens a box with every place as text, one per line: subzone and coordinates (one decimal), or the subzone alone when there is no position. Import opens a paste box: each line is a subzone, optionally followed by coordinates as "45.2, 61.8" or "45.2 61.8". Only real subzone names are accepted, checked against the game client's own area names and the subzones Wisp Watch has seen; coordinates must be between 0 and 100. Empty and comment lines are ignored; unknown subzones, bad coordinates, junk and places already listed (same subzone, within 1.5 map units, or a name-only line for a subzone already listed) are skipped. Chat shows "Added X, skipped Y" and up to 5 skipped lines. Imported places are stored apart from your own finds with source = "import", listed in the Places view under "Imported places", and drawn as light-blue pins when their subzone can be placed on a map. Remove imported asks for confirmation and removes only imported places. /ww import and /ww placesexport open the same boxes.
- A /reload is enough.

