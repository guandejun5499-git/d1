--[[
	KunShow · F7 星鲲巡游演出（美术，A4 成品，12-04）→ ReplicatedStorage.OrbitShared.KunShow
	方案：docs/M2_星系尺度与F7星鲲巡游_方案.md B 节 + docs/M2_A4-A8_方案.md A4。客户端模块，全部只在本地生效。
	接口（B6，逻辑 KunHud 接线）：
	  local show = KunShow.new(seed, opts)   opts.personal = true：新人保底单人版（表现相同，只是本地单独播）；opts.gui 预览用 ScreenGui 父级
	  show:warn(t)    t = 距 kunStart 的秒数（−20 → 0），每帧调；异兆 / 影过 / 裂空
	  show:run(t)     0 → 20，每帧调；破云而出 / 巡游 / 入渊 / 复明
	  show:take(orbId, mine, pos, target)   抢到 / 被抢：传 pos 时火花 + 光点飞向 target（火箭）；不传只出声
	  show:cleanup()  任何时候都能调：Lighting / Sky 还原成 new 时的快照，删除所有临时对象
	  KunShow.path(seed) → { points, times, length }；KunShow.passTimes(seed) → { saturn = t, jupiter = t, mars = t, moon = t }（头部最接近各星的时刻，0 = kunStart）
	时间轴（B3）：−20 异兆（星光变暗、偏青紫）→ −12 影过（远处巨大剪影横掠）→ −3 裂空（入口漩涡张开、全场最暗）
	  → 0 破云而出（白闪、换「鲲域」色调、轻震、巨鲲冲出漩涡）→ 2–13 巡游（鳞光雪、掠过土星 / 木星 / 火星、家园天顶）
	  → 13 入渊（出口漩涡，巨鲲扎进去，收成光点爆散）→ 15–20 复明（淡白闪，色调回原样）。
	不上传正式版（总控 12-04）：鲲域天空 = ColorCorrection / Atmosphere / Sky.StarCount 渐变 + 白闪；
	  可选开关 K.SKYBOX（enabled + 6 面贴图 ID，默认关、ID 留空）：打开后在破云白闪瞬间把现有 Sky 的 6 面换成鲲域天空盒，复明白闪时换回。
	  漩涡 = 3 层旋转的 Neon 环 + 暗色涡心 + 中心光球 + 向内吸的粒子 + 收拢时爆散的光雨；鳞光雪 = 跟相机走的粒子罩（≤ 300 颗）；
	  家园水波光纹 = 相机头顶一盏向下的青色呼吸聚光灯（地面上的人才有，焦散贴图待上传）；星球反应 = 巨鲲经过时星球外一层青色光壳一扫而过；
	  抢到光球 = take(orbId, true, pos, target)：光球处火花 + 6 个光点飞向 target（火箭 Model / Part / Vector3）；鲸鸣 = SoundBank kunCall / kunHorn。
	  近景巨鲲压亮度（规范 2.2）：Neon 件透明 ≥ 0.35、贴图鲸身顶点色 × 0.8、自带灯亮度减半；鲲域色调不再提亮，额外 Bloom 很轻。
	  没做包住相机的星云球（球零件从里面看不见，且有排序问题），用调色 / 天空盒代替（总控 12-04 同意）。
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local SH = script.Parent
local O = require(SH.Orbits)
local KP = require(SH.KunPeng)
local FX = require(SH.ShowFX)
local Sound = require(SH.SoundBank)

local K = {}
K.__index = K

local V = Vector3.new
local hex = Color3.fromHex
local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end

K.WARN = 20
K.SWIM = 15 -- 巨鲲出场到入渊结束（= Economy.KUN.duration）
K.RECOVER = 5 -- 入渊后复明
local okE, E = pcall(function() return require(SH.logic.Economy) end)
if okE and E and E.KUN then
	K.WARN, K.SWIM = E.KUN.warn or K.WARN, E.KUN.duration or K.SWIM
end
K.SCALE = 3 -- 巡游巨鲲比例（头到尾柄约 870 格）
K.SHADOW_SCALE = 12 -- 影过剪影比例（远在星系外圈，约 3500 格长）
K.VORTEX_R = 900 -- 漩涡外环半径（离家园约 3000 格，约占 17°）
-- 可选：鲲域天空盒（上传后填 ID 并打开；用户不在期间不上传）
K.SKYBOX = { enabled = false, SkyboxBk = "", SkyboxDn = "", SkyboxFt = "", SkyboxLf = "", SkyboxRt = "", SkyboxUp = "" }
K.TEAL = hex("7FE3FF")
K.GOLD = hex("FFD27A")
K.VIOLET = hex("8A5CFF")
-- 鲲域色调（白模用调色代替天空盒）：异兆末 / 裂空最暗 / 巡游
local CC_OMEN = { TintColor = hex("B4C4FF"), Saturation = -0.25, Brightness = -0.04, Contrast = 0.05 }
local CC_RIFT = { TintColor = hex("98A6FF"), Saturation = -0.4, Brightness = -0.1, Contrast = 0.1 }
local CC_SEA = { TintColor = hex("B6DCF2"), Saturation = -0.05, Brightness = -0.05, Contrast = 0.06 } -- 不提亮（白模时近景鲸身发白）
local CC_OFF = { TintColor = Color3.new(1, 1, 1), Saturation = 0, Brightness = 0, Contrast = 0 }

------------------------------------------------------------------ 路线（服务器、客户端同一结果）
-- 节点：入口（外圈星云深处）→ 土星 → 木星 → 火星（都从星球朝家园一侧掠过）→ 家园天顶 → 虫洞方向出口
-- times = 头部到达各节点的时刻（kunStart = 0）；出场 0–2 s 只走一小段，天顶附近放慢
-- 家园看出去的方位角 / 仰角 / 距离 → 世界坐标（同 Orbits.LAYOUT 的量法）；入口、出口都避开星球所在的视线
local function sph(az, el, D)
	local a, e = math.rad(az), math.rad(el)
	return O.HOME + V(math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)) * D
end
local ENTRIES = {
	function() return sph(160, 70, 3800) end, -- 头顶偏后方的外圈深处（离最近的天王星 33°）
	function() return sph(110, 28, 3400) end, -- 土星外侧（东，离土星 36°）
}
local EXITS = {
	-- 总控 12-04：出口离虫洞和所有星球 ≥ 25°（漩涡本身约 15° 半径，不叠）
	function() return sph(-140, 28, 3400) end, -- 虫洞西侧下方（离虫洞 34°）
	function() return sph(-160, 40, 3400) end, -- 再往西（离虫洞 39°）
}
local function front(key, k, lift)
	local b = O.bodies[key]
	return O.HOME + (b.c - O.HOME) * k + V(0, lift or 0, 0)
end
-- 12-08 (user: no folding, no snapping turns): the Catmull-Rom line turned almost on the spot at the Mars node (radius
-- about 45 studs: Jupiter → Mars → back east to the zenith → west to the exit) and the 870-stud body folded there.
-- Now the zenith node sits west of the home, on the way to the exit, and the line is resampled every SMOOTH_STEP studs
-- and smoothed (fixed ends); the knots keep their times at their new arc length. 30 seeds: tightest radius ≈ 600 studs,
-- the line stays within ≈ 320 studs of the planet nodes and ≈ 350 studs (horizontal) of the home.
K.SMOOTH_STEP, K.SMOOTH_PASSES = 100, 100
local function smoothPath(poly, cum, knotL)
	local L = cum[#cum]
	local n = math.max(2, math.floor(L / K.SMOOTH_STEP))
	local function sample(s)
		local lo, hi = 1, #cum
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if cum[mid] <= s then lo = mid else hi = mid end
		end
		local seg = cum[hi] - cum[lo]
		return poly[lo]:Lerp(poly[hi], if seg > 0 then math.clamp((s - cum[lo]) / seg, 0, 1) else 0)
	end
	local q = {}
	for i = 0, n do q[i + 1] = sample(i * L / n) end
	local kidx = {}
	for i, kl in knotL do kidx[i] = math.clamp(math.floor(kl / L * n + 0.5) + 1, 1, n + 1) end
	local tmp = {}
	for _ = 1, K.SMOOTH_PASSES do
		for i = 2, n do tmp[i] = (q[i - 1] + q[i] * 2 + q[i + 1]) * 0.25 end
		for i = 2, n do q[i] = tmp[i] end
	end
	local c2 = { 0 }
	for i = 2, #q do c2[i] = c2[i - 1] + (q[i] - q[i - 1]).Magnitude end
	local k2 = {}
	for i, idx in kidx do k2[i] = c2[idx] end
	return q, c2, k2, c2[#c2]
end
local pathCache = {}
function K.path(seed)
	seed = seed or 0
	if pathCache[seed] then return pathCache[seed] end
	local rng = Random.new(seed)
	local function jit(r) return V(rng:NextNumber(-r, r), rng:NextNumber(-r, r) * 0.5, rng:NextNumber(-r, r)) end
	local pts = {
		ENTRIES[rng:NextInteger(1, #ENTRIES)](),
		front("saturn", 0.5, 120) + jit(120),
		front("jupiter", 0.5, 100) + jit(100),
		front("mars", 0.55, 80) + jit(80),
		O.HOME + V(-350, 600, 250) + jit(60), -- 家园天顶（最低处；12-08 挪到家园西侧上空、顺着出口方向，不再折返）
		EXITS[rng:NextInteger(1, #EXITS)](),
	}
	local times = { 0, 4, 6.5, 8.6, 10.6, 13.4 }
	-- 稠密折线 + 累计弧长（Catmull-Rom，端点重复）
	local poly, cum, knotL = {}, {}, {}
	local N = 40
	local function cr(i, u)
		local p0, p1 = pts[math.max(1, i - 1)], pts[i]
		local p2, p3 = pts[math.min(#pts, i + 1)], pts[math.min(#pts, i + 2)]
		local u2, u3 = u * u, u * u * u
		return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 + (-p0 + 3 * p1 - 3 * p2 + p3) * u3)
	end
	local L = 0
	for i = 1, #pts - 1 do
		knotL[i] = L
		for j = 0, N - 1 do
			local p = cr(i, j / N)
			if #poly > 0 then L += (p - poly[#poly]).Magnitude end
			table.insert(poly, p)
			table.insert(cum, L)
		end
	end
	L += (pts[#pts] - poly[#poly]).Magnitude
	table.insert(poly, pts[#pts])
	table.insert(cum, L)
	knotL[#pts] = L
	poly, cum, knotL, L = smoothPath(poly, cum, knotL)
	local P = { points = pts, times = times, poly = poly, cum = cum, knotL = knotL, length = L }
	pathCache[seed] = P
	return P
end

-- 弧长 s 处的位置和切线（s < 0 / > length 沿端点切线延长）
local function at(P, s)
	local poly, cum = P.poly, P.cum
	if s <= 0 then
		local d = (poly[2] - poly[1]).Unit
		return poly[1] + d * s, d
	end
	if s >= P.length then
		local n = #poly
		local d = (poly[n] - poly[n - 1]).Unit
		return poly[n] + d * (s - P.length), d
	end
	local lo, hi = 1, #cum
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if cum[mid] <= s then lo = mid else hi = mid end
	end
	local seg = cum[hi] - cum[lo]
	local u = seg > 0 and (s - cum[lo]) / seg or 0
	local d = poly[hi] - poly[lo]
	return poly[lo]:Lerp(poly[hi], u), d.Magnitude > 1e-3 and d.Unit or Vector3.zAxis
end

-- 时刻 t → 头部弧长：节点之间按时间线性 + 两端缓动；0–2 s 出场从 0 加速
local function headS(P, t)
	local T, KL = P.times, P.knotL
	if t <= T[1] then return KL[1] end
	for i = 1, #T - 1 do
		if t <= T[i + 1] then
			local u = (t - T[i]) / (T[i + 1] - T[i])
			if i == 1 then u = u * u end -- 出场：从漩涡里慢慢冲出来再加速
			return KL[i] + (KL[i + 1] - KL[i]) * u
		end
	end
	-- 出口之后：以最后一段的速度继续扎进漩涡
	local n = #T
	local v = (KL[n] - KL[n - 1]) / (T[n] - T[n - 1])
	return KL[n] + v * (t - T[n])
end

function K.passTimes(seed)
	local P = K.path(seed)
	local out = {}
	for _, key in ipairs({ "saturn", "jupiter", "mars", "moon" }) do
		local c, best, bt = O.bodies[key].c, math.huge, 0
		for t = 0, P.times[#P.times], 0.05 do
			local d = (at(P, headS(P, t)) - c).Magnitude
			if d < best then best, bt = d, t end
		end
		out[key] = math.floor(bt * 20 + 0.5) / 20
	end
	return out
end

------------------------------------------------------------------ 小工具
local function guiRoot(opts)
	if opts.gui then return opts.gui end
	local lp = Players.LocalPlayer
	if lp and RunService:IsRunning() then return lp:WaitForChild("PlayerGui") end
	return StarterGui
end

local function neon(parent, name, size, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

-- 整个模型本地显隐 / 淡入淡出：零件和贴花用 LocalTransparencyModifier，Beam / 粒子 / 拖尾开关
local function fadeModel(m, a)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = 1 - a
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			d.Enabled = a > 0.5
		end
	end
end

-- 剪影：远景模型整体压成近黑 + 微弱金边（白模：零件 / 贴花改深色，羽片留一点金）
local function silhouette(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = hex("05060E")
			d.Material = Enum.Material.SmoothPlastic
		elseif d:IsA("SpecialMesh") then -- 贴图鲸身：零件颜色管不到贴图，压顶点色
			d.VertexColor = V(0.04, 0.045, 0.08)
		elseif d:IsA("Decal") or d:IsA("Texture") then
			d.Color3 = hex("07080F")
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			d.Enabled = false
		end
	end
end

-- 游动摆动：路线上 pos / 前进方向 dir 处，距头 d 格的身体节（侧向 + 上下摆，越往尾越大；同 KP.wave，按比例放大）
local function wiggle(pos, dir, d, t, scale)
	local side = dir:Cross(Vector3.yAxis)
	side = side.Magnitude > 1e-3 and side.Unit or Vector3.xAxis
	local up = side:Cross(dir).Unit
	local amp = 18 * scale
	local k = 0.2 + d / (300 * scale)
	pos += side * math.sin(t * 1.1 - d / (70 * scale)) * amp * k + up * math.sin(t * 0.8 - d / (90 * scale)) * amp * 0.45 * k
	return CFrame.lookAt(pos, pos + dir, up)
end

------------------------------------------------------------------ 漩涡（出场 / 入渊共用，白模）
-- 3 层环（每层 18 段 Neon 弧片，各自转速），中心光球，一个向内吸的粒子；open 0–1 控制半径和亮度
local function buildVortex(parent, name, R)
	local m = Instance.new("Model")
	m.Name = name
	local rings = {}
	for li, L in ipairs({ { 1, K.VIOLET, 0.9 }, { 0.72, K.TEAL, -1.4 }, { 0.45, hex("E8E0FF"), 2.2 } }) do
		local ring = { k = L[1], spin = L[3], parts = {} }
		for i = 0, 35 do
			local p = neon(m, "Ring" .. li, V(1, 1, 1), L[2])
			ring.parts[i + 1] = p
		end
		rings[li] = ring
	end
	local eye = neon(m, "Eye", V(1, 1, 1), hex("05030F"), Enum.PartType.Cylinder) -- 暗色涡心
	eye.Material = Enum.Material.SmoothPlastic
	local core = neon(m, "Core", V(1, 1, 1), Color3.new(1, 1, 1), Enum.PartType.Ball)
	local pull = Instance.new("ParticleEmitter")
	pull.Name = "Pull"
	pull.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pull.Color = ColorSequence.new(K.TEAL, K.VIOLET)
	pull.LightEmission, pull.LightInfluence = 1, 0
	pull.Rate = 0
	pull.Lifetime = NumberRange.new(1.2, 1.6)
	pull.Speed = NumberRange.new(0)
	pull.Size = NumberSequence.new(R * 0.05)
	pull.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.InAndOut
	pull.Parent = core
	local rain = Instance.new("ParticleEmitter") -- 收拢时爆散的光雨（Emit 一次）
	rain.Name = "Rain"
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Color = ColorSequence.new(K.GOLD, K.TEAL)
	rain.LightEmission, rain.LightInfluence = 1, 0
	rain.Rate = 0
	rain.Lifetime = NumberRange.new(1.6, 2.6)
	rain.Speed = NumberRange.new(R * 0.4, R * 0.8)
	rain.SpreadAngle = Vector2.new(180, 180)
	rain.Drag = 1.2
	rain.Acceleration = V(0, -R * 0.15, 0)
	rain.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, R * 0.035), NumberSequenceKeypoint.new(1, R * 0.01) })
	rain.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
	rain.Parent = core
	m.Parent = parent
	return { model = m, rings = rings, eye = eye, core = core, pull = pull, rain = rain, R = R }
end

-- cf：漩涡中心，LookVector = 漩涡朝向（正对来路）；open 0–1；spin 时间
local function poseVortex(vx, cf, open, t)
	local R = vx.R * (0.15 + 0.85 * smooth(open))
	for _, ring in ipairs(vx.rings) do
		local r = R * ring.k
		local n = #ring.parts
		local segLen = 2 * math.pi * r / n * (ring.k == 1 and 1.02 or 0.7) -- 外环连成整圈，内两环留缝看得出转
		for i, p in ipairs(ring.parts) do
			local a = (i - 1) / n * 2 * math.pi + t * ring.spin
			local pos = cf * V(math.cos(a) * r, math.sin(a) * r, 0)
			p.Size = V(segLen, math.max(2, vx.R * 0.035 * ring.k), 2)
			p.CFrame = CFrame.fromMatrix(pos, cf.RightVector * -math.sin(a) + cf.UpVector * math.cos(a), cf.RightVector * math.cos(a) + cf.UpVector * math.sin(a))
			p.Transparency = 1 - 0.85 * open
		end
	end
	vx.eye.Size = V(2, R * 0.8, R * 0.8)
	local away = (cf.Position - O.HOME).Unit -- 涡心放在中心光球背后（从家园看），轴朝家园
	local ax = away:Cross(Vector3.yAxis)
	ax = ax.Magnitude > 1e-3 and ax.Unit or Vector3.xAxis
	vx.eye.CFrame = CFrame.fromMatrix(cf.Position + away * vx.R * 0.2, away, ax)
	vx.eye.Transparency = 1 - 0.75 * open
	vx.core.Size = Vector3.one * math.max(1, vx.R * 0.28 * open)
	vx.core.CFrame = cf
	vx.core.Transparency = 1 - 0.9 * open
	vx.pull.Rate = 60 * open
	vx.pull.Size = NumberSequence.new(vx.R * 0.05 * (0.4 + 0.6 * open))
end

------------------------------------------------------------------ 构造
function K.new(seed, opts)
	opts = opts or {}
	local S = setmetatable({ seed = seed or 0, opts = opts, cues = {}, conns = {} }, K)
	S.P = K.path(S.seed)
	local f = Instance.new("Folder")
	f.Name = "_KunShowFX" -- KunHud 占位版用了 _KunShow
	f.Archivable = false
	f.Parent = workspace
	S.folder = f
	-- Lighting 快照（cleanup 按它还原，不写死）
	local sky = Lighting:FindFirstChildOfClass("Sky")
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	S.snap = {
		sky = sky, stars = sky and sky.StarCount,
		atm = atm, atmColor = atm and atm.Color, atmDecay = atm and atm.Decay, atmGlare = atm and atm.Glare,
	}
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "_KunCC"
	cc.Archivable = false
	cc.Parent = Lighting
	S.cc = cc
	local bl = Instance.new("BloomEffect")
	bl.Name = "_KunBloom"
	bl.Archivable = false
	bl.Intensity, bl.Size, bl.Threshold = 0, 40, 1.6
	bl.Parent = Lighting
	S.bloom = bl
	return S
end

-- 演出里要用的东西，第一次用到时才建（warn 从中途开始也能补上）
-- 近景巨鲲压亮度（规范 2.2：Neon 加透明压亮、灯 ≤ 1）
local function tame(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			d.Transparency = math.max(d.Transparency, 0.35)
		elseif d:IsA("SpecialMesh") then
			d.VertexColor *= 0.8
		elseif d:IsA("Light") then
			d.Brightness = math.min(1, d.Brightness * 0.5)
		end
	end
end

function K:_whale()
	if not self.kun then
		local m = KP.build({ lod = "near", scale = K.SCALE })
		tame(m)
		m.Name = "Kun"
		m.Parent = self.folder
		self.kun = m
		self.segVis = {}
	end
	return self.kun
end

function K:_shadow()
	if not self.shade then
		local m = KP.build({ lod = "far", scale = K.SHADOW_SCALE })
		m.Name = "KunShadow"
		silhouette(m)
		m.Parent = self.folder
		self.shade = m
	end
	return self.shade
end

function K:_vortex(which)
	local key = which == "in" and "vxIn" or "vxOut"
	if not self[key] then
		local P = self.P
		local pos, d
		if which == "in" then
			pos, d = at(P, 0)
			d = -d -- 漩涡正对来路（巨鲲从里面冲出来）
		else
			pos, d = at(P, P.length)
		end
		local toHome = (O.HOME - pos).Unit
		local look = (d + toHome * 0.6).Unit -- 略转向家园，地面上看得到圆形
		self[key .. "CF"] = CFrame.lookAt(pos, pos + look)
		self[key] = buildVortex(self.folder, which == "in" and "VortexIn" or "VortexOut", K.VORTEX_R)
	end
	return self[key], self[key .. "CF"]
end

function K:_snow()
	if not self.snowPart then
		local p = Instance.new("Part")
		p.Name = "ScaleSnow"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(240, 1, 240)
		p.Parent = self.folder
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Snow"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, K.GOLD), ColorSequenceKeypoint.new(0.5, hex("FFF4D6")), ColorSequenceKeypoint.new(1, K.TEAL) })
		pe.LightEmission, pe.LightInfluence = 1, 0
		pe.Shape = Enum.ParticleEmitterShape.Box
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.Rate = 0
		pe.Lifetime = NumberRange.new(5, 6.5)
		pe.Speed = NumberRange.new(5, 9)
		pe.SpreadAngle = Vector2.new(15, 15)
		pe.RotSpeed = NumberRange.new(-90, 90)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0.3) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.15), NumberSequenceKeypoint.new(0.85, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = p
		self.snowPart, self.snow = p, pe
	end
	return self.snowPart, self.snow
end

function K:_flash(peak, dur)
	if not self.flashGui then
		local g = Instance.new("ScreenGui")
		g.Name = "_KunFlash"
		g.Archivable = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 50
		local fr = Instance.new("Frame")
		fr.Size = UDim2.fromScale(1, 1)
		fr.BackgroundColor3 = hex("F2F6FF")
		fr.BackgroundTransparency = 1
		fr.BorderSizePixel = 0
		fr.Parent = g
		g.Parent = guiRoot(self.opts)
		self.flashGui, self.flashFrame = g, fr
	end
	self.flashT, self.flashPeak, self.flashDur = os.clock(), peak, dur
end

-- 同一个 cue 只触发一次（warn / run 每帧调，时间会跳）
function K:_once(name, fn)
	if self.cues[name] then return end
	self.cues[name] = true
	fn()
end

local function lerpCC(cc, a, b, u)
	cc.TintColor = a.TintColor:Lerp(b.TintColor, u)
	cc.Saturation = a.Saturation + (b.Saturation - a.Saturation) * u
	cc.Brightness = a.Brightness + (b.Brightness - a.Brightness) * u
	cc.Contrast = a.Contrast + (b.Contrast - a.Contrast) * u
end

-- 天空状态：k 0 = 原样，1 = 鲲域；phase 决定用哪组色
function K:_sky(t)
	local cc, snap = self.cc, self.snap
	local starK
	if t < -12 then -- 异兆：慢慢偏青紫、变暗
		local u = smooth((t + 20) / 8)
		lerpCC(cc, CC_OFF, CC_OMEN, u)
		starK = 1 - 0.5 * u
	elseif t < 0 then -- 影过 → 裂空：最暗
		local u = smooth((t + 12) / 12)
		lerpCC(cc, CC_OMEN, CC_RIFT, u)
		starK = 0.5 - 0.35 * u
	elseif t < K.SWIM then -- 破云而出后：鲲域（白闪里瞬切）
		local u = smooth(t / 1.5)
		lerpCC(cc, CC_RIFT, CC_SEA, u)
		starK = 0.15 + 0.25 * u
		self.bloom.Intensity = 0.12 * u
	else -- 复明
		local u = smooth((t - K.SWIM) / K.RECOVER)
		lerpCC(cc, CC_SEA, CC_OFF, u)
		starK = 0.4 + 0.6 * u
		self.bloom.Intensity = 0.12 * (1 - u)
	end
	if snap.sky and snap.stars and not self.skyOn then snap.sky.StarCount = math.floor(snap.stars * starK) end
	self:_seaGlow(t)
	if snap.atm then
		local k = (t >= 0 and t < K.SWIM) and 1 or (t >= K.SWIM and 1 - smooth((t - K.SWIM) / K.RECOVER) or smooth((t + 20) / 20) * 0.5)
		snap.atm.Color = snap.atmColor:Lerp(hex("5FB8D8"), 0.6 * k)
	end
end

function K:_flashStep()
	if not self.flashT then return end
	local u = (os.clock() - self.flashT) / self.flashDur
	if u >= 1 then
		self.flashFrame.BackgroundTransparency = 1
		self.flashT = nil
		return
	end
	local a = u < 0.15 and u / 0.15 or 1 - (u - 0.15) / 0.85
	self.flashFrame.BackgroundTransparency = 1 - self.flashPeak * a
end

-- 可选天空盒切换（K.SKYBOX.enabled 且 6 面 ID 都填了才换；藏在白闪里）
function K:_skybox(on)
	local sky, cfg = self.snap.sky, K.SKYBOX
	if not sky then return end
	if on then
		if self.skyOn or not cfg.enabled then return end
		for _, f in ipairs({ "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }) do
			if (cfg[f] or "") == "" then return end
		end
		self.skySnap = {}
		for _, f in ipairs({ "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }) do
			self.skySnap[f] = sky[f]
			sky[f] = cfg[f]
		end
		self.skyOn = true
	elseif self.skyOn then
		for f, v in pairs(self.skySnap) do sky[f] = v end
		self.skyOn = false
	end
end

-- 家园水波光纹（占位）：相机头顶一盏向下的青色呼吸聚光灯，只在地面附近（相机高度 < 250）亮
function K:_seaGlow(t)
	local k = t < 0 and smooth((t + 20) / 6) or (t < K.SWIM and 1 or 1 - smooth((t - K.SWIM) / K.RECOVER))
	local cam = workspace.CurrentCamera
	if not cam then return end
	local pos = cam.CFrame.Position
	if pos.Y > 250 then k = 0 end
	if k <= 0 and not self.sea then return end
	if not self.sea then
		local p = Instance.new("Part")
		p.Name = "SeaGlow"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(1, 1, 1)
		p.Parent = self.folder
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Angle = 120
		l.Range = 60
		l.Color = K.TEAL
		l.Shadows = false
		l.Parent = p
		self.sea, self.seaLight = p, l
	end
	self.sea.CFrame = CFrame.new(pos + V(0, 30, 0))
	self.seaLight.Brightness = k * (0.45 + 0.25 * math.sin(os.clock() * 1.6)) -- 呼吸（规范：灯亮度 ≤ 1）
end

-- 星球反应：巨鲲头部经过（passTimes）前后 1.4 s，星球外一层青色光壳亮一下
function K:_planets(t)
	self.pass = self.pass or K.passTimes(self.seed)
	self.shells = self.shells or {}
	for key, pt in pairs(self.pass) do
		local u = (t - pt + 0.5) / 1.4
		local sh = self.shells[key]
		if u > 0 and u < 1 then
			if not sh then
				local b = O.bodies[key]
				sh = neon(self.folder, "Rim_" .. key, Vector3.one * b.r * 2.25, K.TEAL, Enum.PartType.Ball)
				sh.CFrame = CFrame.new(b.c)
				self.shells[key] = sh
			end
			sh.Transparency = 1 - 0.22 * math.sin(math.pi * u)
		elseif sh then
			sh.Transparency = 1
		end
	end
end

-- 抢到光球：火花 + 光点飞向火箭（run 里逐帧推进）
function K:_motes()
	if not self.motes then return end
	local now = os.clock()
	for i = #self.motes, 1, -1 do
		local mo = self.motes[i]
		local u = (now - mo.t0) / 0.6
		local tg = mo.target
		local to = typeof(tg) == "Vector3" and tg or (typeof(tg) == "Instance" and tg.Parent and (tg:IsA("Model") and tg:GetPivot().Position or tg:IsA("BasePart") and tg.Position)) or mo.from
		if u >= 1 then
			for _, p in ipairs(mo.parts) do p:Destroy() end
			table.remove(self.motes, i)
		else
			for j, p in ipairs(mo.parts) do
				local e = smooth(u + j * 0.02)
				local arc = math.sin(math.pi * e) * mo.spread[j]
				p.CFrame = CFrame.new(mo.from:Lerp(to, e) + arc)
				p.Transparency = 0.2 + 0.8 * u * u
			end
		end
	end
end

------------------------------------------------------------------ 每帧驱动
function K:warn(t)
	if self.cleaned then return end
	t = math.clamp(t, -K.WARN, 0)
	self:_sky(t)
	self:_flashStep()
	-- 异兆：远处一声低沉鲸鸣
	self:_once("call1", function() Sound.play("kunCall", nil, 0.85) end)
	-- 影过：−12 → −3，远景剪影从星系外圈横掠，最后沉回星云
	if t >= -12 and t < -3 then
		local m = self:_shadow()
		local u = (t + 12) / 9
		local D = 9800
		local function p(uu) -- 方位角 85° → −65°（东 → 西北），仰角 38° → 24°（沉回星云）
			local a, e = math.rad(85 - 150 * uu), math.rad(38 - 14 * smooth(uu))
			return O.HOME + V(math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)) * D
		end
		local perU = D * math.rad(150)
		KP.pose(m, function(d)
			local uu = u - d / perU
			local pos = p(uu)
			return wiggle(pos, (pos - p(uu - 0.01)).Unit, d, t, K.SHADOW_SCALE)
		end, t)
		fadeModel(m, smooth(u / 0.12) * (1 - smooth((u - 0.8) / 0.2)))
		self:_once("call2", function() Sound.play("kunHorn", nil, 0.8) end)
	elseif self.shade then
		fadeModel(self.shade, 0)
	end
	-- 裂空：−3 → 0 入口漩涡张开
	if t >= -3 then
		local vx, cf = self:_vortex("in")
		poseVortex(vx, cf, smooth((t + 3) / 3) * 0.85, t)
		self:_once("rift", function() Sound.play("charge", nil, 0.5) end)
	end
end

function K:_poseWhale(t)
	local m = self:_whale()
	local P = self.P
	local s0 = headS(P, t)
	local scale = K.SCALE
	-- 身体：距头 d 格处 = 路线上 s0 − d
	KP.pose(m, function(d)
		local pos, dir = at(P, s0 - d)
		return wiggle(pos, dir, d, t, scale)
	end, t)
	-- 出场前 / 入渊后藏起漩涡另一侧的身体节
	for _, seg in ipairs(m:GetChildren()) do
		local off = seg:IsA("Model") and seg:GetAttribute("Offset")
		if off then
			local s = s0 - off
			local vis = s > -20 * scale and s < P.length + 20 * scale
			if self.segVis[seg] ~= vis then
				self.segVis[seg] = vis
				fadeModel(seg, vis and 1 or 0)
			end
		end
	end
end

function K:run(t)
	if self.cleaned then return end
	t = math.clamp(t, 0, K.SWIM + K.RECOVER)
	self:_sky(t)
	-- 破云而出：白闪（换鲲域）+ 轻震 + 完整鲸鸣
	self:_once("burst", function()
		self:_flash(0.75, 0.9)
		self:_skybox(true)
		Sound.play("kunCall", nil, 1)
		Sound.play("kunHorn", nil, 1)
		local cam = workspace.CurrentCamera
		if cam then FX.shake(cam.CFrame.Position, 0.6, 0.8) end
	end)
	self:_flashStep()
	if self.shade then fadeModel(self.shade, 0) end
	-- 入口漩涡：0–2 s 保持张开，然后 2 s 收拢
	if self.vxIn or t < 4 then
		local vx, cf = self:_vortex("in")
		local open = t < 2 and 0.85 + 0.15 * smooth(t / 0.4) or 1 - smooth((t - 2) / 2)
		poseVortex(vx, cf, open, t)
	end
	-- 巨鲲
	if t < K.SWIM + 0.5 then
		self:_poseWhale(t)
	elseif self.kun then
		fadeModel(self.kun, 0)
	end
	-- 鳞光雪：2 → 13 s，跟相机走
	local cam = workspace.CurrentCamera
	local snowK = smooth((t - 1.5) / 1.5) * (1 - smooth((t - 13) / 2))
	if snowK > 0 or self.snow then
		local p, pe = self:_snow()
		pe.Rate = 45 * snowK -- 寿命约 6 s → 同时最多约 270 颗
		if cam then p.CFrame = CFrame.new(cam.CFrame.Position + V(0, 70, 0)) end
	end
	self:_planets(t)
	self:_motes()
	-- 入渊：出口漩涡 12.6 张开，巨鲲扎进去，15 收成光点
	if t >= 12.6 then
		local vx, cf = self:_vortex("out")
		local open = t < K.SWIM and smooth((t - 12.6) / 0.8) or 1 - smooth((t - K.SWIM) / 0.6)
		poseVortex(vx, cf, open, t)
		self:_once("dive", function() Sound.play("kunHorn", nil, 0.9) end)
		if t >= K.SWIM then
			self:_once("collapse", function()
				self:_flash(0.3, 1.2) -- 复明：很淡的第二次白闪
				FX.flash(cf.Position, K.TEAL, 60, 1, 0.8)
				vx.rain:Emit(80)
				Sound.play("reveal", nil, 0.7)
				self:_skybox(false)
			end)
		end
	end
end

-- pos：光球位置；target：火箭（Model / Part / Vector3）。不传 pos 就只出声
function K:take(orbId, mine, pos, target)
	if self.cleaned or not mine then return end
	Sound.play("claim", nil, 1.1)
	if typeof(pos) ~= "Vector3" then return end
	FX.sparks(pos, 14, 30, { K.GOLD, hex("FFF4D6") })
	local parts, spread = {}, {}
	local rng = Random.new(orbId and #tostring(orbId) or 1)
	for j = 1, 6 do
		parts[j] = neon(self.folder, "Mote", Vector3.one * 1.6, j % 2 == 0 and K.TEAL or K.GOLD, Enum.PartType.Ball)
		parts[j].CFrame = CFrame.new(pos)
		spread[j] = rng:NextUnitVector() * 14
	end
	self.motes = self.motes or {}
	table.insert(self.motes, { parts = parts, spread = spread, from = pos, target = target or pos, t0 = os.clock() })
end

function K:cleanup()
	if self.cleaned then return end
	self.cleaned = true
	for _, c in ipairs(self.conns) do c:Disconnect() end
	self:_skybox(false)
	local snap = self.snap
	if snap.sky and snap.stars then snap.sky.StarCount = snap.stars end
	if snap.atm then
		snap.atm.Color, snap.atm.Decay, snap.atm.Glare = snap.atmColor, snap.atmDecay, snap.atmGlare
	end
	if self.cc then self.cc:Destroy() end
	if self.bloom then self.bloom:Destroy() end
	if self.flashGui then self.flashGui:Destroy() end
	if self.folder then self.folder:Destroy() end
end

return K
