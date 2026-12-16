-- Trailnotes Wisp Watch: sharing spots with other Wisp Watch players.
--   Transport: addon messages (prefix "TNWisp"), never visible chat. Sent over a hidden custom channel ("TNWispNet", joined a few
--   seconds after login, kept out of every chat window and its join / leave notices filtered), plus GUILD and PARTY / RAID when
--   you are in one. A message carries only: protocol version, map id, x, y (1 decimal), the spell id and the subzone name
--   (at most 40 bytes; letters, digits, space and ' - . , ( ) only, no : or |). Protocol 1 (no subzone name) is still accepted.
--   Formats: "2:S:<map>:<x>:<y>:<spell>:<subzone>" (a spot; the sender is its reporter), "2:R" (sync request) and, new in protocol 3,
--   "3:S:<map>:<x>:<y>:<spell>:<subzone>:<reporter>" (a spot passed on, tagged with the player who ORIGINALLY reported it; the
--   reporter is letters, space, ' and - only, 30 bytes at most, or the whole message is rejected) and
--   "3:D:<count>:<hash>:<16 bucket hashes>" (a digest of every spot the sender knows). No free text, no player name of the sender.
--   Receiving: every message is validated strictly (exact format, number ranges, a map id the game knows) and each sender may send
--   only RATE_MAX messages a minute; the rest is dropped. Spots from others are kept apart from your own, tagged with who reported
--   them, merged when closer than 0.5 map units, and shown as UNCONFIRMED until you trigger the wisp there yourself.
--   Sync (0.1.9): once after login a light request ("2:R") goes out; a peer answers (once a minute at most, after a random delay,
--   by whisper to you only) with up to SYNC_MAX of its OWN spots. Then, about every 15 minutes (a random 12 to 18), a digest goes to
--   the channel and the guild: a count, a hash of all known spot keys and one small hash per bucket of keys. A peer that holds
--   spots in a bucket whose hash differs whispers them to the sender (at most RELAY_PER_PEER, never one the peer was already sent
--   this session, never one the peer reported itself, and a given peer at most once in PEER_COOLDOWN seconds). Spots received from
--   others ARE passed on this way, but always with the original reporter attached, so the reporter list stays honest, and they
--   stay unconfirmed. Your own finds go out under your name. The built-in known places are never sent. Spots that come back with
--   you (or one of your characters) as the reporter are recognised and dropped. Nothing is sent in combat or inside instances.
--   Everything fails quietly: a channel that cannot be joined is retried later, a throttled send is retried, nothing prints
--   (unless the player turned on the optional one-line summary).
local ADDON, WW = ...
local S = {}
WW.Share = S

S.PREFIX = "TNWisp"
S.CHANNEL = "TNWispNet"
S.PROTO = 3            -- spots that carry a reporter, and digests
S.PLAIN_PROTO = 2      -- a spot without a reporter and a sync request keep the format every version understands
S.PROTOS = { [1] = true, [2] = true, [3] = true } -- accepted
S.SEND_GAP = 1.2        -- seconds between two sends (addon messages are throttled)
S.MAX_QUEUE = 60
S.RATE_MAX = 20         -- messages accepted from one sender per minute (N); 0.1.13: lowered from 40
S.RATE_WINDOW = 60
S.MAX_SHARED = 500      -- spots kept from other players
S.MAX_REPORTERS = 20    -- reporter names kept per spot
S.SYNC_MAX = 20         -- own spots sent in one answer
S.SYNC_COOLDOWN = 600   -- own request at most every 10 minutes
S.REPLY_COOLDOWN = 60   -- answer requests at most once a minute (and a given player once in 5 minutes)
S.JOIN_DELAYS = { 12, 40, 120, 300, 900 } -- seconds after login for each join attempt
S.MAX_MSG = 140
S.REPORTER_MAX = 30     -- bytes of the original reporter's name in a passed-on spot
S.DIGEST_EVERY = 900    -- a digest about every 15 minutes ...
S.DIGEST_JITTER = 0.2   -- ... give or take 20 percent, so players do not all send at once
S.DIGEST_FIRST = { 60, 120 } -- the first digest this long after the channel is joined
S.BUSY_RETRY = { 60, 90 }    -- in combat or in an instance: look again after this long
S.PEER_COOLDOWN = 600   -- one digest answered per peer per 10 minutes
S.RELAY_PER_PEER = 20   -- spots handed to one peer in one answer
S.SYNC_HOURLY = 120     -- spots sent in answers in one hour, all peers together
S.RELAY_IN_MAX = 30     -- passed-on spots accepted from one sender per 15 minutes; 0.1.13: lowered from 60
-- 0.1.13: stricter receiving
S.NEW_PER_SENDER = 5     -- NEW direct spots accepted from one sender (by NameKey) per NEW_WINDOW
S.NEW_WINDOW = 3600
S.NEW_RELAY_PER_SENDER = 10 -- NEW passed-on spots accepted from one relaying sender per NEW_WINDOW
S.NEW_PER_REPORTER_IN = 5   -- NEW spots accepted per ORIGINAL reporter (when passed on) per NEW_WINDOW, whichever sender passes them on
S.MAX_PER_REPORTER = 25  -- spots kept that name one reporter
S.RELAY_IN_WINDOW = 900
S.MAX_PEERS = 60        -- peers remembered for this session
S.MAX_SENT_KEYS = 600   -- spot keys remembered per peer (what was already sent to it)
S.MAX_PENDING = 20      -- answers waiting for their turn
S.BUCKETS = 16
S.NOTIFY_DELAY = 5      -- seconds the optional chat line waits to sum up one batch
S.WHISPER_MAX_AGE = 45  -- 0.1.11: a queued whisper older than this is dropped (the peer may be offline by then)
S.PENDING_MAX_AGE = 45  -- ... and a waiting digest answer older than this is dropped
S.HEARD_WINDOW = 120    -- ... a peer we have not heard from for this long is not whispered
S.OFFLINE_FOR = 600     -- ... a peer that was not found is left alone for this long (or until it is heard again)
S.WHISPER_TRACK = 10    -- ... the "no player named" line is hidden for a name we addon-whispered in the last 10 seconds

S.queue = {}
S.rate = {}
S.stats = { received = 0, accepted = 0, dropped = 0, invalid = 0, sent = 0, throttled = 0, requests = 0, replies = 0,
	digestsSent = 0, digestsRecv = 0, inSync = 0, cooldown = 0, passedOut = 0, passedIn = 0, echoes = 0 }
S.rateSeen = 0
S.peers = {}        -- [name key] = { sent = { [spot key] = true }, nSent, digestAt, lastSeen, inSync }
S.pending = {}      -- digests waiting for an answer: { sender, buckets }
S.sentLog = {}      -- times of spots sent in answers (hourly cap)
S.relayIn = {}      -- [name key] = { t0, n }
S.newIn = {}        -- 0.1.13: [name key] = { t0, n } new spots per sender
S.newRelayIn = {}   -- 0.1.13: [name key] = { t0, n } new passed-on spots per relaying sender
S.newRepIn = {}     -- 0.1.13: [name key] = { t0, n } new spots per original reporter
S.notifyCount = 0
S.whispered = {}    -- [name key] = time we last addon-whispered that name
S.offline = {}      -- [name key] = time the game said that player is not playing
S.stats.stale = 0; S.stats.offlineHidden = 0

local function After(sec, fn)
	if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(sec, fn) else pcall(fn) end
end

-- messages ------------------------------------------------------------------------------------------------------------------------
-- without a reporter: the protocol 2 form (the sender is the reporter; every version reads it). With one: protocol 3.
function S.Encode(map, x, y, spell, sub, reporter)
	if reporter then
		return string.format("%d:S:%d:%.1f:%.1f:%d:%s:%s", S.PROTO, map, x, y, tonumber(spell) or 0, WW.CleanSub(sub) or "", reporter)
	end
	return string.format("%d:S:%d:%.1f:%.1f:%d:%s", S.PLAIN_PROTO, map, x, y, tonumber(spell) or 0, WW.CleanSub(sub) or "")
end
-- a reporter name from another player: first and last name letters, spaces, ' and - (realm suffix), nothing else
function S.ValidReporter(r)
	if type(r) ~= "string" or r == "" or #r > S.REPORTER_MAX then return false end
	if r:match("^[ %-']") or r:match("[ %-']$") or r:find("  ", 1, true) then return false end
	if r:find("[^%a '%-\128-\255]") then return false end
	return true
end
local function MapOk(map)
	local CM = _G.C_Map
	if type(CM) ~= "table" or type(CM.GetMapInfo) ~= "function" then return true end -- nothing to check it with: range check only
	local ok, info = pcall(CM.GetMapInfo, map)
	if not ok or type(info) ~= "table" then return false end
	local mt = tonumber(info.mapType)
	if mt and mt <= 2 then return false end -- cosmic / world / continent: a wisp spot is never there
	return true
end
-- -> nil (invalid) or { kind = "S", proto, map, x, y, spell, sub, reporter } or { kind = "R", proto } or { kind = "D", n, h, b }
function S.Validate(text)
	if type(text) ~= "string" or #text > S.MAX_MSG or text == "" then return nil end
	if text:find("[%c|]") then return nil end
	local p, kind, rest = text:match("^(%d+):(%u):?(.*)$")
	p = tonumber(p)
	if not (p and S.PROTOS[p]) then return nil end
	if kind == "R" then
		if rest ~= "" then return nil end
		return { kind = "R", proto = p }
	elseif kind == "D" then
		if p < 3 then return nil end
		local n, h, b = rest:match("^(%d%d?%d?%d?%d?):([0-9a-f]+):([0-9a-f]+)$")
		if not n or #h ~= 6 or #b ~= S.BUCKETS * 3 then return nil end
		local out = { kind = "D", proto = p, n = tonumber(n), h = tonumber(h, 16), b = {} }
		for i = 0, S.BUCKETS - 1 do out.b[i] = tonumber(b:sub(i * 3 + 1, i * 3 + 3), 16) end
		return out
	elseif kind == "S" then
		local m, x, y, sp, sub, reporter
		if p == 1 then
			m, x, y, sp = rest:match("^(%d%d?%d?%d?):(%d%d?%d?%.%d):(%d%d?%d?%.%d):(%d%d?%d?%d?%d?%d?%d?)$")
			sub = ""
		elseif p == 2 then
			m, x, y, sp, sub = rest:match("^(%d%d?%d?%d?):(%d%d?%d?%.%d):(%d%d?%d?%.%d):(%d%d?%d?%d?%d?%d?%d?):([^:]*)$")
		else -- protocol 3: the reporter is optional
			m, x, y, sp, sub, reporter = rest:match("^(%d%d?%d?%d?):(%d%d?%d?%.%d):(%d%d?%d?%.%d):(%d%d?%d?%d?%d?%d?%d?):([^:]*):([^:]*)$")
			if not m then m, x, y, sp, sub = rest:match("^(%d%d?%d?%d?):(%d%d?%d?%.%d):(%d%d?%d?%.%d):(%d%d?%d?%d?%d?%d?%d?):([^:]*)$") end
			if reporter == "" then return nil end
		end
		if reporter and not S.ValidReporter(reporter) then return nil end
		if not m then return nil end
		m, x, y, sp = tonumber(m), tonumber(x), tonumber(y), tonumber(sp)
		if not (m and x and y and sp) then return nil end
		if m < 1 or m > 9999 then return nil end
		if x < 0 or x > 100 or y < 0 or y > 100 or (x == 0 and y == 0) then return nil end
		if sp < 0 or sp > 9999999 then return nil end
		-- 0.1.13: only the wisp buff (or another id this addon recorded for it), or 0, which every version sends when the id could not be read
		if sp ~= 0 and not (WW.KnownSpell and WW.KnownSpell(sp)) and sp ~= WW.KNOWN_SPELL then return nil end
		local clean = WW.ValidSub(sub)
		if clean == nil then return nil end
		if not MapOk(m) then return nil end
		return { kind = "S", proto = p, map = m, x = x, y = y, spell = sp, sub = (clean ~= "") and clean or nil, reporter = reporter }
	end
	return nil
end

-- who -----------------------------------------------------------------------------------------------------------------------------
-- 0.1.7: WoW Forever characters have a first AND a last name ("Bow Vyne"): UnitName("player") gives "Bow" and "Vyne", while the
-- sender of an addon message arrives as the full "Bow Vyne". Comparing the first name alone therefore failed and a player's own
-- broadcast came back as a shared spot. Names are compared in full, without a "-Realm" suffix, case and repeated spaces ignored.
local function RealmNames()
	local out = {}
	for _, f in ipairs({ _G.GetRealmName, _G.GetNormalizedRealmName }) do
		if type(f) == "function" then local ok, r = pcall(f); if ok and type(r) == "string" and r ~= "" then out[#out + 1] = r end end
	end
	return out
end
local function IsRealm(s)
	if type(s) ~= "string" then return false end
	local k = s:lower():gsub("%s+", "")
	for _, r in ipairs(RealmNames()) do if k == r:lower():gsub("%s+", "") then return true end end
	return false
end
local function Call2(f, ...)
	if type(f) ~= "function" then return nil, nil end
	local ok, a, b = pcall(f, ...)
	if not ok then return nil, nil end
	return WW.Str(a), WW.Str(b)
end
-- the player's full name: "First Surname" on Forever, the plain name elsewhere
function S.MyName()
	local n, s2 = Call2(_G.UnitName, "player")
	if not n or n == "" then return nil end
	if n:find(" ", 1, true) then return n end -- older builds gave the whole name in the first value
	if s2 and s2 ~= "" and not IsRealm(s2) then return n .. " " .. s2 end
	local f, r = Call2(_G.UnitFullName, "player")
	if f == n and r and r ~= "" and not IsRealm(r) then return n .. " " .. r end
	local g = Call2(_G.GetUnitName, "player", false)
	if g and g ~= n and g:sub(1, #n) == n and g:find(" ", 1, true) then return g end
	return n
end
-- comparison key: no realm suffix, lower case, single spaces
function S.NameKey(name)
	if type(name) ~= "string" then return nil end
	local n = name
	local base, realm = n:match("^(.-)%-(.+)$")
	if base and realm and base ~= "" then n = base end
	if _G.Ambiguate then local ok, v = pcall(_G.Ambiguate, n, "none"); if ok and type(v) == "string" then n = v end end
	n = n:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if n == "" then return nil end
	return n
end
local function FirstKey(key) return key and key:match("^(%S+)") or nil end

-- the characters of this account that have run the addon: [full name key] = first name (as remembered)
function S.OwnChars()
	local d = WW.DB()
	if type(d.ownChars) ~= "table" then d.ownChars = {} end
	return d.ownChars
end
-- remember the current character (called at load)
function S.RememberSelf()
	local full = S.MyName()
	local key = S.NameKey(full)
	if not key then return nil end
	local first = Call2(_G.UnitName, "player")
	S.OwnChars()[key] = FirstKey(S.NameKey(first) or key) or true
	return key
end
-- is this sender the player, or another character of the same account that has run the addon here?
function S.IsSelf(sender)
	local k = S.NameKey(sender)
	if not k then return false end
	local me = S.NameKey(S.MyName())
	if me and k == me then return true end
	local own = S.OwnChars()
	if own[k] then return true end
	local first = S.NameKey(Call2(_G.UnitName, "player"))
	if first and not k:find(" ", 1, true) and k == first then return true end
	return false
end

-- clean up shared spots that only this account reported (self-echoes saved before 0.1.7). Runs in the game at load.
-- A reporter is "ours" when it is one of our remembered characters, or (older data) is the first name of one of them.
function S.CleanupSelf()
	local list = S.List()
	local own = S.OwnChars()
	local me = S.NameKey(S.MyName())
	local firsts = {}
	for key, f in pairs(own) do
		if type(f) == "string" then firsts[f] = true end
		local fk = FirstKey(key); if fk then firsts[fk] = true end
	end
	if me then local fk = FirstKey(me); if fk then firsts[fk] = true end end
	local function ours(name)
		local k = S.NameKey(name)
		if not k then return false end
		if own[k] or (me and k == me) then return true end
		if not k:find(" ", 1, true) and firsts[k] then return true end -- "Bow" from an own find/echo saved before full names
		return false
	end
	local removed, changed = 0, false
	for i = #list, 1, -1 do
		local s = list[i]
		if type(s) == "table" and type(s.by) == "table" then
			local left, mine = 0, 0
			for name in pairs(s.by) do if ours(name) then s.by[name] = nil; mine = mine + 1 else left = left + 1 end end
			if mine > 0 then
				changed = true
				s.n = left
				if left == 0 then table.remove(list, i); removed = removed + 1 end
			end
		end
	end
	if changed then S.QueueRefresh() end
	return removed
end

function S.List() return WW.DB().shared end
-- the shared spot that is the same spot as e (map + subzone name, or within NEAR when a name is missing)
function S.NearestShared(e)
	if not (e and e.map) then return nil end
	for _, s in ipairs(S.List()) do
		if WW.SameSpot(s, e) then return s end
	end
	return nil
end
function S.ReporterCount(s)
	local n = 0
	for _ in pairs(s.by or {}) do n = n + 1 end
	return math.max(n, tonumber(s.n) or 0)
end
-- 0.1.16: the reporter who reported the spot first (earliest time; ties by name), and the others
function S.OriginalReporter(s)
	local best, bt
	for name, t in pairs(s.by or {}) do
		t = tonumber(t) or 0
		if not best or t < bt or (t == bt and name < best) then best, bt = name, t end
	end
	return best
end
function S.ReporterNames(s)
	local out = {}
	for name in pairs(s.by or {}) do out[#out + 1] = name end
	table.sort(out)
	return out
end
local function Oldest(list, pred)
	local oi, ot
	for i, s in ipairs(list) do
		if pred(s) then
			local t = s.last or 0
			if not ot or t < ot then oi, ot = i, t end
		end
	end
	return oi
end
local function Single(s) return S.ReporterCount(s) <= 1 end
-- 0.1.13: a full list drops the oldest spot that only one player reported; only when every spot was confirmed by several is the
-- oldest of those dropped
local function Evict(list)
	while #list > S.MAX_SHARED do
		local oi = Oldest(list, Single) or Oldest(list, function() return true end)
		table.remove(list, oi or 1)
	end
end
local function RepKey(name) return S.NameKey(name) or tostring(name):lower() end
-- 0.1.13: how many kept spots name this reporter
function S.SpotsOfReporter(name, except)
	local key, n = RepKey(name), 0
	for _, s in ipairs(S.List()) do
		if s ~= except and type(s.by) == "table" then
			for other in pairs(s.by) do if RepKey(other) == key then n = n + 1; break end end
		end
	end
	return n
end
-- 0.1.13: a reporter at the cap loses its OWN oldest spot: first one only it reported, else the oldest it is part of (the spot
-- survives for the other reporters unless it was the only one)
local function CapReporter(name, except)
	local list = S.List()
	local key = RepKey(name)
	local function has(s)
		if s == except or type(s.by) ~= "table" then return false end
		for other in pairs(s.by) do if RepKey(other) == key then return true end end
		return false
	end
	while S.SpotsOfReporter(name, except) >= S.MAX_PER_REPORTER do
		local oi = Oldest(list, function(s) return has(s) and Single(s) end) or Oldest(list, has)
		if not oi then break end
		local s = list[oi]
		if Single(s) then table.remove(list, oi)
		else
			for other in pairs(s.by) do if RepKey(other) == key then s.by[other] = nil; if type(s.byRealm) == "table" then s.byRealm[other] = nil end; if type(s.byRaw) == "table" then s.byRaw[other] = nil end end end
			s.n = S.ReporterCount(s)
		end
	end
end
-- 0.1.31: the realm of a reporter, kept apart from the name so the name keys stay as they were.
-- direct = the reporter is the sender of the message itself: a sender without "-Realm" is on the player's own realm.
-- A reporter passed on by someone else without "-Realm": its realm is not known, so nothing is stored.
local function RealmOf(reporter, direct)
	if type(reporter) ~= "string" then return nil end
	local _, realm = reporter:match("^(.-)%-(.+)$")
	if realm and realm ~= "" then return realm:sub(1, 40) end
	if not direct then return nil end
	if type(_G.GetRealmName) == "function" then
		local ok, r = pcall(_G.GetRealmName)
		r = ok and WW.Str(r) or nil
		if r and r ~= "" then return r:sub(1, 40) end
	end
	return nil
end
local function NoteRealm(spot, name, realm)
	if not (spot and realm) then return end
	if type(spot.byRealm) ~= "table" then spot.byRealm = {} end
	spot.byRealm[name] = realm
end
-- 0.1.32: the reporter string exactly as it was received (the addon-message sender, or the reporter named in a passed-on spot),
-- kept apart from the name key. Used for the whisper, so the whisper uses the received bytes and never a rebuilt name.
local function NoteRaw(spot, name, raw)
	if not (spot and type(raw) == "string" and raw ~= "") then return end
	if type(spot.byRaw) ~= "table" then spot.byRaw = {} end
	spot.byRaw[name] = raw:sub(1, 80)
end
function S.RawOfReporter(name)
	if type(name) ~= "string" then return nil end
	for _, s in ipairs(S.List()) do
		local r = type(s.byRaw) == "table" and s.byRaw[name]
		if type(r) == "string" and r ~= "" then return r end
	end
	return nil
end
-- the realm stored for a reporter name, from any shared spot that has it (nil for shares from before 0.1.31)
function S.RealmOfReporter(name)
	if type(name) ~= "string" then return nil end
	for _, s in ipairs(S.List()) do
		local r = type(s.byRealm) == "table" and s.byRealm[name]
		if type(r) == "string" and r ~= "" then return r end
	end
	return nil
end
function S.AddShared(sender, v, direct)
	local list = S.List()
	local name = (type(sender) == "string" and ((sender:match("^(.-)%-.+$")) or sender)) or tostring(sender)
	name = tostring(name):sub(1, 40)
	local realm = RealmOf(sender, direct)
	local raw = type(sender) == "string" and sender or nil
	local now = WW.Epoch()
	local hit
	for _, s in ipairs(list) do
		if WW.SameSpot(s, v, WW.MERGE) then hit = s; break end
	end
	if hit then
		hit.last = now
		hit.by = hit.by or {}
		if not hit.by[name] then
			if S.ReporterCount(hit) < S.MAX_REPORTERS then
				CapReporter(name, hit) -- 0.1.13: confirming one more spot also counts toward the reporter's cap
				hit.by[name] = now; hit.n = S.ReporterCount(hit)
				NoteRealm(hit, name, realm) -- 0.1.31
				NoteRaw(hit, name, raw) -- 0.1.32
			end
		else hit.by[name] = now; NoteRealm(hit, name, realm); NoteRaw(hit, name, raw) end
		if (not hit.spell or hit.spell == 0) and v.spell and v.spell > 0 then hit.spell = v.spell end
		if not hit.sub and v.sub then hit.sub = v.sub end -- the first coordinates stay; a name that was missing is filled in
	else
		CapReporter(name) -- 0.1.13
		local e = { map = v.map, x = v.x, y = v.y, spell = v.spell, sub = v.sub, first = now, last = now, by = { [name] = now }, n = 1 }
		NoteRealm(e, name, realm) -- 0.1.31
		NoteRaw(e, name, raw) -- 0.1.32
		list[#list + 1] = e
		Evict(list)
	end
	S.QueueRefresh()
	return hit == nil
end
function S.Remove(spot)
	local list = S.List()
	for i, s in ipairs(list) do if s == spot then table.remove(list, i); S.QueueRefresh(); return true end end
	return false
end
function S.ClearShared()
	local list = S.List()
	for i = #list, 1, -1 do list[i] = nil end
	S.QueueRefresh()
end
function S.QueueRefresh()
	if S.refreshPending then return end
	S.refreshPending = true
	After(0.5, function()
		S.refreshPending = false
		if WW.UI and WW.UI.Refresh then pcall(WW.UI.Refresh) end
		if WW.Pins and WW.Pins.Refresh then pcall(WW.Pins.Refresh, WW.Pins) end
	end)
end

-- 0.1.14: ignore a player ----------------------------------------------------------------------------------------------
-- The saved list is WW.DB().ignored: [NameKey] = the name as shown. An ignored player can no longer send anything this addon
-- reads, and spots that carry that player as a reporter are dropped, whoever passes them on.
function S.IgnoredList() return WW.DB().ignored end
function S.IsIgnored(name)
	local k = S.NameKey(name)
	return (k and S.IgnoredList()[k]) and true or false
end
function S.IgnoredNames()
	local out = {}
	for _, n in pairs(S.IgnoredList()) do out[#out + 1] = tostring(n) end
	table.sort(out, function(a, b) return a:lower() < b:lower() end)
	return out
end
local function StripRealm(name)
	name = tostring(name or "")
	return (name:match("^(.-)%-.+$")) or name
end
-- ignore `name`: spots where it is the only reporter are removed, its name is taken off spots that others reported too.
-- -> ok, spots removed, spots it was taken off
function S.Ignore(name)
	if type(name) ~= "string" then return false end
	name = StripRealm(name:gsub("^%s+", ""):gsub("%s+$", "")):sub(1, 40)
	local key = S.NameKey(name)
	if not key or not S.ValidReporter(name) then return false end
	if S.IsSelf(name) then return false, "self" end
	S.IgnoredList()[key] = name
	local list, removed, changed = S.List(), 0, 0
	for i = #list, 1, -1 do
		local s = list[i]
		if type(s) == "table" and type(s.by) == "table" then
			local hit = false
			for other in pairs(s.by) do if S.NameKey(other) == key then s.by[other] = nil; if type(s.byRealm) == "table" then s.byRealm[other] = nil end; if type(s.byRaw) == "table" then s.byRaw[other] = nil end; hit = true end end
			if hit then
				local left = 0
				for _ in pairs(s.by) do left = left + 1 end
				s.n = left
				if left == 0 then table.remove(list, i); removed = removed + 1 else changed = changed + 1 end
			end
		end
	end
	S.QueueRefresh()
	return true, removed, changed
end
function S.Unignore(name)
	local key = S.NameKey(StripRealm(tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")))
	local list = S.IgnoredList()
	if not key or not list[key] then return false end
	local shown = list[key]
	list[key] = nil
	return true, shown
end

-- incoming -----------------------------------------------------------------------------------------------------------------------
local function RateOk(sender, now)
	local key = S.NameKey(sender) or sender
	local r = S.rate[key]
	if not r or now - r.t0 >= S.RATE_WINDOW then r = { t0 = now, n = 0 }; S.rate[key] = r end
	r.n = r.n + 1
	if r.n > S.RATE_MAX then return false end
	-- forget old senders now and then (the table must not grow forever)
	S.rateSeen = S.rateSeen + 1
	if S.rateSeen >= 200 then
		S.rateSeen = 0
		for k, v in pairs(S.rate) do if now - v.t0 >= S.RATE_WINDOW * 2 then S.rate[k] = nil end end
	end
	return true
end
local function RelayInOk(sender, now)
	local key = S.NameKey(sender) or sender
	local r = S.relayIn[key]
	if not r or now - r.t0 >= S.RELAY_IN_WINDOW then r = { t0 = now, n = 0 }; S.relayIn[key] = r end
	r.n = r.n + 1
	return r.n <= S.RELAY_IN_MAX
end
-- 0.1.13: counters of NEW spots in the last NEW_WINDOW. Peek does not count; Take counts one.
local function WindowPeek(tbl, key, now, max)
	local r = tbl[key]
	if not r or now - r.t0 >= S.NEW_WINDOW then return true end
	return r.n < max
end
local function WindowTake(tbl, key, now)
	local r = tbl[key]
	if not r or now - r.t0 >= S.NEW_WINDOW then r = { t0 = now, n = 0 }; tbl[key] = r end
	r.n = r.n + 1
	for k, v in pairs(tbl) do if now - v.t0 >= S.NEW_WINDOW * 2 then tbl[k] = nil end end
end
function S.IsNewSpot(v)
	for _, s in ipairs(S.List()) do if WW.SameSpot(s, v, WW.MERGE) then return false end end
	return true
end
-- returns "spot" | "new" (a spot that was new to the list) | "request" | "digest" | nil (dropped / invalid / own echo)
function S.OnAddon(prefix, text, channel, sender, now)
	if prefix ~= S.PREFIX then return nil end
	if not WW.Opt("receive") then return nil end
	prefix, text, sender = WW.Str(prefix), WW.Str(text), WW.Str(sender)
	if not (text and sender) or #sender > 64 then return nil end
	now = now or WW.Now()
	S.stats.received = S.stats.received + 1
	if S.IsSelf(sender) then return nil end
	if S.IsIgnored(sender) then S.stats.ignored = (S.stats.ignored or 0) + 1; return nil end -- 0.1.14
	S.Heard(sender, now)
	if not RateOk(sender, now) then S.stats.dropped = S.stats.dropped + 1; return nil end
	local v = S.Validate(text)
	if not v then S.stats.invalid = S.stats.invalid + 1; return nil end
	if v.kind == "R" then S.stats.requests = S.stats.requests + 1; S.HandleRequest(sender, v.proto); return "request" end
	if v.kind == "D" then S.stats.digestsRecv = S.stats.digestsRecv + 1; S.HandleDigest(sender, v, now); return "digest" end
	local reporter = sender
	local passedOn = false
	if v.reporter then
		-- a spot passed on by someone else: tagged with the player who reported it first
		if S.IsSelf(v.reporter) then S.stats.echoes = S.stats.echoes + 1; return nil end -- one of ours coming back: never kept
		if S.IsIgnored(v.reporter) then S.stats.ignored = (S.stats.ignored or 0) + 1; return nil end -- 0.1.14: an ignored reporter, whoever passes it on
		if not RelayInOk(sender, now) then S.stats.dropped = S.stats.dropped + 1; return nil end
		reporter = v.reporter
		passedOn = true
		S.stats.passedIn = S.stats.passedIn + 1
	end
	-- 0.1.13: new spots are capped per sender (and per original reporter); updates to spots already kept stay cheap
	if S.IsNewSpot(v) then
		local sk = S.NameKey(sender) or sender
		local ok = true
		if passedOn then
			local rk = S.NameKey(reporter) or reporter
			ok = WindowPeek(S.newRelayIn, sk, now, S.NEW_RELAY_PER_SENDER) and WindowPeek(S.newRepIn, rk, now, S.NEW_PER_REPORTER_IN)
			if ok then WindowTake(S.newRelayIn, sk, now); WindowTake(S.newRepIn, rk, now) end
		else
			ok = WindowPeek(S.newIn, sk, now, S.NEW_PER_SENDER)
			if ok then WindowTake(S.newIn, sk, now) end
		end
		if not ok then S.stats.dropped = S.stats.dropped + 1; return nil end
	end
	S.stats.accepted = S.stats.accepted + 1
	local isNew = S.AddShared(reporter, v, not passedOn)
	if not passedOn and S.ApplyHeardRuleset then -- 0.1.33: the sender's ruleset tag, only for a spot the sender reported itself
		local nm = (type(sender) == "string" and ((sender:match("^(.-)%-.+$")) or sender)) or nil
		for _, sp in ipairs(S.List()) do
			if nm and type(sp.by) == "table" and sp.by[nm] and WW.SameSpot(sp, v, WW.MERGE) then S.ApplyHeardRuleset(sp, sender, now); break end
		end
	end -- 0.1.31: only a direct sender without a realm is known to be on our realm
	if isNew then S.NoteNew() end
	return isNew and "new" or "spot"
end

-- outgoing ---------------------------------------------------------------------------------------------------------------------
local function ChannelId()
	if type(_G.GetChannelName) ~= "function" then return nil end
	local ok, id = pcall(_G.GetChannelName, S.CHANNEL)
	id = ok and WW.Num(id) or nil
	if id and id > 0 then return id end
	return nil
end
S.ChannelId = ChannelId
local function InGuild() return type(_G.IsInGuild) == "function" and _G.IsInGuild() and true or false end
local function GroupType()
	if type(_G.IsInRaid) == "function" and _G.IsInRaid() then return "RAID" end
	if type(_G.IsInGroup) == "function" and _G.IsInGroup() then return "PARTY" end
	return nil
end
function S.Targets()
	local t = {}
	local id = ChannelId(); if id then t[#t + 1] = { "CHANNEL", id } end
	if InGuild() then t[#t + 1] = { "GUILD" } end
	local g = GroupType(); if g then t[#t + 1] = { g } end
	return t
end
function S.Enqueue(text, chatType, target)
	local q = S.queue
	if chatType == "WHISPER" and not S.PeerReachable(target) then S.stats.stale = S.stats.stale + 1; return end
	q[#q + 1] = { text = text, chatType = chatType, target = target, tries = 0, at = WW.Now() }
	while #q > S.MAX_QUEUE do table.remove(q, 1); S.stats.dropped = S.stats.dropped + 1 end
	S.StartPump()
end
function S.Broadcast(e)
	if not WW.Opt("share") then return 0 end
	if not (e and e.map and e.x and e.y) then return 0 end
	local text = S.Encode(e.map, e.x, e.y, e.spell, e.sub)
	local n = 0
	for _, t in ipairs(S.Targets()) do
		S.Enqueue(text, t[1], t[2]); n = n + 1
		if S.SendRuleset then S.SendRuleset(t[1], t[2]) end -- 0.1.33
	end
	return n
end

local function SendRaw(text, chatType, target)
	local fn = (_G.C_ChatInfo and _G.C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage
	if type(fn) ~= "function" then return false, "nofn" end
	local ok, res = pcall(fn, S.PREFIX, text, chatType, target)
	if not ok then return false, "error" end
	if res == nil or res == true then return true end
	if type(res) == "number" then
		if res == 0 then return true end
		if res == 3 or res == 8 then return false, "throttle" end -- AddonMessageThrottle / ChannelThrottle
		return false, "drop"
	end
	return true
end
function S.Pump(dt)
	S.acc = (S.acc or 0) + (dt or 0)
	if S.acc < (S.gap or S.SEND_GAP) then return end
	S.acc = 0
	S.gap = S.SEND_GAP
	local item = S.queue[1]
	if not item then S.StopPump(); return end
	if item.chatType == "WHISPER" and ((item.at and WW.Now() - item.at > S.WHISPER_MAX_AGE) or not S.PeerReachable(item.target)) then
		table.remove(S.queue, 1); S.stats.stale = S.stats.stale + 1; return -- 0.1.11: too old, or the peer is offline / not heard from lately
	end
	if item.chatType == "WHISPER" then S.NoteWhisper(item.target) end
	local ok, why = SendRaw(item.text, item.chatType, item.target)
	if ok then
		table.remove(S.queue, 1); S.stats.sent = S.stats.sent + 1
	elseif why == "throttle" and item.tries < 3 then
		item.tries = item.tries + 1; S.stats.throttled = S.stats.throttled + 1
		S.gap = S.SEND_GAP * 4 -- back off, try the same message again
	else
		table.remove(S.queue, 1); S.stats.dropped = S.stats.dropped + 1
	end
end
function S.StartPump()
	if S.pumping or not S.driver then return end
	S.pumping = true
	S.driver:SetScript("OnUpdate", function(_, dt) S.Pump(dt) end)
end
function S.StopPump()
	S.pumping = false
	if S.driver then S.driver:SetScript("OnUpdate", nil) end
end

-- sync -------------------------------------------------------------------------------------------------------------------------
function S.OwnSpots(limit)
	local out = {}
	for _, e in ipairs(WW.DB().log) do -- newest first
		if not e.test and e.map and e.x and e.y then
			local dup = false
			for _, o in ipairs(out) do if WW.SameSpot(o, e, WW.MERGE) then dup = true; break end end
			if not dup then out[#out + 1] = e end
			if #out >= (limit or S.SYNC_MAX) then break end
		end
	end
	return out
end
function S.HandleRequest(sender, proto)
	if not WW.Opt("share") then return end
	local now = WW.Now()
	if S.lastReply and now - S.lastReply < S.REPLY_COOLDOWN then return end
	S.replied = S.replied or {}
	local key = S.NameKey(sender) or sender
	if S.replied[key] and now - S.replied[key] < 300 then return end
	if #WW.DB().log == 0 and not (proto and proto >= 3 and #S.List() > 0) then return end
	S.lastReply = now
	S.replied[key] = now
	After(2 + math.random() * 6, function()
		if not WW.Opt("share") then return end
		if not S.PeerReachable(sender) then return end -- 0.1.11
		if proto and proto >= 3 then S.SendMissing(sender, nil, S.SYNC_MAX); return end
		-- a protocol 1 or 2 asker cannot read a reporter tag: it gets only my own spots, which carry my name by themselves
		local st = S.Peer(sender)
		local n = 0
		for _, e in ipairs(S.OwnSpots(S.SYNC_MAX)) do
			S.Enqueue(S.Encode(e.map, e.x, e.y, e.spell, e.sub), "WHISPER", sender); n = n + 1
			local k = S.SpotKey(e); if k then S.MarkSent(st, k) end
		end
		if n > 0 and S.SendRuleset then S.SendRuleset("WHISPER", sender) end -- 0.1.33
		S.stats.replies = S.stats.replies + n
	end)
end
function S.RequestSync()
	if not WW.Opt("receive") then return false end
	local now = WW.Now()
	if S.lastRequest and now - S.lastRequest < S.SYNC_COOLDOWN then return false end
	local sent = false
	for _, t in ipairs(S.Targets()) do
		if t[1] == "CHANNEL" or t[1] == "GUILD" then S.Enqueue(string.format("%d:R", S.PROTO), t[1], t[2]); sent = true end
	end
	if sent then S.lastRequest = now end
	return sent
end

-- digest and relay (0.1.9) ----------------------------------------------------------------------------------------------------
-- A spot's key: map + subzone name (letters only, lower case), or map + a 2 x 2 map unit cell when it has no name.
function S.SpotKey(e)
	if type(e) ~= "table" or not e.map then return nil end
	local sk = WW.SubKey(e.sub)
	if sk then return e.map .. ":" .. sk end
	if not (e.x and e.y) then return nil end
	return string.format("%d:#%d,%d", e.map, math.floor(e.x / 2), math.floor(e.y / 2))
end
local HMOD = 16777213 -- a prime below 2^24: every hash stays small enough for exact arithmetic and %x formatting
function S.KeyHash(key)
	local h = 7
	for i = 1, #key do h = (h * 131 + key:byte(i)) % HMOD end
	return h
end
local function BucketOf(h) return math.floor(h / 4096) % S.BUCKETS end
-- every spot this player knows (own finds and what others reported), one per key. Never the built-in known places.
-- -> { [key] = { key, h, own = entry | nil, shared = spot | nil, ord } }
function S.Universe()
	local u = {}
	for i, e in ipairs(WW.DB().log) do -- newest first
		if not e.test and e.map and e.x and e.y then
			local k = S.SpotKey(e)
			if k and not u[k] then u[k] = { key = k, h = S.KeyHash(k), own = e, ord = i } end
		end
	end
	for _, sp in ipairs(S.List()) do
		local k = type(sp) == "table" and S.SpotKey(sp)
		if k and not u[k] and sp.x and sp.y then u[k] = { key = k, h = S.KeyHash(k), shared = sp, ord = 1000000 - (sp.last or 0) } end
	end
	return u
end
-- -> { n, h, b = { [0..15] }, cnt = { [0..15] } }
function S.Digest()
	local d = { n = 0, h = 0, b = {}, cnt = {} }
	for i = 0, S.BUCKETS - 1 do d.b[i] = 0; d.cnt[i] = 0 end
	for _, it in pairs(S.Universe()) do
		local b = BucketOf(it.h)
		d.n = d.n + 1
		d.h = (d.h + it.h) % 16777216
		d.b[b] = (d.b[b] + it.h % 4096) % 4096
		d.cnt[b] = d.cnt[b] + 1
	end
	return d
end
function S.EncodeDigest(d)
	local parts = {}
	for i = 0, S.BUCKETS - 1 do parts[#parts + 1] = string.format("%03x", d.b[i]) end
	return string.format("%d:D:%d:%06x:%s", S.PROTO, math.min(d.n, 99999), d.h, table.concat(parts))
end

-- what was already sent to whom (this session)
function S.Peer(name, now)
	local key = S.NameKey(name) or tostring(name)
	local p = S.peers[key]
	if not p then
		local count = 0
		for _ in pairs(S.peers) do count = count + 1 end
		if count >= S.MAX_PEERS then
			local ok, ot
			for k, v in pairs(S.peers) do if not ot or (v.lastSeen or 0) < ot then ok, ot = k, v.lastSeen or 0 end end
			if ok then S.peers[ok] = nil end
		end
		p = { sent = {}, nSent = 0, lastSeen = now or WW.Now() }
		S.peers[key] = p
	end
	p.key = key
	if now then p.lastSeen = now end
	return p
end
function S.MarkSent(peer, key)
	if peer.sent[key] then return end
	if peer.nSent >= S.MAX_SENT_KEYS then peer.sent = {}; peer.nSent = 0 end -- a very old session: start the memory again
	peer.sent[key] = true; peer.nSent = peer.nSent + 1
end
-- spots sent in answers during the last hour
local function SyncBudget(now)
	local log = S.sentLog
	while log[1] and now - log[1] >= 3600 do table.remove(log, 1) end
	return S.SYNC_HOURLY - #log
end
-- the original reporter to tag a passed-on spot with: the earliest one, never the receiver itself
local function PickReporter(sp, peerKey)
	local best, bt
	for name, t in pairs(sp.by or {}) do
		local k = S.NameKey(name)
		if k and k ~= peerKey and S.ValidReporter(name) and not S.IsSelf(name) then
			t = tonumber(t) or 0
			if not bt or t < bt or (t == bt and name < best) then best, bt = name, t end
		end
	end
	return best
end
-- queue the spots `peer` is probably missing (only those in `buckets` when given): my own finds under my name, spots from others
-- with their original reporter. Never one already sent to this peer, never more than `limit`, never over the hourly cap.
-- -> number of messages queued
function S.SendMissing(peer, buckets, limit)
	if not WW.Opt("share") then return 0 end
	local now = WW.Now()
	local st = S.Peer(peer, now)
	local max = math.min(limit or S.RELAY_PER_PEER, SyncBudget(now))
	if max <= 0 then return 0 end
	local items = {}
	for _, it in pairs(S.Universe()) do
		if not st.sent[it.key] and (not buckets or buckets[BucketOf(it.h)]) then items[#items + 1] = it end
	end
	table.sort(items, function(a, b) if a.ord ~= b.ord then return a.ord < b.ord end return a.key < b.key end)
	local n = 0
	for _, it in ipairs(items) do
		if n >= max then break end
		local text
		if it.own then
			local e = it.own
			text = S.Encode(e.map, e.x, e.y, e.spell, e.sub)
		else
			local sp = it.shared
			local rep = PickReporter(sp, st.key)
			if rep then text = S.Encode(sp.map, sp.x, sp.y, sp.spell, sp.sub, rep) end
		end
		if text and #text <= S.MAX_MSG then
			S.Enqueue(text, "WHISPER", peer)
			if it.own and S.SendRuleset then S.SendRuleset("WHISPER", peer) end -- 0.1.33: my ruleset only with my own spots
			S.MarkSent(st, it.key)
			S.sentLog[#S.sentLog + 1] = now
			n = n + 1
			if it.shared then S.stats.passedOut = S.stats.passedOut + 1 else S.stats.replies = S.stats.replies + 1 end
		else
			S.MarkSent(st, it.key) -- nothing to tag it with (only this peer reported it): do not look at it again
		end
	end
	return n
end

-- combat, an instance or a battleground: nothing is sent and no answer is prepared
function S.Busy()
	if WW.InCombat() then return true end
	if type(_G.IsInInstance) == "function" then
		local ok, inI, kind = pcall(_G.IsInInstance)
		if ok and not WW.Secret(inI) and not WW.Secret(kind) and inI and kind ~= "none" then return true end
	end
	return false
end

-- an incoming digest: compare, and queue an answer when I hold spots in a bucket that differs
function S.HandleDigest(sender, v, now)
	if not WW.Opt("share") then return "off" end
	now = now or WW.Now()
	local st = S.Peer(sender, now)
	if st.digestAt and now - st.digestAt < S.PEER_COOLDOWN then S.stats.cooldown = S.stats.cooldown + 1; return "cooldown" end
	st.digestAt = now
	local mine = S.Digest()
	if mine.n == v.n and mine.h == v.h then st.inSync = now; S.stats.inSync = S.stats.inSync + 1; return "insync" end
	st.inSync = nil
	local diff, any = {}, false
	for i = 0, S.BUCKETS - 1 do
		if mine.b[i] ~= v.b[i] and mine.cnt[i] > 0 then diff[i] = true; any = true end
	end
	if not any then return "nothing" end
	if #S.pending >= S.MAX_PENDING then S.stats.dropped = S.stats.dropped + 1; return "full" end
	S.pending[#S.pending + 1] = { sender = sender, buckets = diff, at = now }
	S.ProcessSoon()
	return "queued"
end
function S.ProcessSoon()
	if S.pendingTimer then return end
	S.pendingTimer = true
	After(1 + math.random() * 3, S.ProcessPending)
end
-- one waiting answer at a time, at most one a minute, never in combat or an instance
function S.ProcessPending()
	S.pendingTimer = false
	local now = WW.Now()
	-- 0.1.11: drop answers that waited too long, or whose peer is offline or was not heard from lately
	while S.pending[1] and ((S.pending[1].at and now - S.pending[1].at > S.PENDING_MAX_AGE) or not S.PeerReachable(S.pending[1].sender)) do
		table.remove(S.pending, 1); S.stats.stale = S.stats.stale + 1
	end
	local item = S.pending[1]
	if not item then return end
	local wait
	if S.Busy() then wait = 30
	elseif S.lastReply and now - S.lastReply < S.REPLY_COOLDOWN then wait = S.REPLY_COOLDOWN - (now - S.lastReply) + 1 end
	if wait then S.pendingTimer = true; After(wait, S.ProcessPending); return end
	table.remove(S.pending, 1)
	S.lastReply = now
	After(2 + math.random() * 6, function() if S.PeerReachable(item.sender) then S.SendMissing(item.sender, item.buckets) end end)
	if S.pending[1] then S.pendingTimer = true; After(S.REPLY_COOLDOWN + 1, S.ProcessPending) end
end

-- the regular digest ------------------------------------------------------------------------------------------------------------------
function S.NextInterval()
	local j = S.DIGEST_JITTER
	return S.DIGEST_EVERY * (1 - j + math.random() * 2 * j)
end
function S.SendDigest()
	if not WW.Opt("receive") then return 0 end
	local text = S.EncodeDigest(S.Digest())
	local n = 0
	for _, t in ipairs(S.Targets()) do
		if t[1] == "CHANNEL" or t[1] == "GUILD" then S.Enqueue(text, t[1], t[2]); n = n + 1 end
	end
	if n > 0 then S.stats.digestsSent = S.stats.digestsSent + 1; S.lastDigest = WW.Now() end
	return n
end
function S.DigestTick()
	if S.Busy() then
		local d = S.BUSY_RETRY[1] + math.random() * (S.BUSY_RETRY[2] - S.BUSY_RETRY[1])
		S.nextDigest = WW.Now() + d
		After(d, S.DigestTick)
		return false
	end
	S.SendDigest()
	local d = S.NextInterval()
	S.nextDigest = WW.Now() + d
	After(d, S.DigestTick)
	return true
end
function S.StartDigests()
	if S.digestsOn then return end
	S.digestsOn = true
	local d = S.DIGEST_FIRST[1] + math.random() * (S.DIGEST_FIRST[2] - S.DIGEST_FIRST[1])
	S.nextDigest = WW.Now() + d
	After(d, S.DigestTick)
end

-- the optional one-line summary (default off): a batch of new spots from other players is one chat line
function S.NoteNew()
	if not WW.Opt("notify") then return end
	S.notifyCount = S.notifyCount + 1
	if S.notifyTimer then return end
	S.notifyTimer = true
	After(S.NOTIFY_DELAY, S.FlushNotify)
end
function S.FlushNotify()
	S.notifyTimer = false
	local n = S.notifyCount
	S.notifyCount = 0
	if n > 0 and WW.Opt("notify") then
		WW.Print("%s", WW.VALUE .. n .. ((n == 1) and " new spot" or " new spots") .. " from other players|r")
	end
	return n
end

-- whispers to peers (0.1.11) ---------------------------------------------------------------------------------------------------------
-- A whisper to a player who is not online prints the yellow system line "No player named '...' is currently playing." Answers are
-- paced and can wait, so a peer may have logged off meanwhile. Rules: the whisper goes to the sender exactly as the game gave it
-- (the full "First Surname", with "-Realm" when it is another realm); queued whispers older than WHISPER_MAX_AGE are dropped; a peer
-- we have not heard from for HEARD_WINDOW is not whispered; a peer the game reported as not playing is left alone until heard again.
function S.Heard(sender, now)
	local key = S.NameKey(sender)
	if not key then return end
	S.heardAt = S.heardAt or {}
	S.heardAt[key] = now or WW.Now()
	S.offline[key] = nil
end
function S.NoteWhisper(target)
	local key = S.NameKey(target)
	if not key then return end
	S.whispered[key] = WW.Now()
	local n = 0
	for k, t in pairs(S.whispered) do n = n + 1; if WW.Now() - t > 60 then S.whispered[k] = nil end end
end
function S.PeerReachable(target)
	local key = S.NameKey(target)
	if not key then return false end
	local now = WW.Now()
	local off = S.offline[key]
	if off and now - off < S.OFFLINE_FOR then return false end
	local heard = S.heardAt and S.heardAt[key]
	if heard and now - heard > S.HEARD_WINDOW then return false end
	return true
end
-- the game said a player is not playing: forget it as a peer for a while and cancel everything queued for it
function S.MarkOffline(name)
	local key = S.NameKey(name)
	if not key then return 0 end
	S.offline[key] = WW.Now()
	local n = 0
	for i = #S.queue, 1, -1 do
		local it = S.queue[i]
		if it.chatType == "WHISPER" and S.NameKey(it.target) == key then table.remove(S.queue, i); n = n + 1 end
	end
	for i = #S.pending, 1, -1 do
		if S.NameKey(S.pending[i].sender) == key then table.remove(S.pending, i); n = n + 1 end
	end
	S.stats.dropped = S.stats.dropped + n
	return n
end
-- CHAT_MSG_SYSTEM filter: hide "No player named 'X' is currently playing." only when X is a name we addon-whispered in the last
-- WHISPER_TRACK seconds. Any other such line (a whisper typed by the player) is shown as usual.
function S.SystemFilter(_, _, msg)
	msg = WW.Str(msg)
	if type(msg) ~= "string" then return false end
	local fmt = _G.ERR_CHAT_PLAYER_NOT_FOUND_S
	local name
	if type(fmt) == "string" and fmt:find("%%s", 1, true) then
		local pat = "^" .. fmt:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("%%%%s", "(.+)") .. "$"
		name = msg:match(pat)
	end
	if not name then name = msg:match("^No player named '(.+)' is currently playing%.$") end
	if not name then return false end
	local key = S.NameKey(name)
	local t = key and S.whispered[key]
	if not t or WW.Now() - t > S.WHISPER_TRACK then return false end
	S.whispered[key] = nil
	S.stats.offlineHidden = S.stats.offlineHidden + 1
	S.MarkOffline(name)
	return true
end
-- the hidden channel ---------------------------------------------------------------------------------------------------------
local function MatchesChannel(...)
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if type(v) == "string" and not WW.Secret(v) and v:lower():find(S.CHANNEL:lower(), 1, true) then return true end
	end
	return false
end
local FILTER_EVENTS = { "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_LIST" }
function S.InstallFilters()
	if S.filtersOn then return end
	local add = _G.ChatFrame_AddMessageEventFilter
	if type(add) ~= "function" then return end
	S.filtersOn = true
	local function filter(_, _, ...) if MatchesChannel(...) then return true end return false end
	for _, ev in ipairs(FILTER_EVENTS) do pcall(add, ev, filter) end
end
function S.HideChannel()
	local remove = _G.ChatFrame_RemoveChannel
	if type(remove) ~= "function" then return end
	local n = tonumber(_G.NUM_CHAT_WINDOWS) or 10
	for i = 1, n do
		local cf = _G["ChatFrame" .. i]
		if cf then pcall(remove, cf, S.CHANNEL) end
	end
end
function S.Wanted() return WW.Opt("share") or WW.Opt("receive") end
function S.TryJoin()
	if not S.Wanted() then return false end
	if ChannelId() then S.HideChannel(); return true end
	if type(_G.JoinChannelByName) ~= "function" then return false end
	pcall(_G.JoinChannelByName, S.CHANNEL)
	-- the game puts a newly joined channel into the chat window a moment later: take it out again
	After(1, S.HideChannel); After(3, S.HideChannel); After(8, S.HideChannel)
	return false
end
function S.Leave()
	if ChannelId() and type(_G.LeaveChannelByName) == "function" then pcall(_G.LeaveChannelByName, S.CHANNEL) end
end
function S.Connect(attempt)
	attempt = attempt or 1
	if not S.Wanted() then return end
	local joined = S.TryJoin()
	After(4, function()
		if ChannelId() then
			S.HideChannel()
			if not S.syncedOnce then S.syncedOnce = true; After(5 + math.random() * 10, function() pcall(S.RequestSync) end); S.StartDigests() end
			return
		end
		local d = S.JOIN_DELAYS[attempt + 1]
		if d then After(d - (S.JOIN_DELAYS[attempt] or 0), function() S.Connect(attempt + 1) end) end
	end)
	return joined
end

function S.Describe()
	local id = ChannelId()
	local st = S.stats
	return string.format("channel %s, %d queued, sent %d, received %d (accepted %d, dropped %d, invalid %d, throttled %d), %d shared spots kept",
		id and ("joined as /" .. id) or "not joined", #S.queue, st.sent, st.received, st.accepted, st.dropped, st.invalid, st.throttled, #S.List())
end

function S.DescribeSync()
	local st = S.stats
	local peers, insync = 0, 0
	for _, p in pairs(S.peers) do peers = peers + 1; if p.inSync then insync = insync + 1 end end
	local nxt = S.nextDigest and math.max(0, math.floor((S.nextDigest - WW.Now()) / 60 + 0.5)) or nil
	return string.format("digests sent %d, received %d (in sync with %d of %d players seen), spots handed on %d own + %d from others, taken in from others %d, own spots coming back ignored %d, answers held back by a cooldown %d, next digest %s",
		st.digestsSent, st.digestsRecv, insync, peers, st.replies, st.passedOut, st.passedIn, st.echoes, st.cooldown,
		nxt and ("in about " .. nxt .. " min") or "not scheduled yet")
end

function S.FirstRunNotice()
	local d = WW.DB()
	if d.noticeShown or not WW.Opt("share") then return end
	d.noticeShown = true
	WW.Print("%s", WW.LABEL .. "Sharing is on:|r " .. WW.VALUE .. "when you find a NEW wisp spot, its map, position and spell id are sent quietly to other Wisp Watch players (a hidden channel, your guild and your group). No free text is sent and nothing appears in chat; players who receive a spot see your character name as its finder, and spots passed on keep the name of the player who found them.|r " .. WW.LABEL .. "Turn it off in Options > AddOns > Trailnotes Wisp Watch, or with /wispwatch share off.|r")
end

local EVENTS = { "CHAT_MSG_ADDON" }
function S:Init()
	if self.inited then return end
	self.inited = true
	self.driver = _G.CreateFrame("Frame")
	local reg = (_G.C_ChatInfo and _G.C_ChatInfo.RegisterAddonMessagePrefix) or _G.RegisterAddonMessagePrefix
	if type(reg) == "function" then pcall(reg, S.PREFIX) end
	local f = _G.CreateFrame("Frame")
	for _, e in ipairs(EVENTS) do WW.SafeRegister(f, e) end
	f:SetScript("OnEvent", function(_, event, ...)
		-- one pcall around everything: in Forever a value can be a secret, and comparing it must never raise an error
		pcall(function(prefix, text, channel, sender)
			if event == "CHAT_MSG_ADDON" and prefix == S.PREFIX then S.OnAddon(prefix, text, channel, sender) end
		end, ...)
	end)
	S.events = f
	S.InstallFilters()
	if type(_G.ChatFrame_AddMessageEventFilter) == "function" then
		pcall(_G.ChatFrame_AddMessageEventFilter, "CHAT_MSG_SYSTEM", function(...) return S.SystemFilter(...) end)
	end
	pcall(S.RememberSelf)   -- 0.1.7
	pcall(S.CleanupSelf)    -- 0.1.7: drop self-echo entries saved before this version
	WW.OnChange(function(k, v)
		if k == "share" or k == "receive" then
			if S.Wanted() then After(1, function() S.Connect(1) end) else S.Leave() end
		end
	end)
	After(S.JOIN_DELAYS[1], function() S.Connect(1) end)
	After(6, S.FirstRunNotice)
end
