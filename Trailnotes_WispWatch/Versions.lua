-- Trailnotes Wisp Watch 0.1.19: "new version available" chat note.
-- How the version is carried: once per login / reload, a few seconds after the hidden channel is joined (with jitter), this client
-- sends one tiny hello "4:V:<version>" (for example "4:V:0.1.19") over the same prefix TNWisp, to TNWispNet, the guild and the group,
-- through the normal paced send queue. Nothing else is added: spots, requests and digests keep their formats.
-- Compatibility: versions 0.1.13 to 0.1.18 only accept protocol numbers 1, 2 and 3, so they drop "4:V:..." as an invalid message
-- before looking at its kind. It is never stored as a spot and never answered. It counts against the sender's 20 messages a minute
-- like any other message.
-- Anti-spoof: a newer version is announced only when 2 different players (by NameKey) reported the same version this session.
-- Versions that are malformed or implausibly far ahead (a different major number, more than one minor ahead, or more than five
-- patches ahead within the same minor) are ignored. Ignored players do not count. Everything here is kept for this session only.
local ADDON, WW = ...
local S = WW.Share

S.VER_PROTO = 4
S.VER_MAX_MINOR_AHEAD = 1
S.VER_MAX_PATCH_AHEAD = 5
S.VER_HELLO_DELAY = { 20, 45 } -- seconds after the channel is joined, random in between
S.VER_NEEDED = 2              -- different players who must report the same newer version

S.verSeen = {}     -- [version string] = { [NameKey] = true }
S.verAnnounced = false

-- "0.1.19" -> 0, 1, 19 ; nil when malformed
function S.ParseVersion(s)
	if type(s) ~= "string" or #s > 11 then return nil end
	local a, b, c = s:match("^(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
	if not a then return nil end
	return tonumber(a), tonumber(b), tonumber(c)
end

-- is "theirs" a newer version than "mine", and not implausibly far ahead?
function S.VersionWorthTelling(theirs, mine)
	local a, b, c = S.ParseVersion(theirs)
	local x, y, z = S.ParseVersion(mine or WW.VERSION)
	if not (a and x) then return false end
	local newer = (a > x) or (a == x and b > y) or (a == x and b == y and c > z)
	if not newer then return false end
	if a ~= x then return false end
	if b > y + S.VER_MAX_MINOR_AHEAD then return false end
	if b == y and c > z + S.VER_MAX_PATCH_AHEAD then return false end
	return true
end

function S.EncodeHello() return string.format("%d:V:%s", S.VER_PROTO, WW.VERSION) end

-- validate a hello: -> { kind = "V", proto = 4, version = "..." } or nil
function S.ValidateHello(text)
	if type(text) ~= "string" or #text > 20 or text:find("[%c|]") then return nil end
	local ver = text:match("^4:V:(.+)$")
	if not ver or not S.ParseVersion(ver) then return nil end
	return { kind = "V", proto = S.VER_PROTO, version = ver }
end

function S.VersionLine(ver)
	return WW.LABEL .. ver .. " is available|r " .. WW.VALUE .. "(you have " .. WW.VERSION .. "). Update on CurseForge.|r"
end

-- a hello from another player. -> "version" when counted, nil otherwise
function S.NoteVersion(sender, ver)
	if not S.VersionWorthTelling(ver, WW.VERSION) then return nil end
	local key = S.NameKey(sender) or tostring(sender)
	local seen = S.verSeen[ver]
	if not seen then seen = {}; S.verSeen[ver] = seen end
	seen[key] = true
	S.stats.versions = (S.stats.versions or 0) + 1
	if S.verAnnounced or not WW.Opt("versions") then return "version" end
	local n = 0
	for k in pairs(seen) do if not S.IsIgnored(k) then n = n + 1 end end
	if n >= S.VER_NEEDED then
		S.verAnnounced = true
		WW.Print("%s", S.VersionLine(ver))
	end
	return "version"
end

-- the one hello this session
function S.SendHello()
	if S.helloSent or not S.Wanted() then return 0 end
	local text = S.EncodeHello()
	local n = 0
	for _, t in ipairs(S.Targets()) do S.Enqueue(text, t[1], t[2]); n = n + 1 end
	if n > 0 then S.helloSent = true end
	return n
end
function S.ScheduleHello()
	if S.helloScheduled then return end
	S.helloScheduled = true
	local d = S.VER_HELLO_DELAY[1] + math.random() * (S.VER_HELLO_DELAY[2] - S.VER_HELLO_DELAY[1])
	if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(d, function() pcall(S.SendHello) end) else pcall(S.SendHello) end
end

-- hook into the incoming path: a hello is handled here; everything else goes to the existing handler unchanged
local OldOnAddon = S.OnAddon
function S.OnAddon(prefix, text, channel, sender, now)
	if prefix == S.PREFIX and type(text) == "string" and text:sub(1, 4) == "4:V:" then
		local v = S.ValidateHello(text)
		if not v then
			-- malformed hello: counted as invalid, like any other bad message, when it would have been looked at
			if WW.Opt("receive") then S.stats.invalid = S.stats.invalid + 1 end
			return nil
		end
		if not WW.Opt("receive") then return nil end
		sender = WW.Str(sender)
		if not sender or #sender > 64 then return nil end
		if S.IsSelf(sender) then return nil end
		if S.IsIgnored(sender) then S.stats.ignored = (S.stats.ignored or 0) + 1; return nil end
		if not S.RateHello(sender, now or WW.Now()) then S.stats.dropped = S.stats.dropped + 1; return nil end
		return S.NoteVersion(sender, v.version)
	end
	-- 0.1.33: a ruleset tag "5:T:<ruleset>" from the sender
	if prefix == S.PREFIX and type(text) == "string" and text:sub(1, 4) == "5:T:" and S.ValidateRuleset then
		local rs = S.ValidateRuleset(text)
		if not rs then
			if WW.Opt("receive") then S.stats.invalid = S.stats.invalid + 1 end
			return nil
		end
		if not WW.Opt("receive") then return nil end
		sender = WW.Str(sender)
		if not sender or #sender > 64 then return nil end
		if S.IsSelf(sender) then return nil end
		if S.IsIgnored(sender) then S.stats.ignored = (S.stats.ignored or 0) + 1; return nil end
		S.NoteRulesetTag(sender, rs, now)
		S.ApplyRulesetToSender(sender, rs)
		return "ruleset"
	end
	return OldOnAddon(prefix, text, channel, sender, now)
end

-- hellos have their own small limit: at most 3 per sender per minute, so a flood of hellos cannot use up the sender's
-- 20 messages a minute for real spots
S.VER_RATE_MAX = 3
S.verRate = {}
function S.RateHello(sender, now)
	local key = S.NameKey(sender) or sender
	local r = S.verRate[key]
	if not r or now - r.t0 >= 60 then r = { t0 = now, n = 0 }; S.verRate[key] = r end
	r.n = r.n + 1
	return r.n <= S.VER_RATE_MAX
end

-- hook into the join: one hello per session, a little after the addon starts connecting (with jitter)
local OldConnect = S.Connect
function S.Connect(attempt)
	local r = OldConnect(attempt)
	S.ScheduleHello()
	return r
end
