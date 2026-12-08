--[[
	EggKit · M3 机器人蛋 3 个（美术，12-02，按原画 A-E3）→ ReplicatedStorage.OrbitShared.EggKit
	约定 6：逻辑只按 ID 调用。
	  EK.build(id) → Model "Egg_<id>"：完整的蛋（展示台、开蛋前）。WorldPivot = 蛋心，蛋高约 3 格。
	    属性 EggId。子件：Shell（蛋壳椭球）、纹样、Crack（腰部折线裂纹，平时淡淡可见，F5 摇晃时调亮）、自带特效。
	  EK.shards(id, cf) → Model "EggShards"：开蛋用的裂片（月球 5 片、木星 6 片、海王星 6 片冰壳），摆在 cf 处蛋壳原位，
	    每片是一个子 Model（Shard_i），属性 Dir = 向外飞的方向（世界坐标，Vector3）；F5 把完整蛋换成它再往外抛。
	  EK.IDS = { "moon", "jupiter", "neptune" }；EK.COLOR = 每个蛋的主色（光柱、UI 用）。
	原画：月球蛋银白 + 环形坑纹、裂成 5 片；木星蛋条带 + 红斑、裂成 6 片；海王星蛋深蓝 + 冰晶、裂成 6 片冰壳。
	自带特效：月球柔白光 + 闪点；木星暖橙光 + 条带缓慢流光；海王星冰晶闪光 + 寒雾。
]]
local CS = game:GetService("CollectionService")

local EK = {}
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local hex = Color3.fromHex
local rad, pi, sin, cos = math.rad, math.pi, math.sin, math.cos
local NEON, SMOOTH, GLASS = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local SOFT = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
local STAR = "rbxasset://textures/glow.png"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

EK.IDS = { "moon", "jupiter", "neptune" }
EK.COLOR = { moon = hex("DDE3EE"), jupiter = hex("E8B07A"), neptune = hex("3E6BFF") }

local RX, RY, RZ = 1.15, 1.5, 1.15 -- 蛋壳半径（宽 2.3、高 3）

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
local function ell(m, name, size, cf, color, mat)
	local p = part(m, name, size, cf, color, mat)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end
local function ns(pts)
	local kp = {}
	for _, p in ipairs(pts) do kp[#kp + 1] = NSK(p[1], p[2]) end
	return NumberSequence.new(kp)
end
local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	CS:AddTag(p, "PulseFX")
	return p
end
local function emitter(p, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = o.name
	pe.Texture = o.tex
	pe.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	pe.LightEmission, pe.LightInfluence = 1, 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1], o.speed[2])
	pe.SpreadAngle = o.spread or Vector2.new(180, 180)
	pe.Acceleration = o.acc or V(0, 0, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = o.rot or NumberRange.new(-30, 30)
	pe.Size = o.size
	pe.Transparency = o.transp or ns({ { 0, 0.1 }, { 1, 1 } })
	pe.LockedToPart = o.locked or false
	pe.ZOffset = o.z or 0
	pe.Parent = p
	return pe
end
local function light(p, color, b, r)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, b, r, false
	l.Parent = p
end
-- 蛋面上的点：az 从正面（−Z）往右；el 仰角。返回位置和法线（相对蛋心）
local function onEgg(az, el, inset)
	local x, y, z = sin(az) * cos(el) * RX, sin(el) * RY, -cos(az) * cos(el) * RZ
	local n = V(x / (RX * RX), y / (RY * RY), z / (RZ * RZ)).Unit
	return V(x, y, z) - n * (inset or 0), n
end
-- 贴在蛋面上的扁椭球（坑、斑、晶面）
local function decal(m, name, az, el, w, h, color, mat, lift)
	local p, n = onEgg(az, el)
	local up = V(0, 1, 0) - n * n.Y
	up = up.Magnitude > 1e-3 and up.Unit or V(1, 0, 0)
	return ell(m, name, V(w, h, 0.08), CFrame.lookAt(p + n * (lift or 0), p + n * 2, up), color, mat)
end
-- 腰部折线裂纹（原画的白色虚线）：一圈短段
local function crack(m, el0, color, n)
	n = n or 20
	for i = 0, n - 1 do
		local az0, az1 = i / n * pi * 2, (i + 1) / n * pi * 2
		local e0 = el0 + (i % 2 == 0 and 0.12 or -0.12)
		local e1 = el0 + ((i + 1) % 2 == 0 and 0.12 or -0.12)
		local p0, n0 = onEgg(az0, e0)
		local p1, n1 = onEgg(az1, e1)
		local mid = (p0 + p1) / 2 + (n0 + n1).Unit * 0.02
		local seg = part(m, "Crack", V(0.05, 0.05, (p1 - p0).Magnitude * 0.7), CFrame.lookAt(mid, p1 + (n0 + n1).Unit * 0.02), color, NEON)
		seg.Transparency = 0.45
	end
end
-- 环带：在 el 处套一圈薄圆柱（直径按蛋截面）
local function band(m, name, y, h, color, mat)
	local r = RX * math.sqrt(math.max(0, 1 - (y / RY) ^ 2)) + 0.015
	return part(m, name, V(h, r * 2, r * 2), CF(0, y, 0) * ANG(0, 0, pi / 2), color, mat, Enum.PartType.Cylinder)
end

local BUILD, SHARD = {}, {}

-- 月球蛋：银白壳 + 环形坑纹（坑 = 浅色圆斑 + 深色内圈），柔白光 + 闪点
BUILD.moon = function(m)
	local shell = ell(m, "Shell", V(RX * 2, RY * 2, RZ * 2), CF(), hex("E4E8F0"))
	local craters = { { 0.3, 0.55, 0.42 }, { -0.5, 0.05, 0.36 }, { 0.7, -0.35, 0.3 }, { 2.6, 0.3, 0.4 }, { -2.4, -0.4, 0.34 }, { 1.7, 0.75, 0.26 }, { -1.5, 0.7, 0.22 }, { 3.6, -0.1, 0.3 } }
	for _, c in ipairs(craters) do
		decal(m, "CraterRim", c[1], c[2], c[3], c[3], hex("B9C0CE"))
		decal(m, "Crater", c[1], c[2], c[3] * 0.62, c[3] * 0.62, hex("9AA3B5"), SMOOTH, 0.01)
	end
	decal(m, "Sheen", -0.5, 0.6, 0.5, 0.9, hex("FFFFFF"), NEON, 0.01).Transparency = 0.6
	crack(m, -0.05, hex("FFFFFF"))
	emitter(shell, { name = "Glow", tex = SOFT, color = hex("DDE6FF"), rate = 2, life = { 1.4, 1.8 }, speed = { 0, 0 }, locked = true, z = -2, size = ns({ { 0, 4.2 }, { 1, 4.8 } }), transp = ns({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }) })
	emitter(shell, { name = "Sparkle", tex = SPARK, color = hex("FFFFFF"), rate = 4, life = { 0.6, 1.2 }, speed = { 0.2, 0.6 }, size = ns({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }) })
	light(shell, hex("DDE6FF"), 0.6, 7)
	return shell
end
SHARD.moon = { n = 5, colors = { hex("E4E8F0") }, deco = hex("9AA3B5") }

-- 木星蛋：奶白底 + 米 / 棕 / 橙条带 + 红斑，暖橙光
BUILD.jupiter = function(m)
	local shell = ell(m, "Shell", V(RX * 2, RY * 2, RZ * 2), CF(), hex("F3E4C8"))
	local bands = { { 1.05, 0.22, hex("D9AE7E") }, { 0.62, 0.3, hex("A86E45") }, { 0.18, 0.18, hex("E8B07A") }, { -0.3, 0.34, hex("C98A55") }, { -0.78, 0.22, hex("A86E45") }, { -1.15, 0.16, hex("D9AE7E") } }
	for i, b in ipairs(bands) do
		local p = band(m, "Band", b[1], b[2], b[3])
		if i == 3 then pulse(p, 0, 0.12, 0.8) end
	end
	decal(m, "RedSpot", 0.45, -0.32, 0.62, 0.36, hex("E0452E"), SMOOTH, 0.02)
	decal(m, "RedSpotCore", 0.45, -0.32, 0.36, 0.18, hex("FF6A4A"), NEON, 0.03).Transparency = 0.2
	decal(m, "Sheen", -0.55, 0.6, 0.45, 0.85, hex("FFFFFF"), NEON, 0.04).Transparency = 0.65
	crack(m, 0.0, hex("FFF6E0"))
	emitter(shell, { name = "Glow", tex = SOFT, color = hex("FFB36B"), rate = 2, life = { 1.4, 1.8 }, speed = { 0, 0 }, locked = true, z = -2, size = ns({ { 0, 4.2 }, { 1, 4.8 } }), transp = ns({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }) })
	emitter(shell, { name = "Sparkle", tex = SPARK, color = hex("FFD08A"), rate = 4, life = { 0.6, 1.2 }, speed = { 0.2, 0.6 }, size = ns({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }) })
	light(shell, hex("FFB36B"), 0.6, 7)
	return shell
end
SHARD.jupiter = { n = 6, colors = { hex("F3E4C8"), hex("D9AE7E"), hex("A86E45") }, deco = hex("E0452E") }

-- 海王星蛋：深蓝壳 + 冰晶（菱形晶面 + 突出冰棱）+ 深色暗斑，冰晶闪光 + 寒雾
BUILD.neptune = function(m)
	local shell = ell(m, "Shell", V(RX * 2, RY * 2, RZ * 2), CF(), hex("2F5BD8"))
	ell(m, "ShellDeep", V(RX * 2 - 0.04, RY * 2 + 0.02, RZ * 2 - 0.04), CF(0, -0.1, 0), hex("2547B8"))
	local facets = { { -0.35, 0.6 }, { 0.25, 0.85 }, { 0.6, 0.2 }, { -0.7, -0.1 }, { 0.1, -0.6 }, { 2.4, 0.4 }, { -2.5, 0.2 }, { 3.2, -0.5 }, { 1.6, -0.2 }, { -1.6, 0.75 } }
	for i, f in ipairs(facets) do
		local p, n = onEgg(f[1], f[2])
		local up = V(0, 1, 0) - n * n.Y
		up = up.Magnitude > 1e-3 and up.Unit or V(1, 0, 0)
		local cf0 = CFrame.lookAt(p, p + n, up)
		local s = 0.22 + (i % 3) * 0.08
		local c = part(m, "IceFacet", V(s, s * 1.6, 0.12), cf0 * ANG(0, 0, rad(45)), i % 2 == 0 and hex("BFEFFF") or hex("8FD0FF"), GLASS)
		c.Transparency = 0.15
		if i % 3 == 0 then pulse(part(m, "IceGlint", V(s * 0.5, s * 0.8, 0.13), cf0 * ANG(0, 0, rad(45)), hex("E8FBFF"), NEON), 0.2, 0.6, 1.2 + i * 0.2) end
	end
	-- 头顶两三根冰棱
	for k, s in ipairs({ { -0.25, rad(14), 0.5 }, { 0.1, -rad(6), 0.7 }, { 0.35, -rad(20), 0.45 } }) do
		local w = Instance.new("WedgePart")
		w.Name = "IceSpike"
		w.Size = V(0.16, s[3], 0.3)
		w.CFrame = CF(s[1], RY - 0.15 + s[3] / 2, 0) * ANG(0, 0, s[2])
		w.Color, w.Material, w.Transparency = hex("BFEFFF"), GLASS, 0.1
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
		w.Parent = m
	end
	decal(m, "DarkSpot", 0.2, -0.55, 0.6, 0.32, hex("16245E"), SMOOTH, 0.02)
	decal(m, "Sheen", -0.55, 0.6, 0.45, 0.85, hex("CFE6FF"), NEON, 0.03).Transparency = 0.65
	crack(m, 0.05, hex("BFEFFF"))
	emitter(shell, { name = "Glow", tex = SOFT, color = hex("5FA8FF"), rate = 2, life = { 1.4, 1.8 }, speed = { 0, 0 }, locked = true, z = -2, size = ns({ { 0, 4.2 }, { 1, 4.8 } }), transp = ns({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }) })
	emitter(shell, { name = "IceGlints", tex = STAR, color = hex("E8FBFF"), rate = 2, life = { 0.5, 0.8 }, speed = { 0, 0.2 }, size = ns({ { 0, 0 }, { 0.4, 0.7 }, { 1, 0 } }), rot = NumberRange.new(60, 90) })
	emitter(shell, { name = "FrostMist", tex = SOFT, color = hex("BFEFFF"), rate = 3, life = { 1.2, 1.8 }, speed = { 0.2, 0.5 }, acc = V(0, -0.6, 0), size = ns({ { 0, 0.6 }, { 1, 1.4 } }), transp = ns({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }) })
	light(shell, hex("5FA8FF"), 0.7, 7)
	return shell
end
SHARD.neptune = { n = 6, colors = { hex("2F5BD8"), hex("2547B8") }, deco = hex("BFEFFF"), ice = true }

function EK.build(id)
	local f = BUILD[id]
	assert(f, "EggKit: unknown egg " .. tostring(id))
	local m = Instance.new("Model")
	m.Name = "Egg_" .. id
	local shell = f(m)
	m.PrimaryPart = shell
	m.WorldPivot = CF()
	m:SetAttribute("EggId", id)
	return m
end

-- 裂片：上半 n−2 片 + 下半 2 片碗（下半保持「蛋托」形状），每片 = 贴着蛋面的弯片（3 块扁椭球拼）+ 纹样
function EK.shards(id, at)
	local spec = SHARD[id]
	assert(spec, "EggKit: unknown egg " .. tostring(id))
	at = at or CF()
	local root = Instance.new("Model")
	root.Name = "EggShards"
	local n = spec.n
	local top = n - 2
	local i = 0
	local function chip(az, el, w, h, colorIdx, isBottom)
		i += 1
		local sm = Instance.new("Model")
		sm.Name = "Shard_" .. i
		sm.Parent = root
		local color = spec.colors[(colorIdx - 1) % #spec.colors + 1]
		local center = onEgg(az, el)
		-- 3 块扁椭球沿蛋面拼成一片弯壳
		for k = -1, 1 do
			local p, nrm = onEgg(az + k * w * 0.32, el)
			local up = V(0, 1, 0) - nrm * nrm.Y
			up = up.Magnitude > 1e-3 and up.Unit or V(1, 0, 0)
			ell(sm, "Shell", V(w * 0.75, h, 0.16), CFrame.lookAt(p, p + nrm, up), color)
		end
		local p, nrm = onEgg(az, el)
		local up = V(0, 1, 0) - nrm * nrm.Y
		up = up.Magnitude > 1e-3 and up.Unit or V(1, 0, 0)
		if spec.ice then
			local c = part(sm, "IceFacet", V(0.22, 0.34, 0.12), CFrame.lookAt(p + nrm * 0.05, p + nrm * 2, up) * ANG(0, 0, rad(45)), spec.deco, GLASS)
			c.Transparency = 0.15
		else
			ell(sm, "Deco", V(0.26, 0.26, 0.06), CFrame.lookAt(p + nrm * 0.07, p + nrm * 2, up), spec.deco)
		end
		-- 裂口亮边
		local e = part(sm, "Edge", V(w * 1.2, 0.05, 0.05), CFrame.lookAt(p, p + nrm, up) * CF(0, isBottom and h / 2 or -h / 2, 0.06), spec.deco, NEON)
		e.Transparency = 0.2
		local dir = (nrm + V(0, isBottom and -0.2 or 0.55, 0)).Unit
		sm:SetAttribute("Dir", at:VectorToWorldSpace(dir))
		sm.WorldPivot = CF(center)
	end
	for k = 0, top - 1 do chip((k + 0.5) / top * pi * 2, 0.55, 2.2 * pi / top, 1.6, k + 1, false) end
	for k = 0, 1 do chip(k * pi + pi / 2, -0.6, 2.6, 1.3, k + 2, true) end
	root.WorldPivot = CF()
	root:PivotTo(at)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end
	end
	return root
end

return EK
