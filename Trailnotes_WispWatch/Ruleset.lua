-- Trailnotes Wisp Watch 0.1.33: the player's Forever ruleset, and the ruleset tag that goes with shared spots.
--   WoW Forever has no realms; players are on rulesets (PvE, PvP, RP, RP PvP, Hardcore). Wisp Watch shares cross rulesets,
--   whispers do not. The ruleset is read the same way another Trailnotes addon and Trailnotes core (Characters.lua) read it:
--   Hardcore from C_GameRules.IsHardcoreActive (or a hardcore season), otherwise from the realm-name string that
--   GetRealmName / GetNormalizedRealmName return, which on Forever names the ruleset (the saved data has
--   "CAMWOWEU4Realm2PvP" / "CAMWOW EU4 Realm 2 PvP"). No recognisable word: the ruleset is unknown, and nothing is guessed
--   (no server-id table).
--   Sharing: a spot message keeps its old format, so old clients still read it. The sender's ruleset goes in a separate
--   small message "5:T:<ruleset>" sent right after a spot to the same targets. Old clients drop protocol 5 as unknown, the
--   same way they drop the "4:V:" version hello. A ruleset tag belongs to the player who SENT it: it is stored for the sender
--   of a direct spot, never for the original reporter of a spot that someone else passed on.
local ADDON, WW = ...
local S = WW.Share

S.RS_PROTO = 5
S.RULESETS = { PvE = true, PvP = true, RP = true, ["RP PvP"] = true, Hardcore = true }
local HC_SEASONS = { [3] = true, [12] = true }

local function Call(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, ...)
	if not ok or WW.Secret(v) then return nil end
	return v
end

-- a realm-name string -> ruleset, or nil
function S.RulesetFromName(r)
	if type(r) ~= "string" or r == "" then return nil end
	local low, compact = r:lower(), r:gsub("%s+", "")
	if low:find("hardcore", 1, true) or r:find("%f[%w]HC%f[%W]") then return "Hardcore" end
	local rp = low:find("roleplay", 1, true) or low:find("role play", 1, true) or compact:find("RP", 1, true)
	local pvp = low:find("pvp", 1, true)
	if rp and pvp then return "RP PvP" end
	if rp then return "RP" end
	if pvp then return "PvP" end
	if low:find("pve", 1, true) or low:find("normal", 1, true) then return "PvE" end
	return nil
end

-- the player's own ruleset, or nil when it cannot be read
function S.MyRuleset()
	local GR = _G.C_GameRules
	if type(GR) == "table" and Call(GR.IsHardcoreActive) == true then return "Hardcore" end
	local CS = _G.C_Seasons
	if type(CS) == "table" then
		local s = tonumber(Call(CS.GetActiveSeason))
		if s and HC_SEASONS[s] then return "Hardcore" end
	end
	for _, f in ipairs({ _G.GetRealmName, _G.GetNormalizedRealmName }) do
		local rs = S.RulesetFromName(Call(f))
		if rs then return rs end
	end
	return nil
end

function S.EncodeRuleset(rs) return string.format("%d:T:%s", S.RS_PROTO, rs) end

-- -> ruleset or nil
function S.ValidateRuleset(text)
	if type(text) ~= "string" or #text > 20 or text:find("[%c|]") then return nil end
	local rs = text:match("^5:T:(.+)$")
	if rs and S.RULESETS[rs] then return rs end
	return nil
end

-- send my ruleset to the same targets as a spot I just sent (only when it is known)
function S.SendRuleset(chatType, target)
	local rs = S.MyRuleset()
	if not rs then return false end
	S.Enqueue(S.EncodeRuleset(rs), chatType, target)
	return true
end

-- rulesets learned from "5:T" messages, this session only: [name key] = { rs = , at = }
S.rsHeard = {}
function S.NoteRulesetTag(sender, rs, now)
	local key = S.NameKey(sender)
	if not key then return end
	S.rsHeard[key] = { rs = rs, at = now or WW.Now() }
end

local function ReporterKey(name)
	local n = (type(name) == "string" and ((name:match("^(.-)%-.+$")) or name)) or nil
	return n, n and S.NameKey(n) or nil
end

-- store the ruleset for a reporter on a spot (keyed like by / byRaw)
function S.SetReporterRuleset(spot, name, rs)
	if not (spot and type(name) == "string" and rs and S.RULESETS[rs]) then return end
	if type(spot.byRuleset) ~= "table" then spot.byRuleset = {} end
	spot.byRuleset[name] = rs
end

-- a direct spot from sender: the tag heard from that sender this session is the sender's ruleset
function S.ApplyHeardRuleset(spot, sender, now)
	local key = S.NameKey(sender)
	local h = key and S.rsHeard[key]
	if not (spot and h) then return false end
	local name = ReporterKey(sender)
	if not name or not (spot.by and spot.by[name]) then return false end
	S.SetReporterRuleset(spot, name, h.rs)
	return true
end

-- a ruleset tag arrived: fill it in on spots this sender reported directly (reporter = sender)
function S.ApplyRulesetToSender(sender, rs)
	local name = ReporterKey(sender)
	if not name then return 0 end
	local n = 0
	for _, s in ipairs(S.List()) do
		if type(s.by) == "table" and s.by[name] then
			-- only when the sender itself is the reporter stored under that name
			S.SetReporterRuleset(s, name, rs); n = n + 1
		end
	end
	if n > 0 then S.QueueRefresh() end
	return n
end

-- the ruleset stored for a reporter name (nil = unknown)
function S.RulesetOfReporter(name)
	if type(name) ~= "string" then return nil end
	for _, s in ipairs(S.List()) do
		local r = type(s.byRuleset) == "table" and s.byRuleset[name]
		if type(r) == "string" and S.RULESETS[r] then return r end
	end
	return nil
end
