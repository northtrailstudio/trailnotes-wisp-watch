## Trailnotes Wisp Watch 0.1.47
Made for WoW Forever.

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

