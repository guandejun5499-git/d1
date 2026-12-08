--[[
	PartsT45 · 第 4–5 档部件精模（ReplicatedStorage.OrbitShared.PartsT45）—— M1，原画 A-D4 定稿（史诗 A 版 + 传说 B 版）
	BuildLib 末尾把 B.nose / B.tank / B.engine / B.fins 包了一层：tier ≥ 4 时转到这里，签名不变（第一个参数多传 B）。
	高度沿用第 3 档（鼻锥 3.4、燃料舱 8、发动机 3.4），组装舱和演出不用改。
	  史诗（第 4 档）：紫色实线能量环（每件 1–2 道，环上一颗亮点慢转）+ 紫色发光边；冷凝燃料舱挂太阳能翼板。
	  传说（第 5 档）：白金流线 + 背后日冕光轮（贴图）+ 星座连线；彩虹只在棱镜和光边（RainbowFX）。
	12-01 按原画重做（美术会话）：
	  · 能量环不用虚线方块，改成两段弯曲 Beam 拼的整圆（FaceCamera，任何角度都是实线），外面再叠一层宽的淡光。
	  · 贴图（art/textures，已上传）：流星斜纹 fx_epic_stripe（贴在套一层的锥面上）、日冕 fx_corona（BillboardGui，
	    永远正对镜头、往后推）、蜂窝喷口 fx_honeycomb、六边形光翼 fx_hexwing、星芒 fx_sparkle。
	  · Model:ScaleTo 会连 Beam 宽度 / 弯度、Billboard 尺寸、粒子一起缩放，飞行和组装舱缩放不用另外处理。
	  · BillboardGui 在屏幕上超过约 400 px 时引擎不画（贴得很近时日冕会消失），所以日冕尺寸控制在 7–8 格。
	每件发光件 ≤ 6、粒子发射器 ≤ 2；动画全部由客户端 RocketFX 驱动（SpinFX / PulseFX / RainbowFX）。
]]

local CS = game:GetService("CollectionService")
local V = Vector3.new
local NEON = Enum.Material.Neon
local hex = Color3.fromHex

local T = {}
T.C = {
	epic = hex("A45CFF"), epicHot = hex("E05CFF"), epicLight = hex("C78CFF"), frost = hex("D8ECFF"), ice = hex("CDEEFF"),
	gold = hex("FFD050"), goldDeep = hex("E0A42A"), orange = hex("FF9A2E"), cream = hex("FFF4C2"), plat = hex("F7F4EA"),
	flameGold = hex("FFB347"),
}
local C = T.C
local TEX = {
	stripe = "rbxassetid://111466956034844",
	corona = "rbxassetid://80024256334169",
	honeycomb = "rbxassetid://110208754533117",
	hexwing = "rbxassetid://134684515708398",
	sparkle = "rbxassetid://135224433702856",
}
local RAINBOW = { hex("FF5E7A"), hex("FF9A2E"), hex("FFD050"), hex("7CF29A"), hex("4FB8FF"), hex("6C7BFF"), hex("B46BFF") }

local function rainbow(p, off)
	p:SetAttribute("RainbowOffset", off or 0)
	CS:AddTag(p, "RainbowFX")
	return p
end

local function spinTag(model, pivot, speed)
	model.WorldPivot = pivot
	model:SetAttribute("SpinSpeed", speed)
	CS:AddTag(model, "SpinFX")
end

-- 透明挂点（Beam 的 Attachment / Billboard 都挂在它上面）
local function host(B, name, cf, parent)
	return B.deco(B.box(V(0.2, 0.2, 0.2), cf, { Name = name, Transparency = 1, CastShadow = false }, parent))
end

local function beam(a0, a1, props, parent)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Segments = props.Segments or 24
	b.Width0 = props.w0
	b.Width1 = props.w1 or props.w0
	b.CurveSize0 = props.c0 or 0
	b.CurveSize1 = props.c1 or 0
	b.Color = typeof(props.color) == "ColorSequence" and props.color or ColorSequence.new(props.color)
	b.Transparency = typeof(props.t) == "NumberSequence" and props.t or NumberSequence.new(props.t or 0)
	if props.tex then
		b.Texture = props.tex
		b.TextureMode = Enum.TextureMode.Stretch
	end
	b.Name = props.name or "Beam"
	b.Parent = parent
	return b
end

local function att(p, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = p
	return a
end

-- 实线能量环：cf = 环心，环在 cf 的 XZ 平面内，半径 r。两段三次贝塞尔（控制距离 4/3·r）拼成整圆。
-- glow = 外层淡光宽度倍数；node = 环上一颗亮点的转速（弧度/秒，0 / nil 不加）
local function ring(B, cf, r, color, w, parent, glow, node)
	local h = host(B, "EnergyRing", cf, parent)
	local a0 = att(h, CFrame.fromMatrix(V(r, 0, 0), Vector3.zAxis, Vector3.yAxis))
	local a1 = att(h, CFrame.fromMatrix(V(-r, 0, 0), -Vector3.zAxis, Vector3.yAxis))
	local k = r * 4 / 3
	for _, layer in ipairs({ { w, 0.05 }, glow and { w * glow, 0.72 } or false }) do
		if layer then
			beam(a0, a1, { w0 = layer[1], c0 = k, c1 = k, color = color, t = layer[2], name = "Ring" }, h)
			beam(a1, a0, { w0 = layer[1], c0 = k, c1 = k, color = color, t = layer[2], name = "Ring" }, h)
		end
	end
	if node and node ~= 0 then
		local nm = B.model("RingNode", parent)
		B.ball(w * 2.6, cf * CFrame.new(r, 0, 0), { Name = "Node", Color = Color3.new(1, 1, 1), Material = NEON, CastShadow = false }, nm)
		B.decoAll(nm)
		spinTag(nm, cf, node)
	end
	return h
end

-- 正对镜头的贴图光片（日冕 / 星芒）；back = 往镜头反方向推的距离（摆在部件背后）
local function billboard(B, name, cf, size, tex, parent, back, t)
	local h = host(B, name, cf, parent)
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = UDim2.fromScale(size, size)
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.StudsOffset = V(0, 0, -(back or 0))
	bb.Parent = h
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.Image = tex
	im.ImageTransparency = t or 0
	im.Parent = bb
	return h
end

-- 两面贴花的透明薄板：板面法线 = cf 的本地 X（Left / Right 两面）
local function decalBoard(B, name, cf, w, h, tex, parent)
	local p = B.deco(B.box(V(0.05, h, w), cf, { Name = name, Transparency = 1, CastShadow = false }, parent))
	for _, face in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
		local d = Instance.new("Decal")
		d.Face = face
		d.Texture = tex
		d.Parent = p
	end
	return p
end

-- 锥面上的点：直径 4 的圆锥网格 r(t) = 2·(1 − 0.925 t)
local function coneSurf(base, h, deg, t, out)
	local a = math.rad(deg)
	local d = V(math.sin(a), 0, math.cos(a))
	return (base * CFrame.new(d * (2 * (1 - 0.925 * t) + (out or 0.05)) + V(0, h * t, 0))).Position
end

-- 星座连线：一串点用细金线连起来，节点是小亮点
local function constellation(B, pts, parent)
	for i, p in ipairs(pts) do
		B.ball(0.24, CFrame.new(p), { Name = "Star", Color = C.cream, Material = NEON }, parent)
		if i > 1 then B.beamBetween(pts[i - 1], p, 0.07, 0.07, { Name = "StarLine", Color = C.gold, Material = NEON, Transparency = 0.2 }, parent) end
	end
end

-- 圆柱面上的点（半径 rr、角度 deg、高度 y）
local function cylSurf(cf, rr, deg, y)
	local a = math.rad(deg)
	return (cf * CFrame.new(math.sin(a) * rr, y, math.cos(a) * rr)).Position
end

-- 竖窗胶囊（方块 + 上下两个圆头），贴在燃料舱正面
local function capsule(B, cf, w, h, depth, props, parent)
	B.box(V(w, h - w, depth), cf, props, parent)
	for _, s in ipairs({ -1, 1 }) do
		B.discZ(w, depth, cf * CFrame.new(0, s * (h - w) / 2, 0), props, parent)
	end
end

local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	CS:AddTag(p, "PulseFX")
	return p
end

local function finish(B, m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and (d.Material == NEON or d.Name == "Star" or d.Name == "StarLine" or d.Transparency >= 1) then B.deco(d) end
	end
end

---------------------------------------------------------------- 鼻锥
function T.nose(B, tier, cf, parent)
	local m = B.model("Nose", parent)
	local H = B.NOSE_H[tier]
	B.cylAt(4.3, 0, 0.3, cf, { Name = "Collar", Color = tier == 5 and C.goldDeep or B.C.graphite }, m)
	local h = H - 0.3
	local base = cf * CFrame.new(0, 0.3, 0)
	if tier == 4 then
		-- 流星：白锥 + 紫色斜纹（贴图套锥）+ 两侧彗星小翼 + 尖端紫晶「流星核」+ 舷窗 + 底部一道斜紫能量环 + 头顶彗尾弧
		B.cone(4, h, base, { Name = "Shell", Color = B.C.white }, m)
		B.dome(4, h * 0.3, base, { Name = "Shoulder", Color = B.C.white }, m)
		local skin = B.cone(4.12, h + 0.06, base, { Name = "StripeSkin", Color = Color3.new(1, 1, 1), Transparency = 0.02, CastShadow = false }, m) -- 透明度 > 0 贴图的 alpha 才生效（= 0 时透明处画成黑色）
		skin.TextureID = TEX.stripe
		B.deco(skin)
		for _, s in ipairs({ -1, 1 }) do -- 彗星小翼：后掠楔形
			local a = s * math.pi / 2
			local d = V(math.sin(a), 0, math.cos(a))
			local p = d * 1.75 + V(0, 0.9, 0)
			B.wedge(V(0.18, 1.5, 1.1), cf * CFrame.lookAt(p, p - d), { Name = "Comet", Color = C.epic }, m)
		end
		local c = base * CFrame.new(0, h - 0.05, 0)
		local core = B.cone(0.85, 0.8, c, { Name = "StarCore", Color = C.epicHot, Material = NEON, Transparency = 0.05 }, m)
		B.cone(0.85, 0.4, c * CFrame.Angles(math.pi, 0, 0), { Name = "StarCore", Color = C.epicLight, Material = NEON, Transparency = 0.05 }, m)
		B.fx.sparkles(core, C.epicLight, 4, 0.3) -- 尖端拖出紫色彗尾光点
		billboard(B, "CoreGlint", c * CFrame.new(0, 0.35, 0), 1.6, TEX.sparkle, m)
		ring(B, cf * CFrame.new(0, H * 0.22, 0) * CFrame.Angles(math.rad(16), 0, 0), 2.6, C.epic, 0.2, m, 4, 0.8)
		-- 彗尾弧：从左翼尖越过鼻尖到右翼尖的一道淡紫弧线 + 四颗星芒（摆在背后一点）
		local arcH = host(B, "CometArc", cf * CFrame.new(0, 0, -0.6), m)
		local k = H * 1.25
		local p0, p3 = V(-2.8, 0.7, 0), V(2.8, 0.7, 0)
		local u0 = att(arcH, CFrame.fromMatrix(p0, Vector3.yAxis, Vector3.xAxis))
		local u1 = att(arcH, CFrame.fromMatrix(p3, -Vector3.yAxis, Vector3.xAxis))
		beam(u0, u1, { w0 = 0.12, c0 = k, c1 = k, color = C.epicLight, t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 0.85) }), name = "Trail" }, arcH)
		for _, tt in ipairs({ 0.2, 0.38, 0.62, 0.8 }) do
			local q = (1 - tt) ^ 3 * p0 + 3 * (1 - tt) ^ 2 * tt * (p0 + V(0, k, 0)) + 3 * (1 - tt) * tt ^ 2 * (p3 + V(0, k, 0)) + tt ^ 3 * p3
			billboard(B, "TrailStar", cf * CFrame.new(q.X, q.Y, -0.6), 0.75, TEX.sparkle, m)
		end
		local y = 0.85
		local r = 2 * (1 - 0.925 * y / h)
		local pc = base * CFrame.new(0, y, r - 0.1) * CFrame.Angles(-math.atan(1.85 / h), 0, 0)
		B.discZ(1.25, 0.36, pc, { Name = "PortholeRim", Color = B.C.graphite }, m)
		B.discZ(0.9, 0.42, pc, { Name = "Porthole", Color = B.C.porthole, Material = NEON, Transparency = 0.15 }, m)
	else
		-- 王冠：白金流线锥 + 金色锥尖 + 悬浮冠环（尖齿 + 宝石）+ 底部彩虹光边 + 星座连线 + 尖端星芒 + 背后日冕光轮
		B.cylAt(4.25, 0.3, 0.16, cf, { Name = "RainbowEdge", Color = C.gold, Material = NEON, Transparency = 0.1 }, m)
		rainbow(m:FindFirstChild("RainbowEdge"), 0)
		B.cone(4, h, base, { Name = "Shell", Color = C.plat }, m)
		B.dome(4, h * 0.36, base, { Name = "Shoulder", Color = C.plat }, m)
		local t0 = 0.6
		local rTip = 2 * (1 - 0.925 * t0) + 0.05
		B.cone(rTip * 2, 1.85 * rTip + 0.02, base * CFrame.new(0, h * t0, 0), { Name = "GoldTip", Color = C.gold }, m)
		local tl = B.ball(0.36, cf * CFrame.new(0, H + 0.15, 0), { Name = "TipStar", Color = Color3.new(1, 1, 1), Material = NEON }, m)
		B.fx.sparkles(tl, C.cream, 3, 0.4)
		billboard(B, "TipGlint", cf * CFrame.new(0, H + 0.2, 0), 2.4, TEX.sparkle, m)
		-- 悬浮冠环（子 Model，慢转）：实心金带 + 6 尖齿 + 6 宝石
		local crown = B.model("Crown", m)
		local cy = h * 0.42 + 0.3
		B.segRing(cf * CFrame.new(0, cy, 0), 2.35, 20, 0.85, 0.24, 0.24, { Name = "CrownBand", Color = C.gold }, crown)
		for i = 0, 5 do
			local a = math.rad(i * 60)
			local p = cf * CFrame.new(math.sin(a) * 2.35, cy + 0.1, math.cos(a) * 2.35)
			B.cone(0.36, 0.55, p, { Name = "CrownSpike", Color = C.gold }, crown)
			local g = a + math.pi / 6 -- 宝石嵌在两根尖齿之间的冠带外侧
			B.ball(0.32, cf * CFrame.new(math.sin(g) * 2.47, cy, math.cos(g) * 2.47), { Name = "Gem", Color = (i % 2 == 0) and hex("FF5E7A") or hex("4FB8FF"), Material = Enum.Material.Glass }, crown)
		end
		ring(B, cf * CFrame.new(0, cy, 0), 2.38, C.cream, 0.06, crown, 5)
		spinTag(crown, cf * CFrame.new(0, cy, 0), 0.5)
		constellation(B, { coneSurf(base, h, -25, 0.08), coneSurf(base, h, -2, 0.24), coneSurf(base, h, 22, 0.12), coneSurf(base, h, 44, 0.3) }, m)
		billboard(B, "Corona", cf * CFrame.new(0, H * 0.48, 0), 8, TEX.corona, m, 2.4, 0.05)
	end
	finish(B, m)
	m:SetAttribute("Height", H)
	return m
end

---------------------------------------------------------------- 燃料舱
function T.tank(B, tier, cf, homeColor, parent, deco)
	local m = B.model("Tank", parent)
	local H = B.TANK_H[tier]
	local body = tier == 5 and C.plat or B.C.white
	local trim = tier == 5 and C.goldDeep or B.C.graphite
	B.cylAt(4.3, 0, 0.35, cf, { Name = "Cap", Color = trim }, m)
	B.cylAt(4.12, 0.35, 0.15, cf, { Name = "Bevel", Color = tier == 5 and C.gold or B.C.graphite2 }, m)
	B.cylAt(4.12, H - 0.5, 0.15, cf, { Name = "Bevel", Color = tier == 5 and C.gold or B.C.graphite2 }, m)
	B.cylAt(4.4, H - 0.35, 0.35, cf, { Name = "InterfaceRing", Color = trim }, m)
	-- 第 4–5 档不挂家园色带（原画没有；家园色在发射台 / 支架上认）
	if tier == 4 then
		-- 冷凝：白色舱体 + 上下两道霜白冷凝带 + 胶囊竖窗紫色燃料 + 两侧太阳能翼板 + 底部冷雾 + 两道紫色能量环
		B.cylAt(4, 0.5, H - 1.0, cf, { Name = "Body", Color = body }, m)
		for _, y in ipairs({ 0.5, H - 1.35 }) do
			B.cylAt(4.14, y, 0.85, cf, { Name = "FrostBand", Color = C.ice, Material = Enum.Material.Glacier }, m)
			for _, e in ipairs({ y, y + 0.79 }) do
				B.cylAt(4.18, e, 0.06, cf, { Name = "FrostEdge", Color = Color3.new(1, 1, 1), Material = NEON, Transparency = 0.35 }, m)
			end
		end
		local w = cf * CFrame.new(0, H * 0.47, 2.04) -- 窗框凸出舱面
		capsule(B, w, 1.25, H * 0.44, 0.28, { Name = "WindowFrame", Color = B.C.graphite }, m)
		capsule(B, w * CFrame.new(0, 0, 0.04), 0.92, H * 0.4, 0.28, { Name = "Window", Color = C.frost, Material = Enum.Material.Glass, Transparency = 0.25 }, m)
		local fh = H * 0.3
		local fuelCF = w * CFrame.new(0, -H * 0.05, 0.08)
		capsule(B, fuelCF, 0.62, fh, 0.28, { Name = "Fuel", Color = C.epicHot, Material = NEON, Transparency = 0.1 }, m)
		for _, f in ipairs(m:GetChildren()) do if f.Name == "Fuel" then pulse(f, 0.05, 0.3, 2) end end
		for i, q in ipairs({ { -0.1, -0.6 }, { 0.12, 0.2 }, { -0.05, 0.9 } }) do -- 燃料里的气泡
			B.ball(0.16 + i * 0.03, fuelCF * CFrame.new(q[1], q[2], 0.16), { Name = "Bubble", Color = Color3.new(1, 1, 1), Material = NEON, Transparency = 0.2 }, m)
		end
		B.fx.solarWing(cf * CFrame.new(0, H * 0.74, 0), 1, m)
		B.fx.solarWing(cf * CFrame.new(0, H * 0.74, 0), -1, m)
		local mist = B.cylAt(3.6, 0.05, 0.2, cf, { Name = "MistSource", Color = C.frost, Transparency = 1 }, m)
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "ColdMist"
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Color = ColorSequence.new(C.frost)
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		pe.Size = NumberSequence.new(0.9, 2.4)
		pe.Lifetime = NumberRange.new(1.2, 2.2)
		pe.Speed = NumberRange.new(0.3, 0.8)
		pe.Acceleration = V(0, -0.6, 0)
		pe.Rate = 6
		pe.LightInfluence = 0.3
		pe.Parent = mist
		ring(B, cf * CFrame.new(0, H * 0.3, 0) * CFrame.Angles(math.rad(-8), 0, 0), 2.6, C.epic, 0.16, m, 3.5, 0.7)
		ring(B, cf * CFrame.new(0, H * 0.68, 0) * CFrame.Angles(math.rad(8), 0, 0), 2.6, C.epicLight, 0.16, m, 3.5, -0.7)
	else
		-- 反物质：舱体上下分开，中间悬一颗日核 + 三道金色陀螺环 + 光柱连通上下舱 + 星座刻纹 + 背后日冕光轮
		local gap0, gap1 = H * 0.4, H * 0.6
		B.cylAt(4, 0.5, gap0 - 0.5, cf, { Name = "Body", Color = body }, m)
		B.cylAt(4, gap1, H - 0.5 - gap1, cf, { Name = "Body", Color = body }, m)
		for _, y in ipairs({ gap0 - 0.3, gap1 }) do
			B.cylAt(4.25, y, 0.3, cf, { Name = "GoldRim", Color = C.gold }, m)
			local e = B.cylAt(4.3, y < H / 2 and y - 0.12 or y + 0.34, 0.08, cf, { Name = "RainbowEdge", Color = C.gold, Material = NEON }, m) -- 贴在金圈外侧（不露顶面）
			rainbow(e, y * 0.05)
		end
		B.cylAt(0.8, gap0, gap1 - gap0, cf, { Name = "LightPillar", Color = C.cream, Material = NEON, Transparency = 0.5 }, m)
		local cc = cf * CFrame.new(0, H / 2, 0)
		local core = B.ball(1.5, cc, { Name = "SunCore", Color = C.gold, Material = NEON }, m)
		pulse(core, 0, 0.25, 2.5)
		B.ball(2.1, cc, { Name = "SunHalo", Color = C.orange, Material = NEON, Transparency = 0.8, CastShadow = false }, m)
		B.fx.sparkles(core, C.cream, 3, 0.35)
		for i, a in ipairs({ { 18, 0 }, { -22, 60 }, { 26, 120 } }) do -- 三道陀螺环（各自倾斜，都在上下舱之间的空当里）
			ring(B, cc * CFrame.Angles(0, math.rad(a[2]), 0) * CFrame.Angles(math.rad(a[1]), 0, 0), 1.85, C.gold, 0.08, m, 3, i == 1 and 1.2 or nil)
		end
		billboard(B, "Corona", cc, 7.5, TEX.corona, m, 2.4, 0.15)
		constellation(B, { cylSurf(cf, 2.06, -25, 1.3), cylSurf(cf, 2.06, 0, 2.2), cylSurf(cf, 2.06, 20, 1.6), cylSurf(cf, 2.06, 40, 2.6) }, m)
		constellation(B, { cylSurf(cf, 2.06, -35, H - 2.6), cylSurf(cf, 2.06, -10, H - 1.7), cylSurf(cf, 2.06, 15, H - 2.3), cylSurf(cf, 2.06, 35, H - 1.5) }, m)
	end
	finish(B, m)
	m:SetAttribute("Height", H)
	return m
end

---------------------------------------------------------------- 发动机
function T.engine(B, tier, cf, parent)
	local m = B.model("Engine", parent)
	local H = B.ENGINE_H[tier]
	local shell = tier == 5 and C.plat or B.C.white
	B.cylAt(4, 1.9, H - 2.25, cf, { Name = "Body", Color = shell }, m)
	B.cylAt(4.4, H - 0.35, 0.35, cf, { Name = "InterfaceRing", Color = tier == 5 and C.goldDeep or B.C.graphite }, m)
	if tier == 4 then
		-- 离子：白色机匣 + 两道紫色线圈 + 一圈黑色散热窗 + 外扩深色裙 + 宽口扁喷管（蜂窝格栅）+ 直筒紫色离子束
		B.cylAt(3.9, 1.5, 0.4, cf, { Name = "VentBand", Color = B.C.white }, m)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			local p = V(math.sin(a) * 1.93, 1.7, math.cos(a) * 1.93)
			B.box(V(0.34, 0.22, 0.1), cf * CFrame.lookAt(p, p + V(math.sin(a), 0, math.cos(a))), { Name = "Vent", Color = B.C.graphite3 }, m)
		end
		for _, y in ipairs({ 2.15, 2.6 }) do B.cylAt(4.14, y, 0.16, cf, { Name = "Coil", Color = C.epic, Material = NEON, Transparency = 0.1 }, m) end
		B.cone(4.4, 3.2, cf * CFrame.new(0, 0.2, 0), { Name = "Skirt", Color = B.C.graphite }, m) -- 外扩裙：只露出 0.2–1.5 这段，锥尖正好到顶面
		B.cylAt(4.5, 0.05, 0.18, cf, { Name = "NozzleLip", Color = B.C.graphite2 }, m)
		B.cylAt(4.1, 0.0, 0.08, cf, { Name = "NozzlePlate", Color = hex("2A1846") }, m)
		local hc = B.deco(B.box(V(2.9, 0.05, 2.9), cf * CFrame.new(0, -0.03, 0), { Name = "Honeycomb", Transparency = 1, CastShadow = false }, m))
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Bottom
		d.Texture = TEX.honeycomb
		d.Parent = hc
		-- 离子束：两层 Beam（外层宽、淡；内层亮芯），往下渐隐
		local bh = host(B, "IonBeam", cf * CFrame.new(0, -0.05, 0), m)
		local b0 = att(bh, CFrame.new())
		local b1 = att(bh, CFrame.new(0, -5.5, 0))
		local fadeOut = function(t0) return NumberSequence.new({ NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(0.7, (1 + t0) / 2), NumberSequenceKeypoint.new(1, 1) }) end
		beam(b0, b1, { w0 = 3.6, w1 = 3.2, color = C.epicHot, t = fadeOut(0.5), name = "Outer" }, bh)
		beam(b0, b1, { w0 = 1.6, w1 = 1.2, color = ColorSequence.new(hex("FFE6FF"), C.epicLight), t = fadeOut(0.25), name = "Core" }, bh)
		local sp = B.deco(B.box(V(2.8, 3.6, 2.8), cf * CFrame.new(0, -2, 0), { Name = "IonSparks", Transparency = 1, CastShadow = false }, m))
		B.fx.sparkles(sp, C.epicLight, 8, 0.25) -- 束里的离子光点
		ring(B, cf * CFrame.new(0, 1.0, 0), 2.45, C.epic, 0.16, m, 3.5, 1.1)
	else
		-- 曲率：白金机匣 + 星座刻纹 + 金带 + 金色外扩喷口和侧鳍 + 喷口一块棱镜 + 金核尾焰 + 彩虹分光 + 背后日冕光轮
		B.cylAt(3.2, 1.1, 0.5, cf, { Name = "Housing", Color = C.goldDeep }, m)
		B.cylAt(3.8, 1.6, 0.3, cf, { Name = "Housing", Color = C.gold }, m)
		B.cone(3.3, 2.7, cf, { Name = "Nozzle", Color = C.gold }, m)
		local re = B.cylAt(3.36, 0, 0.12, cf, { Name = "RainbowEdge", Color = C.gold, Material = NEON }, m)
		rainbow(re, 0.3)
		B.cylAt(4.14, 2.25, 0.22, cf, { Name = "GoldBand", Color = C.gold }, m)
		for _, s in ipairs({ -1, 1 }) do -- 金色侧鳍
			local dd = V(s, 0, 0)
			local p = dd * 2.15 + V(0, 2.0, 0)
			B.wedge(V(0.24, 1.6, 1.1), cf * CFrame.lookAt(p, p - dd), { Name = "SideFin", Color = C.gold }, m)
		end
		local prism = B.cone(1.4, 1.2, cf * CFrame.new(0, -0.05, 0) * CFrame.Angles(math.pi, 0, 0), { Name = "Prism", Color = Color3.new(1, 1, 1), Material = Enum.Material.Glass, Transparency = 0.15 }, m)
		B.cone(1.4, 0.45, cf * CFrame.new(0, -0.05, 0), { Name = "Prism", Color = Color3.new(1, 1, 1), Material = Enum.Material.Glass, Transparency = 0.15 }, m)
		B.fx.sparkles(prism, C.orange, 5, 0.3) -- 金核火星
		-- 尾焰：金核（倒锥）+ 七色分光（扇形 Beam）
		local fl = B.cone(1.1, 2.6, cf * CFrame.new(0, -1.1, 0) * CFrame.Angles(math.pi, 0, 0), { Name = "FlameCore", Color = C.flameGold, Material = NEON, Transparency = 0.2, CastShadow = false }, m)
		pulse(fl, 0.15, 0.2, 6)
		local fh = host(B, "RainbowFan", cf * CFrame.new(0, -1.0, 0), m)
		local f0 = att(fh, CFrame.new())
		for i, col in ipairs(RAINBOW) do
			local x = (i - 4) * 0.62
			local f1 = att(fh, CFrame.new(x, -5.2, 0))
			beam(f0, f1, { w0 = 0.12, w1 = 0.36, color = col, t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.95) }), name = "Ray" }, fh)
		end
		constellation(B, { cylSurf(cf, 2.06, -30, 2.6), cylSurf(cf, 2.06, -8, 2.85), cylSurf(cf, 2.06, 14, 2.55), cylSurf(cf, 2.06, 34, 2.8) }, m)
		billboard(B, "Corona", cf * CFrame.new(0, 1.9, 0), 7, TEX.corona, m, 2.4, 0.15)
	end
	finish(B, m)
	m:SetAttribute("Height", H)
	return m
end

---------------------------------------------------------------- 尾翼（cf = 燃料舱底面中心，4 片 45° 分布）
function T.fins(B, tier, cf, parent)
	local m = B.model("Fins", parent)
	local function fin(i, deg, scale)
		local a = math.rad(deg)
		local d = V(math.sin(a), 0, math.cos(a))
		local function at(radial, y)
			local p = d * radial + V(0, y, 0)
			return cf * CFrame.lookAt(p, p + d)
		end
		if tier == 4 then
			-- 鳍刃：深石墨刀形尾翼（后掠）+ 前缘紫色发光刃口（刃口流光：呼吸）
			local s = scale or 1
			B.box(V(0.45, 3.4 * s, 0.4), at(2.15, 0.6 * s), { Name = "Root", Color = B.C.graphite }, m)
			B.box(V(0.3, 1.2 * s, 2.3 * s), at(2.15 + 1.25 * s, -0.6 * s), { Name = "Blade", Color = B.C.graphite3 }, m)
			B.wedge(V(0.3, 3.4 * s, 2.3 * s), at(2.15 + 1.25 * s, 1.7 * s), { Name = "Blade", Color = B.C.graphite3 }, m)
			local e1 = B.box(V(0.34, 1.3 * s, 0.14), at(2.15 + 2.43 * s, -0.55 * s), { Name = "EdgeGlow", Color = C.epicHot, Material = NEON, Transparency = 0.1 }, m)
			local e2 = B.beamBetween((at(2.15 + 2.43 * s, 0.05 * s)).Position, (at(2.35, 3.35 * s)).Position, 0.12, 0.34, { Name = "EdgeGlow", Color = C.epic, Material = NEON, Transparency = 0.1 }, m)
			pulse(e1, 0.05, 0.4, 2.4 + i * 0.3)
			pulse(e2, 0.05, 0.4, 2.4 + i * 0.3)
		else
			-- 星翼：六边形半透明硬光翼（贴图：金框 + 彩虹内边 + 星座 + 翼尖星芒）+ 金色翼根
			B.box(V(0.4, 2.6, 0.5), at(2.15, 0.9), { Name = "Root", Color = C.goldDeep }, m)
			B.box(V(0.16, 0.2, 1.4), at(2.75, 0.9), { Name = "Spar", Color = C.gold }, m)
			decalBoard(B, "HexWing", at(3.75, 0.9), 3.2, 3.2, TEX.hexwing, m)
			local glow = B.box(V(0.04, 2.3, 2.3), at(3.75, 0.9), { Name = "WingGlow", Color = C.cream, Material = NEON, Transparency = 0.85, CastShadow = false }, m)
			pulse(glow, 0.82, 0.12, 1.6 + i * 0.2) -- 翼面呼吸
			billboard(B, "WingGlint", at(3.75 + 1.45, 0.9 + 0.8), 0.9, TEX.sparkle, m)
		end
	end
	for i = 0, 3 do fin(i, 45 + 90 * i) end
	if tier == 4 then
		fin(4, 0, 0.52) -- 中间一片腹鳍（正面，小一号，刃口不碰燃料舱竖窗）
		ring(B, cf * CFrame.new(0, 0.55, 0), 2.45, C.epic, 0.14, m, 3.5, 0.9) -- 根部能量环
	end
	finish(B, m)
	return m
end

return T
