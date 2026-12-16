-- Trailnotes Wisp Watch: the log window, the Options > AddOns panel, the on-screen message and the slash commands.
local ADDON, WW = ...
local W = WW.W
local UI = {}
WW.UI = UI

local CreateFrame, UIParent = _G.CreateFrame, _G.UIParent
local BT = _G.BackdropTemplateMixin and "BackdropTemplate" or nil
local LABEL, VALUE, SHARED, RESET = WW.LABEL, WW.VALUE, WW.SHARED, WW.RESET
local MAIN_W, MAIN_H, MIN_H = 620, 628, 52 -- 0.1.3: wider, so all five bottom buttons sit inside the frame; 0.1.15: 28 taller for the places-visited line and bar
local ROW_H, HEAD_H = 62, 24
local CHECK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready" -- 0.1.24: built-in green check mark
local ROW_PAD, MIN_ROW_H = 10, 24 -- 0.1.18: padding above and below the text (5 + 5), and the smallest row
local ROW_H_CREDIT = 80 -- 0.1.12: a known place row has a third line ("Reported by ...")
-- long credits wrap onto more lines: add 16 per extra ~75 characters, fonts are never shrunk
local function CreditRowHeight(p)
	local n = (p and WW.KnownCreditText) and #WW.KnownCreditText(p) or 0
	return ROW_H_CREDIT + 16 * math.max(0, math.ceil((n + 13) / 75) - 1)
end
local FRAME_NAME = "TrailnotesWispWatchLog"

local main, toast
local rows = {}
UI.rows = rows -- (for the tests)
UI.MAIN_W = MAIN_W

local function BrownBlue(label, value) return LABEL .. label .. RESET .. " " .. VALUE .. tostring(value) .. RESET end

local function MapName(map) return WW.MapName(map) end
UI.MapName = MapName

-- ---------------------------------------------------------------------------------------------------------------------------
-- On-screen message (large font)
-- ---------------------------------------------------------------------------------------------------------------------------
local TOAST_HOLD, TOAST_FADE = 6, 1.5
local function BuildToast()
	toast = CreateFrame("Frame", "TrailnotesWispWatchToast", UIParent)
	toast:SetSize(760, 60); toast:SetPoint("TOP", UIParent, "TOP", 0, -190); toast:SetFrameStrata("FULLSCREEN_DIALOG")
	toast:EnableMouse(false); toast:Hide()
	toast.head = toast:CreateFontString(nil, "OVERLAY", _G.GameFontNormalHuge and "GameFontNormalHuge" or "GameFontNormalLarge")
	toast.head:SetPoint("TOP"); toast.head:SetTextColor(0.83, 0.66, 0.29); toast.head:SetText("Wisp Watch")
	toast.text = toast:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	toast.text:SetPoint("TOP", toast.head, "BOTTOM", 0, -4); toast.text:SetWidth(740); toast.text:SetWordWrap(true)
	toast.t = 0
	toast:SetScript("OnUpdate", function(self, dt)
		self.t = self.t + dt
		if self.t > TOAST_HOLD + TOAST_FADE then self:Hide(); return end
		self:SetAlpha(self.t > TOAST_HOLD and (1 - (self.t - TOAST_HOLD) / TOAST_FADE) or 1)
	end)
end
function UI.ShowScreenMessage(text)
	if not toast then return end
	toast.text:SetText(text); toast.t = 0; toast:SetAlpha(1); toast:Show()
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Settings: the page in Options > AddOns (falls back to the log window when there is no such page)
-- ---------------------------------------------------------------------------------------------------------------------------
function UI.OpenSettings()
	if WW.InCombat() then WW.Print("The settings can't be opened in combat."); return end
	local S = _G.Settings
	if UI.category and type(S) == "table" and type(S.OpenToCategory) == "function" then
		local id = UI.category.GetID and UI.category:GetID() or UI.category.ID
		if pcall(S.OpenToCategory, id) then return end
	end
	if UI.panel and type(_G.InterfaceOptionsFrame_OpenToCategory) == "function" then
		pcall(_G.InterfaceOptionsFrame_OpenToCategory, UI.panel); pcall(_G.InterfaceOptionsFrame_OpenToCategory, UI.panel)
		return
	end
	UI.Show()
end

local function Para(parent, text, x, y, width)
	local f = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y); f:SetWidth(width or 560); f:SetJustifyH("LEFT"); f:SetWordWrap(true); f:SetText(text)
	return f
end
local function Head(parent, text, x, y)
	local f = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y); f:SetTextColor(0.83, 0.66, 0.29); f:SetText(text)
	return f
end

local checks = {}
local function Option(parent, key, text, tip, x, y)
	local cb = W.Check(parent, text, function() return WW.Opt(key) end, function(v) WW.SetOpt(key, v); UI.SyncPanel() end, tip, 470)
	cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	checks[#checks + 1] = cb
	return cb
end

function UI.BuildPanel()
	if UI.panel then return UI.panel end
	-- 0.1.4: the page is the Blizzard options canvas (p); everything on it sits on a scroll child (c) inside a scroll frame that
	-- fills the canvas, so a page taller than the options panel scrolls instead of drawing below its bottom edge. The canvas is
	-- registered as the category (so the panel shows and hides it); the child is only its content.
	local p = CreateFrame("Frame", "TrailnotesWispWatchOptions")
	p.name = "Trailnotes Wisp Watch"
	p:Hide()
	local sf = CreateFrame("ScrollFrame", "TrailnotesWispWatchOptionsScroll", p, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -4); sf:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -28, 4) -- room on the right for the scrollbar
	local c = CreateFrame("Frame", nil, sf)
	c:SetSize(600, 720)
	sf:SetScrollChild(c)
	sf:EnableMouseWheel(true)
	sf:SetScript("OnMouseWheel", function(self, delta)
		local cur = self:GetVerticalScroll() or 0
		local maxv = self:GetVerticalScrollRange() or 0
		self:SetVerticalScroll(math.max(0, math.min(maxv, cur - delta * 40)))
	end)
	local function FitChild()
		local w = tonumber(sf.GetWidth and sf:GetWidth()) or 0
		if w > 40 then c:SetWidth(w) end
	end
	sf:SetScript("OnSizeChanged", FitChild)
	p:SetScript("OnSizeChanged", FitChild)
	UI.optionsScroll, UI.optionsContent = sf, c
	local wrapW = 560
	Head(c, "Trailnotes Wisp Watch", 16, -16)
	Para(c, LABEL .. "Made for WoW Forever only.|r " .. VALUE .. "Version " .. WW.VERSION .. "|r", 16, -42, wrapW)
	local y = -76
	Head(c, "Alerts", 16, y); y = y - 28
	Option(c, "enabled", "Watch for the Shen'dorei Wisp's Ancient Wisdom", "Turns the whole watch on or off.", 16, y); y = y - 26
	Option(c, "alert", "Show a message on the screen", "A large message at the top of the screen when the wisp reacts.", 16, y); y = y - 26
	Option(c, "chat", "Write a line in my chat window (only I see it)", "Never sent to any chat channel.", 16, y); y = y - 26
	Option(c, "self", "Also watch my own buffs", "In case the game puts the buff on you instead of the wisp.", 16, y); y = y - 26
	Option(c, "missing", "Remind me when my wisp is not summoned", "One message when the wisp goes missing (after a death, a dismount, a loading screen). Again after you resurrect or land, if it is still missing. Never in combat, and not where you cannot summon it.", 16, y); y = y - 26
	Option(c, "missingSound", "Play a sound with that reminder", "The ready check sound. Silent when the sound below is set to No sound.", 36, y); y = y - 26
	local lab = c:CreateFontString(nil, "OVERLAY", "GameFontNormal"); lab:SetPoint("TOPLEFT", c, "TOPLEFT", 16, y - 4); lab:SetTextColor(0.83, 0.66, 0.29); lab:SetText("Sound")
	UI.soundDD = W.Dropdown(c, 90, y, function() return WW.SOUND_CHOICES end, function() return WW.Opt("sound") end, function(k) WW.SetOpt("sound", k); WW.PlayKey(k, "Master") end, 150, "The sound for the alert. Picking one plays it.")
	y = y - 40
	Head(c, "Map pins", 16, y); y = y - 28
	Option(c, "pins", "Show wisp pins on the world map", "Green pins are spots you found. Violet pins are spots other players shared and you have not confirmed.", 16, y); y = y - 26
	Option(c, "pinsMine", "Pins for my own finds", "Green pins.", 36, y); y = y - 26
	Option(c, "pinsShared", "Pins for spots shared by other players", "Violet pins, marked unconfirmed until the wisp reacts for you at that spot.", 36, y); y = y - 26
	Option(c, "pinsKnown", "Pins for known places", "Amber pins for the known places that come with a map position. Places without a position are only listed in the Places view.", 36, y); y = y - 38
	Head(c, "Sharing", 16, y); y = y - 28
	Option(c, "share", "Share my spots with other Wisp Watch players", "When you find a NEW spot, its map, position and spell id are sent quietly over a hidden addon channel, to your guild and to your group. No free text is sent; nothing shows in chat. Other players see your character name as the finder, and spots they pass on keep their finder's name.", 16, y); y = y - 26
	Option(c, "receive", "Receive spots shared by other players", "Accepts spots from other players. They are kept apart from your own finds and marked unconfirmed.", 16, y); y = y - 40
	Option(c, "notify", "Tell me in chat when new spots from other players arrive", "One short line per batch, for example: Wisp Watch: 4 new spots from other players. Off by default; nothing else is ever written to chat.", 16, y); y = y - 26
	Option(c, "versions", "Tell me about new versions", "One chat line per session when at least two other players run a newer Wisp Watch. On by default.", 16, y); y = y - 26 -- 0.1.19
	UI.statusText = Para(c, "", 16, y, wrapW); y = y - 52
	Head(c, "Window", 16, y); y = y - 28
	Option(c, "fade", "Fade the wisp log when the mouse is away", "The window fades after a few seconds without the mouse.", 16, y); y = y - 26
	Option(c, "minimap", "Show the minimap button", "The round button on the minimap. Left-click opens the wisp log, right-click opens the settings. Drag it to move it.", 16, y); y = y - 38
	local b1 = W.Button(c, "Open the wisp log", 160, 24, function() UI.Show() end, "Open the wisp log", "Your finds and the spots others shared.")
	b1:SetPoint("TOPLEFT", c, "TOPLEFT", 16, y)
	local b2 = W.Button(c, "Test the alert", 130, 24, function() WW.Test() end, "Test the alert", "Shows the alert and plays the sound. Nothing is logged or shared.")
	b2:SetPoint("LEFT", b1, "RIGHT", 8, 0)
	c:SetHeight(math.max(200, -y + 24 + 20)) -- content bottom = the buttons, plus a margin
	UI.optionsContentHeight = -y + 24 + 20
	p:SetScript("OnShow", function() FitChild(); UI.SyncPanel() end)
	UI.panel = p
	local S = _G.Settings
	if type(S) == "table" and S.RegisterCanvasLayoutCategory and S.RegisterAddOnCategory then
		local ok, cat = pcall(S.RegisterCanvasLayoutCategory, p, p.name)
		if ok and cat then pcall(S.RegisterAddOnCategory, cat); UI.category = cat end
	elseif type(_G.InterfaceOptions_AddCategory) == "function" then
		pcall(_G.InterfaceOptions_AddCategory, p)
	end
	return p
end
function UI.SyncPanel()
	for _, cb in ipairs(checks) do cb:Refresh() end
	if UI.soundDD then UI.soundDD:Refresh() end
	if UI.statusText then
		local id = WW.Share and WW.Share.ChannelId()
		UI.statusText:SetText(BrownBlue("Sharing:", (WW.Share and WW.Share.Describe()) or "off"))
	end
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- The log window
-- ---------------------------------------------------------------------------------------------------------------------------
local function MakeWindow(globalName, cfg, title, w, h)
	local f = CreateFrame("Frame", globalName, UIParent, BT)
	f:SetSize(w, h); f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:Hide()
	W.ApplyDialogFrame(f)
	W.TitleIcon(f, WW.ICON_TEX)
	f.title = W.GoldTitle(f, title)
	W.MakeMovable(f, cfg)
	W.RestorePosition(f, cfg, 0, 0)
	f.cfg = cfg
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	close:SetScript("OnClick", function(_, button)
		if W.RightClick(button) then return end
		f:Hide()
	end)
	W.Tip(close, "Close")
	f.close = close
	f.body = CreateFrame("Frame", nil, f); f.body:SetAllPoints()
	f.min = W.MinButton(f, close, function() return cfg.minimized end, function() cfg.minimized = not cfg.minimized; f:ApplyMinimized() end, -2)
	f.lock = W.MakePadlock(f, function() return cfg.locked end, function(v)
		cfg.locked = v and true or false
		W.SetEscClosable(globalName, not cfg.locked)
	end)
	f.lock:SetPoint("RIGHT", f.min, "LEFT", 2, 0)
	f.fullH = h
	function f:ApplyMinimized()
		if cfg.minimized then self.body:Hide(); self:SetHeight(MIN_H) else self.body:Show(); self:SetHeight(self.fullH) end
		self.min:Apply()
	end
	W.SetEscClosable(globalName, not cfg.locked)
	W.CtrlRightFrame(f)
	W.AttachFade(f, function() return { on = WW.Opt("fade"), alpha = WW.Opt("fadeAlpha") } end)
	return f
end

local clearArm = {}
local function TwoClick(key, btn, idle, armed, action)
	local now = WW.Now()
	if clearArm[key] and now - clearArm[key] <= 5 then
		clearArm[key] = nil; btn:SetText(idle); action()
	else
		clearArm[key] = now; btn:SetText(armed)
		if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(5, function() if clearArm[key] and WW.Now() - clearArm[key] >= 5 then clearArm[key] = nil; btn:SetText(idle) end end) end
	end
end

-- a subtle neutral hover for list rows (0.1.3). The old blue glow was Blizzard's UI-Common-MouseHilight, which is far too strong on a row.
local HOVER = { 1, 1, 1, 0.07 }
local TOGGLE_OPEN, TOGGLE_CLOSED = "Interface\\Buttons\\UI-MinusButton-Up", "Interface\\Buttons\\UI-PlusButton-Up"
local function PlainLeft(button)
	if button ~= "LeftButton" then return false end
	return not ((_G.IsShiftKeyDown and _G.IsShiftKeyDown()) or (_G.IsControlKeyDown and _G.IsControlKeyDown()) or (_G.IsAltKeyDown and _G.IsAltKeyDown()))
end
local function EnsureRow(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, main.listChild)
	r:SetHeight(ROW_H)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(1, 1, 1, 0.04)
	r.hover = r:CreateTexture(nil, "HIGHLIGHT"); r.hover:SetAllPoints(); r.hover:SetColorTexture(HOVER[1], HOVER[2], HOVER[3], HOVER[4])
	r.toggle = r:CreateTexture(nil, "OVERLAY"); r.toggle:SetSize(14, 14); r.toggle:SetPoint("LEFT", r, "LEFT", 6, 0); r.toggle:Hide()
	r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 6, -4); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
	r.text:SetJustifyH("LEFT"); r.text:SetJustifyV("TOP"); r.text:SetWordWrap(true)
	r.del = W.RemoveButton(r, function(btn)
		-- 0.1.14: Shift+left-click the remove button of a shared spot asks to ignore its reporter (the spot itself stays until confirmed)
		if r.onIgnoreShift and _G.IsShiftKeyDown and _G.IsShiftKeyDown()
			and not ((_G.IsControlKeyDown and _G.IsControlKeyDown()) or (_G.IsAltKeyDown and _G.IsAltKeyDown())) then
			r.onIgnoreShift(); return
		end
		if r.onDelete then r.onDelete() end
	end, "Delete this entry", "Removes this line from the list.")
	r.del:SetPoint("RIGHT", r, "RIGHT", -4, 0) -- 0.1.18: vertically centred in the row
	r.check = r:CreateTexture(nil, "OVERLAY"); r.check:SetSize(16, 16); r.check:SetPoint("RIGHT", r, "RIGHT", -6, 0) -- 0.1.24: visited mark
	r.check:SetTexture(CHECK_TEX); r.check:Hide()
	r:SetScript("OnEnter", function(self)
		if not (self.full or self.hint) then return end
		_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		_G.GameTooltip:SetText(self.tipTitle or "Wisp spot", 1, 0.82, 0)
		for _, l in ipairs(self.full or {}) do _G.GameTooltip:AddLine(l, 0.6, 0.75, 1, true) end
		if self.hint then _G.GameTooltip:AddLine(self.hint, 0.75, 0.9, 0.75, true) end
		if self.ignoreHint then -- 0.1.14
			_G.GameTooltip:AddLine("Red X: remove this spot", 0.75, 0.9, 0.75, true)
			_G.GameTooltip:AddLine("Shift+click the red X: ignore the player who shared it", 0.75, 0.9, 0.75, true)
		end
		_G.GameTooltip:AddLine("Ctrl+right-click: settings", 0.5, 0.5, 0.5)
		_G.GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self, button)
		if button == "LeftButton" and self.onShiftClick and _G.IsShiftKeyDown and _G.IsShiftKeyDown()
			and not ((_G.IsControlKeyDown and _G.IsControlKeyDown()) or (_G.IsAltKeyDown and _G.IsAltKeyDown())) then -- 0.1.16
			local ok, err = pcall(self.onShiftClick); if not ok then WW.Report("row shift click", err) end
			return
		end
		if button == "RightButton" and self.whisperName and UI.RulesetBlocksWhisper and UI.RulesetBlocksWhisper(self.whisperName) then -- 0.1.33
			return
		end
		if button == "RightButton" and self.whisperName and not (_G.IsControlKeyDown and _G.IsControlKeyDown())
			and not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and not (_G.IsAltKeyDown and _G.IsAltKeyDown()) then -- 0.1.31: plain right-click: whisper
			local ok, err = pcall(UI.Whisper, self.whisperName, self.whisperRaw); if not ok then WW.Report("whisper", err) end
			return
		end
		if button == "RightButton" and self.onRightClick and not (_G.IsControlKeyDown and _G.IsControlKeyDown())
			and not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and not (_G.IsAltKeyDown and _G.IsAltKeyDown()) then -- 0.1.38: plain right-click on a find: note
			local ok, err = pcall(self.onRightClick); if not ok then WW.Report("row right click", err) end
			return
		end
		if not PlainLeft(button) then return end
		local fn = self.onClick
		if fn then local ok, err = pcall(fn); if not ok then WW.Report("row click", err) end end
	end)
	W.CtrlRightFrame(r)
	rows[i] = r
	return r
end

-- zone headers fold and unfold; the state is saved in the addon's own saved variables (TrailnotesWispWatchDB.collapsed)
function UI.IsCollapsed(key) return WW.DB().collapsed[key] == true end
function UI.SetCollapsed(key, on) WW.DB().collapsed[key] = on and true or nil end
function UI.ToggleZone(key) UI.SetCollapsed(key, not UI.IsCollapsed(key)); UI.Refresh() end
-- 0.1.16: player sub-headers fold for this session only (not saved)
UI.playerCollapsed = {}
function UI.PlayerCollapsed(name) return UI.playerCollapsed[name] == true end
function UI.TogglePlayer(name) UI.playerCollapsed[name] = (not UI.PlayerCollapsed(name)) or nil; UI.Refresh() end

-- a click on a row: show the place on the world map (out of combat). t = { map | group, x, y, kind, title, lines }
function UI.ShowOnMap(t)
	if type(t) ~= "table" then return false end
	local map = t.map
	if not map and t.group then map = WW.KnownGroupMap(t.group) end
	if not (WW.Pins and WW.Pins.OpenMap) then return false end
	local ok, why = WW.Pins.OpenMap(map, t.x, t.y, t.kind, t.title, t.lines)
	if not ok then WW.Print("%s", LABEL .. "Can't show this place on the map: " .. tostring(why or "unknown") .. ".|r") end
	return ok
end

local function OwnRow(e, inZone) -- inZone (0.1.33): under a zone header, so the line leaves out the zone name
	local zone = e.zone or "unknown zone"
	local tag = WW.TagColored(e)
	local seen = WW.SeenText(e) -- 0.1.25: "seen 2x, last 23:20" on a row that folds repeat finds
	local label = WW.FindLabel and WW.FindLabel(e) or nil -- 0.1.38: a find that matched a known place by position shows that place's name
	local shownSub = label or e.sub
	local place = inZone and (shownSub and WW.Esc(shownSub) or WW.Esc(zone)) or (WW.Esc(zone) .. (shownSub and (" - " .. WW.Esc(shownSub)) or ""))
	local l1 = LABEL .. WW.Stamp(e.t) .. RESET .. "  " .. VALUE .. place .. RESET .. (tag and ("   " .. tag) or "")
		.. (seen and ("   " .. VALUE .. seen .. RESET) or "")
	local at = (e.x and e.y) and string.format("%.1f, %.1f", e.x, e.y) or "no map point here"
	local l2 = LABEL .. "At|r " .. VALUE .. at .. RESET .. "   " .. LABEL .. "On|r " .. VALUE .. ((e.src == "self") and "you" or "the wisp") .. RESET
		.. "   " .. LABEL .. "By|r " .. VALUE .. WW.Esc(e.char or "?") .. RESET .. (e.spell and ("   " .. LABEL .. "Spell|r " .. VALUE .. e.spell .. RESET) or "")
	local full = { WW.Stamp(e.t), (e.zone or "?") .. (e.sub and (" - " .. e.sub) or ""), "Position " .. at,
		"Character " .. tostring(e.char or "?"), (e.src == "self") and "Seen on you" or "Seen on the wisp",
		e.spell and ("Spell id " .. e.spell) or "Spell id not readable", (WW.Tag(e) or "") }
	if seen then full[#full + 1] = "Found " .. (tonumber(e.n) or 1) .. " times here; the latest " .. WW.Stamp(tonumber(e.last) or e.t) end
	if label then table.insert(full, 3, "Known place: " .. label .. (e.sub and (" (subzone " .. e.sub .. ")") or "")) end
	if e.note then full[#full + 1] = "Note: " .. e.note end
	local l3 = e.note and ("\n" .. LABEL .. "Note|r " .. VALUE .. WW.Esc(e.note) .. RESET) or "" -- 0.1.38: the note, on its own line
	return l1 .. "\n" .. l2 .. l3, full
end
local function SharedRow(s, grouped, inZone) -- inZone (0.1.30): under a zone header, so the line leaves out the zone name
	local names = WW.Share.ReporterNames(s)
	if grouped then -- 0.1.16: under the original reporter's header; the other reporters are listed as "also"
		local orig = WW.Share.OriginalReporter(s)
		local others = {}
		for _, n in ipairs(names) do if n ~= orig then others[#others + 1] = n end end
		names = others
		if #others == 0 then
			local count = WW.Share.ReporterCount(s)
			local l1 = SHARED .. WW.Stamp(s.last) .. "  " .. (inZone and (s.sub and WW.Esc(s.sub) or WW.Esc(MapName(s.map))) or (WW.Esc(MapName(s.map)) .. (s.sub and (" - " .. WW.Esc(s.sub)) or ""))) .. "|r   " .. WW.WARN .. "unconfirmed|r"
			local l2 = LABEL .. "At|r " .. SHARED .. string.format("%.1f, %.1f", s.x, s.y) .. RESET
			local full = { MapName(s.map) .. (s.sub and (" - " .. s.sub) or ""), string.format("Position %.1f, %.1f", s.x, s.y), "Shared by " .. tostring(orig or "?"),
				count .. " reporter(s), last " .. WW.Stamp(s.last), "Unconfirmed until the wisp reacts for you here.", s.spell and s.spell > 0 and ("Spell id " .. s.spell) or "" }
			for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
			return l1 .. "\n" .. l2, full
		end
		local shown = {}
		for i = 1, math.min(#names, 3) do shown[#shown + 1] = WW.Esc(WW.Short(names[i])) end
		local who = table.concat(shown, ", ") .. ((#names > 3) and (" +" .. (#names - 3)) or "")
		local l1 = SHARED .. WW.Stamp(s.last) .. "  " .. (inZone and (s.sub and WW.Esc(s.sub) or WW.Esc(MapName(s.map))) or (WW.Esc(MapName(s.map)) .. (s.sub and (" - " .. WW.Esc(s.sub)) or ""))) .. "|r   " .. WW.WARN .. "unconfirmed|r"
		local l2 = LABEL .. "At|r " .. SHARED .. string.format("%.1f, %.1f", s.x, s.y) .. RESET .. "   " .. LABEL .. "also:|r " .. SHARED .. who .. RESET
		local full = { MapName(s.map) .. (s.sub and (" - " .. s.sub) or ""), string.format("Position %.1f, %.1f", s.x, s.y), "Shared by " .. tostring(orig or "?") .. ", also: " .. table.concat(others, ", "),
			"Unconfirmed until the wisp reacts for you here.", s.spell and s.spell > 0 and ("Spell id " .. s.spell) or "" }
		for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
		return l1 .. "\n" .. l2, full
	end
	local shown = {}
	for i = 1, math.min(#names, 3) do shown[#shown + 1] = WW.Esc(WW.Short(names[i])) end
	local count = WW.Share.ReporterCount(s)
	local who = table.concat(shown, ", ") .. ((#names > 3) and (" +" .. (#names - 3)) or "")
	local l1 = SHARED .. WW.Stamp(s.last) .. "  " .. (inZone and (s.sub and WW.Esc(s.sub) or WW.Esc(MapName(s.map))) or (WW.Esc(MapName(s.map)) .. (s.sub and (" - " .. WW.Esc(s.sub)) or ""))) .. "|r   " .. WW.WARN .. "unconfirmed|r"
	local l2 = LABEL .. "At|r " .. SHARED .. string.format("%.1f, %.1f", s.x, s.y) .. RESET .. "   " .. LABEL .. "Shared by|r " .. SHARED .. who .. RESET
		.. "   " .. SHARED .. count .. ((count == 1) and " reporter" or " reporters") .. RESET
	local full = { MapName(s.map) .. (s.sub and (" - " .. s.sub) or ""), string.format("Position %.1f, %.1f", s.x, s.y), "Shared by " .. table.concat(WW.Share.ReporterNames(s), ", "),
		count .. " reporter(s), last " .. WW.Stamp(s.last), "Unconfirmed until the wisp reacts for you here.", s.spell and s.spell > 0 and ("Spell id " .. s.spell) or "" }
	for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
	return l1 .. "\n" .. l2, full
end

local CONFIRMED = "|cff4dff66"
local KNOWN = "|cffffb840" -- amber: bundled known places (same colour as their map pins)
-- 0.1.17: "Shared by <first reporter>" (+N when others also reported it); the tooltip lists every name
local function ReporterOrder(g)
	local orig = WW.Share and WW.Share.OriginalReporter and WW.Share.OriginalReporter({ by = g.by }) or nil
	local rest = {}
	for name in pairs(g.by or {}) do if name ~= orig then rest[#rest + 1] = name end end
	table.sort(rest)
	local all = {}
	if orig then all[1] = orig end
	for _, n in ipairs(rest) do all[#all + 1] = n end
	return orig, all
end
function UI.SharedByText(g)
	if not (g.reporters and g.reporters > 0) then return "" end
	local orig, all = ReporterOrder(g)
	if not orig then return "   " .. LABEL .. "Shared by|r " .. SHARED .. g.reporters .. ((g.reporters == 1) and " player" or " players") .. RESET end
	local extra = math.max(#all, g.reporters) - 1
	return "   " .. LABEL .. "Shared by|r " .. SHARED .. WW.Esc(orig) .. ((extra > 0) and (" +" .. extra) or "") .. RESET
end
function UI.SharedByPlain(g)
	local orig, all = ReporterOrder(g)
	if not orig then return "Reported by other players: " .. tostring(g.reporters or 0) end
	return "Shared by: " .. table.concat(all, ", ")
end

local function RuinRow(g)
	local name = g.sub and WW.Esc(g.sub) or "(no subzone name)"
	local status = (g.status == "confirmed") and (CONFIRMED .. "confirmed, yours|r") or (SHARED .. "shared, unconfirmed|r")
	local l1 = ((g.status == "confirmed") and VALUE or SHARED) .. name .. RESET .. "   " .. status
	local l2 = LABEL .. "Triggers|r " .. VALUE .. g.mine .. RESET
		.. "   " .. LABEL .. "First at|r " .. VALUE .. ((g.x and g.y) and string.format("%.1f, %.1f", g.x, g.y) or "?") .. RESET
		.. UI.SharedByText(g) -- 0.1.17
	local full = { g.sub or "(no subzone name)", (g.status == "confirmed") and "Confirmed: the wisp reacted here for you." or "Unconfirmed: only other players reported it.",
		"Triggers for you: " .. g.mine, "First coordinates: " .. ((g.x and g.y) and string.format("%.1f, %.1f", g.x, g.y) or "?"),
		UI.SharedByPlain(g), "Last: " .. WW.Stamp(g.last or 0), g.spell and ("Spell id " .. g.spell) or "" }
	for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
	return l1 .. "\n" .. l2, full
end

local function KnownRow(zone, p)
	local at = (p.pin and p.x and p.y) and string.format("%.1f, %.1f", p.x, p.y) or "no position, no map pin"
	local unc = p.unconfirmed and ("   " .. WW.WARN .. "(unconfirmed)|r") or "" -- 0.1.23: orange, like the other "unconfirmed" marks
	local l1 = VALUE .. WW.Esc(p.n) .. RESET .. unc .. (p.notRuin and ("   " .. WW.WARN .. "not a ruin|r") or "") .. (p.found and ("   " .. CONFIRMED .. "you triggered it too|r") or "")
	local l2 = LABEL .. "At|r " .. VALUE .. at .. RESET .. "   " .. LABEL .. "Source|r " .. VALUE .. "known place|r"
	local l3 = LABEL .. "Reported by|r " .. VALUE .. WW.KnownCreditText(p) .. RESET -- 0.1.12
	local full = { zone .. " - " .. p.n .. (p.unconfirmed and " (unconfirmed)" or ""), "Reported by " .. WW.KnownCreditText(p) .. " (bundled with the addon, not from your own finds).", "Position: " .. at,
		p.notRuin and "The reports say this is not a ruin; the wisp reacts here anyway." or "", p.found and "The wisp has reacted for you here too." or "You have not triggered it here yourself yet." }
	for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
	return l1 .. "\n" .. l2 .. "\n" .. l3, full
end

local function Pos(x, y) return (x and y) and string.format("%.1f, %.1f", x, y) or nil end

-- 0.1.8: own finds in the Known places part of the Places view. Green = the colour of your own-find map pins (0.30, 1.00, 0.40).
local OWNFIND = "|cff4dff66"
local function OwnDate(t) return WW.Stamp(t or 0) end
local function OwnFindRow(o)
	local name = o.sub and WW.Esc(o.sub) or "(no subzone name)"
	local at = Pos(o.x, o.y) or "no map point here"
	local l1 = OWNFIND .. name .. RESET .. "   " .. OWNFIND .. "Your find|r"
	local l2 = LABEL .. "At|r " .. OWNFIND .. at .. RESET .. "   " .. LABEL .. "Date|r " .. VALUE .. OwnDate(o.last or o.first) .. RESET
		.. ((o.n or 1) > 1 and ("   " .. LABEL .. "Triggers|r " .. VALUE .. o.n .. RESET) or "")
	local full = { (o.zone or "?") .. " - " .. (o.sub or "(no subzone name)"), "Your find: the wisp reacted here for you.", "Position: " .. at,
		"Triggers: " .. (o.n or 1), "Last: " .. OwnDate(o.last or o.first), "First: " .. OwnDate(o.first) }
	for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
	return l1 .. "\n" .. l2, full
end
local function BothRow(zone, p, o)
	local at = Pos(o.x, o.y) or ((p.pin and p.x and p.y) and string.format("%.1f, %.1f", p.x, p.y)) or "no position, no map pin"
	local l1 = OWNFIND .. WW.Esc(p.n) .. RESET .. (p.unconfirmed and ("   " .. WW.WARN .. "(unconfirmed)|r") or "") .. "   " .. OWNFIND .. "Your find|r" .. (p.notRuin and ("   " .. WW.WARN .. "not a ruin|r") or "")
	local l2 = LABEL .. "At|r " .. OWNFIND .. at .. RESET .. "   " .. LABEL .. "Date|r " .. VALUE .. OwnDate(o.last or o.first) .. RESET
		.. "   " .. KNOWN .. "also a known place|r"
	local l3 = LABEL .. "Reported by|r " .. VALUE .. WW.KnownCreditText(p) .. RESET -- 0.1.12
	local full = { zone .. " - " .. p.n .. (p.unconfirmed and " (unconfirmed)" or ""), "Your find: the wisp reacted here for you. Also a known place.", "Reported by " .. WW.KnownCreditText(p), "Position: " .. at,
		"Triggers: " .. (o.n or 1), "Last: " .. OwnDate(o.last or o.first), p.notRuin and "The reports say this is not a ruin; the wisp reacts here anyway." or "" }
	for i, l in ipairs(full) do full[i] = (l:gsub("|", "||")) end
	return l1 .. "\n" .. l2 .. "\n" .. l3, full
end


-- 0.1.17: a Places row grows when its second line (with the sharer's name) wraps, so a long name is never cut off
local function RuinRowHeight(g)
	local _, all = ReporterOrder(g)
	local plain = "Triggers 00   First at 100.0, 100.0" .. ((g.reporters or 0) > 0 and ("   Shared by " .. (all[1] or "00 players") .. ((#all > 1) and " +00" or "")) or "")
	return ROW_H + 16 * math.max(0, math.ceil(#plain / 68) - 1)
end

-- 0.1.24: a check mark at the end of a visited known place row; the tooltip says when
local function MarkVisited(r, zone, p)
	if not (r.check and WW.VisitedText) then return end
	local line = WW.VisitedText(zone, p.n)
	if not line then return end
	r.check:Show()
	r.full = r.full or {}
	local copy = {}
	for i, l in ipairs(r.full) do copy[i] = l end
	copy[#copy + 1] = (line:gsub("|", "||"))
	r.full = copy
end

-- 0.1.29: a header's text. When every place of a Known places zone (or of all known places) is visited, only the "(visited/total)"
-- count turns green, the same green as "Your find"; the rest of the header keeps its normal colour.
local DONE_GREEN = "|cff4dff66"
function UI.HeadText(it, colour)
	colour = colour or (it.shared and SHARED or (it.known and KNOWN or LABEL))
	if it.allDone then
		local pre, cnt, post = it.head:match("^(.*%()(%d+/%d+)(%).*)$")
		if pre then return colour .. pre .. DONE_GREEN .. cnt .. "|r" .. colour .. post .. RESET end
	end
	return colour .. it.head .. RESET
end

-- 0.1.31: right-click a sharer's player header: open the chat edit box with "/w <exact stored name>", plus "-Realm" when the
-- realm was stored and differs from the player's own realm. The name is the stored key itself, never retyped.
-- 0.1.32: "/w <name> ". The name is the reporter string exactly as received when a share stored it (0.1.32 on), else the stored
-- name key. No realm is ever added: WoW Forever has no realms (rulesets), and 0.1.31 never stored one.
function UI.WhisperText(name, raw)
	local n = (type(raw) == "string" and raw ~= "") and raw or name
	if type(n) ~= "string" or n == "" then return nil end
	return "/w " .. n .. " "
end
function UI.Whisper(name, raw)
	local t = UI.WhisperText(name, raw)
	if not t then return false end
	local tell = (type(_G.ChatFrameUtil) == "table" and type(_G.ChatFrameUtil.SendTell) == "function" and _G.ChatFrameUtil.SendTell) or _G.ChatFrame_SendTell
	if type(tell) == "function" and pcall(tell, (t:sub(4, -2))) then return true end -- the game's own tell, as another Trailnotes addon does for two-part names
	if type(_G.ChatFrame_OpenChat) == "function" and pcall(_G.ChatFrame_OpenChat, t) then return true end
	WW.Print("%s", LABEL .. "Type this to whisper:|r " .. VALUE .. WW.Esc(t) .. RESET)
	return false
end

-- what a row shows and does. it = one item; r = the row frame (reset by the caller)
local function FillRow(r, it, d)
	if it.head then
		local colour = it.shared and SHARED or (it.known and KNOWN or LABEL)
		r.text:SetText(it.player and UI.PlayerHeadText and UI.PlayerHeadText(it, colour) or UI.HeadText(it, colour)) -- 0.1.32: no realm in the header (Forever has no realms); 0.1.33: ruleset tag
		if it.player then -- 0.1.16: a player sub-header inside "Shared by other players"
			local closed = UI.PlayerCollapsed(it.player)
			r.toggle:SetTexture(closed and TOGGLE_CLOSED or TOGGLE_OPEN); r.toggle:Show()
			r.toggle:ClearAllPoints(); r.toggle:SetPoint("LEFT", r, "LEFT", 22, 0)
			r.text:ClearAllPoints(); r.text:SetPoint("LEFT", r, "LEFT", 42, 0); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
			r.tipTitle = it.player; r.full = { "Shared spots first reported by " .. it.player .. "." }
			r.hint = (closed and "Click: expand" or "Click: collapse") .. ".  Shift+click: ignore this player.  " .. (UI.WhisperHint and UI.WhisperHint(it.player) or "Right-click: whisper") -- 0.1.33
			r.whisperName = it.player; r.whisperRaw = it.raw -- 0.1.32
			local name = it.player
			r.onClick = function() UI.TogglePlayer(name) end
			r.onShiftClick = function() UI.AskIgnore({ by = { [name] = 1 } }) end
		elseif it.key then
			local closed = UI.IsCollapsed(it.key)
			r.toggle:SetTexture(closed and TOGGLE_CLOSED or TOGGLE_OPEN); r.toggle:Show()
			if it.fzone then -- 0.1.33: a zone under "Your finds", one step in
				r.toggle:ClearAllPoints(); r.toggle:SetPoint("LEFT", r, "LEFT", 22, 0)
				r.text:ClearAllPoints(); r.text:SetPoint("LEFT", r, "LEFT", 42, 0); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
			elseif it.szone then -- 0.1.30: a zone under a player header, one step further in (player: toggle 22, text 42)
				r.toggle:ClearAllPoints(); r.toggle:SetPoint("LEFT", r, "LEFT", 38, 0)
				r.text:ClearAllPoints(); r.text:SetPoint("LEFT", r, "LEFT", 58, 0); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
			else
				r.text:ClearAllPoints(); r.text:SetPoint("LEFT", r, "LEFT", 26, 0); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
			end
			r.tipTitle = it.head; r.full = nil
			r.hint = closed and "Click: expand" or "Click: collapse"
			local key = it.key
			r.onClick = function() UI.ToggleZone(key) end
		end
	elseif it.imp then -- 0.1.44: an imported place
		local p = it.imp
		local at = (p.x and p.y) and string.format("%.1f, %.1f", p.x, p.y) or "somewhere in this subzone"
		r.text:SetText(LABEL .. "Imported:|r " .. VALUE .. WW.Esc(p.sub or "?") .. "  " .. at .. (p.zone and ("  (" .. WW.Esc(p.zone) .. ")") or "") .. RESET)
		r.full = { "Imported place: " .. (p.sub or "?"), "Position: " .. at, "Added with Import. Remove imported deletes all imported places." }
		r.tipTitle = "Imported place"
		if it.inZone then -- 0.1.46: under a zone header in the Finds view, one step further in
			r.text:ClearAllPoints(); r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 42, -4); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
		end
		if p.map and p.x and p.y then
			local tg = { map = p.map, x = p.x, y = p.y, kind = "known", title = "Imported place: " .. WW.Esc(p.sub or "?"), lines = { (p.zone and WW.Esc(p.zone) .. " - " or "") .. WW.Esc(p.sub or "?"), string.format("%.1f, %.1f", p.x, p.y) } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		end
	elseif it.empty then
		r.text:SetText(VALUE .. it.empty .. RESET)
	elseif it.wisdom then -- 0.1.34
		local e = it.wisdom
		local t, full = UI.WisdomRow(e)
		r.text:SetText(t); r.full = full; r.tipTitle = "Ancient Wisdom received"
		r.del:Show(); r.onDelete = function()
			local wl = WW.WisdomLog()
			for i, o in ipairs(wl) do if o == e then table.remove(wl, i); break end end
			UI.Refresh()
		end
		if e.map and e.x and e.y then
			local tg = { map = e.map, x = e.x, y = e.y, kind = "mine", title = "Ancient Wisdom received",
				lines = { WW.Esc(e.zone or "?") .. (e.sub and (" - " .. WW.Esc(e.sub)) or ""), Pos(e.x, e.y) } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		else r.hint = "No map point for this entry" end
	elseif it.own then
		local e = it.own
		local t, full = OwnRow(e, it.inZone)
		if it.inZone then -- 0.1.33: under a zone header, one step further in (zone: toggle 22, text 42)
			r.text:ClearAllPoints(); r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 42, -4); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
		end
		r.text:SetText(t); r.full = full; r.tipTitle = "Your find"
		r.del:Show(); r.onDelete = function()
			for i, o in ipairs(d.log) do if o == e then table.remove(d.log, i); break end end
			if WW.Pins then WW.Pins:Refresh() end
			UI.Refresh()
		end
		r.onRightClick = function() UI.EditNote(e) end -- 0.1.38
		local noteHint = "Right-click: " .. (e.note and "edit the note" or "add a note")
		if e.map then
			local tl = { WW.Esc(e.zone or "?") .. (e.sub and (" - " .. WW.Esc(e.sub)) or ""), Pos(e.x, e.y) or "no map point here" }
			if e.note then tl[#tl + 1] = "Note: " .. WW.Esc(e.note) end
			local tg = { map = e.map, x = e.x, y = e.y, kind = "mine", title = "Your find" .. (e.sub and (": " .. WW.Esc(e.sub)) or ""), lines = tl }
			r.hint = "Click: show on map.  " .. noteHint; r.onClick = function() UI.ShowOnMap(tg) end
		else r.hint = "No map point for this find.  " .. noteHint end
	elseif it.ruin then
		local g = it.ruin
		local t, full = RuinRow(g)
		r.text:SetText(t); r.full = full; r.tipTitle = "Place"
		if g.map then
			local tg = { map = g.map, x = g.x, y = g.y, kind = (g.status == "confirmed") and "mine" or "shared", title = g.sub and WW.Esc(g.sub) or "Wisp spot",
				lines = { WW.MapName(g.map) .. (g.sub and (" - " .. WW.Esc(g.sub)) or ""), Pos(g.x, g.y) or "no position" } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		end
	elseif it.of then -- 0.1.8: your own find in the Known places part
		local o = it.of
		local t, full = OwnFindRow(o)
		r.text:SetText(t); r.full = full; r.tipTitle = "Your find"
		if o.map and o.x and o.y then
			local tg = { map = o.map, x = o.x, y = o.y, kind = "mine", title = "Your find" .. (o.sub and (": " .. WW.Esc(o.sub)) or ""),
				lines = { WW.Esc(o.zone or "?") .. (o.sub and (" - " .. WW.Esc(o.sub)) or ""), Pos(o.x, o.y) } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		else r.hint = "No map point for this find" end
	elseif it.both then -- 0.1.8: a known place that is also your find
		local p, o, grp = it.both.p, it.both.o, it.kg
		local t, full = BothRow(it.kz, p, o)
		r.text:SetText(t); r.full = full; r.tipTitle = "Your find, also a known place"
		MarkVisited(r, it.kz, p)
		if o.map and o.x and o.y then
			local tg = { map = o.map, x = o.x, y = o.y, kind = "mine", title = "Your find: " .. WW.Esc(p.n),
				lines = { WW.Esc(it.kz) .. " - " .. WW.Esc(p.n), Pos(o.x, o.y), "Also a known place" } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		elseif grp and grp.mapped ~= false then
			local tg = { group = grp, x = p.pin and p.x or nil, y = p.pin and p.y or nil, kind = "known", title = "Known place: " .. WW.Esc(p.n),
				lines = { WW.Esc(it.kz) .. " - " .. WW.Esc(p.n), (p.pin and Pos(p.x, p.y)) or "no position, shown on the zone map", "Reported by " .. WW.KnownCreditText(p) } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		else r.hint = "No map for this place" end
	elseif it.kp then
		local p, grp = it.kp, it.kg
		local t, full = KnownRow(it.kz, p)
		r.text:SetText(t); r.full = full; r.tipTitle = "Known place"
		MarkVisited(r, it.kz, p)
		if grp and grp.mapped ~= false then
			local tg = { group = grp, x = p.pin and p.x or nil, y = p.pin and p.y or nil, kind = "known", title = "Known place: " .. WW.Esc(p.n),
				lines = { WW.Esc(it.kz) .. " - " .. WW.Esc(p.n), (p.pin and Pos(p.x, p.y)) or "no position, shown on the zone map", "Reported by " .. WW.KnownCreditText(p) } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		else r.hint = "No map for this place" end
	elseif it.spot then
		local sp = it.spot
		local t, full = SharedRow(sp, it.grouped, it.inZone)
		r.text:SetText(t); r.full = full; r.tipTitle = "Shared spot (unconfirmed)"
		r.del:Show(); r.onDelete = function() WW.Share.Remove(sp); UI.Refresh() end
		r.onIgnoreShift = function() UI.AskIgnore(sp) end -- 0.1.14
		r.ignoreHint = true
		if sp.map then
			local tg = { map = sp.map, x = sp.x, y = sp.y, kind = "shared", title = "Shared spot" .. (sp.sub and (": " .. WW.Esc(sp.sub)) or ""),
				lines = { WW.MapName(sp.map) .. (sp.sub and (" - " .. WW.Esc(sp.sub)) or ""), Pos(sp.x, sp.y) or "no position", "Unconfirmed until the wisp reacts for you here." } }
			r.hint = "Click: show on map"; r.onClick = function() UI.ShowOnMap(tg) end
		end
	end
end

local function BuildItems(view, d)
	local items = {}
	if view == "ruins" then -- the Places view (saved view key kept from before the rename)
		local zones = WW.Ruins()
		for _, z in ipairs(zones) do
			local key = "p:" .. z.zone
			items[#items + 1] = { head = z.zone .. " (" .. #z.subs .. ")", key = key }
			if not UI.IsCollapsed(key) then for _, g in ipairs(z.subs) do items[#items + 1] = { ruin = g } end end
		end
		-- 0.1.44: places imported as text, kept apart from your own finds (source = "import")
		local imp = WW.ImportedShown and WW.ImportedShown() or (WW.Imported and WW.Imported() or {}) -- 0.1.49: distinct new subzones
		if #imp > 0 then
			items[#items + 1] = { head = "Imported places (" .. #imp .. ")", key = "i:*" }
			if not UI.IsCollapsed("i:*") then
				for _, p in ipairs(imp) do items[#items + 1] = { imp = p } end
			end
		end
		if #zones == 0 then items[#items + 1] = { empty = "No spots of your own yet. Spots you find and spots other players share are grouped here by zone and subzone." } end
		-- 0.1.8: the known places plus your own finds, merged where the subzone name matches
		local known = (WW.KnownPlacesWithOwn and WW.KnownPlacesWithOwn()) or {}
		local total, pinned = WW.KnownCount()
		local vAll = WW.VisitProgress and select(1, WW.VisitProgress()) or nil -- 0.1.24: visited/total, like the top line
		local tAll = WW.VisitProgress and select(2, WW.VisitProgress()) or nil
		items[#items + 1] = { head = "Known places (" .. (vAll and (vAll .. "/") or "") .. total .. ")", known = true, key = "k:*",
			allDone = (vAll ~= nil and tAll ~= nil and tAll > 0 and vAll >= tAll) or nil } -- 0.1.29: green count when all are visited
		if not UI.IsCollapsed("k:*") then
			items[#items + 1] = { empty = WW.KnownPlacesNote and WW.KnownPlacesNote() or ("Known places, collected in game through Wisp Watch and bundled with the addon. " .. pinned .. " have a map pin (amber); the rest are listed by name only. Your own finds are shown in green as Your find.") } -- 0.1.50: numbers computed from WW.Known
			for _, g in ipairs(known) do
				local key = "k:" .. g.zone
				local zv, zt = 0, 0
				if WW.ZoneVisitProgress then zv, zt = WW.ZoneVisitProgress(g.zone) end
				items[#items + 1] = { head = g.zone .. " (" .. ((zt > 0) and (zv .. "/" .. zt) or tostring(#g.rows)) .. ")", known = true, key = key,
					allDone = (zt > 0 and zv >= zt) or nil } -- 0.1.24; 0.1.29: green count when all are visited
				if not UI.IsCollapsed(key) then
					for _, rw in ipairs(g.rows) do
						if rw.kind == "both" then items[#items + 1] = { both = rw, kz = g.zone, kg = g.group }
						elseif rw.kind == "own" then items[#items + 1] = { of = rw.o, kz = g.zone }
						else items[#items + 1] = { kp = rw.p, kz = g.zone, kg = g.group } end
					end
				end
			end
		end
	else
		items[#items + 1] = { head = "Your finds (" .. #d.log .. ")", key = "f:finds" }
		if not UI.IsCollapsed("f:finds") then
			-- 0.1.33: grouped by zone, like the shared list: zones A to Z, newest find first inside a zone, fold state saved
			local zones, zorder = {}, {}
			for _, e in ipairs(d.log) do
				local zn = e.zone or "unknown zone"
				local z = zones[zn]
				if not z then z = { name = zn, finds = {} }; zones[zn] = z; zorder[#zorder + 1] = z end
				z.finds[#z.finds + 1] = e
			end
			table.sort(zorder, function(a, b) local x, y = a.name:lower(), b.name:lower(); if x ~= y then return x < y end return a.name < b.name end)
			for _, z in ipairs(zorder) do
				local zkey = "f:z:" .. z.name
				items[#items + 1] = { head = z.name .. " (" .. #z.finds .. ")", key = zkey, fzone = true }
				if not UI.IsCollapsed(zkey) then
					local sorted = {}
					for i, e in ipairs(z.finds) do sorted[i] = e end
					table.sort(sorted, function(a, b) return (tonumber(a.last) or tonumber(a.t) or 0) > (tonumber(b.last) or tonumber(b.t) or 0) end)
					for _, e in ipairs(sorted) do items[#items + 1] = { own = e, inZone = true } end
				end
			end
			if #d.log == 0 then items[#items + 1] = { empty = "Nothing logged yet. Summon the wisp and walk to a place where it lights up." } end
		end
		local sh = WW.Share and WW.Share.List() or {}
		items[#items + 1] = { head = "Shared by other players (" .. #sh .. "), unconfirmed", shared = true, key = "f:shared" }
		if not UI.IsCollapsed("f:shared") then
			-- 0.1.16: grouped by the player who reported the spot first
			local groups, order = {}, {}
			for _, sp in ipairs(sh) do
				local who = WW.Share.OriginalReporter(sp) or "Unknown"
				local g = groups[who]
				if not g then g = { name = who, spots = {}, last = 0 }; groups[who] = g; order[#order + 1] = g end
				g.spots[#g.spots + 1] = sp
				if (sp.last or 0) > g.last then g.last = sp.last or 0 end
			end
			table.sort(order, function(a, b) if a.last ~= b.last then return a.last > b.last end return a.name < b.name end)
			for _, g in ipairs(order) do
				-- 0.1.31: the reporter's realm when a share stored it (old shares have none: the name alone)
				local raw = WW.Share.RawOfReporter and WW.Share.RawOfReporter(g.name) or nil -- 0.1.32
				items[#items + 1] = { head = g.name .. " (" .. #g.spots .. ")", shared = true, player = g.name, raw = raw }
				if not UI.PlayerCollapsed(g.name) then
					-- 0.1.30: a zone tier under each player: zones A to Z, newest spot first inside a zone
					local zones, zorder = {}, {}
					for _, sp in ipairs(g.spots) do
						local zn = MapName(sp.map)
						local z = zones[zn]
						if not z then z = { name = zn, spots = {} }; zones[zn] = z; zorder[#zorder + 1] = z end
						z.spots[#z.spots + 1] = sp
					end
					table.sort(zorder, function(a, b) local x, y = a.name:lower(), b.name:lower(); if x ~= y then return x < y end return a.name < b.name end)
					for _, z in ipairs(zorder) do
						local zkey = "s:" .. g.name .. "|" .. z.name
						items[#items + 1] = { head = z.name .. " (" .. #z.spots .. ")", shared = true, key = zkey, szone = true }
						if not UI.IsCollapsed(zkey) then
							table.sort(z.spots, function(a, b) return (a.last or 0) > (b.last or 0) end)
							for _, sp in ipairs(z.spots) do items[#items + 1] = { spot = sp, grouped = true, inZone = true } end
						end
					end
				end
			end
			if #sh == 0 then items[#items + 1] = { empty = WW.Opt("receive") and "None yet. Spots other Wisp Watch players share show up here." or "Receiving is off (Options > AddOns > Trailnotes Wisp Watch)." } end
		end
		-- 0.1.46: imported places, between "Shared by other players" and "Ancient Wisdom received"; hidden when there are none
		local impF = WW.ImportedShown and WW.ImportedShown() or (WW.Imported and WW.Imported() or {}) -- 0.1.49: distinct new subzones
		if #impF > 0 then
			items[#items + 1] = { head = "Imported places (" .. #impF .. ")", key = "f:imported", imported = true }
			if not UI.IsCollapsed("f:imported") then
				local zones, zorder = {}, {}
				for _, p in ipairs(impF) do
					local zn = p.zone or (p.map and MapName(p.map)) or "Zone not known"
					local z = zones[zn]
					if not z then z = { name = zn, places = {} }; zones[zn] = z; zorder[#zorder + 1] = z end
					z.places[#z.places + 1] = p
				end
				table.sort(zorder, function(a, b) local x, y = a.name:lower(), b.name:lower(); if x ~= y then return x < y end return a.name < b.name end)
				for _, z in ipairs(zorder) do
					local zkey = "f:iz:" .. z.name
					items[#items + 1] = { head = z.name .. " (" .. #z.places .. ")", key = zkey, fzone = true, imported = true }
					if not UI.IsCollapsed(zkey) then
						for _, p in ipairs(z.places) do items[#items + 1] = { imp = p, inZone = true } end
					end
				end
			end
		end
		-- 0.1.34: the player (or the wisp) receiving Ancient Wisdom, spell 1315067
		local wl = (WW.WisdomLog and WW.WisdomLog()) or {}
		items[#items + 1] = { head = "Ancient Wisdom received (" .. #wl .. ")", key = "f:wisdom" }
		if not UI.IsCollapsed("f:wisdom") then
			for _, e in ipairs(wl) do items[#items + 1] = { wisdom = e } end
			if #wl == 0 then items[#items + 1] = { empty = "None yet. When you (or your wisp) receive the Ancient Wisdom buff, it is listed here with the time and place." } end
		end
	end
	return items
end

local function DrawRows(d, view)
	local items = BuildItems(view, d)
	local y, used = 0, 0
	for _, it in ipairs(items) do
		used = used + 1
		local r = EnsureRow(used)
		r:ClearAllPoints()
		local h = (it.head and HEAD_H) or (it.empty and (12 + 16 * math.ceil(#it.empty / 70))) or ((it.kp or it.both) and CreditRowHeight(it.kp or it.both.p)) or (it.ruin and RuinRowHeight(it.ruin)) or ROW_H -- 0.1.12: known places have a third line
		r:SetPoint("TOPLEFT", main.listChild, "TOPLEFT", 0, -y); r:SetPoint("RIGHT", main.listChild, "RIGHT", 0, 0)
		r:SetHeight(h)
		-- reset what a row may have kept from its last use
		r.full, r.onDelete, r.onClick, r.hint, r.tipTitle = nil, nil, nil, nil, nil
		r.del:Hide(); r.toggle:Hide(); r.bg:SetShown(not it.head)
		if r.check then r.check:Hide() end -- 0.1.24
		r.onIgnoreShift, r.ignoreHint = nil, nil -- 0.1.14
		r.whisperName, r.whisperRaw = nil, nil -- 0.1.31 / 0.1.32
		r.onShiftClick = nil -- 0.1.16
		r.onRightClick = nil -- 0.1.38
		r.toggle:ClearAllPoints(); r.toggle:SetPoint("LEFT", r, "LEFT", 6, 0)
		r.text:ClearAllPoints(); r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 6, -4); r.text:SetPoint("RIGHT", r, "RIGHT", -30, 0)
		local ok, err = pcall(FillRow, r, it, d)
		if not ok then WW.Report("window row", err); r.text:SetText(VALUE .. "(this line could not be drawn)" .. RESET) end
		-- 0.1.18: rows fit their text: the drawn text height plus small padding (wrapped lines included), never below one line
		if not it.head and r.text.GetStringHeight then
			local okH, th = pcall(r.text.GetStringHeight, r.text)
			th = okH and tonumber(th) or nil
			if th and th > 0 then
				local fit = math.ceil(th) + ROW_PAD
				if fit > h or not it.empty then h = math.max(fit, MIN_ROW_H) end
				r:SetHeight(h)
			end
		end
		r:Show()
		y = y + h + 2
	end
	for i = used + 1, #rows do rows[i]:Hide() end
	main.listChild:SetHeight(math.max(y, 10))
end

UI.BuildItems = BuildItems -- (for the tests)
function UI.Refresh()
	if not main or not main:IsShown() then UI.SyncPanelSoon(); return end
	local d = WW.DB()
	local view = main.cfg.view == "ruins" and "ruins" or "finds"
	-- the counts first: plain numbers from the saved data, so they are right even if a row can't be drawn
	local sh = WW.Share and WW.Share.List() or {}
	local known = 0
	if WW.KnownCount then local okK, n = pcall(WW.KnownCount); if okK then known = n end end
	if main.progressText and WW.VisitProgress then -- 0.1.15
		local okV, v, total = pcall(WW.VisitProgress)
		if okV and total and total > 0 then
			main.progressText:SetText(LABEL .. "Places visited:|r " .. VALUE .. v .. "/" .. total .. RESET)
			local w = (MAIN_W - 56) * math.min(1, v / total)
			main.progressBar.fill:SetWidth(math.max(0.01, w))
			main.progressBar.fill:SetShown(v > 0)
		end
	end
	main.summary:SetText(BrownBlue("Finds:", #d.log) .. "   " .. BrownBlue("Shared by others:", #sh) .. "   " .. BrownBlue("Known places:", known) .. "   " .. BrownBlue("Imported:", WW.ImportedCount and WW.ImportedCount() or #(WW.Imported and WW.Imported() or {})) .. "   " .. BrownBlue("Sharing:", WW.Opt("share") and "on" or "off"))
	if main.viewFinds then
		main.viewFinds:SetEnabled(view ~= "finds"); main.viewRuins:SetEnabled(view ~= "ruins")
	end
	local ok, err = pcall(DrawRows, d, view)
	if not ok then WW.Report("window list", err) end
	UI.SyncPanelSoon()
end
function UI.SyncPanelSoon() if UI.panel and UI.panel:IsShown() then UI.SyncPanel() end end

function UI.ExportText()
	local d = WW.DB()
	local out = { "-- Shen'dorei Wisp, Ancient Wisdom: your own finds (Trailnotes Wisp Watch " .. WW.VERSION .. "). Times are this computer's clock.",
		"-- x, y are your map position (the wisp follows within a few yards).", "-- time | character | zone | subzone | map id | x, y | seen on | spell id | spot" }
	for _, e in ipairs(d.log) do
		out[#out + 1] = string.format("%s | %s | %s | %s | %s | %s | %s | %s | %s", WW.Stamp(e.t), tostring(e.char or "?"), tostring(e.zone or "?"), tostring(e.sub or "-"),
			tostring(e.map or "-"), (e.x and e.y) and string.format("%.2f, %.2f", e.x, e.y) or "no map point", (e.src == "self") and "you" or "wisp", tostring(e.spell or "not readable"),
			e.k == "new" and "NEW" or "seen before") .. (((tonumber(e.n) or 1) > 1) and string.format(" | found %dx, last %s", tonumber(e.n), WW.Stamp(tonumber(e.last) or e.t)) or "")
	end
	if #d.log == 0 then out[#out + 1] = "(nothing logged yet)" end
	if WW.Known then -- 0.1.12: the credits of the bundled known places
		out[#out + 1] = ""
		out[#out + 1] = "-- Known places bundled with the addon, and who reported them:"
		out[#out + 1] = "-- zone | place | reported by"
		for _, g in ipairs(WW.Known) do
			for _, kp in ipairs(g.places) do out[#out + 1] = string.format("%s | %s | %s", g.zone, kp.n, WW.KnownCreditText(kp)) end
		end
	end
	return table.concat(out, "\n")
end
function UI.ShowExport()
	if not UI.export then
		local f = CreateFrame("Frame", "TrailnotesWispWatchExport", UIParent, BT)
		f:SetSize(620, 360); f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:Hide()
		W.ApplyDialogFrame(f); W.TitleIcon(f, WW.ICON_TEX); W.GoldTitle(f, "Wisp Watch: copy as text")
		f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -4, -4)
		close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		close:SetScript("OnClick", function(_, b) if W.RightClick(b) then return end f:Hide() end)
		W.Tip(close, "Close")
		local hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormal"); hint:SetPoint("TOPLEFT", 22, -44); hint:SetTextColor(0.83, 0.66, 0.29)
		hint:SetWidth(576); hint:SetJustifyH("LEFT"); hint:SetText("Press Ctrl+C to copy, then Esc.")
		local sf = CreateFrame("ScrollFrame", "TrailnotesWispWatchExportScroll", f, "UIPanelScrollFrameTemplate")
		sf:SetPoint("TOPLEFT", 22, -68); sf:SetPoint("BOTTOMRIGHT", -40, 22)
		local eb = CreateFrame("EditBox", nil, sf)
		eb:SetMultiLine(true); eb:SetAutoFocus(true); eb:SetFontObject("ChatFontNormal"); eb:SetWidth(560)
		eb:SetScript("OnEscapePressed", function() f:Hide() end)
		sf:SetScrollChild(eb)
		f.edit = eb
		W.CtrlRightFrame(f)
		W.SetEscClosable("TrailnotesWispWatchExport", true)
		UI.export = f
	end
	UI.export.edit:SetText(UI.ExportText())
	UI.export:Show(); UI.export:Raise()
	UI.export.edit:HighlightText(); UI.export.edit:SetFocus()
end

local function BuildMain()
	local cfg = WW.DB().pos.log
	main = MakeWindow(FRAME_NAME, cfg, "Wisp Watch", MAIN_W, MAIN_H)
	local body = main.body
	-- 0.1.15: places visited, under the title: a status line and a thin gold bar
	main.progressText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	main.progressText:SetPoint("TOPLEFT", 24, -44); main.progressText:SetJustifyH("LEFT")
	local bar = CreateFrame("Frame", nil, body)
	bar:SetPoint("TOPLEFT", 24, -62); bar:SetSize(MAIN_W - 56, 8); bar:EnableMouse(true)
	bar.bg = bar:CreateTexture(nil, "BACKGROUND"); bar.bg:SetAllPoints(); bar.bg:SetColorTexture(0.05, 0.05, 0.05, 0.9)
	bar.edge = bar:CreateTexture(nil, "BORDER"); bar.edge:SetPoint("TOPLEFT", -1, 1); bar.edge:SetPoint("BOTTOMRIGHT", 1, -1); bar.edge:SetColorTexture(0.35, 0.27, 0.12, 1)
	bar.fill = bar:CreateTexture(nil, "ARTWORK"); bar.fill:SetPoint("TOPLEFT", 0, 0); bar.fill:SetPoint("BOTTOMLEFT", 0, 0); bar.fill:SetWidth(1)
	bar.fill:SetColorTexture(0.83, 0.66, 0.29, 1) -- gold, the title colour
	bar:SetScript("OnEnter", function(self)
		_G.GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		_G.GameTooltip:SetText("Places visited", 1, 0.82, 0)
		local ok, v, total, here = pcall(WW.VisitProgress)
		if ok then
			_G.GameTooltip:AddLine("Known places this character has stood at: " .. v .. " of " .. total .. ".", 0.6, 0.75, 1, true)
			if #here > 0 then
				_G.GameTooltip:AddLine(" ")
				_G.GameTooltip:AddLine("Not visited yet in " .. tostring(here[1].zone) .. ":", 0.83, 0.66, 0.29, true)
				for i = 1, math.min(#here, 12) do _G.GameTooltip:AddLine(WW.Esc(here[i].n), 0.6, 0.75, 1, true) end
				if #here > 12 then _G.GameTooltip:AddLine("and " .. (#here - 12) .. " more", 0.6, 0.75, 1, true) end
			end
		end
		_G.GameTooltip:AddLine("A place counts when you stand in it (its subzone, or near its coordinates), or when the wisp reacted for you there. Only the bundled known places are counted, per character.", 0.7, 0.7, 0.7, true)
		_G.GameTooltip:Show()
	end)
	bar:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
	W.CtrlRightFrame(bar)
	main.progressBar = bar
	main.summary = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	main.summary:SetPoint("TOPLEFT", 24, -76); main.summary:SetWidth(MAIN_W - 56); main.summary:SetJustifyH("LEFT"); main.summary:SetWordWrap(true)
	local v1 = W.Button(body, "Finds", 90, 22, function() cfg.view = "finds"; UI.Refresh() end, "Finds", "Every time the wisp reacted for you, newest first, and the spots other players shared. Click a line to see it on the map.")
	v1:SetPoint("TOPLEFT", 22, -102)
	local v2 = W.Button(body, "Places", 90, 22, function() cfg.view = "ruins"; UI.Refresh() end, "Places", "Every place grouped by zone and subzone, ruins or not: how often it triggered for you and whether it is confirmed (yours) or only shared, then the known places. Click a zone to fold it, click a place to see it on the map.")
	v2:SetPoint("LEFT", v1, "RIGHT", 6, 0)
	main.viewFinds, main.viewRuins = v1, v2
	local sf, child = W.ScrollList(body, MAIN_W - 64, MAIN_H - 182)
	sf:SetPoint("TOPLEFT", 22, -130) -- 0.1.15: moved down by the progress line and bar
	child:SetWidth(MAIN_W - 64)
	main.listChild = child
	W.CtrlRightFrame(sf)
	-- the five bottom buttons: all inside the frame (0.1.3). Fonts are never shrunk: a label that is wider than its button widens the button,
-- and every button has a tooltip with the full text.
local function Fit(b)
	local fs = b.GetFontString and b:GetFontString()
	if fs and fs.GetStringWidth and b.GetWidth and b.SetWidth then
		local need = (tonumber(fs:GetStringWidth()) or 0) + 24
		if need > (tonumber(b:GetWidth()) or 0) then b:SetWidth(need) end
	end
	return b
end
local GAP = 6
UI.Fit = Fit
local b1 = Fit(W.Button(body, "Settings", 90, 24, function() UI.OpenSettings() end, "Settings", "Opens Options > AddOns > Trailnotes Wisp Watch."))
b1:SetPoint("BOTTOMLEFT", 22, 20)
local b2 = Fit(W.Button(body, "Copy as text", 110, 24, function() UI.ShowExport() end, "Copy as text", "Your own finds as text you can copy."))
b2:SetPoint("LEFT", b1, "RIGHT", GAP, 0)
local b3 = Fit(W.Button(body, "Test alert", 90, 24, function() WW.Test() end, "Test alert", "Shows the alert and plays the sound. Nothing is logged or shared."))
b3:SetPoint("LEFT", b2, "RIGHT", GAP, 0)
local b4 = Fit(W.Button(body, "Clear my finds", 124, 24, nil, "Clear my finds", "Click twice within 5 seconds to delete every find you logged. Spots other players shared stay."))
b4:SetScript("OnClick", function(self, button)
	if W.RightClick(button) then return end
	TwoClick("own", self, "Clear my finds", "Click again", function() local d = WW.DB(); for i = #d.log, 1, -1 do d.log[i] = nil end; if WW.Pins then WW.Pins:Refresh() end; UI.Refresh() end)
end)
b4:SetPoint("LEFT", b3, "RIGHT", GAP, 0)
local b5 = Fit(W.Button(body, "Clear shared", 110, 24, nil, "Clear shared spots", "Click twice within 5 seconds to delete every spot other players shared."))
b5:SetScript("OnClick", function(self, button)
	if W.RightClick(button) then return end
	TwoClick("shared", self, "Clear shared", "Click again", function() WW.Share.ClearShared(); UI.Refresh() end)
end)
b5:SetPoint("LEFT", b4, "RIGHT", GAP, 0)
UI.bottomButtons = { b1, b2, b3, b4, b5 }
	-- 0.1.44: import / export of places as plain text
	local e1 = Fit(W.Button(body, "Export", 80, 22, function() UI.ShowPlacesExport() end, "Export places", "Opens a box with every place as text, one per line (subzone and coordinates), to copy."))
	e1:SetPoint("LEFT", v2, "RIGHT", 12, 0)
	local e2 = Fit(W.Button(body, "Import", 80, 22, function() UI.ShowPlacesImport() end, "Import places", "Opens a box where you paste places, one per line, and press Import."))
	e2:SetPoint("LEFT", e1, "RIGHT", 6, 0)
	local e3 = Fit(W.Button(body, "Remove imported", 130, 22, function() UI.AskRemoveImported() end, "Remove imported places", "Asks before removing every place that was imported. Your own finds and shared spots stay."))
	e3:SetPoint("LEFT", e2, "RIGHT", 6, 0)
	UI.placeButtons = { e1, e2, e3 }
main:SetScript("OnShow", function() UI.Refresh() end)
	main:HookScript("OnHide", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
	if cfg.minimized then main:ApplyMinimized() end
end
function UI.Show()
	if not main then return end
	main:Show(); main:Raise()
	if main.cfg.minimized then main.cfg.minimized = false; main:ApplyMinimized() end
	UI.Refresh()
end
function UI.Toggle()
	if not main then return end
	if main:IsShown() then main:Hide() else UI.Show() end
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Slash commands
-- ---------------------------------------------------------------------------------------------------------------------------
local HELP = {
	"/wispwatch (or /ww): open or close the wisp log (Finds and Places views; click a place to see it on the map)",
	"/wispwatch settings: open Options > AddOns > Trailnotes Wisp Watch",
	"/wispwatch share on|off: share my spots with other players",
	"/wispwatch receive on|off: accept spots from other players",
	"/wispwatch notify on|off: one chat line when new spots from other players arrive (off by default)",
	"/wispwatch versions on|off: one chat line per session when other players run a newer Wisp Watch (on by default)",
	"/wispwatch versiontest: show what the new-version line looks like (nothing is sent)",
	"/wispwatch missing on|off: remind me when my wisp is not summoned",
	"/wispwatch pins: world map pins on or off",
	"/wispwatch known: pins for the known places on or off",
	"/wispwatch minimap: minimap button on or off",
	"/wispwatch ignore <name>: ignore a player's shared spots (or Shift+click the red X on a shared spot)",
	"/wispwatch unignore <name>: stop ignoring a player",
	"/wispwatch ignored: list the players you ignore",
	"/wispwatch test: show a test alert (nothing logged or shared)",
	"/wispwatch export: my finds as text to copy",
	"/wispwatch status: what the watch and the sharing are doing",
	"/wispwatch debug on|off: say in chat which unit and which buffs were read when the wisp is seen (until you log out)",
	"/wispwatch debug log: show the last 30 decisions the watch made this session, kept quietly even when debug is off",
	"/wispwatch debug trace: show the saved trace (the decisions made while debug was on, kept across relogs)",
	"/wispwatch debug pins: show the numbers behind the map pin size (the \"pin x canvas\" value must be 1.00)",
}
local function OnOff(word, cur)
	word = (word or ""):lower()
	if word == "on" or word == "1" or word == "yes" then return true end
	if word == "off" or word == "0" or word == "no" then return false end
	return not cur
end

-- 0.1.14: confirm before ignoring the reporter(s) of a shared spot ------------------------------------------------------------
local ignoreBox
function UI.AskIgnore(sp)
	if not (sp and WW.Share) then return end
	local names = WW.Share.ReporterNames(sp)
	if #names == 0 then return end
	if not ignoreBox then
		local f = CreateFrame("Frame", "TrailnotesWispWatchIgnore", UIParent, BT)
		f:SetSize(420, 190); f:SetPoint("CENTER", 0, 80); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:Hide()
		W.ApplyDialogFrame(f); W.TitleIcon(f, WW.ICON_TEX); f.title = W.GoldTitle(f, "Ignore player")
		f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -4, -4)
		close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		close:SetScript("OnClick", function(_, b) if W.RightClick(b) then return end f:Hide() end)
		W.Tip(close, "Close")
		f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		f.text:SetPoint("TOPLEFT", 24, -46); f.text:SetPoint("RIGHT", f, "RIGHT", -24, 0); f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(true)
		f.checks = {}
		f.yes = W.Button(f, "Ignore", 110, 22, function() UI.DoIgnore() end, "Ignore", "Stops accepting this player's spots.")
		f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 18)
		f.no = W.Button(f, "Cancel", 110, 22, function() f:Hide() end, "Cancel", "Nothing changes.")
		f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 18)
		W.CtrlRightFrame(f)
		W.SetEscClosable("TrailnotesWispWatchIgnore", true)
		ignoreBox = f
	end
	local f = ignoreBox
	f.names = names
	for _, c in ipairs(f.checks) do c:Hide() end
	local y = -46
	if #names == 1 then
		f.text:ClearAllPoints(); f.text:SetPoint("TOPLEFT", 24, y); f.text:SetPoint("RIGHT", f, "RIGHT", -24, 0)
		f.text:SetText(LABEL .. "Ignore|r " .. VALUE .. WW.Esc(names[1]) .. RESET .. LABEL .. "?|r\n\n"
			.. "Spots only this player reported are removed. On spots that others reported too, only this player's name is removed. "
			.. "New spots from this player, or carrying this player's name, are no longer accepted.\n\n"
			.. LABEL .. "Undo with|r " .. VALUE .. "/ww unignore " .. WW.Esc(names[1]) .. RESET)
		f.text:Show()
		f.chosen = { [names[1]] = true }
		y = y - 90
	else
		f.text:ClearAllPoints(); f.text:SetPoint("TOPLEFT", 24, y); f.text:SetPoint("RIGHT", f, "RIGHT", -24, 0)
		f.text:SetText(LABEL .. "Several players reported this spot. Tick the ones to ignore:|r")
		f.text:Show()
		f.chosen = {}
		y = y - 24
		for i, n in ipairs(names) do
			local c = f.checks[i]
			if not c then
				c = W.Check(f, "", function() return f.chosen[c.name] end, function(v) f.chosen[c.name] = v and true or nil end)
				f.checks[i] = c
			end
			c.name = n
			if c.SetLabel then c:SetLabel(n) elseif c.label and c.label.SetText then c.label:SetText(WW.Esc(n)) elseif c.text and c.text.SetText then c.text:SetText(WW.Esc(n)) end
			c:ClearAllPoints(); c:SetPoint("TOPLEFT", 28, y - (i - 1) * 24); c:Show()
		end
		y = y - #names * 24 - 8
		if not f.note then
			f.note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			f.note:SetPoint("LEFT", f, "LEFT", 24, 0); f.note:SetPoint("RIGHT", f, "RIGHT", -24, 0); f.note:SetJustifyH("LEFT"); f.note:SetWordWrap(true)
		end
		f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", 24, y); f.note:SetPoint("RIGHT", f, "RIGHT", -24, 0)
		f.note:SetText("Spots only an ignored player reported are removed. Undo with " .. VALUE .. "/ww unignore <name>" .. RESET .. ".")
		f.note:Show()
		y = y - 36
	end
	if #names == 1 and f.note then f.note:Hide() end
	f:SetHeight(math.max(170, -y + 56))
	f:Show()
end
function UI.DoIgnore()
	local f = ignoreBox
	if not f then return end
	local done = 0
	for _, n in ipairs(f.names or {}) do
		if f.chosen and f.chosen[n] then
			local ok, removed, changed = WW.Share.Ignore(n)
			if ok then
				done = done + 1
				WW.Print("%s", LABEL .. "Ignoring|r " .. VALUE .. WW.Esc(n) .. RESET .. LABEL .. ": " .. RESET .. VALUE .. tostring(removed) .. RESET .. LABEL
					.. " spot(s) removed, " .. RESET .. VALUE .. tostring(changed) .. RESET .. LABEL .. " kept with other reporters. Undo: /ww unignore " .. WW.Esc(n) .. "|r")
			elseif removed == "self" then
				WW.Print("you cannot ignore yourself.")
			end
		end
	end
	if done == 0 and #f.names > 1 then WW.Print("no player was ticked, nothing changed.") end
	f:Hide()
	UI.Refresh()
end
UI.IgnoreBox = function() return ignoreBox end

-- 0.1.38: a short private note on one of your finds (right-click the row). An empty note clears it. Stored in the find entry
-- (TrailnotesWispWatchDB.log), never shared with anyone, never part of a copy-as-text.
local noteBox
function UI.EditNote(e)
	if type(e) ~= "table" then return end
	if not noteBox then
		local f = CreateFrame("Frame", "TrailnotesWispWatchNote", UIParent, BT)
		f:SetSize(420, 150); f:SetPoint("CENTER", 0, 80); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:Hide()
		W.ApplyDialogFrame(f); W.TitleIcon(f, WW.ICON_TEX); f.title = W.GoldTitle(f, "Note on this find")
		f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -4, -4)
		close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		close:SetScript("OnClick", function(_, b) if W.RightClick(b) then return end f:Hide() end)
		W.Tip(close, "Close")
		f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		f.text:SetPoint("TOPLEFT", 24, -44); f.text:SetPoint("RIGHT", f, "RIGHT", -24, 0); f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(true)
		local eb = CreateFrame("EditBox", nil, f, BT)
		eb:SetSize(372, 24); eb:SetPoint("TOPLEFT", 24, -78); eb:SetAutoFocus(true); eb:SetFontObject("ChatFontNormal"); eb:SetMaxLetters(WW.NOTE_MAX)
		eb:SetTextInsets(6, 6, 0, 0)
		if eb.SetBackdrop then
			eb:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
			eb:SetBackdropColor(0.04, 0.04, 0.04, 0.9); eb:SetBackdropBorderColor(0.35, 0.27, 0.12, 1)
		end
		eb:SetScript("OnEnterPressed", function() UI.SaveNote() end)
		eb:SetScript("OnEscapePressed", function() f:Hide() end)
		f.edit = eb
		f.save = W.Button(f, "Save", 110, 22, function() UI.SaveNote() end, "Save", "Saves the note on this find. An empty note removes it.")
		f.save:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 18)
		f.cancel = W.Button(f, "Cancel", 110, 22, function() f:Hide() end, "Cancel", "Nothing changes.")
		f.cancel:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 18)
		W.CtrlRightFrame(f)
		W.SetEscClosable("TrailnotesWispWatchNote", true)
		noteBox = f
	end
	local f = noteBox
	f.find = e
	f.text:SetText(LABEL .. "A short note, only for you. Leave it empty to remove the note.|r")
	f.edit:SetText(e.note or "")
	f:Show(); if f.Raise then f:Raise() end
	if f.edit.SetFocus then f.edit:SetFocus() end
	if f.edit.HighlightText then f.edit:HighlightText() end
end
function UI.SaveNote()
	local f = noteBox
	if not (f and f.find) then return end
	WW.SetNote(f.find, f.edit:GetText())
	f.find = nil
	f:Hide()
	if WW.Pins then WW.Pins:Refresh() end
	UI.Refresh()
end
UI.NoteBox = function() return noteBox end

-- 0.1.44: Export / Import of wisp places as plain text, and removing the imported places (with a confirm).
local function PlacesDialog(name, title, hintText)
	local f = CreateFrame("Frame", name, UIParent, BT)
	f:SetSize(620, 380); f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:Hide()
	W.ApplyDialogFrame(f); W.TitleIcon(f, WW.ICON_TEX); W.GoldTitle(f, title)
	f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -4, -4)
	close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	close:SetScript("OnClick", function(_, b) if W.RightClick(b) then return end f:Hide() end)
	W.Tip(close, "Close")
	local hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormal"); hint:SetPoint("TOPLEFT", 22, -44); hint:SetTextColor(0.83, 0.66, 0.29)
	hint:SetWidth(576); hint:SetJustifyH("LEFT"); hint:SetText(hintText)
	f.hint = hint
	-- 0.1.46: a visible bordered box around the scrollable edit box (slightly lighter than the window, thin tooltip-style edge),
	-- inset from the window edges. The scrollbar sits inside the box, with a visible track.
	local box = CreateFrame("Frame", name .. "Box", f, BT)
	-- 0.1.47: narrower box on the left, about 40 characters plus the scrollbar
	box:SetPoint("TOPLEFT", 18, -78); box:SetPoint("BOTTOMLEFT", 18, 52); box:SetWidth(330)
	if box.SetBackdrop then
		box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		box:SetBackdropColor(0.07, 0.07, 0.07, 0.95)
		box:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
	end
	box:EnableMouse(true)
	f.box = box
	local sf = CreateFrame("ScrollFrame", name .. "Scroll", box, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 8, -8); sf:SetPoint("BOTTOMRIGHT", -28, 8)
	local eb = CreateFrame("EditBox", nil, sf)
	eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetFontObject("ChatFontNormal"); eb:SetWidth(286)
	eb:SetScript("OnEscapePressed", function() f:Hide() end)
	sf:SetScrollChild(eb)
	f.edit = eb
	-- clicking anywhere in the box (or on the scroll area) focuses the edit box
	local function FocusEdit() if eb.SetFocus then eb:SetFocus() end end
	box:SetScript("OnMouseDown", FocusEdit)
	sf:EnableMouse(true); sf:SetScript("OnMouseDown", FocusEdit)
	-- scrollbar: visible track between the up/down buttons; the whole bar is hidden when there is nothing to scroll
	local sb = _G[name .. "ScrollScrollBar"] or sf.ScrollBar
	if type(sb) ~= "table" then sb = nil end -- no scrollbar (test stubs)
	f.scrollBar = sb
	if sb then
		local track = box:CreateTexture(nil, "BACKGROUND", nil, 1)
		track:SetColorTexture(0.16, 0.16, 0.16, 1)
		track:SetPoint("TOPLEFT", sb, "TOPLEFT", 3, 0); track:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -3, 0)
		f.scrollTrack = track
		local up, down = _G[(sb.GetName and sb:GetName() or "") .. "ScrollUpButton"], _G[(sb.GetName and sb:GetName() or "") .. "ScrollDownButton"]
		local function UpdateBar()
			local range = (sf.GetVerticalScrollRange and sf:GetVerticalScrollRange()) or 0
			local need = range > 1
			sb:SetShown(need); track:SetShown(need)
			if up then up:SetShown(need) end
			if down then down:SetShown(need) end
		end
		f.UpdateScrollBar = UpdateBar
		sf:HookScript("OnScrollRangeChanged", UpdateBar)
		sf:HookScript("OnShow", UpdateBar)
		eb:HookScript("OnTextChanged", UpdateBar)
		box:HookScript("OnShow", UpdateBar)
		UpdateBar()
	end
	W.CtrlRightFrame(f)
	W.CtrlRightFrame(box)
	W.SetEscClosable(name, true)
	return f
end

function UI.ShowPlacesExport()
	if not UI.placesExport then
		UI.placesExport = PlacesDialog("TrailnotesWispWatchPlacesExport", "Wisp Watch: export places",
			"All places, one per line: subzone and coordinates. Press Ctrl+C to copy, then Esc.")
	end
	local f = UI.placesExport
	f.edit:SetText(WW.PlacesExportText())
	f:Show(); if f.Raise then f:Raise() end
	f.edit:HighlightText(); f.edit:SetFocus()
end

function UI.DoPlacesImport()
	local f = UI.placesImport
	if not f then return end
	local added, skipped, skippedLines = WW.ImportPlaces(f.edit:GetText())
	WW.ImportSummary(added, skipped, skippedLines)
	if added > 0 then f.edit:SetText("") end
	if WW.Pins then WW.Pins.Invalidate(); if WW.Pins.Refresh then WW.Pins:Refresh() end end
	UI.Refresh()
end

function UI.ShowPlacesImport()
	if not UI.placesImport then
		local f = PlacesDialog("TrailnotesWispWatchPlacesImport", "Wisp Watch: import places",
			"Paste place lines (subzone, optionally with coordinates 45.2, 61.8 or 45.2 61.8) or a full Wisp Watch export (Copy as text). Only known subzones are accepted.")
		f.hint:SetHeight(30) -- 0.1.48: room for two lines
		f.go = W.Button(f, "Import", 110, 24, function() UI.DoPlacesImport() end, "Import", "Adds the places in the box. Lines that are not a known subzone, have bad coordinates, or are already listed are skipped.")
		f.go:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 18)
		f.cancel = W.Button(f, "Cancel", 110, 24, function() f:Hide() end, "Cancel", "Closes the box. Nothing is imported.")
		f.cancel:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 18)
		UI.placesImport = f
		-- 0.1.47: example column on the right of the box, top-aligned with it: "Example:" and the three lines under it, one per line, muted grey
		local ex = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		ex:SetPoint("TOPLEFT", f.box, "TOPRIGHT", 22, -8); ex:SetPoint("RIGHT", f, "RIGHT", -22, 0); ex:SetJustifyH("LEFT")
		ex:SetSpacing(4)
		ex:SetTextColor(0.6, 0.6, 0.6)
		ex:SetText("Example:\n  Everlook 52.3, 40.1\n  Astranaar 35.0 48.2\n  Nighthaven")
		f.example = ex
		-- 0.1.46: light grey hint inside the empty box; hidden while there is text or while the box has focus
		local ph = f.box:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
		ph:SetPoint("TOPLEFT", f.box, "TOPLEFT", 12, -9); ph:SetTextColor(0.6, 0.6, 0.6)
		ph:SetText("Paste places here, one per line")
		f.placeholder = ph
		local function UpdatePlaceholder()
			local empty = (f.edit:GetText() or "") == ""
			local focused = f.edit.HasFocus and f.edit:HasFocus()
			ph:SetShown(empty and not focused)
		end
		f.UpdatePlaceholder = UpdatePlaceholder
		f.edit:HookScript("OnTextChanged", UpdatePlaceholder)
		f.edit:HookScript("OnEditFocusGained", UpdatePlaceholder)
		f.edit:HookScript("OnEditFocusLost", UpdatePlaceholder)
		UpdatePlaceholder()
	end
	local f = UI.placesImport
	f.edit:SetText("")
	f:Show(); if f.Raise then f:Raise() end
	f.edit:ClearFocus() -- 0.1.46: not focused on open, so the grey hint inside the empty box is visible until you click it
end

function UI.AskRemoveImported()
	local n = #WW.Imported()
	if n == 0 then WW.Print("%s", LABEL .. "There are no imported places to remove.|r"); return end
	if not UI.removeImported then
		local f = CreateFrame("Frame", "TrailnotesWispWatchRemoveImported", UIParent, BT)
		f:SetSize(420, 160); f:SetPoint("CENTER", 0, 80); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:Hide()
		W.ApplyDialogFrame(f); W.TitleIcon(f, WW.ICON_TEX); W.GoldTitle(f, "Remove imported places")
		f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -4, -4)
		close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		close:SetScript("OnClick", function(_, b) if W.RightClick(b) then return end f:Hide() end)
		W.Tip(close, "Close")
		f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		f.text:SetPoint("TOPLEFT", 24, -46); f.text:SetPoint("RIGHT", f, "RIGHT", -24, 0); f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(true)
		f.yes = W.Button(f, "Remove", 110, 22, function()
			local removed = WW.RemoveImported()
			f:Hide()
			WW.Print("%s", LABEL .. "Removed|r " .. VALUE .. removed .. RESET .. LABEL .. " imported place(s). Your own finds and shared spots stay.|r")
			if WW.Pins then WW.Pins.Invalidate(); if WW.Pins.Refresh then WW.Pins:Refresh() end end
			UI.Refresh()
		end, "Remove", "Removes every imported place. Your own finds, shared spots and the known places stay.")
		f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 18)
		f.no = W.Button(f, "Cancel", 110, 22, function() f:Hide() end, "Cancel", "Nothing changes.")
		f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 18)
		W.CtrlRightFrame(f)
		W.SetEscClosable("TrailnotesWispWatchRemoveImported", true)
		UI.removeImported = f
	end
	UI.removeImported.text:SetText(LABEL .. "Remove all|r " .. VALUE .. n .. RESET .. LABEL .. " imported place(s)?|r\n" .. VALUE .. "Your own finds, shared spots and the known places stay." .. RESET)
	UI.removeImported:Show(); if UI.removeImported.Raise then UI.removeImported:Raise() end
end

function UI.Slash(msg)
	msg = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = msg:match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	if cmd == "" then UI.Toggle()
	elseif cmd == "settings" or cmd == "options" or cmd == "config" then UI.OpenSettings()
	elseif cmd == "share" then WW.SetOpt("share", OnOff(rest, WW.Opt("share"))); WW.Print("sharing my spots is %s.", WW.Opt("share") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "receive" then WW.SetOpt("receive", OnOff(rest, WW.Opt("receive"))); WW.Print("receiving shared spots is %s.", WW.Opt("receive") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "notify" then WW.SetOpt("notify", OnOff(rest, WW.Opt("notify"))); WW.Print("the chat line for new spots from other players is %s.", WW.Opt("notify") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "versions" then WW.SetOpt("versions", OnOff(rest, WW.Opt("versions"))); WW.Print("the chat line about new versions is %s.", WW.Opt("versions") and "on" or "off"); UI.SyncPanel() -- 0.1.19
	elseif cmd == "versiontest" then -- 0.1.19: shows the new-version line as it would look, without sending anything
		local a, b, c = WW.Share.ParseVersion(WW.VERSION)
		WW.Print("%s", WW.Share.VersionLine(string.format("%d.%d.%d", a, b, c + 1)) .. WW.LABEL .. " (test, nothing sent)|r")
	elseif cmd == "missing" or cmd == "remind" then WW.SetOpt("missing", OnOff(rest, WW.Opt("missing"))); WW.Print("the reminder when the wisp is not summoned is %s.", WW.Opt("missing") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "pins" then WW.SetOpt("pins", OnOff(rest, WW.Opt("pins"))); WW.Print("world map pins %s.", WW.Opt("pins") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "known" then WW.SetOpt("pinsKnown", OnOff(rest, WW.Opt("pinsKnown"))); WW.Print("pins for the known places %s.", WW.Opt("pinsKnown") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "minimap" then WW.SetOpt("minimap", OnOff(rest, WW.Opt("minimap"))); WW.Print("minimap button %s.", WW.Opt("minimap") and "on" or "off"); UI.SyncPanelSoon()
	elseif cmd == "ignore" then -- 0.1.14
		if rest == "" then WW.Print("usage: /ww ignore <name>")
		else
			local ok, removed, changed = WW.Share.Ignore(rest)
			if ok then WW.Print("%s", LABEL .. "Ignoring|r " .. VALUE .. WW.Esc(rest) .. RESET .. LABEL .. ": " .. RESET .. VALUE .. tostring(removed) .. RESET .. LABEL
				.. " spot(s) removed, " .. RESET .. VALUE .. tostring(changed) .. RESET .. LABEL .. " kept with other reporters.|r")
			elseif removed == "self" then WW.Print("you cannot ignore yourself.")
			else WW.Print("that name cannot be ignored.") end
		end
		UI.Refresh()
	elseif cmd == "unignore" then
		if rest == "" then WW.Print("usage: /ww unignore <name>")
		else
			local ok, shown = WW.Share.Unignore(rest)
			if ok then WW.Print("%s", VALUE .. WW.Esc(tostring(shown)) .. RESET .. LABEL .. " is no longer ignored. Spots already removed do not come back by themselves.|r")
			else WW.Print("%s", VALUE .. WW.Esc(rest) .. RESET .. LABEL .. " is not on the ignore list.|r") end
		end
	elseif cmd == "ignored" then
		local names = WW.Share.IgnoredNames()
		if #names == 0 then WW.Print("no players are ignored.")
		else
			WW.Print("%s", LABEL .. "Ignored players:|r")
			for i, n in ipairs(names) do WW.Print("%s", VALUE .. i .. ". " .. WW.Esc(n) .. RESET) end
		end
	elseif cmd == "hint" then WW.ShowToolkitHint() -- 0.1.41: testing only, prints the one-time hint again and changes nothing
	elseif cmd == "test" then WW.Test()
	elseif cmd == "export" or cmd == "copy" or cmd == "text" then UI.ShowExport()
	elseif cmd == "placesexport" then UI.ShowPlacesExport() -- 0.1.44
	elseif cmd == "import" then UI.ShowPlacesImport() -- 0.1.44
	elseif cmd == "tests" and WW.TestList then
		for _, g in ipairs(WW.TestList.groups) do
			WW.Print("%s", LABEL .. g.title .. RESET)
			for i, t in ipairs(g.items) do WW.Print("%s", VALUE .. i .. ". " .. t .. RESET) end
		end
	elseif cmd == "new" and WW.WhatsNew then
		for _, v in ipairs(WW.WhatsNew) do
			WW.Print("%s", LABEL .. v.version .. " (" .. v.date .. ")" .. RESET)
			for _, l in ipairs(v.lines) do WW.Print("%s", VALUE .. "- " .. l .. RESET) end
		end
	elseif cmd == "debug" and rest:lower() == "pins" then -- 0.1.38
		for _, l in ipairs(WW.Pins.Diag()) do WW.Print("%s", WW.VALUE .. WW.Esc(l) .. WW.RESET) end
	elseif cmd == "debug" and rest:lower() == "log" then -- 0.1.29: print the quiet session log
		WW.SLogPrint()
	elseif cmd == "debug" and rest:lower() == "trace" then -- 0.1.43: the saved trace (kept across relogs while debug was on)
		WW.TracePrint()
	elseif cmd == "debug" and (rest:lower() == "on" or rest:lower() == "off") then -- 0.1.25
		WW.dbg.on = (rest:lower() == "on"); WW.dbg.seen = {}; WW.dbg.whyAt = {}; WW.dbg.sweepAt = nil; WW.dbg.odd, WW.dbg.oddN = nil, nil
		WW.DB().debugOn = WW.dbg.on or nil -- 0.1.43: stays on after a relog until you turn it off
		if WW.dbg.on then
			WW.Print("%s", LABEL .. "debug is ON and stays on after a relog until you type /ww debug off. Lines start with \"debug:\". Every wisp sighting prints why it was logged or skipped, in the form [stage] reason. After a miss: /ww debug trace (kept across relogs) or /ww debug log (this session). When the wisp is your target, focus or mouseover, or has a nameplate, you also see its buffs; every 10 seconds you see which units exist.|r")
			WW.fullAcc = WW.FULL_POLL
		else WW.Print("%s", LABEL .. "debug is off.|r") end
	elseif cmd == "status" or cmd == "debug" then
		WW.Print("%s", BrownBlue("Watch:", WW.Opt("enabled") and "on" or "off") .. "   " .. BrownBlue("Finds:", #WW.DB().log) .. "   " .. BrownBlue("Known spell:", WW.KNOWN_SPELL))
		WW.Print("%s", BrownBlue("Sharing:", WW.Share.Describe()))
		WW.Print("%s", BrownBlue("Debug:", WW.dbg.on and "on (/ww debug off)" or "off (/ww debug on)"))
		WW.Print("%s", BrownBlue("Player buff lookup:", tostring(WW.wisdomApi or "not used yet") .. ", map position: " .. ((WW.Where() or {}).x and "readable" or "NOT readable here")))
		WW.Print("%s", BrownBlue("Sync:", WW.Share.DescribeSync()))
		do
			local out = WW.WispOut()
			local r = WW.rem or {}
			WW.Print("%s", BrownBlue("Wisp summoned:", (out == nil and "cannot tell" or (out and "yes" or "no")) .. "   reminder " .. (WW.Opt("missing") and "on" or "off") .. ", shown " .. tostring(r.shown or 0) .. " time(s) this session" .. ((out == false and WW.SummonBlocker()) and (", cannot summon now: " .. WW.SummonBlocker()) or "")))
		end
		do -- 0.1.5: can the game let this addon read the wisp at all right now?
			local rd = WW.wispRead
			local out = WW.WispOut()
			if rd then
				WW.Print("%s", BrownBlue("Wisp last read:", WW.Stamp(rd.at) .. " through " .. tostring(rd.unit) .. " (" .. rd.n .. " reads this session)"))
			else
				WW.Print("%s", BrownBlue("Wisp last read:", "never this session. " .. (out == false and "No companion is out." or "The wisp can only be read while it is your target, your mouseover, your focus or has a nameplate; target it or turn on friendly NPC nameplates.")))
			end
			local function cv(n) local ok, v = pcall(_G.GetCVar, n); return ok and tostring(v) or "?" end
			WW.Print("%s", BrownBlue("Friendly NPC nameplates:", cv("nameplateShowFriendlyNPCs") .. "   friendly pets: " .. cv("nameplateShowFriendlyPets")))
		end
		for _, o in ipairs(WW.OtherSpells()) do WW.Print("%s", BrownBlue("Other spell id read:", tostring(o.id) .. " (" .. tostring(o.name or "name unreadable") .. ")")) end
		local ll = WW.lastLogged
		WW.Print("%s", BrownBlue("Player buff 1315067 (the early signal):", tostring(WW.wisdomSeen or 0) .. " time(s) read this session" .. ((WW.wisdomSeen or 0) == 0 and ". If this stays 0 after the wisp reacted, the game does not show that buff to addons, and finds only come from reading the wisp itself." or ".")))
		WW.Print("%s", BrownBlue("Last find saved this session:", ll and (WW.Stamp(ll.at) .. " " .. tostring(ll.place or "")) or "none yet"))
		local le = WW.lastError or (WW.DB().lastError and WW.DB().lastError.msg)
		if le then WW.Print("last problem: " .. tostring(le)) end
	else
		WW.Print("Commands:")
		for _, l in ipairs(HELP) do WW.Print("%s", VALUE .. l .. RESET) end
	end
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Minimap button (library: minimap_button.lua, copied in Widgets.lua): left-click opens the wisp log, right-click
-- (with or without Ctrl) opens Options > AddOns > Trailnotes Wisp Watch, drag moves it around the minimap. Own saved angle
-- in WispWatchDB.opts.minimapPos. Plain addon frame: no secure frame is touched.
-- ---------------------------------------------------------------------------------------------------------------------------
local minimap
function UI.UpdateMinimapVisibility()
	if not minimap then return end
	if WW.Opt("minimap") then minimap:Show() else minimap:Hide() end
end
local function BuildMinimap()
	if minimap or not _G.Minimap then return end
	local ok, b = pcall(W.MinimapButton, "TrailnotesWispWatchMinimapButton", WW.ICON_TEX,
		function() return WW.DB().opts.minimapPos end, function(v) WW.DB().opts.minimapPos = v end)
	if not ok or not b then return end
	minimap = b
	minimap:SetScript("OnClick", function(_, button)
		if button == "RightButton" then UI.OpenSettings() else UI.Toggle() end
	end)
	minimap:SetScript("OnEnter", function(self)
		local t = _G.GameTooltip
		if not t then return end
		t:SetOwner(self, "ANCHOR_LEFT")
		t:SetText(WW.NAME .. " " .. WW.VERSION, 1, 0.82, 0)
		t:AddLine("Left-click: open or close the wisp log", 0.9, 0.9, 0.9, true)
		t:AddLine("Right-click: settings", 0.9, 0.9, 0.9, true)
		t:AddLine("Ctrl+right-click: settings", 0.5, 0.5, 0.5, true)
		t:AddLine("Drag: move around the minimap", 0.5, 0.5, 0.5, true)
		t:Show()
	end)
	minimap:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
	UI.UpdateMinimapVisibility()
end
function UI.MinimapButton() return minimap end

-- ---------------------------------------------------------------------------------------------------------------------------
-- 0.1.10: the clickable reminder when the wisp is not summoned. A small movable box in the library's dialog style (dialog_frame,
-- movable_saved_position, the close X). It stays until the wisp is out or it is closed with the X or Esc. A left-click summons the
-- wisp; Ctrl+right-click opens the settings. Position: TrailnotesWispWatchDB.pos.remind.
-- ---------------------------------------------------------------------------------------------------------------------------
local REMIND_NAME = "TrailnotesWispWatchReminder"
local remind
local function RemindCfg()
	local d = WW.DB()
	if type(d.pos.remind) ~= "table" then d.pos.remind = {} end
	return d.pos.remind
end
local function BuildReminder()
	if remind then return remind end
	-- a live view of the saved position: the saved table can be replaced (a reset of the saved variables), the box keeps working
	local cfg = setmetatable({}, { __index = function(_, k) return RemindCfg()[k] end, __newindex = function(_, k, v) RemindCfg()[k] = v end })
	local f = CreateFrame("Button", REMIND_NAME, UIParent, BT)
	f:SetSize(400, 64); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true)
	W.ApplyDialogFrame(f)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	W.MakeMovable(f, cfg)
	W.RestorePosition(f, cfg, 0, 120)
	local icon = W.TitleIcon(f, WW.ICON_TEX)
	icon:ClearAllPoints(); icon:SetPoint("LEFT", f, "LEFT", 16, 0)
	f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.text:SetPoint("LEFT", icon, "RIGHT", 8, 0); f.text:SetPoint("RIGHT", f, "RIGHT", -40, 0)
	f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(true)
	f.text:SetText("Your " .. WW.WISP_NAME .. " is not summoned. Click to summon")
	f.note = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.note:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -2); f.note:SetPoint("RIGHT", f, "RIGHT", -40, 0)
	f.note:SetJustifyH("LEFT"); f.note:SetWordWrap(true); f.note:SetTextColor(1, 0.4, 0.4); f.note:Hide()
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, -5)
	close:SetScript("OnClick", function() WW.CloseReminderBox() end)
	f.close = close
	f:SetScript("OnClick", function(self, button)
		if W.RightClick(button) then return end
		if button ~= "LeftButton" then return end
		local r = WW.SummonWisp()
		if r == "called" then f.note:Hide(); f:SetHeight(64) end
	end)
	W.Tip(f, "Wisp Watch", function()
		if WW.rem and WW.rem.lastFail then return WW.rem.lastFail end
		return "Click to summon your " .. WW.WISP_NAME .. ". Drag to move the box. The X or Esc closes it."
	end)
	f:SetScript("OnHide", function()
		-- Esc hides a frame that is in UISpecialFrames: remember that it was closed, so it does not pop back
		if not f.hidingSelf and WW.rem and WW.rem.boxWanted then WW.rem.boxClosed = true end
	end)
	W.SetEscClosable(REMIND_NAME, true)
	f:Hide()
	remind = f
	UI.reminderBox = f
	return f
end
function UI.SetReminderBox(show)
	if not show and not remind then return end
	local f = BuildReminder()
	if show then
		if not f:IsShown() then W.RestorePosition(f, RemindCfg(), 0, 120); f:Show() end
	elseif f:IsShown() then
		f.hidingSelf = true; f:Hide(); f.hidingSelf = false
	end
end
function UI.ReminderNote(text) -- shown under the text when summoning did not work
	if not remind then return end
	remind.note:SetText(text); remind.note:Show(); remind:SetHeight(96)
end

function UI:Init()
	if self.inited then return end
	self.inited = true
	BuildToast()
	BuildMain()
	UI.BuildPanel()
	BuildMinimap()
	BuildReminder()
	WW.OnChange(function(key) UI.SyncPanelSoon(); if key == "minimap" then UI.UpdateMinimapVisibility() end; if key == "missing" then WW.UpdateReminderBox() end end)
end

_G.SlashCmdList = _G.SlashCmdList or {}
_G.SLASH_TRAILNOTESWISPWATCH1 = "/wispwatch"
_G.SLASH_TRAILNOTESWISPWATCH2 = "/ww"
-- /wisp belongs to Trailnotes Tourguide's own wisp watch when that is loaded (it loads first: OptionalDeps)
if not _G.SlashCmdList.TRAILNOTESWISP then _G.SLASH_TRAILNOTESWISPWATCH3 = "/wisp" end
_G.SlashCmdList["TRAILNOTESWISPWATCH"] = function(msg) UI.Slash(msg) end

-- 0.1.33: ruleset tag in the player header, e.g. "Wanderer Druid · PvE (12)": name in the header colour, tag light blue
function UI.PlayerHeadText(it, colour)
	local rs = WW.Share.RulesetOfReporter and WW.Share.RulesetOfReporter(it.player) or nil
	if not rs then return UI.HeadText(it, colour) end
	colour = LABEL -- 0.1.33: the name is brown when a ruleset tag is shown
	local cnt = " (" .. (it.head:match("%((%d+)%)$") or "") .. ")"
	return colour .. it.player .. "|r " .. WW.VALUE .. "\194\183 " .. rs .. "|r" .. colour .. cnt .. "|r"
end

-- 0.1.33: true when the sharer's stored ruleset and mine are both known and differ (prints the note)
function UI.RulesetBlocksWhisper(name)
	local S = WW.Share
	local theirs = S.RulesetOfReporter and S.RulesetOfReporter(name) or nil
	local mine = S.MyRuleset and S.MyRuleset() or nil
	if not (theirs and mine) or theirs == mine then return false end
	WW.Print(WW.WARN .. "Can't whisper " .. name .. ": they're on " .. theirs .. " and you're on " .. mine .. ". Whispers don't cross rulesets.|r")
	return true
end

function UI.WhisperHint(name)
	local S = WW.Share
	local theirs = S.RulesetOfReporter and S.RulesetOfReporter(name) or nil
	local mine = S.MyRuleset and S.MyRuleset() or nil
	if theirs and mine and theirs ~= mine then return "Right-click: can't whisper (" .. theirs .. " ruleset)" end
	return "Right-click: whisper"
end

-- 0.1.34: one "Ancient Wisdom received" row: brown labels, light-blue values
function UI.WisdomRow(e)
	local place = WW.Esc(e.zone or "unknown zone") .. (e.sub and (" - " .. WW.Esc(e.sub)) or "")
	local who = (e.src == "wisp") and "the wisp" or "you"
	local l1 = LABEL .. WW.Stamp(e.t) .. RESET .. "  " .. VALUE .. place .. RESET .. "   " .. LABEL .. "On|r " .. VALUE .. who .. RESET
	local at = (e.x and e.y) and string.format("%.1f, %.1f", e.x, e.y) or "no map point here"
	local l2 = LABEL .. "At|r " .. VALUE .. at .. RESET .. "   " .. LABEL .. "By|r " .. VALUE .. WW.Esc(e.char or "?") .. RESET
	if e.near and e.near.name then l2 = l2 .. "   " .. LABEL .. "Near|r " .. VALUE .. WW.Esc(e.near.name) .. string.format(" (%.1f)", tonumber(e.near.dist) or 0) .. RESET end
	local full = { WW.Stamp(e.t), (e.zone or "?") .. (e.sub and (" - " .. e.sub) or ""), "On " .. who, "Position " .. at, "Character " .. tostring(e.char or "?"),
		e.near and e.near.name and ("Nearest: " .. e.near.name .. " (" .. tostring(e.near.kind or "") .. ")") or "" }
	return l1 .. "\n" .. l2, full
end
