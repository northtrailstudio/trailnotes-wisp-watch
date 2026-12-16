-- Trailnotes Wisp Watch: the "Places" view data (called "Ruins" before 0.1.3; the file, WW.Ruins and the saved view key "ruins" keep the old name). Spots grouped by zone, then by subzone name: one line per subzone with how often
-- the wisp reacted there for you (a trigger count) and whether it is confirmed (you triggered it yourself) or only shared by
-- other players. The same subzone is the same spot: the first coordinates are kept and the rest is a count.
local ADDON, WW = ...

function WW.MapName(map)
	local CM = _G.C_Map
	if type(CM) == "table" and type(CM.GetMapInfo) == "function" then
		local ok, info = pcall(CM.GetMapInfo, map)
		if ok and type(info) == "table" and WW.Str(info.name) then return info.name end
	end
	return "map " .. tostring(map)
end

-- -> { { map, zone, subs = { { sub, x, y, mine, first, last, reporters, status, spell } } } }
--   mine = your own triggers there, reporters = other players who shared it, status = "confirmed" | "shared"
function WW.Ruins()
	local groups, byMap, order = {}, {}, {}
	local d = WW.DB()
	local function Zone(map, name)
		local z = byMap[map]
		if not z then z = { map = map, zone = WW.MapName(map), subs = {} }; byMap[map] = z; order[#order + 1] = z end
		if (z.zone:match("^map %d+$")) and name then z.zone = name end
		return z
	end
	for i = #d.log, 1, -1 do -- oldest first: the first coordinates stay
		local e = d.log[i]
		if not e.test and e.map then
			local z = Zone(e.map, e.zone)
			local g
			for _, o in ipairs(z.subs) do if WW.SameSpot(o, e) then g = o; break end end
			if not g then
				g = { sub = e.sub, x = e.x, y = e.y, map = e.map, mine = 0, first = e.t, reporters = 0, spell = e.spell }
				z.subs[#z.subs + 1] = g
			end
			g.mine = g.mine + (tonumber(e.n) or 1) -- 0.1.25: a row stands for n finds
			g.last = math.max(tonumber(e.last) or 0, tonumber(e.t) or 0)
			if not g.sub and e.sub then g.sub = e.sub end
		end
	end
	if WW.Share then
		for _, s in ipairs(WW.Share.List()) do
			if s.map then
				local z = Zone(s.map)
				local g
				for _, o in ipairs(z.subs) do if WW.SameSpot(o, s) then g = o; break end end
				if not g then
					g = { sub = s.sub, x = s.x, y = s.y, map = s.map, mine = 0, first = s.first, reporters = 0, spell = s.spell }
					z.subs[#z.subs + 1] = g
				end
				g.reporters = math.max(g.reporters, WW.Share.ReporterCount(s))
				-- 0.1.17: the reporters' names, for display: [name] = earliest time that reporter reported it
				g.by = g.by or {}
				for name, t in pairs(s.by or {}) do
					t = tonumber(t) or 0
					if g.by[name] == nil or t < g.by[name] then g.by[name] = t end
				end
				g.last = math.max(g.last or 0, s.last or 0)
				if not g.sub and s.sub then g.sub = s.sub end
			end
		end
	end
	for _, z in ipairs(order) do
		for _, g in ipairs(z.subs) do g.status = (g.mine > 0) and "confirmed" or "shared" end
		table.sort(z.subs, function(a, b)
			if (a.sub == nil) ~= (b.sub == nil) then return a.sub ~= nil end
			if a.sub and b.sub then return a.sub:lower() < b.sub:lower() end
			return (a.x or 0) < (b.x or 0)
		end)
	end
	table.sort(order, function(a, b) return a.zone:lower() < b.zone:lower() end)
	return order
end

-- zone name -> world map id (zone-type maps by name, from the game's own list; built once, on the first use) ---------------------
local ZONE_SCAN_MAX = 2600
function WW.ZoneMapIndex()
	if WW.zoneMaps then return WW.zoneMaps end
	local idx = {}
	local CM = _G.C_Map
	if type(CM) == "table" and type(CM.GetMapInfo) == "function" then
		for id = 1, ZONE_SCAN_MAX do
			local ok, info = pcall(CM.GetMapInfo, id)
			if ok and type(info) == "table" then
				local name, mt = WW.Str(info.name), WW.Num(info.mapType)
				if name and mt == 3 then
					local k = WW.SubKey(name)
					if k and not idx[k] then idx[k] = id end
				end
			end
		end
	end
	WW.zoneMaps = idx
	return idx
end
-- names: one zone name or a list of names -> the first map id that matches, or nil
function WW.MapForZone(names)
	if type(names) == "string" then names = { names } end
	if type(names) ~= "table" then return nil end
	local idx = WW.ZoneMapIndex()
	for _, n in ipairs(names) do
		local k = WW.SubKey(n)
		if k and idx[k] then return idx[k] end
	end
	return nil
end
-- the map a known-place group is shown on: its own map names ("maps"), else its zone name; nil for groups that have no map (borders, raids)
function WW.KnownGroupMap(group)
	local names = group.maps or { group.zone }
	if #names == 0 then return nil end
	return WW.MapForZone(names)
end
