--[[
	SlingshotDemo · A 引力弹弓白模验收台（美术，12-13，分镜 A-T1 v0.2）→ ReplicatedStorage.OrbitShared.SlingshotDemo
	只做验收演示，不接真实飞行。最简单的形状和颜色：月球 = 灰球，弧线 = 一串白色小块，绿区 = 末端 5 块浅绿，门 = 一圈小块，火箭 = 白身红头。

	SD.build(parent, cf) → Model "_SlingshotReview"（cf = 台面中心，台面朝 +Z 看；默认 OrbitWorld、(-82.5, 0, 280.75)，夹在 _G4Review 和 _M6Review 之间）
	  台面 42 × 46.5，顶面 y = 0；后半是演示区（月球、弧线、门、火箭），前沿 3 个切换台（ProximityPrompt：1× / 2× / 小行星段），一块说明牌。
	  Persistent（StreamingEnabled 下不被流出）。再跑一次会先删旧的。
	SD.run(stand)（客户端，StarterPlayerScripts.SlingshotReview 调用）
	  玩家站上台面时：底部出时机条（矮屏 340 × 40，PC 440 × 52），白指针按 3.7 s 一轮从左往右走，门在 3.0 s（条上 81%）。
	  鼠标左键 / 触屏 / Space 按住（站上台时 Space 被吞掉，不会跳）：走过的弧线亮青、火箭内收 14%、3 根引力光、月球光晕；在绿区松手判定：
	    |差| ≤ 0.15 s PERFECT（门变金、爆点、WARP）；≤ 0.4 s GOOD（青色环、−10%）；其余或不按 MISS（弧线变灰）。
	  WARP 时长按 v0.2 公式：clamp(缩短后段长 × 0.65, 0.45, 1.2)，甩出 0.15 s 固定，其余 43% 冲刺 3×、57% 减速。
	    1× 月→火：段长 2.34 s → 1.20 s；2× 月→火：0.66 s → 0.45 s；小行星段：不缩短，只放迷你 WARP 0.3 s（无镜头、无星线）。
	  WARP 用本地镜头（Scriptable）+ 本地星线 / 火星（workspace._WarpFX，只在本客户端），结束复原镜头。
]]
local SD = {}
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local PPS = game:GetService("ProximityPromptService")
local CAS = game:GetService("ContextActionService")

local V, CF = Vector3.new, CFrame.new
local hex = Color3.fromHex
local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
local WHITE, CYAN, LIME, GOLD, GREY, VIO = hex("FFFFFF"), hex("5CE1FF"), hex("C6FF5C"), hex("FFD34A"), hex("8C92AA"), hex("9F8CFF")

SD.DECK = V(42, 1, 46.5)
SD.ORIGIN = CF(-82.5, 0, 280.75)
SD.N = 26                       -- 弧线小块数
SD.R = 8.5                      -- 弧线半径
SD.A0, SD.A1 = 160, 330         -- 弧线角度（分镜 SVG 角，y 向下；屏幕右 = 世界 −X）
SD.CYCLE, SD.GATE = 3.7, 3.0
SD.PERFECT, SD.GOOD = 0.15, 0.4
SD.MODES = {
	{ key = "x1", label = "1× 月→火", seg = 2.34 },
	{ key = "x2", label = "2× 月→火", seg = 0.66 },
	{ key = "belt", label = "小行星段", seg = nil },
}

local function part(parent, name, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, mat or SMOOTH
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = parent
	return p
end

-- 弧线上一点（世界坐标）和切线。a = 分镜角（度）；屏幕右 = −X、上 = +Y
function SD.arcPoint(moon, a, r)
	local ra = math.rad(a)
	local pos = moon + V(-math.cos(ra), -math.sin(ra), 0) * r
	local tan = V(math.sin(ra), -math.cos(ra), 0)   -- d/da（a 增大方向）
	return pos, tan.Unit
end

local function buildRocket(parent)
	local m = Instance.new("Model")
	m.Name = "Rocket"
	local body = part(m, "Body", V(1.1, 1.1, 3), CF(), WHITE, SMOOTH)
	part(m, "Nose", V(1.1, 1.1, 1.1), CF(0, 0, -1.7), hex("E8453C"), SMOOTH, { Shape = Enum.PartType.Ball })
	part(m, "FinL", V(0.15, 1, 0.9), CF(-0.6, -0.2, 1.1), hex("2F6BFF"))
	part(m, "FinR", V(0.15, 1, 0.9), CF(0.6, -0.2, 1.1), hex("2F6BFF"))
	part(m, "Flame", V(0.7, 0.7, 1.4), CF(0, 0, 2.2), hex("FFB33D"), NEON)
	m.PrimaryPart = body
	m.WorldPivot = CF()
	local a = Instance.new("Attachment")
	a.Name = "Pull"
	a.Parent = body
	m.Parent = parent
	return m
end

function SD.build(parent, cf)
	parent = parent or workspace:FindFirstChild("OrbitWorld") or workspace
	cf = cf or SD.ORIGIN
	local old = parent:FindFirstChild("_SlingshotReview")
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = "_SlingshotReview"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	m:SetAttribute("Mode", "x1")
	-- 台面（能走上去）
	part(m, "Deck", SD.DECK, cf * CF(0, -0.5, 0), hex("2A2F55"), SMOOTH, { CanCollide = true, CanQuery = true, CanTouch = true })
	part(m, "DeckEdge", V(SD.DECK.X, 0.12, 0.6), cf * CF(0, 0.06, -SD.DECK.Z / 2 + 0.3), CYAN, NEON)
	-- 演示区：月球在台面后部 1/4、离地 11
	local moonPos = (cf * CF(0, 11, 12)).Position
	local moon = part(m, "Moon", V(7, 7, 7), CF(moonPos), hex("C9CCD8"), SMOOTH, { Shape = Enum.PartType.Ball })
	part(m, "Halo", V(10, 10, 10), CF(moonPos), CYAN, NEON, { Shape = Enum.PartType.Ball, Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Name, light.Color, light.Range, light.Brightness = "Glow", CYAN, 16, 0
	light.Parent = moon
	part(m, "MoonPost", V(0.8, 7.5, 0.8), CF(moonPos - V(0, 7.25, 0)), hex("3A3F66"))
	-- 弧线小块 + 绿区 + 门
	local dashes = Instance.new("Folder")
	dashes.Name = "Arc"
	dashes.Parent = m
	for i = 0, SD.N - 1 do
		local a = SD.A0 + (SD.A1 - SD.A0) * (i + 0.5) / SD.N
		local p, t = SD.arcPoint(moonPos, a, SD.R)
		part(dashes, ("D%02d"):format(i), V(0.28, 0.28, 0.7), CFrame.lookAt(p, p + t), WHITE, NEON, { Transparency = 0.35 })
	end
	local zone = Instance.new("Folder")
	zone.Name = "Zone"
	zone.Parent = m
	for i = 0, 4 do
		local a = SD.A1 - 22 + 22 * (i + 0.5) / 5
		local p, t = SD.arcPoint(moonPos, a, SD.R)
		part(zone, "Z" .. i, V(0.75, 0.75, 1.2), CFrame.lookAt(p, p + t), LIME, NEON, { Transparency = 0.55 })
	end
	local gp, gt = SD.arcPoint(moonPos, SD.A1, SD.R)
	local gcf = CFrame.lookAt(gp, gp + gt) * CFrame.Angles(0, math.rad(55), 0)   -- 门环转 55°，从台前看是椭圆而不是一条线
	local gate = Instance.new("Folder")
	gate.Name = "Gate"
	gate.Parent = m
	for i = 0, 15 do
		local a = math.tau * i / 16
		local q = gcf * V(math.cos(a) * 2.2, math.sin(a) * 2.8, 0)
		part(gate, "G" .. i, V(0.45, 0.45, 0.45), CF(q), CYAN, NEON)
	end
	-- 火箭（起点）
	local rk = buildRocket(m)
	local p0, t0 = SD.arcPoint(moonPos, SD.A0, SD.R)
	rk:PivotTo(CFrame.lookAt(p0, p0 + t0))
	-- 引力光：月球 3 个锚点 → 火箭
	for i = 1, 3 do
		local a0 = Instance.new("Attachment")
		a0.Name = "PullA" .. i
		a0.Parent = moon
		local b = Instance.new("Beam")
		b.Name = "Pull" .. i
		b.Attachment0, b.Attachment1 = a0, rk.Body.Pull
		b.Color = ColorSequence.new(i == 2 and CYAN or VIO)
		b.LightEmission, b.Width0, b.Width1, b.FaceCamera = 1, 0.35, 0.12, true
		b.Transparency = NumberSequence.new(0.15)
		b.CurveSize0 = (i - 2) * 1.2
		b.Enabled = false
		b.Parent = moon
	end
	-- 切换台（前沿）
	for i, md in SD.MODES do
		local x = (i - 2) * 9
		local pad = part(m, "Mode_" .. md.key, V(6, 1.2, 4), cf * CF(x, 0.6, -SD.DECK.Z / 2 + 5), i == 1 and CYAN or hex("3A4080"), NEON,
			{ CanQuery = true, Transparency = 0.2 })
		local pr = Instance.new("ProximityPrompt")
		pr.Name, pr.ActionText, pr.ObjectText = "Switch", "切换", md.label
		pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0, 9, false
		pr:SetAttribute("Mode", md.key)
		pr.Parent = pad
		local bb = Instance.new("BillboardGui")
		bb.Size, bb.StudsOffset, bb.AlwaysOnTop = UDim2.fromOffset(150, 34), V(0, 2.2, 0), false
		local tl = Instance.new("TextLabel")
		tl.Size, tl.BackgroundTransparency, tl.TextScaled = UDim2.fromScale(1, 1), 1, true
		tl.Font, tl.TextColor3, tl.TextStrokeTransparency = Enum.Font.GothamBlack, WHITE, 0
		tl.Text = md.label
		tl.Parent = bb
		bb.Parent = pad
	end
	-- 说明牌（左前）
	local sign = part(m, "Sign", V(10, 5, 0.4), cf * CF(15, 3, -SD.DECK.Z / 2 + 14), hex("141A3A"), SMOOTH)
	local sg = Instance.new("SurfaceGui")
	sg.Face, sg.CanvasSize, sg.LightInfluence = Enum.NormalId.Front, Vector2.new(500, 250), 0
	local tl = Instance.new("TextLabel")
	tl.Size, tl.BackgroundTransparency, tl.TextScaled, tl.TextWrapped = UDim2.fromScale(1, 1), 1, true, true
	tl.Font, tl.TextColor3 = Enum.Font.GothamBold, WHITE
	tl.Text = "A · 引力弹弓 白模（12-13）\n站上台：按住 鼠标左键 / 屏幕 / Space\n白指针走到绿区时松手\n前面 3 个台切换：1× / 2× / 小行星段"
	tl.Parent = sg
	sg.Parent = sign
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

-- ---------------------------------------------------------------- 客户端演示
local function tween(o, t, props)
	game:GetService("TweenService"):Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function makeHud()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild("SlingshotReviewHUD")
	if old then old:Destroy() end
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.DisplayOrder, g.Enabled = "SlingshotReviewHUD", false, 5, false
	local bar = Instance.new("Frame")
	bar.Name, bar.AnchorPoint, bar.Position = "Bar", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12)
	bar.BackgroundColor3, bar.BorderSizePixel, bar.ClipsDescendants = hex("0B0E26"), 0, false
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local st = Instance.new("UIStroke", bar)
	st.Color, st.Thickness, st.ApplyStrokeMode = hex("16162A"), 3.5, Enum.ApplyStrokeMode.Border
	local function zoneFrame(name, x0, x1, color, tr)
		local f = Instance.new("Frame")
		f.Name, f.Position, f.Size = name, UDim2.fromScale(x0, 0), UDim2.fromScale(x1 - x0, 1)
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = color, tr, 0
		f.Parent = bar
		return f
	end
	local g0, g1 = (SD.GATE - SD.GOOD) / SD.CYCLE, (SD.GATE + SD.GOOD) / SD.CYCLE
	local p0, p1 = (SD.GATE - SD.PERFECT) / SD.CYCLE, (SD.GATE + SD.PERFECT) / SD.CYCLE
	local fill = zoneFrame("Fill", 0, 0.001, CYAN, 0.15)
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	zoneFrame("Good", g0, g1, LIME, 0.55)
	zoneFrame("Perfect", p0, p1, hex("22E39A"), 0.05)
	local ptr = Instance.new("Frame")
	ptr.Name, ptr.AnchorPoint, ptr.Size = "Pointer", Vector2.new(0.5, 0.5), UDim2.new(0, 7, 1, 10)
	ptr.BackgroundColor3, ptr.BorderSizePixel, ptr.ZIndex = WHITE, 0, 3
	Instance.new("UICorner", ptr).CornerRadius = UDim.new(1, 0)
	ptr.Parent = bar
	local lab = Instance.new("TextLabel")
	lab.Name, lab.BackgroundTransparency, lab.Position, lab.Size = "Label", 1, UDim2.fromScale(0.08, 0.15), UDim2.fromScale(0.5, 0.7)
	lab.Font, lab.TextScaled, lab.TextColor3, lab.TextStrokeTransparency, lab.ZIndex = Enum.Font.GothamBlack, true, WHITE, 0, 4
	lab.Text = "HOLD"
	lab.Parent = bar
	bar.Parent = g
	local big = Instance.new("TextLabel")
	big.Name, big.AnchorPoint, big.Position, big.Size = "Result", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(420, 70)
	big.BackgroundTransparency, big.Font, big.TextScaled, big.TextStrokeTransparency, big.Text = 1, Enum.Font.GothamBlack, true, 0, ""
	big.Parent = g
	local sub = big:Clone()
	sub.Name, sub.Position, sub.Size = "Sub", UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(300, 30)
	sub.Parent = g
	local info = big:Clone()
	info.Name, info.AnchorPoint, info.Position, info.Size, info.TextColor3 = "Info", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -70), UDim2.fromOffset(360, 22), hex("C9CFF2")
	info.Parent = g
	local flash = Instance.new("Frame")
	flash.Name, flash.Size, flash.BackgroundColor3, flash.BackgroundTransparency, flash.BorderSizePixel, flash.ZIndex = "Flash", UDim2.fromScale(1, 1), WHITE, 1, 0, 10
	flash.Parent = g
	g.Parent = pg
	local function fit()
		local short = g.AbsoluteSize.Y < 520
		bar.Size = short and UDim2.fromOffset(340, 40) or UDim2.fromOffset(440, 52)
		sub.Position = UDim2.new(0.5, 0, 0.3, short and 40 or 48)
	end
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return { gui = g, bar = bar, fill = fill, ptr = ptr, lab = lab, big = big, sub = sub, info = info, flash = flash }
end

function SD.warpTime(seg)
	if not seg then return 0.3 end
	return math.clamp(seg * 0.65, 0.45, 1.2)
end

function SD.run(stand)
	local lp = Players.LocalPlayer
	local cam = workspace.CurrentCamera
	local hud = makeHud()
	local moon = stand:WaitForChild("Moon")
	local halo, glow = stand:WaitForChild("Halo"), moon:WaitForChild("Glow")
	local rk = stand:WaitForChild("Rocket")
	local flame = rk:WaitForChild("Flame")
	local dashes = stand:WaitForChild("Arc"):GetChildren()
	table.sort(dashes, function(a, b) return a.Name < b.Name end)
	local zone, gate = stand:WaitForChild("Zone"):GetChildren(), stand:WaitForChild("Gate"):GetChildren()
	local beams = { moon:WaitForChild("Pull1"), moon:WaitForChild("Pull2"), moon:WaitForChild("Pull3") }
	local deck = stand:WaitForChild("Deck")
	local moonPos = moon.Position
	local mode = stand:GetAttribute("Mode") or "x1"
	local t, held, pull, result, busy, warping = 0, false, 0, nil, false, false
	local exitPos, exitTan = SD.arcPoint(moonPos, SD.A1, SD.R)

	local function modeInfo()
		for _, md in SD.MODES do
			if md.key == mode then
				if md.seg then
					return ("%s · 缩短后段长 %.2f s → WARP %.2f s"):format(md.label, md.seg, SD.warpTime(md.seg))
				end
				return md.label .. " · 不缩短 → 迷你 WARP 0.30 s"
			end
		end
		return ""
	end
	local function paintPads()
		for _, md in SD.MODES do
			local pad = stand:FindFirstChild("Mode_" .. md.key)
			if pad then pad.Color = md.key == mode and CYAN or hex("3A4080") end
		end
		hud.info.Text = modeInfo()
	end
	PPS.PromptTriggered:Connect(function(pr)
		if pr:IsDescendantOf(stand) and pr:GetAttribute("Mode") then
			mode = pr:GetAttribute("Mode")
			paintPads()
		end
	end)
	paintPads()

	local function reset()
		t, held, pull, result, busy = 0, false, 0, nil, false
		for _, d in dashes do d.Color, d.Transparency, d.Size = WHITE, 0.35, V(0.28, 0.28, 0.7) end
		for _, z in zone do z.Transparency = 0.55 end
		for _, g in gate do g.Color = CYAN end
		for _, b in beams do b.Enabled = false end
		hud.big.Text, hud.sub.Text, hud.lab.Text, hud.lab.TextColor3 = "", "", "HOLD", WHITE
		flame.Size = V(0.7, 0.7, 1.4)
	end
	local function say(text, color, sub, subColor)
		hud.big.Text, hud.big.TextColor3 = text, color
		hud.sub.Text, hud.sub.TextColor3 = sub or "", subColor or color
	end
	local function burst(pos, color, size, life)
		local s = part(workspace, "_SlingBurst", V(1, 1, 1), CF(pos), color, NEON, { Shape = Enum.PartType.Ball, Transparency = 0.2 })
		tween(s, life, { Size = V(size, size, size), Transparency = 1 })
		task.delay(life + 0.05, function() s:Destroy() end)
	end
	local function setFlame(k)
		flame.Size = V(0.7, 0.7, 1.4 * k)
		flame.CFrame = rk.Body.CFrame * CF(0, 0, 1.5 + 0.7 * k)
	end

	-- WARP：本地镜头 + 本地星线 / 火星
	local function warp(T)
		warping = true
		local saveType, saveFov = cam.CameraType, cam.FieldOfView
		cam.CameraType = Enum.CameraType.Scriptable
		local fx = Instance.new("Folder")
		fx.Name = "_WarpFX"
		fx.Parent = workspace
		local fwd = exitTan
		local up = V(0, 1, 0)
		local right = fwd:Cross(up).Unit
		up = right:Cross(fwd).Unit
		local camPos = exitPos - fwd * 12 + up * 3
		local rng = Random.new(7)
		local streaks = {}
		for i = 1, 70 do
			local a, r = rng:NextNumber(0, math.tau), rng:NextNumber(5, 26)
			local d = rng:NextNumber(10, 240)
			local col = ({ WHITE, hex("BFEFFF"), CYAN, VIO })[rng:NextInteger(1, 4)]
			local s = part(fx, "S", V(0.12, 0.12, 1), CF(), col, NEON)
			streaks[i] = { p = s, off = right * math.cos(a) * r + up * math.sin(a) * r, d = d }
		end
		local cruise = (T - 0.15) * 0.43
		local decel = T - 0.15 - cruise
		local travel = 70 * T * 2
		part(fx, "Mars", V(26, 26, 26), CF(camPos + fwd * (travel + 70)), hex("E0582E"), SMOOTH, { Shape = Enum.PartType.Ball })
		hud.flash.BackgroundTransparency = 0.6
		tween(hud.flash, 0.15, { BackgroundTransparency = 1 })
		burst(rk.Body.Position, hex("FFF4B8"), 9, 0.3)
		local el = 0
		while el < T do
			local dt = RunService.RenderStepped:Wait()
			el += dt
			local s
			if el < 0.15 then
				s = 1 + 2 * el / 0.15
			elseif el < 0.15 + cruise then
				s = 3
			else
				s = 3 - 2 * math.clamp((el - 0.15 - cruise) / decel, 0, 1)
			end
			local fovK = if el < 0.15 then el / 0.15 elseif el < 0.15 + cruise then 1 else 1 - math.clamp((el - 0.15 - cruise) / decel, 0, 1)
			cam.FieldOfView = 70 + 22 * fovK
			camPos += fwd * 70 * s * dt
			cam.CFrame = CFrame.lookAt(camPos, camPos + fwd, up)
			rk:PivotTo(CFrame.lookAt(camPos + fwd * 10 - up * 2.5, camPos + fwd * 20 - up * 2.5))
			setFlame(1 + (s - 1))
			for _, st in streaks do
				local rel = st.d - (el * 70 * 2)
				while rel < 2 do rel += 240 end
				local len = 1 + 9 * (s - 1) / 2
				local c = camPos + fwd * rel + st.off
				st.p.Size = V(0.12, 0.12, len)
				st.p.CFrame = CFrame.lookAt(c, c + fwd)
			end
		end
		fx:Destroy()
		cam.FieldOfView = saveFov
		cam.CameraType = saveType
		warping = false
	end
	local function miniWarp()
		hud.flash.BackgroundTransparency = 0.75
		tween(hud.flash, 0.1, { BackgroundTransparency = 1 })
		burst(rk.Body.Position, hex("FFF4B8"), 7, 0.3)
		local el = 0
		while el < 0.3 do
			el += RunService.RenderStepped:Wait()
			setFlame(1 + 1.5 * math.sin(math.pi * el / 0.3))
		end
	end

	local function judge(dt)
		local a = math.abs(dt)
		return if a <= SD.PERFECT then "PERFECT" elseif a <= SD.GOOD then "GOOD" else "MISS"
	end
	local function finish(res)
		if result then return end
		result, held, busy = res, false, true
		for _, b in beams do b.Enabled = false end
		task.spawn(function()
			local md
			for _, m in SD.MODES do if m.key == mode then md = m end end
			if res == "PERFECT" then
				for _, g in gate do g.Color = GOLD end
				hud.lab.Text, hud.lab.TextColor3 = "PERFECT!", GOLD
				say("PERFECT!", GOLD, md.seg and "WARP  −35%" or "MINI WARP", md.seg and GOLD or CYAN)
				task.wait(0.25)
				if md.seg then warp(SD.warpTime(md.seg)) else miniWarp() end
				task.wait(0.6)
			elseif res == "GOOD" then
				for _, g in gate do g.Color = hex("9CFFE6") end
				hud.lab.Text = "GOOD"
				say("GOOD", hex("9CFFE6"), md.seg and "−10%" or "", hex("9CFFE6"))
				burst(rk.Body.Position, CYAN, 6, 0.35)
				task.wait(1.4)
			else
				hud.lab.Text, hud.lab.TextColor3 = "MISS", GREY
				say("MISS", GREY, "", GREY)
				for _, d in dashes do tween(d, 0.5, { Color = GREY, Transparency = 0.8 }) end
				for _, z in zone do tween(z, 0.5, { Transparency = 0.9 }) end
				task.wait(1.4)
			end
			reset()
		end)
	end

	-- 验收调试：客户端把台子的属性 Demo 设成 "PERFECT:x2" / "GOOD" / "MISS:belt" 之类，直接看某档反馈（只影响本客户端）
	stand:GetAttributeChangedSignal("Demo"):Connect(function()
		local v = stand:GetAttribute("Demo")
		if type(v) ~= "string" or result or busy then return end
		local res, m = v:match("^(%u+):?(%w*)$")
		if m and m ~= "" then mode = m paintPads() end
		if res then t = SD.GATE finish(res) end
	end)

	local function onDeck()
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not root then return false end
		local lp_ = deck.CFrame:PointToObjectSpace(root.Position)
		return math.abs(lp_.X) < SD.DECK.X / 2 and math.abs(lp_.Z) < SD.DECK.Z / 2 and lp_.Y < 15
	end
	local function press()
		if not hud.gui.Enabled or busy or result then return end
		if t < SD.GATE + SD.GOOD then held = true end
	end
	local function release()
		if not held or result then return end
		held = false
		finish(judge(t - SD.GATE))
	end
	-- 鼠标 / 触屏走 UIS；Space 走 ContextActionService（站上台时高优先级绑定并吞掉，HOLD 时角色不跳，12-14 制作人验收优化项）
	local function pointer(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
	UIS.InputBegan:Connect(function(i, processed)
		if not processed and pointer(i) then press() end
	end)
	UIS.InputEnded:Connect(function(i)
		if pointer(i) then release() end
	end)
	local spaceBound = false
	local function bindSpace(on)
		if on == spaceBound then return end
		spaceBound = on
		if on then
			CAS:BindActionAtPriority("SlingshotHold", function(_, state)
				if state == Enum.UserInputState.Begin then press() elseif state == Enum.UserInputState.End then release() end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value + 10, Enum.KeyCode.Space)
		else
			CAS:UnbindAction("SlingshotHold")
			held = false
		end
	end

	reset()
	RunService.RenderStepped:Connect(function(dt)
		local on = onDeck() or warping
		hud.gui.Enabled = on
		bindSpace(on)
		if not on then
			if t > 0 and not busy then reset() end
			return
		end
		if warping then return end
		if not result then
			t += dt
			if t > SD.CYCLE or (held and t > SD.GATE + SD.GOOD) then finish("MISS") end
		end
		pull += ((held and 1 or 0) - pull) * math.min(1, dt * 8)
		local u = math.clamp(t / SD.GATE, 0, 1)
		local r = SD.R * (1 - 0.14 * pull)
		local pos, tan
		if t <= SD.GATE then
			pos, tan = SD.arcPoint(moonPos, SD.A0 + (SD.A1 - SD.A0) * u, r)
		else
			local ep, et = SD.arcPoint(moonPos, SD.A1, r)
			pos, tan = ep + et * (t - SD.GATE) * 10, et
		end
		if not busy or result ~= "PERFECT" then rk:PivotTo(CFrame.lookAt(pos, pos + tan)) end
		if not result then
			local k = math.floor(u * SD.N)
			for i, d in dashes do
				local walked = held and i <= k
				d.Color = walked and CYAN or WHITE
				d.Transparency = walked and 0 or 0.35
				d.Size = walked and V(0.45, 0.45, 0.8) or V(0.28, 0.28, 0.7)
			end
			for _, z in zone do z.Transparency = held and 0.25 or 0.55 end
			for i, b in beams do
				b.Enabled = pull > 0.05
				local a = math.atan2(pos.Y - moonPos.Y, pos.X - moonPos.X) + math.rad((i - 2) * 22)
				b.Attachment0.WorldCFrame = CF(moonPos + V(math.cos(a), math.sin(a), 0) * 3.5)
				b.Width0 = 0.35 * pull
			end
			halo.Transparency = 1 - 0.25 * pull
			glow.Brightness = 3 * pull
			local inZone = math.abs(t - SD.GATE) <= SD.GOOD
			hud.lab.Text = held and (inZone and "LET GO!" or "HOLD...") or "HOLD"
			hud.lab.TextColor3 = (held and inZone) and LIME or WHITE
		else
			halo.Transparency, glow.Brightness = 1, 0
		end
		hud.ptr.Position = UDim2.fromScale(math.clamp(t / SD.CYCLE, 0, 1), 0.5)
		hud.fill.Size = UDim2.fromScale(held and math.clamp(t / SD.CYCLE, 0, 1) or 0.001, 1)
	end)
end

return SD
