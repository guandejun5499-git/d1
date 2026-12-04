--[[
	RobotKit · M2 维修机器人 16 款（美术，12-02，按原画 A-E3）→ ReplicatedStorage.OrbitShared.RobotKit
	约定 6：逻辑只按 ID 调用。
	  RK.build(id) → Model（客户端 / 服务器都可调；全部 Anchored、不碰撞、不可查询）
	    朝向：本地 −Z = 脸；WorldPivot = 身体中心；身高约 2.5 格（角色一半）。
	    属性：RobotId、Rarity（1 普通 2 稀有 3 史诗 4 传说）、Kind（egg / limited / event）。
	    挂点（Attachment，F6 修理 / F5 开蛋用）：ToolTip（工具头，修理光效从这里出）、Thruster（底部喷口）、
	      TrailTop / TrailBottom（背后，Trail 拖尾的两端）。
	  RK.IDS = 16 个 ID；RK.RARITY_COLOR = 卡片色（银蓝 / 蓝 / 紫 / 金橙）。
	自带特效（原画 A-E3 卡面上的效果，跟着模型走）：
	  - 跟随拖尾 Trail：普通无、稀有蓝、史诗紫、传说 / 限定 / 活动彩虹（拖尾只在模型移动时出现）；
	  - 稀有及以上身侧一道静态喷射光（原画左侧的三角光）；史诗紫色光晕；传说星芒 + 点光；
	  - 传说 / 限定 / 活动再加一层夸张的本体特效（ULTRA）：体内冒焰（月辉白金圣焰、木卫红黑烈焰、海王冰焰、黄金熔金、
	    霓虹电焰、像素龙红黑魔焰）+ 环绕件（光轮 / 齿轮 / 金币 / 冰棱 / 光环 / 像素火块 / 星河旋臂）+ 闪电 / 故障方块快闪；
	  - 各款专属：月辉骑士月牙翼 + 月光锥、环坑扫描仪轨道环 + 扫描光、木卫指挥官火环 + 卫星 + 电弧、
	    海王三叉冰翼 + 冰潮 + 雪花、条纹焊工焊花、深海潜修气泡、极风修补者风线 + 喷雾、像素龙喷火、鲲宝星点 + 光球等。
	动效靠客户端 RocketFX（SpinFX 自转 / PulseFX 呼吸 / RainbowFX 彩虹）和粒子；编辑模式静止。
]]
local CS = game:GetService("CollectionService")
local B = require(script.Parent.BuildLib)

local RK = {}
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local hex = Color3.fromHex
local rad, pi, sin, cos = math.rad, math.pi, math.sin, math.cos
local NEON, SMOOTH, GLASS, MET = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Metal
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local SOFT = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
local STAR = "rbxasset://textures/glow.png"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

RK.IDS = {
	"moon_1", "moon_2", "moon_3", "moon_4", "jupiter_1", "jupiter_2", "jupiter_3", "jupiter_4",
	"neptune_1", "neptune_2", "neptune_3", "neptune_4", "limited_1", "limited_2", "limited_3", "kun",
}
RK.RARITY_COLOR = { hex("B8C2D1"), hex("4FA8FF"), hex("B46BFF"), hex("FFB347") }
local RAINBOW = { hex("FF5E7A"), hex("FF9A2E"), hex("FFD050"), hex("7CF29A"), hex("4FB8FF"), hex("6C7BFF"), hex("B46BFF") }

local C = {
	white = hex("F2F4FA"), pearl = hex("DDE3EE"), grey = hex("8E97AA"), crater = hex("B5BDCB"), dark = hex("3A4258"),
	visor = hex("141A2E"), cyan = hex("7FE8FF"), blue = hex("3E8BFF"), blueD = hex("2A5FD6"), purple = hex("A46BFF"),
	purpleL = hex("C9A6FF"), gold = hex("FFC93C"), goldD = hex("D99A1E"), orange = hex("FF8A2E"), red = hex("FF4D5E"),
	cream = hex("F3E4C8"), tan = hex("D9AE7E"), brown = hex("A86E45"), ice = hex("BFEFFF"), iceB = hex("6FB8FF"),
	navy = hex("27409E"), pink = hex("FF4FD8"), green = hex("39D86A"), lav = hex("B9B2FF"),
}

------------------------------------------------------------------ 基础件
local function part(m, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color = name, size, color
	p.Material = mat or SMOOTH
	if shape then p.Shape = shape end
	p.CFrame = cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = p.Material ~= NEON
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local function box(m, name, size, cf, color, mat) return part(m, name, size, cf, color, mat) end
local function ball(m, name, d, cf, color, mat) return part(m, name, V(d, d, d), cf, color, mat, Enum.PartType.Ball) end
-- 椭球：方块 + 球形 SpecialMesh（随零件尺寸缩放）
local function ell(m, name, size, cf, color, mat)
	local p = part(m, name, size, cf, color, mat)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end
-- 圆柱：轴沿 cf 的 Y
local function cyl(m, name, d, h, cf, color, mat)
	return part(m, name, V(h, d, d), cf * ANG(0, 0, pi / 2), color, mat, Enum.PartType.Cylinder)
end
local function rod(m, name, a, b, w, color, mat)
	return part(m, name, V(w, w, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat)
end
local function wedge(m, name, size, cf, color, mat)
	local w = Instance.new("WedgePart")
	w.Name, w.Size, w.CFrame, w.Color, w.Material = name, size, cf, color, mat or SMOOTH
	w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, (mat or SMOOTH) ~= NEON
	w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	w.Parent = m
	return w
end
-- 圆锥（模板）：cf = 底面中心，尖朝 cf 的 +Y
local function cone(m, name, d, h, cf, color, mat)
	local p = B.cone(d, h, cf, { Name = name, Color = color, Material = mat or SMOOTH }, m)
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = (mat or SMOOTH) ~= NEON
	return p
end
local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	CS:AddTag(p, "PulseFX")
	return p
end
local function rainbow(p, off)
	p:SetAttribute("RainbowOffset", off or 0)
	CS:AddTag(p, "RainbowFX")
	return p
end
local function spinner(m, name, pivot, speed)
	local sm = Instance.new("Model")
	sm.Name = name
	sm.Parent = m
	sm.WorldPivot = pivot
	sm:SetAttribute("SpinSpeed", speed)
	sm:SetAttribute("SpinFollowParent", true)
	CS:AddTag(sm, "SpinFX")
	return sm
end
local function attach(p, name, worldCF)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = p.CFrame:ToObjectSpace(worldCF)
	a.Parent = p
	return a
end
local function seq(colors)
	local kp = {}
	for i, c in ipairs(colors) do kp[#kp + 1] = CSK((i - 1) / math.max(1, #colors - 1), c) end
	if #kp == 1 then kp[2] = CSK(1, colors[1]) end
	return ColorSequence.new(kp)
end
local function ns(pts)
	local kp = {}
	for _, p in ipairs(pts) do kp[#kp + 1] = NSK(p[1], p[2]) end
	return NumberSequence.new(kp)
end
local function beam(a0, a1, color, w0, w1, transp, parent)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = typeof(color) == "ColorSequence" and color or ColorSequence.new(color)
	b.Width0, b.Width1 = w0, w1
	b.Transparency = typeof(transp) == "NumberSequence" and transp or NumberSequence.new(transp or 0.2)
	b.LightEmission, b.LightInfluence = 1, 0
	b.FaceCamera = true
	b.Segments = 1
	b.Parent = parent
	return b
end
-- 圆环（4 段贝塞尔 Beam），cf = 环心，环在 cf 的 XZ 平面
local function beamRing(hostPart, cf, r, color, width, transp)
	local k = 0.5523 * r
	local pts = {}
	for i = 0, 3 do
		local a = i * pi / 2
		local p = cf * CF(cos(a) * r, 0, sin(a) * r)
		local tan = cf:VectorToWorldSpace(V(-sin(a), 0, cos(a)))
		pts[i] = attach(hostPart, "RingPt", CFrame.fromMatrix(p.Position, tan, cf.UpVector))
	end
	for i = 0, 3 do
		local b = beam(pts[i], pts[(i + 1) % 4], color == "rainbow" and seq({ RAINBOW[(i * 2) % 7 + 1], RAINBOW[(i * 2 + 2) % 7 + 1] }) or color, width, width, transp, hostPart)
		b.Segments = 12
		b.CurveSize0, b.CurveSize1 = k, -k
	end
end
local function host(m, name, cf)
	local p = part(m, name, V(0.1, 0.1, 0.1), cf, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CastShadow = false
	return p
end
local function emitter(p, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = o.name or "FX"
	pe.Texture = o.tex
	pe.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	pe.LightEmission, pe.LightInfluence = o.emission or 1, 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1], o.speed[2])
	pe.SpreadAngle = o.spread or Vector2.new(180, 180)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.Acceleration = o.acc or V(0, 0, 0)
	pe.Drag = o.drag or 0
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = o.rot or NumberRange.new(-40, 40)
	pe.Size = o.size
	pe.Transparency = o.transp or ns({ { 0, 0.1 }, { 1, 1 } })
	pe.LockedToPart = o.locked or false
	pe.ZOffset = o.z or 0
	pe.Parent = p
	return pe
end
local function sparkle(p, color, rate, size)
	return emitter(p, { name = "Sparkle", tex = SPARK, color = color, rate = rate, life = { 0.6, 1.2 }, speed = { 0.2, 0.8 }, size = ns({ { 0, 0 }, { 0.3, size }, { 1, 0 } }) })
end
local function light(p, color, b, r)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, b, r, false
	l.Parent = p
	return l
end

------------------------------------------------------------------ 公共部件
-- 面罩：深色椭圆 + 眼睛。kind = "dot"（两颗竖椭圆）/ "happy"（^ ^）/ "star"（星眼）
local function visor(m, cf, w, h, eye, kind, eyeSize)
	ell(m, "Visor", V(w, h, 0.36), cf, C.visor, GLASS)
	local es = eyeSize or 1
	for _, sx in ipairs({ -1, 1 }) do
		local ec = cf * CF(sx * w * 0.24, 0.02, -0.17)
		if kind == "happy" then
			for _, s2 in ipairs({ -1, 1 }) do
				box(m, "Eye", V(0.2 * es, 0.06 * es, 0.05), ec * CF(s2 * 0.075 * es, 0, 0) * ANG(0, 0, s2 * rad(-40)), eye, NEON)
			end
		elseif kind == "star" then
			for k = 0, 3 do box(m, "Eye", V(0.26 * es, 0.06 * es, 0.05), ec * ANG(0, 0, k * pi / 4), eye, NEON) end
		else
			ell(m, "Eye", V(0.17 * es, 0.24 * es, 0.08), ec, eye, NEON)
		end
	end
end
-- 底部喷口 + 发光尾焰（呼吸）
local function thruster(m, y, color, d)
	d = d or 0.5
	cone(m, "Nozzle", d, 0.32, CF(0, y + 0.02, 0) * ANG(pi, 0, 0), C.dark)
	local f = cone(m, "Flame", d * 0.8, 0.55, CF(0, y - 0.28, 0) * ANG(pi, 0, 0), color, NEON)
	f.Transparency = 0.25
	pulse(f, 0.2, 0.35, 7)
	local hp = host(m, "ThrusterHost", CF(0, y - 0.4, 0))
	attach(hp, "Thruster", CF(0, y - 0.4, 0) * ANG(pi, 0, 0))
	emitter(hp, { name = "ThrustGlow", tex = SOFT, color = color, rate = 10, life = { 0.25, 0.4 }, speed = { 1.5, 2.5 }, dir = Enum.NormalId.Bottom, spread = Vector2.new(8, 8), size = ns({ { 0, 0.5 }, { 1, 0.1 } }), transp = ns({ { 0, 0.4 }, { 1, 1 } }) })
	return f
end
-- 天线 + 发光球
local function antenna(m, y, color, h)
	h = h or 0.45
	cyl(m, "Antenna", 0.07, h, CF(0, y + h / 2, 0), C.grey)
	pulse(ball(m, "AntennaTip", 0.2, CF(0, y + h + 0.06, 0), color, NEON), 0.05, 0.4, 2.5)
end
-- 胳膊：从身侧 (sx, y) 伸出到手的位置，返回手的 CFrame
local function arm(m, sx, from, hand, color, jointColor)
	ball(m, "Shoulder", 0.26, CF(from), jointColor or C.grey)
	rod(m, "Arm", from, hand, 0.12, color or C.grey)
	ball(m, "Hand", 0.24, CF(hand), jointColor or C.grey)
	return CF(hand)
end
-- 工具：都在 hand 处，朝 dir（世界方向）伸出；返回工具头的 CFrame（ToolTip 挂点）
local TOOLS = {}
function TOOLS.wrench(m, hand, dir, color)
	color = color or C.grey
	local tipP = hand.Position + dir * 0.75
	rod(m, "WrenchShaft", hand.Position, tipP, 0.1, color, MET)
	local head = CFrame.lookAt(tipP, tipP + dir)
	cyl(m, "WrenchHead", 0.34, 0.1, head * ANG(pi / 2, 0, 0), color, MET)
	box(m, "WrenchJaw", V(0.14, 0.12, 0.2), head * CF(0, 0, -0.12), C.visor)
	return head
end
function TOOLS.hammer(m, hand, dir, color, headColor)
	local tipP = hand.Position + dir * 0.7
	rod(m, "HammerShaft", hand.Position, tipP, 0.09, color or C.brown)
	local head = CFrame.lookAt(tipP, tipP + dir)
	box(m, "HammerHead", V(0.42, 0.26, 0.26), head, headColor or C.blue)
	return head
end
function TOOLS.torch(m, hand, dir, flame)
	local tipP = hand.Position + dir * 0.6
	rod(m, "Torch", hand.Position, tipP, 0.12, C.dark, MET)
	local head = CFrame.lookAt(tipP, tipP + dir)
	cone(m, "TorchTip", 0.16, 0.22, head * ANG(-pi / 2, 0, 0), C.grey, MET)
	local fl = cone(m, "TorchFlame", 0.14, 0.4, head * CF(0, 0, -0.2) * ANG(-pi / 2, 0, 0), flame, NEON)
	fl.Transparency = 0.15
	pulse(fl, 0.1, 0.4, 9)
	return head * CF(0, 0, -0.45)
end
function TOOLS.orb(m, hand, dir, color, d)
	local p = hand.Position + dir * 0.3
	local o = ball(m, "ToolOrb", d or 0.36, CF(p), color, NEON)
	pulse(o, 0.05, 0.35, 3)
	light(o, color, 0.8, 5)
	return CFrame.lookAt(p, p + dir)
end
function TOOLS.spray(m, hand, dir, color)
	local tipP = hand.Position + dir * 0.55
	rod(m, "Sprayer", hand.Position, tipP, 0.16, color or C.purple)
	local head = CFrame.lookAt(tipP, tipP + dir)
	cyl(m, "Nozzle", 0.12, 0.2, head * CF(0, 0, -0.1) * ANG(pi / 2, 0, 0), C.dark)
	return head * CF(0, 0, -0.2)
end

-- 身侧喷射光（原画左侧三角光）：从左肩往后外侧拖出的渐隐光片
local function jetStreak(m, from, colors, len)
	local hp = host(m, "JetHost", CF(from))
	local a0 = attach(hp, "JetA", CF(from))
	local a1 = attach(hp, "JetB", CF(from + V(-0.45, -0.05, 0.25).Unit * (len or 1.2)))
	beam(a0, a1, seq(colors), 0.45, 0.05, ns({ { 0, 0.15 }, { 1, 0.9 } }), hp)
end
-- 跟随拖尾（Trail，移动时才有）+ 挂点
local function trail(m, body, rarityTrail, back)
	local top = attach(body, "TrailTop", CF(0, 0.35, back))
	local bot = attach(body, "TrailBottom", CF(0, -0.35, back))
	if not rarityTrail then return end
	local t = Instance.new("Trail")
	t.Name = "FollowTrail"
	t.Attachment0, t.Attachment1 = top, bot
	t.Color = typeof(rarityTrail) == "ColorSequence" and rarityTrail or ColorSequence.new(rarityTrail)
	t.Transparency = ns({ { 0, 0.3 }, { 1, 1 } })
	t.Lifetime = 0.45
	t.LightEmission, t.LightInfluence = 1, 0
	t.FaceCamera = true
	t.WidthScale = ns({ { 0, 1 }, { 1, 0.2 } })
	t.Parent = body
end
-- 光晕：身后一团柔光（史诗紫 / 传说金等），LockedToPart 不拖影
local function aura(p, color, size, t0)
	return emitter(p, { name = "Aura", tex = SOFT, color = color, rate = 2, life = { 1.4, 1.8 }, speed = { 0, 0 }, locked = true, z = -2,
		size = ns({ { 0, size * 0.85 }, { 1, size } }), transp = ns({ { 0, 1 }, { 0.3, t0 or 0.6 }, { 1, 1 } }), rot = NumberRange.new(-10, 10) })
end
-- 球面上的点（rx, ry, rz 半径；az 从正面 −Z 起往右为正；el 仰角）
local function onEll(rx, ry, rz, az, el)
	local x, y, z = sin(az) * cos(el) * rx, sin(el) * ry, -cos(az) * cos(el) * rz
	local n = V(x / (rx * rx), y / (ry * ry), z / (rz * rz)).Unit
	return V(x, y, z), n
end
-- 环带（条纹）：在 y 处贴一圈薄圆柱，直径按椭球截面
local function band(m, name, rx, ry, y, h, color, mat)
	local r = rx * math.sqrt(math.max(0, 1 - (y / ry) ^ 2)) + 0.02
	return cyl(m, name, r * 2, h, CF(0, y, 0), color, mat)
end

------------------------------------------------------------------ 16 款
local BUILD = {}
local RIGHT, LEFT = 1, -1

-- 月球 1 · 扳手豆（普通）：白色圆身 + 灰色坑点、深色面罩蓝眼、天线、灰色球节手臂，右手扳手
BUILD.moon_1 = function(m)
	local body = ell(m, "Body", V(1.5, 1.45, 1.45), CF(), C.white)
	for i, a in ipairs({ { 0.9, 0.5, 0.24 }, { -1.0, -0.3, 0.18 }, { 2.4, 0.2, 0.22 }, { -2.2, 0.55, 0.16 }, { 0.5, -0.55, 0.14 } }) do
		local p, n = onEll(0.75, 0.72, 0.72, a[1], a[2])
		ell(m, "Crater", V(a[3], a[3], 0.06), CFrame.lookAt(p, p + n), C.crater)
	end
	visor(m, CF(0, 0.05, -0.62), 0.95, 0.5, C.cyan, "dot")
	antenna(m, 0.68, C.cyan)
	arm(m, LEFT, V(-0.72, -0.05, 0), V(-1.15, -0.25, 0), C.grey)
	local h = arm(m, RIGHT, V(0.72, -0.05, 0), V(1.12, 0.05, -0.1), C.grey)
	local tip = TOOLS.wrench(m, h, V(0.55, 0.75, -0.2).Unit)
	thruster(m, -0.72, C.cyan)
	trail(m, body, nil, 0.7)
	return body, tip
end

-- 月球 2 · 月兔修理员（稀有）：白色蛋形身 + 长兔耳（蓝色内耳发光）、^ ^ 眼 + 小嘴、蓝色腰带，右手蓝锤，左侧蓝色喷射光
BUILD.moon_2 = function(m)
	local body = ell(m, "Body", V(1.4, 1.6, 1.35), CF(), C.white)
	band(m, "Belt", 0.7, 0.8, -0.35, 0.12, C.blue)
	visor(m, CF(0, 0.12, -0.58), 0.9, 0.46, C.cyan, "happy")
	box(m, "Mouth", V(0.14, 0.04, 0.04), CF(0, -0.13, -0.68) * ANG(0, 0, 0), C.cyan, NEON)
	for _, sx in ipairs({ -1, 1 }) do
		local base = CF(sx * 0.28, 0.72, 0.05) * ANG(0, 0, sx * rad(-12))
		ell(m, "Ear", V(0.34, 1.05, 0.2), base * CF(0, 0.5, 0), C.white)
		pulse(ell(m, "EarInner", V(0.18, 0.78, 0.06), base * CF(0, 0.5, -0.09), C.blue, NEON), 0.15, 0.35, 2)
	end
	arm(m, LEFT, V(-0.66, -0.15, 0), V(-1.05, -0.3, 0.05), C.grey)
	local h = arm(m, RIGHT, V(0.66, -0.15, 0), V(1.05, -0.1, -0.1), C.grey)
	local tip = TOOLS.hammer(m, h, V(0.4, 0.9, -0.15).Unit, C.brown, C.blue)
	jetStreak(m, V(-1.05, -0.3, 0.05), { C.blue, C.cyan })
	thruster(m, -0.8, C.cyan)
	trail(m, body, C.blue, 0.65)
	return body, tip
end

-- 月球 3 · 环坑扫描仪（史诗）：扁平灰色飞碟身 + 坑点、中央紫色大镜头、倾斜紫色轨道环（慢转）、右侧紫色扫描光锥、紫色光晕
BUILD.moon_3 = function(m)
	local body = ell(m, "Body", V(2.0, 1.1, 1.5), CF(), C.pearl)
	for _, a in ipairs({ { 1.0, 0.3, 0.26 }, { -1.1, 0.2, 0.2 }, { 1.6, -0.3, 0.18 }, { -1.7, -0.25, 0.22 }, { 0.6, 0.6, 0.15 } }) do
		local p, n = onEll(1.0, 0.55, 0.75, a[1], a[2])
		ell(m, "Crater", V(a[3], a[3], 0.06), CFrame.lookAt(p, p + n), C.crater)
	end
	cyl(m, "LensRim", 0.62, 0.14, CF(0, 0.05, -0.7) * ANG(pi / 2, 0, 0), C.purple)
	cyl(m, "LensDark", 0.46, 0.15, CF(0, 0.05, -0.72) * ANG(pi / 2, 0, 0), C.visor)
	local lens = pulse(ball(m, "Lens", 0.3, CF(0, 0.05, -0.76), C.purpleL, NEON), 0.05, 0.3, 2.5)
	light(lens, C.purple, 0.8, 6)
	local tilt = CF() * ANG(rad(12), 0, rad(-14))
	local ring = spinner(m, "OrbitRing", tilt, 1.2)
	beamRing(host(ring, "RingHost", tilt), tilt, 1.3, C.purple, 0.12, 0.05)
	pulse(ball(ring, "RingMoon", 0.2, tilt * CF(1.3, 0, 0), C.purpleL, NEON), 0.05, 0.3, 3)
	-- 扫描光锥：从右侧紫色发射球往右前方展开
	local emit = V(1.08, 0.05, -0.1)
	ball(m, "Scanner", 0.3, CF(emit), C.purple, NEON)
	local hp = host(m, "ScanHost", CF(emit))
	local a0 = attach(hp, "ScanA", CF(emit))
	local a1 = attach(hp, "ScanB", CF(emit + V(1.1, -0.35, -0.4)))
	beam(a0, a1, seq({ C.purpleL, C.purple }), 0.1, 1.0, ns({ { 0, 0.35 }, { 1, 0.85 } }), hp)
	jetStreak(m, V(-0.95, 0, 0.1), { C.purple, C.purpleL })
	aura(body, C.purple, 3.6, 0.65)
	thruster(m, -0.52, C.purple, 0.45)
	trail(m, body, C.purple, 0.7)
	return body, CFrame.lookAt(emit, emit + V(1, -0.3, -0.4))
end

-- 月球 4 · 月辉骑士（传说）：白色圆身、黑面罩金眼、金色腰带、头顶小月牙；两侧金色大月牙翼；右侧月光锥；星芒 + 金色光
BUILD.moon_4 = function(m)
	local body = ell(m, "Body", V(1.5, 1.5, 1.45), CF(), C.white)
	band(m, "Belt", 0.75, 0.75, -0.3, 0.14, C.gold, NEON)
	visor(m, CF(0, 0.08, -0.6), 1.0, 0.5, C.gold, "dot")
	-- 月牙：一串小球沿弧排列（外弧粗、两端细）
	local function crescent(name, cf, r, a0, a1, d, color)
		local n = 9
		for i = 0, n - 1 do
			local t = i / (n - 1)
			local a = a0 + (a1 - a0) * t
			local s = d * (0.35 + 0.65 * sin(pi * t))
			pulse(ball(m, name, s, cf * CF(cos(a) * r, sin(a) * r, 0), color, NEON), 0.05, 0.2, 1.6)
		end
	end
	crescent("TopMoon", CF(0.05, 1.05, 0), 0.22, rad(110), rad(340), 0.14, C.gold)
	for _, sx in ipairs({ -1, 1 }) do
		-- 月牙翼：弧心靠身体、向外鼓（左 "("、右 ")"）
		crescent("MoonWing", CF(sx * 0.6, 0.1, 0.1) * ANG(0, sx < 0 and pi or 0, 0), 0.85, rad(-75), rad(75), 0.3, C.gold)
	end
	local h = arm(m, RIGHT, V(0.7, -0.15, 0), V(1.05, -0.2, -0.25), C.gold, C.goldD)
	-- 月光锥
	local hp = host(m, "MoonbeamHost", h)
	local a0 = attach(hp, "BeamA", h)
	local a1 = attach(hp, "BeamB", CF(h.Position + V(0.9, -0.6, -0.6)))
	beam(a0, a1, seq({ C.cream, C.white }), 0.12, 1.1, ns({ { 0, 0.3 }, { 1, 0.9 } }), hp)
	arm(m, LEFT, V(-0.7, -0.15, 0), V(-1.0, -0.35, 0.05), C.gold, C.goldD)
	jetStreak(m, V(-1.0, -0.35, 0.05), { C.gold, hex("7CF29A"), C.blue })
	sparkle(body, C.cream, 6, 0.3)
	emitter(body, { name = "StarGlint", tex = STAR, color = C.gold, rate = 1.2, life = { 0.8, 1.2 }, speed = { 0.2, 0.5 }, size = ns({ { 0, 0 }, { 0.4, 0.8 }, { 1, 0 } }), rot = NumberRange.new(60, 90) })
	aura(body, C.gold, 3.8, 0.7)
	light(body, C.gold, 0.9, 8)
	thruster(m, -0.75, C.gold)
	trail(m, body, seq(RAINBOW), 0.7)
	return body, CFrame.lookAt(h.Position, h.Position + V(0.9, -0.6, -0.6))
end

-- 木星条纹身：米 / 棕 / 奶白条带
local function jovianBody(m, size, colors)
	local rx, ry = size.X / 2, size.Y / 2
	local body = ell(m, "Body", size, CF(), colors[1])
	local ys = { -0.55, -0.25, 0.2, 0.5 }
	for i, f in ipairs(ys) do band(m, "Stripe", rx, ry, f * ry, 0.12 * size.Y / 1.5, colors[(i % (#colors - 1)) + 2]) end
	return body
end

-- 木星 1 · 条纹焊工（普通）：条纹圆身、深色面罩橙眼、橙色天线，右手焊枪（焊花）
BUILD.jupiter_1 = function(m)
	local body = jovianBody(m, V(1.5, 1.45, 1.45), { C.cream, C.tan, C.brown })
	visor(m, CF(0, 0.05, -0.62), 0.95, 0.48, C.orange, "dot")
	antenna(m, 0.68, C.orange)
	arm(m, LEFT, V(-0.72, -0.1, 0), V(-1.1, -0.35, 0), C.brown, C.brown)
	local h = arm(m, RIGHT, V(0.72, -0.1, 0), V(1.08, -0.05, -0.15), C.brown, C.brown)
	local tip = TOOLS.torch(m, h, V(0.85, 0.1, -0.5).Unit, C.orange)
	local hp = host(m, "WeldHost", tip)
	emitter(hp, { name = "WeldSparks", tex = SPARK, color = seq({ hex("FFF3C2"), C.orange }), rate = 14, life = { 0.2, 0.45 }, speed = { 2, 4 }, acc = V(0, -10, 0), size = ns({ { 0, 0.18 }, { 1, 0 } }) })
	thruster(m, -0.72, C.orange)
	trail(m, body, nil, 0.7)
	return body, tip
end

-- 木星 2 · 风暴螺旋桨（稀有）：奶白圆角方身 + 蓝色条纹、^ ^ 眼、头顶蓝色螺旋桨（快转），右手扳手，左侧蓝色喷射光
BUILD.jupiter_2 = function(m)
	local body = box(m, "Body", V(1.45, 1.35, 1.3), CF(), C.cream)
	for _, e in ipairs({ { V(1.5, 1.2, 1.15), 0 }, { V(1.3, 1.4, 1.15), 0 } }) do box(m, "BodyRound", e[1], CF(), C.cream) end
	for _, y in ipairs({ -0.4, 0.42 }) do box(m, "Stripe", V(1.52, 0.12, 1.36), CF(0, y, 0), C.blue) end
	visor(m, CF(0, 0.02, -0.62), 0.92, 0.46, C.cyan, "happy")
	cyl(m, "Mast", 0.08, 0.35, CF(0, 0.85, 0), C.grey)
	local prop = spinner(m, "Propeller", CF(0, 1.05, 0), 14)
	cyl(prop, "Hub", 0.18, 0.1, CF(0, 1.05, 0), C.blueD)
	for _, s in ipairs({ -1, 1 }) do ell(prop, "Blade", V(0.95, 0.06, 0.24), CF(s * 0.5, 1.05, 0) * ANG(0, 0, s * rad(6)), C.blue) end
	arm(m, LEFT, V(-0.75, -0.15, 0), V(-1.12, -0.3, 0.05), C.grey)
	local h = arm(m, RIGHT, V(0.75, -0.15, 0), V(1.1, 0, -0.1), C.grey)
	local tip = TOOLS.wrench(m, h, V(0.55, 0.75, -0.2).Unit)
	jetStreak(m, V(-1.12, -0.3, 0.05), { C.blue, C.cyan })
	emitter(host(m, "WindHost", CF(0, 0.95, 0)), { name = "PropWind", tex = SOFT, color = C.ice, rate = 4, life = { 0.4, 0.6 }, speed = { 1.5, 2.5 }, dir = Enum.NormalId.Bottom, spread = Vector2.new(30, 30), size = ns({ { 0, 0.2 }, { 1, 0.6 } }), transp = ns({ { 0, 0.7 }, { 1, 1 } }) })
	thruster(m, -0.72, C.cyan)
	trail(m, body, C.blue, 0.68)
	return body, tip
end

-- 木星 3 · 红斑巨钳（史诗）：宽扁条纹身（米 / 紫）、中央红斑大眼、两侧紫色弯钳（双钳），紫色光晕
BUILD.jupiter_3 = function(m)
	local body = jovianBody(m, V(2.0, 1.2, 1.5), { C.cream, C.purpleL, C.tan })
	cyl(m, "EyeRim", 0.62, 0.14, CF(0, 0.02, -0.7) * ANG(pi / 2, 0, 0), C.visor)
	local eye = pulse(ball(m, "RedSpot", 0.42, CF(0, 0.02, -0.74), C.red, NEON), 0.05, 0.3, 2)
	light(eye, C.red, 0.6, 5)
	for _, sx in ipairs({ -1, 1 }) do
		local root = V(sx * 1.0, 0.05, 0)
		ball(m, "ClawJoint", 0.3, CF(root), C.purple)
		-- 钳：上下两片弯弧，开口朝外
		for _, sy in ipairs({ 1, -1 }) do
			for k = 0, 4 do
				local a = rad(-60 + k * 25) * sy
				local p = root + V(sx * (0.35 + 0.28 * cos(a)), sy * 0.12 + 0.36 * sin(a) * sy * sy, 0)
				ball(m, "Claw", 0.2 - k * 0.02, CF(p), C.purple)
			end
		end
		pulse(ball(m, "ClawTip", 0.14, CF(root + V(sx * 0.62, 0.42, 0)), C.purpleL, NEON), 0.05, 0.4, 3)
		pulse(ball(m, "ClawTip", 0.14, CF(root + V(sx * 0.62, -0.32, 0)), C.purpleL, NEON), 0.05, 0.4, 3)
	end
	aura(body, C.purple, 3.6, 0.65)
	thruster(m, -0.58, C.orange)
	trail(m, body, C.purple, 0.7)
	local tip = CF(1.62, 0.05, 0)
	return body, CFrame.lookAt(tip.Position, tip.Position + V(1, 0, -0.3))
end

-- 木星 4 · 木卫指挥官（传说）：条纹圆身 + 金冠、黑面罩金眼；两道火焰轨道环（反向慢转）+ 4 颗卫星；卫星间电弧；右手金色能量球
BUILD.jupiter_4 = function(m)
	local body = jovianBody(m, V(1.5, 1.5, 1.45), { C.cream, C.orange, C.tan })
	visor(m, CF(0, 0.05, -0.6), 1.0, 0.5, C.gold, "dot")
	cyl(m, "CrownBase", 0.7, 0.14, CF(0, 0.72, 0), C.gold, MET)
	for k = 0, 4 do
		local a = k / 5 * pi * 2
		wedge(m, "CrownSpike", V(0.1, 0.32, 0.2), CF(cos(a) * 0.3, 0.92, sin(a) * 0.3) * ANG(0, -a + pi / 2, 0), C.gold, MET)
	end
	for i, spec in ipairs({ { rad(16), rad(-10), 1.25, 0.7 }, { rad(-20), rad(18), 1.45, -0.5 } }) do
		local tilt = CF() * ANG(spec[1], 0, spec[2])
		local ring = spinner(m, "FireRing" .. i, tilt, spec[4])
		local hp = host(ring, "RingHost", tilt)
		beamRing(hp, tilt, spec[3], seq({ C.orange, hex("FF4D2E") }), 0.16, 0.05)
		for k = 0, 1 do
			local a = k * pi + i
			local mp = tilt * CF(cos(a) * spec[3], 0, sin(a) * spec[3])
			light(pulse(ball(ring, "Moonlet", 0.22, mp, i == 1 and hex("FFE9A8") or hex("D6D9E0"), NEON), 0.05, 0.3, 2), C.gold, 0.4, 3)
		end
	end
	-- 电弧：一段折线（细霓虹条，快速闪）
	local pts = { V(0.95, 0.35, -0.5), V(1.15, 0.1, -0.35), V(1.0, -0.05, -0.6), V(1.3, -0.25, -0.4) }
	for k = 1, #pts - 1 do pulse(rod(m, "Arc", pts[k], pts[k + 1], 0.05, hex("FFF6B0"), NEON), 0.1, 0.9, 13 + k) end
	local h = arm(m, RIGHT, V(0.72, -0.15, 0), V(1.1, -0.2, -0.2), C.gold, C.goldD)
	local tip = TOOLS.orb(m, h, V(0.8, 0, -0.5).Unit, C.gold, 0.42)
	arm(m, LEFT, V(-0.72, -0.15, 0), V(-1.05, -0.3, 0.05), C.gold, C.goldD)
	jetStreak(m, V(-1.05, -0.3, 0.05), { C.orange, hex("7CF29A"), C.blue })
	emitter(body, { name = "Embers", tex = SPARK, color = seq({ C.gold, C.orange }), rate = 8, life = { 0.6, 1.0 }, speed = { 0.4, 1.0 }, size = ns({ { 0, 0.2 }, { 1, 0 } }) })
	aura(body, C.orange, 4.2, 0.6)
	light(body, C.orange, 0.9, 8)
	thruster(m, -0.75, C.orange)
	trail(m, body, seq(RAINBOW), 0.7)
	return body, tip
end

-- 海王星身：浅蓝 / 深蓝
-- 海王 1 · 冰晶小锤（普通）：浅蓝圆身、头顶三根冰刺、蓝色腰带，右手冰锤，冷雾
BUILD.neptune_1 = function(m)
	local body = ell(m, "Body", V(1.5, 1.45, 1.45), CF(), hex("8FB8FF"))
	band(m, "Belt", 0.75, 0.72, -0.28, 0.12, C.blueD)
	visor(m, CF(0, 0.05, -0.62), 0.95, 0.48, C.cyan, "dot")
	for k, s in ipairs({ { -0.22, rad(18), 0.55 }, { 0, 0, 0.75 }, { 0.22, rad(-18), 0.55 } }) do
		local sp = cone(m, "IceSpike", 0.2, s[3], CF(s[1], 0.6, 0.05) * ANG(0, 0, s[2]), C.ice, GLASS)
		sp.Transparency = 0.15
	end
	arm(m, LEFT, V(-0.72, -0.1, 0), V(-1.1, -0.35, 0), C.blueD, C.blueD)
	local h = arm(m, RIGHT, V(0.72, -0.1, 0), V(1.08, 0, -0.1), C.blueD, C.blueD)
	local tip = TOOLS.hammer(m, h, V(0.4, 0.9, -0.15).Unit, C.brown, C.blue)
	emitter(body, { name = "ColdMist", tex = SOFT, color = C.ice, rate = 3, life = { 1.2, 1.8 }, speed = { 0.2, 0.5 }, acc = V(0, -0.6, 0), size = ns({ { 0, 0.4 }, { 1, 1.0 } }), transp = ns({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }) })
	thruster(m, -0.72, C.cyan)
	trail(m, body, nil, 0.7)
	return body, tip
end

-- 海王 2 · 深海潜修（稀有）：蓝色鱼形扁身、金边大舷窗眼、两侧黄色小鳍，右手扳手，冒气泡，左侧喷射光
BUILD.neptune_2 = function(m)
	local body = ell(m, "Body", V(1.9, 1.25, 1.5), CF(), C.blueD)
	ell(m, "Belly", V(1.5, 0.6, 1.3), CF(0, -0.32, -0.05), C.blue)
	cyl(m, "PortRim", 0.72, 0.16, CF(0, 0.08, -0.7) * ANG(pi / 2, 0, 0), C.gold, MET)
	cyl(m, "PortDark", 0.56, 0.17, CF(0, 0.08, -0.72) * ANG(pi / 2, 0, 0), C.visor)
	pulse(ball(m, "PortEye", 0.36, CF(0, 0.08, -0.76), C.cyan, NEON), 0.05, 0.25, 2)
	for _, sx in ipairs({ -1, 1 }) do
		wedge(m, "Fin", V(0.08, 0.36, 0.5), CF(sx * 0.95, -0.2, 0.05) * ANG(0, sx * rad(-60), sx * rad(-25)), C.gold)
	end
	wedge(m, "TopFin", V(0.08, 0.32, 0.6), CF(0, 0.68, 0.15) * ANG(0, pi, 0), C.gold)
	local h = arm(m, RIGHT, V(0.9, 0, -0.05), V(1.25, 0.05, -0.2), C.grey)
	local tip = TOOLS.wrench(m, h, V(0.55, 0.75, -0.2).Unit)
	jetStreak(m, V(-0.95, -0.1, 0.05), { C.blue, C.cyan })
	emitter(host(m, "BubbleHost", CF(0, 0.6, -0.2)), { name = "Bubbles", tex = SOFT, color = C.ice, rate = 3, life = { 1.0, 1.6 }, speed = { 0.8, 1.4 }, spread = Vector2.new(15, 15), size = ns({ { 0, 0.12 }, { 1, 0.22 } }), transp = ns({ { 0, 0.3 }, { 0.8, 0.5 }, { 1, 1 } }) })
	thruster(m, -0.6, C.cyan)
	trail(m, body, C.blue, 0.75)
	return body, tip
end

-- 海王 3 · 极风修补者（史诗）：蓝色圆身、两侧紫色尖耳翼、^ ^ 眼 + 紫色腰带，右手喷雾枪（喷雾），左侧风线，紫色光晕
BUILD.neptune_3 = function(m)
	local body = ell(m, "Body", V(1.45, 1.55, 1.4), CF(), C.blueD)
	band(m, "Belt", 0.72, 0.78, -0.3, 0.12, C.purple, NEON)
	visor(m, CF(0, 0.1, -0.6), 0.92, 0.46, C.cyan, "happy")
	for _, sx in ipairs({ -1, 1 }) do
		wedge(m, "EarWing", V(0.1, 0.7, 0.6), CF(sx * 0.62, 0.62, 0.05) * ANG(0, sx * rad(90), sx * rad(-30)), C.purple)
	end
	local h = arm(m, RIGHT, V(0.7, -0.15, 0), V(1.1, -0.05, -0.15), C.grey)
	local tip = TOOLS.spray(m, h, V(1, 0, -0.25).Unit, C.purple)
	emitter(host(m, "SprayHost", tip), { name = "SprayMist", tex = SMOKE, color = C.ice, emission = 0.5, rate = 8, life = { 0.4, 0.7 }, speed = { 2, 3 }, dir = Enum.NormalId.Front, spread = Vector2.new(18, 18), drag = 2, size = ns({ { 0, 0.15 }, { 1, 0.6 } }), transp = ns({ { 0, 0.4 }, { 1, 1 } }) })
	arm(m, LEFT, V(-0.7, -0.15, 0), V(-1.05, -0.3, 0.05), C.grey)
	jetStreak(m, V(-1.05, -0.3, 0.05), { C.purple, C.purpleL })
	-- 风线：左后方三道白色细光
	for k = 0, 2 do
		local y = 0.3 - k * 0.3
		local hp = host(m, "WindHost", CF(-0.85, y, 0.1))
		beam(attach(hp, "W0", CF(-0.85, y, 0.1)), attach(hp, "W1", CF(-1.9, y + 0.1, 0.5)), C.white, 0.05, 0.02, ns({ { 0, 0.3 }, { 1, 1 } }), hp)
	end
	aura(body, C.purple, 3.4, 0.65)
	thruster(m, -0.78, C.cyan)
	trail(m, body, C.purple, 0.68)
	return body, tip
end

-- 海王 4 · 海王三叉（传说）：深蓝方圆头、星眼 + 金色胸带；背后冰晶大翼（放射冰棱）；右手金色三叉戟；脚下冰潮；雪花 + 青色光
BUILD.neptune_4 = function(m)
	local body = box(m, "Body", V(1.45, 1.3, 1.3), CF(), C.navy)
	box(m, "BodyRound", V(1.55, 1.15, 1.15), CF(), C.navy)
	box(m, "BodyRound", V(1.3, 1.42, 1.15), CF(), C.navy)
	box(m, "ChestBand", V(1.6, 0.12, 1.36), CF(0, -0.35, 0), C.gold, NEON)
	visor(m, CF(0, 0.1, -0.62), 0.95, 0.48, C.cyan, "star", 0.9)
	-- 冰晶翼：两侧各 5 根放射冰棱
	for _, sx in ipairs({ -1, 1 }) do
		for k = 0, 4 do
			local a = rad(-30 + k * 28)
			local len = 1.2 - math.abs(k - 2) * 0.18
			local cf0 = CF(sx * 0.6, 0.2, 0.35) * ANG(0, 0, sx * (-(pi / 2) + a))
			local sp = cone(m, "IceWing", 0.28, len, cf0 * CF(0, 0.15, 0), k % 2 == 0 and C.ice or C.cyan, k % 2 == 0 and GLASS or NEON)
			sp.Transparency = k % 2 == 0 and 0.1 or 0.35
		end
	end
	for k = 0, 2 do
		local a = rad(-20 + k * 20)
		local sp = cone(m, "IceCrown", 0.24, 0.7 - math.abs(k - 1) * 0.2, CF(0, 0.65, 0.1) * ANG(0, 0, a), C.ice, GLASS)
		sp.Transparency = 0.1
	end
	-- 三叉戟
	local base = V(1.15, -0.9, -0.2)
	local top = V(1.15, 1.1, -0.2)
	rod(m, "TridentShaft", base, top, 0.1, C.gold, MET)
	for _, dx in ipairs({ -0.22, 0, 0.22 }) do
		cone(m, "Prong", 0.12, dx == 0 and 0.5 or 0.38, CF(top + V(dx, 0, 0)), C.gold, MET)
	end
	box(m, "Crossbar", V(0.56, 0.08, 0.1), CF(top), C.gold, MET)
	arm(m, RIGHT, V(0.75, -0.1, 0), V(1.1, -0.1, -0.2), C.gold, C.goldD)
	arm(m, LEFT, V(-0.75, -0.1, 0), V(-1.05, -0.3, 0.05), C.gold, C.goldD)
	-- 冰潮：脚下青色半透明浪团
	local tide = ell(m, "IceTide", V(2.0, 0.6, 1.6), CF(0, -1.05, 0.05), C.cyan, GLASS)
	tide.Transparency = 0.45
	pulse(ell(m, "TideGlow", V(1.6, 0.3, 1.3), CF(0, -1.0, 0.05), C.ice, NEON), 0.5, 0.25, 1.5)
	-- 青色光环（慢转）
	local tilt = CF(0, -0.1, 0) * ANG(rad(-10), 0, rad(8))
	local ring = spinner(m, "TideRing", tilt, 0.8)
	beamRing(host(ring, "RingHost", tilt), tilt, 1.35, C.cyan, 0.12, 0.1)
	emitter(body, { name = "Snow", tex = STAR, color = C.white, rate = 6, life = { 1.0, 1.6 }, speed = { 0.3, 0.8 }, acc = V(0, -0.5, 0), size = ns({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }), rot = NumberRange.new(-60, 60) })
	sparkle(body, C.ice, 6, 0.3)
	aura(body, C.cyan, 4.2, 0.6)
	light(body, C.cyan, 1.0, 8)
	trail(m, body, seq(RAINBOW), 0.68)
	attach(tide, "Thruster", CF(0, -1.2, 0.05) * ANG(pi, 0, 0))
	local tp = top + V(0, 0.4, 0)
	return body, CFrame.lookAt(tp, tp + V(0, 1, -0.3))
end

-- 限定 1 · 黄金工匠：金色圆角方头、深色面罩白眼、天线、深金腰带，右手金扳手，左侧彩虹喷射光，金色闪光
BUILD.limited_1 = function(m)
	local body = box(m, "Body", V(1.4, 1.2, 1.25), CF(), C.gold, MET)
	box(m, "BodyRound", V(1.5, 1.08, 1.12), CF(), C.gold, MET)
	box(m, "BodyRound", V(1.28, 1.3, 1.12), CF(), C.gold, MET)
	box(m, "Belt", V(1.54, 0.1, 1.3), CF(0, -0.38, 0), C.goldD, MET)
	visor(m, CF(0, 0.05, -0.6), 0.95, 0.46, C.white, "dot")
	antenna(m, 0.62, C.gold)
	cone(m, "Chin", 0.4, 0.35, CF(0, -0.62, 0) * ANG(pi, 0, 0), C.goldD, MET)
	arm(m, LEFT, V(-0.75, -0.1, 0), V(-1.12, -0.3, 0.05), C.goldD, C.goldD)
	local h = arm(m, RIGHT, V(0.75, -0.1, 0), V(1.1, 0, -0.1), C.goldD, C.goldD)
	local tip = TOOLS.wrench(m, h, V(0.55, 0.75, -0.2).Unit, C.gold)
	jetStreak(m, V(-1.12, -0.3, 0.05), { C.gold, hex("7CF29A"), C.blue, C.purple })
	sparkle(body, C.gold, 7, 0.3)
	light(body, C.gold, 0.7, 7)
	thruster(m, -0.95, C.gold, 0.4)
	trail(m, body, seq(RAINBOW), 0.65)
	return body, tip
end

-- 限定 2 · 霓虹喵：深色圆身 + 粉色霓虹描边、粉色猫耳（霓虹边）、^ ^ 青眼 + 胡须，右手青色光球（猫爪电光），彩虹拖尾
BUILD.limited_2 = function(m)
	local body = ell(m, "Body", V(1.5, 1.4, 1.4), CF(), hex("2A1E4A"))
	local rim = cyl(m, "NeonRim", 1.56, 0.08, CF(0, 0.02, -0.04) * ANG(pi / 2, 0, 0), C.pink, NEON)
	pulse(rim, 0.05, 0.35, 2.2)
	cyl(m, "RimInner", 1.4, 0.09, CF(0, 0.02, -0.04) * ANG(pi / 2, 0, 0), hex("2A1E4A"))
	visor(m, CF(0, 0.05, -0.6), 0.9, 0.44, C.cyan, "happy")
	for _, sx in ipairs({ -1, 1 }) do
		local ear = CF(sx * 0.42, 0.62, 0) * ANG(0, 0, sx * rad(-18))
		wedge(m, "Ear", V(0.1, 0.55, 0.42), ear * CF(0, 0.2, 0) * ANG(0, pi / 2, 0), hex("2A1E4A"))
		pulse(wedge(m, "EarNeon", V(0.12, 0.6, 0.48), ear * CF(0, 0.2, 0.02) * ANG(0, pi / 2, 0), C.pink, NEON), 0.4, 0.3, 2.2)
		for _, wy in ipairs({ -0.12, -0.24 }) do
			box(m, "Whisker", V(0.4, 0.03, 0.03), CF(sx * 0.72, wy, -0.5) * ANG(0, 0, sx * rad(wy < -0.2 and -10 or 8)), C.pink, NEON)
		end
	end
	local h = arm(m, RIGHT, V(0.72, -0.15, 0), V(1.1, -0.05, -0.15), C.pink, C.pink)
	local tip = TOOLS.orb(m, h, V(1, 0.1, -0.3).Unit, C.cyan, 0.38)
	emitter(host(m, "ZapHost", tip), { name = "Zap", tex = SPARK, color = seq({ C.white, C.cyan }), rate = 10, life = { 0.15, 0.3 }, speed = { 2, 3.5 }, size = ns({ { 0, 0.2 }, { 1, 0 } }) })
	jetStreak(m, V(-0.95, -0.2, 0.05), { C.pink, hex("FF9A2E"), hex("7CF29A"), C.blue })
	sparkle(body, C.pink, 5, 0.25)
	light(body, C.pink, 0.8, 7)
	thruster(m, -0.72, C.cyan)
	trail(m, body, seq(RAINBOW), 0.7)
	return body, tip
end

-- 限定 3 · 像素龙：绿色方块头（体素）、黑色像素眼、黄 / 橙像素角、橙色像素翼，右手喷火（火焰粒子），彩虹拖尾
BUILD.limited_3 = function(m)
	local body = box(m, "Body", V(1.4, 1.2, 1.2), CF(), C.green)
	box(m, "Snout", V(1.0, 0.45, 0.25), CF(0, -0.22, -0.68), hex("2FB85A"))
	box(m, "Belt", V(1.44, 0.1, 1.24), CF(0, -0.38, 0), hex("FFD050"))
	for _, sx in ipairs({ -1, 1 }) do
		box(m, "PixelEye", V(0.16, 0.2, 0.05), CF(sx * 0.25, 0.18, -0.61), hex("101010"))
		box(m, "EyeShine", V(0.06, 0.06, 0.03), CF(sx * 0.25 + 0.04, 0.24, -0.64), C.white, NEON)
		-- 鹿角形像素角：竖两格 + 外分叉
		local px = 0.18
		for _, c in ipairs({ { 0.35, 0.68 }, { 0.35, 0.86 }, { 0.53, 1.04 }, { 0.35, 1.04 }, { 0.53, 0.86 } }) do
			box(m, "Horn", V(px, px, px), CF(sx * c[1], c[2], 0.1), (c[2] > 0.9) and hex("FFD050") or hex("FF9A2E"))
		end
		-- 像素翼：2 × 3 格阶梯
		for _, c in ipairs({ { 0.9, 0.35 }, { 1.08, 0.53 }, { 1.08, 0.35 }, { 1.26, 0.71 }, { 1.26, 0.53 }, { 0.9, 0.53 } }) do
			box(m, "WingPixel", V(px, px, px), CF(sx * c[1], c[2], 0.25), (c[2] > 0.6) and hex("FFD050") or hex("FF7A1A"))
		end
	end
	local h = arm(m, RIGHT, V(0.72, -0.15, 0), V(1.1, -0.1, -0.15), hex("2FB85A"), hex("2FB85A"))
	local tipP = h.Position + V(0.35, 0, -0.1)
	local fire = cone(m, "FireCone", 0.3, 0.6, CF(tipP) * ANG(0, 0, -pi / 2), C.orange, NEON)
	fire.Transparency = 0.2
	pulse(fire, 0.15, 0.4, 10)
	local tip = CFrame.lookAt(tipP + V(0.6, 0, 0), tipP + V(1.6, 0, -0.2))
	emitter(host(m, "FireHost", tip), { name = "Fire", tex = SPARK, color = seq({ hex("FFE36B"), C.orange, C.red }), rate = 16, life = { 0.25, 0.45 }, speed = { 2.5, 4 }, dir = Enum.NormalId.Front, spread = Vector2.new(12, 12), size = ns({ { 0, 0.3 }, { 1, 0 } }) })
	arm(m, LEFT, V(-0.72, -0.15, 0), V(-1.05, -0.3, 0.05), hex("2FB85A"), hex("2FB85A"))
	jetStreak(m, V(-1.05, -0.3, 0.05), { hex("FF7A1A"), hex("7CF29A"), C.blue })
	light(body, C.orange, 0.6, 6)
	thruster(m, -0.62, C.orange)
	trail(m, body, seq(RAINBOW), 0.62)
	return body, tip
end

-- 活动 · 鲲宝：淡紫半透明椭圆身 + 星点、两只大圆眼、紫色鳍和尾，右前方吐出粉色光球，星芒 + 柔光
BUILD.kun = function(m)
	local body = ell(m, "Body", V(1.9, 1.3, 1.5), CF(), C.lav)
	body.Transparency = 0.1
	local inner = ell(m, "BodyGlow", V(1.5, 1.0, 1.2), CF(), hex("8E86FF"), NEON)
	inner.Transparency = 0.55
	pulse(inner, 0.55, 0.15, 1.2)
	for i = 1, 14 do
		local az, el = (i * 2.399) % (2 * pi), (((i * 0.618) % 1) - 0.5) * 1.6
		local p, n = onEll(0.95, 0.65, 0.75, az, el)
		pulse(ball(m, "StarDot", 0.07 + (i % 3) * 0.02, CF(p + n * 0.01), C.white, NEON), 0.05, 0.5, 1.5 + (i % 4) * 0.4)
	end
	for _, sx in ipairs({ -1, 1 }) do
		ball(m, "EyeWhite", 0.36, CF(sx * 0.3, 0.12, -0.66), C.white)
		ball(m, "Pupil", 0.22, CF(sx * 0.3, 0.12, -0.8), hex("1B1838"))
		ball(m, "EyeShine", 0.07, CF(sx * 0.3 + 0.05, 0.18, -0.9), C.white, NEON)
		ell(m, "Blush", V(0.22, 0.1, 0.05), CF(sx * 0.52, -0.08, -0.6) * ANG(0, sx * rad(-30), 0), hex("FF9AD5"))
		wedge(m, "SideFin", V(0.06, 0.4, 0.55), CF(sx * 0.9, -0.25, 0.15) * ANG(0, sx * rad(-55), sx * rad(-35)), C.purple)
	end
	-- 尾鳍：左后方两片紫色大鳍（原画左侧）
	for _, sy in ipairs({ 1, -1 }) do
		local f = wedge(m, "TailFin", V(0.06, 0.55, 0.9), CF(-0.95, sy * 0.22, 0.35) * ANG(sy * rad(30), rad(-70), 0), C.purpleL, NEON)
		f.Transparency = 0.25
		pulse(f, 0.25, 0.2, 1.4)
	end
	local orbP = V(1.15, -0.05, -0.55)
	local tip = TOOLS.orb(m, CF(orbP - V(0.3, 0, 0)), V(1, 0, 0), hex("FF9AE8"), 0.34)
	emitter(host(m, "OrbHost", CF(orbP)), { name = "OrbGlow", tex = SOFT, color = hex("FF9AE8"), rate = 3, life = { 0.8, 1.2 }, speed = { 0.2, 0.4 }, size = ns({ { 0, 0.5 }, { 1, 0.9 } }), transp = ns({ { 0, 0.5 }, { 1, 1 } }) })
	emitter(body, { name = "StarGlint", tex = STAR, color = C.white, rate = 1.5, life = { 0.7, 1.1 }, speed = { 0.1, 0.3 }, size = ns({ { 0, 0 }, { 0.4, 0.6 }, { 1, 0 } }), rot = NumberRange.new(60, 90) })
	sparkle(body, C.lav, 5, 0.25)
	aura(body, hex("8E86FF"), 3.8, 0.65)
	light(body, C.lav, 0.7, 7)
	attach(body, "Thruster", CF(0, -0.65, 0) * ANG(pi, 0, 0))
	trail(m, body, seq(RAINBOW), 0.75)
	return body, tip
end

------------------------------------------------------------------ 传说 / 限定 / 活动 · 本体加强特效（12-02 用户追加：「体内冒火」一类，做夸张）
-- 每款一层主题特效：体内冒焰（粒子从身体体积里往上冒）+ 环绕件（SpinFX）+ 闪烁件（PulseFX 快闪）。
local FIRE = "rbxasset://textures/particles/fire_main.dds"
-- 体内火焰：从 p 的体积往上冒；o.dark = 不发光的暗色火（黑焰），放在发光火后面
local function bodyFlame(p, name, colors, o)
	o = o or {}
	return emitter(p, { name = name, tex = FIRE, color = seq(colors), rate = o.rate or 16, life = o.life or { 0.5, 0.9 },
		speed = o.speed or { 1.2, 2.2 }, spread = Vector2.new(o.spread or 18, o.spread or 18), acc = V(0, o.acc or 3, 0), drag = 0.5,
		emission = o.dark and 0 or 1, z = o.dark and -1 or 0, rot = NumberRange.new(-30, 30),
		size = ns({ { 0, (o.size or 0.9) * 0.6 }, { 0.35, o.size or 0.9 }, { 1, 0 } }), transp = ns({ { 0, o.t0 or 0.25 }, { 0.7, 0.55 }, { 1, 1 } }) })
end
-- 闪电折线：一串细霓虹条，快速闪烁
local function bolt(m, name, pts, color, speed, w)
	for k = 1, #pts - 1 do pulse(rod(m, name, pts[k], pts[k + 1], w or 0.05, color, NEON), 0.05, 0.95, speed + k * 1.7) end
end
-- 竖立光轮（背后，面朝观察者）：cf 的 XY 平面
local function haloCF(y, z) return CF(0, y, z) * ANG(pi / 2, 0, 0) end

local ULTRA = {}

-- 月辉骑士 · 月光圣焰：白金色火焰从体内冒出、背后月光轮（光环 + 放射光芒）慢转、3 颗小月球环绕、月尘飘落
ULTRA.moon_4 = function(m, body)
	bodyFlame(body, "HolyFlame", { C.white, C.cream, C.gold }, { rate = 18, size = 1.0 })
	local hc = haloCF(0.35, 0.8)
	local halo = spinner(m, "MoonHalo", hc, 0.6)
	beamRing(host(halo, "HaloHost", hc), hc, 1.05, C.gold, 0.1, 0.05)
	beamRing(host(halo, "HaloHost", hc), hc, 0.8, C.cream, 0.05, 0.3)
	for k = 0, 11 do
		local a = k / 12 * pi * 2
		local r0, r1 = 1.15, k % 2 == 0 and 1.75 or 1.45
		pulse(rod(halo, "HaloRay", (hc * CF(cos(a) * r0, 0, sin(a) * r0)).Position, (hc * CF(cos(a) * r1, 0, sin(a) * r1)).Position, 0.06, k % 2 == 0 and C.gold or C.cream, NEON), 0.2, 0.5, 1.5 + (k % 3) * 0.5)
	end
	local orbit = spinner(m, "MoonOrbit", CF() * ANG(rad(12), 0, rad(-8)), 1.4)
	for k = 0, 2 do
		local a = k / 3 * pi * 2
		local o = ball(orbit, "MiniMoon", 0.26, CF(cos(a) * 1.45, sin(a * 2) * 0.15, sin(a) * 1.45), C.cream, NEON)
		light(o, C.gold, 0.4, 3)
		sparkle(o, C.gold, 4, 0.2)
	end
	emitter(host(m, "DustHost", CF(0, 1.3, 0)), { name = "MoonDust", tex = STAR, color = seq({ C.white, C.gold }), rate = 8, life = { 1.2, 1.8 }, speed = { 0.2, 0.6 }, acc = V(0, -0.8, 0), size = ns({ { 0, 0 }, { 0.3, 0.25 }, { 1, 0 } }), rot = NumberRange.new(-90, 90) })
end

-- 木卫指挥官 · 大红斑风暴：红黑烈焰（黑焰在后、红橙焰在前）、身边 4 道闪电快闪、脚下红色风暴漩涡快转、火星喷溅
ULTRA.jupiter_4 = function(m, body)
	bodyFlame(body, "BlackFlame", { hex("1A0608"), hex("3A0E0E"), hex("120406") }, { dark = true, rate = 14, size = 1.25, t0 = 0.1 })
	bodyFlame(body, "StormFlame", { hex("FFE36B"), hex("FF4D2E"), hex("B0101A") }, { rate = 20, size = 0.95 })
	bolt(m, "StormBolt", { V(-0.9, 0.9, 0.1), V(-1.1, 0.6, -0.1), V(-0.95, 0.4, 0), V(-1.25, 0.1, -0.15) }, hex("FFF6B0"), 11)
	bolt(m, "StormBolt", { V(0.5, 1.0, 0.4), V(0.75, 1.25, 0.3), V(0.6, 1.45, 0.5) }, hex("FFB0A0"), 9)
	bolt(m, "StormBolt", { V(-0.4, -0.9, -0.5), V(-0.7, -1.1, -0.4), V(-0.55, -1.3, -0.6) }, hex("FFF6B0"), 13)
	local vc = CF(0, -1.0, 0)
	local vortex = spinner(m, "StormVortex", vc, 3.2)
	beamRing(host(vortex, "VortexHost", vc), vc, 0.75, seq({ hex("FF4D2E"), hex("3A0E0E") }), 0.14, 0.1)
	beamRing(host(vortex, "VortexHost", vc * CF(0, -0.12, 0)), vc * CF(0, -0.12, 0), 1.1, seq({ C.orange, hex("B0101A") }), 0.1, 0.25)
	for k = 0, 5 do
		local a = k / 6 * pi * 2
		pulse(box(vortex, "VortexStreak", V(0.08, 0.05, 0.45), vc * CF(cos(a) * 0.95, -0.06, sin(a) * 0.95) * ANG(0, -a, 0), k % 2 == 0 and C.orange or hex("FF4D2E"), NEON), 0.15, 0.5, 4 + k)
	end
	emitter(body, { name = "StormEmbers", tex = SPARK, color = seq({ hex("FFE36B"), hex("FF4D2E") }), rate = 14, life = { 0.5, 0.9 }, speed = { 2, 4 }, acc = V(0, 2, 0), drag = 1.5, size = ns({ { 0, 0.25 }, { 1, 0 } }) })
	light(body, hex("FF4D2E"), 0.8, 9)
end

-- 海王三叉 · 深海冰暴：冰蓝火焰（冰焰）、两圈冰棱反向环绕、三叉戟顶端电光、气泡上浮
ULTRA.neptune_4 = function(m, body)
	bodyFlame(body, "FrostFlame", { C.white, C.cyan, hex("2F6BFF") }, { rate = 18, size = 1.0 })
	local r1 = spinner(m, "IceOrbit", CF(), 1.6)
	for k = 0, 5 do
		local a = k / 6 * pi * 2
		local sp = cone(r1, "OrbitShard", 0.24, 0.6, CF(cos(a) * 1.55, (k % 2 == 0) and 0.35 or -0.25, sin(a) * 1.55) * ANG(0, -a, 0) * ANG(0, 0, -pi / 2), k % 2 == 0 and C.ice or C.cyan, k % 2 == 0 and GLASS or NEON)
		sp.Transparency = k % 2 == 0 and 0.15 or 0.3
	end
	local r2c = CF() * ANG(rad(20), 0, rad(-15))
	local r2 = spinner(m, "IceOrbit2", r2c, -2.4)
	beamRing(host(r2, "IceRingHost", r2c), r2c, 1.2, seq({ C.white, C.cyan }), 0.06, 0.3)
	for k = 0, 3 do
		local a = k / 4 * pi * 2 + 0.4
		pulse(ball(r2, "IceMote", 0.18, r2c * CF(cos(a) * 1.2, 0, sin(a) * 1.2), C.white, NEON), 0.05, 0.4, 3 + k)
	end
	local top = V(1.15, 1.6, -0.2)
	bolt(m, "TridentBolt", { top, top + V(0.25, 0.3, 0), top + V(0.05, 0.5, -0.1), top + V(0.3, 0.8, 0) }, C.cyan, 12)
	bolt(m, "TridentBolt", { top, top + V(-0.3, 0.25, 0.05), top + V(-0.15, 0.55, 0), top + V(-0.4, 0.75, 0.1) }, C.white, 10)
	emitter(host(m, "BoltHost", CF(top)), { name = "TridentZap", tex = SPARK, color = seq({ C.white, C.cyan }), rate = 12, life = { 0.2, 0.4 }, speed = { 2, 4 }, size = ns({ { 0, 0.25 }, { 1, 0 } }) })
	emitter(host(m, "BubbleHost", CF(0, -1.0, 0)), { name = "Bubbles", tex = SOFT, color = seq({ C.ice, C.iceB }), rate = 6, life = { 1.4, 2.2 }, speed = { 0.6, 1.2 }, spread = Vector2.new(35, 35), acc = V(0, 0.5, 0), size = ns({ { 0, 0.15 }, { 1, 0.35 } }), transp = ns({ { 0, 0.4 }, { 1, 1 } }) })
end

-- 黄金工匠 · 黄金熔炉：熔金火焰、背后双齿轮（大正转小反转）、5 枚金币环绕、金色星芒
ULTRA.limited_1 = function(m, body)
	bodyFlame(body, "MoltenFlame", { hex("FFF4C2"), C.gold, C.orange }, { rate = 18, size = 0.95 })
	local function gear(name, cf, r, teeth, speed)
		local g = spinner(m, name, cf, speed)
		beamRing(host(g, "GearHost", cf), cf, r, C.gold, 0.14, 0.05)
		for k = 0, teeth - 1 do
			local a = k / teeth * pi * 2
			box(g, "GearTooth", V(0.2, 0.08, 0.26), cf * CF(cos(a) * (r + 0.12), 0, sin(a) * (r + 0.12)) * ANG(0, -a, 0), k % 2 == 0 and C.gold or C.goldD, NEON)
		end
		for k = 0, 2 do
			local a = k / 3 * pi * 2
			box(g, "GearSpoke", V(r * 2 * 0.95, 0.05, 0.07), cf * ANG(0, a, 0), C.goldD, MET)
		end
		return g
	end
	gear("BigGear", haloCF(0.2, 0.8), 1.05, 12, 0.7)
	gear("SmallGear", haloCF(0.95, 0.95) * CF(0.95, 0, 0), 0.45, 8, -1.6)
	local cc = CF() * ANG(rad(-14), 0, rad(10))
	local coins = spinner(m, "CoinOrbit", cc, 1.8)
	for k = 0, 4 do
		local a = k / 5 * pi * 2
		local p = cc * CF(cos(a) * 1.45, 0, sin(a) * 1.45)
		local c = cyl(coins, "Coin", 0.36, 0.06, p * ANG(0, -a, 0) * ANG(pi / 2, 0, 0), C.gold, NEON)
		pulse(c, 0.05, 0.3, 2 + k * 0.4)
		sparkle(c, hex("FFF4C2"), 3, 0.2)
	end
	emitter(body, { name = "GoldGlint", tex = STAR, color = seq({ C.white, C.gold }), rate = 3, life = { 0.6, 1.0 }, speed = { 0.4, 1 }, size = ns({ { 0, 0 }, { 0.4, 0.9 }, { 1, 0 } }), rot = NumberRange.new(60, 90) })
	aura(body, C.gold, 4.4, 0.6)
end

-- 霓虹喵 · 赛博霓虹：粉紫电焰、粉 / 青两道交叉光环反向转（各带一颗电子）、身边故障方块快闪、电火花
ULTRA.limited_2 = function(m, body)
	bodyFlame(body, "NeonFlame", { C.white, C.pink, hex("7A3CFF") }, { rate = 18, size = 0.9 })
	for i, spec in ipairs({ { rad(62), 0, C.pink, 2.2, 1.35 }, { rad(-62), rad(30), C.cyan, -2.8, 1.25 } }) do
		local cf = CF() * ANG(spec[1], 0, spec[2])
		local ring = spinner(m, "CyberRing" .. i, cf, spec[4])
		beamRing(host(ring, "CyberHost", cf), cf, spec[5], spec[3], 0.08, 0.05)
		local e = ball(ring, "Electron", 0.22, cf * CF(spec[5], 0, 0), C.white, NEON)
		light(e, spec[3], 0.5, 3)
		emitter(e, { name = "ElectronTrail", tex = SOFT, color = spec[3], rate = 12, life = { 0.25, 0.4 }, speed = { 0, 0 }, size = ns({ { 0, 0.4 }, { 1, 0 } }), transp = ns({ { 0, 0.3 }, { 1, 1 } }) })
	end
	local glitch = { { -0.95, 0.55, -0.2 }, { 0.95, 0.7, 0.1 }, { -1.15, -0.3, 0.3 }, { 1.0, -0.55, -0.3 }, { -0.4, 1.05, 0.3 }, { 0.5, -1.0, 0.2 }, { 1.25, 0.15, 0.4 }, { -0.7, -0.85, -0.4 } }
	for k, g in ipairs(glitch) do
		local s = 0.12 + (k % 3) * 0.06
		pulse(box(m, "Glitch", V(s * 1.6, s, 0.04), CF(g[1], g[2], g[3]), k % 2 == 0 and C.cyan or C.pink, NEON), 0.1, 0.9, 7 + k * 1.3)
	end
	emitter(body, { name = "NeonZap", tex = SPARK, color = seq({ C.white, C.cyan, C.pink }), rate = 12, life = { 0.15, 0.3 }, speed = { 3, 5 }, size = ns({ { 0, 0.22 }, { 1, 0 } }) })
	aura(body, C.pink, 4.2, 0.6)
end

-- 像素龙 · 红黑魔焰：黑焰在后、血红火焰在前，从体内往上冒；眼睛变红光；8 块像素火块环绕；手上多一股黑火吐息
ULTRA.limited_3 = function(m, body)
	bodyFlame(body, "BlackFlame", { hex("0D0306"), hex("2A0A12"), hex("0A0204") }, { dark = true, rate = 16, size = 1.35, t0 = 0.05, acc = 4 })
	bodyFlame(body, "DemonFlame", { hex("FFB36B"), hex("FF2A2A"), hex("7A0010") }, { rate = 20, size = 1.0, acc = 4 })
	for _, sx in ipairs({ -1, 1 }) do
		pulse(box(m, "DemonEye", V(0.16, 0.2, 0.04), CF(sx * 0.25, 0.18, -0.64), hex("FF2A2A"), NEON), 0, 0.3, 4)
	end
	local pc = CF() * ANG(0, 0, rad(10))
	local pix = spinner(m, "PixelEmbers", pc, 1.5)
	local cols = { hex("FF2A2A"), hex("FF7A1A"), hex("FFD050"), hex("2A0A12") }
	for k = 0, 7 do
		local a = k / 8 * pi * 2
		local s = (k % 2 == 0) and 0.22 or 0.15
		local p = box(pix, "PixelEmber", V(s, s, s), pc * CF(cos(a) * 1.4, sin(a * 3) * 0.3, sin(a) * 1.4) * ANG(a, a, 0), cols[k % 4 + 1], k % 4 == 3 and SMOOTH or NEON)
		if k % 4 ~= 3 then pulse(p, 0.05, 0.4, 3 + k * 0.5) end
	end
	local tipP = V(1.1, -0.1, -0.15) + V(0.95, 0, -0.1)
	emitter(host(m, "BlackBreathHost", CFrame.lookAt(tipP, tipP + V(1, 0, -0.2))), { name = "BlackBreath", tex = FIRE, color = seq({ hex("2A0A12"), hex("0D0306") }), emission = 0, rate = 12, life = { 0.35, 0.6 }, speed = { 3, 4.5 }, dir = Enum.NormalId.Front, spread = Vector2.new(15, 15), size = ns({ { 0, 0.3 }, { 1, 1.0 } }), transp = ns({ { 0, 0.2 }, { 1, 1 } }), z = -1 })
	aura(body, hex("FF2A2A"), 4.4, 0.55)
	light(body, hex("FF2A2A"), 0.9, 9)
end

-- 鲲宝 · 星河：身下两条星河旋臂慢转、头顶星冠、星云柔光团、星光上浮
ULTRA.kun = function(m, body)
	local gc = CF(0, -0.2, 0.1) * ANG(rad(-12), 0, rad(6))
	local gal = spinner(m, "GalaxyArms", gc, 0.9)
	local cols = { C.white, hex("FF9AE8"), C.lav, hex("7FD8FF") }
	for arm2 = 0, 1 do
		for k = 0, 9 do
			local t = k / 9
			local a = arm2 * pi + t * pi * 1.3
			local r = 0.95 + t * 0.85
			pulse(ball(gal, "GalaxyStar", 0.16 - t * 0.08, gc * CF(cos(a) * r, 0, sin(a) * r), cols[k % 4 + 1], NEON), 0.05 + t * 0.3, 0.4, 1.5 + k * 0.3)
		end
	end
	beamRing(host(gal, "GalaxyHost", gc), gc, 1.35, seq({ hex("FF9AE8"), C.lav, hex("7FD8FF") }), 0.3, ns({ { 0, 0.75 }, { 1, 0.75 } }))
	local sc = CF(0, 0.85, 0)
	local crown = spinner(m, "StarCrown", sc, 1.2)
	beamRing(host(crown, "CrownHost", sc), sc, 0.45, C.lav, 0.05, 0.2)
	for k = 0, 4 do
		local a = k / 5 * pi * 2
		local p = sc * CF(cos(a) * 0.45, 0.05, sin(a) * 0.45)
		for j = 0, 1 do box(crown, "CrownStar", V(0.2, 0.06, 0.06), p * ANG(0, 0, j * pi / 2 + pi / 4), C.white, NEON) end
	end
	emitter(body, { name = "Nebula", tex = SOFT, color = seq({ hex("FF9AE8"), hex("8E86FF"), hex("7FD8FF") }), rate = 4, life = { 1.5, 2.2 }, speed = { 0.3, 0.6 }, size = ns({ { 0, 0.8 }, { 1, 1.8 } }), transp = ns({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }), z = -1 })
	emitter(body, { name = "StarRise", tex = STAR, color = seq({ C.white, hex("FF9AE8") }), rate = 6, life = { 1.0, 1.6 }, speed = { 0.6, 1.2 }, spread = Vector2.new(30, 30), acc = V(0, 0.8, 0), size = ns({ { 0, 0 }, { 0.3, 0.35 }, { 1, 0 } }), rot = NumberRange.new(-90, 90) })
end

------------------------------------------------------------------ 入口
local KIND = { limited_1 = "limited", limited_2 = "limited", limited_3 = "limited", kun = "event" }
local function rarityOf(id)
	if KIND[id] then return 4 end
	return tonumber(id:match("_(%d)$")) or 1
end

function RK.build(id)
	local f = BUILD[id]
	assert(f, "RobotKit: unknown robot " .. tostring(id))
	local m = Instance.new("Model")
	m.Name = "Robot_" .. id
	local body, tip = f(m)
	if ULTRA[id] then ULTRA[id](m, body) end
	m.PrimaryPart = body
	m.WorldPivot = CF()
	m:SetAttribute("RobotId", id)
	m:SetAttribute("Rarity", rarityOf(id))
	m:SetAttribute("Kind", KIND[id] or "egg")
	if tip then attach(body, "ToolTip", tip) end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end
	end
	return m
end

return RK
