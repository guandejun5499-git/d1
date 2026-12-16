--[[
	StarMap · 星图入口卡 + 星图面板 + 悬停说明（StarterPlayerScripts.StarMap，12-08，docs/D1_星图方案.md v0.3）
	WorkshopView 建它：StarMap.new(work)；每个 workshop 快照 work.ctx.starLog（服务器 StarLog.view）→ :update()；
	:controls(free) 跟着左栏按钮显隐。贴图先用占位（R.ICONS + 方块），美术交图后换 ART 表里的 ID。
	与美术的接口（第 5.1 节，名字定死）：StarMapCard / .Icon / .Title / .RouteRow / .RedDot；
	OrbitShared.StarMapFX.newPlanet(card, key)（回到家园 HUD 时播一次）、.idle(card, false)（打开面板时）。
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local shared = game.ReplicatedStorage.OrbitShared
local E = require(shared.logic.Economy)
local T = require(shared.logic:WaitForChild("Text"))
local Rules = require(shared.logic.Rules)
local Orbits = require(shared.Orbits)
local style = require(shared.UIStyle)
local R = style.R
local H = Color3.fromHex

local FX do
	local m = shared:FindFirstChild("StarMapFX")
	local ok, mod = false, nil
	if m then ok, mod = pcall(require, m) end
	FX = ok and mod or nil
end

-- 12-08 art textures (art/textures/star_map/asset_ids.md); glow / star are engine textures
local ART = {
	icon = "rbxassetid://113408223104753", bg = "rbxassetid://140444795673648", pad = "rbxassetid://81728173309224",
	meteor = "rbxassetid://137525770704572", wormhole = "rbxassetid://107993257747844",
	glow = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", star = "rbxasset://textures/glow.png",
	planets = { moon = "rbxassetid://129079150805450", mars = "rbxassetid://101955861258375", jupiter = "rbxassetid://107522970677710",
		saturn = "rbxassetid://98584668312958", uranus = "rbxassetid://124565936482271", neptune = "rbxassetid://112728916510246" },
	-- 12-09 user: planets not reached yet show their own dashed "?" outline (colour painted in, keep the image white)
	unknown = { moon = "rbxassetid://85098215600199", mars = "rbxassetid://126661133240947", jupiter = "rbxassetid://131472582820522",
		saturn = "rbxassetid://120344169103463", uranus = "rbxassetid://130068411790437", neptune = "rbxassetid://117614671014537" },
}
local WHITE = Color3.new(1, 1, 1)
-- Saturn's texture has its ring: the ball is about half the image, so it is drawn about 1.7× larger (its "?" outline too)
local function planetImage(img, key, unknown)
	if unknown then
		img.Image = ART.unknown[key] or ART.unknown.moon
		img.ImageColor3, img.ImageTransparency = WHITE, 0
	else
		img.Image = ART.planets[key] or ART.planets.moon
	end
	if key == "saturn" then
		img.AnchorPoint, img.Position, img.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.7, 1.7)
	else
		img.AnchorPoint, img.Position, img.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	end
end
local PLANET_COLOR = { moon = H("AAB2C4"), mars = H("D6603E"), jupiter = H("D6A068"), saturn = H("E2C478"), uranus = H("6ED6DE"), neptune = H("486EEC") }
local CYAN, VIOLET, MUTED, RED, GREY = H("5CE1FF"), H("A45CFF"), H("8E9AB0"), H("FF4B5C"), H("5A6180")
local GLASS = H("0B0E26")
local W0, H0 = 880, 640 -- panel design size (UIScale fits it to the screen)

local SM = {}
SM.__index = SM

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = r or UDim.new(0, 10) }, o) end
local function stroke(o, th, col, tr)
	return new("UIStroke", { Thickness = th, Color = col or R.OUT, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function text(parent, s, size, color, props)
	local l = new("TextLabel", { Text = s, TextWrapped = false, Size = UDim2.fromOffset(200, size + 6) }, parent)
	R.text(l, size, color)
	for k, v in props or {} do l[k] = v end
	return l
end
local function planetName(key, maxDest) return if key == "wormhole" then "NEXT GALAXY" else T.where(key, maxDest) end
local function pretty(key) -- "Mars" for sentences (T.planet is upper case)
	local s = T.planet(key)
	return string.sub(s, 1, 1) .. string.lower(string.sub(s, 2))
end
local function dash(v) return if v == nil then "—" else T.n(v) end

-- A planet disc (placeholder: the UIStyle planet icon tinted; not reached = the planet's dashed "?" outline)
local function disc(parent, key, size, state, z)
	local f = new("Frame", { Name = "Planet_" .. key, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z }, parent)
	if state == "reached" then
		new("ImageLabel", { Name = "Glow", Image = ART.glow, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(2.1, 2.1), ImageColor3 = PLANET_COLOR[key] or CYAN, ImageTransparency = 0.45, ZIndex = z }, f)
	end
	local img = new("ImageLabel", { Name = "Img", Image = ART.wormhole, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z + 1, ScaleType = Enum.ScaleType.Fit }, f)
	if key ~= "wormhole" then planetImage(img, key, state ~= "reached") end
	if key == "wormhole" then
		local lock = R.icon(f, "lock")
		lock.AnchorPoint, lock.Position, lock.Size, lock.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.42, 0.42), z + 3
	elseif state == "locked" then
		text(f, "?", math.floor(size * 0.5), MUTED, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z + 3,
			TextXAlignment = Enum.TextXAlignment.Center })
	else
		if state == "seen" then
			local ring = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3),
				BackgroundTransparency = 1, ZIndex = z }, f)
			corner(ring, UDim.new(1, 0))
			stroke(ring, 2, CYAN, 0.35)
		end
	end
	return f, img
end

-- Straight segment between two points (solid) or a dashed one
local function segment(parent, a, b, color, th, tr, dashed, z)
	local d = b - a
	local len = d.Magnitude
	local rot = math.deg(math.atan2(d.Y, d.X))
	if not dashed then
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), Size = UDim2.fromOffset(len, th),
			Rotation = rot, BackgroundColor3 = color, BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = z }, parent)
		corner(f, UDim.new(1, 0))
		return f
	end
	local n = math.max(1, math.floor(len / 14))
	for i = 0, n - 1 do
		local p = a + d * ((i + 0.5) / n)
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(7, th), Rotation = rot,
			BackgroundColor3 = color, BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = z }, parent)
	end
end

-- Meteor (art: white head + tail, head pointing right): dyed with ImageColor3, turned along the route; the head sits at `at`
local function meteor(parent, at, dir, color, z)
	local rot = math.deg(math.atan2(dir.Y, dir.X))
	local c = at - dir.Unit * 28 -- the image turns around its centre; the head is near its right end
	new("ImageLabel", { Name = "Meteor", Image = ART.meteor, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y),
		Size = UDim2.fromOffset(64, 16), Rotation = rot, ImageColor3 = color, ZIndex = z }, parent)
end

------------------------------------------------------------------ data helpers
function SM:padDv()
	local w = self.work.data
	local pad = w and w.pad
	local p = pad and Rules.performance(pad)
	if p and p.dv then return math.floor(p.dv + 0.5), true end
	local log = self.log
	return log and (log.lastDv or (log.log[1] and log.log[1].dv)), false
end
-- Previous landed flight before log entry i (crashes skipped)
function SM:previous(i)
	for k = i + 1, #self.log.log do
		local e = self.log.log[k]
		if not e.crashed then return e end
	end
	return nil
end
-- Part suggestion: per slot, the best owned part (bag or staged) swapped into the pad; the slot with the biggest Δv gain
function SM:suggestion()
	local w = self.work.data
	local base = w and (w.pad or w.staged)
	if not base then return nil end
	local p0 = Rules.performance(base)
	local dv0 = p0.dv or -math.huge
	local best
	for _, slot in E.SLOTS do
		local tiers = {}
		for key, n in w.bag or {} do
			local s, t = string.match(key, "^(%a+)_(%d+)$")
			if s == slot and n > 0 then tiers[tonumber(t)] = true end
		end
		if w.staged and w.staged[slot] then tiers[w.staged[slot]] = true end
		for tier in tiers do
			if tier ~= base[slot] then
				local eq = table.clone(base)
				eq[slot] = tier
				local p = Rules.performance(eq)
				local gain = (p.dv or -math.huge) - dv0
				if p.dv and gain > 0.5 and (not best or gain > best.gain) then best = { slot = slot, tier = tier, gain = gain } end
			end
		end
	end
	return best
end

------------------------------------------------------------------ construction
function SM.new(work)
	local self = setmetatable({ work = work, open = false, played = {} }, SM)
	self:buildCard()
	self:buildPanel()
	return self
end

function SM:buildCard()
	local gui = self.work.gui
	local card = new("Frame", { Name = "StarMapCard", Position = UDim2.fromOffset(14, 56), Size = UDim2.fromOffset(282, 84), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, gui)
	corner(card, UDim.new(0, 16)) -- 12-09 user: no outline; card B "bright night sky" gradient + thin top edge
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(H("3B4CC4"), H("26217A")) }, card)
	local edge = new("Frame", { Name = "TopEdge", Position = UDim2.fromOffset(16, 1), Size = UDim2.fromOffset(250, 2), BackgroundColor3 = H("AABEFF"),
		BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 5 }, card)
	corner(edge, UDim.new(1, 0))
	local icon = new("ImageLabel", { Name = "Icon", Image = ART.icon, Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit, ZIndex = 6 }, card)
	local title = text(card, "STAR MAP", 26, nil, { Name = "Title", Position = UDim2.fromOffset(88, 6), Size = UDim2.fromOffset(186, 32), ZIndex = 6,
		TextXAlignment = Enum.TextXAlignment.Left })
	local row = new("Frame", { Name = "RouteRow", Position = UDim2.fromOffset(88, 40), Size = UDim2.fromOffset(186, 40), BackgroundTransparency = 1, ZIndex = 6 }, card)
	local from = new("ImageLabel", { Name = "From", Image = ART.pad, BackgroundTransparency = 1, Size = UDim2.fromOffset(18, 18), ZIndex = 7 }, row)
	local bar = new("Frame", { Name = "Bar", Position = UDim2.fromOffset(24, 6), Size = UDim2.fromOffset(134, 6), BackgroundColor3 = H("161A52"), BorderSizePixel = 0, ZIndex = 7 }, row)
	corner(bar, UDim.new(1, 0))
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = CYAN, BorderSizePixel = 0, ZIndex = 8 }, bar)
	corner(fill, UDim.new(1, 0))
	local head = new("ImageLabel", { Name = "Head", Image = ART.star, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(18, 18), ZIndex = 9 }, fill)
	local to = new("ImageLabel", { Name = "To", Image = ART.unknown.moon, BackgroundTransparency = 1, Position = UDim2.fromOffset(164, 0), Size = UDim2.fromOffset(18, 18),
		ZIndex = 7 }, row)
	local toRing = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.35, 1.35), BackgroundTransparency = 1, ZIndex = 7 }, to)
	corner(toRing, UDim.new(1, 0))
	stroke(toRing, 1.5, CYAN, 0.3)
	local line = text(row, "", 14, MUTED, { Name = "Line", Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(186, 18), ZIndex = 7, TextXAlignment = Enum.TextXAlignment.Left, RichText = true })
	local hit = new("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, card)
	local scale = new("UIScale", {}, card)
	hit.Activated:Connect(function() self:openPanel() end)
	hit.MouseEnter:Connect(function() TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.03 }):Play() end)
	hit.MouseLeave:Connect(function() TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
	R.reddot(card, false)
	self.card = card
	self.cardParts = { icon = icon, title = title, row = row, from = from, to = to, toRing = toRing, bar = bar, fill = fill, head = head, line = line }
	-- 12-13 (producer, HUD layout v0.3 A, art U-H1): short screens (height < 520, phones in landscape) get the compact card,
	-- 196 × 52, right of the tile column (x 52, y 14): icon, STAR MAP, the bar and "21% → SATURN" (the Δv numbers are in the
	-- panel). Desktop keeps the full card at (14, 56).
	local function place()
		local short = gui.AbsoluteSize.Y < 520
		self.compact = short
		card.Position = if short then UDim2.fromOffset(52, 14) else UDim2.fromOffset(14, 56)
		card.Size = if short then UDim2.fromOffset(196, 52) else UDim2.fromOffset(282, 84)
		edge.Size = UDim2.fromOffset(if short then 164 else 250, 2)
		icon.Position = if short then UDim2.fromOffset(5, 6) else UDim2.fromOffset(7, 7)
		icon.Size = if short then UDim2.fromOffset(40, 40) else UDim2.fromOffset(70, 70)
		title.Position = if short then UDim2.fromOffset(52, 4) else UDim2.fromOffset(88, 6)
		title.Size = if short then UDim2.fromOffset(136, 22) else UDim2.fromOffset(186, 32)
		title.TextSize = if short then 17 else 26
		row.Position = if short then UDim2.fromOffset(52, 27) else UDim2.fromOffset(88, 40)
		row.Size = if short then UDim2.fromOffset(136, 22) else UDim2.fromOffset(186, 40)
		bar.Position = if short then UDim2.fromOffset(0, 0) else UDim2.fromOffset(24, 6)
		bar.Size = if short then UDim2.fromOffset(136, 4) else UDim2.fromOffset(134, 6)
		head.Size = if short then UDim2.fromOffset(12, 12) else UDim2.fromOffset(18, 18)
		from.Visible, to.Visible = not short, not short
		line.Position = if short then UDim2.fromOffset(0, 6) else UDim2.fromOffset(0, 20)
		line.Size = if short then UDim2.fromOffset(136, 16) else UDim2.fromOffset(186, 18)
		if self.log then self:refreshCard() end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
end

function SM:buildPanel()
	-- 12-13 (总控): own ScreenGui one DisplayOrder above the HUD, so the STAR MAP card and the HUD red dots can't draw over
	-- the panel (the HUD is ZIndexBehavior Global). Same size and inset as the HUD, so fit() and the positions are unchanged.
	local hud = self.work.gui
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "StarMapLayer", false, hud.DisplayOrder + 1
	gui.IgnoreGuiInset, gui.ZIndexBehavior, gui.ScreenInsets = hud.IgnoreGuiInset, hud.ZIndexBehavior, hud.ScreenInsets
	gui.Parent = hud.Parent
	local holder = new("Frame", { Name = "StarMapPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(W0, H0),
		Visible = false, ZIndex = 5 }, gui)
	local p = R.panel(holder, nil, {})
	self.work.pages.tap(p.close, function() self:close() end)
	self.panel = holder
	self.panelScale = new("UIScale", {}, holder)
	local function fit()
		local s = gui.AbsoluteSize
		local wide = s.X >= 900
		local w = if wide then math.min(s.X * 0.58, s.Y * 0.9 * W0 / H0) else math.min(s.X * 0.96, s.Y * 0.94 * W0 / H0)
		w = math.max(w, 300)
		self.panelScale.Scale = w / W0
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	-- title bar
	new("ImageLabel", { Name = "TitleIcon", Image = ART.icon, Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit, ZIndex = 7 }, holder)
	text(holder, "STAR MAP", 30, nil, { Position = UDim2.fromOffset(70, 14), Size = UDim2.fromOffset(170, 36), ZIndex = 7, TextXAlignment = Enum.TextXAlignment.Left })
	self.sub = text(holder, "", 17, MUTED, { Position = UDim2.fromOffset(240, 22), Size = UDim2.fromOffset(500, 24), ZIndex = 7, TextXAlignment = Enum.TextXAlignment.Left })
	self.body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, holder)
	-- tooltip (one per panel; hover on desktop, tap on touch)
	local tip = new("Frame", { Name = "StarTip", BackgroundColor3 = GLASS, BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false, ZIndex = 60,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0) }, holder)
	corner(tip, UDim.new(0, 10))
	stroke(tip, 2, CYAN, 0.1)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, tip)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
	self.tipTitle = text(tip, "", 18, nil, { LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), ZIndex = 61, TextXAlignment = Enum.TextXAlignment.Left })
	self.tipBody = text(tip, "", 15, H("C8D2EA"), { LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 19), ZIndex = 61,
		TextXAlignment = Enum.TextXAlignment.Left })
	self.tip = tip
	holder.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and self.tipOwner and not self.tipTouch then self:hideTip() end
		self.tipTouch = nil
	end)
end

------------------------------------------------------------------ tooltip
function SM:hideTip()
	self.tip.Visible = false
	self.tipOwner = nil
end
function SM:showTip(obj, title, body)
	if not obj.Parent then return end
	self.tipTitle.Text, self.tipBody.Text = title, body
	self.tipOwner = obj
	self.tip.Visible = true
	-- above the element; flipped below when it would leave the panel (panel-space offsets, the panel UIScale divides out)
	local s = self.panelScale.Scale
	local ap, as = (obj.AbsolutePosition - self.panel.AbsolutePosition) / s, obj.AbsoluteSize / s
	task.defer(function()
		local ts = self.tip.AbsoluteSize / s
		local x = math.clamp(ap.X + as.X / 2 - ts.X / 2, 8, W0 - ts.X - 8)
		local y = ap.Y - ts.Y - 8
		if y < 8 then y = ap.Y + as.Y + 8 end
		self.tip.Position = UDim2.fromOffset(x, y)
	end)
end
function SM:hover(obj, title, body)
	obj.Active = true
	obj.MouseEnter:Connect(function() self:showTip(obj, title, body) end)
	obj.MouseLeave:Connect(function() if self.tipOwner == obj then self:hideTip() end end)
	obj.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch then return end
		self.tipTouch = true
		if self.tipOwner == obj then self:hideTip() else self:showTip(obj, title, body) end
	end)
end

------------------------------------------------------------------ open / close
function SM:openPanel()
	if not self.log or not self.work.data then return end
	self.work:close()
	self.work.indexView:close()
	self.open = true
	self.panel.Visible = true
	local fresh = self.log.newPlanet
	self:render(fresh)
	if FX and FX.idle then pcall(FX.idle, self.card, false) end
	if self.log.dot or self.log.newPlanet then
		self.log.dot, self.log.newPlanet = nil, nil -- the server clears them too (starSeen)
		self:refreshCard()
		self.work:command("starSeen")
	end
	self.work:controls()
end
function SM:close()
	if not self.open then return end
	self.open = false
	self.panel.Visible = false
	self:hideTip()
	self.work:controls()
end

------------------------------------------------------------------ data in
function SM:update(log)
	if not log then return end
	-- a new planet already waiting in the first snapshot (rejoin): straight to the waiting state, no flight-in show
	if self.log == nil and log.newPlanet then self.restore = log.newPlanet end
	self.log = log
	self:refreshCard()
	if self.open then self:render() end
end
-- Shown with the left-column buttons (free = home HUD, not flying, no full-screen panel); never before the guide ends
function SM:controls(free)
	local w = self.work.data
	-- the guide's last step is "free" (Workshop.landed), older saves have none
	local show = free == true and w ~= nil and (w.guide == nil or w.guide == "free") and self.log ~= nil and (self.log.flights or 0) > 0
	self.card.Visible = show
	if self.open and not (w and self.log) then self:close() end
	if show then
		local key = self.log.newPlanet
		if key and not self.played[key] then
			self.played[key] = true
			local rejoin = self.restore == key
			local fn = FX and (if rejoin then FX.idle else FX.newPlanet)
			if fn then
				task.defer(function()
					local ok, err
					if rejoin then ok, err = pcall(fn, self.card, true, key) else ok, err = pcall(fn, self.card, key) end
					if not ok then warn("StarMapFX", err) end
				end)
			end
		end
	end
end

-- Entry card: red dot + mini route in one of four states (progress / READY / NEW PLANET / NEXT GALAXY)
function SM:refreshCard()
	local c, log = self.cardParts, self.log
	local maxDest = log.maxDest or 0
	R.reddot(self.card, if log.dot then "!" else false)
	local dv, built = self:padDv()
	local cur = E.PLANETS[maxDest]
	local nextPl = E.PLANETS[maxDest + 1]
	c.from.Image, c.from.ImageColor3 = if cur then ART.planets[cur.key] else ART.pad, WHITE
	-- the next planet is not reached yet: its dashed "?" outline (the card's 18 px icon keeps its own size, Saturn's ring included)
	c.to.Image = if not nextPl then ART.wormhole else (ART.unknown[nextPl.key] or ART.unknown.moon)
	c.to.ImageColor3, c.to.ImageTransparency = WHITE, 0
	c.toRing.Visible = true
	c.head.Visible = true
	local color, fillX, line, short
	if log.newPlanet then
		local key = log.newPlanet
		color, fillX, line = R.GOLD, 1, ("NEW PLANET · %s"):format(T.planet(key))
		short = ("NEW · %s"):format(T.planet(key))
		c.to.Image, c.to.ImageColor3 = ART.planets[key] or ART.planets.moon, WHITE
		c.toRing.Visible = false
		c.head.Visible = false
	elseif not nextPl then
		color, fillX, line = R.GOLD, 1, "NEXT GALAXY · coming soon"
		short = "NEXT GALAXY"
		c.to.Image, c.to.ImageTransparency = ART.wormhole, 0
		c.head.Visible = false
	else
		local need = nextPl.dv
		fillX = math.clamp((dv or 0) / need, 0, 1)
		local where = planetName(nextPl.key, maxDest)
		if built and dv and dv >= need then
			color, line = R.GREEN, ('<font color="#FFAA2E">READY</font> · Δv %s/%s → %s'):format(T.n(dv), T.n(need), where)
			short = ('<font color="#FFAA2E">READY</font> → %s'):format(where)
		else
			color, line = CYAN, ("Δv %s/%s → %s"):format(dash(dv), T.n(need), where)
			short = ("%d%% → %s"):format(math.floor(fillX * 100), where)
		end
		if not built then color = MUTED end
	end
	c.fill.BackgroundColor3 = color
	c.fill.Size = UDim2.fromScale(fillX, 1)
	-- 12-13: the compact card (short screens) shows the short line ("21% → SATURN"); its planet icons stay hidden
	if self.compact then
		line = short or line
		c.from.Visible, c.to.Visible = false, false
	end
	c.line.Text = line
	-- card B: white text on the bright card (READY tag is orange via RichText), lighter grey when no rocket, gold stays gold
	c.line.TextColor3 = if color == MUTED then H("B8C2E0") elseif color == R.GOLD then R.GOLD else WHITE
	c.line.TextScaled = utf8.len((line:gsub("<[^>]->", ""))) > (if self.compact then 18 else 24)
end

------------------------------------------------------------------ panel
local NODES = { -- main map anchor points (map frame space, 848 × 300) and disc sizes (rough real order and scale)
	pad = { 62, 196, 54 }, moon = { 168, 150, 30 }, mars = { 266, 206, 38 }, jupiter = { 398, 128, 76 }, saturn = { 530, 196, 64 },
	uranus = { 644, 118, 50 }, neptune = { 744, 190, 50 }, wormhole = { 818, 96, 48 },
}

function SM:clearBody()
	self:hideTip()
	for _, c in self.body:GetChildren() do c:Destroy() end
end

function SM:render(fresh)
	if not self.log then return end
	self:clearBody()
	local log, body = self.log, self.body
	local maxDest = log.maxDest or 0
	self.sub.Text = if maxDest > 0 then ("%d / %d reached · farthest %s"):format(maxDest, #E.PLANETS, pretty(E.PLANETS[maxDest].key))
		else ("0 / %d reached"):format(#E.PLANETS)
	self:renderMap(body, maxDest, fresh)
	self:renderLast(body)
	self:renderNext(body, maxDest)
	self:renderRecent(body)
end

function SM:renderMap(body, maxDest, fresh)
	local map = new("Frame", { Name = "Map", Position = UDim2.fromOffset(16, 62), Size = UDim2.fromOffset(848, 300), BackgroundColor3 = H("070A1E"), BorderSizePixel = 0,
		ClipsDescendants = true, ZIndex = 6 }, body)
	corner(map, UDim.new(0, 14))
	stroke(map, 2, H("2A3370"))
	-- the art's nebula background (1024 × 512, cropped to the 848 × 300 map)
	local bg = new("ImageLabel", { Name = "Background", Image = ART.bg, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 6 }, map)
	corner(bg, UDim.new(0, 14))
	local function at(key) local n = NODES[key] return Vector2.new(n[1], n[2]) end
	-- routes
	local dv = self:padDv()
	local chain = { "pad" }
	for _, pl in E.PLANETS do table.insert(chain, pl.key) end
	for k = 1, #chain - 1 do
		local a, b = at(chain[k]), at(chain[k + 1])
		if k <= maxDest then
			segment(map, a, b, CYAN, 4, 0.15, false, 7)
			meteor(map, a + (b - a) * 0.62, b - a, CYAN, 8)
		elseif k == maxDest + 1 then
			segment(map, a, b, CYAN, 3, 0.35, true, 7)
			local need = E.PLANETS[k].dv
			local from = if k > 1 then E.PLANETS[k - 1].dv else 0
			local f = math.clamp(((dv or 0) - from) / math.max(1, need - from), 0.05, 1)
			meteor(map, a + (b - a) * f, b - a, R.GOLD, 8)
		else
			segment(map, a, b, GREY, 2, 0.45, true, 7)
		end
	end
	if Orbits.visible("wormhole", maxDest) then segment(map, at("neptune"), at("wormhole"), VIOLET, 2, 0.4, true, 7) end
	-- space launch pad (art texture)
	local padN = NODES.pad
	local pad = new("ImageLabel", { Name = "LaunchPad", Image = ART.pad, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(padN[1], padN[2]), Size = UDim2.fromOffset(padN[3] * 1.5, padN[3] * 1.5), ScaleType = Enum.ScaleType.Fit, ZIndex = 9 }, map)
	self:hover(pad, "Launch pad", "Every flight starts here")
	-- planets
	for i, pl in E.PLANETS do
		local key = pl.key
		local n = NODES[key]
		local st = self.log.planets and self.log.planets[key]
		local state = if i <= maxDest then "reached" elseif Orbits.visible(key, maxDest) then "seen" else "locked"
		local f, img = disc(map, key, n[3], state, 10)
		f.Position = UDim2.fromOffset(n[1], n[2])
		local name = text(map, planetName(key, maxDest), 15, if state == "locked" then MUTED else nil, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(110, 20),
			Position = UDim2.fromOffset(n[1], n[2] + n[3] / 2 + 6), ZIndex = 12, TextXAlignment = Enum.TextXAlignment.Center })
		if state == "reached" then
			local laps = st and st.bestLaps
			local badge = text(map, if laps then ("×%d"):format(laps) else "—", 15, R.GOLD, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(60, 18),
				Position = UDim2.fromOffset(n[1], n[2] + n[3] / 2 + 24), ZIndex = 12, TextXAlignment = Enum.TextXAlignment.Center })
			badge.Name = "Laps"
			if i == maxDest then -- farthest: gold rocket flag
				local flag = new("Frame", { Name = "Flag", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(n[1] + n[3] * 0.25, n[2] - n[3] * 0.3), Size = UDim2.fromOffset(30, 30),
					BackgroundColor3 = R.GOLD, ZIndex = 13 }, map)
				corner(flag, UDim.new(0.3, 0))
				stroke(flag, 2.5)
				local fi = R.icon(flag, "rocket")
				fi.AnchorPoint, fi.Position, fi.Size, fi.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.75, 0.75), 14
			end
			local first = st and st.firstFlight
			self:hover(f, pretty(key), ("First reached on flight %s · best %s laps · flown %s×"):format(if first then "#" .. first else "—", dash(laps), dash(st and st.visits)))
			if fresh == key then
				-- discovery: the dashed "?" outline over the planet fades away and the glow swells in
				local sil = img:Clone()
				sil.Name, sil.ZIndex = "Silhouette", img.ZIndex + 1
				planetImage(sil, key, true)
				sil.Parent = f
				local fade = TweenService:Create(sil, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })
				fade.Completed:Once(function() sil:Destroy() end)
				fade:Play()
				local sc = new("UIScale", { Scale = 0.6 }, f)
				TweenService:Create(sc, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		elseif state == "seen" then
			text(map, ("Δv %s"):format(T.n(pl.dv)), 14, CYAN, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(80, 18),
				Position = UDim2.fromOffset(n[1], n[2] + n[3] / 2 + 24), ZIndex = 12, TextXAlignment = Enum.TextXAlignment.Center })
			self:hover(f, pretty(key), ("Discovered · needs Δv %s"):format(T.n(pl.dv)))
		else
			name.Text = "???"
			self:hover(f, "???", "Fly farther to discover")
		end
	end
	if Orbits.visible("wormhole", maxDest) then
		local n = NODES.wormhole
		local f = disc(map, "wormhole", n[3], "seen", 10)
		f.Position = UDim2.fromOffset(n[1], n[2])
		text(map, "NEXT GALAXY", 13, VIOLET, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(100, 18), Position = UDim2.fromOffset(n[1] - 14, n[2] + n[3] / 2 + 4),
			ZIndex = 12, TextXAlignment = Enum.TextXAlignment.Center })
		self:hover(f, "Wormhole", "The next galaxy · coming soon")
	end
	-- legend
	local legend = new("Frame", { Name = "Legend", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(282, 28), BackgroundColor3 = GLASS,
		BackgroundTransparency = 0.2, ZIndex = 12 }, map)
	corner(legend, UDim.new(1, 0))
	for i, e in { { "flown", CYAN, 0 }, { "discovered", CYAN, 0.55 }, { "locked", GREY, 0 } } do
		local x = 14 + (i - 1) * 90
		local d = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = e[2],
			BackgroundTransparency = e[3], ZIndex = 13 }, legend)
		corner(d, UDim.new(1, 0))
		text(legend, e[1], 13, H("C8D2EA"), { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x + 14, 0.5, 0), Size = UDim2.fromOffset(74, 16), ZIndex = 13,
			TextXAlignment = Enum.TextXAlignment.Left })
	end
end

local function section(parent, name)
	return text(parent, name, 17, nil, { Name = "Header", Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(120, 22), ZIndex = 9, TextXAlignment = Enum.TextXAlignment.Left })
end
local function box(parent, name, pos, size)
	local f = new("Frame", { Name = name, Position = pos, Size = size, BackgroundColor3 = H("141A40"), BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 7 }, parent)
	corner(f, UDim.new(0, 14))
	stroke(f, 2, H("2A3370"))
	return f
end
local function tag(parent, s, color, pos)
	local t = text(parent, s, 14, if color == R.GREEN then H("0B2A18") else Color3.new(1, 1, 1), { AnchorPoint = Vector2.new(0, 0.5), Position = pos,
		Size = UDim2.fromOffset(math.max(34, 12 + #s * 8), 22), BackgroundTransparency = 0, BackgroundColor3 = color, ZIndex = 10, TextXAlignment = Enum.TextXAlignment.Center })
	t.RStroke.Enabled = false
	corner(t, UDim.new(1, 0))
	return t
end
-- ▲ / = / ▼ against the previous landed flight (weaker is grey, never red)
local function compare(cur, prev)
	if cur == nil or prev == nil then return "—", GREY end
	if cur > prev then return "▲ " .. T.n(cur - prev), R.GREEN end
	if cur == prev then return "=", GREY end
	return "▼", GREY
end

function SM:renderLast(body)
	local f = box(body, "Last", UDim2.fromOffset(16, 374), UDim2.fromOffset(414, 170))
	section(f, "LAST")
	local e = self.log.log and self.log.log[1]
	local iconFrame = new("Frame", { Name = "LastPlanet", Position = UDim2.fromOffset(16, 40), Size = UDim2.fromOffset(100, 100), BackgroundTransparency = 1, ZIndex = 9 }, f)
	if not e then
		disc(iconFrame, "moon", 84, "locked", 9).Position = UDim2.fromScale(0.5, 0.5)
		text(f, "No flights recorded yet", 16, MUTED, { Position = UDim2.fromOffset(130, 76), Size = UDim2.fromOffset(270, 24), ZIndex = 9, TextXAlignment = Enum.TextXAlignment.Left })
		self:hover(iconFrame, "Last flight", "Fly once to start your log")
		return
	end
	local prev = self:previous(1)
	local first = prev == nil
	if e.crashed then
		f.UIStroke.Color = RED
		local boom = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(76, 76), BackgroundColor3 = RED, ZIndex = 9 }, iconFrame)
		corner(boom, UDim.new(1, 0))
		stroke(boom, 3)
		text(boom, "!", 44, nil, { Size = UDim2.fromScale(1, 1), ZIndex = 10, TextXAlignment = Enum.TextXAlignment.Center })
		tag(iconFrame, "CRASH", RED, UDim2.new(0.5, -30, 1, -8))
		self:hover(iconFrame, ("Flight #%d · Crash"):format(e.n), "Robots repaired it · " .. T.n(e.coins or 0) .. " base coins")
	else
		local key = e.dest or "moon"
		local d = disc(iconFrame, key, 84, "reached", 9)
		d.Position = UDim2.fromScale(0.5, 0.5)
		local laps = text(iconFrame, ("×%d"):format(e.laps or 0), 20, R.GOLD, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1.02, 1.02), Size = UDim2.fromOffset(44, 26),
			ZIndex = 12, TextXAlignment = Enum.TextXAlignment.Right })
		laps.Name = "Laps"
		self:hover(iconFrame, ("Flight #%d · %s"):format(e.n, if e.dest then pretty(e.dest) else "Orbit"), ("Reached %s, flew %d lap%s"):format(
			if e.dest then pretty(e.dest) else "orbit", e.laps or 0, if e.laps == 1 then "" else "s"))
		local recs = e.records or {}
		if #recs > 0 then
			local trophy = new("Frame", { Name = "Trophy", Position = UDim2.fromOffset(-6, -6), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = R.GOLD, ZIndex = 13 }, iconFrame)
			corner(trophy, UDim.new(1, 0))
			stroke(trophy, 2.5)
			local ti = R.icon(trophy, "trophy")
			ti.AnchorPoint, ti.Position, ti.Size, ti.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.72, 0.72), 14
			local lines = {}
			for _, r in recs do
				if r.kind == "planet" then table.insert(lines, "First time at " .. pretty(r.key))
				elseif r.kind == "laps" then table.insert(lines, ("Most laps at %s (before: %s)"):format(pretty(r.key), dash(r.before)))
				else table.insert(lines, ("Most coins in one flight (before: %s)"):format(dash(r.before))) end
			end
			self:hover(trophy, if recs[1].kind == "planet" then "New planet" else "New record", table.concat(lines, "\n"))
		end
	end
	-- three rows: Δv, coins, PERFECT
	local rows = {
		{ "rocket", ("Δv %s"):format(dash(e.dv)), e.dv, prev and prev.dv, "Rocket Δv " .. dash(e.dv), "dv" },
		{ "coin", T.n(e.coins or 0), e.coins, prev and prev.coins, "Coins " .. T.n(e.coins or 0), "coins" },
		{ "star", ("%s / %s"):format(dash(e.perfects), dash(e.gates)), e.perfects, prev and prev.perfects, ("Perfect ignitions %s / %s"):format(dash(e.perfects), dash(e.gates)), "perfects" },
	}
	for i, r in rows do
		local y = 40 + (i - 1) * 40
		local line = new("Frame", { Name = "Row_" .. r[6], Position = UDim2.fromOffset(130, y), Size = UDim2.fromOffset(270, 34), BackgroundTransparency = 1, ZIndex = 9 }, f)
		local ic = R.icon(line, r[1], 28)
		ic.AnchorPoint, ic.Position, ic.ZIndex = Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0), 10
		if r[1] == "star" then ic.ImageColor3 = H("C08CFF") end
		text(line, r[2], 20, nil, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 36, 0.5, 0), Size = UDim2.fromOffset(150, 26), ZIndex = 10,
			TextXAlignment = Enum.TextXAlignment.Left })
		local body2
		if e.crashed then
			tag(line, "—", GREY, UDim2.new(0, 196, 0.5, 0))
			body2 = "Crash flight · not compared"
		elseif first then
			-- no earlier landed flight: the very first flight says so, after only crashes the tags read "—"
			if e.n ~= 1 then tag(line, "—", GREY, UDim2.new(0, 196, 0.5, 0)) end
			body2 = if e.n == 1 then "First flight" else "No earlier landed flight to compare"
		else
			local s, col = compare(r[3], r[4])
			tag(line, s, col, UDim2.new(0, 196, 0.5, 0))
			local before = if r[6] == "dv" then dash(r[4]) elseif r[6] == "coins" then dash(r[4]) else ("%s / %s"):format(dash(prev.perfects), dash(prev.gates))
			local diff = if r[3] and r[4] then r[3] - r[4] else nil
			body2 = ("Last flight %s · %s"):format(before, if diff == nil then "—" elseif diff > 0 then "up " .. T.n(diff) elseif diff == 0 then "same as last flight" else "down " .. T.n(-diff))
		end
		self:hover(line, r[5], body2)
	end
	if first and not e.crashed and e.n == 1 then
		tag(f, "FIRST FLIGHT", H("2F8CFF"), UDim2.fromOffset(310, 20))
	end
end

function SM:renderNext(body, maxDest)
	local f = box(body, "Next", UDim2.fromOffset(450, 374), UDim2.fromOffset(414, 170))
	section(f, "NEXT")
	local dv, built = self:padDv()
	local cur = E.PLANETS[maxDest]
	local nextPl = E.PLANETS[maxDest + 1]
	local from = new("Frame", { Name = "Current", Position = UDim2.fromOffset(20, 56), Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, ZIndex = 9 }, f)
	if cur then disc(from, cur.key, 52, "reached", 9).Position = UDim2.fromScale(0.5, 0.5)
	else
		new("ImageLabel", { Image = ART.pad, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, ZIndex = 10 }, from)
	end
	self:hover(from, "Farthest: " .. (if cur then pretty(cur.key) else "Launch pad"), if cur then ("Your rocket reaches %s now"):format(pretty(cur.key)) else "Fly to the Moon first")
	local to = new("Frame", { Name = "NextPlanet", Position = UDim2.fromOffset(334, 56), Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, ZIndex = 9 }, f)
	local bar = new("Frame", { Name = "Bar", Position = UDim2.fromOffset(88, 78), Size = UDim2.fromOffset(234, 12), BackgroundColor3 = H("1D2350"), BorderSizePixel = 0, ZIndex = 9 }, f)
	corner(bar, UDim.new(1, 0))
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = CYAN, BorderSizePixel = 0, ZIndex = 10 }, bar)
	corner(fill, UDim.new(1, 0))
	-- 12-09: BUILD ROCKET (and the part suggestion next to it) centred in the card (414 wide)
	local build = new("TextButton", { Name = "BuildRocket", Text = "BUILD ROCKET", Position = UDim2.fromOffset(113, 122), Size = UDim2.fromOffset(188, 38), ZIndex = 10 }, f)
	R.button(build, "blue")
	self.work.pages.tap(build, function() self:close() self.work:open("bay") end)
	if not nextPl then
		disc(to, "wormhole", 52, "seen", 9).Position = UDim2.fromScale(0.5, 0.5)
		fill.Size, fill.BackgroundColor3 = UDim2.fromScale(1, 1), R.GOLD
		text(f, "NEXT GALAXY · coming soon", 16, VIOLET, { Position = UDim2.fromOffset(88, 50), Size = UDim2.fromOffset(234, 22), ZIndex = 10, TextXAlignment = Enum.TextXAlignment.Center })
		self:hover(to, "Next stop: a new galaxy", "The wormhole opens soon")
		self:hover(bar, "All 6 planets reached", "Coming soon: the next galaxy")
		return
	end
	local seen = Orbits.visible(nextPl.key, maxDest)
	disc(to, nextPl.key, 52, if seen then "seen" else "locked", 9).Position = UDim2.fromScale(0.5, 0.5)
	local where = planetName(nextPl.key, maxDest)
	local need = nextPl.dv
	local pct = math.clamp((dv or 0) / need, 0, 1)
	fill.Size = UDim2.fromScale(pct, 1)
	local ready = built and dv and dv >= need
	fill.BackgroundColor3 = if ready then R.GREEN elseif built then CYAN else MUTED
	if not built then fill.BackgroundTransparency = 0.45 end
	new("ImageLabel", { Image = ART.star, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(28, 28),
		ZIndex = 11, ImageTransparency = if built then 0 else 0.5 }, fill)
	local nums = text(f, ("Δv %s / %s"):format(dash(dv), T.n(need)), 15, if built then H("C8D2EA") else MUTED,
		{ Position = UDim2.fromOffset(88, 94), Size = UDim2.fromOffset(234, 20), ZIndex = 10, TextXAlignment = Enum.TextXAlignment.Center })
	self:hover(to, "Next stop: " .. where, if seen then ("Discovered · needs Δv %s"):format(T.n(need)) else "Fly farther to discover")
	self:hover(bar, ("Δv %s / %s"):format(dash(dv), T.n(need)), if not built then "Rocket not built · showing your last rocket"
		else ("%d%% of the way to %s"):format(math.floor(pct * 100), where))
	if not built then self:hover(nums, "Rocket not built", "Showing your last rocket") end
	if ready then
		local t = tag(f, "READY", R.GREEN, UDim2.fromOffset(176, 62))
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromOffset(205, 62)
		self:hover(t, "Ready", ("Your rocket reaches %s · launch it!"):format(where))
	elseif dv then
		local gap = tag(f, "−" .. T.n(need - dv), CYAN, UDim2.fromOffset(176, 62))
		gap.AnchorPoint = Vector2.new(0.5, 0.5)
		gap.Position = UDim2.fromOffset(205, 62)
		gap.TextColor3 = H("06223A")
		self:hover(gap, ("%s Δv to go"):format(T.n(need - dv)), "Upgrade parts to reach " .. where)
	end
	local s = self:suggestion()
	if s and not ready then
		-- icon 44 + gap 12 + button 188 = 244 wide, centred: starts at (414 - 244) / 2 = 85
		local sg = new("Frame", { Name = "Suggest", Position = UDim2.fromOffset(85, 122), Size = UDim2.fromOffset(44, 38), BackgroundColor3 = H("1D2350"), ZIndex = 10 }, f)
		build.Position = UDim2.fromOffset(141, 122)
		corner(sg, UDim.new(0, 10))
		stroke(sg, 2, R.GREEN, 0.2)
		local pi = R.icon(sg, s.slot)
		pi.AnchorPoint, pi.Position, pi.Size, pi.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), 11
		text(sg, "▲", 14, R.GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -6), Size = UDim2.fromOffset(16, 16), ZIndex = 12 })
		self:hover(sg, ("Try %s"):format(T.part(s.slot, s.tier)), ("Biggest Δv gain for your rocket · +%s"):format(T.n(s.gain)))
	end
end

function SM:renderRecent(body)
	local f = new("Frame", { Name = "Recent", Position = UDim2.fromOffset(16, 552), Size = UDim2.fromOffset(848, 76), BackgroundTransparency = 1, ZIndex = 7 }, body)
	local head = text(f, "RECENT", 17, nil, { Position = UDim2.fromOffset(4, 26), Size = UDim2.fromOffset(84, 22), ZIndex = 9, TextXAlignment = Enum.TextXAlignment.Left })
	-- 12-14 (producer): short screens (height < 520, phones in landscape, same test as the compact card) list the last 5
	-- flights, PC keeps 10; the tiles keep their size and text size (the panel UIScale already shrinks them on phones)
	local gui = self.panel and self.panel.Parent
	local keep = if gui and gui:IsA("GuiBase2d") and gui.AbsoluteSize.Y < 520 then 5 else 10
	self:hover(head, "Recent flights", ("Last %d flights, newest first"):format(keep))
	local log = self.log.log or {}
	if #log > keep then log = table.move(log, 1, keep, 1, {}) end
	if #log == 0 then
		text(f, "No flights recorded yet", 15, MUTED, { Position = UDim2.fromOffset(100, 28), Size = UDim2.fromOffset(300, 20), ZIndex = 9, TextXAlignment = Enum.TextXAlignment.Left })
		return
	end
	text(f, "newest  →  older", 12, MUTED, { Position = UDim2.fromOffset(140, 0), Size = UDim2.fromOffset(200, 14), ZIndex = 9, TextXAlignment = Enum.TextXAlignment.Left })
	new("Frame", { Position = UDim2.fromOffset(100, 15), Size = UDim2.fromOffset(736, 1), BackgroundColor3 = MUTED, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 8 }, f)
	for i, e in log do
		local x = 100 + (i - 1) * 74
		local t = new("Frame", { Name = "Flight" .. i, Position = UDim2.fromOffset(x, 20), Size = UDim2.fromOffset(68, 56), BackgroundColor3 = H("141A40"),
			BackgroundTransparency = 0.1 + (i - 1) * 0.06, ZIndex = 8 }, f)
		corner(t, UDim.new(0, 10))
		stroke(t, 2, if e.crashed then RED elseif i == 1 then CYAN else H("2A3370"), (i - 1) * 0.06)
		local fade = (i - 1) * 0.05
		if e.crashed then
			local b = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 20), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = RED,
				BackgroundTransparency = fade, ZIndex = 9 }, t)
			corner(b, UDim.new(1, 0))
			text(b, "!", 18, nil, { Size = UDim2.fromScale(1, 1), ZIndex = 10, TextXAlignment = Enum.TextXAlignment.Center })
			self:hover(t, ("#%d · Crash"):format(e.n), ("Robots repaired it · %s base coins"):format(T.n(e.coins or 0)))
		else
			local d, img = disc(t, e.dest or "moon", 28, "reached", 9)
			d.Position = UDim2.fromOffset(34, 20)
			img.ImageTransparency = fade
			text(t, ("×%d"):format(e.laps or 0), 13, R.GOLD, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 2), Size = UDim2.fromOffset(28, 16), ZIndex = 11,
				TextXAlignment = Enum.TextXAlignment.Right })
			self:hover(t, ("#%d · %s · %d lap%s"):format(e.n, if e.dest then pretty(e.dest) else "Orbit", e.laps or 0, if e.laps == 1 then "" else "s"),
				("%s coins%s"):format(T.n(e.coins or 0), if i == 1 then " · newest flight" else ""))
		end
		text(t, T.n(e.coins or 0), 13, nil, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(64, 16), ZIndex = 10,
			TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = fade })
		if i == 1 then
			local nw = tag(t, "NEW", CYAN, UDim2.fromOffset(-8, -4))
			nw.Size = UDim2.fromOffset(38, 18)
			nw.TextSize = 12
			nw.TextColor3 = H("06223A")
			nw.ZIndex = 12
		end
	end
end

return SM
