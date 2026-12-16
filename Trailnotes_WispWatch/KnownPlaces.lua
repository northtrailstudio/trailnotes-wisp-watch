-- Trailnotes Wisp Watch: known places where the wisp reacts with Ancient Wisdom.
-- These places were collected in game through Wisp Watch (Northtrail Studio).
--   n       the place (subzone name as the game shows it).  x, y  map position (percent).
--   maps    other map names this group is drawn on; no maps = never pinned.
local ADDON, WW = ...

WW.KNOWN_VERSION = 4 -- 0.1.49: plus 15 places shared by Mico27
WW.Known = {
	{ zone = "Ashenvale", places = {
		{ n = "Bough Shadow", x = 90.11, y = 39.88 },
		{ n = "Demon Fall Canyon", x = 84.25, y = 72.67 },
		{ n = "Night Run", x = 64.84, y = 43.8 },
		{ n = "Satyrnaar", x = 83.18, y = 48.5 },
		{ n = "The Dor'Danil Barrow Den", x = 71.26, y = 75.55 },
		{ n = "The Howling Vale", x = 53.0, y = 37.49 },
		{ n = "The Ruins of Stardust", x = 35.7, y = 63.6 },
		{ n = "The Shrine of Aessina", x = 25.4, y = 48.7 },
		{ n = "The Zoram Strand", x = 12.2, y = 31.8 },
		{ n = "Bathran's Haunt", x = 30.74, y = 19.64, by = { "Mico27" } }, -- 0.1.49
		{ n = "The Ruins of Ordil'Aran", x = 29.04, y = 30.27, by = { "Mico27" } }, -- 0.1.49
	} },
	{ zone = "Azshara", places = {
		{ n = "Bear's Head", x = 36.6, y = 39.9 },
		{ n = "Blackmaw Hold", x = 42.1, y = 38.4 },
		{ n = "Lake Mennar", x = 44.8, y = 82.3 },
		{ n = "Ravencrest Monument", x = 66.2, y = 82.7 },
		{ n = "Ruins of Eldarath", x = 32.1, y = 50.1 },
		{ n = "Shadowsong Shrine", x = 16.6, y = 72.2 },
		{ n = "Temple of Arkkoran", x = 71.0, y = 44.0 },
		{ n = "Tower of Eldara", x = 87.8, y = 34.1 },
	} },
	{ zone = "Darkshore", places = {
		{ n = "Ameth'Aran", x = 40.5, y = 61.1 },
		{ n = "Bashal'Aran", x = 43.4, y = 36.7 },
		{ n = "Ruins of Mathystra", x = 56.6, y = 21.6 },
		{ n = "Tower of Althalaxx", x = 55.5, y = 24.6 },
		{ n = "Grove of the Ancients", x = 43.67, y = 75.18, by = { "Mico27" } }, -- 0.1.49
	} },
	{ zone = "Desolace", places = {
		{ n = "Ethel Rethor", x = 43.94, y = 34.93 },
		{ n = "Sargeron", x = 71.5, y = 23.87 },
		{ n = "Tethris Aran", x = 53.69, y = 13.55 },
	} },
	{ zone = "Eastern Plaguelands", places = {
		{ n = "Quel'Lithien Lodge", x = 45.7, y = 17.45 },
	} },
	{ zone = "Felwood", places = {
		{ n = "Irontree Woods", x = 45.4, y = 23.6 },
		{ n = "Jadefire Glen", x = 43.3, y = 85.0 },
		{ n = "Jadefire Run", x = 42.9, y = 22.5 },
		{ n = "Jaedenar", x = 41.07, y = 57.42 },
		{ n = "Morlos'Aran", x = 55.1, y = 88.8 },
		{ n = "Ruins of Constellas", x = 41.93, y = 65.41 },
	} },
	{ zone = "Feralas", places = {
		{ n = "Dire Maul", x = 59.1, y = 43.8 },
		{ n = "Dire Maul", x = 54.54, y = 48.31 },
		{ n = "Ruins of Isildien", x = 59.43, y = 54.11 },
		{ n = "The Twin Colossals", x = 48.16, y = 39.22 },
		{ n = "Feathermoon Stronghold", x = 33.52, y = 42.85, by = { "Mico27" } }, -- 0.1.49
		{ n = "Oneiros", x = 50.43, y = 15.18, by = { "Mico27" } }, -- 0.1.49
		{ n = "Ruins of Ravenwind", x = 45.05, y = 2.31, by = { "Mico27" } }, -- 0.1.49
		{ n = "Ruins of Solarsal", x = 26.06, y = 47.71, by = { "Mico27" } }, -- 0.1.49
	} },
	{ zone = "Mount Hyjal", places = {
		{ n = "Cradle of Tranquility", x = 39.5, y = 40.3 },
		{ n = "Malorne's Retreat", x = 36.19, y = 75.23, by = { "Mico27" } }, -- 0.1.49
		{ n = "Summit of Eternity", x = 76.16, y = 37.51, by = { "Mico27" } }, -- 0.1.49
	} },
	{ zone = "Shen'dralas", places = {
		{ n = "Valley of Bones", x = 20.88, y = 23.15 },
		{ n = "Valley of Bones", x = 50.1, y = 23.9 },
		{ n = "Bristleback Retreat", x = 71.79, y = 23.01, by = { "Mico27" } }, -- 0.1.49
		{ n = "Evenshade's Overlook", x = 33.44, y = 45.73, by = { "Mico27" } }, -- 0.1.49
		{ n = "Forlorn Gardens", x = 65.30, y = 77.92, by = { "Mico27" } }, -- 0.1.49
		{ n = "Magram Front", x = 63.63, y = 58.03, by = { "Mico27" } }, -- 0.1.49
		{ n = "Outcast Hideaway", x = 31.06, y = 69.64, by = { "Mico27" } }, -- 0.1.49
	} },
	{ zone = "The Hinterlands", maps = { "The Hinterlands", "Hinterlands" }, places = { -- 0.1.49: new zone group
		{ n = "Quel'Danil Lodge", x = 28.44, y = 48.24, by = { "Mico27" } },
	} },
	{ zone = "Teldrassil", places = {
		{ n = "Ban'ethil Barrow Den", x = 44.4, y = 57.9 },
		{ n = "The Oracle Glade", x = 40.3, y = 38.9 },
	} },
	{ zone = "Winterspring", places = {
		{ n = "The Ruins of Kel'Theril", x = 50.09, y = 43.89 },
	} },
	{ zone = "Zephra's Isle", places = {
		{ n = "Shrine of Akir", x = 67.4, y = 48.8 },
	} },
}

-- ---------------------------------------------------------------------------------------------------------------------------
-- 0.1.12: credits -------------------------------------------------------------------------------------------------------------
-- Per-name opt-out: put a display name here (exactly as written in `by`) and every place it reported shows the default credit instead.
WW.KNOWN_CREDIT_OPTOUT = {
	-- ["Some Name"] = true,
}
WW.KNOWN_COMMUNITY = "Wisp Watch" -- 0.1.45: places collected in game through Wisp Watch
-- the names to show for a place: the reporters, with opted-out names replaced by the default credit (once), or the default credit when none is recorded
function WW.KnownCreditNames(p)
	local out, seen = {}, {}
	for _, n in ipairs((type(p) == "table" and type(p.by) == "table") and p.by or {}) do
		if type(n) == "string" and n ~= "" then
			if WW.KNOWN_CREDIT_OPTOUT[n] then n = WW.KNOWN_COMMUNITY end
			if not seen[n] then seen[n] = true; out[#out + 1] = n end
		end
	end
	if #out == 0 then out[1] = WW.KNOWN_COMMUNITY end
	return out
end
function WW.KnownCreditText(p) return table.concat(WW.KnownCreditNames(p), ", ") end
-- every credited name (opt-outs applied), sorted, for the "thanks" lists
function WW.KnownCreditAll()
	local seen, out = {}, {}
	for _, g in ipairs(WW.Known) do
		for _, p in ipairs(g.places) do
			for _, n in ipairs(WW.KnownCreditNames(p)) do if n ~= WW.KNOWN_COMMUNITY and not seen[n] then seen[n] = true; out[#out + 1] = n end end
		end
	end
	table.sort(out)
	return out
end

-- Read-only helpers (nothing here writes to WW.Known or to your saved variables)
-- ---------------------------------------------------------------------------------------------------------------------------
local mapKeyCache, placeKeyCache = {}, {} -- caches live here, so WW.Known itself is never modified
-- 0.1.38: a place name as a key, without a leading "The": the game may show "The Twin Colossals" where a list has "Twin Colossals". Used for known-place matching only (WW.SubKey, used for your own finds, is unchanged).
function WW.PlaceKey(s)
	if type(s) ~= "string" then return nil end
	return WW.SubKey((s:gsub("^[Tt]he%s+", "")))
end
local PKey = WW.PlaceKey
local function MapKeys(g)
	if mapKeyCache[g] then return mapKeyCache[g] end
	local keys = {}
	for _, name in ipairs(g.maps or { g.zone }) do
		local k = WW.SubKey(name)
		if k then keys[k] = true end
	end
	mapKeyCache[g] = keys
	return keys
end
local function PlaceKeys(p)
	if placeKeyCache[p] then return placeKeyCache[p] end
	local keys = {}
	for _, name in ipairs({ p.n, unpack(p.alt or {}) }) do
		local k = PKey(name)
		if k then keys[k] = true end
	end
	placeKeyCache[p] = keys
	return keys
end
function WW.KnownHasPin(p) return type(p.x) == "number" and type(p.y) == "number" end

-- total places, and how many of them have a map pin
-- 0.1.49: distinct places: the same zone + subzone listed twice (Dire Maul, Valley of Bones) counts once.
-- 0.1.50: pinned counts distinct places too: a place counts as pinned when any of its entries has coordinates.
function WW.KnownCount()
	local total, pinned, seen, pinSeen = 0, 0, {}, {}
	for _, g in ipairs(WW.Known) do
		for _, p in ipairs(g.places) do
			local k = (WW.PlaceKey(g.zone) or tostring(g.zone)) .. "|" .. (WW.PlaceKey(p.n) or tostring(p.n))
			if not seen[k] then seen[k] = true; total = total + 1 end
			if WW.KnownHasPin(p) and not pinSeen[k] then pinSeen[k] = true; pinned = pinned + 1 end
		end
	end
	return total, pinned
end

-- 0.1.50: the note under "Known places" in the Places view. Every number is computed from WW.Known at runtime.
function WW.KnownPlacesNote()
	local total, pinned = WW.KnownCount()
	local pins
	if total > 0 and pinned >= total then pins = "All " .. total .. " have a map pin (amber)."
	else pins = pinned .. " have a map pin (amber); the rest are listed by name only." end
	return "Known places, collected in game through Wisp Watch and bundled with the addon. " .. pins .. " Your own finds are shown in green as Your find."
end

-- did one of YOUR finds happen at this place? (same zone name and the same subzone name; zone groups with no map of their own
-- match on the subzone name alone)
-- 0.1.33: a find whose subzone name is not a known place can still be the same spot by position. The wisp reacts over an area,
-- and a find's subzone can differ from the name a known place is listed under. Radius 2.5 map units: above that gap, and below the closest
-- pair of different known places with positions in one zone (Feralas, 3.33). Only places with a position, same zone, and only
-- when the find's subzone name does not match any known place in that zone by name.
WW.KNOWN_NEAR = 2.5
local function NamesAnyKnown(z_rows_places, sk)
	if not sk then return false end
	for _, p in ipairs(z_rows_places) do
		if PKey(p.n) == sk then return true end
		for _, a in ipairs(p.alt or {}) do if PKey(a) == sk then return true end end
	end
	return false
end
local function InGroupZone(g, e)
	if g.maps ~= nil and #g.maps == 0 then return false end -- zone-free groups (Dire Maul, Raids): name only
	local zk = WW.SubKey(e.zone)
	if not zk then return false end
	for _, name in ipairs(g.maps or { g.zone }) do if WW.SubKey(name) == zk then return true end end
	return false
end
-- the known place (original bundled table) in the find's zone that the find is near, or nil
function WW.KnownNearFind(e)
	if not e or e.test or not (e.x and e.y) then return nil end
	for _, g in ipairs(WW.Known or {}) do
		if InGroupZone(g, e) then
			if NamesAnyKnown(g.places, PKey(e.sub)) then return nil end
			local best, bd
			for _, p in ipairs(g.places) do
				local pts = {}
				if type(p.x) == "number" and type(p.y) == "number" then pts[#pts + 1] = { p.x, p.y } end
				for _, q in ipairs(p.also or {}) do pts[#pts + 1] = q end
				for _, q in ipairs(pts) do
					local d = WW.Dist(e.x, e.y, q[1], q[2])
					if d <= WW.KNOWN_NEAR and (not bd or d < bd) then best, bd = p, d end
				end
			end
			if best then return g, best end
		end
	end
	return nil
end

-- 0.1.38: the known place a find belongs to: by its subzone name (the place's name or an alt spelling, "The" ignored; zone-free groups
-- such as Dire Maul by name alone), else by position (KnownNearFind). A place whose name starts with "Near " is only a point,
-- not a subzone name, so it is matched by position only.
-- Returns the group, the place and "name" or "near", or nil.
local function PointOnly(k) return type(k) == "string" and k:sub(1, 4) == "near" end -- 0.1.45: a name like "Near ..." is a point, not a subzone
function WW.KnownMatch(e)
	if not e or e.test then return nil end
	local sk = PKey(e.sub)
	if sk then
		for _, g in ipairs(WW.Known or {}) do
			if InGroupZone(g, e) or (g.maps ~= nil and #g.maps == 0) then
				for _, p in ipairs(g.places) do
					local k = PlaceKeys(p)[sk]
					if k and not PointOnly(sk) then return g, p, "name" end
				end
			end
		end
	end
	local g, p = WW.KnownNearFind(e)
	if p then return g, p, "near" end
	return nil
end
-- 0.1.38: the name a find is shown under. A find that matched a known place by position only (its subzone has another name) shows that
-- place's name instead of the find's own subzone. nil = show the subzone as before.
function WW.FindLabel(e)
	local ok, g, p, how = pcall(WW.KnownMatch, e)
	if ok and p and how == "near" and p.n and PKey(p.n) ~= PKey(e.sub) then return p.n end
	return nil
end

function WW.KnownFound(g, p)
	local zoneFree = g.maps ~= nil and #g.maps == 0
	local keys, mk = PlaceKeys(p), MapKeys(g)
	for _, e in ipairs(WW.DB().log) do
		if not e.test and e.sub then
			local sk = PKey(e.sub)
			if sk and keys[sk] and (zoneFree or mk[WW.SubKey(e.zone) or ""]) then return true end
		end
		if not zoneFree then -- 0.1.33: a find near the place by position
			local ng, np = WW.KnownNearFind(e)
			if np and ng == g and np.n == p.n then return true end
		end
	end
	return false
end

-- the groups for the list: { { zone, places = { { n, x, y, notRuin, pin, found } } } } (fresh tables; WW.Known is never changed)
function WW.KnownList()
	local out = {}
	for _, g in ipairs(WW.Known) do
		local z = { zone = g.zone, places = {}, maps = g.maps, mapped = not (g.maps ~= nil and #g.maps == 0) }
		for _, p in ipairs(g.places) do
			z.places[#z.places + 1] = { n = p.n, x = p.x, y = p.y, notRuin = p.notRuin and true or false, pin = WW.KnownHasPin(p), found = WW.KnownFound(g, p), by = p.by, unconfirmed = p.unconfirmed and true or false }
		end
		out[#out + 1] = z
	end
	return out
end

-- the places with coordinates that belong on this world map (by the map's name); nothing is guessed for a map that is not named
function WW.KnownForMap(mapID)
	local name = WW.MapName and WW.MapName(mapID)
	local key = name and not name:match("^map %d+$") and WW.SubKey(name)
	local out = {}
	if not key then return out end
	for _, g in ipairs(WW.Known) do
		if MapKeys(g)[key] then
			for _, p in ipairs(g.places) do
				if WW.KnownHasPin(p) then out[#out + 1] = { zone = g.zone, n = p.n, x = p.x, y = p.y, notRuin = p.notRuin and true or false, found = WW.KnownFound(g, p), by = p.by, unconfirmed = p.unconfirmed and true or false } end
			end
		end
	end
	return out
end

-- 0.1.8: the Known places list together with YOUR OWN finds (from the saved log), for the Places view. Display only:
-- nothing here writes to the bundled data, the log, or the sharing.
-- Returns groups { zone, maps, mapped, group, rows = { ... } } sorted by zone name. A row is one of:
--   { kind = "known", p = <known place> }                                  a known place you have not triggered
--   { kind = "both",  p = <known place>, o = <own spot> }                   a known place that you triggered too (merged)
--   { kind = "own",   o = <own spot> }                                     one of your spots that no known place has
-- own spot = { sub, x, y, map, zone, n (triggers), first, last }. Own spots are grouped like the Finds list: same zone and subzone
-- name is one spot (first coordinates kept); without a subzone name, spots within WW.NEAR share one.
function WW.KnownPlacesWithOwn()
	local groups, byZoneKey, extra = {}, {}, {}
	for _, g in ipairs(WW.KnownList()) do
		local z = { zone = g.zone, maps = g.maps, mapped = g.mapped, group = g, rows = {}, keys = {} }
		for _, p in ipairs(g.places) do z.rows[#z.rows + 1] = { kind = "known", p = p } end
		for _, name in ipairs(g.maps or { g.zone }) do local k = WW.SubKey(name); if k then z.keys[k] = true end end
		z.zoneFree = g.maps ~= nil and #g.maps == 0
		groups[#groups + 1] = z
	end
	-- own spots, oldest first so the first coordinates stay
	local spots, spotOrder = {}, {}
	local log = WW.DB().log
	for i = #log, 1, -1 do
		local e = log[i]
		if not e.test then
			local zk = WW.SubKey(e.zone) or "?"
			local list = spots[zk]
			if not list then list = {}; spots[zk] = list; spotOrder[#spotOrder + 1] = { key = zk, zone = e.zone or "Unknown zone", map = e.map } end
			local o
			for _, x in ipairs(list) do if WW.SameSpot(x, e) then o = x; break end end
			if not o then
				o = { sub = e.sub, x = e.x, y = e.y, map = e.map, zone = e.zone, n = 0, first = e.t }
				list[#list + 1] = o
			end
			o.n = o.n + 1
			o.last = e.t
			if not o.sub and e.sub then o.sub = e.sub end
		end
	end
	local function FindGroup(zk)
		for _, z in ipairs(groups) do if z.keys[zk] then return z end end
		return nil
	end
	-- alt spellings of a known place, by its name (matching only)
local altByName
local function AltsOf(n)
	if not altByName then
		altByName = {}
		for _, g in ipairs(WW.Known) do for _, p in ipairs(g.places) do if p.alt then altByName[p.n] = p.alt end end end
	end
	return altByName[n] or {}
end
local function MatchesKnown(p, sk)
	if not sk then return false end
	if PKey(p.n) == sk then return true end
	for _, a in ipairs(AltsOf(p.n)) do if PKey(a) == sk then return true end end
	return false
end
local function MatchRow(z, sk)
	if not sk then return nil end
	for _, r in ipairs(z.rows) do
		if r.p and not r.o and MatchesKnown(r.p, sk) then return r end
	end
	return nil
end
local function PlaceOwn(z, o)
		local sk = PKey(o.sub)
		local r = MatchRow(z, sk)
		if not r and not z.zoneFree then -- 0.1.33: same spot by position
			local _, np = WW.KnownNearFind(o)
			if np then
				for _, rr in ipairs(z.rows) do if rr.p and not rr.o and rr.p.n == np.n then r = rr; break end end
			end
		end
		if r then r.kind = "both"; r.o = o
		else z.rows[#z.rows + 1] = { kind = "own", o = o } end
	end
	for _, so in ipairs(spotOrder) do
		local z = FindGroup(so.key)
		if not z then
			-- a zone the known places do not have: its own group (named like the find's zone)
			z = { zone = so.zone, maps = { so.zone }, mapped = true, group = { zone = so.zone, maps = { so.zone } }, rows = {}, keys = { [so.key] = true } }
			groups[#groups + 1] = z
		end
		for _, o in ipairs(spots[so.key]) do PlaceOwn(z, o) end
	end
	-- zone-free groups (Dire Maul, Raids) are matched by subzone name alone, as KnownFound does
	for _, z in ipairs(groups) do
		if z.zoneFree then
			for _, so in ipairs(spotOrder) do
				for _, o in ipairs(spots[so.key]) do
					local sk = PKey(o.sub)
					if sk then
						for _, r in ipairs(z.rows) do
							if r.kind == "known" and r.p and PKey(r.p.n) == sk then r.kind = "both"; r.o = o end
						end
					end
				end
			end
		end
	end
	table.sort(groups, function(a, b) return a.zone:lower() < b.zone:lower() end)
	return groups
end
