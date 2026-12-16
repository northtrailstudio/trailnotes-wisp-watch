-- Trailnotes Wisp Watch 0.1.34: the player (or the wisp) receiving "Ancient Wisdom", spell 1315067.
--   Spell data for WoW Forever, spell 1315067: "Ancient Wisdom", buff text "Your Shen'dorei Wisp is reacting to something nearby.",
--   10 seconds. Spell 1315056, the one the wisp watch already logs, is also called "Ancient Wisdom" (buff text "Reacting to
--   something nearby.") and triggers 1315067. So this check matches the SPELL ID 1315067 only, never the name: a name match
--   could not tell the two apart. Read with C_UnitAuras.GetAuraDataBySpellID (player auras are the main case), with
--   GetPlayerAuraBySpellID as a fallback for the player, and a scan of the aura list by spell id if neither exists.
--   Forever: aura values can be secret or hidden in combat, and every read is guarded; an unreadable read changes nothing.
--   Dedupe: one entry per application. The same aura read again has the same end time; a new application ends later (more
--   than 2 s). Without a readable end time, a new entry needs the aura to have been gone for WW.ABSENT_SECS.
--   Saved in TrailnotesWispWatchDB.wisdom (account saved variables, written by the game), newest first.
local ADDON, WW = ...
local Num, Str, Secret = WW.Num, WW.Str, WW.Secret

WW.WISDOM_SPELL = 1315067
WW.WISDOM_MAX = 200

function WW.WisdomLog()
	local d = WW.DB()
	if type(d.wisdom) ~= "table" then d.wisdom = {} end
	return d.wisdom
end

-- -> aura table when the unit has spell 1315067, false when it was read and does not, nil when it could not be read.
-- 0.1.34 correction: the spell id 1315067 ONLY, never the name (other spells are also called "Ancient Wisdom"). A returned aura
-- counts only when its own spellId is readable and equals 1315067. In combat the ids can be hidden: then the answer is
-- "unreadable" (nil), nothing is decided, and the check runs again once out of combat.
-- 0.1.43 FIX (the root cause of finds that were never started from the player buff): up to 0.1.42 this called
-- C_UnitAuras.GetPlayerAuraBySpellID(unit, spellId), but that function takes the spell id ONLY (GetPlayerAuraBySpellID(spellId)). The
-- game read "player" as the spell id, always answered "no such buff", and the early signal and the whole "Ancient Wisdom received"
-- log never saw anything. The test stub had a function (GetAuraDataBySpellID) that the real game does not have, so the tests passed.
-- Now: GetUnitAuraBySpellID(unit, id) where it exists, GetAuraDataBySpellID(unit, id) where it exists, GetPlayerAuraBySpellID(id)
-- (the id alone) for the player, and a scan of the aura list by spell id when none of them exists, fails, or (for the player, at most
-- every 2 s) says "not there". WW.wisdomApi names the lookup that answered last (shown by /ww status).
local function Confirmed(a)
	if Secret(a) or type(a) ~= "table" then return nil end
	local id = a.spellId
	if id == nil or Secret(id) then return nil end
	id = tonumber(id)
	if id == nil then return nil end
	return id == WW.WISDOM_SPELL and a or false
end
-- scan: aura-like table | false | nil (a spell id could not be read)
function WW.WisdomScan(unit)
	local list = WW.ReadAuras(unit)
	for _, x in ipairs(list) do
		if x.spellId == WW.WISDOM_SPELL then return { name = x.name, spellId = x.spellId, duration = x.duration, expirationTime = x.expires } end
	end
	for _, x in ipairs(list) do if x.spellId == nil then return nil end end
	return false
end
function WW.WisdomAura(unit)
	if WW.InCombat and WW.InCombat() then return nil end
	local id = WW.WISDOM_SPELL
	local CU = _G.C_UnitAuras
	local absentBy
	if type(CU) == "table" then
		local lookups = {
			{ "GetUnitAuraBySpellID", function(f) return f(unit, id) end },
			{ "GetAuraDataBySpellID", function(f) return f(unit, id) end },
		}
		if unit == "player" then lookups[#lookups + 1] = { "GetPlayerAuraBySpellID", function(f) return f(id) end } end
		for _, L in ipairs(lookups) do
			local fn = CU[L[1]]
			if type(fn) == "function" then
				local ok, a = pcall(L[2], fn)
				if ok then
					WW.wisdomApi = L[1]
					if a ~= nil then return Confirmed(a) end
					absentBy = L[1]
					break
				end
			end
		end
	end
	if absentBy and unit ~= "player" then return false end
	if absentBy then -- the lookup said "not there": check the aura list too, at most every 2 s, in case that lookup cannot be trusted
		local now = WW.Now()
		if WW.wisdomScanAt and now - WW.wisdomScanAt < 2 then return false end
		WW.wisdomScanAt = now
		local a = WW.WisdomScan(unit)
		if type(a) == "table" then
			WW.wisdomApi = "aura list scan (" .. absentBy .. " missed it)"
			WW.Why("player buff", "%s said the buff is not there, but the aura list has it: using the list", absentBy)
			return a
		end
		return a == nil and nil or false
	end
	-- no lookup by id worked on this client: scan the list and compare spell ids only
	local a = WW.WisdomScan(unit)
	if a ~= nil then WW.wisdomApi = "aura list scan" end
	return a
end

-- the nearest known place or own find / shared spot with a position on the same map (nil when none)
function WW.WisdomNearest(map, x, y)
	if not (map and x and y) then return nil end
	local best, bd
	local function Consider(m, px, py, name, kind)
		if m ~= map or type(px) ~= "number" or type(py) ~= "number" then return end
		local d = WW.Dist(x, y, px, py)
		if not bd or d < bd then best, bd = { name = name, kind = kind, dist = math.floor(d * 10 + 0.5) / 10 }, d end
	end
	for _, g in ipairs(WW.Known or {}) do
		for _, p in ipairs(g.places) do Consider(map, p.x, p.y, p.n, "known place") end
	end
	for _, e in ipairs(WW.DB().log) do Consider(e.map, e.x, e.y, e.sub or e.zone or "your find", "your find") end
	if WW.Share and WW.Share.List then
		for _, s in ipairs(WW.Share.List()) do Consider(s.map, s.x, s.y, s.sub or WW.MapName(s.map), "shared spot") end
	end
	return best
end

WW.wisdomState = {} -- [source] = { active, endT, absentSince }
local function Check(source, unit, now)
	local a = WW.WisdomAura(unit)
	local st = WW.wisdomState[source]
	if not st then st = {}; WW.wisdomState[source] = st end
	if a == nil then WW.Why("player buff", "%s: the Ancient Wisdom buff 1315067 could not be read (hidden by the game?)", tostring(unit)); return false end -- unreadable: change nothing
	if a == false then
		if st.active then
			st.absentSince = st.absentSince or now
			if now - st.absentSince >= WW.ABSENT_SECS then st.active = false; st.absentSince = nil; st.endT = nil end
		end
		return false
	end
	st.absentSince = nil
	WW.wisdomSeen = (WW.wisdomSeen or 0) + 1 -- 0.1.38: how often the buff was read (shown by /ww status)
	local endT = Num(a.expirationTime)
	if not (endT and endT > 0) then endT = nil end
	local newByEnd = (endT and st.endT and endT > st.endT + 2) and true or false
	local isNew = (not st.active) or newByEnd
	if endT then st.endT = endT elseif isNew then st.endT = nil end
	st.active = true
	if not isNew then
		if not st.sameLogged then st.sameLogged = true; WW.Why("player buff", "%s: the buff is still the same application, already logged", tostring(unit)) end
		return false
	end
	st.sameLogged = nil
	WW.Why("player buff", "%s: Ancient Wisdom 1315067 seen (read with %s), a new application: logging it", tostring(unit), tostring(WW.wisdomApi))
	local w = WW.Where()
	local how
	if WW.WhereAtStart then -- 0.1.38: where the buff started, not where it was noticed
		local okS, w2, h = pcall(WW.WhereAtStart, { duration = Num(a.duration), expires = Num(a.expirationTime) }, now)
		if okS then how = h; if w2 then w = w2 end end
	end
	local e = { t = WW.Epoch(), src = source, posHow = how, unit = (unit:sub(1, 9) == "nameplate") and "nameplate" or unit, spell = WW.WISDOM_SPELL,
		zone = w.zone, sub = w.sub, map = w.map, x = w.x, y = w.y, char = WW.CharName(), v = WW.VERSION }
	e.near = WW.WisdomNearest(e.map, e.x, e.y)
	local log = WW.WisdomLog()
	table.insert(log, 1, e)
	while #log > WW.WISDOM_MAX do table.remove(log) end
	WW.Print("%s", WW.WisdomChatLine(e))
	if WW.UI and WW.UI.Refresh then pcall(WW.UI.Refresh) end
	if WW.EarlyFind then WW.Guard("early find", WW.EarlyFind, a, now) end -- 0.1.38: start the wisp find from the player buff at once
	return true
end
WW.WisdomCheck = Check

function WW.WisdomChatLine(e)
	local L, V, R = WW.LABEL, WW.VALUE, WW.RESET
	local where = (e.zone or "unknown zone") .. (e.sub and (" - " .. e.sub) or "")
	local at = (e.x and e.y) and string.format(" (%.1f, %.1f)", e.x, e.y) or ""
	local who = (e.src == "wisp") and "Your wisp" or "You"
	local near = e.near and (L .. ", near|r " .. V .. WW.Esc(e.near.name) .. R .. L .. string.format(" (%.1f away)", e.near.dist) .. "|r") or ""
	return L .. who .. " received|r " .. V .. "Ancient Wisdom|r " .. L .. "at|r " .. V .. WW.Esc(where) .. WW.Esc(at) .. R .. near .. L .. ".|r"
end

-- called from the watch tick: the player always; the wisp when it can be read through a watched unit
function WW.WisdomTick(now)
	now = now or WW.Now()
	if WW.InCombat and WW.InCombat() then
		if not WW.wisdomWasCombat then WW.Why("player buff", "in combat: the player buff is not checked until the fight is over") end
		WW.wisdomWasCombat = true; return
	end -- skipped in combat; checked again when combat ends
	WW.wisdomWasCombat = nil
	Check("self", "player", now)
	local units = { "pet", "target", "focus", "mouseover" }
	local NP = _G.C_NamePlate
	if type(NP) == "table" and type(NP.GetNamePlates) == "function" then
		local ok, plates = pcall(NP.GetNamePlates)
		if ok and type(plates) == "table" then
			for _, pl in ipairs(plates) do
				local tok = type(pl) == "table" and pl.namePlateUnitToken or nil
				if type(tok) == "string" then units[#units + 1] = tok end
			end
		end
	end
	for _, u in ipairs(units) do
		if WW.WispStatus(u) then Check("wisp", u, now) end
	end
end
