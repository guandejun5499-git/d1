--[[
	Orbit Roll · 任务一 · 03 星球（共享月球 + 锁定的木星）
	可重复运行：先删除 Workspace.OrbitWorld.Planets 再重建。
	位置沿用 Web Demo（相对广场中心）：月球 (−50, 190, −60) r 28；木星 (170, 400, −220) r 72。
	11-25 场景整体放大：建好后两颗星球以世界原点为中心统一 ScaleTo(WORLD_S = 1.3)，
	实际为 月球 (−65, 247, −78) r 36.4、木星 (221, 520, −286) r 93.6（轨道、轨道门、护盾一起缩放）。
	星球全部不投影（太阳在头顶，会把月球影子投到广场上）、不碰撞。
	11-24 P0：正式轨道门（OrbitShared.OrbitGate，月球 normal / 木星 locked）、木星轨道虚线、月球 → 木星转场航线（TransferRoute）。
	12-03 星系拉开（v2）：所有星球和虫洞的位置、大小以 OrbitShared.Orbits（O.LAYOUT）为准；月球、木星建好后整体搬过去；每颗星打属性 RevealAt（逐颗发现）。
]]

local Workspace = game:GetService("Workspace")
local function hex(s) return Color3.fromHex(s) end

local root = Workspace:FindFirstChild("OrbitWorld")
if not root then
	root = Instance.new("Folder")
	root.Name = "OrbitWorld"
	root.Parent = Workspace
end
local old = root:FindFirstChild("Planets")
if old then old:Destroy() end
local planets = Instance.new("Folder")
planets.Name = "Planets"

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local cf = props.CFrame
	props.CFrame = nil
	for k, v in pairs(props) do p[k] = v end
	if cf then p.CFrame = cf end
	p.Parent = parent
	return p
end
local function ball(d, pos, props, parent)
	props.Shape = Enum.PartType.Ball
	props.Size = Vector3.new(d, d, d)
	props.CFrame = CFrame.new(pos)
	return part(props, parent)
end
-- 圆盘：圆柱轴（本地 X）对齐法线 n
local function disc(dia, thick, pos, n, props, parent)
	local up = math.abs(n.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
	local y = n:Cross(up).Unit
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(thick, dia, dia)
	props.CFrame = CFrame.fromMatrix(pos, n, y)
	return part(props, parent)
end

local VIEW = Vector3.new(0, 0, 94) -- 玩家家园中心，用来让环形坑 / 大红斑朝向家园

------------------------------------------------------------------ 月球
do
	local m = Instance.new("Model")
	m.Name = "Moon"
	local C = Vector3.new(-50, 190, -60)
	local R = 28
	ball(R * 2, C, { Name = "Body", Color = hex("DFE3EE") }, m)
	ball(R * 2.5, C, { Name = "Halo", Color = hex("C8D7FF"), Material = Enum.Material.Neon, Transparency = 0.94 }, m)

	local rng = Random.new(42)
	local toward = (VIEW - C).Unit
	for i = 1, 12 do
		local n = (Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) + toward * 1.1).Unit
		local d = rng:NextNumber(5, 15)
		disc(d, 1.6, C + n * (R - 0.35), n, { Name = "CraterRim", Color = hex("C5CADA") }, m)
		disc(d * 0.7, 1.6, C + n * (R - 0.2), n, { Name = "Crater", Color = hex("A7AEC3") }, m)
	end

	-- 轨道虚线（与 Web Demo 相同的轨道面：u = X，v = (0, −0.3, 1)）
	local orbit = 52
	local u = Vector3.xAxis
	local v = Vector3.new(0, -0.3, 1).Unit
	local N = 56
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local p = C + u * orbit * math.cos(a) + v * orbit * math.sin(a)
		local t = (-u * math.sin(a) + v * math.cos(a)).Unit
		part({ Name = "OrbitDash", Size = Vector3.new(0.35, 0.35, 2.6), CFrame = CFrame.lookAt(p, p + t), Color = hex("FFFFFF"), Material = Enum.Material.Neon, Transparency = 0.45 }, m)
	end

	-- 轨道门：放大后由 OrbitShared.OrbitGate 建（见文件末尾）
	m.Parent = planets
end

------------------------------------------------------------------ 木星（锁定态）
do
	local m = Instance.new("Model")
	m.Name = "Jupiter"
	m:SetAttribute("Locked", true)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- 天上的地标，到处都看得见；解锁演出在客户端改护盾 / 轨道门，整颗常驻
	local C = Vector3.new(170, 400, -220)
	local R = 72
	local dim = 0.78 -- 锁定时偏暗
	local function d(c) return Color3.new(c.R * dim, c.G * dim, c.B * dim) end

	-- 本体（贴图球）、大红斑、四层特性特效：放大后在 S4 段 buildJupiter() 里建（12-01 还原 A-B4）

	-- 紫色能量护盾（ForceField 材质自带流动动画）+ 外层柔光
	ball(R * 2.42, C, { Name = "Shield", Color = hex("A46BFF"), Material = Enum.Material.ForceField }, m)
	ball(R * 2.62, C, { Name = "ShieldGlow", Color = hex("A46BFF"), Material = Enum.Material.Neon, Transparency = 0.95 }, m)

	-- 木星轨道虚线（Web Demo：半径 115，u = X，v = (0, −0.25, 1)）。锁定时偏暗的灰紫色，解锁后改白色。
	do
		local orbit = 115
		local u = Vector3.xAxis
		local v = Vector3.new(0, -0.25, 1).Unit
		local N = 96
		for i = 0, N - 1 do
			local a = (i + 0.5) / N * math.pi * 2
			local p = C + u * orbit * math.cos(a) + v * orbit * math.sin(a)
			local t = (-u * math.sin(a) + v * math.cos(a)).Unit
			part({ Name = "OrbitDash", Size = Vector3.new(0.45, 0.45, 3.2), CFrame = CFrame.lookAt(p, p + t), Color = hex("B9B0E6"), Material = Enum.Material.Neon, Transparency = 0.7 }, m)
		end
	end

	-- 锁定标签：放大后由 S4 段的 lockLabel 统一建（屏幕下方、随距离缩放）

	m.Parent = planets
end

-- 整体放大：以广场中心（世界原点）为基准缩放，位置和尺寸一起 ×1.3；
-- VIEW (0, 0, 94) 缩放后正好落在新的玩家家园中心 (0, 0, 122) 附近，朝向不变。
local WORLD_S = 1.3
for _, m in ipairs(planets:GetChildren()) do
	if m:IsA("Model") then
		m.WorldPivot = CFrame.new()
		m:ScaleTo(WORLD_S)
	end
end

------------------------------------------------------------------ 轨道门 + 月球 → 木星航线（放大后，坐标取自 OrbitShared.Orbits）
-- 克隆整个 OrbitShared 再 require，避开编辑器里的模块缓存
local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local O = require(SH.Orbits)
local G = require(SH.OrbitGate)
local moonM, jupM = planets:FindFirstChild("Moon"), planets:FindFirstChild("Jupiter")
-- 12-03 星系拉开：上面月球、木星的老式建造写死了拉开前的位置，这里按 Orbits.LAYOUT 整体搬到新中心并放大 RK 倍
for _, pair in ipairs({ { moonM, O.bodies.moon }, { jupM, O.bodies.jupiter } }) do
	local m, b = pair[1], pair[2]
	if m then
		m.WorldPivot = CFrame.new(b.c0)
		m:ScaleTo(WORLD_S * b.rk)
		m:PivotTo(CFrame.new(b.c))
	end
end
local mo, ju = O.bodies.moon, O.bodies.jupiter
G.build(O.gateCF(mo), mo.gateR, moonM, "OrbitGate") -- 月球门半径 9.1，a0 = 90°
local jg = G.build(O.gateCF(ju), ju.gateR, jupM, "OrbitGate") -- 木星门半径 14.3，a0 = 180°
G.setState(jg, "locked")

------------------------------------------------------------------ M2 四颗新星 + 虫洞之门（S4 成品，12-01，原画 A-B4 / A-B5）
-- 坐标直接取 Orbits（已含放大 1.3）。从家园仰望：月球最近最低、火星左上、木星偏右，土星右上、天王星正上方、海王星最高最远最暗；
-- 虫洞之门在左上方太阳系边缘。四颗新星都是锁定态（沿用木星：压暗 + 紫色 ForceField 护盾 + 灰紫轨道虚线 + 锁定门 + 标签），
-- 另加一圈淡紫外发光（BillboardGui「LockGlow」，远处也认得出；解锁演出要把它关掉）。所需 Δv 读 logic.Economy。
-- 12-01 按 A-B4 定稿还原：贴图星球、六边形纹护盾 + 锁、四层特性特效（锁定时只留最外层 35% 透明，PlanetFX 分层开关）。
local HOME = Vector3.new(0, 5, 122)
local function screenDown(C) -- 从家园看过去，屏幕「下方」对应的世界方向
	local v = (C - HOME).Unit
	return -(Vector3.yAxis - v * v.Y).Unit
end
local function needText(key)
	local ok, E = pcall(function() return require(SH.logic.Economy) end)
	local i = ok and E.PLANET_INDEX and E.PLANET_INDEX[key]
	local dv = i and E.PLANETS[i].dv
	return dv and ("NEED Δv " .. dv) or "LOCKED"
end
-- 锁定标签：放在星球（含护盾）屏幕下方；尺寸 = 按格数（越远越小）+ 固定像素（远处也读得出）
local function lockLabel(m, C, R, visR, title, need)
	local old = m:FindFirstChild("LabelAnchor")
	if old then old:Destroy() end
	local dist = (C - HOME).Magnitude
	local anchor = part({ Name = "LabelAnchor", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(C + screenDown(C) * (visR + R * 0.3 + dist * 0.025)), Transparency = 1 }, m)
	local bb = Instance.new("BillboardGui")
	bb.Name = "LockLabel"
	bb.Size = UDim2.new(R * 1.4, 120, R * 0.45, 38)
	bb.LightInfluence = 0
	bb.MaxDistance = 6000
	bb.Parent = anchor
	local fr = Instance.new("Frame")
	fr.Size = UDim2.fromScale(1, 1)
	fr.BackgroundColor3 = hex("1C1640")
	fr.BackgroundTransparency = 0.15
	fr.Parent = bb
	Instance.new("UICorner", fr).CornerRadius = UDim.new(0.3, 0)
	local st = Instance.new("UIStroke", fr)
	st.Color = hex("A46BFF")
	st.Thickness = 3
	-- 12-03 用户：牌上不放锁，锁只留星球上的 LockIcon
	for i, row in ipairs({ { title .. " · LOCKED", Enum.Font.FredokaOne, Color3.new(1, 1, 1), 0.06, 0.58 }, { need, Enum.Font.GothamBold, hex("CDB6FF"), 0.62, 0.3 } }) do
		local t = Instance.new("TextLabel")
		t.Name = i == 1 and "Title" or "Need"
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0, row[4])
		t.Size = UDim2.new(1, 0, row[5], 0)
		t.Font = row[2]
		t.Text = row[1]
		t.TextColor3 = row[3]
		t.TextScaled = true
		t.Parent = fr
	end
end
-- 淡外发光：星心一张白色径向柔光，被星体挡住中间，只在轮廓外露一圈
local function lockGlow(m, C, visR, color)
	local a = part({ Name = "GlowAnchor", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(C), Transparency = 1 }, m)
	local bb = Instance.new("BillboardGui")
	bb.Name = "LockGlow"
	bb.Size = UDim2.fromScale(visR * 3.4, visR * 3.4)
	bb.LightInfluence = 0
	bb.MaxDistance = 6000
	bb.Parent = a
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
	img.ImageColor3 = color
	img.ImageTransparency = 0.5
	img.Parent = bb
end
-- 沿自转轴 n 的条带（和木星同一做法：一圈圈圆柱，直径贴着球面）
local function bands(m, C, R, n, list, d)
	for _, b in ipairs(list) do
		local y = (b[1] + b[2]) / 2 * R
		disc(2 * math.sqrt(R * R - y * y) + 0.6, (b[2] - b[1]) * R, C + n * y, n, { Name = "Band", Color = d(hex(b[3])) }, m)
	end
end

-- 木星标签换成同一套（随距离缩放、放在屏幕下方）；木星不加外发光（离家园近，看得清）
do
	local ju = O.bodies.jupiter
	lockLabel(jupM, ju.c, ju.r, ju.r * 1.21, "JUPITER", needText("jupiter"))
end

------------------------------------------------------------------ 12-01 还原 A-B4：贴图星球 + 六边形护盾 + 锁 + 四层特性特效（PlanetFX 分层开关）
-- 星球本体 = 普通 Part + SpecialMesh（FileMesh 用 UV 球网格 + 等距柱状投影贴图）。注意：新版 Studio 给 SpecialMesh 设 TextureId 会自动
-- 改成 FileMesh，所以内置 Sphere 类型贴不了图，只能借一个 UV 球网格（Creator Store 免费「Earth UV Sphere MESH」14255874634 的网格，200 格）。
-- 贴图由 art/textures/src/make_textures.py 生成并上传（ID 见 art/textures/asset_ids.json）。
local SPHERE_MESH, SPHERE_SIZE = "rbxassetid://14255874510", 200
local TEX = {
	mars = "rbxassetid://127194291593880", jupiter = "rbxassetid://136048711863822", saturn = "rbxassetid://99472318944223",
	uranus = "rbxassetid://131529522863182", neptune = "rbxassetid://70936116140948",
	ringSaturn = "rbxassetid://75779119479205", ringUranus = "rbxassetid://117122419973970", hex = "rbxassetid://97707097362741",
	swirlRed = "rbxassetid://123854426881653", swirlDark = "rbxassetid://100035553002326", sparkle = "rbxassetid://135224433702856",
	snow = "rbxassetid://88038094092501", streak = "rbxassetid://71637848236700",
}
local JUP_YAW = 0 -- 木星贴图绕轴转角：把贴图上的大红斑转到红斑旋涡下面（12-01 实测定）
local LOCK_ICON = "rbxassetid://140369882228979" -- UIStyle.R.ICONS.lock
local CS = game:GetService("CollectionService")
local PFX = require(SH.PlanetFX)

-- 本地 Y = 轴 n（贴图的南北极），yaw 绕轴转（把贴图上的斑对准家园）
local function axisCF(C, n, yaw)
	n = n.Unit
	local ref = math.abs(n.Y) < 0.95 and Vector3.yAxis or Vector3.zAxis
	local x = ref:Cross(n).Unit
	return CFrame.fromMatrix(C, x, n, x:Cross(n).Unit) * CFrame.Angles(0, yaw or 0, 0)
end
local function texBall(name, cf, d, tex, col, parent, t)
	col = col or Color3.new(1, 1, 1)
	local p = part({ Name = name, Size = Vector3.new(d, d, d), CFrame = cf, Color = col, Transparency = t or 0 }, parent)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.FileMesh
	sm.MeshId = SPHERE_MESH
	sm.TextureId = tex
	sm.Scale = Vector3.new(d, d, d) / SPHERE_SIZE
	sm.VertexColor = Vector3.new(col.R, col.G, col.B)
	sm.Parent = p
	return p
end
-- 透明薄板两面贴花（行星环、旋涡斑）：cf 的本地 Y = 板面法线
local function board(name, cf, size, tex, t, parent, color)
	local p = part({ Name = name, Size = Vector3.new(size, 0.05, size), CFrame = cf, Transparency = 1 }, parent)
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local dc = Instance.new("Decal")
		dc.Face = face
		dc.Texture = tex
		dc.Transparency = t or 0
		if color then dc.Color3 = color end
		dc.Parent = p
	end
	return p
end
local function fx(inst, layer, outer)
	inst:SetAttribute("FXLayer", layer)
	if outer then inst:SetAttribute("FXOuter", true) end
	if inst:IsA("BasePart") then
		for _, c in ipairs(inst:GetChildren()) do if c:IsA("Decal") or c:IsA("ParticleEmitter") then fx(c, layer, outer) end end
	elseif inst:IsA("Model") then
		for _, c in ipairs(inst:GetDescendants()) do
			if c:IsA("BasePart") or c:IsA("Decal") or c:IsA("ParticleEmitter") or c:IsA("Trail") then
				c:SetAttribute("FXLayer", layer)
				if outer then c:SetAttribute("FXOuter", true) end
			end
		end
	end
	return inst
end
local function spin(name, pivot, speed, parent)
	local mm = Instance.new("Model")
	mm.Name = name
	mm:SetAttribute("SpinSpeed", speed)
	mm:SetAttribute("SpinMaxDist", 6000)
	mm.Parent = parent
	return mm, function()
		mm.WorldPivot = pivot
		CS:AddTag(mm, "SpinFX")
	end
end
local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	p:SetAttribute("FXMaxDist", 6000)
	CS:AddTag(p, "PulseFX")
	return p
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.LightInfluence = 0
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end
-- 沿圆弧摆一串霓虹短条（cf 的本地 Y = 圆所在平面的法线）
local function arc(name, cf, r, a0, a1, n, w, h, color, t, parent)
	for i = 0, n - 1 do
		local a = a0 + (a1 - a0) * (i + 0.5) / n
		part({ Name = name, Size = Vector3.new(r * math.abs(a1 - a0) / n * 1.12, h, w),
			CFrame = cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, -(a + math.pi / 2), 0),
			Color = color, Material = Enum.Material.Neon, Transparency = t }, parent)
	end
end
-- 锁定件：六边形纹护盾球 + 正对家园的锁图标
local function lockParts(m, C, R, visR)
	texBall("ShieldHex", CFrame.new(C), visR * 2.01, TEX.hex, hex("D2B4FF"), m, 0.6)
	local toward = (HOME - C).Unit
	local a = part({ Name = "LockIcon", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(C + toward * visR * 1.12), Transparency = 1 }, m) -- 放在 ShieldGlow（1.08）外面，否则被半透明球挡住
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(R * 0.62, R * 0.62)
	bb.LightInfluence = 0
	bb.MaxDistance = 6000
	bb.Parent = a
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = LOCK_ICON
	img.ImageTransparency = 0.1
	img.Parent = bb
end

-- 12-04 A8 空气透视：远星外面一层很淡的蓝紫雾（在护盾里面，不盖护盾和锁图标）；月球没有
local function haze(m, C, R, key)
	local k = O.depth(key)
	if k >= 1 then return end
	ball(R * 2.12, C, { Name = "DepthHaze", Color = O.HAZE, Material = Enum.Material.Neon, Transparency = 1 - (1 - k) * 0.22,
		CastShadow = false, CanQuery = false }, m)
end

-- 木星：贴图本体（Body，JupiterReveal 仍按 Body 取色）+ 四层特效 + 锁定件
local function buildJupiter()
	local ju = O.bodies.jupiter
	local C, R = ju.c, ju.r
	local n = Vector3.new(-math.sin(0.12), math.cos(0.12), 0)
	-- 12-04 A8：锁定暗色 × 空气透视（JupiterReveal 解锁时整体提亮 1.4 倍，深度感保留）
	local dc = O.depthColor("jupiter")
	local dim = Color3.new(0.74 / 0.86 * dc.R, 0.72 / 0.86 * dc.G, math.min(1, 0.8 / 0.86 * dc.B))
	texBall("Body", axisCF(C, n, JUP_YAW), R * 2, TEX.jupiter, dim, jupM)
	haze(jupM, C, R, "jupiter")
	-- 大红斑：正对家园（家园在下方仰望，原来的「南半球侧面」从家园看在边缘上），红色椭圆贴在星面；
	-- 名字沿用 RedSpot / RedSpotCore，JupiterReveal 按名字取色（锁定偏暗 → 解锁变鲜）
	local toward = (HOME - C).Unit
	local sn = (toward + n * 0.12).Unit
	local scf = axisCF(C + sn * (R - 0.3), sn)
	part({ Name = "RedSpot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, R * 0.42, R * 0.3), CFrame = scf * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromHex("C4493A"):Lerp(Color3.new(0, 0, 0), 0.22) }, jupM)
	part({ Name = "RedSpotCore", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.2, R * 0.26, R * 0.18), CFrame = scf * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromHex("E0705A"):Lerp(Color3.new(0, 0, 0), 0.22) }, jupM)
	-- ① 大红斑旋涡：斑上一层旋涡贴图慢转（约 20 s 一圈）
	local sw, done1 = spin("RedSpotSwirl", axisCF(C + sn * (R + 1.8), sn), 0.31, jupM)
	board("Swirl", axisCF(C + sn * (R + 1.8), sn), R * 0.36, TEX.swirlRed, 0.25, sw)
	done1()
	fx(sw, 1)
	-- ② 两极极光（最外层）：绿紫光环 + 向上的光帘，呼吸明暗
	for _, s in ipairs({ 1, -1 }) do
		local pc = axisCF(C + n * s * R * 0.93, n)
		local am = Instance.new("Model")
		am.Name = "Aurora"
		am.Parent = jupM
		arc("AuroraRing", pc, R * 0.36, 0, math.pi * 2, 28, R * 0.012, R * 0.012, hex("C78CFF"), 0.45, am)
		for i = 0, 15 do
			local a = i / 16 * math.pi * 2
			local p = part({ Name = "AuroraCurtain", Size = Vector3.new(R * 0.14, R * 0.12, R * 0.004), -- 光帘面朝外（X 沿切线，Z 薄）
				CFrame = pc * CFrame.new(math.cos(a) * R * 0.36, s * R * 0.1, math.sin(a) * R * 0.36) * CFrame.Angles(0, -(a + math.pi / 2), 0),
				Color = hex("7CF29A"), Material = Enum.Material.Neon, Transparency = 0.78 }, am)
			pulse(p, 0.72, 0.24, 1.4 + (i % 3) * 0.3)
		end
		fx(am, 2, true)
	end
	-- ③ 云带对流：外面一层同贴图的半透明薄壳反向慢转，条带看起来在流动
	local cm, done3 = spin("CloudFlow", axisCF(C, n), -0.035, jupM)
	texBall("CloudShell", axisCF(C, n, 1.1), R * 2.02, TEX.jupiter, Color3.new(1, 1, 1), cm, 0.78)
	done3()
	fx(cm, 3)
	-- ④ 雷暴闪电：背光面几个白点随机闪
	local rng = Random.new(31)
	for i = 1, 6 do
		local d = (-toward + Vector3.new(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.7, 0.7))).Unit
		local p = ball(R * 0.06, C + d * (R + 0.4), { Name = "Lightning", Color = hex("F4F8FF"), Material = Enum.Material.Neon, Transparency = 0.2 }, jupM)
		pulse(p, 0.55, 0.45, 3.7 + i * 0.6)
		fx(p, 4)
	end
	lockParts(jupM, C, R, R * 1.21)
	PFX.setLocked(jupM, true)
end

local NEW_PLANETS = {
	{ key = "mars", model = "Mars", title = "MARS", dim = 0.78, n = Vector3.new(0.15, 1, 0.1) },
	{ key = "saturn", model = "Saturn", title = "SATURN", dim = 0.76, n = Vector3.new(-0.5, 0.82, 0.29) },
	{ key = "uranus", model = "Uranus", title = "URANUS", dim = 0.74, n = Vector3.new(0.906, 0.321, -0.278) },
	{ key = "neptune", model = "Neptune", title = "NEPTUNE", dim = 0.7, n = Vector3.yAxis }, -- 最远最暗
}
local function buildPlanet(def)
	local b = O.bodies[def.key]
	local C, R, n = b.c, b.r, def.n.Unit
	local m = Instance.new("Model")
	m.Name = def.model
	m:SetAttribute("Locked", true)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	-- 12-04 A8：锁定暗色 = 深度色 × LOCK_DIM（PlanetReveal 解锁时回到深度色）；外面一层淡蓝紫雾
	local dc = O.depthColor(def.key)
	local dim = Color3.new(dc.R * O.LOCK_DIM, dc.G * O.LOCK_DIM, dc.B * O.LOCK_DIM)
	texBall("Body", axisCF(C, n), R * 2, TEX[def.key], dim, m)
	haze(m, C, R, def.key)
	local toward = (HOME - C).Unit
	local visR = R * 1.21
	local rcf = axisCF(C, n)
	if def.key == "mars" then
		-- 火星没有常驻特性特效（解锁时扬起尘暴，属于 F1 演出）；只留一层淡橙大气光
		fx(ball(R * 2.3, C, { Name = "Atmos", Color = hex("FF9A6A"), Material = Enum.Material.Neon, Transparency = 0.93 }, m), 1, true) -- 同月球 Halo 做法
	elseif def.key == "saturn" then
		board("Ring", rcf, R * 4.64, TEX.ringSaturn, 0.05, m)
		-- ① 环上冰粒流转（最外层）：沿环一圈发射点，整圈慢转，粒子跟着走
		local dm, done1 = spin("RingDust", rcf, 0.12, m)
		for i = 0, 17 do
			local a = i / 18 * math.pi * 2
			local rr = R * (1.55 + 0.6 * ((i % 3) / 2))
			local p = part({ Name = "DustPoint", Size = Vector3.new(1, 1, 1), CFrame = rcf * CFrame.new(math.cos(a) * rr, 0, math.sin(a) * rr), Transparency = 1 }, dm)
			emitter(p, { Texture = TEX.sparkle, Rate = 1.2, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(0), LockedToPart = true,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, R * 0.05), NumberSequenceKeypoint.new(1, 0) }),
				Color = ColorSequence.new(hex("FFF8E6")), SpreadAngle = Vector2.new(180, 180) })
		end
		done1()
		fx(dm, 1, true)
		-- ② 环面亮弧：一道 40° 的亮弧沿环扫过，约 6 s 一圈
		local hm, done2 = spin("RingSweep", rcf, 1.05, m)
		arc("Sweep", rcf, R * 1.95, 0, math.rad(40), 10, R * 0.32, 0.2, hex("FFF4C2"), 0.8, hm)
		done2()
		fx(hm, 2)
		-- ③ 北极六边形风暴
		local hx = Instance.new("Model")
		hx.Name = "NorthHexagon"
		hx.Parent = m
		local pc = axisCF(C + n * R * 0.97, n)
		for k = 0, 5 do
			local a0 = k * math.pi / 3
			local p0 = pc * CFrame.new(math.cos(a0) * R * 0.3, 0, math.sin(a0) * R * 0.3)
			local p1 = pc * CFrame.new(math.cos(a0 + math.pi / 3) * R * 0.3, 0, math.sin(a0 + math.pi / 3) * R * 0.3)
			part({ Name = "HexEdge", Size = Vector3.new(R * 0.03, R * 0.03, (p1.Position - p0.Position).Magnitude), CFrame = CFrame.lookAt((p0.Position + p1.Position) / 2, p1.Position),
				Color = hex("8AD5DC"), Material = Enum.Material.Neon, Transparency = 0.25 }, hx)
		end
		fx(hx, 3)
		-- ④ 星芒点缀：环上偶尔闪出四角星芒
		local gm = Instance.new("Model")
		gm.Name = "RingGlint"
		gm.Parent = m
		for i = 0, 3 do
			local a = i / 4 * math.pi * 2 + 0.4
			local p = part({ Name = "GlintPoint", Size = Vector3.new(1, 1, 1), CFrame = rcf * CFrame.new(math.cos(a) * R * 1.9, 0, math.sin(a) * R * 1.9), Transparency = 1 }, gm)
			emitter(p, { Texture = TEX.sparkle, Rate = 0.35, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(0),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, R * 0.22), NumberSequenceKeypoint.new(1, 0) }),
				Color = ColorSequence.new(Color3.new(1, 1, 1)) })
		end
		fx(gm, 4)
		visR = R * 2.35
	elseif def.key == "uranus" then
		board("Ring", rcf, R * 3.3, TEX.ringUranus, 0.05, m)
		-- ① 冰晶飘雪（最外层）：星球周围一圈球壳上缓慢飘出六角冰晶
		local shell = part({ Name = "SnowShell", Shape = Enum.PartType.Ball, Size = Vector3.new(R * 3, R * 3, R * 3), CFrame = CFrame.new(C), Transparency = 1 }, m)
		emitter(shell, { Texture = TEX.snow, Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = 5, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.6, 1.4), RotSpeed = NumberRange.new(-30, 30), Rotation = NumberRange.new(0, 360),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, R * 0.05), NumberSequenceKeypoint.new(1, R * 0.03) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new(hex("E6FBFF")) })
		fx(shell, 1, true)
		-- ② 寒雾外壳：一圈淡青雾，轻微起伏
		fx(pulse(ball(R * 2.4, C, { Name = "FrostHalo", Color = hex("D6F8FF"), Material = Enum.Material.Neon, Transparency = 0.93 }, m), 0.92, 0.05, 0.8), 2)
		-- ③ 竖环亮段：两段亮弧沿细环绕转
		local hm, done3 = spin("RingSweep", rcf, 0.7, m)
		arc("Sweep", rcf, R * 1.62, 0, math.rad(30), 8, R * 0.08, 0.2, hex("FFFFFF"), 0.3, hm)
		arc("Sweep", rcf, R * 1.62, math.pi, math.pi + math.rad(30), 8, R * 0.08, 0.2, hex("FFFFFF"), 0.3, hm)
		done3()
		fx(hm, 3)
		-- ④ 冰面闪光：星面随机冒出细小冰晶反光
		local gl = part({ Name = "IceGlint", Shape = Enum.PartType.Ball, Size = Vector3.new(R * 2.04, R * 2.04, R * 2.04), CFrame = CFrame.new(C), Transparency = 1 }, m)
		emitter(gl, { Texture = TEX.sparkle, Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = 2.5, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, R * 0.07), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(Color3.new(1, 1, 1)) })
		fx(gl, 4)
		visR = R * 1.7
	elseif def.key == "neptune" then
		-- ① 超音速风带：几道白色风痕斜着高速绕星
		local wm, done1 = spin("WindBands", rcf, 1.4, m)
		for i, lat in ipairs({ -0.35, -0.1, 0.18, 0.42 }) do
			local rr = R * math.sqrt(1 - lat * lat) * 1.1
			local a0 = i * 1.7
			arc("Wind", rcf * CFrame.new(0, lat * R * 1.05, 0), rr, a0, a0 + math.rad(70 + i * 12), 10, R * 0.025, R * 0.025, hex("EAF2FF"), 0.35, wm)
		end
		done1()
		fx(wm, 1)
		-- ② 大暗斑旋涡：朝家园一侧，深色旋涡贴图慢转
		local sn = (toward - n * 0.35).Unit
		local sw, done2 = spin("DarkSpotSwirl", axisCF(C + sn * (R + 1), sn), 0.5, m)
		board("Swirl", axisCF(C + sn * (R + 1), sn), R * 0.42, TEX.swirlDark, 0.1, sw)
		done2()
		fx(sw, 2)
		-- ③ 深蓝脉冲：外圈蓝光一圈圈呼吸
		fx(pulse(ball(R * 2.35, C, { Name = "BluePulse", Color = hex("8FB4FF"), Material = Enum.Material.Neon, Transparency = 0.92 }, m), 0.9, 0.07, 1.2), 3)
		-- ④ 海卫一逆行（最外层）：小卫星反方向绕行，拖彩色尾迹
		local tcf = axisCF(C, (n + Vector3.new(0.35, 0, 0.2)).Unit)
		local tm, done4 = spin("Triton", tcf, -0.45, m)
		local moon = ball(R * 0.2, (tcf * CFrame.new(R * 2.05, 0, 0)).Position, { Name = "TritonBody", Color = hex("EAD9D2") }, tm)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, R * 0.06, 0)
		a0.Parent = moon
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -R * 0.06, 0)
		a1.Parent = moon
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 2.2
		tr.LightEmission = 1
		tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("FFB8E6")), ColorSequenceKeypoint.new(0.5, hex("9FD8FF")), ColorSequenceKeypoint.new(1, hex("B8A8FF")) })
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.FaceCamera = true
		tr.Parent = moon
		done4()
		fx(tm, 4, true)
	end
	-- 原来的 ForceField 护盾 + 外发光保留（解锁演出沿用木星的做法），再加六边形纹护盾 + 锁
	ball(visR * 2, C, { Name = "Shield", Color = hex("A46BFF"), Material = Enum.Material.ForceField }, m)
	ball(visR * 2.16, C, { Name = "ShieldGlow", Color = hex("A46BFF"), Material = Enum.Material.Neon, Transparency = 0.95 }, m)
	lockParts(m, C, R, visR)
	lockGlow(m, C, visR, hex("B58CFF"))
	-- 轨道虚线（锁定时灰紫）
	local N = math.max(64, math.floor(2 * math.pi * b.orbit / 7))
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local p = O.pt(b, a)
		part({ Name = "OrbitDash", Size = Vector3.new(0.6, 0.6, 4.2), CFrame = CFrame.lookAt(p, p + O.tan(b, a)), Color = hex("B9B0E6"), Material = Enum.Material.Neon, Transparency = 0.7 + 0.3 * (1 - O.depth(def.key)) }, m) -- 远星虚线更淡（A8）
	end
	lockLabel(m, C, R, visR, def.title, needText(def.key))
	PFX.setLocked(m, true)
	m.Parent = planets
	G.setState(G.build(O.gateCF(b), b.gateR, m, "OrbitGate"), "locked")
end

buildJupiter()
for _, def in ipairs(NEW_PLANETS) do buildPlanet(def) end

-- 虫洞之门（关卡 2 预告；A-B5）：紫粉渐变螺旋（中心暗、外圈亮）慢转 + 亮边外环 + 粉色外发光，正面朝家园
do
	local w = O.wormhole
	local m = Instance.new("Model")
	m.Name = "WormholeGate"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local F = CFrame.lookAt(w.c, HOME)
	local PV = CFrame.fromMatrix(w.c, F.RightVector, F.LookVector) -- 本地 Y = 门面法线（朝家园），SpinFX 绕它转
	local PINK, VIOLET, DEEP = hex("FF8AD8"), hex("A46BFF"), hex("3A1670")
	-- 外环：粉紫交替的亮边
	local n = 56
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		part({ Name = "Rim", Size = Vector3.new(2 * math.pi * w.r / n * 1.08, w.r * 0.078, w.r * 0.078),
			CFrame = F * CFrame.new(math.cos(a) * w.r, math.sin(a) * w.r, 0) * CFrame.Angles(0, 0, a + math.pi / 2),
			Color = VIOLET:Lerp(PINK, 0.5 + 0.5 * math.sin(a * 3)), Material = Enum.Material.Neon }, m)
	end
	-- 底盘：外圈亮紫 → 中间深紫 → 中心近黑
	disc(w.r * 1.95, 1, w.c - F.LookVector * 3, F.LookVector, { Name = "Disk", Color = DEEP, Material = Enum.Material.Neon, Transparency = 0.35 }, m)
	disc(w.r * 1.2, 1.2, w.c - F.LookVector * 2.5, F.LookVector, { Name = "DiskMid", Color = hex("1A0838"), Transparency = 0.1 }, m)
	disc(w.r * 0.45, 1.4, w.c - F.LookVector * 2, F.LookVector, { Name = "Core", Color = hex("05020F") }, m)
	-- 螺旋臂（子 Model「Vortex」，SpinFX 慢转，SpinMaxDist 放宽到能从家园看到）
	local vm = Instance.new("Model")
	vm.Name = "Vortex"
	local ARMS, SEG = 4, 26
	for arm = 0, ARMS - 1 do
		for i = 0, SEG - 1 do
			local t = i / (SEG - 1)
			local r = w.r * (0.2 + 0.72 * t)
			local a = arm * math.pi * 2 / ARMS + t * math.pi * 1.6
			local len = (r * math.pi * 1.6 / SEG + w.r * 0.72 / SEG) * 1.35
			part({ Name = "Arm", Size = Vector3.new(len, 1, (2.5 + 7 * t) * w.r / 90),
				CFrame = PV * CFrame.new(math.cos(a) * r, 0.2 * arm, math.sin(a) * r) * CFrame.Angles(0, -(a + math.pi / 2) + 0.35, 0),
				Color = hex("4A1E8C"):Lerp(PINK, t), Material = Enum.Material.Neon, Transparency = 0.55 - 0.45 * t }, vm)
		end
	end
	vm.WorldPivot = PV
	vm:SetAttribute("SpinSpeed", 0.25)
	vm:SetAttribute("SpinMaxDist", 6000)
	game:GetService("CollectionService"):AddTag(vm, "SpinFX")
	vm.Parent = m
	lockGlow(m, w.c, w.r * 1.05, PINK)
	lockLabel(m, w.c, w.r * 0.8, w.r * 1.05, "WORMHOLE", "LEVEL 2 · COMING SOON")
	m.Parent = planets
end

-- 转场航线：月球门 → 木星门的三次贝塞尔，虚线；锁定时很淡
local route = Instance.new("Model")
route.Name = "TransferRoute"
route:SetAttribute("Locked", true)
local N = 44
for i = 0, N - 1 do
	local t0, t1 = (i + 0.2) / N, (i + 0.75) / N
	local p0, p1 = O.transfer(t0), O.transfer(t1)
	part({ Name = "RouteDash", Size = Vector3.new(0.5, 0.5, (p1 - p0).Magnitude), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), Color = hex("B9B0E6"), Material = Enum.Material.Neon, Transparency = 0.8 }, route)
end
route.Parent = planets
-- 12-03 逐颗发现：每颗星打上属性 RevealAt（= Orbits.REVEAL，玩家 MaxDest 至少多少才显示），客户端 FarSky 据此藏起来 / 淡入
for key, b in pairs(O.bodies) do
	local m = planets:FindFirstChild(key:sub(1, 1):upper() .. key:sub(2))
	if m then
		m:SetAttribute("RevealAt", b.revealAt)
		m:SetAttribute("Far", nil)
	end
end
local wm = planets:FindFirstChild("WormholeGate")
if wm then
	wm:SetAttribute("RevealAt", O.wormhole.revealAt)
	wm:SetAttribute("Far", nil)
end
local tr = planets:FindFirstChild("TransferRoute") -- 月球 → 木星旧航线虚线，跟木星一起出现
if tr then tr:SetAttribute("RevealAt", O.REVEAL.jupiter) end
-- 12-04 A8 星际尘带：沿 6 星航线（月球 → … → 海王星 → 虫洞）铺 3 条很淡的星尘带，从家园看像一条斜穿天空的旋臂。
-- 每条是一串面朝家园的柔光片（透明薄板 + 引擎 BackgroundGlow 贴花，边缘是软的；Neon 圆片试过，边缘太硬像一串气泡），
-- Catmull-Rom 穿过各星中心，放在星球后方 1.25–1.4 倍距离、按视线垂直方向错开；
-- 不打 RevealAt：一开始就有，只是天空纹理；常驻（Persistent）
do
	local dm = Instance.new("Model")
	dm.Name = "DustBands"
	local pts = {}
	for _, key in ipairs(O.order) do table.insert(pts, O.bodies[key].c) end
	table.insert(pts, O.wormhole.c)
	local function cr(i, u) -- Catmull-Rom，端点重复
		local p0, p1 = pts[math.max(1, i - 1)], pts[i]
		local p2, p3 = pts[math.min(#pts, i + 1)], pts[math.min(#pts, i + 2)]
		local u2, u3 = u * u, u * u * u
		return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 + (-p0 + 3 * p1 - 3 * p2 + p3) * u3)
	end
	local BANDS = {
		{ push = 1.25, off = 0.0, w = 1.0, col = hex("8E9BFF"), t = 0.93 },
		{ push = 1.32, off = 0.07, w = 0.75, col = hex("6FD3FF"), t = 0.95 },
		{ push = 1.4, off = -0.06, w = 0.85, col = hex("C59BFF"), t = 0.95 },
	}
	local PER = 9 -- 每段（相邻两星之间）几片
	for bi, bd in ipairs(BANDS) do
		local n = 0
		for i = 1, #pts - 1 do
			for j = 0, PER - 1 do
				local u = j / PER
				local p = cr(i, u)
				local a = cr(i, math.min(1, u + 0.05)) - p
				local toHome = (O.HOME - p).Unit
				local side = a.Magnitude > 1e-3 and a.Unit:Cross(toHome) or Vector3.xAxis
				side = side.Magnitude > 1e-3 and side.Unit or Vector3.xAxis
				local dist = (p - O.HOME).Magnitude
				local q = O.HOME + (p - O.HOME) * bd.push + side * dist * bd.off * math.sin(n * 0.7 + bi)
				local dq = (q - O.HOME).Magnitude
				local dia = math.min(2000, dq * 0.256 * bd.w * (0.8 + 0.4 * math.sin(n * 1.3 + bi * 2))) -- 零件上限 2048
				local sp = part({ Name = "Dust", Size = Vector3.new(dia, dia, 0.2), CFrame = CFrame.lookAt(q, O.HOME), Transparency = 1 }, dm)
				local dc = Instance.new("Decal")
				dc.Texture = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
				dc.Face = Enum.NormalId.Front
				dc.Color3 = bd.col
				dc.Transparency = 0.2 + (bd.t - 0.93 + 0.03 * math.sin(n * 2.1 + bi)) * 3
				dc.Parent = sp
				n += 1
			end
		end
	end
	dm.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	dm.Parent = planets
end
SH:Destroy()

planets.Parent = root
return "planets ok"
