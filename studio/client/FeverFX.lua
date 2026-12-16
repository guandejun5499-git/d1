--[[
	FeverFX · 轨道狂热的屏幕 + 世界演出（客户端，FirstFlight 使用；对标 Web Demo startFever / updateFever / feverGatePerfect / endFever）
	  start(rocketPos, body)：进入狂热——粉 / 青 / 金三连闪屏，「ORBIT FEVER!」彩虹大标题旋转砸入，
	      火箭处三层彩虹冲击环 + 约 260 颗彩虹火花 + 强震 + 视野猛拉
	  持续：每 0.25 s 一拍（和 SoundBank.fever 的鼓点同步，重拍 / 军鼓 / 轻拍）——
	      屏幕彩虹边框粗细和四周内发光随拍跳、颜色循环；中心放射彩虹速度线；画面色调循环、每拍提亮（ColorCorrection）；
	      当前星球外三层彩虹光晕随拍放大；火箭外一圈彩虹光盘；HUD「FEVER ×2」徽章随拍缩放
	  perfect(gatePos, gateR, opts)：狂热中每次 PERFECT（12-08 加强，用户经总控确认）——
	      opts = { chain = 这次之后的连击数, coins = 这道门的金币, flight = FlightShow 对象, gate = 门模型 }
	      ① 卡帧 + 慢动作 + 冲刺追平 + 残影（flight:feverHit，只改画面，不改判定和飞行时长）
	      ② 视野猛收再弹开 + 短促震屏（震源 = 角色自己）
	      ③ 门碎成彩虹碎片向外飞散后重新聚合，门心炸一朵大星芒，两层冲击环 + 火花（有上限）
	      ④ 屏幕中央「COMBO N」弹跳大字，连击越高越大；下面「+金币」旁带小「×2」倍率角标；
	         一串金币从大字下方散开、沿屏幕右侧绕过大字和顶部横幅飞进右上金币计数器（12-08 用户：不挡字）
	      ⑥ 重低音冲击；第 3 / 6 / 9… 次额外升级音 + 节拍鼓点过门（「嗖」在冲刺开始时由 FlightShow 放）
	      连击 3 / 5 / 8 起，屏幕边框、内发光、徽章、大字分档变色：金 → 彩虹 → 白热（F.tierColor(chain) 给信息栏用）
	  顶部徽章「ORBIT FEVER」（12-08 用户：只表示正在狂热，不写倍率）：排在星鲲横幅（Notice 大横幅）下面、航线信息条上面，
	      每帧跟着横幅走；狂热时在 FirstFlightHUD 上设属性 FeverBadgeH（徽章高 + 间距），Notice 把信息条往下让这么多。
	      手机（触屏无键盘）火花、碎片、金币、残影减半；减弱动态时不卡帧、不慢放、不拉视野
	  stop(show)：退出——「狂热结束」提示，边框变灰淡出，色调 / 光晕 / 速度线 0.7 s 淡出
	  减弱动态（ReducedMotion）：不闪屏、不放速度线、不拉视野，边框不跳
]]

local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local sh = game.ReplicatedStorage:WaitForChild("OrbitShared")
local FX = require(sh.ShowFX)
local O = require(sh.Orbits)
local Style = require(sh.UIStyle)
local Sound = require(sh.SoundBank)
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local V = Vector3.new
local F = {}
F.__index = F

local STEP = 0.25 -- 和 SoundBank.fever 的节拍一致
local INK = Color3.fromRGB(13, 16, 41)
local RAIN = {
	Color3.fromRGB(255, 94, 122), Color3.fromRGB(255, 204, 51), Color3.fromRGB(59, 216, 92),
	Color3.fromRGB(47, 211, 200), Color3.fromRGB(62, 160, 255), Color3.fromRGB(164, 107, 255),
}
local SOFT = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png" -- 白色径向柔光（引擎自带）
local STAR = "rbxasset://textures/glow.png" -- 星芒
local HEAVY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
local BOLD = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

local function clamp01(x) return math.clamp(x, 0, 1) end
-- 手机（触屏、没键盘）：特效数量减半
local function lite() return UIS.TouchEnabled and not UIS.KeyboardEnabled end
F.SPARKS, F.SHARDS, F.COINS = 120, 18, 8 -- 每次 PERFECT 的上限（手机减半）
F.BADGE_W, F.BADGE_H, F.BADGE_GAP = 230, 42, 8 -- 顶部「ORBIT FEVER」徽章
F.MULT = 2 -- 狂热金币倍率（只用来显示「×2」角标）
-- 连击分档：3 起金、5 起彩虹、8 起白热
local GOLD = Color3.fromRGB(255, 204, 51)
local WHITEHOT = Color3.fromRGB(255, 250, 238)
local function tierOf(chain)
	chain = chain or 0
	if chain >= 8 then return 3 elseif chain >= 5 then return 2 end
	return 1
end
function F.tierColor(chain)
	local k = tierOf(chain)
	if k == 3 then return WHITEHOT end
	if k == 2 then return Color3.fromHSV((os.clock() * 0.45) % 1, 0.6, 1) end
	return GOLD
end
local function rainbow(off, sat)
	local kp = {}
	for i = 0, 6 do kp[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6 + off) % 1, sat or 0.68, 1)) end
	return ColorSequence.new(kp)
end
local function seq(list)
	local kp = {}
	for i, c in ipairs(list) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (#list - 1), c) end
	return ColorSequence.new(kp)
end
local GOLD_SEQ = seq({ Color3.fromRGB(255, 176, 30), Color3.fromRGB(255, 240, 180), Color3.fromRGB(255, 204, 51), Color3.fromRGB(255, 248, 214), Color3.fromRGB(255, 176, 30) })
local WHITE_SEQ = seq({ Color3.new(1, 1, 1), Color3.fromRGB(255, 226, 196), Color3.new(1, 1, 1), Color3.fromRGB(206, 232, 255), Color3.new(1, 1, 1) })
local function tierSeq(tier, hue, sat)
	if tier == 1 then return GOLD_SEQ elseif tier == 3 then return WHITE_SEQ end
	return rainbow(hue or 0, sat)
end
local function fmt(n)
	local s = tostring(math.floor(n + 0.5))
	while true do
		local r, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		s = r
		if k == 0 then return s end
	end
end
local function me()
	local lp = Players.LocalPlayer
	local ch = lp and lp.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return r and r.Position or workspace.CurrentCamera.CFrame.Position
end
local function frame(parent, props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	for k, v in pairs(props or {}) do f[k] = v end
	f.Parent = parent
	return f
end
local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.FontFace = HEAVY
	t.TextColor3 = Color3.new(1, 1, 1)
	for k, v in pairs(props or {}) do t[k] = v end
	t.Parent = parent
	return t
end
local function screen(name, order, pg)
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.DisplayOrder = order
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.Enabled = false
	g.Parent = pg
	return g
end
local function faceCam(pos)
	return CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(-math.pi / 2, 0, 0)
end
-- 关键帧插值：keys = { { t, v1, v2, ... }, ... }
local function keyed(keys, t)
	if t <= keys[1][1] then return table.unpack(keys[1], 2) end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b[1] then
			local u = (t - a[1]) / (b[1] - a[1])
			u = u * u * (3 - 2 * u)
			local out = {}
			for k = 2, #a do out[k - 1] = a[k] + (b[k] - a[k]) * u end
			return table.unpack(out)
		end
	end
	return table.unpack(keys[#keys], 2)
end
-- 标题砸入（Web ftIn）：{ t, 缩放, 旋转, 不透明 }
local TITLE_KEYS = { { 0, 3, -14, 0 }, { 0.27, 0.88, 4, 1 }, { 0.44, 1.1, -2, 1 }, { 0.61, 1, 0, 1 }, { 1.45, 1, 0, 1 }, { 1.75, 1.15, 0, 0 } }

function F.new(pg)
	local self = setmetatable({ on = false, fade = 0, beat = 0, count = 0, chain = 0, tier = 1, pg = pg }, F)
	-- 底层（在 HUD 下面）：边框、内发光、速度线
	local under = screen("FeverUnder", -1, pg)
	local rimHost = frame(under, { Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1) })
	local rim = Instance.new("UIStroke")
	rim.Thickness = 8
	rim.Parent = rimHost
	local rimGrad = Instance.new("UIGradient")
	rimGrad.Parent = rim
	self.vig = {}
	for i, spec in ipairs({ { UDim2.fromScale(1, 0.24), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.24), UDim2.fromScale(0, 0.76), -90 },
		{ UDim2.fromScale(0.2, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.2, 1), UDim2.fromScale(0.8, 0), 180 } }) do
		local v = frame(under, { Size = spec[1], Position = spec[2], BackgroundTransparency = 0, BackgroundColor3 = RAIN[1] })
		local g = Instance.new("UIGradient")
		g.Rotation = spec[3]
		g.Parent = v
		self.vig[i] = g
	end
	local warp = frame(under, { Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
	self.lines = {}
	for i = 1, 30 do
		local l = frame(warp, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BackgroundColor3 = RAIN[i % 6 + 1] })
		self.lines[i] = { f = l, a = (i / 30) * math.pi * 2 + math.random() * 0.15, ph = math.random(), sp = 1.3 + math.random() * 0.9 }
	end
	-- 顶层（在 HUD 上面）：闪屏、标题、飘字、徽章、结束提示
	local over = screen("FeverOver", 20, pg)
	local flash = frame(over, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local title = text(over, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.82, 0.15), Text = "ORBIT FEVER!", TextTransparency = 1 })
	Instance.new("UISizeConstraint", title).MaxSize = Vector2.new(900, 150)
	local tStroke = Instance.new("UIStroke")
	tStroke.Color, tStroke.Thickness = INK, 5
	tStroke.Parent = title
	-- UIGradient 和 UIStroke 放在同一个 TextLabel 上文字会消失：描边层在后（深色字 + 描边），彩虹渐变层在前
	local face = text(title, { Size = UDim2.fromScale(1, 1), Text = "ORBIT FEVER!", TextTransparency = 1, ZIndex = 2 })
	local tGrad = Instance.new("UIGradient")
	tGrad.Parent = face
	title.TextColor3 = INK
	local tScale = Instance.new("UIScale")
	tScale.Parent = title
	local sub = text(title, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1.02), Size = UDim2.fromScale(0.62, 0.34), Text = "EVERY PERFECT PAYS x2", FontFace = BOLD, TextTransparency = 1 })
	local sStroke = Instance.new("UIStroke")
	sStroke.Color, sStroke.Thickness = INK, 3
	sStroke.Parent = sub
	-- 徽章：彩虹胶囊「FEVER ×2」，随拍缩放
	local badge = frame(over, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(F.BADGE_W, F.BADGE_H), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), Visible = false })
	Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)
	local bStroke = Instance.new("UIStroke")
	bStroke.Color, bStroke.Thickness, bStroke.ApplyStrokeMode = INK, 3, Enum.ApplyStrokeMode.Border
	bStroke.Parent = badge
	local bGrad = Instance.new("UIGradient")
	bGrad.Parent = badge
	local bScale = Instance.new("UIScale")
	bScale.Parent = badge
	local bText = text(badge, { Size = UDim2.new(1, -24, 1, -10), Position = UDim2.fromOffset(12, 5), Text = "ORBIT FEVER" })
	local btStroke = Instance.new("UIStroke")
	btStroke.Color, btStroke.Thickness = INK, 2.5
	btStroke.Parent = bText
	local ended = text(over, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.5, 0.075), Text = "FEVER OVER", TextColor3 = Color3.fromRGB(207, 213, 238), TextTransparency = 1 })
	local eStroke = Instance.new("UIStroke")
	eStroke.Color, eStroke.Thickness = INK, 3
	eStroke.Parent = ended
	local eSub = text(ended, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1.05), Size = UDim2.fromScale(1.1, 0.45), FontFace = BOLD, TextColor3 = Color3.fromRGB(170, 178, 214), TextTransparency = 1 })
	local esStroke = Instance.new("UIStroke")
	esStroke.Color, esStroke.Thickness = INK, 2
	esStroke.Parent = eSub
	self.ui = { under = under, over = over, rim = rim, rimGrad = rimGrad, flash = flash, title = title, face = face, tStroke = tStroke, tGrad = tGrad, tScale = tScale,
		sub = sub, sStroke = sStroke, badge = badge, bGrad = bGrad, bScale = bScale, ended = ended, eStroke = eStroke, eSub = eSub, esStroke = esStroke, warp = warp }
	-- 画面色调（只在狂热时开）
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "FeverTint"
	cc.Enabled = false
	cc.Parent = Lighting
	self.cc = cc
	self.conn = Run.RenderStepped:Connect(function(dt) self:update(dt) end)
	return self
end

-- 徽章排在星鲲横幅（Notice 的 NoticeBanner）下面；没有横幅时贴顶（和信息条同一个起点 N.TOP = 10）。
-- 坐标都换算到 FeverOver 自己的原点（不管两个 ScreenGui 是否忽略顶栏）。
function F:placeBadge()
	local over = self.ui.over
	local hud = self.pg:FindFirstChild("FirstFlightHUD")
	local origin = over.AbsolutePosition
	local top
	if hud then
		local banner = hud:FindFirstChild("NoticeBanner", true)
		local hudTop = (hud:IsA("ScreenGui") and hud.AbsolutePosition or Vector2.zero) - origin
		top = hudTop.Y + 10
		if banner and banner.Visible then
			local bottom = banner.AbsolutePosition.Y + banner.AbsoluteSize.Y - origin.Y
			if bottom + F.BADGE_GAP > top then top = bottom + F.BADGE_GAP end
		end
	else
		top = GuiService:GetGuiInset().Y + 10
	end
	self.ui.badge.Position = UDim2.new(0.5, 0, 0, top)
end
-- 告诉 Notice 信息条要往下让多少（徽章高 + 间距；不在狂热时 0）
function F:reserve(on)
	local hud = self.pg:FindFirstChild("FirstFlightHUD")
	if hud then hud:SetAttribute("FeverBadgeH", on and (F.BADGE_H + F.BADGE_GAP) or 0) end
end

function F:flashScreen(color, alpha, delay)
	if Style.reduced() then return end
	task.delay(delay or 0, function()
		local f = self.ui.flash
		f.BackgroundColor3 = color
		local t0 = os.clock()
		self.flashT = t0
		while self.flashT == t0 do
			local u = (os.clock() - t0) / 0.32
			if u >= 1 then f.BackgroundTransparency = 1 break end
			f.BackgroundTransparency = 1 - alpha * (1 - u) ^ 2
			task.wait()
		end
	end)
end

-- 世界层：星球三层光晕 + 火箭光盘（朝镜头的空心圆盘）
function F:world(body)
	self:clearWorld()
	local folder = Instance.new("Folder")
	folder.Name = "_FeverFX"
	folder.Archivable = false
	folder.Parent = workspace
	local function anchor(name)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(0.2, 0.2, 0.2)
		p.Parent = folder
		return p
	end
	-- 柔光：放在物体中心、按深度遮挡的 BillboardGui，星球 / 火箭自己挡住中间，只在轮廓外透出一圈光
	local function glow(a, images)
		local bb = Instance.new("BillboardGui")
		bb.Adornee = a
		bb.LightInfluence = 0
		bb.AlwaysOnTop = false
		bb.MaxDistance = 100000
		bb.Parent = a
		local out = {}
		for i, img in ipairs(images) do
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1
			im.Image = img
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			im.Position = UDim2.fromScale(0.5, 0.5)
			im.Size = UDim2.fromScale(1, 1)
			im.ImageTransparency = 1
			im.Parent = bb
			out[i] = im
		end
		return bb, out
	end
	local b = O.bodies[body or "moon"]
	self.body = b
	self.halo = anchor("FeverHalo")
	self.halo.CFrame = CFrame.new(b.c)
	self.haloBB, self.haloImgs = glow(self.halo, { SOFT, SOFT, SOFT, SOFT })
	self.aura = anchor("FeverAuraGlow")
	self.auraBB, self.auraImgs = glow(self.aura, { SOFT, SOFT, STAR })
	self.folder = folder
end

function F:clearWorld()
	if self.folder then self.folder:Destroy() end
	self.folder, self.halo, self.aura = nil, nil, nil
end

function F:start(rocketPos, body, chain)
	local cam = workspace.CurrentCamera
	self.on, self.fade, self.t0, self.step, self.beat, self.count = true, 0, os.clock(), -1, 1, 0
	self.chain = chain or 3 -- 进狂热的那次 = 连续第 3 个 PERFECT
	self.tier = tierOf(self.chain)
	Sound.level(1)
	Sound.feverFill()
	self.rocketPos = rocketPos
	self.ui.under.Enabled, self.ui.over.Enabled = true, true
	self.ui.ended.TextTransparency, self.ui.eStroke.Transparency = 1, 1
	self.ui.eSub.TextTransparency, self.ui.esStroke.Transparency = 1, 1
	self.ui.badge.Visible = true
	self:reserve(true)
	self:placeBadge()
	self.titleT = 0
	self.cc.Enabled = true
	self:world(body)
	-- 三连闪
	self:flashScreen(Color3.fromRGB(255, 154, 245), 0.8, 0)
	self:flashScreen(Color3.fromRGB(154, 216, 255), 0.55, 0.12)
	self:flashScreen(Color3.fromRGB(255, 230, 128), 0.4, 0.24)
	-- 火箭处爆点：三层彩虹冲击环（朝镜头）+ 约 260 颗彩虹火花
	for i = 0, 2 do
		FX.ring(faceCam(rocketPos), 3, 14 + i * 8, Color3.fromHSV(i / 3, 0.65, 1), 0.8 + i * 0.25, { width = 1.4, t0 = 0.05 })
	end
	for i, c in ipairs(RAIN) do FX.sparks(rocketPos, 44, 3.2, { Color3.new(1, 1, 1), c }) end
	FX.flash(rocketPos, Color3.fromRGB(255, 154, 245), 80, 10, 0.9)
	FX.shake(me(), 1.1, 0.5)
	if not Style.reduced() then cam.FieldOfView += 16 end
end

-- ③ 门炸开：门环藏起来，碎成彩虹碎片向外飞散，0.55 s 后门环淡入复原（同一道门下一圈还要用）
function F:shatter(gate, pos, r, lt)
	local cf, R, tube
	if gate and gate.Parent then
		local sc = gate:GetScale()
		cf = gate:GetPivot()
		R = (gate:GetAttribute("Radius") or r) * sc
		tube = R * 0.13
		local token = os.clock()
		gate:SetAttribute("FeverShatter", token)
		local parts, adorns = {}, {}
		for _, d in ipairs(gate:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "GateCore" then
				table.insert(parts, d)
				d.LocalTransparencyModifier = 1
			elseif d:IsA("HandleAdornment") and (d.Name == "Edge" or d.Name == "Glow" or d.Name == "GlowOuter") then
				table.insert(adorns, d)
				d.Visible = false
			end
		end
		task.delay(0.55, function()
			local t0 = os.clock()
			while gate:GetAttribute("FeverShatter") == token do
				local u = (os.clock() - t0) / 0.25
				for _, p in ipairs(parts) do p.LocalTransparencyModifier = 1 - clamp01(u) end
				if u >= 1 then break end
				task.wait()
			end
			for _, a in ipairs(adorns) do a.Visible = true end
		end)
	else
		cf = CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position)
		R = r * 1.6
		tube = R * 0.13
	end
	local folder = workspace:FindFirstChild("_FeverShards")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "_FeverShards"
		folder.Archivable = false
		folder.Parent = workspace
	end
	local n = lt and math.floor(F.SHARDS / 2) or F.SHARDS
	local rng = Random.new()
	local shards = {}
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local radial = (cf - cf.Position) * V(math.cos(a), math.sin(a), 0)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromHSV((i / n + os.clock() * 0.3) % 1, 0.6, 1)
		local arc = R * math.pi * 2 / n
		p.Size = V(tube * rng:NextNumber(0.8, 1.3), tube * rng:NextNumber(0.6, 1), arc * rng:NextNumber(0.5, 0.9))
		local at = cf.Position + radial * R
		p.CFrame = CFrame.lookAt(at, at + radial:Cross(cf.LookVector)) -- 沿门环切向
		p.Parent = folder
		local v = radial * R * rng:NextNumber(2.2, 3.4) - cf.LookVector * R * rng:NextNumber(-0.6, 1.2) + V(0, R * 0.3, 0)
		local spin = CFrame.Angles(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
		shards[i] = { p = p, v = v, spin = spin, s0 = p.Size }
	end
	task.spawn(function()
		local t0, last = os.clock(), os.clock()
		while true do
			local now = os.clock()
			local dt, u = now - last, (now - t0) / 0.85
			last = now
			if u >= 1 then break end
			for _, s in ipairs(shards) do
				s.v *= math.exp(-2.2 * dt)
				s.p.CFrame = (s.p.CFrame + s.v * dt) * s.spin:Lerp(CFrame.identity, 1 - dt)
				s.p.Transparency = clamp01((u - 0.35) / 0.65)
				s.p.Size = s.s0 * (1 - 0.5 * u)
			end
			task.wait()
		end
		for _, s in ipairs(shards) do s.p:Destroy() end
	end)
end

-- ③ 门心大星芒：柔光 + 四道交叉光线（BillboardGui，引擎 glow.png 在界面里发灰，不用）
function F:starBurst(pos, r, tier)
	local folder = workspace:FindFirstChild("_FeverShards")
	if not folder then return end
	local a = Instance.new("Part")
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency = true, false, false, false, 1
	a.Size = V(0.2, 0.2, 0.2)
	a.CFrame = CFrame.new(pos)
	a.Parent = folder
	local bb = Instance.new("BillboardGui")
	bb.Adornee, bb.LightInfluence, bb.AlwaysOnTop, bb.MaxDistance = a, 0, true, 100000
	local D = r * 1.6 * 4.5
	bb.Size = UDim2.fromScale(D, D)
	bb.Parent = a
	local col = tier == 1 and Color3.fromRGB(255, 226, 120) or tier == 3 and WHITEHOT or Color3.fromHSV((os.clock() * 0.45) % 1, 0.5, 1)
	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency, glow.Image, glow.ImageColor3 = 1, SOFT, col
	glow.AnchorPoint, glow.Position, glow.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.7, 0.7)
	glow.Parent = bb
	local rays = frame(bb, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	local list = {}
	for i, spec in ipairs({ { 0, 1, 0.035 }, { 90, 1, 0.035 }, { 45, 0.6, 0.025 }, { 135, 0.6, 0.025 } }) do
		local ray = frame(rays, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(spec[2], spec[3]),
			Rotation = spec[1], BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1) })
		Instance.new("UICorner", ray).CornerRadius = UDim.new(1, 0)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = ray
		list[i] = ray
	end
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local u = (os.clock() - t0) / 0.55
			if u >= 1 then break end
			local s = u < 0.18 and (0.2 + 0.9 * (u / 0.18)) or (1.1 + 0.25 * (u - 0.18) / 0.82)
			rays.Size = UDim2.fromScale(s, s)
			rays.Rotation = 25 * u
			glow.Size = UDim2.fromScale(0.7 * s, 0.7 * s)
			local fade = clamp01((u - 0.3) / 0.7)
			glow.ImageTransparency = fade
			for _, ray in ipairs(list) do ray.BackgroundTransparency = fade end
			task.wait()
		end
		a:Destroy()
	end)
end

-- ④ 屏幕中央「COMBO N」（12-08 用户：不用「×」，免得和倍率混）：弹跳出现，连击越高越大（上限 1.64 倍），按档位着色
local BIG_KEYS = { { 0, 0.2, -10, 0 }, { 0.12, 1.35, 5, 1 }, { 0.24, 0.92, -2, 1 }, { 0.34, 1, 0, 1 }, { 0.95, 1, 0, 1 }, { 1.2, 1.1, 0, 0 } }
function F:bigText(chain)
	if self.big then self.big:Destroy() end
	local tier = tierOf(chain)
	local k = 1 + 0.08 * math.min(math.max(chain - 3, 0), 8)
	local label = ("COMBO %d"):format(chain)
	local back = text(self.ui.over, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.42, 0.12),
		Text = label, TextColor3 = INK, ZIndex = 5 })
	Instance.new("UISizeConstraint", back).MaxSize = Vector2.new(620, 110)
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness = tier == 3 and Color3.fromRGB(255, 170, 90) or INK, tier == 3 and 7 or 5
	st.Parent = back
	local face = text(back, { Size = UDim2.fromScale(1, 1), Text = label, ZIndex = 6 })
	local g = Instance.new("UIGradient")
	g.Color = tierSeq(tier, os.clock() * 0.45 % 1, 0.75)
	g.Rotation = 90
	g.Parent = face
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = back
	self.big = back
	task.spawn(function()
		local t0 = os.clock()
		while back.Parent do
			local u = os.clock() - t0
			if u >= 1.2 then break end
			local s, rot, a = keyed(BIG_KEYS, u)
			sc.Scale = s * k
			back.Rotation = rot
			back.TextTransparency, st.Transparency, face.TextTransparency = 1 - a, 1 - a, 1 - a
			if tier ~= 1 then g.Offset = Vector2.new(0, math.sin(u * 6) * 0.25) end
			task.wait()
		end
		back:Destroy()
	end)
end

-- ④ 「+金币 ×2」：大字下方一行（金币数 + 小倍率角标）；金币从这行下方散开，沿屏幕右侧绕过大字、金币数和顶部横幅，
-- 再飞进右上金币计数器（12-08 用户：不挡字）
function F:coinFly(coins, lt)
	local over = self.ui.over
	local size = over.AbsoluteSize
	local row = frame(over, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(0, 48),
		AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5 })
	local list = Instance.new("UIListLayout")
	list.FillDirection, list.VerticalAlignment, list.Padding = Enum.FillDirection.Horizontal, Enum.VerticalAlignment.Center, UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local plus = text(row, { Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 42,
		Text = "+" .. fmt(coins), TextColor3 = GOLD, LayoutOrder = 1, ZIndex = 5 })
	local ps = Instance.new("UIStroke")
	ps.Color, ps.Thickness = INK, 3
	ps.Parent = plus
	local pill = frame(row, { Size = UDim2.fromOffset(46, 28), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(255, 122, 245), LayoutOrder = 2, ZIndex = 5 })
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	local pst = Instance.new("UIStroke")
	pst.Color, pst.Thickness, pst.ApplyStrokeMode = INK, 2.5, Enum.ApplyStrokeMode.Border
	pst.Parent = pill
	local pt = text(pill, { Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3), Text = "×" .. F.MULT, ZIndex = 6 })
	local origin = over.AbsolutePosition
	local to = size * Vector2.new(0.9, 0.06)
	local hud = self.pg:FindFirstChild("FirstFlightHUD")
	local counter = hud and hud:FindFirstChild("Coins")
	if counter then to = counter.AbsolutePosition + counter.AbsoluteSize * Vector2.new(0.3, 0.5) - origin end
	local icon = Style.R and Style.R.ICONS and Style.R.ICONS.coin
	local n = lt and math.floor(F.COINS / 2) or F.COINS
	for i = 1, n do
		local c = Instance.new("ImageLabel")
		c.BackgroundTransparency = 1
		c.Image = icon or SOFT
		c.ImageColor3 = icon and Color3.new(1, 1, 1) or GOLD
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Size = UDim2.fromOffset(30, 30)
		c.ZIndex = 4 -- 在大字和金币数下层
		c.Visible = false
		c.Parent = over
		-- 起点：金币数下方一排；先往下 / 两侧散开，再贴着屏幕右侧往上飞（路径始终在大字和金币数的下方或右侧）
		local p0 = size * Vector2.new(0.5 + (i - (n + 1) / 2) / n * 0.22, 0.56)
		local p1 = p0 + Vector2.new((i - (n + 1) / 2) * 18, size.Y * (0.07 + 0.03 * math.random()))
		local p2 = Vector2.new(size.X * (0.95 + 0.02 * math.random()), size.Y * (0.5 + 0.06 * math.random()))
		task.delay(0.2 + 0.04 * i, function()
			c.Visible = true
			local t0 = os.clock()
			while c.Parent do
				local u = (os.clock() - t0) / 0.75
				if u >= 1 then break end
				local e = u * u * (3 - 2 * u)
				local a = 1 - e
				local q = a * a * a * p0 + 3 * a * a * e * p1 + 3 * a * e * e * p2 + e * e * e * to
				c.Position = UDim2.fromOffset(q.X, q.Y)
				local s = 30 - 10 * e
				c.Size = UDim2.fromOffset(s, s)
				c.Rotation = 360 * e
				task.wait()
			end
			c:Destroy()
			if i == n then
				-- 到达：计数器处一闪
				local glow = Instance.new("ImageLabel")
				glow.BackgroundTransparency, glow.Image, glow.ImageColor3 = 1, SOFT, GOLD
				glow.AnchorPoint, glow.Position, glow.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(to.X, to.Y), 4
				glow.Parent = over
				local g0 = os.clock()
				while glow.Parent do
					local u = (os.clock() - g0) / 0.35
					if u >= 1 then break end
					glow.Size = UDim2.fromOffset(60 + 120 * u, 60 + 120 * u)
					glow.ImageTransparency = u
					task.wait()
				end
				glow:Destroy()
			end
		end)
	end
	task.spawn(function()
		local t0 = os.clock()
		while row.Parent do
			local u = (os.clock() - t0) / 1.1
			if u >= 1 then break end
			row.Position = UDim2.fromScale(0.5, 0.47 - 0.015 * u)
			local a = clamp01((u - 0.7) / 0.3)
			plus.TextTransparency, ps.Transparency = a, a
			pill.BackgroundTransparency, pst.Transparency, pt.TextTransparency = a, a, a
			task.wait()
		end
		row:Destroy()
	end)
end

function F:perfect(gatePos, gateR, opts)
	if not self.on then return end
	opts = opts or {}
	self.count += 1
	local chain = opts.chain or ((self.chain or 3) + 1)
	self.chain = chain
	local before = self.tier or 1
	self.tier = tierOf(chain)
	self.beat = 1
	local reduced, lt = Style.reduced(), lite()
	local r = gateR or 12
	local up = math.min(math.max(chain - 3, 0), 6)
	-- ① 卡帧 / 慢动作 / 冲刺（FlightShow 只改显示时间；没给 flight 就只放「嗖」）
	if opts.flight and opts.flight.feverHit then
		opts.flight:feverHit(chain, { reduced = reduced, lite = lt })
	else
		Sound.play("whoosh")
	end
	-- ② 视野猛收再弹开（FlightCamera 每帧往目标视野回拉）+ 震屏
	local cam = workspace.CurrentCamera
	if not reduced then
		cam.FieldOfView -= 10 + 1.5 * up
		task.delay(0.09, function() cam.FieldOfView += 20 + 2 * up end)
	end
	FX.shake(me(), 0.8 + 0.1 * up, 0.28)
	-- ③ 门炸开 + 大星芒 + 冲击环 + 火花（有上限）
	self:shatter(opts.gate, gatePos, r, lt)
	self:starBurst(gatePos, r, self.tier)
	local c1 = self.tier == 1 and GOLD or self.tier == 3 and WHITEHOT or Color3.fromRGB(255, 122, 245)
	FX.ring(faceCam(gatePos), r, r * 2.2, c1, 0.7, { width = 1.6, t0 = 0.03 })
	FX.ring(faceCam(gatePos), r * 0.8, r * 3, Color3.fromRGB(124, 240, 255), 1, { width = 1.1, t0 = 0.1 })
	local per = math.floor((lt and F.SPARKS / 2 or F.SPARKS) / #RAIN)
	for _, c in ipairs(RAIN) do FX.sparks(gatePos, per, 3, { Color3.new(1, 1, 1), c }) end
	self:flashScreen(c1, self.tier > before and 0.6 or 0.38, 0)
	-- ④ 大字 + 金币
	self:bigText(chain)
	if opts.coins and opts.coins > 0 then self:coinFly(opts.coins, lt) end
	-- ⑥ 声音：重低音冲击；每到第 3 / 6 / 9… 次升级音 + 鼓点过门
	Sound.play("feverBoom")
	if chain % 3 == 0 then
		Sound.level(chain // 3)
		Sound.feverFill()
	end
end

-- final = true：狂热是在最后一道门后结束的（后面没有门了），提示里不写「重新进入」
function F:stop(show, final)
	if not self.on then return end
	self.on = false
	self.fade = show and 0.7 or 0.01
	self.fade0 = self.fade
	self.titleT = nil
	self.ui.title.TextTransparency, self.ui.tStroke.Transparency, self.ui.face.TextTransparency = 1, 1, 1
	self.ui.sub.TextTransparency, self.ui.sStroke.Transparency = 1, 1
	self.ui.badge.Visible = false
	self:reserve(false)
	if show then
		local e = self.ui
		-- 12-08 用户（总控转）：和中央「COMBO N」统一，写本次狂热的最高连击（不是狂热中 PERFECT 的次数）
		e.eSub.Text = final and ("BEST COMBO %d  ·  ALL ORBITS DONE"):format(self.chain or 0)
			-- C stage: self.need = plan.feverNeed (FirstFlight sets it before start; 2 with the 4-piece Uranus set)
			or ("BEST COMBO %d  ·  %d PERFECTS IN A ROW TO GO AGAIN"):format(self.chain or 0, self.need or 3)
		task.spawn(function()
			local t0 = os.clock()
			while true do
				local u = (os.clock() - t0) / 1.6
				if u >= 1 or self.on then break end
				local a = u < 0.12 and 1 - u / 0.12 or clamp01((u - 0.7) / 0.3)
				e.ended.TextTransparency, e.eStroke.Transparency, e.eSub.TextTransparency, e.esStroke.Transparency = a, a, a, a
				task.wait()
			end
			if not self.on then e.ended.TextTransparency, e.eStroke.Transparency, e.eSub.TextTransparency, e.esStroke.Transparency = 1, 1, 1, 1 end
		end)
		FX.shake(me(), 0.35, 0.2)
	end
end

function F:update(dt)
	local ui = self.ui
	local k -- 0..1 整体强度（淡出时递减）
	if self.on then
		k = 1
	elseif self.fade > 0 then
		self.fade = math.max(0, self.fade - dt)
		k = self.fade / self.fade0
		if self.fade == 0 then
			ui.under.Enabled = false
			if not ui.ended.Visible or ui.ended.TextTransparency >= 1 then ui.over.Enabled = false end
			self.cc.Enabled = false
			self:clearWorld()
			return
		end
	else
		if ui.over.Enabled and ui.ended.TextTransparency >= 1 then ui.over.Enabled = false end
		return
	end
	local reduced = Style.reduced()
	local t = os.clock() - self.t0
	if self.on then
		local step = math.floor(t / STEP)
		if step > self.step then
			self.step = step
			local m = step % 4
			self.beat = math.max(self.beat, m == 0 and 1 or m == 2 and 0.6 or 0.3)
		end
	end
	self.beat = math.max(0, self.beat - dt * 4)
	local beat = reduced and 0 or self.beat
	local hue = (t * 0.45) % 1
	local tier = self.tier or 1
	local hot = tier == 1 and GOLD or tier == 3 and WHITEHOT or Color3.fromHSV(hue, 0.6, 1)
	local grey = Color3.fromRGB(150, 150, 165)
	local col = self.on and hot or grey:Lerp(hot, k)
	-- 边框 + 内发光（连击分档：金 → 彩虹 → 白热，白热更粗）
	ui.rim.Thickness = (7 + 13 * beat + (tier == 3 and 5 or 0)) * (0.4 + 0.6 * k)
	ui.rim.Transparency = 1 - k
	ui.rimGrad.Color = (self.on and tier ~= 2) and tierSeq(tier) or rainbow(hue, self.on and 0.7 or 0.7 * k)
	ui.rimGrad.Rotation = (t * 90) % 360
	for _, g in ipairs(self.vig) do
		g.Color = ColorSequence.new(col)
		local a = 1 - (0.3 + 0.28 * beat) * k
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, 1) })
	end
	-- 速度线
	local size = ui.warp.AbsoluteSize
	local R = size.Magnitude * 0.5
	for i, l in ipairs(self.lines) do
		if reduced then
			l.f.BackgroundTransparency = 1
		else
			local fr = (l.ph + t * l.sp) % 1
			local d = (0.18 + fr * 0.82) * R
			local len = (40 + 260 * fr) * (0.8 + 0.4 * beat)
			l.f.Position = UDim2.fromOffset(size.X / 2 + math.cos(l.a) * d, size.Y / 2 + math.sin(l.a) * d)
			l.f.Size = UDim2.fromOffset(len, 2 + 3 * fr)
			l.f.Rotation = math.deg(l.a)
			l.f.BackgroundColor3 = Color3.fromHSV((hue + i / 30) % 1, 0.45, 1)
			l.f.BackgroundTransparency = 1 - (0.08 + 0.5 * fr) * k
		end
	end
	-- 画面色调：彩虹色调循环，每拍提亮
	self.cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromHSV(hue, 0.55, 1), (0.16 + 0.1 * beat) * k)
	self.cc.Brightness = (0.03 + 0.09 * beat + (tier == 3 and 0.04 or 0)) * k
	self.cc.Saturation = 0.22 * k
	self.cc.Contrast = 0.06 * k
	-- 星球光晕 + 火箭光盘
	if self.halo and self.body then
		local d = self.body.r * 2 * (2.6 + 0.35 * beat) -- 光晕直径（星球直径的 2.6 倍起，随拍放大）
		self.haloBB.Size = UDim2.fromScale(d, d)
		for i, im in ipairs(self.haloImgs) do
			im.Size = UDim2.fromScale(1 - (i - 1) * 0.17, 1 - (i - 1) * 0.17)
			im.ImageColor3 = Color3.fromHSV((hue + i * 0.11) % 1, 0.7, 1)
			im.ImageTransparency = 1 - k
		end
	end
	if self.aura and self.rocketPos then
		self.aura.CFrame = CFrame.new(self.rocketPos)
		local d = 26 * (1 + 0.45 * beat)
		self.auraBB.Size = UDim2.fromScale(d, d)
		for i, im in ipairs(self.auraImgs) do
			im.ImageColor3 = Color3.fromHSV((hue + 0.5 + i * 0.15) % 1, i == 3 and 0.35 or 0.7, 1)
			im.Size = UDim2.fromScale(i == 2 and 0.6 or 1, i == 2 and 0.6 or 1)
			im.Rotation = i == 3 and (t * 40) % 360 or 0
			im.ImageTransparency = 1 - k * (i == 3 and (0.45 + 0.4 * beat) or 0.9)
		end
	end
	-- 徽章
	if ui.badge.Visible then
		self:placeBadge()
		ui.bScale.Scale = 1 + 0.12 * beat
		ui.bGrad.Color = tierSeq(tier, hue)
	end
	-- 标题砸入
	if self.titleT then
		self.titleT += dt
		local s, rot, a = keyed(TITLE_KEYS, self.titleT)
		ui.tScale.Scale = s
		ui.title.Rotation = rot
		ui.title.TextTransparency, ui.tStroke.Transparency, ui.face.TextTransparency = 1 - a, 1 - a, 1 - a
		ui.sub.TextTransparency, ui.sStroke.Transparency = 1 - a, 1 - a
		ui.tGrad.Color = rainbow((t * 1.6) % 1, 0.75)
		if self.titleT > 1.75 then self.titleT = nil end
	end
end

-- 每帧由 FirstFlight 喂火箭位置（光盘跟着火箭）
function F:track(rocketPos)
	self.rocketPos = rocketPos
end

function F:destroy()
	if self.conn then self.conn:Disconnect() end
	self:clearWorld()
	self.ui.under:Destroy()
	self.ui.over:Destroy()
	self.cc:Destroy()
end

return F
