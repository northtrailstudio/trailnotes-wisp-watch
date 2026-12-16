-- Trailnotes Wisp Watch: the watch. Ported from Trailnotes Tourguide 0.9.45's wisp watch, without any other addon.
-- The Shen'dorei Wisp (the companion pet) sometimes gains a buff called "Ancient Wisdom" in certain places.
-- This alerts when that happens and logs where: zone, subzone, map position and time, per character, in this addon's own
-- saved variables.
--   How it sees the buff: a companion is usually not the "pet" unit, so the wisp's auras are read while it is your target, mouseover,
--   focus or on a nameplate (and "pet"). Your own auras are read too (the buff may show on you). Spell 1315056 matches even when
--   the name is unreadable; the name is matched without caring about capitals, spaces or punctuation, and a close spelling counts.
--   Any OTHER spell id read for the buff is recorded and printed once.
--   Forever: no combat log. Aura names, spell ids and GUIDs can be secret values: each is checked before use and an unreadable
--   value counts as "unknown". Scanning waits while you are in combat. No secure frame is touched.
--   Position: the player's own map position (a wisp has no position of its own; it follows within a few yards).
--   Bundled data (0.1.2): ONLY KnownPlaces.lua, the places collected in game through Wisp Watch (name, and a map position where a report gave one).
--   Your own finds and the spots other players share are NEVER bundled: your list starts empty and holds only what you find and what
--   other players share. The known places are read-only, kept apart from both, and never shared, counted or logged as finds.
local ADDON, WW = ...
local Num, Str, Secret = WW.Num, WW.Str, WW.Secret
local LABEL, VALUE, RESET = WW.LABEL, WW.VALUE, WW.RESET

-- names -------------------------------------------------------------------------------------------------------------------
-- lower case letters only: "Shen'dorei Wisp", "Shendorei  wisp", "SHEN’DOREI WISP" all become "shendoreiwisp"
function WW.Norm(s)
	if type(s) ~= "string" then return "" end
	return (s:lower():gsub("[^a-z]", ""))
end
local function Lev(a, b) -- edit distance, small strings only
	local la, lb = #a, #b
	if la == 0 then return lb end
	if lb == 0 then return la end
	local prev, cur = {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		cur[0] = i
		for j = 1, lb do
			local cost = (a:byte(i) == b:byte(j)) and 0 or 1
			local v = prev[j] + 1
			if cur[j - 1] + 1 < v then v = cur[j - 1] + 1 end
			if prev[j - 1] + cost < v then v = prev[j - 1] + cost end
			cur[j] = v
		end
		prev, cur = cur, prev
	end
	return prev[lb]
end
WW.Lev = Lev
function WW.NameIsWisp(name)
	local n = WW.Norm(name)
	if n == "" then return false end
	if n:find("shendorei", 1, true) and n:find("wisp", 1, true) then return true end
	return Lev(n, "shendoreiwisp") <= 2
end
function WW.BuffMatches(name)
	local n = WW.Norm(name)
	if n == "" then return false end
	if n:find("ancientwisdom", 1, true) then return true end
	if n:find("ancient", 1, true) and n:find("wisdom", 1, true) then return true end
	if #n >= 10 and #n <= 18 and Lev(n, "ancientwisdom") <= 2 then return true end
	return false
end
function WW.KnownSpell(id)
	id = Num(id)
	if id == nil then return false end
	if id == WW.KNOWN_SPELL then return true end
	return WW.DB().spells[id] ~= nil
end
function WW.SeedSpell()
	local d = WW.DB()
	if d.spells[WW.KNOWN_SPELL] == nil then d.spells[WW.KNOWN_SPELL] = { name = WW.BUFF_NAME, seeded = true } end
end
function WW.OtherSpells()
	local out = {}
	for id, sp in pairs(WW.DB().spells) do
		if id ~= WW.KNOWN_SPELL and type(sp) == "table" then out[#out + 1] = { id = id, name = sp.name, first = sp.first or 0 } end
	end
	table.sort(out, function(a, b) return a.first < b.first end)
	return out
end

-- 0.1.5: Wisp Watch always does everything (detection, alert, log, pins, sharing). When both addons are installed it is Tourguide's
-- own wisp watch that stays silent: that check lives on Tourguide's side, so nothing here depends on it.

-- which units are looked at -----------------------------------------------------------------------------------------------
function WW.Watched(unit)
	if type(unit) ~= "string" then return false end
	if unit == "target" or unit == "mouseover" or unit == "focus" or unit == "pet" then return true end
	if unit == "player" then return WW.Opt("self") end
	if unit == WW.guidUnit then return true end -- 0.1.5: the unit token the game gives the summoned companion, when it has one
	return unit:sub(1, 9) == "nameplate" or unit:sub(1, 4) == "soft" -- 0.1.5: softfriend / softinteract / softenemy too
end

local function Flag(f, ...) -- true / false, or "unreadable" (error or secret). nil counts as false.
	if type(f) ~= "function" then return "unreadable" end
	local ok, v = pcall(f, ...)
	if not ok or Secret(v) then return "unreadable" end
	return v and true or false
end
local function SafeStr(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, ...)
	if not ok then return nil end
	return Str(v)
end
local function GuidOf(unit)
	if type(_G.UnitGUID) ~= "function" then return nil end
	local ok, v = pcall(_G.UnitGUID, unit)
	if not ok or Secret(v) or type(v) ~= "string" then return nil end
	return v
end

-- Is this unit the player's own Shen'dorei Wisp? nil (not a wisp / someone else's), "yes" (owner confirmed) or "unknown" (a wisp
-- whose owner could not be read: logged as "owner not confirmed").
function WW.WispStatus(unit)
	WW.statusWhy, WW.statusWisp = nil, false -- 0.1.43: why a unit was not taken for the player's wisp (read by ScanUnit)
	if Flag(_G.UnitExists, unit) ~= true then return nil end
	if Flag(_G.UnitIsPlayer, unit) == true then return nil end
	local name = SafeStr(_G.UnitName, unit)
	if not name then WW.statusWhy = "its name could not be read (hidden by the game?)"; return nil end
	if not WW.NameIsWisp(name) then return nil end
	WW.statusWisp = true
	if unit == "pet" then return "yes" end
	if Flag(_G.UnitIsUnit, unit, "pet") == true then return "yes" end
	if Flag(_G.UnitIsOwnerOrControllerOfUnit, "player", unit) == true then return "yes" end
	local me = GuidOf("player")
	if type(_G.UnitCreatorGUID) == "function" then
		local okc, theirs = pcall(_G.UnitCreatorGUID, unit)
		if okc and not Secret(theirs) and type(theirs) == "string" and me then
			if theirs == me then return "yes" else WW.statusWhy = "its creator is another player, so it is not your wisp"; return nil end
		end
	end
	local cj = _G.C_PetJournal
	if type(cj) == "table" and type(cj.GetSummonedPetGUID) == "function" then
		local ok, sg = pcall(cj.GetSummonedPetGUID)
		local ug = GuidOf(unit)
		if ok and not Secret(sg) and type(sg) == "string" and ug then
			if sg == ug then return "yes" else WW.statusWhy = "the summoned companion id does not match this unit"; return nil end
		end
	end
	return "unknown"
end

-- auras ---------------------------------------------------------------------------------------------------------------------
-- list of { name, spellId, duration, expires } and the number of auras whose name could not be read
function WW.ReadAuras(unit)
	local out, unreadable = {}, 0
	local CU = _G.C_UnitAuras
	if type(CU) == "table" and type(CU.GetAuraDataByIndex) == "function" then
		for i = 1, WW.MAX_AURAS do
			local ok, a = pcall(CU.GetAuraDataByIndex, unit, i, "HELPFUL")
			if not ok then unreadable = unreadable + 1; break end
			if type(a) ~= "table" then break end
			local name = Str(a.name)
			if not name then unreadable = unreadable + 1 end
			out[#out + 1] = { name = name, spellId = Num(a.spellId), duration = Num(a.duration), expires = Num(a.expirationTime) }
		end
		return out, unreadable
	end
	local fn = _G.UnitAura
	local buff = false
	if type(fn) ~= "function" then fn = _G.UnitBuff; buff = true end
	if type(fn) ~= "function" then return out, 1 end
	for i = 1, WW.MAX_AURAS do
		local r
		if buff then r = { pcall(fn, unit, i) } else r = { pcall(fn, unit, i, "HELPFUL") } end
		if not r[1] then unreadable = unreadable + 1; break end
		if r[2] == nil then break end
		local name = Str(r[2])
		if not name then unreadable = unreadable + 1 end
		out[#out + 1] = { name = name, spellId = Num(r[11]), duration = Num(r[6]), expires = Num(r[7]) }
	end
	return out, unreadable
end
-- 0.1.35: spell 1315067 is also called "Ancient Wisdom" but is a different buff (the one the Wisdom log registers). When its
-- spell id is readable, the old watch ignores it, so it never becomes a wisp find, a spell record or an "Another spell id" note.
-- When the id is unreadable, the name match works as before.
WW.WISDOM_SPELL = WW.WISDOM_SPELL or 1315067
function WW.IsWisdomAura(a) return a ~= nil and a.spellId ~= nil and a.spellId == WW.WISDOM_SPELL end
function WW.MatchAura(list)
	for _, a in ipairs(list) do
		if not WW.IsWisdomAura(a) then
			if a.name and WW.BuffMatches(a.name) then return a end
			if a.spellId and WW.KnownSpell(a.spellId) then return a end
		end
	end
	return nil
end

-- where ------------------------------------------------------------------------------------------------------------------------
function WW.Where()
	local w = { sub = WW.CleanSub(SafeStr(_G.GetSubZoneText)) }
	local CM = _G.C_Map
	local mapName
	if type(CM) == "table" and type(CM.GetBestMapForUnit) == "function" then
		local ok, map = pcall(CM.GetBestMapForUnit, "player")
		map = ok and Num(map) or nil
		if map then
			if type(CM.GetMapInfo) == "function" then
				local oki, info = pcall(CM.GetMapInfo, map)
				if oki and type(info) == "table" then mapName = Str(info.name) end
			end
			if type(CM.GetPlayerMapPosition) == "function" then
				local ok2, pos = pcall(CM.GetPlayerMapPosition, map, "player")
				if ok2 and type(pos) == "table" and type(pos.GetXY) == "function" then
					local ok3, x, y = pcall(pos.GetXY, pos)
					x, y = ok3 and Num(x) or nil, ok3 and Num(y) or nil
					if x and y and not (x == 0 and y == 0) then
						w.map = map
						w.x, w.y = math.floor(x * 10000 + 0.5) / 100, math.floor(y * 10000 + 0.5) / 100
					end
				end
			end
		end
	end
	-- the zone: the name of the map the player is on, then GetRealZoneText, then GetZoneText
	w.zone = mapName
	if not w.zone or w.zone == "" then w.zone = SafeStr(_G.GetRealZoneText) end
	if not w.zone or w.zone == "" then w.zone = SafeStr(_G.GetZoneText) end
	if w.zone == "" then w.zone = nil end
	return w
end

-- 0.1.40: right after login the best map can still be the continent (Kalimdor) and the zone and subzone texts can be empty, so a
-- find logged then got "Kalimdor (40.7, 66.4)" with no subzone and was tagged NEW. A place is only usable when the map is a zone
-- (or finer) and the zone name is known. Subzone names are legitimately empty in some places, so an empty subzone alone is not a
-- reason to wait: the zone map and the zone coordinates are what the matching needs.
function WW.MapType(map)
	local CM = _G.C_Map
	if not map or type(CM) ~= "table" or type(CM.GetMapInfo) ~= "function" then return nil end
	local ok, info = pcall(CM.GetMapInfo, map)
	if not ok or type(info) ~= "table" then return nil end
	return Num(info.mapType)
end
function WW.MapIsZone(map)
	local t = WW.MapType(map)
	if t == nil then return true end -- map type unknown on this client: judge by the zone name
	return t >= 3 -- Enum.UIMapType: 0 cosmic, 1 world, 2 continent, 3 zone, 4 dungeon, 5 micro
end
WW.LOGIN_WINDOW = 12 -- seconds after login / reload / entering the world in which an empty subzone means "not ready yet"
WW.DEFER_MAX = 10    -- seconds a find waits for the real zone before it is decided
function WW.InLoginWindow(now)
	now = now or WW.Now()
	return WW.worldAt ~= nil and (now - WW.worldAt) <= WW.LOGIN_WINDOW
end
-- -> true when the place can be logged now
function WW.PlaceReady(w, now)
	if type(w) ~= "table" then return false end
	if w.map and not WW.MapIsZone(w.map) then return false end
	if w.map and (not w.zone or w.zone == "") then return false end
	-- 0.1.43: right after login the map position can still be missing. Wait for it (the same short wait as for the zone) and log
	-- without a position only when it never came (WW.CheckDeferred). Outside the login window a missing position never stops a find.
	if not w.map and WW.InLoginWindow(now) then return false end
	return true
end

-- 0.1.37: where the player was, sampled every WW.TRAIL_STEP seconds (session only, never saved). A find can be noticed after
-- the buff started: the wisp is only read while it is your target, focus, mouseover or on a nameplate, and a sweep runs every
-- 1.5 s. If the player moved on meanwhile, the position read at logging time is not where the buff started. The aura's own
-- start time (expirationTime - duration) tells when it began, and the sample nearest that time gives the place.
WW.TRAIL_STEP = 0.25
WW.TRAIL_KEEP = 30      -- seconds of trail kept
WW.TRAIL_SLACK = 1.0    -- a sample must be within this many seconds of the aura start
WW.trail = {}
function WW.TrailSample(now)
	now = now or WW.Now()
	local ok, w = pcall(WW.Where)
	if not ok or type(w) ~= "table" then return end
	if w.map and not WW.MapIsZone(w.map) then return end -- 0.1.40: a continent/world sample is no place
	local tr = WW.trail
	tr[#tr + 1] = { at = now, map = w.map, x = w.x, y = w.y, sub = w.sub, zone = w.zone }
	while tr[1] and now - tr[1].at > WW.TRAIL_KEEP do table.remove(tr, 1) end
end
-- the aura's start on the GetTime clock, or nil when its times cannot be read
function WW.AuraStart(hit)
	if type(hit) ~= "table" then return nil end
	local ex, du = Num(hit.expires), Num(hit.duration)
	if ex and ex > 0 and (not du or du <= 0) then du = WW.BUFF_SECS end -- 0.1.38: end time readable, duration hidden: the buff lasts 10 s
	if not ex or not du or ex <= 0 or du <= 0 then return nil end
	return ex - du
end
-- -> where table for the aura start, how = "start" | "now" | "unsure", age in seconds
function WW.WhereAtStart(hit, now)
	now = now or WW.Now()
	local start = WW.AuraStart(hit)
	if not start then return nil, nil, nil end -- aura times unreadable: the old behaviour, the position read now
	local age = now - start
	if age < 1.0 then return nil, "now", age end
	local best, bd
	for _, s in ipairs(WW.trail) do
	  if not s.map or WW.MapIsZone(s.map) then
		local d = math.abs(s.at - start)
		if not bd or d < bd then best, bd = s, d end
	  end
	end
	if best and bd <= WW.TRAIL_SLACK and best.map then
		return { map = best.map, x = best.x, y = best.y, sub = best.sub, zone = best.zone }, "start", age
	end
	return nil, "unsure", age
end

-- classify: "new" = no earlier own find of yours on this map within NEAR; "seen" otherwise ---------------------------------------
local Dist = WW.Dist
-- how many earlier own finds are the same spot (same map and subzone name; without a name: within NEAR)
function WW.SeenBefore(e)
	if not (e and e.map) then return 0 end
	local n = 0
	for _, o in ipairs(WW.DB().log) do
		if o ~= e and not o.test and WW.SameSpot(o, e) then n = n + (tonumber(o.n) or 1) end -- 0.1.25: a row stands for n finds
	end
	return n
end
-- 0.1.25: one row per spot. A repeat find of a spot that is already in the list is folded into that row: it keeps the first-found
-- time, position and tag, and gets a count (n, the number of finds) and the time of the latest one (last).
function WW.FindSpotEntry(e)
	if not (e and e.map) then return nil end
	for _, o in ipairs(WW.DB().log) do
		if o ~= e and not o.test and WW.SameSpot(o, e) then return o end
	end
	return nil
end
function WW.FoldFind(o, e)
	o.n = (tonumber(o.n) or 1) + (tonumber(e.n) or 1)
	local lt = tonumber(e.last) or tonumber(e.t) or 0
	if lt > (tonumber(o.last) or tonumber(o.t) or 0) then o.last = lt end
	if not o.sub and e.sub then o.sub = e.sub end
	if not o.spell and e.spell then o.spell = e.spell end
	if not o.note and e.note then o.note = e.note end -- 0.1.38
end
-- 0.1.38: a short private note on a find. Empty clears it. Never shared, never sent, never part of an export.
WW.NOTE_MAX = 120
function WW.SetNote(e, text)
	if type(e) ~= "table" then return nil end
	text = type(text) == "string" and text or ""
	text = text:gsub("[%c]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	if #text > WW.NOTE_MAX then text = text:sub(1, WW.NOTE_MAX) end
	if text == "" then e.note = nil else e.note = text end
	return e.note
end
-- Merge the rows of one spot that are already in the saved list (run once when the addon starts). The oldest row of a spot stays;
-- the count adds up; the latest time is kept. Only the running game writes the saved data; this just changes the loaded table.
function WW.MergeLog()
	local d = WW.DB()
	local log = d.log
	local keep, merged = {}, 0
	local drop = {}
	for i = #log, 1, -1 do -- oldest first
		local e = log[i]
		if type(e) ~= "table" then drop[i] = true
		elseif not e.test and e.map then
			local o
			for _, k in ipairs(keep) do if WW.SameSpot(k, e) then o = k; break end end
			if o then WW.FoldFind(o, e); drop[i] = true; merged = merged + 1 else keep[#keep + 1] = e end
		end
	end
	if merged > 0 then
		local out = {}
		for i, e in ipairs(log) do if not drop[i] then out[#out + 1] = e end end
		for i = #log, 1, -1 do log[i] = nil end
		for i, e in ipairs(out) do log[i] = e end
	end
	return merged
end
function WW.Tag(e)
	if e.posHow == "unsure" then return "position unsure" end -- 0.1.37
	if e.k == "new" and WW.KnownMatch and WW.KnownMatch(e) then return nil end -- 0.1.33 by position, 0.1.38 by name too: at a known place, not a new spot
	if e.k == "new" then return "NEW spot" elseif e.k == "seen" then return "seen before" end
	return nil
end
local TAG_COLOR = { new = "|cffff9a1a", seen = "|cff99bfff" }
function WW.TagColored(e)
	local t = WW.Tag(e)
	if not t then return nil end
	return (TAG_COLOR[e.k] or VALUE) .. t .. RESET
end

-- text ----------------------------------------------------------------------------------------------------------------------------
function WW.PlaceText(e)
	local t
	if e.zone and e.sub then t = e.zone .. " - " .. e.sub elseif e.zone then t = e.zone elseif e.sub then t = e.sub else t = "unknown place" end
	if e.x and e.y then t = t .. string.format(" (%.1f, %.1f)", e.x, e.y) else t = t .. " (no map point here)" end
	return t
end
function WW.Who(e) return (e.src == "self") and "You" or WW.WISP_NAME end
function WW.PlainLine(e)
	local t = WW.Tag(e)
	return WW.Who(e) .. " gained " .. (e.buff or WW.BUFF_NAME) .. ": " .. WW.PlaceText(e) .. (t and (" - " .. t) or "")
end
function WW.ChatLine(e)
	local t = WW.TagColored(e)
	return LABEL .. WW.Who(e) .. " gained|r " .. VALUE .. (e.buff or WW.BUFF_NAME) .. RESET .. LABEL .. " at|r " .. VALUE .. WW.PlaceText(e) .. RESET
		.. (t and (" " .. t) or "")
		.. (((e.rep or 0) > 0) and (LABEL .. " (you logged this spot " .. e.rep .. ((e.rep == 1) and " time" or " times") .. " before)" .. RESET) or "")
		.. ((e.owner == "unknown") and (LABEL .. " (owner not confirmed)" .. RESET) or "")
end

-- alert -------------------------------------------------------------------------------------------------------------------------
local SOUNDS = { alarm = "ALARM_CLOCK_WARNING_3", raid = "RAID_WARNING", ready = "READY_CHECK" }
local SOUND_FALLBACK = { alarm = 12889, raid = 8959, ready = 8960 }
WW.SOUND_CHOICES = { { key = "alarm", label = "Alarm clock" }, { key = "raid", label = "Raid warning" }, { key = "ready", label = "Ready check" }, { key = "none", label = "No sound" } }
function WW.PlayKey(key, channel)
	if not key or key == "none" or not SOUNDS[key] then return false end
	local id = (_G.SOUNDKIT and _G.SOUNDKIT[SOUNDS[key]]) or SOUND_FALLBACK[key]
	return (pcall(_G.PlaySound, id, channel or "Master")) and true or false
end
function WW.PlaySound() return WW.PlayKey(WW.Opt("sound"), WW.Opt("channel") == "SFX" and "SFX" or "Master") end

function WW.Announce(e, force)
	if WW.Opt("chat") then WW.Print("%s", WW.ChatLine(e)) end
	if WW.Opt("alert") and WW.UI and WW.UI.ShowScreenMessage then WW.UI.ShowScreenMessage(WW.PlainLine(e) .. ((e.owner == "unknown") and " (owner not confirmed)" or "")) end
	WW.PlaySound()
	return true
end

function WW.RecordSpell(hit, where)
	if not (hit and hit.spellId) then return end
	local d = WW.DB()
	local s = d.spells[hit.spellId]
	if not s then
		d.spells[hit.spellId] = { name = hit.name, first = WW.Epoch(), zone = where.zone, sub = where.sub, count = 1 }
		if hit.spellId ~= WW.KNOWN_SPELL then
			WW.Print("%s", LABEL .. "Another spell id was read for the buff:|r " .. VALUE .. tostring(hit.spellId) .. RESET .. LABEL .. " (" .. tostring(hit.name or "name unreadable") .. "). The known id is " .. WW.KNOWN_SPELL .. ".|r")
		end
	else s.count = (s.count or 0) + 1 end
end

-- redraw the window and the pins; a failure here can never undo or block the log
function WW.RefreshViews()
	if WW.UI and WW.UI.Refresh then WW.Guard("window refresh", WW.UI.Refresh) end
	if WW.Pins and WW.Pins.Refresh then WW.Guard("pin refresh", WW.Pins.Refresh, WW.Pins) end
end
-- THE one place a find is saved (0.1.3): the entry goes into the saved log first, then the views are redrawn. Always saved.
function WW.AddLog(e)
	local d = WW.DB()
	local o = WW.FindSpotEntry(e)
	if o then -- 0.1.25: the same spot again: one row, with a count and the latest time
		WW.FoldFind(o, e)
		WW.lastLogged = { at = WW.Epoch(), place = e.sub or e.zone }
		WW.Why("log", "this spot is already in your list (%s): counted as another find (now %d), no new row", tostring(o.sub or o.zone or "?"), tonumber(o.n) or 1)
		WW.RefreshViews()
		return o
	end
	table.insert(d.log, 1, e)
	WW.Why("log", "saved as a new row: %s%s", tostring(e.sub or e.zone or "unknown place"), (e.x and e.y) and string.format(" (%.1f, %.1f)", e.x, e.y) or " (no map position)")
	while #d.log > WW.MAX_LOG do table.remove(d.log) end
	WW.lastLogged = { at = WW.Epoch(), place = e.sub or e.zone }
	WW.RefreshViews()
	return e
end

function WW.CharName()
	if WW.Share and WW.Share.MyName then local ok, n = pcall(WW.Share.MyName); if ok and type(n) == "string" and n ~= "" then return n end end -- 0.1.7: full "First Surname"
	local n = SafeStr(_G.UnitName, "player")
	return n or "?"
end

-- 0.1.40: finds waiting for the real zone. Checked every 0.25 s from the tick. Logged as soon as the place is ready; after
-- WW.DEFER_MAX seconds it is decided: a zone map with a zone name is logged even without a subzone; a continent/world map or no
-- zone is not logged at all (a find with a wrong place is worse than none). At most one waiting find per source.
WW.deferred = {}
function WW.DeferFind(source, unit, hit, owner, now)
	WW.deferred[source] = { source = source, unit = unit, hit = hit, owner = owner, since = now }
	local okW, w = pcall(WW.Where)
	w = (okW and type(w) == "table") and w or {}
	WW.Why("deferred", "the place is not ready (map %s, zone %s, position %s): waiting up to %d s", tostring(w.map), tostring(w.zone), (w.x and w.y) and "yes" or "no", WW.DEFER_MAX)
	WW.SLogAdd({ kind = "early", sig = "deferred", t = WW.Epoch(), at = now, alerted = false, why = "the zone is not ready yet (login or zone change): waiting for the real place" })
	return nil
end
function WW.CheckDeferred(now)
	now = now or WW.Now()
	for source, d in pairs(WW.deferred) do
		local okW, where = pcall(WW.Where)
		local ready = okW and WW.PlaceReady(where, now)
		local expired = now - d.since >= WW.DEFER_MAX
		if ready then
			WW.deferred[source] = nil
			WW.Why("deferred", "the place is ready now: logging the waiting find")
			WW.Guard("deferred find", WW.Fire, d.source, d.unit, d.hit, d.owner, false, true)
		elseif expired then
			WW.deferred[source] = nil
			local usable = okW and type(where) == "table" and where.map and WW.MapIsZone(where.map) and where.zone and where.zone ~= ""
			if usable then
				WW.Guard("deferred find", WW.Fire, d.source, d.unit, d.hit, d.owner, false, true)
			else
				-- 0.1.43: never drop it silently. Log it with the zone / subzone text and no map position ("position unsure"); only a find
				-- with no place at all is dropped (and then the buff period is forgotten, so a buff that is still on can log again).
				WW.Why("deferred", "waited %d s and the map position never became usable (map %s): logging with the zone text and no position", WW.DEFER_MAX, tostring(okW and where and where.map))
				WW.Guard("deferred find", WW.Fire, d.source, d.unit, d.hit, d.owner, false, true, true)
			end
		end
	end
end

-- Fire: alert + log. The log entry is built from guarded pieces (a missing zone, subzone or position never stops it) and saved
-- FIRST; the alert, the spell record, the "last period" note and the sharing come after and each one is guarded on its own.
function WW.ForgetPeriod(source) -- the buff period was not logged: let the next read of the same buff try again
	local st = WW.state[source]
	if st then st.active, st.endT, st.lastAlert, st.lastSeen = false, nil, nil, nil end
end
function WW.Fire(source, unit, hit, owner, test, forced, coarse)
	local okW, where = pcall(WW.Where)
	if not okW or type(where) ~= "table" then WW.Report("where", where); where = {} end
	local cat = (type(unit) == "string") and (unit:sub(1, 9) == "nameplate" and "nameplate" or unit) or nil
	local okC, char = pcall(WW.CharName)
	local posHow, posAge
	if not test and WW.WhereAtStart then -- 0.1.37: the place where the buff started, not where it was noticed
		local okS, w2, how, age = pcall(WW.WhereAtStart, hit, WW.Now())
		if okS then
			posHow, posAge = how, age
			if w2 then where = w2 end
		else posHow = "unsure" end
	end
	-- 0.1.40: a find that waited for the real zone is logged where the player is once the zone is known; the wait itself is not a
	-- late notice, so it is not marked "position unsure"
	if forced and posHow == "unsure" then posHow, posAge = nil, nil end
	if coarse and not test then -- 0.1.43: the map never gave a usable position: the zone and subzone text only
		local z = SafeStr(_G.GetRealZoneText)
		if not z or z == "" then z = SafeStr(_G.GetZoneText) end
		if z == "" then z = nil end
		local onContinent = where.map and not WW.MapIsZone(where.map)
		where = { zone = z, sub = WW.CleanSub(SafeStr(_G.GetSubZoneText)) }
		posHow, posAge = "unsure", nil
		if onContinent and not where.sub then where.zone = nil end -- a continent name alone is not a place
		if not where.zone and not where.sub then
			WW.Why("dropped", "no zone, no subzone and no position could be read: this find cannot be placed and was not logged")
			WW.ForgetPeriod(source)
			return nil
		end
	end
	-- 0.1.40: never log while the map is still a continent/world map or the zone is unknown: wait for the real place (WW.DeferFind)
	if not test and not forced and not WW.PlaceReady(where, WW.Now()) then
		return WW.DeferFind(source, unit, hit, owner, WW.Now())
	end
	local e = { t = WW.Epoch(), zone = where.zone, sub = where.sub, map = where.map, x = where.x, y = where.y, src = source, unit = cat,
		posHow = posHow, posAge = posAge and math.floor(posAge * 10 + 0.5) / 10 or nil,
		buff = hit and hit.name or WW.BUFF_NAME, spell = hit and hit.spellId or nil, dur = hit and hit.duration or nil, owner = owner,
		v = WW.VERSION, char = okC and char or "?" }
	local okR, rep = pcall(WW.SeenBefore, e)
	if not okR then WW.Report("seen before", rep); rep = 0 end
	e.rep = tonumber(rep) or 0
	e.k = (e.rep > 0) and "seen" or "new"
	if WW.Share and WW.Share.NearestShared then
		local okN, s = pcall(WW.Share.NearestShared, e)
		if not okN then WW.Report("shared spots", s) elseif s then e.confirms = true end
	end
	if test then e.test = true; WW.Guard("alert", WW.Announce, e, true); return e end
	WW.AddLog(e)
	WW.Guard("spell record", WW.RecordSpell, hit, where)
	WW.Guard("last period", function()
		local d = WW.DB()
		local endsAt
		if hit and hit.expires and hit.expires > 0 then endsAt = WW.Epoch() + (hit.expires - WW.Now()) end
		d.last[source] = { at = e.t, endsAt = endsAt }
	end)
	WW.Guard("alert", WW.Announce, e)
	if e.k == "new" and e.map and e.x and e.y and WW.Share and WW.Share.Broadcast then WW.Guard("sharing", WW.Share.Broadcast, e) end
	return e
end

-- 0.1.29: quiet session log ---------------------------------------------------------------------------------------------------------
-- Always on, prints nothing by itself and is never saved. It keeps the last WW.SLOG_MAX decisions of the watch in memory, so a
-- missed light-up can be looked at afterwards with /ww debug log even when /ww debug was not on. An entry is a read of the wisp
-- (through which unit, in combat or not, how many auras were unreadable or secret, whether Ancient Wisdom was found, and what the
-- watch decided), a full sweep that found no unit showing the wisp, or a known place entered with the wisp out.
-- Repeats of the same decision only raise a count and move the "last" time, so the 1.5 s sweeps do not fill the log.
WW.SLOG_MAX = 30
WW.slog = {}
local function SLogKey(u) return (u:sub(1, 9) == "nameplate") and "nameplate" or u end
function WW.SLogAdd(e)
	local s = WW.slog
	local last = s[#s]
	if last and last.kind == e.kind and last.sig == e.sig then
		last.n = (last.n or 1) + 1
		last.last, last.lastAt = e.t, e.at
		return last
	end
	e.n = 1
	s[#s + 1] = e
	while #s > WW.SLOG_MAX do table.remove(s, 1) end
	return e
end
-- one read of the wisp. why = what the watch decided (WW.lastObserve)
function WW.SLogRead(unit, list, unreadable, hit, why)
	local names = {}
	for i, a in ipairs(list) do if i <= 8 then names[#names + 1] = a.name or "unreadable" end end
	if #list > 8 then names[#names + 1] = "..." end
	local combat = WW.InCombat()
	local key = SLogKey(unit)
	local sig = table.concat({ key, tostring(combat), tostring(unreadable), tostring(hit ~= nil), tostring(why), table.concat(names, ",") }, "|")
	WW.SLogAdd({ kind = "read", sig = sig, t = WW.Epoch(), at = WW.Now(), unit = key, combat = combat, auras = #list, unreadable = unreadable,
		hit = hit ~= nil, why = why, names = table.concat(names, ", ") })
end
-- a full sweep in which no watched unit was the wisp
function WW.SLogNone(now)
	now = now or WW.Now()
	if WW.slogReadAt and now - WW.slogReadAt < 2 then return end -- the wisp was read moments ago (through an event)
	local out = WW.WispIsSummoned and WW.WispIsSummoned() or false
	if not out and WW.WispOut() ~= true then return end -- no companion out: nothing to miss
	local combat = WW.InCombat()
	WW.SLogAdd({ kind = "none", sig = tostring(combat) .. "|" .. tostring(out), t = WW.Epoch(), at = now, combat = combat, out = out })
end
-- known places entered with the wisp out, also in combat (the visited check itself waits for the end of combat)
WW.slogHere = {}
function WW.SLogPlaces()
	if not (WW.PlaceHere and WW.WispIsSummoned and WW.WispIsSummoned()) then WW.slogHere = {}; return end
	local okW, w = pcall(WW.Where)
	if not okW or type(w) ~= "table" then return end
	local cur = {}
	for _, g in ipairs(WW.Known or {}) do
		for _, p in ipairs(g.places) do
			local id = WW.PlaceId(g.zone, p)
			local okH, here = pcall(WW.PlaceHere, g, p, w)
			if okH and here then
				cur[id] = true
				if not WW.slogHere[id] then
					WW.SLogAdd({ kind = "place", sig = id, t = WW.Epoch(), at = WW.Now(), zone = g.zone, place = p.n, combat = WW.InCombat() })
				end
			end
		end
	end
	WW.slogHere = cur
end
local function Clock(t) return (_G.date and t and t > 0) and _G.date("%H:%M:%S", t) or "?" end
function WW.SLogLine(e)
	local rep = (e.n or 1) > 1 and (" (x" .. e.n .. ", last " .. Clock(e.last) .. ")") or ""
	local cb = e.combat and ", in combat" or ""
	if e.kind == "read" then
		return Clock(e.t) .. "  read the wisp through " .. tostring(e.unit) .. cb .. ": " .. tostring(e.auras) .. " buff(s)"
			.. ((e.unreadable or 0) > 0 and (", " .. e.unreadable .. " unreadable") or "") .. (e.names ~= "" and (" [" .. e.names .. "]") or "")
			.. ". Ancient Wisdom: " .. (e.hit and "YES" or "no") .. (e.why and (". " .. e.why) or "") .. rep
	elseif e.kind == "early" then
		return Clock(e.t) .. "  the player buff 1315067 appeared: " .. (e.alerted and "the find was started from it at once" or ("no new find (" .. tostring(e.why) .. ")")) .. rep
	elseif e.kind == "why" then
		return Clock(e.t) .. "  [" .. tostring(e.stage) .. "] " .. tostring(e.text) .. rep
	elseif e.kind == "none" then
		return Clock(e.t) .. "  no unit showed the wisp" .. cb .. (e.out and " (wisp summoned)" or " (a companion is out)") .. rep
	end
	return Clock(e.t) .. "  entered the known place " .. tostring(e.place) .. " (" .. tostring(e.zone) .. ") with the wisp out" .. cb .. rep
end
function WW.SLogPrint()
	local s = WW.slog
	if #s == 0 then WW.Print("%s", LABEL .. "The session log is empty. It fills while you play, since you logged in or reloaded.|r"); return end
	WW.Print("%s", LABEL .. "Session log, oldest first (" .. #s .. " of the last " .. WW.SLOG_MAX .. " decisions). Kept in memory only, never saved.|r")
	for _, e in ipairs(s) do WW.Print("%s", VALUE .. WW.Esc(WW.SLogLine(e)) .. RESET) end
end

-- state machine: one alert per buff period -----------------------------------------------------------------------------------------
WW.state = {}
local function SamePeriodAsSaved(source, hit)
	local l = WW.DB().last[source]
	if type(l) ~= "table" then return false end
	local endsAt = (hit.expires and hit.expires > 0) and (WW.Epoch() + (hit.expires - WW.Now())) or nil
	if endsAt and l.endsAt and math.abs(endsAt - l.endsAt) <= 3 then return true end
	-- 0.1.43: or the saved alert was made DURING this very buff (between its start and its end): the same reaction, logged before the
	-- reload, even when the two reads gave end times that differ (the wisp's buff and the player's buff end a little apart)
	local aStart = WW.AuraStart(hit)
	if aStart and endsAt and type(l.at) == "number" then
		local startE = WW.Epoch() + (aStart - WW.Now())
		if l.at >= startE - 3 and l.at <= endsAt + 3 then return true end
	end
	if endsAt and l.endsAt then return false end
	if endsAt or l.endsAt then return false end
	return (WW.Epoch() - (l.at or 0)) < WW.SAME_PERIOD_SECS
end
-- source = "wisp" | "self". hit = the matching aura or nil. complete = every aura of the unit could be read. true when it alerted.
function WW.Observe(source, unit, hit, complete, now, owner)
	WW.lastObserve = nil
	local st = WW.state[source]
	if not st then st = {}; WW.state[source] = st end
	if hit then
		st.absentSince = nil
		local endT = (hit.expires and hit.expires > 0) and hit.expires or nil
		-- the same aura read again has the same end; a new application has a later end (more than 2 s)
		local newByEnd = (endT ~= nil and st.endT ~= nil and endT > st.endT + 2) and true or false
		local isNew = (not st.active) or (st.lastSeen ~= nil and now - st.lastSeen > WW.PERIOD_GAP) or newByEnd
		if endT then st.endT = endT elseif isNew then st.endT = nil end
		st.lastSeen = now
		st.active = true
		local function Skip(why)
			WW.lastObserve = why
			WW.Why("skipped", "%s read through %s: %s", source, tostring(unit), why)
			return false
		end
		if not isNew then return Skip("same buff period, already alerted") end
		if not endT and st.lastAlert and now - st.lastAlert < WW.MIN_GAP then return Skip("alerted less than " .. WW.MIN_GAP .. " s ago") end
		-- 0.1.40: a buff that was already on the wisp before this login / reload (its start is before the world was entered) is the
		-- one logged before the reload. 0.1.43: that is decided by the saved last alert (same end time), no longer by the start time
		-- alone: the game can apply a NEW reaction while the character is still loading in, and 0.1.40 threw that one away.
		local aStart = WW.AuraStart(hit)
		if aStart and WW.worldAt and aStart < WW.worldAt - 0.5 and not st.sawAfterWorld then
			st.checkedSaved = true
			st.sawAfterWorld = true
			if SamePeriodAsSaved(source, hit) then return Skip("the buff was already on before login / reload and was logged then: not logged again") end
			WW.Why("alert", "the buff started %.1f s before the world was entered, but no saved alert matches it: it is a new reaction, logging it", WW.worldAt - aStart)
		end
		st.sawAfterWorld = true
		if not st.checkedSaved then
			st.checkedSaved = true
			if SamePeriodAsSaved(source, hit) then return Skip("same period as the last saved alert (before the reload)") end
		end
		WW.lastObserve = "alerting"
		WW.Why("alert", "new buff period seen on %s (%s): logging it", source, tostring(unit))
		st.lastAlert = now
		local okF, errF = pcall(WW.Fire, source, unit, hit, owner)
		if not okF then
			-- never lose a find: save a bare entry, then report
			WW.Report("trigger", errF)
			WW.Why("error", "logging the find raised an error (%s): a bare entry was saved instead", tostring(errF))
			pcall(WW.AddLog, { t = WW.Epoch(), src = source, unit = (type(unit) == "string") and unit or nil, buff = hit.name or WW.BUFF_NAME, spell = hit.spellId,
				owner = owner, v = WW.VERSION, char = "?", k = "new", rep = 0 })
		end
		return true
	elseif complete and st.active then
		st.absentSince = st.absentSince or now
		if now - st.absentSince >= WW.ABSENT_SECS then st.active = false; st.absentSince = nil; st.endT = nil end
	end
	return false
end

-- 0.1.38: the earliest signal. The wisp's own buff can only be read while the wisp is your target, focus, mouseover or on a
-- nameplate (or has a unit token), so with none of those it was noticed only when a sweep happened to find it, often seconds
-- after the buff started. The buff the player gets at the same moment (spell 1315067, "Your Shen'dorei Wisp is reacting to
-- something nearby.") is readable on the player. When it appears, the find is started from it at once: same alert, same log
-- entry, same state as a read of the wisp itself, so the wisp read that may follow a moment later is the same buff period and
-- does not alert or log again. Never used in combat (the spell id is hidden there and the player buff is not confirmed).
function WW.EarlyFind(a, now)
	now = now or WW.Now()
	if type(a) ~= "table" then return false end
	local du, ex = Num(a.duration), Num(a.expirationTime)
	if du and du <= 0 then du = nil end
	if ex and ex <= 0 then ex = nil end
	local hit = { name = WW.BUFF_NAME, spellId = WW.KNOWN_SPELL, duration = du, expires = ex, viaPlayerBuff = true }
	local st = WW.state.wisp
	local alerted
	if st and st.lastAlert and now - st.lastAlert < WW.BUFF_SECS then
		-- the wisp itself was read and alerted within this buff's lifetime: the same find (the two buffs end at slightly different times)
		WW.lastObserve = "the wisp was already read " .. string.format("%.1f", now - st.lastAlert) .. " s ago for this buff"
		st.lastSeen, st.active = now, true
		alerted = false
	else
		alerted = WW.Observe("wisp", "playerbuff", hit, true, now, "yes")
	end
	WW.SLogAdd({ kind = "early", sig = tostring(alerted) .. "|" .. tostring(WW.lastObserve), t = WW.Epoch(), at = now, alerted = alerted, why = WW.lastObserve })
	WW.Why("player buff", "the player buff started a find: %s", alerted and "yes" or ("no (" .. tostring(WW.lastObserve) .. ")"))
	return alerted
end

-- 0.1.25: /ww debug on: says in chat which unit was read, which auras it had and what the watch decided. Session only, never saved.
WW.dbg = { on = false, seen = {} }
function WW.DebugPrint(fmt, ...)
	if not WW.dbg.on then return end
	WW.Print("%s", WW.LABEL .. "debug:|r " .. WW.VALUE .. WW.Esc(string.format(fmt, ...)) .. WW.RESET)
end
-- 0.1.43: every decision that lets a sighting pass or stops it goes through WW.Why(stage, text, ...). It is always kept in the quiet
-- session log (/ww debug log). With /ww debug on it is also printed in chat (the same line at most every 6 s) and saved
-- (TrailnotesWispWatchDB.trace, the last WW.TRACE_MAX lines, shown by /ww debug trace even after a relog or a crash).
WW.TRACE_MAX = 80
function WW.Why(stage, fmt, ...)
	local ok, text = pcall(string.format, fmt, ...)
	if not ok then text = tostring(fmt) end
	local sig = tostring(stage) .. "|" .. text
	local s, e = WW.slog, nil
	for i = #s, math.max(1, #s - 12), -1 do
		if s[i].kind == "why" and s[i].sig == sig then e = s[i]; break end
	end
	local now = WW.Now()
	if e then e.n = (e.n or 1) + 1; e.last, e.lastAt = WW.Epoch(), now
	else WW.SLogAdd({ kind = "why", sig = sig, stage = stage, text = text, t = WW.Epoch(), at = now }) end
	if WW.dbg.on then
		WW.dbg.whyAt = WW.dbg.whyAt or {}
		local last = WW.dbg.whyAt[sig]
		if not last or now - last >= 6 then
			WW.dbg.whyAt[sig] = now
			WW.DebugPrint("[%s] %s", tostring(stage), text)
			pcall(function()
				local d = WW.DB()
				if type(d.trace) ~= "table" then d.trace = {} end
				d.trace[#d.trace + 1] = { t = WW.Epoch(), stage = tostring(stage), text = text, v = WW.VERSION }
				while #d.trace > WW.TRACE_MAX do table.remove(d.trace, 1) end
			end)
		end
	end
end
function WW.TracePrint()
	local d = WW.DB()
	local tr = type(d.trace) == "table" and d.trace or {}
	if #tr == 0 then WW.Print("%s", LABEL .. "The saved trace is empty. Turn on /ww debug on; from then on every decision is saved here, also across a relog.|r"); return end
	WW.Print("%s", LABEL .. "Saved trace (" .. #tr .. " lines, oldest first, written while /ww debug was on):|r")
	for _, e in ipairs(tr) do WW.Print("%s", VALUE .. WW.Esc(Clock(e.t) .. "  [" .. tostring(e.stage) .. "] " .. tostring(e.text)) .. RESET) end
end
local function AuraNames(list)
	local t = {}
	for _, a in ipairs(list) do
		t[#t + 1] = (a.name or "?unreadable?") .. (a.spellId and ("#" .. a.spellId) or "")
	end
	return t
end
local function DebugRead(unit, source, list, unreadable, hit, now)
	local d = WW.dbg
	if not d.on then return end
	local names = AuraNames(list)
	local sig = unit .. "|" .. table.concat(names, ",") .. "|" .. tostring(hit ~= nil)
	local key = (unit:sub(1, 9) == "nameplate") and "nameplate" or unit
	local last = d.seen[key]
	if last and last.sig == sig and now - last.at < 6 then return end
	d.seen[key] = { sig = sig, at = now }
	if source == "self" then
		-- your own buffs: only a change is printed (they would be too many otherwise)
		if last and last.sig == sig then return end
		WW.DebugPrint("you: %d buff(s)%s: %s", #list, unreadable > 0 and (", " .. unreadable .. " unreadable") or "", #names > 0 and table.concat(names, ", ", 1, math.min(#names, 12)) or "none")
		return
	end
	WW.DebugPrint("read the wisp through %s%s: %d buff(s)%s: %s. Ancient Wisdom: %s", unit, WW.InCombat() and " (in combat)" or "", #list,
		unreadable > 0 and (", " .. unreadable .. " unreadable") or "", #names > 0 and table.concat(names, ", ", 1, math.min(#names, 12)) or "none", hit and "YES" or "no")
end
function WW.ScanUnit(unit, now)
	now = now or WW.Now()
	if not WW.Watched(unit) then return false end
	local source, owner
	if unit == "player" then source, owner = "self", "yes"
	else
		owner = WW.WispStatus(unit)
		if not owner then
			if WW.statusWhy and (WW.statusWisp or (WW.dbg.on and (unit == "target" or unit == "mouseover" or unit == "focus" or unit == "pet"))) then
				WW.Why("unit", "%s %s", tostring(unit), (WW.statusWisp and "looks like a Shen'dorei Wisp but " or "is a unit but ") .. WW.statusWhy)
			end
			return false
		end
		source = "wisp"
		-- 0.1.5: remember that the wisp could be read (and through which unit), so /ww status can tell when it never could
		WW.wispRead = { at = WW.Epoch(), unit = (unit:sub(1, 9) == "nameplate") and "nameplate" or unit, n = ((WW.wispRead and WW.wispRead.n) or 0) + 1 }
	end
	local list, unreadable = WW.ReadAuras(unit)
	local hit = WW.MatchAura(list)
	local alerted = WW.Observe(source, unit, hit, unreadable == 0, now, owner)
	if source == "wisp" then -- 0.1.29: quiet session log
		WW.slogReadAt = now
		WW.slogScanWisp = true
		local why = WW.lastObserve
		if not hit then
			if unreadable > 0 then why = unreadable .. " buff(s) could not be read (hidden by the game?), so no alert"
			elseif #list == 0 then why = "the wisp had no buffs, so no alert"
			else why = "Ancient Wisdom not among its buffs, so no alert" end
		end
		WW.Guard("session log", WW.SLogRead, unit, list, unreadable, hit, why)
	end
	if WW.dbg.on then
		DebugRead(unit, source, list, unreadable, hit, now)
	end
	return alerted
end

-- is the companion out? (a summoned companion GUID exists). nil when the client cannot tell.
function WW.WispOut()
	local cj = _G.C_PetJournal
	if not (type(cj) == "table" and type(cj.GetSummonedPetGUID) == "function") then return nil end
	local ok, g = pcall(cj.GetSummonedPetGUID)
	if not ok or Secret(g) then return nil end
	if type(g) == "string" and g ~= "" then return true end
	return false
end
function WW.FullPoll()
	if WW.WispOut() == false then return WW.FULL_POLL end
	return WW.FAST_POLL
end

-- reminder: the wisp is not summoned (0.1.9) ----------------------------------------------------------------------------------------
-- State comes from the game itself: C_PetJournal.GetSummonedPetGUID (WW.WispOut) says whether a companion is out; the wisp is the
-- companion whose unit was read as the Shen'dorei Wisp (its pet GUID is remembered in the saved data), so a player who has never had
-- the wisp out is never reminded, and a player who chose another companion is left alone. No spell id is involved.
-- One reminder when it goes missing; no more until summoning had been impossible (dead or ghost, mounted, flying, on a taxi or in a
-- vehicle, in a pet battle, in an arena or battleground, in combat, or the game says the pet cannot be summoned) and is possible
-- again and the wisp is still missing. Nothing in the first seconds after a loading screen: the game puts the companion back itself.
WW.REMIND_SETTLE = 4      -- seconds the wisp has to stay missing (and summoning has to be possible) before the reminder
WW.REMIND_AFTER_LOAD = 10 -- seconds of quiet after a loading screen
WW.REMIND_EVERY = 2       -- check this often
WW.rem = { acc = 0 }
local function Blocks(f, ...) -- true when this game state stops a summon; a function this client does not have blocks nothing
	if type(f) ~= "function" then return false end
	local ok, v = pcall(f, ...)
	if not ok or Secret(v) then return true end -- unreadable: stay quiet
	return v and true or false
end
function WW.WispHistory()
	local d = WW.DB()
	if d.wispPet then return true end
	for _, e in ipairs(d.log) do if e.src == "wisp" and not e.test then return true end end
	return false
end
function WW.SummonBlocker() -- nil when a summon is possible right now, else a short word for why not
	if WW.InCombat() then return "combat" end
	if Blocks(_G.UnitIsDeadOrGhost, "player") then return "dead" end
	if Blocks(_G.IsMounted) then return "mounted" end
	if Blocks(_G.IsFlying) then return "flying" end
	if Blocks(_G.UnitOnTaxi, "player") then return "taxi" end
	if Blocks(_G.UnitInVehicle, "player") or Blocks(_G.UnitHasVehicleUI, "player") then return "vehicle" end
	local pb = _G.C_PetBattles
	if type(pb) == "table" and Blocks(pb.IsInBattle) then return "petbattle" end
	if type(_G.IsInInstance) == "function" then
		local ok, inI, kind = pcall(_G.IsInInstance)
		if not ok or Secret(inI) or Secret(kind) then return "unreadable" end
		if inI and (kind == "arena" or kind == "pvp") then return "pvp" end
	end
	local cj, g = _G.C_PetJournal, WW.DB().wispPet
	if type(cj) == "table" and type(cj.PetIsSummonable) == "function" and type(g) == "string" then
		local ok, res = pcall(cj.PetIsSummonable, g)
		if ok and not Secret(res) and res == false then return "unsummonable" end
	end
	return nil
end
function WW.RemindMissing()
	local text = "Your " .. WW.WISP_NAME .. " is not summoned."
	if WW.Opt("chat") then WW.Print("%s", LABEL .. text .. RESET) end
	if WW.UI and WW.UI.ShowScreenMessage then WW.UI.ShowScreenMessage(text) end
	if WW.Opt("missingSound") then WW.Guard("reminder sound", WW.PlayKey, WW.Opt("sound") ~= "none" and "ready" or "none", WW.Opt("channel") == "SFX" and "SFX" or "Master") end
	WW.rem.shown = (WW.rem.shown or 0) + 1
	WW.rem.lastAt = WW.Epoch()
	WW.rem.boxWanted, WW.rem.boxClosed = true, false -- 0.1.10: the clickable reminder stays until the wisp is out or it is closed
	WW.UpdateReminderBox()
end

-- the clickable reminder box (0.1.10) ------------------------------------------------------------------------------------------------
-- Shown while the wisp is missing and the last reminder has not been closed with the X or Esc. Hidden in combat (and shown again after
-- combat if the wisp is still missing), hidden when the wisp is summoned or the reminder is switched off.
function WW.UpdateReminderBox()
	local r = WW.rem
	local show = r.boxWanted and not r.boxClosed and WW.Opt("missing") and WW.Opt("enabled") and not WW.InCombat() and WW.WispOut() == false
	if WW.UI and WW.UI.SetReminderBox then WW.Guard("reminder box", WW.UI.SetReminderBox, show and true or false) end
	return show and true or false
end
function WW.CloseReminderBox() -- the X or Esc
	WW.rem.boxClosed = true
	WW.UpdateReminderBox()
end
-- why the wisp cannot be summoned right now, in words (nil when it can)
WW.BLOCK_TEXT = {
	combat = "You are in combat.", dead = "You are dead.", mounted = "You are mounted.", flying = "You are flying.",
	taxi = "You are on a flight path.", vehicle = "You are in a vehicle.", petbattle = "You are in a pet battle.",
	pvp = "You are in an arena or battleground.", unsummonable = "The game says the wisp cannot be summoned right now.",
}
WW.MANUAL_SUMMON = "Summon it by hand from the pet journal (Collections), or put it on an action bar."
-- 0.1.21: find the wisp's pet GUID in the pet journal when it was never remembered. The GUID was only remembered while the wisp
-- was out and confirmed as the player's own through the "pet" unit, which a companion is not on this client, so the saved data
-- could stay without it and the click on the reminder had nothing to summon.
-- Uses C_PetJournal.FindPetIDByName (listed for WoW Forever 1.60.1), then walks the journal by index and matches the name.
-- 0.1.21: is the summoned companion the wisp? Checked by its journal name, since a companion need not be the "pet" unit.
function WW.SummonedIsWisp(g)
	local cj = _G.C_PetJournal
	if type(g) ~= "string" or type(cj) ~= "table" or type(cj.GetPetInfoByPetID) ~= "function" then return false end
	local ok, _, custom, _, _, _, _, _, species = pcall(cj.GetPetInfoByPetID, g) -- speciesID, customName, ..., name (8th)
	if not ok then return false end
	for _, nm in pairs({ custom = custom, species = species }) do if not Secret(nm) and type(nm) == "string" and WW.NameIsWisp(nm) then return true end end
	return false
end
function WW.FindWispPet()
	local cj = _G.C_PetJournal
	if type(cj) ~= "table" then return nil end
	if type(cj.FindPetIDByName) == "function" then
		local ok, _, g = pcall(cj.FindPetIDByName, WW.WISP_NAME)
		if ok and not Secret(g) and type(g) == "string" and g ~= "" then return g end
	end
	if type(cj.GetNumPets) == "function" and type(cj.GetPetInfoByIndex) == "function" then
		local ok, all, owned = pcall(cj.GetNumPets) -- numPets, numOwned
		all = ok and not Secret(all) and tonumber(all) or 0
		owned = ok and not Secret(owned) and tonumber(owned) or 0
		local total = math.max(all, owned)
		for i = 1, math.min(total or 0, 2000) do
			local ok2, pid, _, _, custom, _, _, _, species = pcall(cj.GetPetInfoByIndex, i) -- petID, speciesID, owned, customName, ..., speciesName (8th)
			if ok2 and not Secret(pid) and type(pid) == "string" and pid ~= "" then
				local nm = (not Secret(custom) and type(custom) == "string" and custom ~= "" and custom) or (not Secret(species) and type(species) == "string" and species) or nil
				if nm and WW.NameIsWisp(nm) then return pid end
			end
		end
	end
	return nil
end
-- the wisp's pet GUID: the remembered one, else looked up in the journal (and remembered)
function WW.WispPetGUID()
	local d = WW.DB()
	if type(d.wispPet) == "string" and d.wispPet ~= "" then return d.wispPet end
	local g = WW.FindWispPet()
	if g then d.wispPet = g end
	return g
end
-- called from the click on the reminder box (a hardware click). -> "called" | a reason word
function WW.SummonWisp()
	local d = WW.DB()
	local cj = _G.C_PetJournal
	local why
	if WW.InCombat() then why = "combat"
	elseif WW.WispOut() == true then why = "out"
	elseif not (type(cj) == "table" and type(cj.SummonPetByGUID) == "function") then why = "noapi"
	elseif not WW.WispPetGUID() then why = "noid" -- 0.1.21: looked up in the pet journal when not remembered
	else why = WW.SummonBlocker() end
	if why == "out" then WW.UpdateReminderBox(); return "out" end
	if why then WW.SummonFailed(why); return why end
	local ok = pcall(cj.SummonPetByGUID, WW.WispPetGUID())
	if not ok then WW.SummonFailed("error"); return "error" end
	WW.rem.summonAt = WW.Now()
	WW.rem.summonTries = (WW.rem.summonTries or 0) + 1
	return "called"
end
function WW.SummonFailed(why)
	local text = (WW.BLOCK_TEXT[why] or "The wisp could not be summoned.") .. " " .. WW.MANUAL_SUMMON
	WW.rem.lastFail = text
	WW.Print("%s", LABEL .. text .. RESET)
	if WW.UI and WW.UI.ReminderNote then WW.UI.ReminderNote(text) end
end
-- a few seconds after a click: did the wisp come out? If not, say how to do it by hand.
function WW.CheckSummonResult(now)
	local r = WW.rem
	if not r.summonAt or now - r.summonAt < 3 then return end
	r.summonAt = nil
	if WW.WispOut() == false then WW.SummonFailed("noshow") end
end
function WW.ReminderCheck(now)
	now = now or WW.Now()
	local r = WW.rem
	if not WW.Opt("missing") then r.since, r.alerted, r.blocked = nil, false, false; r.boxWanted = false; return "off" end
	local out = WW.WispOut()
	if out == nil then return "unknown" end
	if out then
		r.since, r.alerted, r.blocked = nil, false, false
		r.boxWanted = false -- 0.1.10
		local cj = _G.C_PetJournal
		local ok, g = pcall(cj.GetSummonedPetGUID)
		if ok and not Secret(g) and type(g) == "string" and g ~= "" and WW.DB().wispPet ~= g and (WW.WispStatus("pet") == "yes" or WW.SummonedIsWisp(g)) then WW.DB().wispPet = g end
		return "out"
	end
	if not WW.WispHistory() then return "never" end
	if r.worldAt and now - r.worldAt < WW.REMIND_AFTER_LOAD then r.since = nil; return "loading" end
	local why = WW.SummonBlocker()
	if why then r.since = nil; r.blocked = true; return why end
	r.since = r.since or now
	if now - r.since < WW.REMIND_SETTLE then return "settling" end
	if r.alerted and not r.blocked then return "quiet" end
	r.alerted, r.blocked = true, false
	WW.RemindMissing()
	return "reminded"
end

-- polling ---------------------------------------------------------------------------------------------------------------------------
WW.dirty = {}
-- 0.1.5: the unit token the game gives the summoned companion right now, if it gives one at all (UnitTokenFromGUID, newer clients)
function WW.CompanionToken()
	local cj = _G.C_PetJournal
	if not (type(cj) == "table" and type(cj.GetSummonedPetGUID) == "function" and type(_G.UnitTokenFromGUID) == "function") then return nil end
	local ok, g = pcall(cj.GetSummonedPetGUID)
	if not ok or Secret(g) or type(g) ~= "string" or g == "" then return nil end
	local ok2, tok = pcall(_G.UnitTokenFromGUID, g)
	if not ok2 or Secret(tok) or type(tok) ~= "string" or tok == "" then return nil end
	return tok
end
local FIXED = { player = true, pet = true, target = true, mouseover = true, focus = true, softfriend = true, softinteract = true, softenemy = true }
local function EachUnit(fn)
	fn("player"); fn("pet"); fn("target"); fn("mouseover"); fn("focus")
	fn("softfriend"); fn("softinteract"); fn("softenemy") -- 0.1.5
	local okT, tok = WW.Guard("companion token", WW.CompanionToken)
	if okT and type(tok) == "string" and not FIXED[tok] and tok:sub(1, 9) ~= "nameplate" then WW.guidUnit = tok; fn(tok) else WW.guidUnit = nil end
	for i = 1, 40 do
		local u = "nameplate" .. i
		if Flag(_G.UnitExists, u) == true then fn(u) end
	end
end
-- 0.1.25: one line per ~10 s in debug mode: which unit tokens exist right now and who they are, so a miss can be explained
local function DebugSweep(now)
	local d = WW.dbg
	if not d.on then return end
	if d.sweepAt and now - d.sweepAt < 10 then return end
	d.sweepAt = now
	local parts = {}
	for _, u in ipairs({ "pet", "target", "focus", "mouseover", "softfriend", "softinteract", "softenemy" }) do
		if Flag(_G.UnitExists, u) == true then parts[#parts + 1] = u .. "=" .. (SafeStr(_G.UnitName, u) or "?") end
	end
	local np, wispNp = 0, false
	for i = 1, 40 do
		local u = "nameplate" .. i
		if Flag(_G.UnitExists, u) == true then
			np = np + 1
			local nm = SafeStr(_G.UnitName, u)
			if nm and WW.NameIsWisp(nm) then wispNp = true end
		end
	end
	local out = WW.WispOut()
	local rd = WW.wispRead
	WW.DebugPrint("companion out: %s. Units: %s. Nameplates: %d%s. Wisp last read: %s%s", out == nil and "cannot tell" or (out and "yes" or "no"),
		#parts > 0 and table.concat(parts, ", ") or "none", np, wispNp and " (one is the wisp)" or "",
		rd and (WW.Stamp(rd.at) .. " through " .. tostring(rd.unit)) or "never this session", WW.InCombat() and ". In combat." or "")
end
function WW.Tick(elapsed, now)
	now = now or WW.Now()
	if not WW.Opt("enabled") then return end
	WW.rem.boxAcc = (WW.rem.boxAcc or 0) + (elapsed or 0)
	if WW.rem.boxAcc >= 0.5 then -- 0.1.10: also runs in combat, so the box can hide and come back
		WW.rem.boxAcc = 0
		WW.Guard("reminder box", WW.UpdateReminderBox)
		WW.Guard("summon result", WW.CheckSummonResult, now)
	end
	local combat = WW.InCombat()
	-- 0.1.25: the wisp is scanned in combat too. The buff lasts only 10 seconds, and a light-up while a fight was going on used to be
	-- missed for good. Every read below is guarded: a value the game hides in combat counts as "unreadable" and never raises.
	if not combat then
		WW.rem.acc = (WW.rem.acc or 0) + (elapsed or 0)
		if WW.rem.acc >= WW.REMIND_EVERY then WW.rem.acc = 0; WW.Guard("wisp reminder", WW.ReminderCheck, now) end
		if WW.CheckVisited then -- 0.1.15: places visited, checked every 2 seconds
			WW.visitAcc = (WW.visitAcc or 0) + (elapsed or 0)
			if WW.visitAcc >= 2 then WW.visitAcc = 0; WW.Guard("places visited", WW.CheckVisited) end
		end
	else
		WW.dbg.combatTicks = (WW.dbg.combatTicks or 0) + 1
	end
	if WW.WisdomTick then -- 0.1.34: the player (or the wisp) receiving spell 1315067; guarded, every read inside is guarded too
		WW.wisdomAcc = (WW.wisdomAcc or 0) + (elapsed or 0)
		if WW.wisdomAcc >= 0.5 then WW.wisdomAcc = 0; WW.Guard("ancient wisdom 1315067", WW.WisdomTick, now) end
	end
	if next(WW.deferred) then
		WW.deferAcc = (WW.deferAcc or 0) + (elapsed or 0)
		if WW.deferAcc >= 0.25 then WW.deferAcc = 0; WW.Guard("deferred finds", WW.CheckDeferred, now) end
	end
	if WW.TrailSample then -- 0.1.37
		WW.trailAcc = (WW.trailAcc or 0) + (elapsed or 0)
		if WW.trailAcc >= WW.TRAIL_STEP then WW.trailAcc = 0; WW.Guard("position trail", WW.TrailSample, now) end
	end
	WW.fullAcc = (WW.fullAcc or 0) + (elapsed or 0)
	-- units the game reported a change for are scanned on the next frame
	local n = 0
	for unit in pairs(WW.dirty) do
		WW.dirty[unit] = nil
		n = n + 1
		if n <= 12 then WW.Guard("scan " .. tostring(unit), WW.ScanUnit, unit, now) end
	end
	if WW.fullAcc >= WW.FullPoll() then
		WW.fullAcc = 0
		WW.slogSweepSaw = false
		EachUnit(function(u) WW.slogScanWisp = false; WW.Guard("scan " .. tostring(u), WW.ScanUnit, u, now); if WW.slogScanWisp then WW.slogSweepSaw = true end end)
		if not WW.slogSweepSaw then WW.Guard("session log", WW.SLogNone, now) end -- 0.1.29
		WW.Guard("session log places", WW.SLogPlaces) -- 0.1.29: also in combat
		if WW.dbg.on then WW.Guard("debug sweep", DebugSweep, now) end
	end
end
-- NEVER register COMBAT_LOG_EVENT_UNFILTERED or call CombatLogGetCurrentEventInfo: in WoW Forever the combat log is blocked for
-- addons, and the game shows "has been blocked from an action only available to the Blizzard UI" (0.1.38 did this, fixed in 0.1.39).
function WW.OnEvent(event, arg1)
	if event == "UNIT_AURA" then
		if arg1 == "player" or WW.Watched(arg1) then WW.wisdomAcc = 99 end -- 0.1.38: the player buff 1315067 is checked on the next frame, not up to 0.5 s later
		if WW.Watched(arg1) then WW.dirty[arg1] = true
		elseif WW.dbg.on and type(arg1) == "string" and not arg1:find("^party") and not arg1:find("^raid") and not arg1:find("^arena") and not arg1:find("^boss") then
			-- 0.1.25 debug: an aura change on a unit token that is not watched (once per token), in case the game gives the companion one
			WW.dbg.odd = WW.dbg.odd or {}
			if not WW.dbg.odd[arg1] and (WW.dbg.oddN or 0) < 10 then
				WW.dbg.odd[arg1] = true; WW.dbg.oddN = (WW.dbg.oddN or 0) + 1
				WW.DebugPrint("aura change on an unwatched unit token: %s (%s)", arg1, SafeStr(_G.UnitName, arg1) or "no name")
			end
		end
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		if WW.Watched(arg1) then WW.dirty[arg1] = true end
	elseif event == "PLAYER_TARGET_CHANGED" then WW.dirty.target = true
	elseif event == "PLAYER_FOCUS_CHANGED" then WW.dirty.focus = true
	elseif event == "PLAYER_SOFT_FRIEND_CHANGED" then WW.dirty.softfriend = true
	elseif event == "PLAYER_SOFT_INTERACT_CHANGED" then WW.dirty.softinteract = true
	elseif event == "PLAYER_SOFT_ENEMY_CHANGED" then WW.dirty.softenemy = true
	elseif event == "UPDATE_MOUSEOVER_UNIT" then WW.dirty.mouseover = true
	elseif event == "UNIT_PET" or event == "PLAYER_ENTERING_WORLD" then
		WW.dirty.pet = true; WW.fullAcc = WW.FULL_POLL
		if event == "PLAYER_ENTERING_WORLD" then WW.rem.worldAt = WW.Now(); WW.rem.since = nil; WW.worldAt = WW.Now() end -- 0.1.40
	end
end
local EVENTS = { "UNIT_AURA", "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UPDATE_MOUSEOVER_UNIT", "UNIT_PET", "PLAYER_ENTERING_WORLD",
	"PLAYER_SOFT_FRIEND_CHANGED", "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_SOFT_ENEMY_CHANGED" }
function WW.Apply()
	local f = WW.frame
	if not f then return end
	if WW.Opt("enabled") then
		if not WW.registered then
			for _, e in ipairs(EVENTS) do WW.SafeRegister(f, e) end
			WW.registered = true
		end
		f:SetScript("OnEvent", function(_, event, arg1) WW.OnEvent(event, arg1) end)
		f:SetScript("OnUpdate", function(_, elapsed) WW.Tick(elapsed) end)
	else
		if WW.registered then pcall(f.UnregisterAllEvents, f); WW.registered = false end
		f:SetScript("OnUpdate", nil)
		f:SetScript("OnEvent", nil)
		for k in pairs(WW.dirty) do WW.dirty[k] = nil end
	end
end

function WW.Test() -- a test alert; nothing is logged or shared
	return WW.Fire("wisp", nil, { name = WW.BUFF_NAME, spellId = WW.KNOWN_SPELL }, "yes", true)
end

-- start-up ------------------------------------------------------------------------------------------------------------------------
-- 0.1.41: a one-time chat hint about Trailnotes. Shown once per account, a few seconds after login so it is not buried.
-- The flag toolkitHintShown is kept in the account saved variables (written by the game). No popup, no frame, no repeat.
WW.HINT_DELAY = 6
WW.HINT_TEXT = "Enjoying this? Check out Trailnotes, a full toolkit for WoW Forever, on CurseForge from Northtrail Studio."
function WW.TrailnotesLoaded()
	local CA = _G.C_AddOns
	local fn = (type(CA) == "table" and CA.IsAddOnLoaded) or _G.IsAddOnLoaded
	if type(fn) ~= "function" then return false end
	local ok, loaded = pcall(fn, "Trailnotes")
	return ok and loaded and true or false
end
function WW.ShowToolkitHint() -- prints the line, changes nothing
	WW.Print("%s", WW.VALUE .. WW.HINT_TEXT .. WW.RESET)
end
function WW.ToolkitHint()
	local d = WW.DB()
	if d.toolkitHintShown then return false end
	d.toolkitHintShown = true -- also when skipped, so it never shows later
	if WW.TrailnotesLoaded() then return false end
	WW.ShowToolkitHint()
	return true
end
function WW.ScheduleToolkitHint()
	if WW.DB().toolkitHintShown then return end
	if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(WW.HINT_DELAY, function() WW.Guard("toolkit hint", WW.ToolkitHint) end)
	else WW.ToolkitHint() end
end

function WW.Init()
	if WW.inited then return end
	WW.inited = true
	WW.DB()
	if WW.DB().debugOn then WW.dbg.on = true end -- 0.1.43: /ww debug on stays on across logins until /ww debug off
	if WW.Share and WW.Share.RememberSelf then pcall(WW.Share.RememberSelf); pcall(WW.Share.CleanupSelf) end -- 0.1.7
	WW.frame = _G.CreateFrame("Frame")
	WW.OnChange(function(k) if k == "enabled" then WW.Apply() end end)
	pcall(WW.SeedSpell)
	WW.Guard("merge finds", WW.MergeLog) -- 0.1.25
	WW.worldAt = WW.Now() -- 0.1.40: login / reload
	WW.Guard("toolkit hint", WW.ScheduleToolkitHint) -- 0.1.41
	WW.Apply()
	for _, m in ipairs({ WW.UI, WW.Pins, WW.Share }) do
		if m and m.Init then local ok, err = pcall(m.Init, m); if not ok then WW.lastError = tostring(err) end end
	end
end

local boot = _G.CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event)
	self:UnregisterAllEvents()
	local ok, err = pcall(WW.Init)
	if not ok then WW.lastError = tostring(err); if _G.DEFAULT_CHAT_FRAME then WW.Print("start-up problem: " .. tostring(err)) end end
end)
