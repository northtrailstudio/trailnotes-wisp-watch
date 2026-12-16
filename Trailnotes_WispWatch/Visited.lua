-- Trailnotes Wisp Watch 0.1.15: places visited, per character.
-- A known (bundled) place counts as visited for this character when the character has stood there:
--   * a place with a subzone name: the character's current subzone (or zone) name is that place's name or one of its other spellings,
--     in the place's zone;
--   * a place known only by coordinates: the character is on that place's map within
--     WW.NEAR map units of the coordinates (the same distance the addon uses to call two finds the same spot).
-- A find of your own logged at the place also counts, since the wisp can only react where you are.
-- Stored in TrailnotesWispWatchCharDB.visited (saved per character by the game): [place id] = time first visited.
-- The total is the bundled known places only; shared spots and your own finds never change it.
local ADDON, WW = ...

-- 0.1.44: if KnownPlaces.lua is missing, the addon still runs, with no known places.
if type(WW.Known) ~= "table" then WW.Known = {} end
if type(WW.PlaceKey) ~= "function" then
	function WW.PlaceKey(s)
		if type(s) ~= "string" then return nil end
		return WW.SubKey((s:gsub("^[Tt]he%s+", "")))
	end
end
if type(WW.KnownCount) ~= "function" then function WW.KnownCount() return 0, 0 end end
if type(WW.KnownCreditText) ~= "function" then function WW.KnownCreditText() return WW.KNOWN_COMMUNITY or "Wisp Watch" end end

function WW.CharDB()
	if type(_G.TrailnotesWispWatchCharDB) ~= "table" then _G.TrailnotesWispWatchCharDB = {} end
	local d = _G.TrailnotesWispWatchCharDB
	if type(d.visited) ~= "table" then d.visited = {} end
	return d
end

function WW.PlaceId(zone, p)
	local id = tostring(zone) .. "|" .. tostring(p.n)
	if type(p.x) == "number" and type(p.y) == "number" then id = id .. "|" .. string.format("%.1f,%.1f", p.x, p.y) end
	return id
end

local function Generic(k) return type(k) == "string" and k:sub(1, 4) == "near" end -- 0.1.45: a name like "Near ..." is a point, not a subzone

-- is the character at this place right now?
local function Here(g, p, w)
	local zoneFree = g.maps ~= nil and #g.maps == 0
	local zk, inZone = WW.SubKey(w.zone), false
	if zoneFree then inZone = true
	else
		for _, name in ipairs(g.maps or { g.zone }) do if zk and WW.SubKey(name) == zk then inZone = true end end
	end
	if not inZone then return false end
	local sub, zone = WW.PlaceKey(w.sub), zk -- 0.1.38: "The" is ignored in place names
	for _, name in ipairs({ p.n, unpack(p.alt or {}) }) do
		local k = WW.PlaceKey(name)
		if k and not Generic(k) and (k == sub or k == zone) then return true end
	end
	if type(p.x) == "number" and type(p.y) == "number" and w.x and w.y then
		local dx, dy = w.x - p.x, w.y - p.y
		if math.sqrt(dx * dx + dy * dy) <= (WW.NEAR or 1.5) then return true end
	end
	-- 0.1.23: other reported positions of the same place
	if type(p.also) == "table" and w.x and w.y then
		for _, q in ipairs(p.also) do
			local dx, dy = w.x - q[1], w.y - q[2]
			if math.sqrt(dx * dx + dy * dy) <= (WW.NEAR or 1.5) then return true end
		end
	end
	return false
end
WW.PlaceHere = Here


-- 0.1.49: the wisp reacts anywhere in a subzone, so a place is its zone + subzone; coordinates do not tell places apart.
-- Subzone names are compared with WW.PlaceKey (case-insensitive, punctuation ignored, a leading "The " ignored); zone names
-- the same way. When one of the two places has no known zone, the subzone name alone decides.
function WW.ZoneKey(s)
	if type(s) ~= "string" or s == "" then return nil end
	return WW.PlaceKey(s)
end
-- the zone key of a place { zone, map }: its zone name, else the name of its map
function WW.PlaceZoneKey(o)
	if type(o) ~= "table" then return nil end
	local z = WW.ZoneKey(o.zone)
	if z then return z end
	if o.map and WW.MapName then
		local ok, n = pcall(WW.MapName, o.map)
		if ok and type(n) == "string" and not n:match("^map %d+$") then return WW.ZoneKey(n) end
	end
	return nil
end
-- same place? same subzone, and the same zone unless one zone is unknown
function WW.SamePlace(a, b)
	local ka, kb = WW.PlaceKey(a and a.sub), WW.PlaceKey(b and b.sub)
	if not ka or ka ~= kb then return false end
	local za, zb = WW.PlaceZoneKey(a), WW.PlaceZoneKey(b)
	if za and zb then return za == zb end
	return true
end
local function PlaceSlot(o) return (WW.PlaceZoneKey(o) or "?") .. "|" .. (WW.PlaceKey(o.sub) or "") end

-- 0.1.27: is the Shen'dorei Wisp summoned right now? the choice "Only with wisp out": a known place only counts as visited
-- while the wisp is out (flight paths still count as long as it is).
-- C_PetJournal.GetSummonedPetGUID gives the summoned companion's journal id (a BattlePet GUID). It is the wisp when it equals the
-- wisp's remembered journal id (TrailnotesWispWatchDB.wispPet), or when the journal says that pet is the Shen'dorei Wisp
-- (WW.SummonedIsWisp, by its name). Another companion, no companion, or a value that cannot be read: not counted.
-- Read-only: never writes the saved data. Every call is guarded, so a value the game hides never raises.
function WW.WispIsSummoned()
	local cj = _G.C_PetJournal
	if not (type(cj) == "table" and type(cj.GetSummonedPetGUID) == "function") then return false end
	local ok, g = pcall(cj.GetSummonedPetGUID)
	if not ok or WW.Secret(g) or type(g) ~= "string" or g == "" then return false end
	local d = type(_G.TrailnotesWispWatchDB) == "table" and _G.TrailnotesWispWatchDB or nil
	local saved = d and d.wispPet
	if type(saved) == "string" and saved ~= "" and saved == g then return true end
	if WW.SummonedIsWisp and WW.SummonedIsWisp(g) then return true end
	return false
end

-- check where the character is and remember new visits. -> number of places newly marked
function WW.CheckVisited(w)
	w = w or (WW.Where and WW.Where()) or {}
	if not WW.WispIsSummoned() then return 0 end -- 0.1.27: only with the wisp out (subzone, coordinates and also points alike)
	local v = WW.CharDB().visited
	local n = 0
	for _, g in ipairs(WW.Known or {}) do
		for _, p in ipairs(g.places) do
			local id = WW.PlaceId(g.zone, p)
			if not v[id] and Here(g, p, w) then v[id] = WW.Epoch(); n = n + 1 end
		end
	end
	if n > 0 and WW.UI and WW.UI.Refresh then pcall(WW.UI.Refresh) end
	return n
end

-- 0.1.49: old per-character visit marks. Earlier versions saved marks under older place ids: "zone|name" without coordinates,
-- coordinates that were later changed, or older names such as "Twin Colossals / Dream Bough". Such a mark still counts when its
-- zone and subzone are a known place's. The subzone is read from the key: the part before " / ", without trailing coordinates,
-- compared with WW.PlaceKey ("The " ignored). Read-only: marks that match nothing are ignored and never deleted or rewritten.
local function MarkName(name)
	if type(name) ~= "string" then return nil end
	name = name:match("^(.-)%s+/%s+.*$") or name
	name = name:gsub("%s*%d+%.?%d*%s*,%s*%d+%.?%d*%s*$", "")
	return WW.PlaceKey(name)
end
-- -> zone key, subzone key of a visited key, or nil
function WW.VisitKeyPlace(key)
	if type(key) ~= "string" then return nil end
	local zone, rest = key:match("^([^|]+)|(.+)$")
	if not zone then return nil end
	local name = rest:match("^([^|]*)") or rest
	local zk, sk = WW.ZoneKey(zone), MarkName(name)
	if not zk or not sk then return nil end
	return zk, sk
end
local function GroupZoneKeys(g)
	local keys = {}
	local z = WW.ZoneKey(g.zone); if z then keys[z] = true end
	for _, name in ipairs(g.maps or {}) do local k = WW.ZoneKey(name); if k then keys[k] = true end end
	return keys
end
local function PlaceNameKeys(p)
	local keys = {}
	for _, name in ipairs({ p.n, unpack(p.alt or {}) }) do local k = WW.PlaceKey(name); if k and not Generic(k) then keys[k] = true end end
	return keys
end
-- the time of a visit mark for this place, current id or an old key with the same zone + subzone (nil when none)
function WW.VisitMarkTime(g, p)
	local v = WW.CharDB().visited
	local t = v[WW.PlaceId(g.zone, p)]
	if t then return (type(t) == "number" and t) or 0 end
	-- the same place listed twice (Dire Maul, Valley of Bones): a mark on the other entry counts too
	local pk = WW.PlaceKey(p.n)
	for _, q in ipairs(g.places or {}) do
		if q ~= p and pk and WW.PlaceKey(q.n) == pk then
			local tq = v[WW.PlaceId(g.zone, q)]
			if tq then return (type(tq) == "number" and tq) or 0 end
		end
	end
	local zk, nk = GroupZoneKeys(g), PlaceNameKeys(p)
	local best
	for key, tv in pairs(v) do
		local kz, ks = WW.VisitKeyPlace(key)
		if kz and zk[kz] and nk[ks] then
			local n = (type(tv) == "number" and tv) or 0
			if not best or n < best then best = n end
		end
	end
	return best
end

-- visited? (remembered, an old mark for the same zone + subzone, or one of your own finds there)
function WW.PlaceVisited(g, p)
	if WW.VisitMarkTime(g, p) ~= nil then return true end
	if WW.KnownFound and WW.KnownFound(g, p) then return true end
	return false
end

-- 0.1.49: distinct bundled places: the same zone + subzone listed twice (Dire Maul in Feralas, Valley of Bones in Shen'dralas)
-- is one place in every count. Both map pins stay.
local function DistinctKey(g, p) return (WW.ZoneKey(g.zone) or tostring(g.zone)) .. "|" .. (WW.PlaceKey(p.n) or tostring(p.n)) end

-- -> visited, total, and the unvisited places in the character's current zone { { zone, n } }
function WW.VisitProgress()
	local visited, total, here = 0, 0, {}
	local w = (WW.Where and WW.Where()) or {}
	local zk = WW.SubKey(w.zone)
	local order, byKey = {}, {}
	for _, g in ipairs(WW.Known or {}) do
		local inZone = false
		for _, name in ipairs(g.maps or { g.zone }) do if zk and WW.SubKey(name) == zk then inZone = true end end
		for _, p in ipairs(g.places) do
			local k = DistinctKey(g, p)
			local d = byKey[k]
			if not d then d = { visited = false, inZone = inZone, zone = g.zone, n = p.n }; byKey[k] = d; order[#order + 1] = d
			elseif inZone then d.inZone = true end
			if not d.visited and WW.PlaceVisited(g, p) then d.visited = true end
		end
	end
	for _, d in ipairs(order) do
		total = total + 1
		if d.visited then visited = visited + 1
		elseif d.inZone then here[#here + 1] = { zone = d.zone, n = d.n } end
	end
	return visited, total, here
end

-- 0.1.24: visited marks in the Places view ------------------------------------------------------------------------------------
-- The original bundled place (with its alt spellings) for a zone and place name, so matching works like everywhere else.
function WW.KnownOriginal(zone, n)
	for _, g in ipairs(WW.Known or {}) do
		if g.zone == zone then
			for _, p in ipairs(g.places) do if p.n == n then return g, p end end
		end
	end
	return nil
end

-- -> visited (boolean), time first visited (or nil), countedByOwnFind (boolean)
function WW.PlaceVisitInfo(zone, n)
	local g, p = WW.KnownOriginal(zone, n)
	if not p or not WW.PlaceVisited(g, p) then return false end
	local t = WW.VisitMarkTime(g, p)
	if type(t) == "number" and t > 0 then return true, t, false end
	if t ~= nil then return true, nil, false end
	return true, nil, true
end

-- tooltip line for a visited place, or nil
function WW.VisitedText(zone, n)
	local visited, t, byFind = WW.PlaceVisitInfo(zone, n)
	if not visited then return nil end
	if t then return "Visited " .. WW.Stamp(t) end
	if not byFind then return "Visited" end
	return "Visited (your find here)"
end

-- visited / total of the bundled places in one zone group
function WW.ZoneVisitProgress(zone)
	local visited, total, seen = 0, 0, {}
	for _, g in ipairs(WW.Known or {}) do
		if g.zone == zone then
			for _, p in ipairs(g.places) do
				local k = DistinctKey(g, p) -- 0.1.49: a place listed twice counts once
				local d = seen[k]
				if not d then d = { visited = false }; seen[k] = d; total = total + 1 end
				if not d.visited and WW.PlaceVisited(g, p) then d.visited = true end
			end
		end
	end
	for _, d in pairs(seen) do if d.visited then visited = visited + 1 end end
	return visited, total
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- 0.1.44: import and export of wisp places as plain text.
-- One place per line: "<subzone name>" or "<subzone name> <x, y>", coordinates also accepted as "<x> <y>".
-- Imported places are kept apart from your own finds in TrailnotesWispWatchDB.imported, each with source = "import".
-- A line is only accepted when its subzone name is a real area name: from the game client itself (C_Map.GetAreaInfo, read once
-- and cached) or a subzone Wisp Watch has seen with GetSubZoneText (saved in TrailnotesWispWatchDB.seenSubs), plus the subzones
-- of your own finds and shared spots. No list of area names is bundled.
-- ---------------------------------------------------------------------------------------------------------------------------
WW.IMPORT_NEAR = 1.5      -- same subzone within this many map units = the same place
WW.IMPORT_SKIP_LINES = 5  -- skipped lines listed in chat, at most this many

local function Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function NameKey(s)
	s = Trim(s):lower():gsub("%s+", " ")
	if s == "" then return nil end
	return s
end
WW.ImportNameKey = NameKey

function WW.Imported()
	local d = WW.DB()
	if type(d.imported) ~= "table" then d.imported = {} end
	return d.imported
end

local areaCache -- 0.1.44: declared before RememberSub, which adds to it
function WW.RememberSub(sub)
	if type(sub) ~= "string" then return end
	sub = Trim(sub)
	if sub == "" or #sub > 80 then return end
	local d = WW.DB()
	if type(d.seenSubs) ~= "table" then d.seenSubs = {} end
	local k = NameKey(sub)
	if k and d.seenSubs[k] == nil then d.seenSubs[k] = sub end
	if k and areaCache and areaCache[k] == nil then areaCache[k] = sub end
end

-- record the subzone the player stands in (GetSubZoneText), through the addon's own position read
if type(WW.Where) == "function" and not WW.whereImportHooked then
	WW.whereImportHooked = true
	local origWhere = WW.Where
	function WW.Where(...)
		local w = origWhere(...)
		if type(w) == "table" then pcall(WW.RememberSub, w.sub) end
		return w
	end
end

WW.AREA_SCAN_MAX = 20000
-- (declared above)
-- [lower-case name] = name as the game writes it
function WW.AreaNames(rebuild)
	if areaCache and not rebuild then return areaCache end
	local idx, fromClient = {}, 0
	local function Add(n)
		if type(n) ~= "string" or WW.Secret and WW.Secret(n) then return false end
		local k = NameKey(n)
		if not k then return false end
		if idx[k] == nil then idx[k] = Trim(n) end
		return true
	end
	local CM = _G.C_Map
	if type(CM) == "table" and type(CM.GetAreaInfo) == "function" then
		for id = 1, WW.AREA_SCAN_MAX do
			local ok, name = pcall(CM.GetAreaInfo, id)
			if ok and Add(name) then fromClient = fromClient + 1 end
		end
	end
	local d = WW.DB()
	if type(d.seenSubs) == "table" then for _, n in pairs(d.seenSubs) do Add(n) end end
	for _, e in ipairs(d.log or {}) do Add(e.sub) end
	if WW.Share and WW.Share.List then
		local ok, list = pcall(WW.Share.List)
		if ok and type(list) == "table" then for _, s in ipairs(list) do Add(s.sub) end end
	end
	-- an empty client scan is not cached, so it is tried again later
	if fromClient > 0 then areaCache = idx end
	WW.areaNamesFromClient = fromClient
	return idx
end

-- one line -> { sub, x, y } or nil, reason
function WW.ParsePlaceLine(line)
	if type(line) ~= "string" then return nil, "empty" end
	line = Trim(line)
	if line == "" then return nil, "empty" end
	if line:match("^%-%-") or line:match("^#") then return nil, "empty" end
	local name, xs, ys = line:match("^(.-)%s+(%-?%d+%.?%d*)%s*,%s*(%-?%d+%.?%d*)%s*$")
	if not name then name, xs, ys = line:match("^(.-)%s+(%-?%d+%.?%d*)%s+(%-?%d+%.?%d*)%s*$") end
	if name then
		name = Trim(name)
		local x, y = tonumber(xs), tonumber(ys)
		if name == "" or not x or not y or xs:match("^%-?%.") or ys:match("^%-?%.") then return nil, "junk" end
		if x < 0 or x > 100 or y < 0 or y > 100 then return nil, "range" end
		return { sub = name, x = x, y = y }
	end
	-- no coordinate pair: a name only. A trailing number or comma means a broken coordinate, not a name.
	if line:match("[%d,%.]%s*$") and line:match("%d") then return nil, "junk" end
	if not line:match("%a") then return nil, "junk" end
	if line:match(",") or line:match("%d+%s+%d") then return nil, "junk" end
	return { sub = line }
end

-- 0.1.48: rows from a full Wisp Watch export ("Copy as text" / /ww export), pasted by another player.
-- Every version has written the finds as:  time | character | zone | subzone | map id | x, y | seen on | spell id | spot
-- From 0.1.12 "Copy as text" also ends with the bundled known places:  zone | place | reported by
-- From 0.1.25 a find seen more than once adds a tenth column:  found Nx, last <time>
-- Columns are found from the export's own header line ("-- time | character | ...") when it is there, otherwise the layout
-- is recognised from the row itself. The character name and the times are never read into a place and never shown.
local FINDS_HEADER = { time = "time", character = "character", zone = "zone", subzone = "subzone", ["map id"] = "map", ["x, y"] = "xy", xy = "xy" }
local KNOWN_HEADER = { zone = "zone", place = "place", ["reported by"] = "by" }

local function SplitCols(line)
	local cols = {}
	for c in (line .. "|"):gmatch("(.-)|") do cols[#cols + 1] = Trim(c) end
	return cols
end

local function HeaderKind(line)
	local body = Trim((line:gsub("^%s*%-%-+%s*", "")))
	if not body:find("|", 1, true) then return nil end
	local cols = SplitCols(body)
	local map, known = {}, {}
	for i, c in ipairs(cols) do
		local k = c:lower():gsub("%s+", " ")
		if FINDS_HEADER[k] and not map[FINDS_HEADER[k]] then map[FINDS_HEADER[k]] = i end
		if KNOWN_HEADER[k] and not known[KNOWN_HEADER[k]] then known[KNOWN_HEADER[k]] = i end
	end
	if map.time and map.subzone and map.xy then map.kind = "finds"; map.n = #cols; return map end
	if known.zone and known.place and known.by then known.kind = "known"; known.n = #cols; return known end
	return false -- a "--" line with pipes that is not an export header
end

local function IsStamp(s) return type(s) == "string" and (s:match("^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d") ~= nil or s == "?") end

-- coords column -> x, y or nil (no position), or nil, reason
local function ParseXY(s)
	s = Trim(s)
	if s == "" or s == "-" or s:lower() == "no map point" then return nil, nil, nil end
	local xs, ys = s:match("^(%-?%d+%.?%d*)%s*,%s*(%-?%d+%.?%d*)$")
	if not xs then xs, ys = s:match("^(%-?%d+%.?%d*)%s+(%-?%d+%.?%d*)$") end
	if not xs or xs:match("^%-?%.") or ys:match("^%-?%.") then return nil, nil, "junk" end
	local x, y = tonumber(xs), tonumber(ys)
	if not x or not y then return nil, nil, "junk" end
	if x < 0 or x > 100 or y < 0 or y > 100 then return nil, nil, "range" end
	return x, y, nil
end

local function ShownSub(sub)
	sub = Trim(sub)
	if sub == "" or sub == "-" or sub == "?" then return "export row" end
	return sub
end

-- an export row -> place { sub, x, y, zone, map } or nil, reason, shown text (never the character or the time)
-- ctx holds the header maps seen so far in this import: ctx.finds, ctx.known
local function ParseExportRow(line, ctx)
	local cols = SplitCols(line)
	local lay
	local f = ctx.finds
	if f and #cols >= 6 and IsStamp(cols[f.time]) and cols[f.subzone] then lay = f end
	if not lay and IsStamp(cols[1]) and #cols >= 6 then
		lay = { time = 1, character = 2, zone = 3, subzone = 4, map = 5, xy = 6, kind = "finds" }
	end
	if lay then
		local sub = Trim(cols[lay.subzone] or "")
		local shown = ShownSub(sub)
		if sub == "" or sub == "-" or sub == "?" then return nil, "nosub", shown end
		local x, y, why = ParseXY(cols[lay.xy] or "")
		if why then return nil, why, shown end
		local zone = lay.zone and Trim(cols[lay.zone] or "") or ""
		if zone == "" or zone == "?" or zone == "-" then zone = nil end
		local map = lay.map and tonumber(cols[lay.map] or "") or nil
		return { sub = sub, x = x, y = y, zone = zone, map = map, export = true }, nil, shown
	end
	local k = ctx.known
	if (k and #cols == k.n) or (not k and #cols == 3) then
		k = k or { zone = 1, place = 2, by = 3 }
		local sub = Trim(cols[k.place] or "")
		local zone = Trim(cols[k.zone] or "")
		if sub == "" then return nil, "junk", "export row" end
		if zone == "" or zone == "?" then zone = nil end
		return { sub = sub, zone = zone, export = true }, nil, ShownSub(sub)
	end
	return nil, "junk", "export row"
end

-- every place the addon already has, for the duplicate check: { sub, x, y, map, zone }
function WW.ExistingPlaces()
	local out = {}
	local d = WW.DB()
	for _, e in ipairs(d.log or {}) do
		if not e.test and e.sub then out[#out + 1] = { sub = e.sub, x = e.x, y = e.y, map = e.map, zone = e.zone } end
	end
	if WW.Share and WW.Share.List then
		local ok, list = pcall(WW.Share.List)
		if ok and type(list) == "table" then
			for _, s in ipairs(list) do if s.sub then out[#out + 1] = { sub = s.sub, x = s.x, y = s.y, map = s.map } end end
		end
	end
	for _, g in ipairs(WW.Known or {}) do
		for _, p in ipairs(g.places or {}) do
			out[#out + 1] = { sub = p.n, x = p.x, y = p.y, zone = g.zone }
			for _, a in ipairs(p.alt or {}) do out[#out + 1] = { sub = a, x = p.x, y = p.y, zone = g.zone } end
		end
	end
	for _, p in ipairs(WW.Imported()) do
		if p.sub then out[#out + 1] = { sub = p.sub, x = p.x, y = p.y, map = p.map, zone = p.zone } end
	end
	return out
end

-- 0.1.49: a place is a duplicate when the same zone + subzone is already listed, whatever the distance (was: same subzone
-- within WW.IMPORT_NEAR map units). A place without a zone matches on the subzone alone.
local function IsDup(p, existing)
	for _, o in ipairs(existing) do
		if WW.SamePlace(p, o) then return true end
	end
	return false
end

-- the zone and map of a subzone, when one of your finds, a shared spot or a known place already puts it on a map
local function Locate(sub, existing)
	local k = NameKey(sub)
	for _, o in ipairs(existing) do
		if NameKey(o.sub) == k and (o.map or o.zone) then
			local map = o.map or (o.zone and WW.MapForZone and WW.MapForZone(o.zone)) or nil
			return o.zone, map
		end
	end
	return nil, nil
end

-- text -> added, skipped, skippedLines { { line, why } }
-- 0.1.48: plain place lines as before, and rows of a full Wisp Watch export (detected automatically, no toggle). Mixed input works.
function WW.ImportPlaces(text)
	local added, skipped, skippedLines = 0, 0, {}
	local names = WW.AreaNames()
	local existing = WW.ExistingPlaces()
	local imported = WW.Imported()
	local ctx = {} -- export headers seen so far
	for raw in (tostring(text or "") .. "\n"):gmatch("([^\r\n]*)\r?\n") do
		local line = Trim(raw)
		local p, why, shown
		if line:match("^%-%-") then
			local h = HeaderKind(line)
			if h then ctx[h.kind] = h end
			why = "empty"
		elseif line:find("|", 1, true) then
			p, why, shown = ParseExportRow(line, ctx)
		else
			p, why = WW.ParsePlaceLine(raw)
		end
		if not p then
			if why ~= "empty" then
				skipped = skipped + 1
				local reason = "not a place line"
				if why == "range" then reason = "coordinates outside 0 to 100" elseif why == "nosub" then reason = "no subzone" end
				skippedLines[#skippedLines + 1] = { line = shown or line, why = reason }
			end
		else
			local k = NameKey(p.sub)
			local known = k and names[k]
			if not known then
				skipped = skipped + 1
				skippedLines[#skippedLines + 1] = { line = shown or line, why = "unknown subzone" }
			elseif IsDup(p, existing) then
				skipped = skipped + 1
				skippedLines[#skippedLines + 1] = { line = shown or line, why = "already listed" }
			else
				local zone, map = Locate(known, existing)
				if p.export then
					-- 0.1.48: the export's own map id, else the map of its zone, else what the addon already knows
					local xmap = p.map
					if not xmap and p.zone and WW.MapForZone then local okm, m = pcall(WW.MapForZone, p.zone); if okm then xmap = m end end
					if xmap or p.zone then map = xmap or map; zone = p.zone or zone end
				end
				local e = { sub = known, x = p.x, y = p.y, zone = zone, map = map, source = "import", t = WW.Epoch() }
				imported[#imported + 1] = e
				existing[#existing + 1] = { sub = known, x = p.x, y = p.y, zone = zone, map = map }
				added = added + 1
			end
		end
	end
	return added, skipped, skippedLines
end

function WW.ImportSummary(added, skipped, skippedLines)
	local LABEL, VALUE, RESET = WW.LABEL, WW.VALUE, WW.RESET
	WW.Print("%s", LABEL .. "Import:|r " .. VALUE .. "Added " .. added .. ", skipped " .. skipped .. RESET)
	local n = #skippedLines
	for i = 1, math.min(n, WW.IMPORT_SKIP_LINES) do
		local s = skippedLines[i]
		local shown = s.line
		if #shown > 50 then shown = shown:sub(1, 47) .. "..." end
		WW.Print("%s", LABEL .. "Skipped:|r " .. VALUE .. WW.Esc(shown) .. RESET .. LABEL .. " (" .. s.why .. ")|r")
	end
	if n > WW.IMPORT_SKIP_LINES then WW.Print("%s", LABEL .. "and " .. (n - WW.IMPORT_SKIP_LINES) .. " more skipped lines.|r") end
end

-- 0.1.49: the imported places that count and show: the first entry per zone + subzone, without entries whose zone + subzone is
-- already a known place, one of your own finds or a shared spot. Read-only: the stored list TrailnotesWispWatchDB.imported is never
-- changed here, so places imported by 0.1.48 as duplicates (further away, same subzone) simply stop counting and showing.
function WW.ImportedShown()
	local base = {}
	local d = WW.DB()
	for _, e in ipairs(d.log or {}) do
		if not e.test and e.sub then base[#base + 1] = { sub = e.sub, zone = e.zone, map = e.map } end
	end
	if WW.Share and WW.Share.List then
		local ok, list = pcall(WW.Share.List)
		if ok and type(list) == "table" then
			for _, sp in ipairs(list) do if sp.sub then base[#base + 1] = { sub = sp.sub, map = sp.map } end end
		end
	end
	for _, g in ipairs(WW.Known or {}) do
		for _, p in ipairs(g.places or {}) do
			base[#base + 1] = { sub = p.n, zone = g.zone }
			for _, a in ipairs(p.alt or {}) do base[#base + 1] = { sub = a, zone = g.zone } end
		end
	end
	local out, kept = {}, {}
	for _, p in ipairs(WW.Imported()) do
		if p.sub and WW.PlaceKey(p.sub) and not IsDup(p, base) and not IsDup(p, kept) then
			out[#out + 1] = p
			kept[#kept + 1] = p
		end
	end
	return out
end
function WW.ImportedCount() return #WW.ImportedShown() end

function WW.RemoveImported()
	local d = WW.DB()
	local n = type(d.imported) == "table" and #d.imported or 0
	d.imported = {}
	return n
end

-- the export: every place, one per line "<subzone> <x, y>" (one decimal), or the subzone alone when there is no position.
-- Known places, your own finds, shared spots and imported places; repeats are left out. Places with a position come first,
-- so a name-only entry never hides the position of the same subzone.
function WW.PlacesExportText()
	local out, seen, all = {}, {}, {}
	local function Collect(sub, x, y, zone, map) -- 0.1.49: zone and map, for the zone + subzone duplicate check
		if type(sub) ~= "string" or Trim(sub) == "" then return end
		local hasXY = type(x) == "number" and type(y) == "number"
		all[#all + 1] = { sub = Trim(sub), x = hasXY and x or nil, y = hasXY and y or nil, zone = zone, map = map }
	end
	for _, g in ipairs(WW.Known or {}) do for _, p in ipairs(g.places or {}) do Collect(p.n, p.x, p.y, g.zone) end end
	local log = WW.DB().log or {}
	for i = #log, 1, -1 do local e = log[i]; if not e.test then Collect(e.sub, e.x, e.y, e.zone, e.map) end end
	if WW.Share and WW.Share.List then
		local ok, list = pcall(WW.Share.List)
		if ok and type(list) == "table" then for _, sp in ipairs(list) do Collect(sp.sub, sp.x, sp.y, nil, sp.map) end end
	end
	for _, p in ipairs(WW.Imported()) do Collect(p.sub, p.x, p.y, p.zone, p.map) end
	for _, pass in ipairs({ true, false }) do
		for _, p in ipairs(all) do
			if ((p.x ~= nil) == pass) and not IsDup(p, seen) then
				seen[#seen + 1] = p
				out[#out + 1] = p.x and string.format("%s %.1f, %.1f", p.sub, p.x, p.y) or p.sub
			end
		end
	end
	return table.concat(out, "\n")
end
