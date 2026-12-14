--[[
	PartsSets · 星球套装外观件（ReplicatedStorage.OrbitShared.PartsSets）—— M-G1 第一期，原画 A-G1 v4 定稿
	外观层：只换外观，不改性能；套在任意档位（1–5）的部件上，堆叠高度沿用底下那件档位的高度
	（B.NOSE_H / TANK_H / ENGINE_H），接口环 4.4、尾翼挂点和展幅与普通部件一致，组装 / 回收 / 坠毁演出不用改。
	  火星 · 赤沙（精英）：火山口鼻锥、黑曜晶柱舱（B 版）、三联火山喷口、熔岩舌尾翼
	  木星 · 风暴（史诗）：雷云鼻锥、等离子球舱（B 版）、风暴巨口发动机、闪电尾翼
	入口：PS.build(B, slot, set, tier, cf, parent, homeColor) → Model（名字 Nose / Tank / Engine / Fins，
	  属性 Height = 档位高度、Skin = set）。BuildLib 的 B.rocket 在 eq.skin[slot] 有值时转到这里；
	  RocketKit.build 在 4 件同套时换专属尾焰（RocketKit.FLAME_SET）。
	材质：火星 Basalt / Slate / Glass（黑曜石），木星 SmoothPlastic / Metal / Glass；发光一律 Neon。
	贴图（art/textures/rocket_sets，上传后 ID 填进 TEX）：tx_lava_crust 冷却层、tx_lava_crack 熔岩裂纹、
	  tx_jup_bands 云带、fx_bolt 闪电光束；现有 fx_swirl_red 气旋。
	截顶锥（火山体、喷口、喇叭口）用 ReplicatedStorage.RocketAssets 的 SetFrustum46 / SetFrustum72
	  （CSG 模板，上下半径比 0.46 / 0.72，studio/world/21_set_templates.lua 生成）。
	特效：熔岩河 / 熔岩脉 / 电弧 / 电丝用 Beam（发光、贴图滚动）；ViewportFrame 不画 Beam，所以表面同时贴发光裂纹贴图，
	  卡片里也看得出熔岩和云带；闪电另用发光折线细条（zigzag），卡片里也看得见。
	第二期土星 / 天王星 / 海王星（原画 A-G4 定稿）在 PartsSets2、星鲲号（限定，A-G5）在 PartsSets3，入口前注册进来，入口不变。
	12-10 用户细节反馈后加强了特效（发动机 4 个发射器、发光件 ≤ 9），不再卡原画的 ≤ 6 / ≤ 2；动画交给客户端 RocketFX（SpinFX / PulseFX）。
]]

local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local V = Vector3.new
local hex = Color3.fromHex
local M = Enum.Material

local PS = {}
PS.SETS = { "mars", "jupiter" }
PS.NAMES = {
	mars = { set = "Mars · Red Sands", nose = "Volcano Nose", tank = "Obsidian Pillar Tank", engine = "Triple Volcano Engine", fins = "Lava Tongue Fins" },
	jupiter = { set = "Jupiter · Storm", nose = "Thundercloud Nose", tank = "Plasma Orb Tank", engine = "Storm Maw Engine", fins = "Lightning Fins" },
}
PS.TIER = { mars = 3, jupiter = 4 } -- 品级（边框色）：精英 / 史诗

PS.TEX = {
	crust = "rbxassetid://114813995583016", -- tx_lava_crust
	crack = "rbxassetid://86029731996929", -- tx_lava_crack2（第二版：稀疏断续的主裂纹）
	bands = "rbxassetid://122542888736686", -- tx_jup_bands2_v（第二版宽柔云带，转 90°：圆柱侧面 U 轴朝上）
	bandsFlat = "rbxassetid://135951792430060", -- tx_jup_bands2（原方向：尾翼 ±X 面 V 轴朝上）
	bolt = "rbxassetid://137678298334846", -- fx_bolt
	swirl = "rbxassetid://123854426881653", -- fx_swirl_red（现有）
	glow = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png",
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	spark = "rbxasset://textures/particles/sparkles_main.dds",
}
local TEX = PS.TEX
local function has(id) return id and id ~= "" and id ~= "rbxassetid://0" end

PS.C = {
	-- 火星 · 赤沙
	basalt = hex("2E1712"), basaltDark = hex("1E0F0C"), slate = hex("3A2620"), obsidian = hex("140A0C"),
	lava = hex("FF5A1F"), lavaHot = hex("FFB347"), lavaCore = hex("FFE9A8"), smoke = hex("4A3A3C"),
	-- 木星 · 风暴
	cream = hex("EBC88A"), light = hex("F7E2B4"), tan = hex("C98A4A"), brown = hex("7A4A26"), spot = hex("D9583A"),
	lilac = hex("CBBEDD"), dusk = hex("9F8FBF"), plasma = hex("5B3FC4"), bolt = hex("C9F2FF"), metal = hex("B9B2A6"),
}
local C = PS.C

------------------------------------------------------------------ 工具
local function tag(inst, name) CS:AddTag(inst, name) return inst end

local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	return tag(p, "PulseFX")
end

local function spin(model, pivot, speed)
	model.WorldPivot = pivot
	model:SetAttribute("SpinSpeed", speed)
	return tag(model, "SpinFX")
end

local function glowPart(B, p)
	p.Material = M.Neon
	p.CastShadow = false
	return B.deco(p)
end

-- 透明挂点
local function host(B, name, cf, parent)
	return B.deco(B.box(V(0.2, 0.2, 0.2), cf, { Name = name, Transparency = 1, CastShadow = false }, parent))
end

local function att(p, worldPos, name)
	local a = Instance.new("Attachment")
	a.Name = name or "A"
	a.Parent = p
	a.WorldPosition = worldPos
	return a
end

-- 发光 Beam：贴图沿长度滚动（TextureSpeed），FaceCamera
local function beam(a0, a1, o, parent)
	local b = Instance.new("Beam")
	b.Name = o.name or "Beam"
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.FaceCamera = o.face ~= false
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Segments = o.seg or 12
	b.Width0 = o.w0
	b.Width1 = o.w1 or o.w0
	b.CurveSize0 = o.c0 or 0
	b.CurveSize1 = o.c1 or 0
	b.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	b.Transparency = typeof(o.t) == "NumberSequence" and o.t or NumberSequence.new(o.t or 0)
	if o.tex and has(o.tex) then
		b.Texture = o.tex
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = o.texLen or 2
		b.TextureSpeed = o.speed or 0.5
	end
	b.Parent = parent
	return b
end

-- 两点间发光脉（熔岩河 / 电弧）：自带挂点；c 为弯曲方向（世界向量 × 大小），可为 nil
local function vein(B, hostPart, p0, p1, o)
	local a0 = att(hostPart, p0, "V0")
	local a1 = att(hostPart, p1, "V1")
	if o.bend then
		-- CurveSize 沿挂点的本地 X：把两个挂点的 X 轴转到弯曲方向
		local dir = o.bend.Unit
		for _, a in ipairs({ a0, a1 }) do
			a.WorldCFrame = CFrame.fromMatrix(a.WorldPosition, dir, (p1 - p0).Unit:Cross(dir).Magnitude > 0.01 and (p1 - p0).Unit:Cross(dir).Unit or Vector3.zAxis)
		end
		o.c0 = o.bend.Magnitude
		o.c1 = -o.bend.Magnitude * (o.back or 0)
	end
	return beam(a0, a1, o, hostPart)
end

-- 贴图（Texture，多面）
local function texture(p, id, faces, studs, transp, color)
	if not has(id) then return end
	for _, f in ipairs(faces) do
		local t = Instance.new("Texture")
		t.Name = "Skin"
		t.Texture = id
		t.Face = f
		t.StudsPerTileU = studs
		t.StudsPerTileV = studs
		t.Transparency = transp or 0
		if color then t.Color3 = color end
		t.Parent = p
	end
end
local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
local FSIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Top, Enum.NormalId.Bottom } -- 截顶锥模板躺着建（本地 X 朝上）
local ALL = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

local function emitter(p, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = o.name or "FX"
	pe.Texture = o.tex
	pe.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	pe.LightEmission = o.light or 1
	pe.LightInfluence = o.influence or 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1], o.speed[2])
	pe.SpreadAngle = Vector2.new(o.spread or 20, o.spread or 20)
	pe.Acceleration = o.acc or Vector3.zero
	pe.Drag = o.drag or 0
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.Size = typeof(o.size) == "NumberSequence" and o.size or NumberSequence.new(o.size)
	pe.Transparency = typeof(o.t) == "NumberSequence" and o.t or NumberSequence.new(o.t or 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-(o.rot or 40), o.rot or 40)
	pe.LockedToPart = o.locked or false
	pe.ZOffset = o.z or 0
	if o.shape then
		pe.Shape = o.shape
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	pe.Parent = p
	return pe
end

local function light(p, color, brightness, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = false
	l.Parent = p
	return l
end

local function seq(...)
	local a = { ... }
	local kp = {}
	for i = 1, #a, 2 do table.insert(kp, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
	return ColorSequence.new(kp)
end
local function nseq(...)
	local a = { ... }
	local kp = {}
	for i = 1, #a, 2 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(kp)
end

-- 椭球（SpecialMesh 球体随零件尺寸拉伸）：size = 三个方向的直径
local function ellipsoid(B, size, cf, props, parent)
	local p = B.box(size, cf, props, parent)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end

-- 折线闪电（发光细条，ViewportFrame 里也看得见）：pts = 世界坐标点列；flicker = PulseFX 闪烁速度
local function zigzag(B, pts, w, color, parent, flicker)
	for j = 1, #pts - 1 do
		local p = glowPart(B, B.beamBetween(pts[j], pts[j + 1], w, w, { Name = "Bolt", Color = color }, parent))
		if flicker then pulse(p, 0, 0.55, flicker + j) end
	end
end

-- 截顶锥：cf = 底面中心，rb 底半径（模板定好上下比），h 高；invert = 宽口朝下（发动机喷口）
local function frustum(B, key, rb, h, cf, props, parent)
	local assets = RS:WaitForChild("RocketAssets")
	local t = assets:FindFirstChild("SetFrustum" .. key)
	local p
	if t then
		p = t:Clone()
		-- 模板沿用圆柱的轴向：本地 X = 竖直（窄口在 +X）
		p.Size = V(h, rb * 2, rb * 2)
		p.CFrame = cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		pcall(function() p.UsePartColor = true end)
		p.Anchored = true
		for k, v in pairs(props) do p[k] = v end
		p.Parent = parent
	else -- 模板缺失时退回圆锥（只为不报错）
		p = B.cone(rb * 2, h, cf, props, parent)
	end
	return p
end
PS.RATIO = { ["46"] = 0.46, ["72"] = 0.72 }

-- 尾翼轮廓（翼面平面内：x = 离轴半径，y = 相对燃料舱底面高度）：外缘 / 内缘两条折线，点数相同、最后一点 = 翼尖。
-- 21_set_templates.lua 按它拼三角楔块再 CSG 合成一片翼（RocketAssets.SetFin_<set>），这里的描边 / 熔岩脉也沿它走。
-- 展幅 ≤ 9.5（翼尖半径 ≤ 4.75），翼根贴燃料舱（半径 2）。
PS.FIN = {
	mars = { -- 熔岩舌：从肩部弯出、往下垂，根部厚、翼尖细
		outer = { { 2.0, 3.35 }, { 2.9, 3.25 }, { 3.75, 2.85 }, { 4.4, 2.05 }, { 4.7, 1.0 }, { 4.75, -0.1 }, { 4.68, -0.95 }, { 4.5, -1.35 } },
		inner = { { 2.0, 2.15 }, { 2.75, 2.2 }, { 3.35, 1.9 }, { 3.8, 1.3 }, { 4.05, 0.5 }, { 4.15, -0.3 }, { 4.28, -0.95 }, { 4.5, -1.35 } },
		thick = 0.42,
	},
	jupiter = { -- 闪电：三折之字
		outer = { { 2.0, 3.5 }, { 4.55, 2.55 }, { 3.8, 1.25 }, { 4.75, -1.35 } },
		inner = { { 2.0, 2.3 }, { 3.8, 2.0 }, { 3.0, 0.7 }, { 4.75, -1.35 } },
		thick = 0.34,
	},
}

-- 一片翼：有模板就克隆（1 个零件），没有就退回逐段方块；frame = 翼面坐标系（X 外、Y 上、Z 翼厚）
local function finPlate(B, set, frame, props, parent)
	local t = RS:WaitForChild("RocketAssets"):FindFirstChild("SetFin_" .. set)
	if t then
		local p = t:Clone()
		p.CFrame = frame * t:GetAttribute("Origin")
		pcall(function() p.UsePartColor = true end)
		p.Anchored = true
		for k, v in pairs(props) do p[k] = v end
		p.Parent = parent
		return p
	end
	local F = PS.FIN[set]
	local last
	for j = 1, #F.outer - 1 do
		local a = (F.outer[j][1] + F.inner[j][1]) / 2
		local b = (F.outer[j][2] + F.inner[j][2]) / 2
		local c = (F.outer[j + 1][1] + F.inner[j + 1][1]) / 2
		local d = (F.outer[j + 1][2] + F.inner[j + 1][2]) / 2
		local p0, p1 = frame * V(a, b, 0), frame * V(c, d, 0)
		last = B.beamBetween(p0, p1, F.thick, 0.8, props, parent)
	end
	return last
end
PS.finFrame = function(cf, d) return cf * CFrame.fromMatrix(Vector3.zero, d, V(0, 1, 0), d:Cross(V(0, 1, 0))) end

-- 截顶锥面上的点（deg 方位角，t 0–1 高度比例，out 外推）
local function fsurf(cf, rb, rt, h, deg, t, out)
	local a = math.rad(deg)
	local r = rb + (rt - rb) * t + (out or 0.04)
	return (cf * CFrame.new(math.sin(a) * r, h * t, math.cos(a) * r)).Position
end

local function finish(B, m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			B.deco(d)
		end
	end
end

------------------------------------------------------------------ 火星 · 赤沙
local MARS = {}

-- 火山口鼻锥（照原画 A-G1）：玄武岩火山体，口沿一圈发光熔岩环、口里平的熔岩池（外橙内黄），
-- 山坡上几道锯齿形熔岩裂纹从口沿往下劈（贴着山体表面的发光细条：外层橙、内芯亮黄，带分叉），底座一圈橙边；口上黑烟 + 火星 + 橙色点光
local function surfN(base, rb, rt, h, deg)
	local a = math.rad(deg)
	return base:VectorToWorldSpace((V(math.sin(a), 0, math.cos(a)) * h + V(0, rb - rt, 0)).Unit)
end
-- 一道熔岩裂纹：path = { { 方位角, 高度比例 }, … }（口沿 → 山脚），w = 起点宽度（往下渐细）
local function lavaCrack(B, base, rb, rt, h, path, w, m)
	for j = 1, #path - 1 do
		local a0, a1 = path[j], path[j + 1]
		local p0, p1 = fsurf(base, rb, rt, h, a0[1], a0[2], 0), fsurf(base, rb, rt, h, a1[1], a1[2], 0)
		local n = surfN(base, rb, rt, h, (a0[1] + a1[1]) / 2)
		local dir = p1 - p0
		local mid = (p0 + p1) / 2
		local wj = w * (1 - 0.3 * (j - 1) / math.max(1, #path - 2))
		for _, L in ipairs({ { wj, 0.035, C.lava, "LavaCrack" }, { wj * 0.42, 0.07, C.lavaHot, "LavaCore" } }) do
			local c = mid + n * L[2]
			local p = glowPart(B, B.box(V(L[1], 0.05, dir.Magnitude + L[1] * 0.9), CFrame.lookAt(c, c + dir, n), { Name = L[4], Color = L[3] }, m))
			if L[4] == "LavaCore" then pulse(p, 0, 0.12, 2.4) end
		end
	end
end

function MARS.nose(B, H, cf, m)
	B.cylAt(4.3, 0, 0.3, cf, { Name = "Collar", Color = C.basaltDark, Material = M.Slate }, m)
	B.cylAt(4.12, 0.3, 0.22, cf, { Name = "Plinth", Color = C.slate, Material = M.Slate }, m)
	glowPart(B, B.cylAt(4.34, 0.27, 0.05, cf, { Name = "BaseGlow", Color = C.lava }, m)) -- 底座橙边
	local y0, top = 0.52, H - 0.62
	local h = top - y0
	local rb, rt = 2.0, 2.0 * PS.RATIO["46"]
	local base = cf * CFrame.new(0, y0, 0)
	local hill = frustum(B, "46", rb, h, base, { Name = "Volcano", Color = C.basalt, Material = M.Basalt }, m)
	texture(hill, TEX.crust, FSIDES, 3, 0.15)
	-- 口沿：深色岩环 + 发光熔岩环 + 平的熔岩池（外橙内黄）
	B.cylAt(rt * 2 + 0.18, top - 0.02, 0.16, cf, { Name = "CraterRim", Color = C.basaltDark, Material = M.Slate }, m)
	local ring = glowPart(B, B.cylAt(rt * 2 + 0.06, top + 0.14, 0.06, cf, { Name = "RimGlow", Color = C.lava }, m))
	pulse(ring, 0, 0.15, 2)
	local pool = glowPart(B, B.cylAt(rt * 2 - 0.16, top + 0.16, 0.06, cf, { Name = "LavaPool", Color = C.lavaHot }, m))
	pulse(pool, 0, 0.2, 2.2)
	local core = glowPart(B, B.cylAt(rt * 1.15, top + 0.18, 0.06, cf, { Name = "LavaCore", Color = C.lavaCore }, m))
	-- 熔岩裂纹：正面三道（左长带分叉、中短、右长带分叉）+ 背面两道
	for _, c in ipairs({
		{ 0.24, { { -38, 1 }, { -30, 0.76 }, { -46, 0.56 }, { -38, 0.36 }, { -55, 0.18 }, { -49, 0.03 } } },
		{ 0.14, { { -46, 0.56 }, { -62, 0.44 }, { -66, 0.3 } } },
		{ 0.18, { { 2, 1 }, { 8, 0.78 }, { -2, 0.6 } } },
		{ 0.24, { { 30, 1 }, { 38, 0.78 }, { 29, 0.6 }, { 42, 0.38 }, { 36, 0.2 }, { 50, 0.04 } } },
		{ 0.14, { { 42, 0.38 }, { 58, 0.3 }, { 62, 0.16 } } },
		{ 0.2, { { 150, 1 }, { 160, 0.72 }, { 148, 0.5 }, { 162, 0.25 } } },
		{ 0.2, { { 215, 1 }, { 206, 0.7 }, { 220, 0.45 }, { 210, 0.2 }, { 222, 0.05 } } },
	}) do
		lavaCrack(B, base, rb, rt, h, c[2], c[1], m)
	end
	-- 口上黑烟 + 火星粒子 + 橙色点光
	emitter(core, {
		name = "CraterSmoke", tex = TEX.smoke, color = seq(0, hex("2A1F22"), 1, C.smoke), light = 0, influence = 0.8,
		rate = 5, life = { 2.2, 3.4 }, speed = { 1.4, 2.4 }, spread = 14, acc = V(0, 0.6, 0), drag = 0.6,
		size = nseq(0, 0.6, 0.5, 1.6, 1, 2.6), t = nseq(0, 0.35, 0.7, 0.6, 1, 1), rot = 30,
	})
	emitter(pool, {
		name = "Embers", tex = TEX.spark, color = seq(0, C.lavaCore, 0.5, C.lavaHot, 1, C.lava),
		rate = 7, life = { 0.8, 1.6 }, speed = { 2, 4 }, spread = 35, acc = V(0, -5, 0),
		size = nseq(0, 0.22, 1, 0.05), t = nseq(0, 0, 1, 0.4),
	})
	light(core, hex("FF7A2A"), 2.2, 9)
end

-- 黑曜晶柱舱（B 版）：六棱黑曜石柱（Glass），正面裂口像熔岩灯（熔岩泡上浮），两侧小黑曜晶，上下板岩端盖 + 熔岩发光线
function MARS.tank(B, H, cf, m)
	local cap = math.clamp(H * 0.07, 0.35, 0.56)
	B.cylAt(4.3, 0, 0.35, cf, { Name = "Cap", Color = C.basaltDark, Material = M.Slate }, m)
	B.cylAt(4.36, 0.35, cap - 0.2, cf, { Name = "Slab", Color = C.slate, Material = M.Slate }, m)
	B.cylAt(4.4, H - 0.35, 0.35, cf, { Name = "InterfaceRing", Color = C.basaltDark, Material = M.Slate }, m)
	B.cylAt(4.36, H - 0.35 - (cap - 0.2), cap - 0.2, cf, { Name = "Slab", Color = C.slate, Material = M.Slate }, m)
	local yb, yt = 0.15 + cap, H - 0.15 - cap
	glowPart(B, B.cylAt(4.42, yb - 0.08, 0.07, cf, { Name = "LavaLine", Color = C.lava }, m))
	glowPart(B, B.cylAt(4.42, yt + 0.01, 0.07, cf, { Name = "LavaLine", Color = C.lava }, m))
	-- 六棱柱 = 3 个长方体转 0 / 60 / 120°（外接半径 R、边长 R、边心距 a）
	local R = 2.08
	local a = R * math.sqrt(3) / 2
	local hh = yt - yb
	for i = 0, 2 do
		local pr = B.box(V(R, hh, 2 * a), cf * CFrame.new(0, yb + hh / 2, 0) * CFrame.Angles(0, math.rad(60 * i), 0),
			{ Name = "Pillar", Color = C.obsidian, Material = M.Glass, Reflectance = 0.12 }, m)
		texture(pr, TEX.crack, { Enum.NormalId.Front, Enum.NormalId.Back }, 4.5, 0.3)
	end
	-- 六条竖棱高光（让黑曜石的棱面看得出来）
	for i = 0, 5 do
		local ang = math.rad(30 + 60 * i)
		B.box(V(0.12, hh, 0.12), cf * CFrame.new(math.sin(ang) * (R + 0.01), yb + hh / 2, math.cos(ang) * (R + 0.01)) * CFrame.Angles(0, ang, 0),
			{ Name = "Edge", Color = hex("5A3448"), Material = M.Glass, Reflectance = 0.35 }, m)
	end
	-- 正面裂口熔岩灯（照原画 B 版）：暗色裂口框里一团竖长、轮廓起伏的熔岩（两个椭球拼成，外圈暗红描边），
	-- 里面 4 个浅橙熔岩泡（各带暗红描边），裂口四角各伸出一道细裂纹
	local wh = hh * 0.72
	local wy = yb + hh / 2
	local front = cf * CFrame.new(0, wy, a)
	B.box(V(1.75, wh + 0.35, 0.12), front, { Name = "Rift", Color = hex("0A0505"), Material = M.Slate }, m)
	local RIM, LAVA, BUB, BUBRIM = hex("8A1C08"), hex("FF6A1F"), hex("FFA040"), hex("C93A14")
	local lava
	for _, l in ipairs({ { -0.07, 0.21, 1.26, 0.56 }, { 0.08, -0.19, 1.16, 0.54 } }) do -- x, y（× wh）, 宽, 高（× wh）
		ellipsoid(B, V(l[3] + 0.16, wh * l[4] + 0.16, 0.24), front * CFrame.new(l[1], wh * l[2], 0.06), { Name = "LavaRim", Color = RIM, CastShadow = false }, m)
		local p = glowPart(B, ellipsoid(B, V(l[3], wh * l[4], 0.3), front * CFrame.new(l[1], wh * l[2], 0.08), { Name = "LavaLamp", Color = LAVA }, m))
		lava = lava or p
	end
	pulse(lava, 0, 0.1, 1.6)
	for _, b in ipairs({ { -0.16, 0.37, 0.5, 0.12 }, { 0.2, 0.14, 0.42, 0.1 }, { -0.13, -0.1, 0.54, 0.13 }, { 0.17, -0.36, 0.4, 0.1 } }) do
		local at = front * CFrame.new(b[1], wh * b[2], 0)
		ellipsoid(B, V(b[3] + 0.1, wh * b[4] + 0.1, 0.1), at * CFrame.new(0, 0, 0.27), { Name = "BubbleRim", Color = BUBRIM, CastShadow = false }, m)
		glowPart(B, ellipsoid(B, V(b[3], wh * b[4], 0.12), at * CFrame.new(0, 0, 0.31), { Name = "LavaBubble", Color = BUB }, m))
	end
	local hp = host(B, "RiftCracks", front, m)
	local gap = (hh - wh) / 2
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local sx, sy = c[1], c[2]
		local y1 = wh / 2 + 0.17
		local p0 = front * V(sx * 0.55, sy * y1, 0.07)
		local p1 = front * V(sx * 0.8, sy * (y1 + gap * 0.35), 0.07)
		local p2 = front * V(sx * 0.62, sy * math.min(y1 + gap * 0.7, hh / 2 - 0.05), 0.07)
		for j, seg in ipairs({ { p0, p1 }, { p1, p2 } }) do
			vein(B, hp, seg[1], seg[2], { name = "RiftCrack", w0 = 0.11 - j * 0.02, w1 = 0.08 - j * 0.02, tex = TEX.bolt, texLen = 1, speed = 0.2, color = seq(0, C.lavaHot, 1, C.lava), t = 0.1 })
		end
	end
	-- 熔岩泡往上漂（粒子，锁在部件上）
	emitter(lava, {
		name = "Bubbles", tex = TEX.glow, color = seq(0, C.lavaCore, 1, C.lavaHot), rate = 2.2, life = { 3, 4.5 },
		speed = { 0.35, 0.6 }, spread = 0, size = nseq(0, 0, 0.15, 0.3, 0.85, 0.24, 1, 0), t = 0.05,
		shape = Enum.ParticleEmitterShape.Box, locked = true, z = 0.35,
	})
	light(lava, hex("FF6A2A"), 1.6, 7)
	-- 背面窄裂口
	local back = cf * CFrame.new(0, wy, -a) * CFrame.Angles(0, math.pi, 0)
	B.box(V(0.8, wh * 0.7, 0.12), back, { Name = "Rift", Color = hex("0A0505"), Material = M.Slate }, m)
	B.box(V(0.45, wh * 0.62, 0.2), back * CFrame.new(0, 0, 0.04), { Name = "LavaLamp", Color = hex("C2381A"), CastShadow = false }, m) -- 不发光（发光件 ≤ 7）
	-- 两侧小黑曜晶（菱形晶簇）
	for _, sx in ipairs({ -1, 1 }) do
		for j, s in ipairs({ { 0.15, 1.15, 0.5 }, { -0.45, 0.8, 0.36 } }) do
			local p = cf * CFrame.new(sx * (R * 0.94), wy + s[1] * hh * 0.5 + (j - 1) * 0.2, 0.3 * (j - 1.5))
			B.box(V(s[2] * 0.55, s[2], s[2] * 0.55), p * CFrame.Angles(0, math.rad(45), math.rad(sx * 18)) * CFrame.Angles(math.rad(45), 0, 0),
				{ Name = "Shard", Color = hex("3A1A2E"), Material = M.Glass, Reflectance = 0.3 }, m)
		end
	end
end

-- 三联火山喷口（照原画 A-G1 定稿）：顶上一块宽岩板（板岩，侧面两道熔岩裂纹），岩板下倒扣三座小火山——
-- 中间一座大的朝下喷，两侧各一座向外倾；每座火山口一圈发光熔岩环 + 白热口心，山体有熔岩裂纹；
-- 三股喷发焰（Beam），火山弹迸射、熔岩滴缓落，岩板两侧冒黑烟
function MARS.engine(B, H, cf, m)
	local k = H / 3.4
	B.cylAt(4.4, H - 0.35, 0.35, cf, { Name = "InterfaceRing", Color = C.basaltDark, Material = M.Slate }, m)
	glowPart(B, B.cylAt(4.46, H - 0.37, 0.05, cf, { Name = "RingGlow", Color = C.lava }, m))
	-- 岩板：上窄下宽的厚板
	local slabH = 0.62 * k
	local yS = H - 0.35 - slabH
	local sb = 2.75
	local slabBase = cf * CFrame.new(0, yS, 0)
	local slab = frustum(B, "72", sb, slabH, slabBase, { Name = "Slab", Color = C.slate, Material = M.Slate }, m)
	texture(slab, TEX.crust, FSIDES, 2.6, 0.2)
	for _, c in ipairs({
		{ { -80, 0.55 }, { -40, 0.42 }, { -5, 0.6 }, { 35, 0.45 }, { 80, 0.55 } },
		{ { 100, 0.5 }, { 140, 0.62 }, { 180, 0.44 }, { 220, 0.58 }, { 260, 0.5 } },
	}) do
		lavaCrack(B, slabBase, sb, sb * PS.RATIO["72"], slabH, c, 0.12, m)
	end
	B.cylAt(sb * 2 + 0.06, yS - 0.08, 0.1, cf, { Name = "SlabEdge", Color = C.basaltDark, Material = M.Slate }, m)
	-- 三座倒扣的小火山：{ 横移, 前后, 外倾角, 底半径, 高 }
	local cones = {
		{ 0, 0.35, 0, 1.3, yS - 0.3 * k },
		{ -1.45, -0.3, 22, 1.0, (yS - 0.3 * k) * 0.78 },
		{ 1.45, -0.3, -22, 1.0, (yS - 0.3 * k) * 0.78 },
	}
	local mouths = {}
	for i, c in ipairs(cones) do
		local top = (cf * CFrame.new(c[1], yS + 0.05, c[2])).Position
		local d = cf:VectorToWorldSpace(V(math.sin(math.rad(-c[3])), -math.cos(math.rad(c[3])), 0)).Unit
		local h = c[5]
		local rb = c[4]
		local rt = rb * PS.RATIO["46"]
		local bottom = top + d * h
		local up = -d
		local right = cf.LookVector:Cross(up).Unit
		local base = CFrame.fromMatrix(bottom, right, up)
		local cone = frustum(B, "46", rb, h, base, { Name = "Volcano", Color = C.basalt, Material = M.Basalt }, m)
		texture(cone, TEX.crust, FSIDES, 2.4, 0.15)
		-- 山体熔岩裂纹：正面一道长的、背面一道
		lavaCrack(B, base, rb, rt, h, { { 8, 0.95 }, { -6, 0.7 }, { 10, 0.45 }, { -4, 0.18 }, { 6, 0.02 } }, 0.11, m)
		lavaCrack(B, base, rb, rt, h, { { 170, 0.9 }, { 186, 0.6 }, { 172, 0.3 }, { 184, 0.04 } }, 0.1, m)
		-- 火山口（朝下）：深色口沿 + 发光熔岩环 + 白热口心
		local mcf = base * CFrame.Angles(math.pi, 0, 0) -- 朝下的面
		B.cylAt(rb * 2 + 0.16, 0, 0.14, mcf, { Name = "CraterRim", Color = C.basaltDark, Material = M.Slate }, m)
		local ring = glowPart(B, B.cylAt(rb * 2 - 0.02, 0.1, 0.06, mcf, { Name = "MouthGlow", Color = C.lava }, m))
		pulse(ring, 0, 0.15, 2 + i * 0.4)
		local hot = glowPart(B, B.cylAt(rb * 2 - 0.5, 0.13, 0.05, mcf, { Name = "MouthHot", Color = C.lavaCore }, m))
		pulse(hot, 0, 0.12, 2.6 + i * 0.3)
		-- 喷发焰：口下一股（中间长、两侧短），外层宽暗橙、内层窄白热
		local hp = host(B, "Eruption", CFrame.new(bottom + d * 0.18), m)
		local plume = (i == 1 and 2.6 or 1.9) * k
		for _, s in ipairs({
			{ rb * 2.2, rb * 0.5, 1, seq(0, C.lavaHot, 0.5, C.lava, 1, hex("7A2410")), nseq(0, 0.25, 1, 1) },
			{ rb * 1.2, rb * 0.15, 0.75, seq(0, C.lavaCore, 0.6, C.lavaHot, 1, C.lava), nseq(0, 0.05, 0.7, 0.4, 1, 1) },
		}) do
			vein(B, hp, hp.Position, bottom + d * (0.18 + plume * s[3]), {
				name = "EruptionPlume", w0 = s[1], w1 = s[2], color = s[4], t = s[5], seg = 10,
			})
		end
		mouths[i] = host(B, "MouthFX", CFrame.new(bottom + d * 0.1), m) -- 不旋转的挂点：粒子方向按世界朝向
	end
	-- 火山弹：从中间火山口往下外迸，带弧线落下，由白热冷却成暗红
	emitter(mouths[1], {
		name = "LavaBombs", tex = TEX.glow, color = seq(0, C.lavaCore, 0.3, C.lavaHot, 0.7, C.lava, 1, hex("4A1A0C")),
		rate = 12, life = { 0.9, 1.5 }, speed = { 5, 9 }, spread = 70, acc = V(0, -16, 0), dir = Enum.NormalId.Bottom,
		size = nseq(0, 0.4, 1, 0.16), t = nseq(0, 0, 0.8, 0.1, 1, 0.8), rot = 0,
	})
	-- 熔岩滴缓落：两侧火山口各滴，大、慢、拉长
	for i = 2, 3 do
		local fall = emitter(mouths[i], {
			name = "DripFall", tex = TEX.glow, color = seq(0, C.lavaCore, 0.35, C.lavaHot, 1, C.lava), rate = 2.5,
			life = { 2.0, 2.8 }, speed = { 0, 0.15 }, spread = 0, acc = V(0, -3.2, 0), drag = 0.4, dir = Enum.NormalId.Bottom,
			size = nseq(0, 0.18, 0.15, 0.42, 0.8, 0.34, 1, 0.1), t = nseq(0, 0, 0.85, 0.1, 1, 1), rot = 0,
		})
		fall.Rotation = NumberRange.new(0, 0)
		pcall(function() fall.Squash = NumberSequence.new(0.7) end)
	end
	-- 两侧黑烟：岩板左右各一个斜向外上方的烟口
	for _, sx in ipairs({ -1, 1 }) do
		local p = (cf * CFrame.new(sx * (sb - 0.2), yS + slabH * 0.4, 0)).Position
		local up = (cf:VectorToWorldSpace(V(sx, 0, 0)) * 0.8 + cf.UpVector * 0.6).Unit
		local vent = Instance.new("Attachment")
		vent.Name = "SmokeVent"
		vent.Parent = slab
		vent.WorldCFrame = CFrame.fromMatrix(p, cf.LookVector:Cross(up).Unit, up)
		emitter(vent, {
			name = "SideSmoke", tex = TEX.smoke, color = seq(0, hex("150E10"), 1, C.smoke), light = 0, influence = 0.35,
			rate = 7, life = { 2.4, 3.4 }, speed = { 1.6, 2.8 }, spread = 20, acc = V(0, 1.4, 0), drag = 0.7,
			size = nseq(0, 0.8, 0.4, 2.2, 1, 3.8), t = nseq(0, 0.1, 0.6, 0.4, 1, 1), rot = 30,
		})
	end
	light(mouths[1], hex("FF7A2A"), 2.6, 11)
end

-- 熔岩舌尾翼：半冷却的熔岩舌从肩部弯出、翼尖在滴；外壳玄武岩（CSG 一片翼 + 裂纹贴图），外缘熔岩脉（发光 Beam 沿轮廓）
function MARS.fins(B, cf, m)
	local F = PS.FIN.mars
	for i = 0, 3 do
		local a = math.rad(45 + 90 * i)
		local d = V(math.sin(a), 0, math.cos(a))
		local frame = PS.finFrame(cf, d)
		local root = d * 2.12 + V(0, 2.75, 0)
		B.box(V(0.6, 1.5, 0.75), cf * CFrame.lookAt(root, root + d), { Name = "Root", Color = C.basaltDark, Material = M.Basalt }, m)
		local plate = finPlate(B, "mars", frame, { Name = "Fin", Color = C.basalt, Material = M.Basalt }, m)
		texture(plate, TEX.crack, { Enum.NormalId.Left, Enum.NormalId.Right }, 4, 0.05) -- 模板的翼面 = 本地 ±X
		local tipP = frame * V(F.outer[#F.outer][1], F.outer[#F.outer][2] - 0.1, 0)
		local tip = glowPart(B, B.ball(0.36, CFrame.new(tipP), { Name = "TipDrip", Color = C.lavaHot }, m))
		pulse(tip, 0, 0.3, 2.6)
		-- 熔岩脉：沿外缘一段段走（贴图往翼尖流）
		local hp = host(B, "LavaVein", frame * CFrame.new(3, 1, 0), m)
		for j = 2, #F.outer - 1 do
			local o0, o1 = F.outer[j], F.outer[j + 1]
			vein(B, hp, frame * V(o0[1] - 0.06, o0[2] - 0.04, 0), frame * V(o1[1] - 0.06, o1[2] - 0.04, 0), {
				name = "Vein", w0 = 0.16 + j * 0.02, w1 = 0.18 + j * 0.02, tex = TEX.bolt, texLen = 1.4, speed = -0.4,
				color = seq(0, C.lava, 1, C.lavaHot), t = 0.05,
			})
		end
		if i == 0 or i == 3 then -- 正面两片翼尖滴熔岩（粒子 ≤ 2）
			emitter(tip, {
				name = "TipFall", tex = TEX.glow, color = seq(0, C.lavaCore, 1, C.lava), rate = 1.6, life = { 0.8, 1.2 },
				speed = { 0, 0.2 }, spread = 0, acc = V(0, -10, 0), dir = Enum.NormalId.Bottom, size = nseq(0, 0.26, 1, 0.12), t = 0.05,
			})
		end
	end
end

------------------------------------------------------------------ 木星 · 风暴
local JUP = {}

-- 雷云鼻锥：一团积雨云（压扁的椭球大小交错：平的紫灰云底 → 中层 → 顶上几朵花椰菜头，外面一圈半透明云雾），
-- 云团慢转，前下方小红斑；云顶伸出一根带绝缘子的金属避雷针，针尖是闪电光源（白热电球 + 光晕 + 一圈噼啪的小闪电 + 青色点光 + 电火花）
function JUP.nose(B, H, cf, m)
	local k = H / 3.4
	B.cylAt(4.3, 0, 0.3, cf, { Name = "Collar", Color = C.brown, Material = M.Metal }, m)
	B.cylAt(4.16, 0.3, 0.2, cf, { Name = "Plinth", Color = C.tan }, m)
	local cloud = B.model("Cloud", m)
	local CT, CM, CL, CB = hex("F6EEDF"), hex("E4D6C6"), hex("BCAED0"), hex("8E80AE")
	local puffs = {
		-- { 方位角, 离轴, 高度, 宽, 高, 颜色, 透明度 }
		{ 0, 0, 0.72, 4.0, 0.62, CB },
		{ 30, 1.45, 0.88, 1.75, 0.95, CL }, { 85, 1.5, 0.86, 1.55, 0.9, CL }, { 140, 1.45, 0.9, 1.7, 1.0, CL },
		{ 195, 1.5, 0.86, 1.6, 0.92, CL }, { 250, 1.45, 0.88, 1.7, 0.98, CL }, { 305, 1.5, 0.86, 1.55, 0.9, CL },
		{ 10, 1.0, 1.42, 1.7, 1.3, CM }, { 82, 1.05, 1.36, 1.55, 1.22, CT }, { 154, 1.0, 1.46, 1.8, 1.36, CM },
		{ 226, 1.05, 1.38, 1.6, 1.26, CT }, { 298, 1.0, 1.44, 1.7, 1.32, CM },
		{ 40, 0.55, 2.0, 1.55, 1.35, CT }, { 190, 0.6, 1.98, 1.5, 1.3, CT }, { 300, 0.5, 2.12, 1.35, 1.2, CT }, { 0, 0.05, 2.42, 1.15, 1.0, CT },
		{ 60, 1.3, 1.2, 2.1, 1.6, CM, 0.55 }, { 180, 1.3, 1.25, 2.0, 1.5, CM, 0.55 }, { 300, 1.3, 1.15, 2.1, 1.55, CM, 0.55 },
	}
	for i, p in ipairs(puffs) do
		local a = math.rad(p[1])
		local pc = cf * CFrame.new(math.sin(a) * p[2], p[3] * k, math.cos(a) * p[2]) * CFrame.Angles(0, a + i * 0.7, 0)
		ellipsoid(B, V(p[4], p[5] * k, p[4] * 0.92), pc, { Name = p[7] and "Haze" or "Puff", Color = p[6], Transparency = p[7] or 0, CastShadow = p[7] == nil }, cloud)
	end
	-- 小红斑（贴在前下方那朵云上）
	local spot = B.box(V(0.95, 0.6, 0.05), cf * CFrame.Angles(0, math.rad(30), 0) * CFrame.new(0, 0.86 * k, 2.32), { Name = "RedSpot", Transparency = 1, CastShadow = false }, cloud)
	local dcl = Instance.new("Decal")
	dcl.Texture = TEX.swirl
	dcl.Face = Enum.NormalId.Back
	dcl.Parent = spot
	spin(cloud, cf, 0.25)
	-- 避雷针：金属杆 + 两片绝缘子 + 针尖
	local cloudTop = 2.92 * k
	local rodTop = H + 0.45
	B.cylAt(0.22, 1.5 * k, rodTop - 1.5 * k, cf, { Name = "Rod", Color = C.metal, Material = M.Metal }, m)
	for j, y in ipairs({ cloudTop + 0.06, cloudTop + 0.34 }) do
		B.cylAt(0.62 - j * 0.1, y, 0.1, cf, { Name = "Insulator", Color = C.brown, Material = M.Metal }, m)
	end
	B.cone(0.28, 0.35, cf * CFrame.new(0, rodTop, 0), { Name = "RodTip", Color = C.metal, Material = M.Metal }, m)
	-- 针尖的闪电光源
	local oc = cf * CFrame.new(0, rodTop + 0.55, 0)
	local orb = glowPart(B, B.ball(0.46, oc, { Name = "StormOrb", Color = Color3.new(1, 1, 1) }, m))
	pulse(orb, 0, 0.3, 9)
	local halo = glowPart(B, B.ball(1.0, oc, { Name = "OrbHalo", Color = C.bolt, Transparency = 0.72 }, m))
	pulse(halo, 0.68, 0.25, 6)
	local rng = Random.new(11)
	for i = 1, 5 do
		local az = math.rad(i * 72 + rng:NextNumber(-15, 15))
		local el = math.rad(rng:NextNumber(-25, 45))
		local dir = cf:VectorToWorldSpace(V(math.cos(el) * math.sin(az), math.sin(el), math.cos(el) * math.cos(az)))
		local side = dir:Cross(cf.UpVector).Magnitude > 0.1 and dir:Cross(cf.UpVector).Unit or cf.RightVector
		local L = rng:NextNumber(0.75, 1.05)
		local o = oc.Position
		local pts = { o + dir * 0.2, o + dir * L * 0.45 + side * 0.14, o + dir * L * 0.7 - side * 0.1, o + dir * L }
		zigzag(B, pts, 0.06, C.bolt, m, 11 + i)
		if has(TEX.bolt) then
			vein(B, orb, pts[1], pts[4], {
				name = "Crackle", w0 = 0.22, w1 = 0.06, tex = TEX.bolt, texLen = 0.9, speed = 6 + i,
				color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), t = nseq(0, 0.1, 1, 0.6),
			})
		end
	end
	light(orb, hex("9FE6FF"), 3, 12)
	emitter(orb, {
		name = "Sparks", tex = TEX.spark, color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), rate = 8, life = { 0.25, 0.5 },
		speed = { 1.5, 3 }, spread = 180, size = nseq(0, 0.3, 1, 0), t = 0,
	})
end

-- 等离子球舱（B 版）：上下条带舱盖（云带）+ 中间悬浮的青白等离子玻璃球（不靠支柱，上下舱盖内侧各一块青色悬浮光盘），
-- 球里电丝随机跳、整团电丝慢慢转
function JUP.tank(B, H, cf, m)
	local gd = math.min(4.6, H - 2.0) -- 照原画：玻璃球是舱体主体，比舱盖略宽
	local capH = math.max(0.5, (H - 1.0 - gd) / 2)
	local function capStack(y0, flip)
		local s = B.cylAt(4.2, y0, capH, cf, { Name = "CapBody", Color = C.cream }, m)
		texture(s, TEX.bands, SIDES, 5, 0.25)
		local f = 0.4
		B.cylAt(4.28, y0 + capH * (flip and (1 - f) or f) - 0.07, 0.14, cf, { Name = "BandRing", Color = C.brown }, m)
	end
	B.cylAt(4.3, 0, 0.35, cf, { Name = "Cap", Color = C.brown, Material = M.Metal }, m)
	capStack(0.35, false)
	B.cylAt(4.4, H - 0.35, 0.35, cf, { Name = "InterfaceRing", Color = C.brown, Material = M.Metal }, m)
	capStack(H - 0.35 - capH, true)
	local yb, yt = 0.35 + capH, H - 0.35 - capH
	-- 舱盖内侧的金属唇 + 青色悬浮光盘
	B.cylAt(3.7, yb, 0.16, cf, { Name = "Lip", Color = C.tan, Material = M.Metal }, m)
	B.cylAt(3.7, yt - 0.16, 0.16, cf, { Name = "Lip", Color = C.tan, Material = M.Metal }, m)
	for _, y in ipairs({ yb + 0.16, yt - 0.2 }) do
		local pad = glowPart(B, B.cylAt(2.2, y, 0.04, cf, { Name = "HoverPad", Color = hex("7FE0FF"), Transparency = 0.35 }, m))
		pulse(pad, 0.3, 0.25, 3)
	end
	-- 等离子球（和上下光盘之间留空，看得出是悬浮的）
	local cy = (yb + yt) / 2
	local dia = math.min(gd, yt - yb - 0.15)
	local center = cf * CFrame.new(0, cy, 0)
	-- 球壳不用 Glass：Glass 后面的透明件 / Beam 不渲染，电丝会看不见
	B.ball(dia, center, { Name = "PlasmaGlobe", Color = hex("A8E8FF"), Transparency = 0.74, Reflectance = 0.15, CastShadow = false }, m)
	-- 球内深紫蓝底（照原画），衬出白色闪电
	B.ball(dia - 0.08, center, { Name = "PlasmaDeep", Color = hex("2E2378"), Transparency = 0.5, CastShadow = false }, m)
	local inner = glowPart(B, B.ball(dia * 0.55, center, { Name = "PlasmaHaze", Color = hex("8FA0FF"), Transparency = 0.86 }, m))
	pulse(inner, 0.82, 0.1, 5)
	local pl = B.model("Plasma", m)
	local core = glowPart(B, B.ball(0.6, center, { Name = "Electrode", Color = Color3.new(1, 1, 1) }, pl))
	local cg = glowPart(B, B.ball(1.05, center, { Name = "ElectrodeGlow", Color = C.bolt, Transparency = 0.45 }, pl))
	pulse(cg, 0.4, 0.3, 9)
	glowPart(B, B.ball(1.6, center, { Name = "ElectrodeHalo", Color = hex("B9C8FF"), Transparency = 0.82 }, pl))
	-- 闪电：中心 → 球壁 8 道锯齿折线（发光细条，快闪），每道一个分叉，打到球壁处一个亮点；ViewportFrame 卡片里也看得见
	local rng = Random.new(7)
	local R = dia / 2 - 0.1
	local white, ice = Color3.new(1, 1, 1), hex("DDF4FF")
	for i = 1, 8 do
		local az = math.rad(i * 45 + rng:NextNumber(-14, 14))
		local el = math.rad(rng:NextNumber(-60, 60))
		local dir = V(math.cos(el) * math.sin(az), math.sin(el), math.cos(el) * math.cos(az))
		local u = dir:Cross(V(0, 1, 0))
		u = u.Magnitude > 0.1 and u.Unit or V(1, 0, 0)
		local w = dir:Cross(u).Unit
		local pts = { center.Position + dir * 0.25 }
		for k = 1, 4 do
			local r = R * (k / 5) + rng:NextNumber(-0.06, 0.06)
			local off = u * rng:NextNumber(-0.3, 0.3) + w * rng:NextNumber(-0.3, 0.3)
			table.insert(pts, center.Position + dir * r + off)
		end
		local tip = center.Position + dir * R
		table.insert(pts, tip)
		zigzag(B, pts, 0.05, i % 3 == 0 and ice or white, pl, 14 + i * 1.7)
		-- 分叉：从第 2 或第 3 个折点斜出去，也打到球壁
		local k0 = 2 + (i % 2)
		local bd = (dir + u * rng:NextNumber(-0.9, 0.9) + w * rng:NextNumber(-0.6, 0.6)).Unit
		local bmid = pts[k0]:Lerp(center.Position + bd * R, 0.5) + w * rng:NextNumber(-0.15, 0.15)
		local btip = center.Position + bd * R
		zigzag(B, { pts[k0], bmid, btip }, 0.032, ice, pl, 19 + i)
		-- 球壁上的落点亮点
		for _, q in ipairs({ tip, btip }) do
			local dot = glowPart(B, B.ball(0.13, CFrame.new(q), { Name = "StrikeDot", Color = white }, pl))
			pulse(dot, 0, 0.4, 11 + i)
		end
	end
	-- 贴图电丝（Beam，滚动更快）叠在折线上面，世界里看起来更乱更剧烈
	for i = 1, 6 do
		local az = math.rad(i * 60 + 22 + rng:NextNumber(-10, 10))
		local el = math.rad(rng:NextNumber(-50, 50))
		local dir = V(math.cos(el) * math.sin(az), math.sin(el), math.cos(el) * math.cos(az))
		local p1 = (center * CFrame.new(dir * R)).Position
		local bend = dir:Cross(V(0, 1, 0)).Magnitude > 0.1 and dir:Cross(V(0, 1, 0)).Unit * rng:NextNumber(-0.5, 0.5) or V(0.4, 0, 0)
		vein(B, core, center.Position, p1, {
			name = "Filament", w0 = 0.18, w1 = 0.32, tex = TEX.bolt, texLen = 0.8, speed = rng:NextNumber(6, 10) * (i % 2 == 0 and 1 or -1),
			color = seq(0, Color3.new(1, 1, 1), 0.6, C.bolt, 1, hex("9FB4FF")), t = nseq(0, 0, 1, 0.1), bend = bend, back = 0.5,
		})
	end
	spin(pl, center, 1.6)
	light(core, hex("B9D4FF"), 3, 11)
end

-- 风暴巨口发动机：短颈（宽 2.6，格栅）+ 三道由小到大的粗线圈环 + 宽 6 喇叭巨口（云带）+ 双层口沿 +
-- 口内橙红霓虹圈 / 内喉圈 / 气旋（贴图转）+ 两个分节特斯拉线圈（顶上放电环 + 电球）和电弧
function JUP.engine(B, H, cf, m)
	local k = H / 3.4
	-- 照原画：上部细窄的短颈（宽 2.6，约巨口的一半），下面三道由小到大的粗线圈环套在陡喇叭上，口沿最宽
	B.cylAt(3.2, H - 0.35, 0.35, cf, { Name = "InterfaceRing", Color = C.brown, Material = M.Metal }, m)
	local neckY = H - 0.35 - 0.6 * k
	local neckH = H - 0.35 - neckY
	local neck = B.cylAt(2.6, neckY, neckH, cf, { Name = "Neck", Color = C.cream }, m)
	texture(neck, TEX.bands, SIDES, 4, 0.25)
	-- 颈部格栅：一圈竖向金属条
	for i = 0, 9 do
		local a = math.rad(i * 36 + 18)
		B.box(V(0.1, neckH - 0.12, 0.08), cf * CFrame.new(math.sin(a) * 1.31, neckY + neckH / 2, math.cos(a) * 1.31) * CFrame.Angles(0, a, 0),
			{ Name = "Grille", Color = C.brown, Material = M.Metal }, m)
	end
	B.cylAt(2.74, neckY + 0.1, 0.16, cf, { Name = "BandRing", Color = C.brown, Material = M.Metal }, m)
	-- 喇叭口（宽口朝下）
	local y0 = 0.55 * k
	local rb = 2.9
	local rt = rb * PS.RATIO["46"]
	local h = neckY - y0 + 0.05
	local base = cf * CFrame.new(0, y0, 0)
	local horn = frustum(B, "46", rb, h, base, { Name = "Horn", Color = C.cream }, m)
	texture(horn, TEX.bands, FSIDES, 4.5, 0.25)
	-- 线圈环：三道由小到大的粗金属环（上小下大）套在喇叭上，明显凸出喇叭面；每道上沿一圈浅色细边，最下一道一圈铆钉
	for j, t in ipairs({ 0.8, 0.5, 0.2 }) do
		local r = rb + (rt - rb) * t
		local yc = y0 + h * t
		local ro = r + 0.26
		B.cylAt(ro * 2, yc - 0.17, 0.34, cf, { Name = "Coil", Color = C.brown, Material = M.Metal }, m)
		B.cylAt(ro * 2 + 0.06, yc + 0.11, 0.07, cf, { Name = "CoilEdge", Color = C.tan, Material = M.Metal }, m)
		if j == 3 then
			for i = 0, 13 do
				local a = math.rad(i * 360 / 14 + 10)
				B.ball(0.14, cf * CFrame.new(math.sin(a) * (ro + 0.02), yc - 0.04, math.cos(a) * (ro + 0.02)), { Name = "Rivet", Color = C.metal, Material = M.Metal }, m)
			end
		end
	end
	-- 口沿：外圈浅色金属 + 内圈深色
	B.cylAt(6.0, y0 - 0.18, 0.22, cf, { Name = "Lip", Color = C.tan, Material = M.Metal }, m)
	B.cylAt(5.7, y0 - 0.24, 0.06, cf, { Name = "LipInner", Color = C.brown, Material = M.Metal }, m)
	-- 口内：橙红霓虹圈 + 内喉圈 + 气旋
	local mouth = glowPart(B, B.cylAt(5.0, y0 - 0.3, 0.06, cf, { Name = "MouthGlow", Color = hex("FF6A3A") }, m))
	pulse(mouth, 0.05, 0.25, 2.4)
	B.cylAt(4.2, y0 - 0.32, 0.05, cf, { Name = "Throat", Color = hex("5A2418"), Material = M.Metal }, m)
	local throat = glowPart(B, B.cylAt(3.0, y0 - 0.35, 0.04, cf, { Name = "ThroatGlow", Color = C.spot, Transparency = 0.2 }, m))
	pulse(throat, 0.15, 0.2, 3.1)
	local sw = B.model("Swirl", m)
	local disc = B.box(V(4.4, 0.04, 4.4), cf * CFrame.new(0, y0 - 0.38, 0), { Name = "SwirlDisc", Transparency = 1, CastShadow = false }, sw)
	local dcl = Instance.new("Decal")
	dcl.Texture = TEX.swirl
	dcl.Face = Enum.NormalId.Bottom
	dcl.Parent = disc
	spin(sw, cf, -1.6)
	-- 特斯拉线圈（两侧）：底座 + 杆 + 四节线圈 + 顶上扁放电环 + 电球
	local balls = {}
	for _, sx in ipairs({ -1, 1 }) do
		-- 立在中间那道线圈环上、颈部两侧（电球压低，不顶到上面的燃料舱）
		local p = cf * CFrame.new(sx * 2.15, 0, 0)
		local yb = y0 + h * 0.5 + 0.17
		B.cylAt(0.56, yb, 0.14, p, { Name = "TeslaBase", Color = C.brown, Material = M.Metal }, m)
		B.cylAt(0.2, yb + 0.1, H - 0.62 - yb - 0.1, p, { Name = "TeslaRod", Color = C.metal, Material = M.Metal }, m)
		for j = 0, 3 do
			B.cylAt(0.5 - j * 0.06, yb + 0.2 + j * 0.17, 0.1, p, { Name = "TeslaCoil", Color = (j % 2 == 0) and C.brown or C.tan, Material = M.Metal }, m)
		end
		ellipsoid(B, V(0.72, 0.16, 0.72), p * CFrame.new(0, H - 0.66, 0), { Name = "TeslaTorus", Color = C.metal, Material = M.Metal }, m)
		local b = glowPart(B, B.ball(0.44, p * CFrame.new(0, H - 0.4, 0), { Name = "TeslaBall", Color = C.bolt }, m))
		pulse(b, 0, 0.35, 6 + sx)
		table.insert(balls, b)
	end
	-- 电弧：特斯拉球 → 喇叭口沿（两侧）；有闪电贴图时两球之间再绕前面拉一道
	for i, b in ipairs(balls) do
		local sx = i == 1 and -1 or 1
		local p1 = (cf * CFrame.new(sx * 2.7, y0 + 0.1, 0.9)).Position
		vein(B, b, b.Position, p1, {
			name = "Arc", w0 = 0.3, w1 = 0.18, tex = TEX.bolt, texLen = 1.4, speed = 4 + i,
			color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), t = nseq(0, 0, 1, 0.25),
			bend = cf:VectorToWorldSpace(V(sx * 0.6, 0, 0.5)),
		})
	end
	if has(TEX.bolt) then
		vein(B, balls[1], balls[1].Position, balls[2].Position, {
			name = "CrossArc", w0 = 0.22, w1 = 0.22, tex = TEX.bolt, texLen = 1.4, speed = 7,
			color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), t = nseq(0, 0.1, 1, 0.1), bend = cf.LookVector * 1.4, back = 1,
		})
	end
	emitter(balls[2], {
		name = "Sparks", tex = TEX.spark, color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), rate = 5, life = { 0.25, 0.5 },
		speed = { 1.5, 3 }, spread = 180, size = nseq(0, 0.28, 1, 0),
	})
	light(mouth, hex("FF7A4A"), 1.5, 8)
end

-- 闪电尾翼：闪电形翼（CSG 一片翼 + 云带贴图），轮廓一圈青白描边（Beam，贴图滚动），翼尖放电
function JUP.fins(B, cf, m)
	local F = PS.FIN.jupiter
	for i = 0, 3 do
		local a = math.rad(45 + 90 * i)
		local d = V(math.sin(a), 0, math.cos(a))
		local frame = PS.finFrame(cf, d)
		local root = d * 2.12 + V(0, 2.9, 0)
		B.box(V(0.55, 1.4, 0.7), cf * CFrame.lookAt(root, root + d), { Name = "Root", Color = C.brown, Material = M.Metal }, m)
		local plate = finPlate(B, "jupiter", frame, { Name = "Fin", Color = C.cream }, m)
		texture(plate, TEX.bandsFlat, { Enum.NormalId.Left, Enum.NormalId.Right }, 3.5, 0.25) -- 模板的翼面 = 本地 ±X
		-- 描边：外缘 + 内缘，每段一条发光 Beam
		local hp = host(B, "BoltEdge", frame * CFrame.new(3.5, 1, 0), m)
		for _, edge in ipairs({ F.outer, F.inner }) do
			for j = 1, #edge - 1 do
				vein(B, hp, frame * V(edge[j][1], edge[j][2], 0), frame * V(edge[j + 1][1], edge[j + 1][2], 0), {
					name = "Edge", w0 = 0.14, tex = TEX.bolt, texLen = 1.2, speed = 3,
					color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), t = 0.05,
				})
			end
		end
		local tip = glowPart(B, B.ball(0.32, CFrame.new(frame * V(F.outer[#F.outer][1], F.outer[#F.outer][2], 0)), { Name = "TipSpark", Color = C.bolt }, m))
		pulse(tip, 0, 0.5, 9)
		-- 翼尖闪电：从翼尖往下劈的折线（发光细条、快闪）+ 一道分叉；有闪电贴图时再叠一条滚动 Beam
		local tp = tip.Position
		local down = -cf.UpVector
		local out = cf:VectorToWorldSpace(d)
		local side = out:Cross(cf.UpVector)
		local bolt = { tp, tp + down * 0.5 + out * 0.22 + side * 0.08, tp + down * 0.9 - out * 0.06, tp + down * 1.45 + out * 0.18 - side * 0.06 }
		zigzag(B, bolt, 0.09, C.bolt, m, 13 + i)
		zigzag(B, { bolt[2], bolt[2] + down * 0.38 + out * 0.42 }, 0.06, C.bolt, m, 17 + i)
		if has(TEX.bolt) then
			vein(B, tip, tp, bolt[4], { name = "TipBolt", w0 = 0.34, w1 = 0.12, tex = TEX.bolt, texLen = 1.2, speed = 8, color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), t = nseq(0, 0, 1, 0.3) })
		end
		if i == 0 or i == 3 then
			emitter(tip, {
				name = "TipSparks", tex = TEX.spark, color = seq(0, Color3.new(1, 1, 1), 1, C.bolt), rate = 4, life = { 0.2, 0.45 },
				speed = { 1, 2.5 }, spread = 180, size = nseq(0, 0.3, 1, 0),
			})
		end
	end
end

------------------------------------------------------------------ 入口
local BUILD = { mars = MARS, jupiter = JUP }
-- 第二期（土星 · 星环 / 天王星 · 冰晶 / 海王星 · 深渊，原画 A-G4 定稿）：PartsSets2 往 BUILD 和 SETS / NAMES / TIER / TEX / C / FIN 里追加
-- 星鲲号（限定，原画 A-G5 定稿 B 版）：PartsSets3，用 PartsSets2 补进 SETH 的 tplPart / ring / ifaceRing / strip / tri
local SETH = {
	pulse = pulse, spin = spin, glowPart = glowPart, host = host, att = att, beam = beam, vein = vein, texture = texture,
	emitter = emitter, light = light, seq = seq, nseq = nseq, ellipsoid = ellipsoid, frustum = frustum, finPlate = finPlate,
	SIDES = SIDES, FSIDES = FSIDES,
}
require(script.Parent.PartsSets2)(PS, SETH, BUILD)
require(script.Parent.PartsSets3)(PS, SETH, BUILD)
local SLOT_MODEL = { nose = "Nose", tank = "Tank", engine = "Engine", fins = "Fins" }

function PS.has(set) return BUILD[set] ~= nil end

-- slot: nose / tank / engine / fins；tier：底下那件的档位（决定高度）；cf：部件底面中心（尾翼 = 燃料舱底面中心）
function PS.build(B, slot, set, tier, cf, parent, homeColor)
	local S = BUILD[set]
	assert(S, "PartsSets: unknown set " .. tostring(set))
	local m = B.model(SLOT_MODEL[slot], parent)
	local H
	if slot == "nose" then
		H = B.NOSE_H[tier]
		S.nose(B, H, cf, m)
	elseif slot == "tank" then
		H = B.TANK_H[tier]
		S.tank(B, H, cf, m)
	elseif slot == "engine" then
		H = B.ENGINE_H[tier]
		S.engine(B, H, cf, m)
	else
		S.fins(B, cf, m)
	end
	if H then m:SetAttribute("Height", H) end
	m:SetAttribute("Skin", set)
	finish(B, m)
	return m
end

-- 4 件同套 → 套装名（专属尾焰用），否则 nil
function PS.fullSet(skin)
	if type(skin) ~= "table" then return nil end
	local s = skin.nose
	if s and BUILD[s] and skin.tank == s and skin.engine == s and skin.fins == s then return s end
	return nil
end

return PS
