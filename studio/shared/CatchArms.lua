--[[
	CatchArms · 回收支架 L1–L6 + 张开 / 合拢两态（ReplicatedStorage.OrbitShared.CatchArms）
	12-02 M6：L5 极光（青紫水晶柱 + 极光丝带 + 磁力爪 + 柱顶光帘，臂高 12.5）、L6 星环（白金柱 + 三道星环 + C 形金爪 + 金冠彩虹宝石，臂高 13），
	按原画 A-C3；两级都给台面加一圈外环（Base 上）。动画（丝带 / 星环 / 碎片自转、彩虹、呼吸）在 Play 里由客户端 RocketFX 驱动。
	A3：L1 灰 6.5 / L2 蓝 8 / L3 橙 10 / L4 金 12 带光点；升级后外形变长、变色。
	11-24 用户反馈：L3 要更有机械感和金属质感（钢、镀铬、工字钢、油缸），L4 要更有科技感、更炫（悬浮分段、能量线、全息环、能量夹爪）。
	结构：CatchArms(Model, 属性 Level / Pose) → Base（静止的地脚 + 铰链座）+ Arm_L / Arm_R（可动）。
	每只臂的 WorldPivot 就是铰链（地脚顶面），属性 ClosedPivot 记录合拢姿态；
	A.setPose(arms, alpha)：0 = 合拢（夹住火箭），1 = 张开外倾 28°（返航时），可在运行时用 NumberValue 补间。
	臂的本地坐标：+X 朝外、−X 朝火箭；火箭机身表面在 x = −4.2（臂距台心 6.2，机身半径 2）。
]]

local B = require(script.Parent.BuildLib)
local hex = B.hex
local C = B.C
local V = Vector3.new
local NEON = Enum.Material.Neon
local CS = game:GetService("CollectionService")

local A = {}

A.LEVELS = {
	{ name = "Basic Catcher", bonus = 10, win = 0.16, cost = 50, color = hex("9AA3B5"), h = 6.5, foot = 0.5 },
	{ name = "Hydraulic Catcher", bonus = 25, win = 0.22, cost = 140, color = hex("3EA0FF"), h = 8, foot = 0.6 },
	{ name = "Heavy Catcher", bonus = 55, win = 0.28, cost = 320, color = hex("FF8A2E"), h = 10, foot = 0.8 },
	{ name = "Starlight Catcher", bonus = 110, win = 0.36, cost = 20000, color = hex("FFD43D"), h = 12, foot = 0.7 },
	-- 12-02 M6：L5 / L6 数值取 Economy.BRACKET（固定 3,000 / 9,000、分成 20% / 25%、窗口 0.42 / 0.48、升级 L4→5 20,000、L5→6 300,000）
	{ name = "Aurora Catcher", bonus = 3000, share = 0.2, win = 0.42, cost = 300000, color = hex("4FE3D0"), h = 12.5, foot = 0.7 },
	{ name = "Halo Catcher", bonus = 9000, share = 0.25, win = 0.48, cost = nil, color = hex("FF9A2E"), h = 13, foot = 0.7 },
}
A.ARM_X = 6.2
A.DECK_Y = 1.5 -- 发射台台面高度
A.OPEN_ANGLE = math.rad(28)

------------------------------------------------------------------ 各级造型（H = 铰链框架，y 从铰链算起，yt = 立柱顶）
local function armL1(H, yt, col, m)
	B.box(V(1, yt, 1), H * CFrame.new(0, yt / 2, 0), { Name = "Post", Color = col }, m)
	B.box(V(2.6, 0.9, 1.1), H * CFrame.new(-1.3, yt - 0.45, 0), { Name = "Arm", Color = col }, m)
	B.box(V(0.4, 1.5, 1.6), H * CFrame.new(-2.6, yt - 0.6, 0), { Name = "Clamp", Color = C.graphite }, m)
end

local function armL2(H, yt, col, m) -- 液压：石墨套筒 + 镀铬活塞杆 + 蓝色头部 + 两侧小油缸
	local sy = yt * 0.55
	B.box(V(1.2, sy, 1.2), H * CFrame.new(0, sy / 2, 0), { Name = "Sleeve", Color = C.graphite2 }, m)
	B.box(V(1.4, 0.3, 1.4), H * CFrame.new(0, sy, 0), { Name = "Collar", Color = col }, m)
	B.cylAt(0.7, sy, yt - 0.9 - sy, H, { Name = "Rod", Color = C.metal, Material = Enum.Material.Metal }, m)
	B.box(V(1.3, 1.0, 1.3), H * CFrame.new(0, yt - 0.5, 0), { Name = "Head", Color = col }, m)
	for _, z in ipairs({ -0.78, 0.78 }) do
		B.cylAt(0.32, 0.3, sy - 0.2, H * CFrame.new(0.15, 0, z), { Name = "Piston", Color = C.metal, Material = Enum.Material.Metal }, m)
	end
	B.box(V(3.0, 0.8, 1.1), H * CFrame.new(-1.6, yt - 0.5, 0), { Name = "Arm", Color = col }, m)
	B.box(V(0.5, 2.2, 1.7), H * CFrame.new(-2.95, yt - 1.1, 0), { Name = "Clamp", Color = C.graphite }, m)
	B.box(V(0.12, 1.8, 1.3), H * CFrame.new(-3.24, yt - 1.15, 0), { Name = "ClampPad", Color = col }, m)
end

-- 金属件：钢、深钢、镀铬（L3 重型的机械感、L4 的金属点缀）
local MET = Enum.Material.Metal
local STEEL, STEEL_D, CHROME = hex("8E96A8"), hex("4A5064"), hex("D5DAE3")
local GOLD_GLOW = hex("FFE08A")
local function steel(name, c) return { Name = name, Color = c or STEEL, Material = MET, Reflectance = 0.06 } end
-- 两点之间的圆柱（油缸、软管）
local function cylBetween(a, b, d, props, parent)
	local pr = table.clone(props)
	pr.Shape = Enum.PartType.Cylinder
	pr.Size = V((b - a).Magnitude, d, d)
	pr.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
	return B.part(pr, parent)
end
local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	CS:AddTag(p, "PulseFX")
	return p
end

-- L3 重型（11-24 用户要求更有机械感、金属质感）：
-- 工字钢双轨 + 每格交叉斜撑 + 横向连接板；螺栓固定的关节圆盘；橙色腹板 + 钢翼缘的工字钢臂（铆钉、警示条）；
-- 尾端配重块；镀铬大油缸 + 液压软管；深钢夹爪 + 镀铬锯齿。橙色只留在腹板、盖板和油缸色环上。
local function armL3(H, yt, col, m)
	local function at(x, y, z) return H * CFrame.new(x, y, z) end
	local function P(x, y, z) return (H * CFrame.new(x, y, z)).Position end
	-- 立柱：两根工字钢（钢芯 + 前后深钢翼缘）
	for _, x in ipairs({ -0.6, 0.6 }) do
		B.box(V(0.34, yt, 0.5), at(x, yt / 2, 0), steel("Rail"), m)
		for _, z in ipairs({ -0.3, 0.3 }) do
			B.box(V(0.5, yt, 0.1), at(x, yt / 2, z), steel("RailFlange", STEEL_D), m)
		end
	end
	-- 四格交叉斜撑 + 横向连接板
	local top = yt - 1.6
	for k = 0, 3 do
		local y0, y1 = 0.3 + top * k / 4, 0.3 + top * (k + 1) / 4
		B.beamBetween(P(-0.6, y0, 0), P(0.6, y1, 0), 0.14, 0.2, steel("Brace", STEEL_D), m)
		B.beamBetween(P(0.6, y0, 0), P(-0.6, y1, 0), 0.14, 0.2, steel("Brace", STEEL_D), m)
		B.box(V(1.6, 0.18, 0.62), at(0, y1, 0), steel("Tie"), m)
	end
	-- 臂与立柱的关节：两侧钢圆盘 + 橙色轴帽 + 4 颗镀铬螺栓
	local AY = yt - 0.8
	local J = at(0, AY, 0)
	for _, z in ipairs({ -0.42, 0.42 }) do
		B.discZ(1.9, 0.2, J * CFrame.new(0, 0, z), steel("JointPlate"), m)
		B.discZ(0.8, 0.26, J * CFrame.new(0, 0, z * 1.15), { Name = "JointCap", Color = col }, m)
		for b = 0, 3 do
			local a = math.rad(45 + 90 * b)
			B.ball(0.2, J * CFrame.new(math.cos(a) * 0.66, math.sin(a) * 0.66, z * 1.2), { Name = "Bolt", Color = CHROME, Material = MET }, m)
		end
	end
	-- 工字钢臂：橙色腹板 + 上下钢翼缘 + 铆钉 + 警示条
	B.box(V(3.9, 1.0, 0.5), at(-1.45, AY, 0), { Name = "Arm", Color = col }, m)
	for _, dy in ipairs({ 0.6, -0.6 }) do
		B.box(V(3.9, 0.2, 1.15), at(-1.45, AY + dy, 0), steel("Flange"), m)
		for i = 0, 4 do
			for _, z in ipairs({ -0.5, 0.5 }) do
				B.ball(0.13, at(0.2 - i * 0.85, AY + dy + (dy > 0 and 0.11 or -0.11), z), { Name = "Rivet", Color = CHROME, Material = MET }, m)
			end
		end
	end
	for i = 0, 3 do
		for _, z in ipairs({ -0.27, 0.27 }) do
			B.box(V(0.26, 0.85, 0.04), at(-0.55 - i * 0.72, AY, z) * CFrame.Angles(0, 0, math.rad(35)), { Name = "Hazard", Color = C.yellow }, m)
		end
	end
	-- 尾端配重
	B.box(V(1.0, 1.5, 1.3), at(1.05, AY, 0), steel("Counterweight", STEEL_D), m)
	B.box(V(1.04, 0.26, 1.34), at(1.05, AY + 0.42, 0), { Name = "WeightBand", Color = col }, m)
	-- 夹爪：深钢爪体 + 橙色盖板 + 镀铬锯齿（菱形齿朝火箭）
	local CY = AY - 1.25
	B.box(V(0.8, 3.0, 2.0), at(-3.35, CY, 0), steel("Clamp", STEEL_D), m)
	B.box(V(0.86, 0.3, 2.06), at(-3.35, CY + 1.4, 0), { Name = "ClampCap", Color = col }, m)
	for t = 0, 5 do
		B.box(V(0.3, 0.3, 1.8), at(-3.76, CY - 1.15 + t * 0.46, 0) * CFrame.Angles(0, 0, math.pi / 4), { Name = "Tooth", Color = CHROME, Material = MET, Reflectance = 0.2 }, m)
	end
	-- 外侧大油缸：深钢套筒（橙色色环）+ 镀铬活塞杆 + 两端耳座 + 液压软管
	local p0, p1 = P(1.35, 0.5, 0), P(0.8, yt - 2.4, 0)
	local mid = p0:Lerp(p1, 0.55)
	cylBetween(p0, mid, 0.64, steel("Sleeve", STEEL_D), m)
	cylBetween(p0:Lerp(mid, 0.4), p0:Lerp(mid, 0.55), 0.68, { Name = "SleeveBand", Color = col }, m)
	cylBetween(mid, p1, 0.32, { Name = "Rod", Color = CHROME, Material = MET, Reflectance = 0.3 }, m)
	for _, p in ipairs({ p0, p1 }) do
		B.box(V(0.5, 0.5, 0.75), CFrame.new(p) * (H - H.Position), steel("Clevis"), m)
	end
	cylBetween(P(1.2, 1.2, 0.3), P(0.5, 2.4, 0.34), 0.13, { Name = "Hose", Color = C.graphite3 }, m)
	cylBetween(P(0.5, 2.4, 0.34), P(0.45, 4.2, 0.34), 0.13, { Name = "Hose", Color = C.graphite3 }, m)
end

-- L4 星辉（11-24 用户要求更有科技感、更炫）：
-- 三段悬浮立柱（下粗上细，段间是发光能量环）+ 前后凹槽里的金色能量线；两道反向旋转的金色全息环；
-- 白色流线臂（金色背鳍 + 发光底线 + 金色关节毂）；能量夹爪：两根白色叉齿 + 发光尖 + 中间的能量场（脉动 + 闪光）；
-- 外侧金色尾翼；顶部脉动光球 + 小全息环 + 星光粒子。动画在 Play 模式下由客户端 RocketFX 驱动。
local function armL4(H, yt, col, m)
	local function at(x, y, z) return H * CFrame.new(x, y, z) end
	local segs = { { 0, yt * 0.34, 1.2 }, { yt * 0.34 + 0.35, yt * 0.67, 1.04 }, { yt * 0.67 + 0.35, yt - 0.2, 0.9 } }
	for i, sg in ipairs(segs) do
		local y0, y1, w = sg[1], sg[2], sg[3]
		local h, yc = y1 - y0, (y0 + y1) / 2
		B.box(V(w, h, w), at(0, yc, 0), { Name = "Post", Color = C.white, Reflectance = 0.08 }, m)
		for _, sz in ipairs({ -1, 1 }) do
			B.box(V(0.34, h - 0.5, 0.06), at(0, yc, sz * (w / 2 + 0.01)), { Name = "Groove", Color = C.graphite3 }, m)
			B.deco(B.box(V(0.1, h - 0.7, 0.08), at(0, yc, sz * (w / 2 + 0.03)), { Name = "Conduit", Color = GOLD_GLOW, Material = NEON, Transparency = 0.05, CastShadow = false }, m))
		end
		B.box(V(w + 0.12, 0.2, w + 0.12), at(0, y1 - 0.1, 0), { Name = "Band", Color = col, Material = MET, Reflectance = 0.15 }, m)
		if i < 3 then
			local ring = B.cylAt(w * 0.8, y1, 0.35, H, { Name = "EnergyCollar", Color = GOLD_GLOW, Material = NEON, Transparency = 0.1, CastShadow = false }, m)
			B.deco(ring)
			pulse(ring, 0.05, 0.5, 4)
		end
	end
	-- 光环挂在会开合的臂上：SpinFollowParent 让客户端按臂的当前姿态算光环位置，
	-- 服务器 setPose 同步过来时不会把客户端转过的角度冲掉（否则开合补间时光环会抖）
	for _, hr in ipairs({
		B.fx.haloRing(at(0, yt * 0.34 + 0.18, 0) * CFrame.Angles(math.rad(12), 0, 0), 1.3, 14, GOLD_GLOW, 1.4, m),
		B.fx.haloRing(at(0, yt * 0.67 + 0.18, 0) * CFrame.Angles(math.rad(-12), 0, 0), 1.15, 12, GOLD_GLOW, -1.1, m),
	}) do
		hr:SetAttribute("SpinFollowParent", true)
	end
	-- 外侧金色尾翼（上大下小）
	B.wedge(V(0.25, 3.4, 1.4), at(0.66, yt - 2.6, 0) * CFrame.Angles(0, math.pi / 2, 0), { Name = "Fin", Color = col, Material = MET, Reflectance = 0.15 }, m)
	B.wedge(V(0.22, 2.2, 1.0), at(0.72, yt * 0.45, 0) * CFrame.Angles(0, math.pi / 2, 0), { Name = "Fin", Color = col, Material = MET, Reflectance = 0.15 }, m)
	-- 白色流线臂：金色背鳍 + 发光底线 + 金色关节毂
	local AY = yt - 0.75
	B.box(V(3.3, 0.75, 0.9), at(-1.45, AY, 0), { Name = "Arm", Color = C.white, Reflectance = 0.08 }, m)
	B.wedge(V(0.5, 0.45, 3.1), at(-1.55, AY + 0.6, 0) * CFrame.Angles(0, math.pi / 2, 0), { Name = "ArmFin", Color = col, Material = MET, Reflectance = 0.15 }, m)
	B.deco(B.box(V(3.1, 0.08, 0.94), at(-1.45, AY - 0.38, 0), { Name = "ArmGlow", Color = GOLD_GLOW, Material = NEON, Transparency = 0.1, CastShadow = false }, m))
	B.discZ(1.3, 1.1, at(0, AY, 0), { Name = "Hub", Color = col, Material = MET, Reflectance = 0.15 }, m)
	B.deco(B.discZ(0.5, 1.16, at(0, AY, 0), { Name = "HubCore", Color = GOLD_GLOW, Material = NEON, CastShadow = false }, m))
	-- 能量夹爪
	local CY = AY - 1.55
	B.box(V(0.5, 0.45, 2.1), at(-3.05, AY - 0.55, 0), { Name = "ClampHead", Color = col, Material = MET, Reflectance = 0.15 }, m)
	for _, z in ipairs({ -0.82, 0.82 }) do
		B.box(V(0.4, 2.4, 0.3), at(-3.05, CY, z), { Name = "Prong", Color = C.white }, m)
		B.deco(B.ball(0.36, at(-3.05, CY - 1.25, z), { Name = "ProngTip", Color = GOLD_GLOW, Material = NEON, CastShadow = false }, m))
	end
	local field = B.box(V(0.06, 2.2, 1.34), at(-3.05, CY, 0), { Name = "EnergyField", Color = GOLD_GLOW, Material = NEON, Transparency = 0.55, CastShadow = false }, m)
	B.deco(field)
	pulse(field, 0.45, 0.4, 6)
	B.fx.sparkles(field, GOLD_GLOW, 8, 0.25)
	-- 顶部光球 + 小全息环 + 星光
	local orb = B.fx.orb(at(0, yt + 0.6, 0), 0.8, GOLD_GLOW, m)
	B.fx.sparkles(orb, Color3.new(1, 1, 1), 4, 0.3)
	B.fx.haloRing(at(0, yt + 0.6, 0) * CFrame.Angles(math.rad(25), 0, 0), 0.85, 10, Color3.new(1, 1, 1), 2.2, m):SetAttribute("SpinFollowParent", true)
end

------------------------------------------------------------------ L5 / L6（12-02 M6，按原画 A-C3 定稿）
-- 水晶：Glass 在夜空下折成深蓝，改用浅青半透明 SmoothPlastic，柱芯极光透出来
local CRYSTAL = Enum.Material.SmoothPlastic
local AUR_T, AUR_P, AUR_G, AUR_D = hex("4FE3D0"), hex("A46BFF"), hex("6CFFB0"), hex("1E2A5A")
local AUR_L = hex("7FEFE2")
local HALO_O, HALO_Y, HALO_C, HALO_W = hex("FF9A2E"), hex("FFD050"), hex("FFF4C2"), hex("F4F6FB")
local GEM_R, GEM_B = hex("FF3D6E"), hex("4FB8FF")
local RAINBOW = { hex("FF5E7A"), hex("FF9A2E"), hex("FFD050"), hex("7CF29A"), hex("4FB8FF"), hex("6C7BFF"), hex("B46BFF") }
local function rainbowTag(p, off)
	p:SetAttribute("RainbowOffset", off or 0)
	CS:AddTag(p, "RainbowFX")
	return p
end
local function glow(name, c, t) return { Name = name, Color = c, Material = NEON, Transparency = t or 0.1, CastShadow = false } end
-- 挂在会开合的臂上、绕柱自转的子 Model（客户端 RocketFX 按臂当前姿态算位置）
local function spinner(name, pivot, speed, parent)
	local sm = B.model(name, parent)
	sm.WorldPivot = pivot
	sm:SetAttribute("SpinSpeed", speed)
	sm:SetAttribute("SpinFollowParent", true)
	CS:AddTag(sm, "SpinFX")
	return sm
end
-- 透明挂点（Beam 的 Attachment 挂在它上面）
local function host(name, cf, parent)
	return B.deco(B.box(V(0.2, 0.2, 0.2), cf, { Name = name, Transparency = 1, CastShadow = false }, parent))
end
local function attach(hostPart, cf)
	local a = Instance.new("Attachment")
	a.CFrame = hostPart.CFrame:ToObjectSpace(cf)
	a.Parent = hostPart
	return a
end
local function beam(a0, a1, color, width, transp, c0, c1, parent)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = typeof(color) == "ColorSequence" and color or ColorSequence.new(color)
	b.Width0, b.Width1 = width, width
	b.Transparency = typeof(transp) == "NumberSequence" and transp or NumberSequence.new(transp or 0.1)
	b.LightEmission, b.LightInfluence = 1, 0
	b.FaceCamera = true
	b.Segments = (c0 or 0) ~= 0 and 12 or 1
	b.CurveSize0, b.CurveSize1 = c0 or 0, c1 or 0
	b.Parent = parent
	return b
end
local function rainbowSeq(off)
	local kp = {}
	for i = 0, 6 do kp[#kp + 1] = ColorSequenceKeypoint.new(i / 6, RAINBOW[(i + (off or 0)) % 7 + 1]) end
	return ColorSequence.new(kp)
end
-- 圆环（4 段贝塞尔 Beam）：cf = 环心，环在 cf 的 XZ 平面
local function beamRing(hostPart, cf, r, color, width, transp)
	local k = 0.5523 * r
	local pts = {}
	for i = 0, 3 do
		local a = i * math.pi / 2
		local p = cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
		local tan = cf:VectorToWorldSpace(V(-math.sin(a), 0, math.cos(a)))
		pts[i] = attach(hostPart, CFrame.fromMatrix(p.Position, tan, cf.UpVector))
	end
	for i = 0, 3 do
		local c = color == "rainbow" and rainbowSeq(i * 2) or color
		beam(pts[i], pts[(i + 1) % 4], c, width, transp, k, -k, hostPart)
	end
end
-- 待机特效（12-02 用户「极光、星环支架上面添加符合主题的特效」）：粒子 + 点光，挂在透明 deco 件上
local SOFT = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png" -- 白色径向柔光
local STAR = "rbxasset://textures/glow.png" -- 星芒
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local function ns(pts)
	local kp = {}
	for _, p in ipairs(pts) do kp[#kp + 1] = NumberSequenceKeypoint.new(p[1], p[2]) end
	return NumberSequence.new(kp)
end
local function cs(list)
	local kp = {}
	for i, c in ipairs(list) do kp[#kp + 1] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #list - 1), c) end
	return ColorSequence.new(kp)
end
local function emitter(part, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = o.name
	pe.Texture = o.tex
	pe.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	pe.LightEmission, pe.LightInfluence = 1, 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1], o.speed[2])
	pe.SpreadAngle = o.spread or Vector2.new(0, 0)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.Drag = o.drag or 0
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = o.rot or NumberRange.new(0, 0)
	pe.Size = o.size
	pe.Transparency = o.transp
	pe.LockedToPart = o.locked or false
	pe.ZOffset = o.z or 0
	pe.Parent = part
	return pe
end
local function fxHost(name, size, cf, parent)
	return B.deco(B.box(size, cf, { Name = name, Transparency = 1, CastShadow = false }, parent))
end
local function light(part, c, brightness, range)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = c, brightness, range, false
	l.Parent = part
	return l
end

-- 竖直平面（H 的 XY 平面）里的一段弧：中心 (cx, cy)，半径 r，角度 a0 → a1（0 = +X 朝外，π = 朝火箭）
local function arcXY(H, cx, cy, r, a0, a1, n, w, d, props, parent, each)
	for i = 0, n - 1 do
		local a = a0 + (a1 - a0) * (i + 0.5) / n
		local len = r * math.abs(a1 - a0) / n * 1.15
		local p = B.box(V(len, w, d), H * CFrame.new(cx + math.cos(a) * r, cy + math.sin(a) * r, 0) * CFrame.Angles(0, 0, a + math.pi / 2), props, parent)
		if each then each(p, i) end
	end
end

-- L5 极光（原画 A-C3）：下宽上窄的青色水晶立柱（三段，深蓝套环 + 青色光缝，柱芯青紫两道极光）；
-- 紫 / 绿两条极光丝带 S 形绕柱慢转；水晶菱形关节；深蓝流线臂 + 紫色背鳍 + 青色底光；
-- 磁力爪：上下两片深蓝弯爪（青色爪尖）+ 中间三道青色磁场弧（呼吸）；柱顶一排竖向极光光帘 + 绿色光环。连光帘总高约 15.5。
local function armL5(H, yt, col, m)
	local function at(x, y, z) return H * CFrame.new(x, y, z) end
	local segs = { { 0, yt * 0.36, 1.36 }, { yt * 0.36 + 0.3, yt * 0.68, 1.16 }, { yt * 0.68 + 0.3, yt - 0.35, 0.98 } }
	for i, sg in ipairs(segs) do
		local y0, y1, w = sg[1], sg[2], sg[3]
		local h, yc = y1 - y0, (y0 + y1) / 2
		B.box(V(w, h, w), at(0, yc, 0), { Name = "Post", Color = AUR_L, Material = CRYSTAL, Transparency = 0.3, Reflectance = 0.15 }, m)
		-- 柱芯两道极光（青 / 紫）
		B.deco(B.box(V(0.22, h - 0.2, 0.22), at(-0.14, yc, 0.12), glow("AuroraCore", AUR_T, 0.15), m))
		B.deco(B.box(V(0.16, h - 0.4, 0.16), at(0.16, yc, -0.14), glow("AuroraCore", AUR_P, 0.25), m))
		-- 晶棱高光（前后两条竖亮线）
		for _, sz in ipairs({ -1, 1 }) do
			B.deco(B.box(V(0.06, h - 0.3, 0.06), at(-w / 2 + 0.05, yc, sz * (w / 2 - 0.05)), glow("Facet", hex("D9FFF8"), 0.35), m))
		end
		if i < 3 then
			B.box(V(w + 0.16, 0.3, w + 0.16), at(0, y1 + 0.15, 0), { Name = "Band", Color = AUR_D, Material = MET, Reflectance = 0.1 }, m)
			local seam = B.box(V(w + 0.2, 0.08, w + 0.2), at(0, y1 + 0.15, 0), glow("BandGlow", AUR_T, 0.1), m)
			B.deco(seam)
			pulse(seam, 0.1, 0.4, 2.2)
		end
	end
	-- 紫 / 绿极光丝带：螺旋 Beam，挂在绕柱慢转的子 Model 上
	local rib = spinner("AuroraRibbons", at(0, 0, 0), 0.5, m)
	local hp = host("RibbonHost", at(0, yt / 2, 0), rib)
	for k, c in ipairs({ AUR_P, AUR_G }) do
		local prev
		local n, turns = 20, 1.6
		for i = 0, n do
			local t = i / n
			local a = (k - 1) * math.pi + t * turns * 2 * math.pi
			local r = 1.05 - 0.3 * t
			local y = 0.5 + (yt - 1.6) * t
			local cur = attach(hp, at(math.cos(a) * r, y, math.sin(a) * r))
			if prev then
				beam(prev, cur, c, 0.3, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.15) }), 0, 0, hp)
			end
			prev = cur
		end
	end
	-- 水晶菱形关节（臂根）
	local AY = yt - 0.75
	local hub = B.box(V(1.05, 1.05, 1.05), at(0, AY, 0) * CFrame.Angles(0, 0, math.pi / 4), { Name = "Hub", Color = AUR_L, Material = CRYSTAL, Transparency = 0.2, Reflectance = 0.2 }, m)
	light(hub, AUR_T, 0.7, 8)
	B.deco(B.box(V(0.5, 0.5, 1.1), at(0, AY, 0) * CFrame.Angles(0, 0, math.pi / 4), glow("HubCore", AUR_T, 0.05), m))
	-- 深蓝流线臂：前端收窄 + 紫色背鳍 + 青色底光
	B.box(V(2.2, 0.7, 0.85), at(-1.35, AY, 0), { Name = "Arm", Color = AUR_D, Material = MET, Reflectance = 0.12 }, m)
	B.wedge(V(0.85, 0.7, 0.8), at(-2.85, AY, 0) * CFrame.Angles(0, math.pi / 2, 0), { Name = "ArmTip", Color = AUR_D, Material = MET, Reflectance = 0.12 }, m)
	-- 背鳍：靠柱一端高、向爪子斜下（WedgePart 薄端在本地 −Z → 转到 −X）
	B.wedge(V(0.24, 0.75, 2.4), at(-1.35, AY + 0.72, 0) * CFrame.Angles(0, math.pi / 2, 0), { Name = "ArmFin", Color = AUR_P, Material = CRYSTAL, Reflectance = 0.12 }, m)
	B.deco(B.box(V(2.9, 0.08, 0.9), at(-1.6, AY - 0.37, 0), glow("ArmGlow", AUR_T, 0.1), m))
	-- 磁力爪：C 形开口朝火箭；上下两片弯爪 + 背板 + 青色爪尖
	local CX, CY = -3.15, AY - 0.75
	B.box(V(0.45, 2.0, 1.4), at(CX + 0.75, CY, 0), { Name = "Clamp", Color = AUR_D, Material = MET, Reflectance = 0.12 }, m)
	for _, s in ipairs({ 1, -1 }) do
		arcXY(H, CX, CY, 0.95, s * math.rad(20), s * math.rad(140), 4, 0.32, 1.2, { Name = "Claw", Color = AUR_D, Material = MET, Reflectance = 0.12 }, m)
		arcXY(H, CX, CY, 0.78, s * math.rad(25), s * math.rad(135), 3, 0.08, 1.24, glow("ClawEdge", AUR_T, 0.15), m, function(p) B.deco(p) end)
		B.deco(B.ball(0.36, at(CX + math.cos(math.rad(145)) * 0.95, CY + s * math.sin(math.rad(145)) * 0.95, 0), glow("ClawTip", AUR_T, 0.05), m))
	end
	-- 三道磁场弧（凸向火箭，呼吸 + 闪点）
	for j, dx in ipairs({ 0.15, -0.15, -0.45 }) do
		arcXY(H, CX + 0.55 + dx, CY, 0.62 + 0.1 * j, math.rad(135), math.rad(225), 4, 0.07, 0.07, glow("MagField", AUR_T, 0.3), m, function(p)
			B.deco(p)
			pulse(p, 0.3, 0.5, 3 + j * 0.7)
		end)
	end
	B.fx.sparkles(B.deco(B.box(V(0.1, 1.2, 0.8), at(CX - 0.2, CY, 0), { Name = "FieldCore", Transparency = 1, CastShadow = false }, m)), AUR_T, 6, 0.22)
	-- 柱顶：一圈竖向极光光帘（Beam，下青绿上紫、往上渐隐，随光环慢转）+ 绿色光环
	local top = yt - 0.35
	B.box(V(1.2, 0.3, 1.2), at(0, top + 0.15, 0), { Name = "Cap", Color = AUR_D, Material = MET, Reflectance = 0.1 }, m)
	B.deco(B.box(V(1.26, 0.08, 1.26), at(0, top + 0.3, 0), glow("CapGlow", AUR_T, 0.1), m))
	local curtain = spinner("AuroraCurtain", at(0, top, 0), -0.35, m)
	local ch = host("CurtainHost", at(0, top + 1.3, 0), curtain)
	local cseq = ColorSequence.new({ ColorSequenceKeypoint.new(0, AUR_T), ColorSequenceKeypoint.new(0.45, AUR_G), ColorSequenceKeypoint.new(1, AUR_P) })
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local r = 0.5 + 0.08 * (i % 2)
		local h = 2.0 + 0.5 * ((i * 7) % 3) / 2
		local a0 = attach(ch, at(math.cos(a) * r, top + 0.32, math.sin(a) * r))
		local a1 = attach(ch, at(math.cos(a) * (r + 0.12), top + 0.32 + h, math.sin(a) * (r + 0.12)))
		local b = beam(a0, a1, cseq, 0.32, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1) }), 0, 0, ch)
		b.Width1 = 0.2
	end
	local halo = spinner("HaloRing", at(0, top + 3.0, 0), 0.8, m)
	beamRing(host("HaloHost", at(0, top + 3.0, 0), halo), at(0, top + 3.0, 0), 0.95, AUR_G, 0.16, 0.1)
	local core = B.deco(B.box(V(1.2, 2.4, 1.2), at(0, top + 1.6, 0), { Name = "CurtainCore", Transparency = 1, CastShadow = false }, m))
	B.fx.sparkles(core, AUR_G, 5, 0.25)
	light(core, AUR_G, 0.6, 6)
	-- 特效：柱身极光雾（青 → 绿 → 紫柔光团沿柱缓缓上升）
	emitter(fxHost("AuroraMistHost", V(1.5, yt - 1.6, 1.5), at(0, yt / 2 - 0.3, 0), m), {
		name = "AuroraMist", tex = SOFT, color = cs({ AUR_T, AUR_G, AUR_P }), rate = 7, life = { 2.4, 3.4 }, speed = { 0.5, 1.0 },
		spread = Vector2.new(10, 10), rot = NumberRange.new(-15, 15),
		size = ns({ { 0, 0.5 }, { 0.5, 1.3 }, { 1, 0.9 } }), transp = ns({ { 0, 1 }, { 0.25, 0.55 }, { 0.75, 0.65 }, { 1, 1 } }),
	})
	-- 特效：光帘顶端飘出的极光光点（绿 → 紫，上升渐隐）
	emitter(fxHost("AuroraRiseHost", V(1.3, 0.4, 1.3), at(0, top + 2.4, 0), m), {
		name = "AuroraRise", tex = SOFT, color = cs({ AUR_G, AUR_P }), rate = 4, life = { 1.8, 2.6 }, speed = { 0.6, 1.1 },
		spread = Vector2.new(18, 18), size = ns({ { 0, 0.15 }, { 0.3, 0.45 }, { 1, 0 } }), transp = ns({ { 0, 0.2 }, { 1, 1 } }),
	})
	-- 特效：磁力爪的青色磁场火花（从爪口射向火箭，阻尼减速）
	emitter(fxHost("MagSparkHost", V(0.2, 1.3, 1.0), at(CX - 0.25, CY, 0), m), {
		name = "MagSpark", tex = SPARK, color = cs({ hex("D9FFF8"), AUR_T }), rate = 10, life = { 0.35, 0.6 }, speed = { 1.6, 2.6 },
		dir = Enum.NormalId.Left, spread = Vector2.new(15, 30), drag = 3,
		size = ns({ { 0, 0.22 }, { 1, 0 } }), transp = ns({ { 0, 0.05 }, { 1, 0.6 } }),
	})
end

-- L6 星环（原画 A-C3，照第 5 档传说部件思路）：白身圆柱 + 金色竖肋，三道金环分段（环上彩虹细带）；
-- 三道星环（外金内彩虹，相邻反向慢转）+ 6 片金色碎片绕柱飞；关节 = 金环 + 中心红宝石；白臂 + 金脊 + 彩虹光带；
-- C 形金爪（内圈彩虹，两端红 / 蓝宝石，开口朝火箭）；柱顶金冠托一颗彩虹宝石。连宝石总高约 16。
local function armL6(H, yt, col, m)
	local function at(x, y, z) return H * CFrame.new(x, y, z) end
	local top = yt - 0.4
	B.cylAt(1.15, 0, top, H, { Name = "Post", Color = HALO_W, Reflectance = 0.08 }, m)
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		B.box(V(0.16, top - 0.2, 0.16), at(math.cos(a) * 0.56, top / 2, math.sin(a) * 0.56) * CFrame.Angles(0, -a, 0), { Name = "Rib", Color = HALO_Y, Material = MET, Reflectance = 0.2 }, m)
	end
	local bands = { yt * 0.26, yt * 0.52, yt * 0.78 }
	for i, y in ipairs(bands) do
		B.cylAt(1.5, y - 0.18, 0.36, H, { Name = "Band", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m)
		B.deco(rainbowTag(B.cylAt(1.53, y - 0.04, 0.08, H, glow("BandRainbow", RAINBOW[i * 2], 0.05), m), i * 0.2))
		-- 星环：外金内彩虹，略倾斜，相邻反向
		local tilt = CFrame.Angles(math.rad(i == 2 and -12 or 12), 0, math.rad(i == 2 and 8 or -8))
		local ring = spinner("StarRing", at(0, y + 0.55, 0) * tilt, (i % 2 == 1) and 0.9 or -0.7, m)
		local hp = host("RingHost", at(0, y + 0.55, 0) * tilt, ring)
		beamRing(hp, at(0, y + 0.55, 0) * tilt, 1.55, HALO_Y, 0.2, 0.05)
		beamRing(hp, at(0, y + 0.55, 0) * tilt, 1.32, "rainbow", 0.12, 0.15)
	end
	-- 6 片金色碎片绕柱
	local sh = spinner("Shards", at(0, yt * 0.4, 0), 1.2, m)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local p = B.box(V(0.22, 0.5, 0.22), at(math.cos(a) * 2.0, yt * 0.4 + ((i % 2 == 0) and 0.35 or -0.35), math.sin(a) * 2.0) * CFrame.Angles(math.rad(35), a, math.rad(45)), { Name = "Shard", Color = HALO_Y, Material = NEON, Transparency = 0.05, CastShadow = false }, sh)
		B.deco(p)
	end
	B.fx.sparkles(B.deco(B.box(V(3.6, 1.2, 3.6), at(0, yt * 0.4, 0), { Name = "ShardCore", Transparency = 1, CastShadow = false }, m)), HALO_C, 5, 0.25)
	-- 关节：金环 + 中心红宝石（两面）
	local AY = yt - 0.95
	light(B.discZ(1.55, 1.15, at(0, AY, 0), { Name = "Hub", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m), HALO_Y, 0.6, 8)
	B.deco(B.discZ(1.1, 1.2, at(0, AY, 0), { Name = "HubInner", Color = HALO_W, Reflectance = 0.1 }, m))
	B.deco(B.discZ(0.5, 1.3, at(0, AY, 0), glow("HubGem", GEM_R, 0.05), m))
	-- 白臂 + 金脊 + 彩虹光带
	B.box(V(2.4, 0.66, 0.8), at(-1.55, AY, 0), { Name = "Arm", Color = HALO_W, Reflectance = 0.08 }, m)
	B.box(V(2.4, 0.18, 0.4), at(-1.55, AY + 0.42, 0), { Name = "ArmSpine", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m)
	B.deco(rainbowTag(B.box(V(2.3, 0.1, 0.84), at(-1.55, AY - 0.12, 0), glow("ArmRainbow", RAINBOW[3], 0.05), m), 0.4))
	-- C 形金爪（开口朝火箭）+ 内圈彩虹 + 两端红 / 蓝宝石
	local CX, CY = -3.4, AY
	arcXY(H, CX, CY, 0.95, math.rad(-145), math.rad(145), 9, 0.34, 0.6, { Name = "Clamp", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m)
	arcXY(H, CX, CY, 0.72, math.rad(-135), math.rad(135), 7, 0.12, 0.64, glow("ClawRainbow", RAINBOW[1], 0.05), m, function(p, i)
		B.deco(p)
		rainbowTag(p, i / 7)
	end)
	for _, g in ipairs({ { 145, GEM_R }, { -145, GEM_B } }) do
		local a = math.rad(g[1])
		B.deco(B.ball(0.42, at(CX + math.cos(a) * 0.95, CY + math.sin(a) * 0.95, 0), glow("ClawGem", g[2], 0.05), m))
	end
	-- 柱顶金冠 + 彩虹宝石
	B.cylAt(1.3, top, 0.4, H, { Name = "Crown", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m)
	B.deco(rainbowTag(B.cylAt(1.33, top + 0.15, 0.08, H, glow("CrownRainbow", RAINBOW[5], 0.05), m), 0.7))
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		B.wedge(V(0.18, 0.7, 0.36), at(math.cos(a) * 0.55, top + 0.75, math.sin(a) * 0.55) * CFrame.Angles(0, -a + math.pi / 2, 0), { Name = "CrownSpike", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m)
		B.deco(B.ball(0.16, at(math.cos(a) * 0.55, top + 1.15, math.sin(a) * 0.55), glow("CrownPearl", HALO_C, 0.05), m))
	end
	local gem = B.box(V(0.85, 0.85, 0.85), at(0, top + 1.55, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), glow("CrownGem", RAINBOW[4], 0.05), m)
	B.deco(rainbowTag(gem, 0))
	B.fx.sparkles(gem, Color3.new(1, 1, 1), 6, 0.35)
	light(gem, HALO_Y, 0.7, 7)
	-- 特效：宝石金色光晕（柔光，贴着宝石呼吸）+ 隔一会儿一道星芒闪光
	emitter(gem, {
		name = "GemAura", tex = SOFT, color = HALO_Y, rate = 2.5, life = { 1.2, 1.6 }, speed = { 0, 0 }, locked = true, z = -1,
		size = ns({ { 0, 2.0 }, { 1, 3.4 } }), transp = ns({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
	})
	emitter(gem, {
		name = "GemGlint", tex = STAR, color = HALO_C, rate = 0.7, life = { 0.7, 0.7 }, speed = { 0, 0 }, locked = true, z = 1,
		rot = NumberRange.new(60, 90), size = ns({ { 0, 0 }, { 0.4, 3.2 }, { 1, 0 } }), transp = ns({ { 0, 0.1 }, { 1, 0.4 } }),
	})
	-- 特效：金白星尘沿柱上升、一闪一闪
	emitter(fxHost("StarDustHost", V(3.0, yt * 0.8, 3.0), at(0, yt * 0.42, 0), m), {
		name = "StarDust", tex = STAR, color = cs({ HALO_Y, HALO_C, HALO_W }), rate = 8, life = { 1.6, 2.4 }, speed = { 0.5, 1.1 },
		spread = Vector2.new(8, 8), rot = NumberRange.new(-90, 90),
		size = ns({ { 0, 0 }, { 0.2, 0.55 }, { 0.5, 0.25 }, { 0.8, 0.5 }, { 1, 0 } }), transp = ns({ { 0, 0.1 }, { 1, 0.5 } }),
	})
	-- 特效：C 形爪四周的彩虹闪点
	emitter(fxHost("ClawGlintHost", V(0.6, 2.2, 0.8), at(CX, CY, 0), m), {
		name = "ClawGlint", tex = SPARK, color = rainbowSeq(0), rate = 7, life = { 0.5, 0.9 }, speed = { 0.3, 0.8 },
		spread = Vector2.new(180, 180), size = ns({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }), transp = ns({ { 0, 0.1 }, { 1, 0.4 } }),
	})
end

local ARM = { armL1, armL2, armL3, armL4, armL5, armL6 }

local function footBase(F, lvl, level, m) -- 静止地脚（F = 地脚底面中心，台面上）
	local fh = lvl.foot
	if level == 1 then
		B.box(V(1.8, fh, 1.8), F * CFrame.new(0, fh / 2, 0), { Name = "Foot", Color = C.graphite }, m)
	elseif level == 2 then
		B.box(V(2.0, fh, 2.0), F * CFrame.new(0, fh / 2, 0), { Name = "Foot", Color = C.graphite }, m)
		B.box(V(2.1, 0.12, 2.1), F * CFrame.new(0, fh - 0.06, 0), { Name = "FootTrim", Color = lvl.color }, m)
	elseif level == 3 then -- 花纹钢板底座 + 橙色边 + 镀铬螺栓 + 两侧铰链耳板
		B.box(V(2.6, fh, 2.6), F * CFrame.new(0, fh / 2, 0), { Name = "Foot", Color = STEEL_D, Material = Enum.Material.DiamondPlate }, m)
		B.box(V(2.66, 0.12, 2.66), F * CFrame.new(0, fh - 0.06, 0), { Name = "FootTrim", Color = lvl.color }, m)
		for _, x in ipairs({ -1.0, 1.0 }) do
			for _, z in ipairs({ -1.0, 1.0 }) do
				B.cylAt(0.3, fh, 0.14, F * CFrame.new(x, 0, z), { Name = "Bolt", Color = CHROME, Material = MET }, m)
			end
		end
		for _, z in ipairs({ -0.78, 0.78 }) do
			B.box(V(1.3, 1.0, 0.18), F * CFrame.new(0, fh + 0.3, z), steel("HingeCheek"), m)
		end
	elseif level == 5 then -- 极光：深蓝底 + 青色水晶台（下宽上窄）+ 青色底光
		B.box(V(2.5, fh * 0.55, 2.5), F * CFrame.new(0, fh * 0.275, 0), { Name = "Foot", Color = AUR_D, Material = MET, Reflectance = 0.1 }, m)
		B.box(V(1.9, fh * 0.45, 1.9), F * CFrame.new(0, fh * 0.775, 0), { Name = "FootCrystal", Color = AUR_L, Material = CRYSTAL, Transparency = 0.25, Reflectance = 0.15 }, m)
		B.deco(B.box(V(2.56, 0.06, 2.56), F * CFrame.new(0, fh * 0.55, 0), glow("FootTrim", AUR_T, 0.1), m))
		B.deco(B.box(V(2.5, 0.06, 2.5), F * CFrame.new(0, 0.05, 0), glow("UnderGlow", AUR_T, 0.3), m))
	elseif level == 6 then -- 星环：白底 + 金边 + 彩虹细带 + 金色底光
		B.box(V(2.5, fh, 2.5), F * CFrame.new(0, fh / 2, 0), { Name = "Foot", Color = HALO_W, Reflectance = 0.08 }, m)
		B.box(V(2.6, 0.16, 2.6), F * CFrame.new(0, fh - 0.08, 0), { Name = "FootTrim", Color = HALO_Y, Material = MET, Reflectance = 0.25 }, m)
		B.deco(rainbowTag(B.box(V(2.56, 0.07, 2.56), F * CFrame.new(0, fh * 0.45, 0), glow("FootRainbow", RAINBOW[2], 0.05), m), 0.1))
		B.deco(B.box(V(2.5, 0.06, 2.5), F * CFrame.new(0, 0.05, 0), glow("UnderGlow", HALO_Y, 0.3), m))
	else -- 悬浮底座：白色 + 金边 + 底部金色光带
		B.box(V(2.4, fh, 2.4), F * CFrame.new(0, fh / 2, 0), { Name = "Foot", Color = C.white }, m)
		B.box(V(2.5, 0.15, 2.5), F * CFrame.new(0, fh - 0.08, 0), { Name = "FootTrim", Color = lvl.color, Material = MET, Reflectance = 0.15 }, m)
		B.deco(B.box(V(2.5, 0.06, 2.5), F * CFrame.new(0, 0.05, 0), { Name = "UnderGlow", Color = GOLD_GLOW, Material = NEON, Transparency = 0.3, CastShadow = false }, m))
	end
	-- 铰链座 + 销轴（沿 Z）
	B.part({ Name = "HingePin", Shape = Enum.PartType.Cylinder, Size = V(1.5, 0.5, 0.5), CFrame = F * CFrame.new(0, fh, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = C.metal, Material = Enum.Material.Metal }, m)
end

------------------------------------------------------------------ 建造
-- 装饰件（关碰撞 / 查询）：细小零件和 L3 / L4 的外挂细节；立柱、臂、夹爪主体、地脚保持可碰撞
local DECO = {
	Hazard = true, Bolt = true, Rivet = true, FootTrim = true, ArmTrim = true, Band = true, Tooth = true, Hose = true, Groove = true, WeightBand = true, JointCap = true,
	-- L3 重型
	RailFlange = true, Brace = true, Tie = true, JointPlate = true, Flange = true, Counterweight = true, ClampCap = true,
	Sleeve = true, SleeveBand = true, Rod = true, Clevis = true, HingeCheek = true,
	-- L4 星辉
	Fin = true, ArmFin = true, Hub = true, ClampHead = true, Prong = true,
	-- L5 极光 / L6 星环
	FootCrystal = true, ArmTip = true, Claw = true, Cap = true, ArmSpine = true, Crown = true, CrownSpike = true, Rib = true,
}
-- padCF：发射台中心（地面），level 1–6
function A.build(padCF, level, parent)
	local lvl = A.LEVELS[level]
	local arms = B.model("CatchArms")
	arms:SetAttribute("Level", level)
	arms:SetAttribute("Pose", 0)
	local base = B.model("Base", arms)
	for _, s in ipairs({ -1, 1 }) do
		local F = padCF * CFrame.new(s * A.ARM_X, A.DECK_Y, 0) * (s > 0 and CFrame.identity or CFrame.Angles(0, math.pi, 0))
		footBase(F, lvl, level, base)
		local H = F * CFrame.new(0, lvl.foot, 0)
		local a = B.model(s < 0 and "Arm_L" or "Arm_R", arms)
		ARM[level](H, lvl.h - lvl.foot, lvl.color, a)
		a.WorldPivot = H
		a:SetAttribute("Side", s)
		a:SetAttribute("ClosedPivot", H)
	end
	-- L5 / L6：台面外圈（L5 青色细环，L6 金环 + 彩虹细环），静止，挂在 Base 上
	if level >= 5 then
		local ring = padCF * CFrame.new(0, A.DECK_Y + 0.04, 0)
		if level == 5 then
			B.segRing(ring, 7.7, 48, 0.9, 0.18, 0.06, glow("PadRing", AUR_T, 0.45), base)
		else
			B.segRing(ring, 7.75, 48, 0.95, 0.26, 0.08, glow("PadRing", HALO_Y, 0.15), base)
			B.segRing(ring, 7.4, 36, 1.18, 0.1, 0.06, glow("PadRainbow", RAINBOW[1], 0.1), base)
			local i = 0
			for _, p in ipairs(base:GetChildren()) do
				if p.Name == "PadRainbow" then rainbowTag(p, i / 36) i += 1 end
			end
		end
		for _, p in ipairs(base:GetChildren()) do
			if p.Name == "PadRing" or p.Name == "PadRainbow" then B.deco(p) end
		end
	end
	for _, d in ipairs(arms:GetDescendants()) do
		if d:IsA("BasePart") and DECO[d.Name] then B.deco(d) end
	end
	arms.Parent = parent
	return arms
end

-- alpha：0 合拢，1 张开（可略小于 0 表示用力夹紧）
function A.setPose(arms, alpha)
	for _, a in ipairs(arms:GetChildren()) do
		local closed = a:GetAttribute("ClosedPivot")
		if closed then
			a:PivotTo(closed * CFrame.Angles(0, 0, -A.OPEN_ANGLE * alpha))
		end
	end
	arms:SetAttribute("Pose", alpha)
end

------------------------------------------------------------------ 升级牌文字
-- 12-02 约定 3（数值归逻辑）：逻辑从 Economy.BRACKET / Text.CATCHER 取值传 info，传了就只用 info 显示；
-- 不传沿用 A.LEVELS（兼容）。info = { name, bonus, share, win, cost, nextName, nextBonus, nextShare, nextWin }，
-- nextName == nil 视为满级；cost = 升到下一级的价格。A.LEVELS 以后只管模型（颜色、臂高、地脚）。
local function boardInfo(level, info)
	if info then return info end
	local lvl, nxt = A.LEVELS[level], A.LEVELS[level + 1]
	return {
		name = lvl.name, bonus = lvl.bonus, share = lvl.share, win = lvl.win, cost = lvl.cost,
		nextName = nxt and nxt.name, nextBonus = nxt and nxt.bonus, nextShare = nxt and nxt.share, nextWin = nxt and nxt.win,
	}
end
function A.boardLines(level, info)
	local d = boardInfo(level, info)
	local lines = {
		{ text = "CATCHER", h = 0.3 },
		{ text = ("LV%d %s · CATCH +%s"):format(level, d.name or "", tostring(d.bonus or 0)), h = 0.22, color = hex("C9D1E0"), font = Enum.Font.GothamBold },
	}
	if d.nextName then
		local up = ("UPGRADE → LV%d %s"):format(level + 1, d.nextName)
		if d.nextBonus then up ..= (" · +%s"):format(tostring(d.nextBonus)) end
		table.insert(lines, { text = up, h = 0.22, color = hex("8FC6FF"), font = Enum.Font.GothamBold })
	else
		table.insert(lines, { text = ("MAX · PERFECT WINDOW %.2fs"):format(d.win or 0), h = 0.22, color = hex("FFE08A"), font = Enum.Font.GothamBold })
	end
	-- 12-03 价格挪到 UpgradeButton 上（按钮直接点击升级）
	return lines
end

A.BUY_GREEN = hex("3BD85C")
function A.fmtCost(n)
	if type(n) ~= "number" then return tostring(n or "?") end
	local s = tostring(math.floor(n + 0.5))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- board = 升级牌 Model（含 Frame / Panel / UpgradeButton）；info 见 boardLines（可省）
-- 12-03 用户：牌面和按钮跟 Roll Upgrades 牌同一套（RollBoard）：深蓝面板（无扫描线）、青色霓虹边框呼吸、
--   标题、一条圆角行（等级徽章 / 名字 / 接取加成 / 等级圆点）、右侧绿色价格胶囊（满级灰色 MAX）。
--   UpgradeButton 变成盖在价格胶囊前面的透明命中件，带 ClickDetector（满级 MaxActivationDistance = 0），逻辑在服务器接 MouseClick。
local BOARD = { bg = hex("0E2A4A"), row = hex("14385E"), rowEdge = hex("2C6FA0"), title = hex("9FF3FF"), sub = hex("BFEFFF"),
	cyan = hex("4FD8FF"), slate = hex("5A6080"), ink = hex("101326"), dotOff = hex("1E2350"), dotOn = hex("7CF29A") }
A.PILL = { u0 = 0.62, u1 = 0.97, v0 = 0.24 + 0.7 * 0.25, v1 = 0.24 + 0.7 * 0.75 } -- 价格胶囊在面板上的位置（比例）

local function ui(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, name, text, pos, size, color, align, z)
	local t = ui("TextLabel", { Name = name, BackgroundTransparency = 1, Position = pos, Size = size, Text = text,
		Font = Enum.Font.FredokaOne, TextColor3 = color, TextScaled = true,
		TextXAlignment = align or Enum.TextXAlignment.Left, ZIndex = z or 3 }, parent)
	ui("UIStroke", { Color = BOARD.ink, Thickness = 2 }, t)
	return t
end
local function catchText(bonus, share)
	local t = "+" .. A.fmtCost(bonus or 0)
	if share then t ..= (" +%d%%"):format(math.floor(share * 100 + 0.5)) end
	return t
end

function A.updateBoard(board, level, info)
	local d = boardInfo(level, info)
	local maxed = d.nextName == nil
	local lvl = A.LEVELS[math.clamp(level, 1, #A.LEVELS)]
	local frame = board:FindFirstChild("Frame")
	if frame then
		frame.Color, frame.Material, frame.Transparency = BOARD.cyan, NEON, 0.3
		frame:SetAttribute("PulseBase", 0.25)
		frame:SetAttribute("PulseAmp", 0.45)
		frame:SetAttribute("PulseSpeed", 2)
		CS:AddTag(frame, "PulseFX")
	end
	local panel = board:FindFirstChild("Panel")
	if panel then
		panel.Color = BOARD.bg
		for _, g in ipairs(panel:GetChildren()) do
			if g:IsA("SurfaceGui") then g:Destroy() end
		end
		local sg = ui("SurfaceGui", { Name = "Upgrades", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 70, LightInfluence = 0 }, panel)
		local root = ui("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, sg)
		label(root, "Title", "CATCHER", UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.17), BOARD.title, Enum.TextXAlignment.Center)
		local row = ui("Frame", { Name = "Row", Position = UDim2.fromScale(0.03, 0.24), Size = UDim2.fromScale(0.94, 0.7),
			BackgroundColor3 = BOARD.row, BackgroundTransparency = 0.08, ZIndex = 2 }, root)
		ui("UICorner", { CornerRadius = UDim.new(0.14, 0) }, row)
		ui("UIStroke", { Color = BOARD.rowEdge, Thickness = 2 }, row)
		-- 等级徽章：圆底描边用当前等级色
		local badge = ui("Frame", { Name = "Badge", Position = UDim2.fromScale(0.02, 0.14), Size = UDim2.fromScale(0.16, 0.56), BackgroundColor3 = hex("0B2038"), ZIndex = 3 }, row)
		ui("UIAspectRatioConstraint", { AspectRatio = 1 }, badge)
		ui("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
		ui("UIStroke", { Color = lvl.color, Thickness = 3 }, badge)
		label(badge, "Lv", "LV" .. level, UDim2.fromScale(0.12, 0.22), UDim2.fromScale(0.76, 0.56), Color3.new(1, 1, 1), Enum.TextXAlignment.Center, 4)
		label(row, "Name", string.upper(d.name or ""), UDim2.fromScale(0.2, 0.06), UDim2.fromScale(0.4, 0.24), BOARD.sub)
		local value = maxed and ("CATCH " .. catchText(d.bonus, d.share))
			or ("CATCH " .. catchText(d.bonus, d.share) .. " → " .. catchText(d.nextBonus, d.nextShare))
		label(row, "Value", value, UDim2.fromScale(0.2, 0.34), UDim2.fromScale(0.4, 0.3), Color3.new(1, 1, 1))
		local dots = ui("Frame", { Name = "Dots", BackgroundTransparency = 1, Position = UDim2.fromScale(0.2, 0.72), Size = UDim2.fromScale(0.36, 0.16), ZIndex = 3 }, row)
		ui("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.04, 0), VerticalAlignment = Enum.VerticalAlignment.Center }, dots)
		for i = 1, #A.LEVELS do
			local dot = ui("Frame", { Name = "Dot" .. i, Size = UDim2.fromScale(0.13, 1), BackgroundColor3 = i <= level and BOARD.dotOn or BOARD.dotOff, ZIndex = 4 }, dots)
			ui("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			ui("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			ui("UIStroke", { Color = BOARD.dotOn, Thickness = 1.5 }, dot)
		end
		local P = A.PILL
		local pill = ui("Frame", { Name = "Pill", Position = UDim2.fromScale(P.u0, P.v0), Size = UDim2.fromScale(P.u1 - P.u0, P.v1 - P.v0),
			BackgroundColor3 = maxed and BOARD.slate or A.BUY_GREEN, ZIndex = 5 }, root)
		ui("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
		ui("UIStroke", { Name = "Edge", Color = BOARD.ink, Thickness = 2 }, pill)
		label(pill, "Price", maxed and "MAX" or A.fmtCost(d.cost), UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.84, 0.76),
			maxed and hex("D2D6E2") or Color3.new(1, 1, 1), Enum.TextXAlignment.Center, 6)
	end
	local btn = board:FindFirstChild("UpgradeButton")
	if btn then
		for _, g in ipairs(btn:GetChildren()) do
			if g:IsA("SurfaceGui") then g:Destroy() end
		end
		if panel then -- 透明命中件盖在价格胶囊前面（SurfaceGui 正面的左边 = 面板本地 +X）
			local P, W, H = A.PILL, panel.Size.X, panel.Size.Y
			local u, v = (P.u0 + P.u1) / 2, (P.v0 + P.v1) / 2
			btn.Size = V((P.u1 - P.u0) * W + 0.1, (P.v1 - P.v0) * H + 0.1, 0.1)
			btn.CFrame = panel.CFrame * CFrame.new(W / 2 - u * W, H / 2 - v * H, -0.12)
		end
		btn.Transparency = 1
		btn.CanCollide, btn.CanTouch, btn.CanQuery = false, false, true
		local cd = btn:FindFirstChildOfClass("ClickDetector")
		if not cd then
			cd = Instance.new("ClickDetector")
			cd.Parent = btn
		end
		cd.MaxActivationDistance = maxed and 0 or 40
	end
	board:SetAttribute("Level", level)
end

return A
