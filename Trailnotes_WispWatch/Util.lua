-- Trailnotes Wisp Watch: shared helpers. Standalone: no other addon is needed or used.
-- Secret-value safe (WoW Forever): every unit / aura value is checked with issecretvalue before it is used.
local ADDON, WW = ...
WW = WW or {}

WW.NAME = "Trailnotes Wisp Watch"
WW.SHORT = "Wisp Watch"
WW.VERSION = "0.1.48"
WW.LABEL = "|cffd4a84a" -- Trailnotes brown (labels)
WW.VALUE = "|cff99bfff" -- light blue (values / info)
WW.SHARED = "|cffc08cff" -- violet: spots shared by other players
WW.WARN = "|cffff9a1a"
WW.RESET = "|r"
WW.PASS_TEX = "Interface\\Buttons\\UI-GroupLoot-Pass-Up" -- the forbidden icon (delete)
WW.ICON_TEX = "Interface\\AddOns\\Trailnotes_WispWatch\\Media\\WispWatch" -- W1 icon (Inkwell), 64x64 TGA

-- the buff and the creature ---------------------------------------------------------------------------------------------
WW.WISP_NAME = "Shen'dorei Wisp"
WW.BUFF_NAME = "Ancient Wisdom"
WW.BUFF_SECS = 10 -- 0.1.38: how long the buff lasts (spell data), used only when an aura's end time is readable but its duration is not
WW.KNOWN_SPELL = 1315056 -- "Ancient Wisdom" (added in 1.60.1). A second spell with the same name exists: the name match stays.
WW.BUFF_DURATION = 10
WW.POLL = 1.0           -- not used for scanning any more (dirty units are scanned on the next frame); kept for the doc
WW.FULL_POLL = 4.0      -- seconds between a sweep of every watched unit while the wisp is NOT out
WW.FAST_POLL = 1.5      -- the same while the wisp is out (or not known): a 10 s buff cannot be missed
WW.PERIOD_GAP = 12      -- a buff not seen for this long is a new buff period
WW.ABSENT_SECS = 2      -- seen without the buff for this long = the period ended
WW.MIN_GAP = 5          -- never alert twice within this many seconds when the aura has no readable end time
WW.SAME_PERIOD_SECS = 12 -- after a /reload: a buff without a known end is the same period if the last alert was this recent
WW.MAX_LOG = 300
WW.MAX_AURAS = 80
WW.NEAR = 1.5           -- map units (percent of the map): a find within this of an earlier own find is "seen before", not NEW
WW.MERGE = 0.5          -- spots without a subzone name closer than this (same map) are one spot when merging shared spots
WW.MAX_SUB = 40         -- longest subzone name (bytes) that is saved, shown and sent

-- secret values -----------------------------------------------------------------------------------------------------------
function WW.Secret(v)
	local f = _G.issecretvalue
	if type(f) ~= "function" or v == nil then return false end
	local ok, r = pcall(f, v)
	return (ok and r) and true or false
end
function WW.Num(v) if WW.Secret(v) then return nil end return tonumber(v) end
function WW.Str(v) if v == nil or WW.Secret(v) then return nil end if type(v) ~= "string" then return nil end return v end
function WW.InCombat() return (_G.InCombatLockdown and _G.InCombatLockdown()) and true or false end
function WW.SafeRegister(f, e) return (pcall(f.RegisterEvent, f, e)) end

function WW.Print(fmt, ...)
	local msg = select("#", ...) > 0 and string.format(fmt, ...) or fmt
	local cf = _G.DEFAULT_CHAT_FRAME
	if cf and cf.AddMessage then cf:AddMessage(WW.LABEL .. "Wisp Watch:|r " .. msg) end
end

-- A problem is never silent and never stops the watch: it is remembered (WW.lastError and TrailnotesWispWatchDB.lastError, shown by
-- /wispwatch status) and printed once per distinct message.
function WW.Report(where, err)
	local msg = tostring(where) .. ": " .. tostring(err)
	WW.lastError = msg
	pcall(function() WW.DB().lastError = { t = WW.Epoch(), msg = msg } end)
	if WW.reported ~= msg then
		WW.reported = msg
		if _G.DEFAULT_CHAT_FRAME then pcall(WW.Print, "%s", WW.WARN .. "a problem was caught and the watch keeps running (" .. msg .. ")|r") end
	end
end
-- pcall that reports: ok, a, b, c = WW.Guard("what", fn, ...)
function WW.Guard(where, fn, ...)
	local r = { pcall(fn, ...) }
	if not r[1] then WW.Report(where, r[2]); return false end
	return unpack(r)
end

function WW.Now() return (_G.GetTime and _G.GetTime()) or 0 end
function WW.Epoch() return (_G.time and _G.time()) or 0 end
-- 0.1.25: "seen 2x, last 23:20" for a find row that stands for several finds of one spot (nil for a single find). The time alone when it was today.
function WW.SeenText(e)
	local n = tonumber(e and e.n) or 1
	if n < 2 then return nil end
	local lt = tonumber(e.last) or tonumber(e.t)
	local when = "?"
	if _G.date and lt and lt > 0 then
		local same = tonumber(e.t) and _G.date("%Y-%m-%d", lt) == _G.date("%Y-%m-%d", e.t) -- the same day as the first find: just the time
		when = _G.date(same and "%H:%M" or "%Y-%m-%d %H:%M", lt)
	end
	return "seen " .. n .. "x, last " .. when
end
function WW.Stamp(t) return (_G.date and t and t > 0) and _G.date("%Y-%m-%d %H:%M:%S", t) or "?" end
-- a name from another player is shown with "|" doubled so it can never make a colour code or a link
function WW.Esc(s) return (tostring(s or ""):gsub("|", "||")) end
function WW.Short(name)
	name = tostring(name or "")
	return name:match("^([^%-]+)") or name
end

-- saved data (account-wide; written only by the running game) ------------------------------------------------------------
local DEFAULTS = {
	enabled = true,       -- watch for the buff
	alert = true,         -- on-screen message
	sound = "alarm",      -- sound key ("none" = no sound)
	channel = "Master",
	chat = true,          -- chat line (shown only to you)
	self = true,          -- also watch your own buffs
	pins = true,          -- world map pins
	pinsMine = true,      -- ... for your own finds
	pinsShared = true,    -- ... for spots shared by other players
	pinsKnown = true,     -- ... for the bundled known places (amber pins; only places with coordinates)
	share = true,         -- send the spots you find to other Wisp Watch players
	receive = true,       -- accept spots other players send
	versions = true,      -- 0.1.19: one chat line per session when other players run a newer Wisp Watch (on by default)
	notify = false,       -- 0.1.9: one chat line when a batch of new spots from other players arrived (off unless asked for)
	missing = true,       -- 0.1.9: remind me when the wisp is not summoned
	missingSound = true,  -- ... with a sound (the "ready check" sound; silent when the alert sound is set to none)
	fade = false, fadeAlpha = 0.35,
	minimap = true,       -- round minimap button (drag it around the minimap to move it)
}
WW.DEFAULTS = DEFAULTS

function WW.DB()
	if type(_G.TrailnotesWispWatchDB) ~= "table" then _G.TrailnotesWispWatchDB = {} end
	local d = _G.TrailnotesWispWatchDB
	if type(d.opts) ~= "table" then d.opts = {} end
	if type(d.log) ~= "table" then d.log = {} end       -- own finds, newest first
	if type(d.spells) ~= "table" then d.spells = {} end -- [spellId] = { name, first, zone, sub, count }
	if type(d.last) ~= "table" then d.last = {} end     -- [source] = { at, endsAt }
	if type(d.shared) ~= "table" then d.shared = {} end -- spots other players sent: private to this account, never exported
	if type(d.collapsed) ~= "table" then d.collapsed = {} end -- [view .. ":" .. zone] = true: zone headers folded in the window (0.1.3)
	if type(d.pos) ~= "table" then d.pos = {} end
	if type(d.pos.log) ~= "table" then d.pos.log = {} end
	if type(d.ignored) ~= "table" then d.ignored = {} end -- 0.1.14: [NameKey] = name as shown: players whose spots are ignored
	return d
end
function WW.Opt(k)
	local v = WW.DB().opts[k]
	if v == nil then return DEFAULTS[k] end
	return v
end
function WW.SetOpt(k, v)
	WW.DB().opts[k] = v
	for _, fn in ipairs(WW.listeners or {}) do pcall(fn, k, v) end
end
function WW.OnChange(fn) WW.listeners = WW.listeners or {}; table.insert(WW.listeners, fn) end

-- subzone names ------------------------------------------------------------------------------------------------------------------
-- Allowed in a name that is sent or accepted: letters, digits, space and ' - . , ( ) plus valid UTF-8 letters. Never : | or control
-- characters (those are the message delimiter and the colour / link escape).
local function Utf8Len(b) -- number of bytes of the UTF-8 sequence starting with byte b, or nil
	if b >= 0xC2 and b <= 0xDF then return 2 elseif b >= 0xE0 and b <= 0xEF then return 3 elseif b >= 0xF0 and b <= 0xF4 then return 4 end
	return nil
end
-- true when s is only allowed characters (and valid UTF-8)
function WW.SubChars(s)
	local i, n = 1, #s
	while i <= n do
		local b = s:byte(i)
		if b < 0x80 then
			local c = s:sub(i, i)
			if not (c:match("[%w ]") or c == "'" or c == "-" or c == "." or c == "," or c == "(" or c == ")") then return false end
			i = i + 1
		else
			local len = Utf8Len(b)
			if not len or i + len - 1 > n then return false end
			for j = 1, len - 1 do local cb = s:byte(i + j); if cb < 0x80 or cb > 0xBF then return false end end
			i = i + len
		end
	end
	return true
end
-- the clean form of a subzone name from the game (nil when there is none): trimmed, runs of spaces collapsed, disallowed characters
-- dropped, at most MAX_SUB bytes (cut at a character boundary)
function WW.CleanSub(s)
	if type(s) ~= "string" or WW.Secret(s) then return nil end
	local out, i, n = {}, 1, #s
	while i <= n do
		local b = s:byte(i)
		if b < 0x80 then
			local c = s:sub(i, i)
			if c:match("[%w ]") or c == "'" or c == "-" or c == "." or c == "," or c == "(" or c == ")" then out[#out + 1] = c
			elseif c:match("%s") or c == ":" or c == "|" then out[#out + 1] = " " end
			i = i + 1
		else
			local len = Utf8Len(b)
			local seq = len and s:sub(i, i + len - 1) or nil
			if seq and #seq == len and WW.SubChars(seq) then out[#out + 1] = seq; i = i + len else i = i + 1 end
		end
	end
	local t = table.concat(out):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	while #t > WW.MAX_SUB do -- cut whole characters off the end
		local k = #t
		while k > 1 and t:byte(k) >= 0x80 and t:byte(k) < 0xC0 do k = k - 1 end
		t = t:sub(1, k - 1):gsub(" $", "")
	end
	if t == "" then return nil end
	return t
end
-- a name that arrived from another player: nil when it is not exactly a clean name (no repair, the message is rejected)
function WW.ValidSub(s)
	if s == "" then return "" end
	if type(s) ~= "string" or #s > WW.MAX_SUB then return nil end
	if s:match("^ ") or s:match(" $") or s:find("  ", 1, true) then return nil end
	if not WW.SubChars(s) then return nil end
	return s
end
-- the key two names are compared by: ASCII letters and digits in lower case plus UTF-8 bytes (apostrophes, spaces, hyphens ignored)
function WW.SubKey(s)
	if type(s) ~= "string" or s == "" then return nil end
	local k = s:lower():gsub("[^%w\128-\255]", "")
	if k == "" then return nil end
	return k
end
-- two spots are the same spot when they are on the same map and carry the same subzone name; when one of them has no name,
-- when they are closer than `near` map units
function WW.SameSpot(a, b, near)
	if not (a and b) or not a.map or a.map ~= b.map then return false end
	local ka, kb = WW.SubKey(a.sub), WW.SubKey(b.sub)
	if ka and kb then return ka == kb end
	if not (a.x and a.y and b.x and b.y) then return false end
	return WW.Dist(a.x, a.y, b.x, b.y) <= (near or WW.NEAR)
end
function WW.Dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
