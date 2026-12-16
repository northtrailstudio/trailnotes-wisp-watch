-- Trailnotes Wisp Watch: widgets. Copied from the Trailnotes shared library (padlock + Esc lock, fade on hover,
-- minimise button, dialog frame, drop-down, forbidden-icon delete, checkbox label links, minimap
-- button) so this addon needs nothing else installed. Works on WoW Forever (16001) and Classic Era / SoD (11509).
local ADDON, WW = ...
WW.W = WW.W or {}
local W = WW.W

local CreateFrame = _G.CreateFrame
local ddCount = 0

local function Settings() if WW.UI and WW.UI.OpenSettings then WW.UI.OpenSettings() end end

-- ---------------------------------------------------------------------------------------------
-- Tooltips. Every button ends with the grey Ctrl+right-click hint.
-- ---------------------------------------------------------------------------------------------
W.CTRL_HINT = "Ctrl+right-click: settings"

function W.Tip(frame, title, body, noHint)
	frame:SetScript("OnEnter", function(self)
		_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		_G.GameTooltip:SetText(type(title) == "function" and title() or title, 1, 0.82, 0)
		local b = type(body) == "function" and body() or body
		if b and b ~= "" then _G.GameTooltip:AddLine(b, 0.9, 0.9, 0.9, true) end
		if not noHint then _G.GameTooltip:AddLine(W.CTRL_HINT, 0.5, 0.5, 0.5, true) end
		_G.GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
end

-- true when this click was a right-click (handled here: Ctrl+right opens settings, plain right does nothing)
function W.RightClick(button)
	if button ~= "RightButton" then return false end
	if _G.IsControlKeyDown and _G.IsControlKeyDown() then Settings() end
	return true
end

-- a window / frame (not a button): Ctrl+right-click anywhere on it opens settings
function W.CtrlRightFrame(frame)
	frame:HookScript("OnMouseUp", function(_, button)
		if button == "RightButton" and _G.IsControlKeyDown and _G.IsControlKeyDown() then Settings() end
	end)
end

function W.Button(parent, text, width, height, onClick, tipTitle, tipBody)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width or 100, height or 22); b:SetText(text)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, button)
		if W.RightClick(button) then return end
		onClick(self)
	end)
	if tipTitle then W.Tip(b, tipTitle, tipBody) end
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Esc lock + padlock (library: esc_proof.lua, padlock.lua)
-- ---------------------------------------------------------------------------------------------
function W.SetEscClosable(frameName, on)
	local t = _G.UISpecialFrames
	if type(t) ~= "table" then return end
	for i = #t, 1, -1 do if t[i] == frameName then table.remove(t, i) end end
	if on then table.insert(t, frameName) end
end

local LOCKED_TEX, UNLOCKED_TEX = "Interface\\Buttons\\LockButton-Locked-Up", "Interface\\Buttons\\LockButton-Unlocked-Up"
local LOCK_FALLBACK = "Interface\\PetBattles\\PetBattle-LockIcon"

function W.MakePadlock(parent, isLocked, setLocked)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(24, 24)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints()
	b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	function b:Apply()
		local locked = isLocked() and true or false
		if self.tex:SetTexture(locked and LOCKED_TEX or UNLOCKED_TEX) == false then
			self.tex:SetTexture(LOCK_FALLBACK); self.tex:SetTexCoord(0, 1, 0, 1)
		else
			self.tex:SetTexCoord(0.18, 0.82, 0.18, 0.82)
		end
	end
	b:SetScript("OnClick", function(self, button)
		if W.RightClick(button) then return end
		setLocked(not isLocked()); self:Apply()
	end)
	b:SetScript("OnEnter", function(self)
		_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if isLocked() then
			_G.GameTooltip:SetText("Unlock", 1, 0.82, 0)
			_G.GameTooltip:AddLine("Click to unlock. Then you can drag; Esc or X closes it.", 0.9, 0.9, 0.9, true)
		else
			_G.GameTooltip:SetText("Lock position", 1, 0.82, 0)
			_G.GameTooltip:AddLine("Click to lock: it can't be dragged, Esc won't close it (only the X), and it reopens after /reload.", 0.9, 0.9, 0.9, true)
		end
		_G.GameTooltip:AddLine(W.CTRL_HINT, 0.5, 0.5, 0.5, true)
		_G.GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
	b:Apply()
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Minimise button (library: minimize.lua)
-- ---------------------------------------------------------------------------------------------
local MIN_TX, MAX_TX = "Interface\\Buttons\\UI-Panel-SmallerButton", "Interface\\Buttons\\UI-Panel-BiggerButton"

-- gap: pixels between the minimise button and the X. The library default (+8) overlaps the X by 8 px, which looked cramped in this
-- window (0.1.3), so the caller passes -2: a clear 2 px of space.
function W.MinButton(parent, close, isMinimized, onToggle, gap)
	local m = CreateFrame("Button", nil, parent)
	m:SetSize(32, 32); m:SetPoint("RIGHT", close, "LEFT", gap or 8, 0)
	m:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	m:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
	function m:Apply()
		local tx = isMinimized() and MAX_TX or MIN_TX -- minimised: "Bigger" (restore); open: "Smaller"
		self:SetNormalTexture(tx .. "-Up"); self:SetPushedTexture(tx .. "-Down")
	end
	m:SetScript("OnClick", function(self, button)
		if W.RightClick(button) then return end
		onToggle(); self:Apply()
	end)
	W.Tip(m, function() return isMinimized() and "Restore" or "Minimise" end, "Fold the window up to its title bar.")
	m:Apply()
	return m
end

-- ---------------------------------------------------------------------------------------------
-- Dialog frame + gold title (library: dialog_frame.lua)
-- ---------------------------------------------------------------------------------------------
local DIALOG_BG = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"
local BACKDROP = { bgFile = DIALOG_BG, edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32,
	edgeSize = 32, insets = { left = 11, right = 11, top = 11, bottom = 11 } }

local function Underlay(owner, frame)
	local t = owner:CreateTexture(nil, "BACKGROUND", nil, -8); t:SetColorTexture(0, 0, 0, 1)
	t:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -8); t:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 8)
end

local function Border(frame, template)
	local ok, b = pcall(CreateFrame, "Frame", nil, frame, template); if not ok or not b then return nil end
	b:ClearAllPoints(); b:SetAllPoints(frame); b:SetFrameLevel(frame:GetFrameLevel()); b:EnableMouse(false); return b
end

function W.ApplyDialogFrame(frame) -- frame created with "BackdropTemplate"
	local b = Border(frame, "DialogBorderDarkTemplate")
	if b and type(b.Bg) == "table" then pcall(frame.SetBackdrop, frame, nil); Underlay(b, frame); return "DialogBorderDarkTemplate" end
	if b then b:Hide() end
	if _G.NineSliceUtil and _G.NineSliceUtil.ApplyLayoutByName then
		b = Border(frame, nil)
		if b and pcall(_G.NineSliceUtil.ApplyLayoutByName, b, "Dialog") then
			pcall(frame.SetBackdrop, frame, nil); Underlay(b, frame)
			local bg = b:CreateTexture(nil, "BACKGROUND", nil, -7); bg:SetTexture(DIALOG_BG, "REPEAT", "REPEAT")
			bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -8); bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 8)
			return "NineSlice:Dialog"
		elseif b then b:Hide() end
	end
	if frame.SetBackdrop then frame:SetBackdrop(BACKDROP); Underlay(frame, frame); return "Backdrop" end
end

function W.TitleIcon(frame, icon)
	local b = CreateFrame("Frame", nil, frame); b:SetSize(24, 24); b:SetPoint("TOPLEFT", 15, -13)
	b.edge = b:CreateTexture(nil, "BACKGROUND"); b.edge:SetAllPoints(); b.edge:SetColorTexture(0, 0, 0, 0.85)
	b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); b.icon:SetTexture(icon)
	return b
end

function W.GoldTitle(frame, text)
	local t = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); t:SetTextColor(0.83, 0.66, 0.29)
	t:SetText(text); t:SetPoint("TOP", 0, -14)
	return t
end

-- ---------------------------------------------------------------------------------------------
-- Saved position + drag (library: movable_saved_position.lua)
-- ---------------------------------------------------------------------------------------------
function W.MakeMovable(f, cfg)
	f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(s) if not cfg.locked then s:StartMoving() end end)
	f:SetScript("OnDragStop", function(s)
		s:StopMovingOrSizing()
		local p, _, rp, x, y = s:GetPoint(1)
		if p then cfg.point, cfg.relPoint, cfg.x, cfg.y = p, rp, math.floor(x + 0.5), math.floor(y + 0.5) end
		if s.SetUserPlaced then s:SetUserPlaced(false) end
	end)
end

function W.RestorePosition(f, cfg, dx, dy)
	f:ClearAllPoints()
	f:SetPoint(cfg.point or "CENTER", _G.UIParent, cfg.relPoint or "CENTER", cfg.x or dx or 0, cfg.y or dy or 0)
end

-- ---------------------------------------------------------------------------------------------
-- Fade on hover (library: fade_on_hover.lua). Eases the real alpha; only the mouse keeps it bright.
-- ---------------------------------------------------------------------------------------------
local IDLE = 3

local function Over(fr)
	if _G.MouseIsOver and _G.MouseIsOver(fr) then return true end
	if fr.IsMouseOver then local ok, v = pcall(fr.IsMouseOver, fr); if ok and v then return true end end
	return false
end

local function ChatOpen() -- reads Blizzard's variable only; no Blizzard function is called from our OnUpdate
	local w = _G.ACTIVE_CHAT_EDIT_BOX
	return w ~= nil and w ~= false
end

-- getOpts() -> { on = bool, alpha = 0..1 }. Also keeps the window bright while he types in it or the chat box is open.
function W.AttachFade(frame, getOpts)
	local idle = 0
	frame:HookScript("OnShow", function() idle = 0; frame:SetAlpha(1) end)
	frame:HookScript("OnUpdate", function(self, dt)
		local o = getOpts() or {}
		if not o.on then if self:GetAlpha() ~= 1 then self:SetAlpha(1) end; idle = 0; return end
		local target = 1
		if Over(self) or ChatOpen() or (self.IsKeyboardFocused and self:IsKeyboardFocused()) then idle = 0
		else
			idle = idle + (dt or 0)
			if idle >= IDLE then target = math.max(0.1, math.min(1, o.alpha or 0.35)) end
		end
		local a = self:GetAlpha()
		if math.abs(a - target) > 0.01 then self:SetAlpha(a + (target - a) * math.min(1, (dt or 0) * 6)) end
	end)
end

-- ---------------------------------------------------------------------------------------------
-- Checkbox with a clickable label sharing the tooltip (library: checkbox_label.lua)
-- ---------------------------------------------------------------------------------------------
function W.Check(parent, text, getFn, setFn, tip, labelWidth)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(24, 24)
	cb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", cb, "RIGHT", 2, 0); label:SetJustifyH("LEFT"); label:SetText(text)
	if labelWidth then label:SetWidth(labelWidth) end
	cb.label = label
	cb:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			self:SetChecked(not self:GetChecked()) -- the click already toggled it; a right-click must not change the option
			if _G.IsControlKeyDown and _G.IsControlKeyDown() then Settings() end
			return
		end
		setFn(self:GetChecked() and true or false)
	end)
	W.Tip(cb, text, tip)
	local hit = CreateFrame("Button", nil, cb)
	hit:SetPoint("TOPLEFT", label, "TOPLEFT", -2, 3); hit:SetPoint("BOTTOMRIGHT", label, "BOTTOMRIGHT", 2, -3)
	hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	hit:SetScript("OnClick", function(_, button) cb:Click(button) end)
	hit:SetScript("OnEnter", function() local fn = cb:GetScript("OnEnter"); if fn then fn(cb) end end)
	hit:SetScript("OnLeave", function() local fn = cb:GetScript("OnLeave"); if fn then fn(cb) end end)
	function cb:Refresh() self:SetChecked(getFn() and true or false) end
	cb:Refresh()
	return cb
end

-- ---------------------------------------------------------------------------------------------
-- Drop-down. OWN button + list on purpose (0.1.3): Blizzard's UIDropDownMenuTemplate / UIDropDownMenu_Initialize /
-- _AddButton / _SetText run through shared Blizzard globals (UIDROPDOWNMENU_*, DropDownList1), and calling them
-- from an addon taints those. Blizzard's own menus (unit right-click menus, Focus, etc.) later hit the tainted
-- values and the client shows "AddOn ... has been blocked from an action only available to the Blizzard UI".
-- Nothing here touches any Blizzard dropdown code or global.
-- choicesFn() -> { {key,label}... }; getFn() -> key; setFn(key)
-- ---------------------------------------------------------------------------------------------
local function LabelFor(choicesFn, key)
	for _, c in ipairs(choicesFn()) do if c.key == key then return c.label end end
	return tostring(key or "")
end

function W.Dropdown(parent, x, y, choicesFn, getFn, setFn, width, tip)
	width = width or 150
	ddCount = ddCount + 1
	local b = W.Button(parent, "", width + 24, 22, function(self)
		if self.list:IsShown() then self.list:Hide() else self.list:Show() end
	end)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	W.Tip(b, "Choose", tip or "Click to pick one.")
	local list = CreateFrame("Frame", nil, b, _G.BackdropTemplateMixin and "BackdropTemplate" or nil)
	list:SetFrameStrata("FULLSCREEN_DIALOG"); list:SetToplevel(true); list:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, 0); list:Hide()
	list:EnableMouse(true)
	if list.SetBackdrop then
		list:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		list:SetBackdropColor(0, 0, 0, 0.95); list:SetBackdropBorderColor(0.83, 0.66, 0.29, 1)
	end
	b.list = list
	function b:Refresh() self:SetText(LabelFor(choicesFn, getFn()) .. "  v") end -- plain "v": no triangle glyphs
	local function Build()
		local ch = choicesFn()
		list:SetSize(width + 24, #ch * 20 + 6)
		list.rows = list.rows or {}
		for i, c in ipairs(ch) do
			local r = list.rows[i]
			if not r then
				r = CreateFrame("Button", nil, list); r:SetHeight(20); r:SetPoint("TOPLEFT", 3, -3 - (i - 1) * 20); r:SetPoint("RIGHT", -3, 0)
				r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.text:SetPoint("LEFT", 4, 0); r.text:SetJustifyH("LEFT")
				r:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
				list.rows[i] = r
			end
			r:Show()
			r.text:SetText(c.label)
			if getFn() == c.key then r.text:SetTextColor(1, 0.82, 0) else r.text:SetTextColor(1, 1, 1) end
			r:SetScript("OnClick", function(_, button)
				if W.RightClick(button) then return end
				setFn(c.key); list:Hide(); b:Refresh()
			end)
		end
		for i = #ch + 1, #list.rows do list.rows[i]:Hide() end
	end
	list:SetScript("OnShow", Build)
	-- close when the mouse has been away for a moment (no global click catcher needed)
	local away = 0
	list:SetScript("OnUpdate", function(self, dt)
		if (_G.MouseIsOver and (_G.MouseIsOver(self) or _G.MouseIsOver(b))) then away = 0
		else away = away + (dt or 0); if away > 1.5 then away = 0; self:Hide() end end
	end)
	b:Refresh()
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Forbidden-icon delete button
-- ---------------------------------------------------------------------------------------------
function W.RemoveButton(parent, onClick, tipTitle, tipBody)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(18, 18)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetNormalTexture(WW.PASS_TEX)
	b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	b:SetScript("OnClick", function(self, button)
		if W.RightClick(button) then return end
		onClick(self)
	end)
	W.Tip(b, tipTitle or "Delete", tipBody)
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Scroll list (UIPanelScrollFrameTemplate: the standard scrollbar)
-- ---------------------------------------------------------------------------------------------
function W.ScrollList(parent, width, height)
	local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
	sf:SetSize(width, height)
	local child = CreateFrame("Frame", nil, sf)
	child:SetSize(width, 10)
	sf:SetScrollChild(child)
	sf:EnableMouseWheel(true)
	sf:SetScript("OnMouseWheel", function(self, delta)
		local cur = self:GetVerticalScroll() or 0
		local maxv = self:GetVerticalScrollRange() or 0
		local nv = math.max(0, math.min(maxv, cur - delta * 40))
		self:SetVerticalScroll(nv)
	end)
	return sf, child
end

-- ---------------------------------------------------------------------------------------------
-- Minimap button (library: minimap_button.lua), own saved angle, no other addon needed
-- ---------------------------------------------------------------------------------------------
function W.MinimapButton(name, iconPath, getAngle, setAngle)
	local b = CreateFrame("Button", name, _G.Minimap)
	b:SetSize(31, 31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetSize(20, 20); bg:SetPoint("TOPLEFT", 7, -5)
	local icon = b:CreateTexture(nil, "ARTWORK"); icon:SetTexture(iconPath); icon:SetSize(17, 17); icon:SetPoint("TOPLEFT", 7, -6)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local border = b:CreateTexture(nil, "OVERLAY"); border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53); border:SetPoint("TOPLEFT")
	b:SetScript("OnMouseDown", function() icon:SetTexCoord(0.12, 0.88, 0.12, 0.88) end)
	b:SetScript("OnMouseUp", function() icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end)
	function b:Place()
		local deg = tonumber(getAngle()) or 150
		local rad = math.rad(deg)
		local r = (_G.Minimap:GetWidth() / 2) + 5
		self:ClearAllPoints(); self:SetPoint("CENTER", _G.Minimap, "CENTER", math.cos(rad) * r, math.sin(rad) * r)
	end
	b:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function(s)
			local mx, my = _G.Minimap:GetCenter()
			local cx, cy = _G.GetCursorPosition()
			local sc = _G.Minimap:GetEffectiveScale()
			cx, cy = cx / sc, cy / sc
			local atan = math.atan2 or function(y, x) return math.atan(y, x) end
			local deg = math.deg(atan(cy - my, cx - mx)) % 360
			setAngle(deg); s:Place()
		end)
	end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	b:Place()
	return b
end
