--[[
	PlanetReveal · F1 四颗新星解锁演出（ReplicatedStorage.OrbitShared.PlanetReveal）—— M2，12-01
	客户端本地（解锁是每个玩家自己的进度）。火星 / 土星 / 天王星 / 海王星由 03_planets 建：
	  Body（贴图球，锁定时 VertexColor 压暗）、Shield（ForceField）+ ShieldGlow + ShieldHex、LockIcon、
	  LabelAnchor.LockLabel、GlowAnchor.LockGlow、OrbitDash（灰紫虚线）、OrbitGate（locked），特性特效件 FXLayer 1–4（PlanetFX）。
	节拍（约 6 s，前半段同 JupiterReveal）：
	  0–1.8    护盾呼吸闪烁，越来越快
	  1.8      裂开：护盾发白、朝镜头一侧爬出白色裂纹、紫色闪屏、轻震
	  1.8–2.35 护盾抖动
	  2.35     碎裂：护盾消失，碎成光点飞散，金 / 紫冲击环，暖白闪屏；锁 / 标签 / 外发光消失，门 locked → normal，
	           PlanetFX 四层特性特效全开
	  2.35–3.8 星体从压暗恢复全彩（先过亮一下再回落），轨道虚线变成白色
	  2.35–5.5 每颗星的特色动作：
	           火星   赤道一圈尘团扫过星球一周后向外散开，大气光晕亮一下
	           土星   光环（连同环上特效）从 0.5 倍展开到原大，环面掠过一道金色反光
	           天王星 竖着的细环绕竖直轴转一整圈，青白寒雾向外喷两层
	           海王星 大暗斑加速旋转成风暴，周围闪几道蓝色闪电，暗斑处一圈蓝色冲击环
	  opts.camera = true：演出期间镜头移到能看全这颗星的位置，结束后还给玩家（只在 play 里）
	PR.KEYS：可演的星。
	PR.prepare(key, opts) → show；show:runTo(t) 摆好 t 时刻（Edit 里逐帧检查用）；show:cleanup() 拆临时件、按 t 落定解锁态。
	PR.play(key, opts)：完整演出（阻塞），结束后是解锁态。
	PR.setUnlocked(key, u)：0 锁定 / 1 解锁（读档时直接设）。PR.reset(key)：恢复锁定（演示用）。
	调用方：逻辑会话（何时解锁由逻辑定，同 JupiterReveal 的接法）。
]]

local B = require(script.Parent.BuildLib)
local O = require(script.Parent.Orbits)
local G = require(script.Parent.OrbitGate)
local FX = require(script.Parent.ShowFX)
local PFX = require(script.Parent.PlanetFX)
local Sound = require(script.Parent.SoundBank)
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local V = Vector3.new
local hex = B.hex
local NSK = NumberSequenceKeypoint.new
local PR = {}
PR.KEYS = { mars = "Mars", saturn = "Saturn", uranus = "Uranus", neptune = "Neptune" }
PR.DUR = 6
PR.SOUND = { mars = "planetUnlock1", saturn = "planetUnlock2", uranus = "planetUnlock3", neptune = "planetUnlock4" } -- 12-04 F13
local function sfx(name, ratio) if RunService:IsRunning() then Sound.play(name, nil, ratio) end end
local T_CRACK, T_BURST, T_SIG, T_SIG_END = 1.8, 2.35, 2.35, 5.5
local LAVENDER, GOLD = hex("B8A8FF"), hex("FFE680")
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
-- 护盾碎片 / 碎裂冲击环按星球配色（淡紫保留作护盾色；12-02 用户定）
PR.PALETTE = {
	mars = { shards = { hex("FF7A45"), hex("F2C58C"), Color3.new(1, 1, 1), LAVENDER }, ring = hex("FF8A50") },
	saturn = { shards = { hex("FFD978"), hex("FFF3D6"), Color3.new(1, 1, 1), LAVENDER }, ring = hex("FFD978") },
	uranus = { shards = { hex("7FE3F5"), hex("D9FBFF"), Color3.new(1, 1, 1), LAVENDER }, ring = hex("7FE3F5") },
	neptune = { shards = { hex("4FA8FF"), hex("BFE3FF"), Color3.new(1, 1, 1), LAVENDER }, ring = hex("5FB0FF") },
}

local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x)
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end
local function seg(t, t0, t1) return clamp01((t - t0) / (t1 - t0)) end

local function model(key)
	local w = workspace:FindFirstChild("OrbitWorld")
	local p = w and w:FindFirstChild("Planets")
	return p and p:FindFirstChild(PR.KEYS[key] or "")
end

local function folder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_ShowFX"
		f.Archivable = false
		f.Parent = workspace
	end
	return f
end

local function fxPart(name, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder()
	return p
end

-- 锁定原值第一次读到时存进属性 Locked*（同 JupiterReveal），之后都从属性取
local function keep(p, attr, cur)
	local v = p:GetAttribute(attr)
	if v == nil then
		p:SetAttribute(attr, cur)
		v = cur
	end
	return v
end

local function capture(key)
	local m = model(key)
	if not m then return nil end
	local st = { key = key, m = m, body = O.bodies[key], dashes = {} }
	local body = m:FindFirstChild("Body")
	local sm = body and body:FindFirstChildOfClass("SpecialMesh")
	if sm then
		local vc = sm.VertexColor
		st.mesh, st.vc0 = sm, keep(body, "LockedVC", Color3.new(vc.X, vc.Y, vc.Z))
	end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and p.Name == "OrbitDash" then
			table.insert(st.dashes, { p = p, c0 = keep(p, "LockedColor", p.Color), t0 = keep(p, "LockedT", p.Transparency) })
		end
	end
	st.shield, st.glow, st.hexs = m:FindFirstChild("Shield"), m:FindFirstChild("ShieldGlow"), m:FindFirstChild("ShieldHex")
	if st.shield then
		st.shieldSize = keep(st.shield, "LockedSize", st.shield.Size)
		st.shieldColor = keep(st.shield, "LockedColor", st.shield.Color)
	end
	if st.glow then
		st.glowT = keep(st.glow, "LockedT", st.glow.Transparency)
		st.glowColor = keep(st.glow, "LockedColor", st.glow.Color)
	end
	local la = m:FindFirstChild("LabelAnchor")
	st.label = la and la:FindFirstChildOfClass("BillboardGui")
	st.gate = m:FindFirstChild("OrbitGate")
	return st
end

-- u：0 锁定 → 1 解锁（星体亮度、轨道虚线）；flash：额外过亮（恢复全彩时先冲高一下）
local function applyColors(st, u, flash)
	if st.mesh then
		local c = st.vc0:Lerp(O.depthColor(st.key), u) -- 12-04 A8：解锁后回到「深度色」（远星偏暗偏蓝紫），不是纯白
		local k = 1 + (flash or 0)
		st.mesh.VertexColor = V(c.R * k, c.G * k, c.B * k)
	end
	for _, e in ipairs(st.dashes) do
		e.p.Color = e.c0:Lerp(Color3.new(1, 1, 1), u)
		e.p.Transparency = e.t0 + (0.45 - e.t0) * u
	end
end

local function setGate(st, s)
	local g = st.gate
	if not g then return end
	task.spawn(function()
		if g:WaitForChild("Ring", 10) and g:WaitForChild("GateCore", 10) then
			local ok, e = pcall(G.setState, g, s)
			if not ok then warn("[PlanetReveal] gate", e) end
		end
	end)
end

local function setLockParts(st, locked)
	local hide = locked and 0 or 1
	if st.shield then st.shield.LocalTransparencyModifier = hide end
	if st.glow then st.glow.LocalTransparencyModifier = hide end
	if st.label then st.label.Enabled = locked end
	PFX.setLocked(st.m, locked) -- ShieldHex / LockIcon / LockGlow + 四层特效
end

function PR.setUnlocked(key, u)
	local st = capture(key)
	if not st then return end
	applyColors(st, u)
	setLockParts(st, u < 1)
	setGate(st, u >= 1 and "normal" or "locked")
end

function PR.reset(key)
	local st = capture(key)
	if not st then return end
	if st.shield then st.shield.Size, st.shield.Color = st.shieldSize, st.shieldColor end
	if st.glow then st.glow.Transparency, st.glow.Color = st.glowT, st.glowColor end
	PR.setUnlocked(key, 0)
end

------------------------------------------------------------------ 闪屏 / 裂纹（同 JupiterReveal）
local function screenFlash(color, alpha, dur)
	local plr = Players.LocalPlayer
	local pg = plr and plr:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui")
	g.Name = "ShowFlash"
	g.IgnoreGuiInset = true
	g.DisplayOrder = 50
	g.ResetOnSpawn = false
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - alpha
	f.BorderSizePixel = 0
	f.Parent = g
	g.Parent = pg
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur do
			f.BackgroundTransparency = 1 - alpha * (1 - (os.clock() - t0) / dur)
			task.wait()
		end
		g:Destroy()
	end)
end

local function basis(n)
	n = n.Unit
	local ref = math.abs(n.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis
	local u = n:Cross(ref).Unit
	return n, u, n:Cross(u).Unit
end

local function cracks(center, radius, toward, width)
	local parts = {}
	local n, u, w = basis(toward)
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2 + math.random() * 0.4
		local d = (u * math.cos(a) + w * math.sin(a))
		local p = n * 0.2
		for _ = 1, 5 do
			local q = (p + d * (0.13 + math.random() * 0.08) + (u * (math.random() - 0.5) + w * (math.random() - 0.5)) * 0.08)
			local A = center + p.Unit * radius
			local Bp = center + q.Unit * radius
			table.insert(parts, fxPart("ShieldCrack", {
				Material = Enum.Material.Neon, Color = Color3.new(1, 1, 1),
				Size = V(width, width, (Bp - A).Magnitude), CFrame = CFrame.lookAt((A + Bp) / 2, Bp),
			}))
			p = q
		end
	end
	return parts
end

------------------------------------------------------------------ 特色动作
-- 每项：init(S) 建临时件 / 记原值；at(S, t) 摆 t 时刻；done(S) 收尾（放回原位、拆临时件）
local function ringGroup(m, names)
	local list = {}
	for _, n in ipairs(names) do
		for _, x in ipairs(m:GetChildren()) do
			if x.Name == n then
				local parts = x:IsA("BasePart") and { x } or {}
				for _, d in ipairs(x:GetDescendants()) do
					if d:IsA("BasePart") then table.insert(parts, d) end
				end
				for _, p in ipairs(parts) do table.insert(list, { p = p, cf = p.CFrame, size = p.Size }) end
			end
		end
	end
	return list
end
local function placeGroup(list, c, xf, k)
	for _, e in ipairs(list) do
		local rel = CFrame.new(c):ToObjectSpace(e.cf)
		e.p.CFrame = CFrame.new(c) * xf * CFrame.new(rel.Position * k) * (rel - rel.Position)
		e.p.Size = e.size * k
	end
end
local function restoreGroup(list)
	for _, e in ipairs(list) do e.p.CFrame, e.p.Size = e.cf, e.size end
end

local SIG = {}

SIG.mars = {
	init = function(S)
		local c, r = S.c, S.r
		local _, u, w = basis(S.axis)
		S.mars = { u = u, w = w, carriers = {} }
		-- 尘暴带：ForceField 材质的扁圆柱环带（材质自带流动噪点，看着像翻滚的沙尘），沿赤道套住星球
		local band = fxPart("MarsStorm", { Shape = Enum.PartType.Cylinder, Material = Enum.Material.ForceField,
			Color = hex("E8894F"), Transparency = 1, Size = V(1, 1, 1), CFrame = CFrame.new(c) })
		S.mars.band = band
		-- 8 个沿赤道绕行的烟雾发射点：大颗、软边的沙尘粒子（Play 里看得到，Edit 不喷）
		for i = 1, 8 do
			local p = fxPart("MarsDustCore", { Transparency = 1, Size = V(1, 1, 1) * r * 0.3, CFrame = CFrame.new(c) })
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
			pe.Color = ColorSequence.new(hex("F0A36A"), hex("A9542F"))
			pe.LightEmission, pe.LightInfluence = 0.15, 0.4
			pe.Speed = NumberRange.new(r * 0.05, r * 0.15)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Lifetime = NumberRange.new(1.2, 2.0)
			pe.Size = NumberSequence.new({ NSK(0, r * 0.3), NSK(1, r * 0.75) })
			pe.Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.2, 0.45), NSK(1, 1) })
			pe.RotSpeed = NumberRange.new(-40, 40)
			pe.Rate = 0
			pe.Parent = p
			table.insert(S.mars.carriers, { p = p, pe = pe, a0 = i / 8 * math.pi * 2, h = ((i % 3) - 1) * r * 0.12 })
		end
		local atm = S.m:FindFirstChild("Atmos")
		if atm then S.mars.atm, S.mars.atmT = atm, atm.Transparency end
	end,
	at = function(S, t)
		local M = S.mars
		local grow = smooth(seg(t, T_SIG, 3.2)) -- 环带长出来
		local out = smooth(seg(t, 4.3, T_SIG_END)) -- 向外散开、变淡
		local spin = smooth(seg(t, T_SIG, T_SIG_END)) * math.pi * 2.5
		-- 环带：轴 = 星球轴（Cylinder 的轴是本地 X）
		local rad = S.r * (1.06 + 0.35 * out)
		M.band.Size = V(S.r * (0.12 + 0.42 * grow) * (1 - 0.4 * out), rad * 2, rad * 2)
		M.band.CFrame = CFrame.fromMatrix(S.c, S.axis, M.u)
		M.band.Transparency = (t < T_SIG or out >= 1) and 1 or (0.1 + 0.9 * out)
		for _, e in ipairs(M.carriers) do
			local a = e.a0 + spin
			local dir = M.u * math.cos(a) + M.w * math.sin(a)
			e.p.CFrame = CFrame.new(S.c + dir * S.r * (1.05 + 0.3 * out) + S.axis * e.h)
			e.pe.Rate = (t >= T_SIG and t < 4.9) and 14 or 0
		end
		if M.atm and t >= T_SIG then -- 解锁后的原透明度在 PlanetFX 存的 FX_T 里
			local base = M.atm:GetAttribute("FX_T") or M.atmT
			local pulse = math.sin(math.pi * seg(t, T_SIG, T_SIG_END))
			M.atm.Transparency = base - (base - 0.72) * pulse
		end
	end,
	done = function(S)
		local a = S.mars.atm
		if a then a.Transparency = a:GetAttribute("FX_T") or S.mars.atmT end -- cleanup 里 setUnlocked 会再按锁定 / 解锁落定
	end,
}

SIG.saturn = {
	init = function(S)
		S.sat = { ring = ringGroup(S.m, { "Ring", "RingDust", "RingSweep", "RingGlint" }) }
		local ring = S.m:FindFirstChild("Ring")
		S.sat.up = ring and ring.CFrame.UpVector or S.axis
		S.sat.R = ring and ring.Size.X / 2 or S.r * 2.3
		S.sat.glint = fxPart("SaturnGlint", { Material = Enum.Material.Neon, Color = GOLD, Transparency = 1,
			Size = V(S.sat.R * 0.5, 0.6, S.r * 0.14) })
	end,
	at = function(S, t)
		local A = S.sat
		local u = seg(t, T_SIG, 4.1)
		-- 0.5 → 1.06 → 1（回弹）
		local k = (u < 0.75) and (0.5 + 0.56 * smooth(u / 0.75)) or (1.06 - 0.06 * smooth((u - 0.75) / 0.25))
		if t < T_SIG then k = 0.5 end
		placeGroup(A.ring, S.c, CFrame.new(), k)
		-- 金色反光：沿环面扫一圈
		local g = seg(t, 3.9, 5.2)
		local n, e1, e2 = basis(A.up)
		local a = g * math.pi * 2
		local dir = e1 * math.cos(a) + e2 * math.sin(a)
		A.glint.CFrame = CFrame.fromMatrix(S.c + dir * A.R * 0.72, dir, n)
		A.glint.Transparency = (g > 0 and g < 1) and (0.15 + 0.85 * math.abs(g * 2 - 1) ^ 3) or 1
	end,
	done = function(S) restoreGroup(S.sat.ring) end,
}

SIG.uranus = {
	init = function(S)
		S.ura = { ring = ringGroup(S.m, { "Ring", "RingSweep" }), mist = {}, fired = false }
		for i = 1, 2 do
			local p = fxPart("UranusMist", { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon,
				Color = (i == 1) and hex("6FDCF0") or hex("22A8CC"), Transparency = 1, Size = V(1, 1, 1), CFrame = CFrame.new(S.c) })
			-- 冰晶：从寒雾球面向外飘（Play 里看得到）
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = SPARK
			pe.Color = ColorSequence.new(Color3.new(1, 1, 1), hex("8FE6F2"))
			pe.LightEmission, pe.LightInfluence = 1, 0
			pe.Shape = Enum.ParticleEmitterShape.Sphere
			pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			pe.Speed = NumberRange.new(S.r * 0.2, S.r * 0.5)
			pe.Lifetime = NumberRange.new(0.8, 1.4)
			pe.RotSpeed = NumberRange.new(-180, 180)
			pe.Size = NumberSequence.new({ NSK(0, S.r * 0.05), NSK(1, 0) })
			pe.Rate = 0
			pe.Parent = p
			table.insert(S.ura.mist, { p = p, pe = pe })
		end
	end,
	at = function(S, t)
		local A = S.ura
		local spin = smooth(seg(t, T_SIG, 4.9)) * math.pi * 2
		placeGroup(A.ring, S.c, CFrame.Angles(0, spin, 0), 1)
		for i, e in ipairs(A.mist) do
			local t0 = 2.55 + (i - 1) * 0.5
			local m = seg(t, t0, t0 + 1.3)
			e.p.Size = V(1, 1, 1) * S.r * 2 * (1.04 + 0.95 * smooth(m))
			e.p.Transparency = (m > 0 and m < 1) and (0.15 + 0.85 * smooth(m)) or 1
			e.pe.Rate = (m > 0 and m < 0.6) and 60 or 0
		end
		if t >= 2.55 and not A.fired then -- 朝镜头的青色冲击环，让「喷出」读得出来
			A.fired = true
			local face = CFrame.lookAt(S.c, S.view) * CFrame.Angles(-math.pi / 2, 0, 0)
			FX.ring(face, S.r * 1.05, S.r * 2.1, hex("7FE3F5"), 1.3, { width = S.r * 0.1, height = 1 })
			FX.ring(face, S.r * 1.0, S.r * 1.6, Color3.new(1, 1, 1), 0.9, { width = S.r * 0.05, height = 1 })
		end
	end,
	done = function(S) restoreGroup(S.ura.ring) end,
}

SIG.neptune = {
	init = function(S)
		local sw = S.m:FindFirstChild("DarkSpotSwirl")
		S.nep = { swirl = sw and ringGroup(S.m, { "DarkSpotSwirl" }), bolts = {} }
		local spot = sw and sw:GetPivot().Position or (S.c + V(0, -S.r, 0))
		S.nep.spot = spot
		S.nep.n = (spot - S.c).Unit
		local _, u, w = basis(S.nep.n)
		local R = S.r * 1.03
		local function onSphere(v) return S.c + v.Unit * R end
		-- 一段折线 = 亮芯（白蓝）+ 外层辉光（宽、半透明蓝）
		local function stroke(segs, A, Bp, core)
			local len = (Bp - A).Magnitude
			local cf = CFrame.lookAt((A + Bp) / 2, Bp)
			table.insert(segs, { p = fxPart("NeptuneBolt", { Material = Enum.Material.Neon, Color = hex("E6F7FF"), Transparency = 1,
				Size = V(core, core, len), CFrame = cf }), t = 0 })
			table.insert(segs, { p = fxPart("NeptuneBolt", { Material = Enum.Material.Neon, Color = hex("5FB8FF"), Transparency = 1,
				Size = V(core * 3, core * 3, len), CFrame = cf }), t = 0.6 })
		end
		-- 闪电：暗斑周围 6 道折线（每道 4 段主干 + 2 条分叉），各闪两下
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2 + 0.4
			local d = u * math.cos(a) + w * math.sin(a)
			local side = u * -math.sin(a) + w * math.cos(a)
			local pts, segs = {}, {}
			for j = 0, 4 do
				local off = d * S.r * (0.16 + 0.11 * j) + side * math.sin(j * 2.3 + i) * S.r * 0.06
				table.insert(pts, onSphere(S.nep.n * R + off))
			end
			local core = S.r * 0.035
			for j = 1, 4 do stroke(segs, pts[j], pts[j + 1], core * (1 - j * 0.12)) end
			for b = 2, 3 do -- 分叉
				local tip = onSphere((pts[b] - S.c) + (d * 0.5 + side * ((b == 2) and 1 or -1)) * S.r * 0.12)
				stroke(segs, pts[b], tip, core * 0.6)
			end
			table.insert(S.nep.bolts, { t = 2.95 + (i - 1) * 0.36, segs = segs, at = pts[2], fired = false })
		end
		S.nep.fired = false
	end,
	at = function(S, t)
		local A = S.nep
		if A.swirl then
			-- 暗斑绕自己的法线加速旋转（多转 2.5 圈）后减速
			local spin = smooth(seg(t, T_SIG, T_SIG_END)) * math.pi * 5
			local rel = CFrame.lookAt(A.spot, A.spot + A.n)
			for _, e in ipairs(A.swirl) do
				local o = rel:ToObjectSpace(e.cf)
				e.p.CFrame = rel * CFrame.Angles(0, 0, spin) * o
			end
		end
		for _, b in ipairs(A.bolts) do
			local dt = t - b.t
			local on = (dt >= 0 and dt < 0.1) or (dt >= 0.17 and dt < 0.27) -- 闪两下
			for _, s in ipairs(b.segs) do s.p.Transparency = on and s.t or 1 end
			if dt >= 0 and not b.fired then
				b.fired = true
				FX.flash(b.at, hex("9FDCFF"), S.r * 0.9, 5, 0.3)
			end
		end
		if t >= 2.9 and not A.fired then
			A.fired = true
			local face = CFrame.lookAt(A.spot, A.spot + A.n) * CFrame.Angles(-math.pi / 2, 0, 0)
			FX.ring(face, S.r * 0.2, S.r * 0.75, hex("6FC8FF"), 1.2, { width = S.r * 0.06, height = 1 })
			FX.flash(A.spot + A.n * S.r * 0.2, hex("8FD3FF"), S.r * 1.5, 3, 1.5)
		end
	end,
	done = function(S) if S.nep.swirl then restoreGroup(S.nep.swirl) end end,
}

------------------------------------------------------------------ 演出
function PR.prepare(key, opts)
	opts = opts or {}
	local st = capture(key)
	if not st then return nil end
	PR.reset(key)
	local S = setmetatable({ st = st, key = key, m = st.m, opts = opts, c = st.body.c, r = st.body.r, temp = {}, stage = 0, t = -1 }, { __index = PR })
	local body = st.m:FindFirstChild("Body")
	S.axis = body and body.CFrame.UpVector or Vector3.yAxis
	S.view = opts.viewFrom or (O.bodies.moon and (V(0, 40, 80) * O.S)) or (S.c + V(0, 0, 400))
	S.sig = SIG[key]
	if S.sig then S.sig.init(S) end
	return S
end

function PR.at(S, t)
	local st = S.st
	local toCam = (S.view - S.c)
	-- 0–1.8 护盾呼吸闪烁
	if S.stage == 0 then
		local f = 3 + t * 6
		if st.glow then st.glow.Transparency = 0.95 - 0.12 * (0.5 + 0.5 * math.sin(t * f)) end
		if t >= T_CRACK then
			S.stage = 1
			local sr = st.shieldSize and st.shieldSize.X / 2 or S.r * 1.2
			S.cracks = cracks(S.c, sr, toCam, math.max(1.2, S.r * 0.045))
			if st.glow then st.glow.Color = Color3.new(1, 1, 1) st.glow.Transparency = 0.8 end
			if st.shield then st.shield.Color = Color3.new(1, 1, 1) end
			screenFlash(LAVENDER, 0.35, 0.5)
			FX.shake(S.view, 0.4, 0.3)
			sfx("lock", 0.8)
		end
	end
	if S.stage == 1 then
		if st.shield then st.shield.Size = st.shieldSize * (1 + math.sin(t * 70) * 0.02) end
		if t >= T_BURST then
			S.stage = 2
			for _, p in ipairs(S.cracks) do p:Destroy() end
			S.cracks = nil
			if st.shield then st.shield.Size = st.shieldSize end
			local sr = st.shieldSize and st.shieldSize.X / 2 or S.r * 1.2
			local burst = fxPart("ShieldShards", { Shape = Enum.PartType.Ball, Transparency = 1, Size = V(1, 1, 1) * sr * 2, CFrame = CFrame.new(S.c) })
			local pal = PR.PALETTE[S.key] or { shards = { LAVENDER, GOLD, Color3.new(1, 1, 1), hex("FFB36B") }, ring = GOLD }
			for _, col in ipairs(pal.shards) do
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = SPARK
				pe.Color = ColorSequence.new(col)
				pe.LightEmission, pe.LightInfluence = 1, 0
				pe.Shape = Enum.ParticleEmitterShape.Sphere
				pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
				pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
				pe.Speed = NumberRange.new(S.r * 0.5, S.r * 1.6)
				pe.Lifetime = NumberRange.new(1.2, 2.5)
				pe.Drag = 0.6
				pe.Size = NumberSequence.new({ NSK(0, S.r * 0.07), NSK(1, 0) })
				pe.Rate = 0
				pe.Parent = burst
				pe:Emit(75)
			end
			Debris:AddItem(burst, 3)
			local face = CFrame.lookAt(S.c, S.c + toCam.Unit) * CFrame.Angles(-math.pi / 2, 0, 0)
			FX.ring(face, S.r * 1.1, S.r * 1.9, pal.ring, 1.1, { width = S.r * 0.12, height = 1 })
			FX.ring(face, S.r * 0.9, S.r * 1.5, LAVENDER, 1.5, { width = S.r * 0.1, height = 1 })
			screenFlash(hex("FFE8C0"), 0.9, 0.7)
			FX.shake(S.view, 0.8, 0.5)
			sfx(PR.SOUND[S.key] or "unlock")
			setLockParts(st, false)
			setGate(st, "normal")
		end
	end
	-- 2.35–3.8 恢复全彩（先过亮 0.35 再回落）
	if S.stage == 2 then
		local u = seg(t, T_BURST, 3.8)
		applyColors(st, u, 0.35 * math.sin(math.pi * u))
	end
	if S.sig then S.sig.at(S, t) end
end

function PR.runTo(S, t)
	S:at(t)
	S.t = t
end

function PR.cleanup(S)
	if S.cracks then for _, p in ipairs(S.cracks) do p:Destroy() end end
	if S.sig and S.sig.done then S.sig.done(S) end
	for _, n in ipairs({ "MarsStorm", "MarsDustCore", "SaturnGlint", "UranusMist", "NeptuneBolt" }) do
		for _, p in ipairs(folder():GetChildren()) do
			if p.Name == n then p:Destroy() end
		end
	end
	local st = S.st
	if st.shield then st.shield.Size, st.shield.Color = st.shieldSize, st.shieldColor end
	if st.glow then st.glow.Transparency, st.glow.Color = st.glowT, st.glowColor end
	PR.setUnlocked(S.key, (S.t >= T_BURST) and 1 or 0)
end

function PR.play(key, opts)
	opts = opts or {}
	local cam = workspace.CurrentCamera
	local S = PR.prepare(key, opts)
	if not S then return end
	local camFrom, camType, view
	if opts.camera and cam then
		camFrom, camType = cam.CFrame, cam.CameraType
		S.view = camFrom.Position
		local dir = (camFrom.Position - S.c).Unit
		local far = (key == "saturn") and 6 or 4.6 -- 土星连环一起框进来
		view = CFrame.lookAt(S.c + dir * S.r * far + V(0, S.r * 0.5, 0), S.c)
		cam.CameraType = Enum.CameraType.Scriptable
	end
	local t0 = os.clock()
	while true do
		local t = math.min(os.clock() - t0, PR.DUR)
		if view then
			local k = smooth(t / 1.2) * (1 - smooth((t - (PR.DUR - 0.6)) / 0.6))
			cam.CFrame = camFrom:Lerp(view, k)
		end
		S:runTo(t)
		if t >= PR.DUR then break end
		task.wait()
	end
	S:cleanup()
	if view then
		cam.CFrame = camFrom
		cam.CameraType = camType
	end
	return S
end

return PR
