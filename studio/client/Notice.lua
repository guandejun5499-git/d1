--[[
	Notice · 屏幕顶部通知（StarterPlayerScripts.Notice，12-07 用户定方案）
	两档，都在屏幕顶部正中（金币计数下方，TOP 格）：
	  普通：夜空玻璃胶囊 + 青色描边，事件句左边带小图标；从上方滑下 0.2 s。
	    N:attach(label)：接管 FirstFlight 的状态栏 TextLabel（名字仍叫 Status，WorkshopView 照旧改它的 Text / Visible）。
	    N:tell(text, "event")：事件句；N:tell(text)：提示句。
	    12-08（用户）：通知都不常驻，胶囊在屏幕最上方（TOP = 10），每次出新句子显示几秒后自己收起——事件句 3.5 s、提示句 5 s；
	    事件句收起后不再退回上一句提示（只把文字悄悄换回去，不再弹出）。
	  重要：金边大横幅（圆形图标 + 大标题 + 小字 + 可选金色倒计时），带回弹落下 0.45 s、金光扫过、图标脉冲、背后星芒旋转；
	    停 hold 秒后滑上去（hold = nil 时一直留到 N:release(key)）。普通胶囊在横幅显示期间排到它下面。
	    N:big(key, title, sub, {icon, hold, timer, sound})：同一个 key 再调用只换文字和倒计时，不重播入场。
	用在：星鲲巡游（KunHud）、星球进入射程、新星系（Pages.announce）。支架升级、传说部件是普通通知（用户 12-07 定）。
	Notice.get(gui) 每个 ScreenGui 一个。
]]
local Tween = game:GetService("TweenService")
local SH = game.ReplicatedStorage:WaitForChild("OrbitShared")
local Style = require(SH.UIStyle)
local Sound = require(SH.SoundBank)
local R = Style.R

local N = {}
N.__index = N
N.TOP = 10 -- 12-08（用户）：再往上，紧贴 Roblox 顶栏下沿（右上金币计数在右边，不挡）
N.CAP_H, N.CAP_MAX, N.TEXT = 40, 640, 20
N.BIG_W, N.BIG_H = 460, 84
-- 12-13 (producer, HUD layout v0.3 A, art U-H1): short screens (HUD height < 520, phones in landscape) put the capsule and
-- the banner on the second row (y SHORT_TOP, under the coins and the STAR MAP card, clear of the tile column): capsule at
-- most SHORT_MAX wide, text SHORT_TEXT px, then 14 px, then two lines; the banner scaled to SHORT_BIG wide (360 × 66).
N.SHORT_TOP, N.SHORT_MAX, N.SHORT_TEXT, N.SHORT_CAP_H, N.SHORT_BIG = 72, 400, 15, 32, 360
function N:short() return self.gui.AbsoluteSize.Y < 520 end
function N:top() return if self:short() then N.SHORT_TOP else N.TOP end
N.EVENT_HOLD, N.HINT_HOLD = 3.5, 5 -- 12-08：胶囊显示几秒就收（事件句 / 提示句）
local NIGHT = Color3.fromHex("0B0E26")
local CYAN, CYAN_TEXT = Color3.fromHex("5BE7FF"), Color3.fromHex("8FEFFF")
local GOLD, GOLD_INK = R.GOLD, Color3.fromHex("412402")
local VIOLET, VIOLET_2 = Color3.fromHex("1B1650"), Color3.fromHex("3A2B8A")

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) new("UICorner", { CornerRadius = r or UDim.new(1, 0) }, o) end
local function stroke(o, color, thick)
	return new("UIStroke", { Color = color, Thickness = thick, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
-- 事件句的小图标（按文字判断）；常驻提示不带图标
local function iconFor(text)
	local t = string.upper(text)
	if string.find(t, "COIN", 1, true) or string.find(t, "BOUGHT", 1, true) or string.find(t, "SOLD", 1, true) then return "coin" end
	if string.find(t, "LEGENDARY", 1, true) then return "crown" end
	if string.find(t, "CATCHER", 1, true) then return "wrench" end
	if string.find(t, "LUCK", 1, true) then return "clover" end
	return "star"
end

local cache = {}
function N.get(gui)
	if cache[gui] then return cache[gui] end
	local self = setmetatable({ gui = gui, persist = "", serial = 0 }, N)
	cache[gui] = self
	gui.Destroying:Connect(function() cache[gui] = nil end)
	return self
end

------------------------------------------------------------------ 普通：胶囊
function N:attach(label)
	local cap = new("Frame", { Name = "StatusBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, N.TOP),
		Size = UDim2.fromOffset(200, N.CAP_H), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.18, Visible = false, ZIndex = 30 }, self.gui)
	round(cap)
	stroke(cap, CYAN, 2)
	local pop = new("UIScale", { Name = "Pop" }, cap)
	local img = R.icon(cap, "star", 24)
	img.Name = "Icon"
	img.AnchorPoint, img.Position, img.ZIndex = Vector2.new(0, 0.5), UDim2.new(0, 12, 0.5, 0), 32
	label.AnchorPoint, label.Position = Vector2.new(0, 0.5), UDim2.new(0, 16, 0.5, 0)
	label.TextScaled, label.TextWrapped = false, false
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 31
	R.text(label, N.TEXT)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, label)
	limit.MaxTextSize = N.TEXT
	label.Parent = cap
	self.cap, self.label, self.capIcon, self.pop = cap, label, img, pop
	label:GetPropertyChangedSignal("Text"):Connect(function() self:layout(true) end)
	label:GetPropertyChangedSignal("Visible"):Connect(function() self:layout(false) end)
	self.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:layout(false) end)
	-- 12-08 (art): the ORBIT FEVER badge sits between the Kun banner and this bar; FeverFX sets FeverBadgeH (badge + gap) on the HUD
	self.gui:GetAttributeChangedSignal("FeverBadgeH"):Connect(function() self:layout(false) end)
	self:layout(false)
end
-- 宽度跟文字走（最长 CAP_MAX / 屏宽 − 24，放不下再缩字号）；横幅在时排到横幅下面
function N:layout(changed)
	local cap, label = self.cap, self.label
	if not cap then return end
	local text = label.Text
	-- 12-08: a new sentence pops the capsule for a few seconds (see N:bump); a quiet swap back (event over) does not
	if changed and text ~= "" and not self.restoring then self:bump(if self.eventText == text then (self.eventHold or N.EVENT_HOLD) else N.HINT_HOLD) end
	cap.Visible = label.Visible and text ~= "" and not self.expired
	if text == "" or self.expired then return end
	local icon = if self.eventText == text then iconFor(text) else nil
	self.capIcon.Visible = icon ~= nil
	if icon then self.capIcon.Image = R.ICONS[icon] or "" end
	local left = if icon then 44 else 18
	local short = self:short()
	local maxW = math.min(if short then N.SHORT_MAX else N.CAP_MAX, self.gui.AbsoluteSize.X - 24)
	if maxW <= 0 then
		cap.Visible = false
		return
	end
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	local capH = N.CAP_H
	label.TextScaled, label.TextWrapped = false, false
	label.Size = UDim2.fromOffset(4000, N.CAP_H - 8)
	if short then
		-- 15 px, then 14 px, then two lines (no TextScaled: it would go under 14 px)
		local room = maxW - left - 18
		label.TextSize = N.SHORT_TEXT
		if limit then limit.MaxTextSize = N.SHORT_TEXT end
		if label.TextBounds.X > room then
			label.TextSize = N.SHORT_TEXT - 1
			if limit then limit.MaxTextSize = N.SHORT_TEXT - 1 end
		end
		local tw = label.TextBounds.X
		local two = tw > room
		capH = if two then N.SHORT_CAP_H + label.TextSize + 2 else N.SHORT_CAP_H
		local w = math.clamp(tw + left + 20, math.min(160, maxW), maxW)
		label.Position = UDim2.new(0, left, 0.5, 0)
		label.Size = UDim2.fromOffset(math.max(0, w - left - 18), capH - 8)
		label.TextWrapped = two
		cap.Size = UDim2.fromOffset(w, capH)
	else
		label.TextSize = N.TEXT
		if limit then limit.MaxTextSize = N.TEXT end
		local tw = label.TextBounds.X
		local w = math.clamp(tw + left + 20, math.min(160, maxW), maxW)
		label.Position = UDim2.new(0, left, 0.5, 0)
		label.Size = UDim2.fromOffset(math.max(0, w - left - 18), N.CAP_H - 10)
		label.TextScaled = tw > w - left - 18
		cap.Size = UDim2.fromOffset(w, N.CAP_H)
	end
	local y = self:top() + (if self.bigShown then self:bigHeight() + 10 else 0) + (self.gui:GetAttribute("FeverBadgeH") or 0)
	if changed and cap.Visible then
		cap.Position = UDim2.new(0.5, 0, 0, y - 14)
		self.pop.Scale = 0.92
		Tween:Create(cap, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, y) }):Play()
		Tween:Create(self.pop, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		Tween:Create(cap, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, y) }):Play()
	end
end
-- 12-08: show the capsule for hold seconds, then slide it up and hide it (a newer bump cancels the older one)
function N:bump(hold)
	self.showSerial = (self.showSerial or 0) + 1
	self.expired = false
	local token = self.showSerial
	task.delay(hold, function()
		if self.showSerial ~= token or not self.cap then return end
		self.expired = true
		local cap = self.cap
		local y = cap.Position.Y.Offset
		Tween:Create(cap, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, y - 16) }):Play()
		task.delay(0.21, function() if self.showSerial == token then cap.Visible = false end end)
	end)
end
-- kind = "event"：事件句；否则是提示句（记作 persist，事件句收起时文字悄悄换回它）
-- hold（可选，只对事件句）：显示秒数，默认 EVENT_HOLD（12-14 套装方案 5.2 第 4 条：「MARS SET PIECE!」1.5 s）
function N:tell(text, kind, hold)
	text = text or ""
	self.eventHold = if kind == "event" then hold else nil
	local wasEvent = self.eventText == text
	self.serial += 1
	if kind == "event" and text ~= "" then
		self.eventText = text
		local token = self.serial
		task.delay(hold or N.EVENT_HOLD, function()
			if self.serial == token and self.label and self.label.Text == text then
				self.eventText = nil
				-- 12-08: no longer pops the previous hint back up; the capsule is hidden by its own timer
				self.restoring = true
				self.label.Text = self.persist
				self.restoring = false
			end
		end)
	else
		self.eventText = nil
		self.persist = text
	end
	if self.label then
		if self.label.Text ~= text then
			self.label.Text = text
		elseif text ~= "" then
			-- 12-08: the same sentence told again pops it again for a few seconds
			self:layout(true)
		elseif wasEvent ~= (self.eventText == text) then
			self:layout(false)
		end
	end
end

------------------------------------------------------------------ 重要：金边横幅
function N:bigScale()
	return math.min(if self:short() then N.SHORT_BIG / N.BIG_W else 1, (self.gui.AbsoluteSize.X - 24) / N.BIG_W)
end
function N:bigHeight() return N.BIG_H * self:bigScale() end
function N:buildBig()
	local o = new("Frame", { Name = "NoticeBanner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -120), Size = UDim2.fromOffset(N.BIG_W, N.BIG_H),
		BackgroundColor3 = VIOLET, Visible = false, ZIndex = 40 }, self.gui)
	round(o, UDim.new(0, 16))
	stroke(o, GOLD, 3)
	local scale = new("UIScale", {}, o)
	-- 金光扫过：同尺寸同圆角的白层，渐变透明带从左扫到右
	local sweep = new("Frame", { Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, ZIndex = 41 }, o)
	round(sweep, UDim.new(0, 16))
	local grad = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, sweep)
	-- 图标：背后星芒旋转，圆底脉冲
	local rays = new("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = "rbxasset://textures/glow.png", ImageColor3 = GOLD, ImageTransparency = 0.25,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 45, 0.5, 0), Size = UDim2.fromOffset(120, 120), ZIndex = 41 }, o)
	local disc = new("Frame", { Name = "IconDisc", BackgroundColor3 = VIOLET_2, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 45, 0.5, 0),
		Size = UDim2.fromOffset(54, 54), ZIndex = 42 }, o)
	round(disc)
	stroke(disc, GOLD, 2)
	local pulse = new("UIScale", {}, disc)
	local img = R.icon(disc, "planet", 34)
	img.AnchorPoint, img.Position, img.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 43
	local title = new("TextLabel", { Name = "Title", Position = UDim2.fromOffset(84, 12), Size = UDim2.new(1, -100, 0, 34), TextScaled = true, TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 }, o)
	R.text(title, 24)
	new("UITextSizeConstraint", { MaxTextSize = 24 }, title)
	local sub = new("TextLabel", { Name = "Sub", Position = UDim2.fromOffset(84, 48), Size = UDim2.new(1, -100, 0, 22), TextScaled = true, TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 }, o)
	R.text(sub, 15, CYAN_TEXT, 2)
	new("UITextSizeConstraint", { MaxTextSize = 15 }, sub)
	local pill = new("Frame", { Name = "Timer", BackgroundColor3 = GOLD, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(80, 36), Visible = false, ZIndex = 43 }, o)
	round(pill)
	local clock = new("TextLabel", { Name = "Clock", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), TextScaled = true, TextColor3 = GOLD_INK,
		FontFace = R.font, ZIndex = 44 }, pill)
	new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, clock)
	self.banner = { frame = o, scale = scale, grad = grad, rays = rays, pulse = pulse, icon = img, title = title, sub = sub, pill = pill, clock = clock }
	Tween:Create(rays, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	Tween:Create(pulse, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.12 }):Play()
	return self.banner
end
-- opts: icon（R.ICONS 名，默认 planet）、hold（秒；nil = 等 release）、timer（倒计时文字；nil = 不显示）、sound（SoundBank.chord 名）
function N:big(key, title, sub, opts)
	opts = opts or {}
	local b = self.banner or self:buildBig()
	local o = b.frame
	b.title.Text = title or ""
	b.sub.Text = sub or ""
	b.sub.Visible = sub ~= nil and sub ~= ""
	b.title.Position = if b.sub.Visible then UDim2.fromOffset(84, 12) else UDim2.fromOffset(84, 25)
	b.pill.Visible = opts.timer ~= nil
	if opts.timer then b.clock.Text = opts.timer end
	local right = if opts.timer then 112 else 18
	b.title.Size, b.sub.Size = UDim2.new(1, -84 - right, 0, 34), UDim2.new(1, -84 - right, 0, 22)
	if opts.icon then b.icon.Image = R.ICONS[opts.icon] or b.icon.Image end
	self.bigSerial = (self.bigSerial or 0) + 1
	local token = self.bigSerial
	if opts.hold then
		task.delay(opts.hold, function() if self.bigSerial == token then self:release(key) end end)
	end
	if self.bigKey == key and self.bigShown then return end
	-- 入场：回弹落下、金光扫过（新 key 或横幅原本收着时）
	self.bigKey, self.bigShown = key, true
	self.bigEnter = (self.bigEnter or 0) + 1 -- the sweep is tied to this entry (per-frame updates of the same key don't cancel it)
	local enter = self.bigEnter
	b.scale.Scale = self:bigScale()
	o.Visible = true
	o.Position = UDim2.new(0.5, 0, 0, -120)
	Tween:Create(o, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, self:top()) }):Play()
	b.grad.Offset = Vector2.new(-1.2, 0)
	task.delay(0.3, function()
		if self.bigEnter == enter then Tween:Create(b.grad, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Offset = Vector2.new(1.2, 0) }):Play() end
	end)
	if opts.sound then Sound.chord(opts.sound) end
	self:layout(false)
end
-- 收起（key 不对就不收：别的横幅已经顶替了它）
function N:release(key)
	if not self.bigShown or (key and self.bigKey ~= key) then return end
	self.bigShown, self.bigKey = false, nil
	local o = self.banner.frame
	local token = self.bigSerial
	Tween:Create(o, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -120) }):Play()
	task.delay(0.32, function() if not self.bigShown and self.bigSerial == token then o.Visible = false end end)
	self:layout(false)
end
function N:isBig(key) return self.bigShown and (key == nil or self.bigKey == key) end

return N
