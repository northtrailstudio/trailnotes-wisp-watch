-- Trailnotes Wisp Watch: world map pins. Green = a spot you logged yourself; violet = a spot another player shared that you have not
-- confirmed yet (it disappears behind your own pin once the wisp reacts for you within 1.5 map units). Hover for a tooltip.
-- Amber = a known place (bundled in KnownPlaces.lua, collected in game through Wisp Watch); only places that have a map
-- position get a pin, name-only places are listed in the Places view without one. Your own finds and shared spots are never bundled.
-- Only our own frames are touched (children of the world map canvas); nothing is protected, nothing needs combat care.
-- A spot with no map position is never drawn. Apart from the known places, nothing is bundled: with no finds and nothing shared
-- there are no green or violet pins at all.
local ADDON, WW = ...
local P = {}
WW.Pins = P

P.TEX = WW.ICON_TEX -- the W1 wisp icon (0.1.3; before that the Spell_Nature_WispSplode spell icon)
P.BACK = { 0.03, 0.06, 0.12 } -- the dark disk behind the icon (the icon has its own dark background)
P.DISK = "Interface\\Characterframe\\TempPortraitAlphaMask" -- a round alpha mask, tinted: a solid disk
P.COLORS = { shared = { 0.75, 0.55, 1.00 }, mine = { 0.30, 1.00, 0.40 }, known = { 1.00, 0.72, 0.25 }, imported = { 0.45, 0.80, 1.00 } } -- 0.1.44: imported = light blue
P.SIZE = { shared = 20, mine = 20, known = 20, imported = 20 } -- 0.1.42: about the size of a standard quest icon; the ring colour tells the kinds apart -- the ring colour tells the kinds apart; sizes differ a little too
P.RING = 3 -- ring thickness in px
P.PULSE_SECS = 6
P.MAX_PER_MAP = 80
P.GROUP = 1.5 -- own finds closer than this (map units) share one pin
P.version = 0
P.cache = {}
local Num, Esc = WW.Num, WW.Esc

function P.Specs(mapID)
	mapID = Num(mapID)
	if not mapID then return {} end
	local cached = P.cache[mapID]
	if cached and cached.v == P.version then return cached.list end
	local list, mineGroups = {}, {}
	-- own finds: the same subzone is one spot (first coordinates kept, a count); without a subzone name, finds within GROUP share a pin
	local log = WW.DB().log
	for i = #log, 1, -1 do -- oldest first
		local e = log[i]
		if not e.test and e.x and e.y and Num(e.map) == mapID then
			local g
			for _, o in ipairs(mineGroups) do if WW.SameSpot(o, e, P.GROUP) then g = o; break end end
			local cnt, lt = tonumber(e.n) or 1, math.max(tonumber(e.last) or 0, tonumber(e.t) or 0) -- 0.1.25: a row stands for n finds
			if g then g.n = g.n + cnt; g.last = math.max(g.last or 0, lt); g.e = e
			elseif #mineGroups < P.MAX_PER_MAP then g = { map = e.map, sub = e.sub, x = e.x, y = e.y, n = cnt, last = lt, first = e.t, e = e, notes = {} }; mineGroups[#mineGroups + 1] = g end
			if g and e.note and e.note ~= "" and #g.notes < 3 then g.notes[#g.notes + 1] = e.note end -- 0.1.38: private notes show in the tooltip
		end
	end
	if WW.Opt("pins") and WW.Opt("pinsMine") then
		for _, g in ipairs(mineGroups) do
			local e = g.e
			local place = WW.Esc(e.zone or "?") .. (g.sub and (" - " .. WW.Esc(g.sub)) or "")
			local lines = { place, string.format("First found at %.1f, %.1f", g.x, g.y) }
			lines[#lines + 1] = (g.n == 1) and ("Logged " .. WW.Stamp(e.t)) or (g.n .. " finds, last " .. WW.Stamp(g.last) .. ", first " .. WW.Stamp(g.first))
			if e.spell then lines[#lines + 1] = "Spell id " .. tostring(e.spell) end
			for _, nt in ipairs(g.notes or {}) do lines[#lines + 1] = "Note: " .. WW.Esc(nt) end -- 0.1.38
			list[#list + 1] = { kind = "mine", x = g.x, y = g.y, title = g.sub and ("Your find: " .. WW.Esc(g.sub)) or "Your find", lines = lines }
		end
	end
	if WW.Opt("pins") and WW.Opt("pinsShared") and WW.Share then
		local shown = 0
		for _, s in ipairs(WW.Share.List()) do
			if s.map == mapID and shown < P.MAX_PER_MAP then
				local confirmed = false
				for _, g in ipairs(mineGroups) do if WW.SameSpot(g, s) then confirmed = true; break end end
				if not confirmed then
					shown = shown + 1
					local names, shownNames = WW.Share.ReporterNames(s), {}
					for i = 1, math.min(#names, 5) do shownNames[#shownNames + 1] = WW.Esc(WW.Short(names[i])) end
					local who = table.concat(shownNames, ", ") .. ((#names > 5) and (" and " .. (#names - 5) .. " more") or "")
					local count = WW.Share.ReporterCount(s)
					local lines = { WW.MapName(s.map) .. (s.sub and (" - " .. WW.Esc(s.sub)) or ""), string.format("%.1f, %.1f", s.x, s.y), "Shared by " .. who,
						count .. ((count == 1) and " reporter" or " reporters") .. ", last " .. WW.Stamp(s.last),
						"Unconfirmed until the wisp reacts for you here." }
					if s.spell and s.spell > 0 then lines[#lines + 1] = "Spell id " .. tostring(s.spell) end
					list[#list + 1] = { kind = "shared", x = s.x, y = s.y, title = s.sub and ("Shared spot: " .. WW.Esc(s.sub) .. " (unconfirmed)") or "Shared wisp spot (unconfirmed)", lines = lines }
				end
			end
		end
	end
	if WW.Opt("pins") and WW.Opt("pinsKnown") and WW.KnownForMap then
		for _, k in ipairs(WW.KnownForMap(mapID)) do
			local lines = { Esc(k.zone) .. " - " .. Esc(k.n) .. (k.unconfirmed and " (unconfirmed)" or ""), string.format("%.1f, %.1f", k.x, k.y), "Reported by " .. Esc(WW.KnownCreditText(k)) } -- 0.1.23
			if k.notRuin then lines[#lines + 1] = "The reports say this is not a ruin; the wisp reacts here anyway." end
			lines[#lines + 1] = k.found and "The wisp has reacted for you here too." or "You have not triggered it here yourself yet."
			list[#list + 1] = { kind = "known", x = k.x, y = k.y, title = "Known place: " .. Esc(k.n), lines = lines }
		end
	end
	if WW.Opt("pins") and WW.Imported then -- 0.1.44: imported places that could be placed on a map
		for _, p in ipairs(WW.ImportedShown and WW.ImportedShown() or WW.Imported()) do -- 0.1.49: distinct new subzones
			if p.map == mapID and p.x and p.y then
				list[#list + 1] = { kind = "imported", x = p.x, y = p.y, title = "Imported place: " .. Esc(p.sub or "?"),
					lines = { (p.zone and (Esc(p.zone) .. " - ") or "") .. Esc(p.sub or "?"), string.format("%.1f, %.1f", p.x, p.y), "Added with Import." } }
			end
		end
	end
	P.cache[mapID] = { v = P.version, list = list }
	return list
end
function P.Invalidate() P.version = P.version + 1 end

-- A pin: a coloured ring (green own, violet shared, amber known) round the W1 wisp icon, on a soft dark shadow so it reads on any map.
-- The icon is cut to a circle with a mask texture where the client has one; otherwise it is simply drawn smaller inside the ring.
local function MakePin(parent)
	local f = CreateFrame("Frame", nil, parent)
	f.shadow = f:CreateTexture(nil, "BACKGROUND"); f.shadow:SetTexture(P.DISK); f.shadow:SetPoint("CENTER"); f.shadow:SetVertexColor(0, 0, 0, 0.55)
	f.ring = f:CreateTexture(nil, "ARTWORK"); f.ring:SetAllPoints(); f.ring:SetTexture(P.DISK)
	f.back = f:CreateTexture(nil, "ARTWORK", nil, 1); f.back:SetPoint("CENTER"); f.back:SetTexture(P.DISK); f.back:SetVertexColor(P.BACK[1], P.BACK[2], P.BACK[3], 1)
	f.icon = f:CreateTexture(nil, "OVERLAY"); f.icon:SetPoint("CENTER"); f.icon:SetTexture(P.TEX)
	f.masked = false
	if f.CreateMaskTexture and f.icon.AddMaskTexture then
		local ok = pcall(function()
			local m = f:CreateMaskTexture()
			m:SetTexture(P.DISK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			m:SetAllPoints(f.icon)
			f.icon:AddMaskTexture(m)
			f.mask = m
		end)
		f.masked = ok and f.mask ~= nil
	end
	f:EnableMouse(true)
	f:SetScript("OnEnter", function(self)
		local s = self.spec
		if not (s and _G.GameTooltip) then return end
		_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		_G.GameTooltip:SetText(s.title or "Wisp spot", 1, 0.82, 0)
		for _, l in ipairs(s.lines or {}) do _G.GameTooltip:AddLine(l, 0.6, 0.75, 1, true) end
		_G.GameTooltip:AddLine("Ctrl+right-click: settings", 0.5, 0.5, 0.5) -- once, always the last line
		_G.GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
	f:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" and _G.IsControlKeyDown and _G.IsControlKeyDown() and WW.UI then WW.UI.OpenSettings() end
	end)
	return f
end
local function Style(f, spec)
	local c, size = P.COLORS[spec.kind] or P.COLORS.mine, P.SIZE[spec.kind] or 22
	f:SetSize(size, size)
	f.ring:SetVertexColor(c[1], c[2], c[3], 1)
	f.shadow:SetSize(size + 4, size + 4)
	local inner = size - 2 * P.RING
	f.back:SetSize(inner, inner)
	if f.masked then
		f.icon:SetSize(inner, inner); f.icon:SetTexCoord(0, 1, 0, 1)
	else
		local sq = math.floor(inner * 0.72 + 0.5) -- a square this size stays inside the round ring
		f.icon:SetSize(sq, sq); f.icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)
	end
	f.spec = spec
end
P.MakePin, P.Style = MakePin, Style -- (for the tests)
local function Call(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, ...)
	if ok and not WW.Secret(v) then return v end
	return nil
end

-- the click-to-show highlight: a gold pulse round the place (and a temporary pin when no pin is drawn there), for a few seconds -------
local function NearSpec(specs, x, y)
	for _, sp in ipairs(specs) do
		if sp.x and sp.y and math.abs(sp.x - x) <= 0.6 and math.abs(sp.y - y) <= 0.6 then return true end
	end
	return false
end
function P.HidePulse()
	if P.pulseFrame then P.pulseFrame:Hide() end
	if P.marker then P.marker:Hide() end
end
local function MakePulse(child)
	local f = CreateFrame("Frame", nil, child)
	f:SetSize(40, 40); f:EnableMouse(false)
	f.glow = f:CreateTexture(nil, "BACKGROUND"); f.glow:SetAllPoints(); f.glow:SetTexture(P.DISK); f.glow:SetBlendMode("ADD")
	f.glow:SetVertexColor(1, 0.82, 0.2, 0.6)
	f.t = 0
	f:SetScript("OnUpdate", function(self, dt)
		self.t = (self.t or 0) + (dt or 0)
		if self.t >= P.PULSE_SECS then P.pulse = nil; P.HidePulse(); return end
		local phase = (self.t % 1.1) / 1.1
		local size = 26 + 46 * phase
		self:SetSize(size, size)
		self.glow:SetVertexColor(1, 0.82, 0.2, 0.7 * (1 - phase))
	end)
	return f
end
function P.ShowPulse(child, pu, w, h, specs)
	if not P.pulseFrame then P.pulseFrame = MakePulse(child) end
	local f = P.pulseFrame
	f:SetParent(child)
	f:SetFrameLevel((child:GetFrameLevel() or 1) + 20)
	P.Place(f, child, pu.x, pu.y, w, h) -- 0.1.28: scale first, then anchor with the offset divided by the pin's scale
	if f.t == nil or pu.fresh then f.t = 0; pu.fresh = nil end
	f:Show()
	if NearSpec(specs, pu.x, pu.y) then
		if P.marker then P.marker:Hide() end
	else
		if not P.marker then P.marker = MakePin(child) end
		local m = P.marker
		m:SetParent(child)
		Style(m, { kind = pu.kind or "known", title = pu.title, lines = pu.lines })
		m:SetFrameLevel((child:GetFrameLevel() or 1) + 14)
		P.Place(m, child, pu.x, pu.y, w, h) -- 0.1.28
		m:Show()
	end
end

-- 0.1.26: a fixed on-screen size at every zoom level. The pins are children of the map canvas, which the game scales up when you zoom
-- in, so the pins grew with it. Each pin is scaled by 1 / (canvas scale), so its size on the screen stays the same. Positions stay in
-- canvas units (the point on the map).
-- 0.1.28: an anchor offset is measured in the anchored frame's own scaled units, so a pin scaled by 1 / (canvas scale) and anchored
-- with the plain canvas offset ended up (canvas scale) times too far from the top-left. Like the game's own map pins, the offset is
-- divided by the pin's own scale, and the pin is anchored again whenever its scale changes.
-- 0.1.42: the earlier attempts (0.1.26 to 0.1.41) asked the scroll container for its canvas scale first
-- (ScrollContainer:GetCanvasScale()) and only used the canvas frame's own scale when that call was missing. GetCanvasScale reports
-- the scale the map controller wants, which is not always the scale the canvas frame is drawn with (it answers 1 when the controller
-- has no current or target scale). When it answered 1 while the canvas was zoomed, the pins were left at scale 1 and grew with the
-- canvas. What decides the pins' size on screen is the scale the canvas frame is really drawn with, so that is measured directly:
-- the canvas frame's effective scale divided by the effective scale of the map frame (both include the UI scale, which cancels).
function P.CanvasScale(child)
	local s
	local wm = _G.WorldMapFrame
	if child and type(child.GetEffectiveScale) == "function" and wm and type(wm.GetEffectiveScale) == "function" then
		local ce, we = Num(Call(child.GetEffectiveScale, child)), Num(Call(wm.GetEffectiveScale, wm))
		if ce and we and ce > 0 and we > 0 then s = ce / we end
	end
	if not s and child and type(child.GetScale) == "function" then s = Num(Call(child.GetScale, child)) end
	if not s then
		local sc = wm and wm.ScrollContainer
		if sc and type(sc.GetCanvasScale) == "function" then s = Num(Call(sc.GetCanvasScale, sc)) end
	end
	if not s or s <= 0 or s ~= s then s = 1 end
	return s
end
function P.FixScale(f, child)
	if not (f and f.SetScale) then return end
	local want = 1 / P.CanvasScale(child)
	local have = f.GetScale and Num(Call(f.GetScale, f))
	if not have or math.abs(have - want) > 0.0005 then pcall(f.SetScale, f, want) end
end
-- 0.1.28: anchor a pin's centre at map coordinate (x, y) in percent. The offset is in the pin's own scaled units, so it is divided by
-- the pin's scale (Blizzard's map pins do the same: (canvas width * x) / pin:GetScale()).
function P.Anchor(f, child, w, h)
	if not (f and f.wwX and f.wwY) then return end
	w = w or Num(Call(child.GetWidth, child)) or 0
	h = h or Num(Call(child.GetHeight, child)) or 0
	local ps = f.GetScale and Num(Call(f.GetScale, f)) or 1
	if not ps or ps <= 0 or ps ~= ps then ps = 1 end
	f:ClearAllPoints()
	f:SetPoint("CENTER", child, "TOPLEFT", (w * f.wwX / 100) / ps, -(h * f.wwY / 100) / ps)
end
-- 0.1.28: place a pin: remember its coordinate, set its scale, then anchor it with the compensated offset
function P.Place(f, child, x, y, w, h)
	f.wwX, f.wwY = x, y
	P.FixScale(f, child)
	P.Anchor(f, child, w, h)
end
local function Rescale(f, child, w, h)
	if not f then return end
	P.FixScale(f, child)
	P.Anchor(f, child, w, h) -- 0.1.28: the offset depends on the scale, so anchor again
end
function P.FixAllScales(child)
	local w, h = Num(Call(child.GetWidth, child)), Num(Call(child.GetHeight, child))
	for _, pin in ipairs(P.world) do if pin:IsShown() then Rescale(pin, child, w, h) end end
	if P.marker and P.marker:IsShown() then Rescale(P.marker, child, w, h) end
	if P.pulseFrame and P.pulseFrame:IsShown() then Rescale(P.pulseFrame, child, w, h) end
end

-- 0.1.38: re-scale every pin when the canvas scale is not the one the pins were last scaled for
P.lastScale = nil
function P.CheckScale(child)
	if not child then return false end
	local s = P.CanvasScale(child)
	if s == P.lastScale then return false end
	P.lastScale = s
	P.FixAllScales(child)
	return true
end
-- 0.1.38: /ww debug pins: the numbers behind the pin size. "pin x canvas" is the on-screen size factor and must be 1.00.
function P.Diag()
	local wm = _G.WorldMapFrame
	local child = wm and wm.ScrollContainer and wm.ScrollContainer.Child
	if not child then return { "the world map is not available yet" } end
	local gs = wm.ScrollContainer.GetCanvasScale and Num(Call(wm.ScrollContainer.GetCanvasScale, wm.ScrollContainer))
	local out = { string.format("canvas scale used %.3f; game call GetCanvasScale %s; canvas frame scale %s; effective canvas/map %s/%s; map %s, %s", P.CanvasScale(child),
		tostring(gs), tostring(Num(Call(child.GetScale, child))), tostring(child.GetEffectiveScale and Num(Call(child.GetEffectiveScale, child))), tostring(wm.GetEffectiveScale and Num(Call(wm.GetEffectiveScale, wm))), tostring(wm.GetMapID and Call(wm.GetMapID, wm)), wm:IsShown() and "shown" or "hidden") }
	local n = 0
	for _, pin in ipairs(P.world) do
		if pin:IsShown() then
			n = n + 1
			if n <= 4 then
				local ps = Num(Call(pin.GetScale, pin)) or 1
				out[#out + 1] = string.format("%s pin: scale %.3f, pin x canvas = %.2f", tostring(pin.spec and pin.spec.kind), ps, ps * P.CanvasScale(child))
			end
		end
	end
	out[#out + 1] = n .. " pin(s) shown; scale hooks: " .. (P.onScale and "on" or "off") .. ", frame watcher: " .. (P.scaleWatcher and "on" or "off")
	return out
end

P.world = {}
function P.UpdateWorld()
	local wm = _G.WorldMapFrame
	local child = wm and wm.ScrollContainer and wm.ScrollContainer.Child
	if not child then return false end
	local mapID = wm.GetMapID and Call(wm.GetMapID, wm)
	local specs = (WW.Opt("pins") and mapID and wm:IsShown()) and P.Specs(mapID) or {}
	local w, h = Num(Call(child.GetWidth, child)) or 0, Num(Call(child.GetHeight, child)) or 0
	if w <= 0 or h <= 0 then specs = {} end
	for i, spec in ipairs(specs) do
		local pin = P.world[i]
		if not pin then pin = MakePin(child); P.world[i] = pin end
		Style(pin, spec)
		pin:SetFrameLevel((child:GetFrameLevel() or 1) + (spec.kind == "mine" and 12 or (spec.kind == "known" and 9 or 10)))
		P.Place(pin, child, spec.x, spec.y, w, h) -- 0.1.28
		pin:Show()
	end
	for i = #specs + 1, #P.world do P.world[i]:Hide() end
	local pu = P.pulse
	if pu and WW.Now() - pu.t0 > P.PULSE_SECS + 0.5 then pu = nil; P.pulse = nil end
	if pu and pu.x and pu.y and mapID == pu.map and w > 0 and h > 0 and wm:IsShown() then
		P.ShowPulse(child, pu, w, h, specs)
	else
		P.HidePulse()
	end
	return true
end

-- Show a place on the world map (a click on a list row): opens the world map at the zone, with the Wisp Watch pins, and pulses the
-- place when it has a position. Out of combat only; every step is guarded. Returns true, or false and a short reason.
function P.OpenMap(mapID, x, y, kind, title, lines)
	mapID = Num(mapID)
	if not mapID then return false, "no map for this place" end
	if WW.InCombat() then return false, "the map can't be opened from here in combat" end
	local wm = _G.WorldMapFrame
	if not wm then return false, "the world map is not available" end
	local ok, err = pcall(function()
		if not wm:IsShown() then
			if type(_G.OpenWorldMap) == "function" then pcall(_G.OpenWorldMap, mapID)
			elseif type(_G.ToggleWorldMap) == "function" then pcall(_G.ToggleWorldMap)
			elseif type(_G.ShowUIPanel) == "function" then pcall(_G.ShowUIPanel, wm) end
			if not wm:IsShown() and wm.Show then wm:Show() end
		end
		if wm.SetMapID then wm:SetMapID(mapID) end
	end)
	if not ok then WW.Report("open map", err); return false, "the map could not be opened" end
	x, y = Num(x), Num(y)
	if x and y then
		P.pulse = { map = mapID, x = x, y = y, kind = kind, title = title, lines = lines, t0 = WW.Now(), fresh = true }
	else
		P.pulse = nil
	end
	P.HookWorld()
	P.Invalidate()
	local function upd() local ok2, e2 = pcall(P.UpdateWorld); if not ok2 then P.lastError = tostring(e2) end end
	upd() -- the canvas may not have its size yet right after the map is shown: draw again a moment later
	if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0.1, upd); _G.C_Timer.After(0.5, upd) end
	return true
end
function P.HookWorld()
	if P.hooked then return true end
	local wm = _G.WorldMapFrame
	if not (wm and wm.ScrollContainer and wm.ScrollContainer.Child) then return false end
	P.hooked = true
	local function upd() local ok, err = pcall(P.UpdateWorld); if not ok then P.lastError = tostring(err) end end
	if wm.HookScript then wm:HookScript("OnShow", upd) end
	-- 0.1.26: zooming does not fire OnShow or OnMapChanged, so the scale is watched while the map is shown (a plain addon frame).
	-- 0.1.38: the watcher now checks on every frame (it was every 0.1 s, so for part of a zoom the pins were drawn at the old, wrong
	-- size), and the game's own canvas scale change is hooked too: OnCanvasScaleChanged (what the game's own pins use) and the
	-- canvas's SetScale. Both run right after the game changes the scale, in the same frame, so a pin never shows at the wrong size.
	if _G.CreateFrame then
		local w = _G.CreateFrame("Frame")
		w:SetScript("OnUpdate", function()
			if not wm:IsShown() then return end
			P.CheckScale(wm.ScrollContainer.Child)
		end)
		P.scaleWatcher = w
	end
	if _G.hooksecurefunc then
		local function onScale() if wm:IsShown() then WW.Guard("pin scale", P.CheckScale, wm.ScrollContainer.Child) end end
		if wm.OnCanvasScaleChanged then pcall(_G.hooksecurefunc, wm, "OnCanvasScaleChanged", onScale) end
		pcall(_G.hooksecurefunc, wm.ScrollContainer.Child, "SetScale", onScale)
		P.onScale = onScale
	end
	if _G.hooksecurefunc and wm.OnMapChanged then _G.hooksecurefunc(wm, "OnMapChanged", upd) end
	upd()
	return true
end
function P:Refresh()
	P.Invalidate()
	pcall(P.UpdateWorld)
end
function P:Init()
	if self.inited then return end
	self.inited = true
	WW.OnChange(function(k) if k == "pins" or k == "pinsMine" or k == "pinsShared" or k == "pinsKnown" then P:Refresh() end end)
	if not P.HookWorld() then
		local tries = 0
		local function retry()
			tries = tries + 1
			if P.HookWorld() or tries >= 20 then return end
			if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(3, retry) end
		end
		if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(3, retry) end
	end
end
