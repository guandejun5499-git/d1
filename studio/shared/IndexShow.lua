--[[
	IndexShow · F9 图鉴进度节点领取（美术，12-03）→ ReplicatedStorage.OrbitShared.IndexShow
	纯 UI 表现，作用在逻辑会话 IndexView 传进来的控件上（节点、计数器、幸运显示都由调用方给），不改数据。
	  IndexShow.ready(node) → stop()     节点可领取：金色柔光 + 每 1.2 s 轻跳一下 + 光圈缓慢转；stop() 收掉
	  IndexShow.claim(opts)              阻塞跑完（约 1.5 s；100% 节点约 1.8 s）
	  IndexShow.prepare(opts) → S;  S:at(t) 逐帧摆好（编辑模式可检查）；S:finish() 清理
	opts（claim / prepare）：
	  node     进度条上的节点 GuiObject（UIStyle R.progress 的 ctl.nodes[i].frame 也行）
	  text     加成文字，默认 "+3%"
	  counter  HUD 金币计数器 GuiObject：金币加成徽章飞进去（可省）
	  luck     幸运显示 GuiObject：100% 节点再飞一枚三叶草「+0.1x」进去（只有 100% 节点才传）
	  luckText 默认 "+0.1x"
	  gui      飞行层放进哪里（默认 LocalPlayer.PlayerGui；编辑模式预览用 StarterGui）
	时间轴：
	  0.00–0.30 节点放大到 1.35 倍再弹回；一圈细金环向外扩散，6 颗小星点飞散
	  0.25      节点打上绿色对勾（留在节点上，表示已领）
	  0.30–0.95 徽章（金币图标 + "+3%"）从节点沿弧线飞进计数器
	  0.95–1.50 计数器轻跳 + 旁边飘出「COIN +3%」
	  （luck）0.50–1.15 三叶草徽章飞进幸运显示，1.15 起幸运显示轻跳 + 「LUCK +0.1x」；节点后面多一层慢转的彩虹光
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Shared = script.Parent
local Sound = require(Shared.SoundBank)
local Style = require(Shared.UIStyle)
local R = Style.R

local hex = Color3.fromHex
local V2 = Vector2.new
local GLOW = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"

local IS = {}
IS.LEN, IS.LEN_LUCK = 1.5, 1.8

local function ease(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function easeOut(u) u = math.clamp(u, 0, 1) return 1 - (1 - u) * (1 - u) end
local function easeIn(u) u = math.clamp(u, 0, 1) return u * u end
local function bez(a, b, c, u) local m = 1 - u return a * (m * m) + b * (2 * m * u) + c * (u * u) end
local function pop(u) -- 0 → 1.35 → 1
	if u <= 0 or u >= 1 then return 1 end
	if u < 0.4 then return 1 + 0.35 * easeOut(u / 0.4) end
	return 1.35 - 0.35 * ease((u - 0.4) / 0.6)
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function guiRoot(opts)
	if opts.gui then return opts.gui end
	local lp = Players.LocalPlayer
	if lp then return lp:WaitForChild("PlayerGui") end
	return game:GetService("StarterGui")
end

-- 控件中心（屏幕像素，IgnoreGuiInset 坐标）
local function center(o)
	local p = o.AbsolutePosition + o.AbsoluteSize / 2
	local sg = o:FindFirstAncestorOfClass("ScreenGui")
	if sg and not sg.IgnoreGuiInset then p += GuiService:GetGuiInset() end
	return p
end

local function uiScale(o, name)
	local s = o:FindFirstChild(name) or new("UIScale", { Name = name }, o)
	return s
end

---------------------------------------------------------------- 可领取状态
function IS.ready(node)
	local glow = new("ImageLabel", { Name = "_IndexReady", BackgroundTransparency = 1, Image = GLOW, ImageColor3 = R.GOLD,
		AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.2, 2.2), ZIndex = math.max(1, node.ZIndex - 1) }, node)
	local ring = new("Frame", { Name = "_IndexRing", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.35, 1.35), ZIndex = node.ZIndex }, node)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local st = new("UIStroke", { Color = R.GOLD, Thickness = 2.5 }, ring)
	local gr = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.85), NumberSequenceKeypoint.new(1, 0) }) }, st)
	local sc = uiScale(node, "_IndexReadyScale")
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local ph = (t % 1.2) / 1.2
		sc.Scale = 1 + 0.12 * (ph < 0.25 and math.sin(ph / 0.25 * math.pi) or 0)
		glow.ImageTransparency = 0.35 + 0.25 * (0.5 + 0.5 * math.cos(t * 2.6))
		gr.Rotation = (t * 120) % 360
	end)
	return function()
		conn:Disconnect()
		glow:Destroy()
		ring:Destroy()
		sc:Destroy()
	end
end

---------------------------------------------------------------- 领取
local function badge(parent, icon, text, color)
	local f = new("Frame", { Name = "Badge", BackgroundColor3 = R.PANEL, BackgroundTransparency = 0.05, AnchorPoint = V2(0.5, 0.5),
		Size = UDim2.fromOffset(118, 44), Visible = false, ZIndex = 20 }, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	new("UIStroke", { Color = color, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local img = R.icon(f, icon)
	img.AnchorPoint, img.Position, img.Size, img.ZIndex = V2(0, 0.5), UDim2.new(0, 4, 0.5, 0), UDim2.fromOffset(38, 38), 21
	local t = new("TextLabel", { Name = "Text", Text = text, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -50, 1, 0), TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 }, f)
	R.text(t, nil, color, 3)
	return f
end

local function floatText(parent, text, color)
	local t = new("TextLabel", { Name = "Float", Text = text, AnchorPoint = V2(0, 0.5), Size = UDim2.fromOffset(240, 32), Visible = false,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 20 }, parent)
	R.text(t, 28, color, 3)
	return t
end

function IS.prepare(opts)
	opts = opts or {}
	local S = setmetatable({ opts = opts, fired = {} }, { __index = IS })
	S.len = opts.luck and IS.LEN_LUCK or IS.LEN
	local node = opts.node
	S.sg = new("ScreenGui", { Name = "_IndexShowUI", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false, Archivable = false }, guiRoot(opts))
	S.nodeScale = uiScale(node, "_IndexPop")
	-- 扩散金环 + 星点（放在飞行层，跟着节点中心）
	S.ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Visible = false, ZIndex = 18 }, S.sg)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, S.ring)
	S.ringStroke = new("UIStroke", { Color = R.GOLD, Thickness = 3 }, S.ring)
	S.stars = {}
	local fx = new("Frame", { Name = "Stars", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 16 }, S.sg)
	for i = 1, 6 do
		local img = R.icon(fx, "star", 18)
		img.AnchorPoint, img.Visible, img.ZIndex = V2(0.5, 0.5), false, 19
		local a = (i - 1) / 6 * math.pi * 2 + 0.3
		S.stars[i] = { img = img, dir = V2(math.cos(a), math.sin(a)) }
	end
	-- 对勾（留在节点上）
	S.check = node:FindFirstChild("_IndexCheck")
	if not S.check then
		S.check = new("Frame", { Name = "_IndexCheck", BackgroundColor3 = hex("2FD36B"), AnchorPoint = V2(1, 1), Position = UDim2.fromScale(1.08, 1.08),
			Size = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = node.ZIndex + 5 }, node)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, S.check)
		new("UIStroke", { Color = R.OUT, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, S.check)
		new("UIAspectRatioConstraint", {}, S.check)
		local a = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.58),
			Size = UDim2.fromScale(0.34, 0.14), Rotation = 45, ZIndex = S.check.ZIndex + 1 }, S.check)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, a)
		local b = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.58, 0.48),
			Size = UDim2.fromScale(0.56, 0.14), Rotation = -50, ZIndex = S.check.ZIndex + 1 }, S.check)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	end
	S.checkScale = uiScale(S.check, "_Pop")
	-- 徽章
	S.coinBadge = badge(S.sg, "coin", opts.text or "+3%", R.GOLD)
	if opts.counter then
		S.counterScale = uiScale(opts.counter, "_IndexPop")
		S.coinFloat = floatText(S.sg, "COIN " .. (opts.text or "+3%"), R.GOLD)
	end
	if opts.luck then
		S.luckBadge = badge(S.sg, "clover", opts.luckText or "+0.1x", R.GREEN)
		S.luckScale = uiScale(opts.luck, "_IndexPop")
		S.luckFloat = floatText(S.sg, "LUCK " .. (opts.luckText or "+0.1x"), R.GREEN)
		S.rainbow = new("ImageLabel", { Name = "Rainbow", BackgroundTransparency = 1, Image = GLOW, AnchorPoint = V2(0.5, 0.5), Visible = false, ZIndex = 17 }, S.sg)
		S.rainbowGrad = new("UIGradient", { Color = R.RAINBOW }, S.rainbow)
	end
	return S
end

local function once(S, key, fn)
	if S.fired[key] then return end
	S.fired[key] = true
	if S.live then fn() end
end

local function fly(S, b, from, to, t, t0, dur)
	local f = (t - t0) / dur
	b.Visible = f >= 0 and f < 1
	if not b.Visible then return f end
	local mid = (from + to) / 2 + V2(0, -90)
	local p = bez(from, mid, to, easeIn(f) * 0.5 + ease(f) * 0.5)
	b.Position = UDim2.fromOffset(p.X, p.Y)
	local s = f < 0.15 and easeOut(f / 0.15) or 1 - 0.45 * math.max(0, f - 0.7) / 0.3
	b.Size = UDim2.fromOffset(118 * s, 44 * s)
	return f
end

local function bump(sc, t, t0)
	local d = t - t0
	sc.Scale = (d >= 0 and d < 0.22) and 1 + 0.1 * math.sin(d / 0.22 * math.pi) or 1
end

local function floatAt(lbl, anchorObj, t, t0)
	local f = (t - t0) / 0.55
	lbl.Visible = f >= 0 and f < 1
	if not lbl.Visible then return end
	local c = center(anchorObj)
	lbl.Position = UDim2.fromOffset(c.X + anchorObj.AbsoluteSize.X / 2 + 10, c.Y - 4 - 22 * easeOut(f))
	lbl.TextTransparency = f > 0.6 and (f - 0.6) / 0.4 or 0
	lbl.RStroke.Transparency = lbl.TextTransparency
end

function IS.at(S, t)
	local o = S.opts
	local nc = center(o.node)
	-- ① 节点弹跳 + 金环 + 星点
	S.nodeScale.Scale = pop(t / 0.3)
	local rf = t / 0.45
	S.ring.Visible = rf >= 0 and rf < 1
	if S.ring.Visible then
		local d = o.node.AbsoluteSize.X * (1 + 1.4 * easeOut(rf))
		S.ring.Position, S.ring.Size = UDim2.fromOffset(nc.X, nc.Y), UDim2.fromOffset(d, d)
		S.ringStroke.Transparency = rf
	end
	for _, s in ipairs(S.stars) do
		local f = t / 0.5
		s.img.Visible = f >= 0 and f < 1
		if s.img.Visible then
			local p = nc + s.dir * (o.node.AbsoluteSize.X * 0.6 + 46 * easeOut(f))
			s.img.Position = UDim2.fromOffset(p.X, p.Y)
			s.img.ImageTransparency = f > 0.5 and (f - 0.5) / 0.5 or 0
		end
	end
	if t >= 0 then once(S, "pop", function() Sound.play("claim") end) end
	-- ② 对勾
	S.check.Visible = t >= 0.25
	S.checkScale.Scale = pop((t - 0.25) / 0.25)
	-- ③ 金币加成徽章 → 计数器
	if o.counter then
		local f = fly(S, S.coinBadge, nc, center(o.counter), t, 0.3, 0.65)
		bump(S.counterScale, t, 0.95)
		floatAt(S.coinFloat, o.counter, t, 0.95)
		if f >= 1 then once(S, "coin", function() Sound.play("count") end) end
	else
		local f = (t - 0.3) / 0.6
		S.coinBadge.Visible = f >= 0 and f < 1
		if S.coinBadge.Visible then
			S.coinBadge.Position = UDim2.fromOffset(nc.X, nc.Y - 40 - 30 * easeOut(f))
			S.coinBadge.Size = UDim2.fromOffset(118, 44)
		end
	end
	-- ④ 100% 节点：三叶草 → 幸运显示 + 彩虹光
	if o.luck then
		local f = fly(S, S.luckBadge, nc, center(o.luck), t, 0.5, 0.65)
		bump(S.luckScale, t, 1.15)
		floatAt(S.luckFloat, o.luck, t, 1.15)
		if f >= 1 then once(S, "luck", function() Sound.play("unlock") end) end
		local rf2 = t / S.len
		S.rainbow.Visible = rf2 >= 0 and rf2 < 1
		if S.rainbow.Visible then
			local d = o.node.AbsoluteSize.X * 3.2
			S.rainbow.Position, S.rainbow.Size = UDim2.fromOffset(nc.X, nc.Y), UDim2.fromOffset(d, d)
			S.rainbow.ImageTransparency = 0.25 + 0.75 * math.max(easeIn(1 - math.min(rf2 / 0.15, 1)), ease((rf2 - 0.6) / 0.4))
			S.rainbowGrad.Rotation = t * 90
		end
	end
end

-- 对勾留在节点上（表示已领取），其余清掉
function IS.finish(S)
	S.nodeScale:Destroy()
	S.checkScale:Destroy()
	S.check.Visible = true
	if S.counterScale then S.counterScale:Destroy() end
	if S.luckScale then S.luckScale:Destroy() end
	S.sg:Destroy()
end

function IS.claim(opts)
	local S = IS.prepare(opts)
	S.live = true
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		S:at(math.min(t, S.len))
		if t >= S.len then break end
		RunService.RenderStepped:Wait()
	end
	S:finish()
end

return IS
