--[[
	FlightShow · P1 第 15 项 飞行表现（ReplicatedStorage.OrbitShared.FlightShow）
	客户端表现。航线沿用 Web Demo buildPath（乘场景放大 1.3，Orbits 模块）：
	  爬升（接着 LaunchShow 的升空，或从台面自己起飞）→ 进月球门 → 绕月 N 圈 →（可选：转场木星绕 N 圈）→ 返航 → 台上空悬停 → 降落
	表现：
	  尾焰外发光：喷口一颗半透明 Neon 光球 + 点光源（尾焰色）
	  尾迹：喷口一条尾焰色拖尾（1.4 s）+ 一条更长的白色航迹云（3 s）
	  过门：门上一圈金色闪光环
	  轨道狂热（fever）：开始时三层彩虹冲击环 + 彩虹火花；尾焰变彩虹、拖尾换成更长更宽的彩虹拖尾、
	    火箭周围彩虹星火；轨道虚线变成流动的彩虹、轨道门切到 fever（放大 1.6 倍、彩虹）；离开轨道时恢复
	  返航降落：反推尾焰（短、带烟），落地前缩回原尺寸
	FS.prepare(rocket, padCF, legs, opts) → show
	  padCF = 台上火箭的落位（PadRocket 原来的 pivot）；legs = { { body = "moon", orbits = 2, fever = { [2] = true } } }
	  opts.speed（默认 1.2）；opts.fromPad = true 时从台面起飞（邻居 / 单独演示），否则从火箭当前位置接着爬升；
	  opts.worldFever = false：狂热时不改轨道线和门（邻居的火箭用）
	  opts.landing = "perfect" | "great" | "early" | "crash"、opts.streak：降落和落地交给 CatchShow（第 16 项）；
	  "crash" 落地后再调 CrashShow.play（第 17 项）
	show:runTo(t) 逐帧 / show:play() 跑完；show.duration 总时长；FS.cleanup(show) 拆掉拖尾和光球、恢复轨道线和门
	M2 F2（12-02，美术）：opts.plan = 逻辑的航线（Rules.performance 的 plan，约定 5），opts.t0 = 服务器时刻里 FS 的 0 点
	  （点火松手后的升空引子，默认 1 / speed）。传了 plan 就不看 legs / timeline / ascentDuration，按 plan.laps 的时刻排：
	    爬升 → 每颗途经星一段「掠过」（整个掠过窗口；门首尾相连时只用 FLY_SHARE）→ 星间「转场」（门之间的空档，多长都行）
	    → 目的地绕圈 → 返航 → 降落。各段之间位置、方向、速度都连续（curveSeg：贝塞尔 + Hermite 缓动）。
	  v2（12-02 实飞反馈「晃、进出绕圈不自然」后重做）：掠过不再沿轨道弧，而是在门点沿「上一站 → 下一站」方向
	    （投影到门点切平面）直线擦过星球，速度取相邻两段平均速度较小者的一半；自己的飞行里把途经星的门转到正对
	    穿门方向（cleanup 还原）；返航从最后一圈的速度平滑接到台上空竖直下降。
	  每道门（掠过门在 gate 时刻、绕圈门在一圈结束）都和服务器时刻对齐，调用方每帧 runTo(t − t0) 即可。
	  段类型 show.segment.type：ascent / flyby / transfer / orbit / return / land（带 .body；flyby 段另有 G / dir / radial，
	    最后一圈 orbit 段 final = true）；show.velocity 当前速度向量、show.warp 跃迁 0–1、show.boostKick 助推 0–1、show.arriveKick 进入一颗星的减速冲击 1 → 0（A8）。
	  show:boost(i)：掠过门 PERFECT 时逻辑调（纯表现，不改门时刻），见 FS.boost；show:boostEntry()：入轨门 PERFECT，只播特效。
	  show:sling(info)：A 弹弓（12-14，分镜 A-T1 v0.2）掠过门判定后逻辑调，info = Rules.applySling 的返回值。
	    PERFECT 且这段缩短了：WARP，时长 = clamp(info.newLen × 0.65, 0.45, 1.2) 真实秒（甩出 0.15 s → 冲刺 43% → 减速 57%）；
	    PERFECT 但 info.belt（小行星段，不缩）或没缩：迷你 WARP 0.3 s（白闪 25% + 尾焰拉长，不动 FOV、不出星线）；
	    GREAT：青色小环；OK / MISS：什么都不放。show.slingKick 0–1 给镜头（FlightCamera：FOV +22、往后拉）。
	    包络按真实时间算（缩短那段的 show 时间是快放的）；全屏效果一定在 newLen 内收完，不跨进下一道门。航线仍匀速快放（逻辑 Rules.showTime）。
	  show:feverHit(chain)：狂热中每次 PERFECT（FeverFX 调，12-08）：卡帧 → 慢动作 → 冲刺追平 + 残影，纯画面，见 FS.feverHit。
	  F10（12-04）：plan.teaser = { body, start, finish } 时最后一圈后插 teaser 段（Level2Teaser 播，镜头写 show.teaserCam），
	    返航从 teaser.finish 开始；逻辑只需排 plan，不用另外调。
]]

local B = require(script.Parent.BuildLib)
local RK = require(script.Parent.RocketKit)
local O = require(script.Parent.Orbits)
local G = require(script.Parent.OrbitGate)
local FX = require(script.Parent.ShowFX)
local CA = require(script.Parent.CatchArms)
local CatchShow = require(script.Parent.CatchShow)
local Sound = require(script.Parent.SoundBank)
local Teaser = require(script.Parent.Level2Teaser)
local CS = game:GetService("CollectionService")

local V = Vector3.new
local NSK = NumberSequenceKeypoint.new
local S13 = O.S
local FS = {}

local RAINBOW = { B.hex("FF5E7A"), B.hex("FFB33D"), B.hex("FFE14D"), B.hex("3BD85C"), B.hex("3EA0FF"), B.hex("A46BFF") }
local GOLD = B.hex("FFC93C")
local BOOST = B.hex("7FE3FF") -- 助推冲击环 / 破风锥：亮青
local FLYBY = B.hex("8FE6FF") -- 掠过门闪光：冰蓝

local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x)
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end
local function bez3(p0, p1, p2, p3, u)
	local m = 1 - u
	return p0 * (m * m * m) + p1 * (3 * m * m * u) + p2 * (3 * m * u * u) + p3 * (u * u * u)
end

local function planetsFolder()
	local w = workspace:FindFirstChild("OrbitWorld")
	return w and w:FindFirstChild("Planets")
end
-- 场景里星球模型名：OrbitWorld.Planets.<Key 首字母大写>（Moon / Mars / Jupiter / Saturn / Uranus / Neptune）
local function modelOf(key) return key:sub(1, 1):upper() .. key:sub(2) end

local FLY_SHARE = 0.6 -- 掠过门之间没有转场时间时，掠过窗口里贴着星球擦过的部分，其余给星间跃迁（有转场时整个窗口都是擦过）
local WARP_SPEED = 240 -- 转场速度超过这个（studs/s）开始出跃迁光线，WARP_FULL 时最满
local WARP_FULL = 700
local WARP_STAR = 140 -- 星点拉丝起始速度（A8）
local ARRIVE_TIME = 0.8 -- 进入一颗星（转场 → 掠过 / 绕行）的减速冲击：镜头读 show.arriveKick 收一下视野（A8）
local TURN_MAX = 220 -- 火箭转向最快（度 / 秒）

------------------------------------------------------------------ 拖尾 / 光球
local function trail(parent, a0, a1, color, life, emission, transp)
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = color
	tr.Lifetime = life
	tr.LightEmission, tr.LightInfluence = emission, 0
	tr.FaceCamera = true
	tr.MinLength = 0.2
	tr.WidthScale = NumberSequence.new({ NSK(0, 1), NSK(1, 0.25) })
	tr.Transparency = transp
	tr.Parent = parent
	return tr
end

-- 给火箭挂飞行表现（拖尾、航迹云、喷口光球、狂热星火）；返回句柄
function FS.attach(rocket)
	local f = rocket:FindFirstChild("Flame")
	local anchor = f and f:FindFirstChild("FlameAnchor")
	if not anchor then return nil end
	local tier = f:GetAttribute("Tier") or 1
	local col = RK.FLAME[tier]
	local s = rocket:GetScale()
	local H = {}
	local folder = Instance.new("Folder")
	folder.Name = "FlightFX"
	folder.Parent = rocket
	H.folder = folder
	-- 喷口两侧的拖尾附件（喷口局部 X 方向，宽 2.6）
	local function att(x, y)
		local a = Instance.new("Attachment")
		a.Name = "FlightAtt"
		a.Position = V(x, y, 0)
		a.Parent = anchor
		return a
	end
	local w = 1.3
	local a0, a1 = att(-w, -0.6), att(w, -0.6)
	local c0, c1 = att(-0.35, -1.2), att(0.35, -1.2)
	H.flameTrail = trail(anchor, a0, a1, ColorSequence.new({
		ColorSequenceKeypoint.new(0, col.inner), ColorSequenceKeypoint.new(0.35, col.outer), ColorSequenceKeypoint.new(1, B.hex("3A3458")),
	}), 1.4, 0.8, NumberSequence.new({ NSK(0, 0.2), NSK(0.6, 0.6), NSK(1, 1) }))
	H.contrail = trail(anchor, c0, c1, ColorSequence.new(Color3.new(1, 1, 1), B.hex("C9CEE8")), 3, 0.3,
		NumberSequence.new({ NSK(0, 0.55), NSK(1, 1) }))
	H.contrail.WidthScale = NumberSequence.new({ NSK(0, 1), NSK(1, 3.5) }) -- 航迹云越往后越散
	H.rainbowTrail = trail(anchor, a0, a1, RK.RAINBOW, 2.6, 1, NumberSequence.new({ NSK(0, 0.05), NSK(0.7, 0.35), NSK(1, 1) }))
	H.rainbowTrail.WidthScale = NumberSequence.new({ NSK(0, 1.6), NSK(1, 0.6) })
	H.rainbowTrail.Enabled = false
	for _, t in ipairs({ H.flameTrail, H.contrail, H.rainbowTrail }) do t:SetAttribute("FlightFX", true) end
	-- 喷口外发光
	local g = Instance.new("Part")
	g.Name = "FlameGlow"
	g.Shape = Enum.PartType.Ball
	g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
	g.Material = Enum.Material.Neon
	g.Color = col.outer
	g.Transparency = 0.72
	g.Size = V(2.6, 2.6, 2.6) * s
	g.CFrame = anchor.CFrame * CFrame.new(0, -0.8 * s, 0)
	g.Parent = folder
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = col.outer, 22, 2, false
	l.Parent = g
	H.glow, H.light = g, l
	-- 狂热星火（火箭周围）
	local au = Instance.new("Attachment")
	au.Name = "FeverAura"
	au.Position = V(0, 4 * s, 0)
	au.Parent = anchor
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = RK.RAINBOW
	pe.LightEmission, pe.LightInfluence = 1, 0
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.5, 0.9)
	pe.Speed = NumberRange.new(4, 9)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 2
	pe.Size = NumberSequence.new({ NSK(0, 0.9), NSK(1, 0) })
	pe.Parent = au
	H.aura = pe
	-- 跃迁光线（F2）：火箭前方一块看不见的薄板往后喷细长光线，粒子锁在板上跟着火箭走；FS.at 按速度调 Rate
	local wd = Instance.new("Part")
	wd.Name = "WarpDisc"
	wd.Anchored, wd.CanCollide, wd.CanQuery, wd.CanTouch, wd.CastShadow = true, false, false, false, false
	wd.Transparency = 1
	wd.Size = V(30, 0.2, 30) * s
	wd.CFrame = anchor.CFrame
	wd.Parent = folder
	local wp = Instance.new("ParticleEmitter")
	wp.Name = "Warp"
	wp.Texture = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
	wp.Color = ColorSequence.new(Color3.new(1, 1, 1), B.hex("9FD8FF"))
	wp.LightEmission, wp.LightInfluence = 1, 0
	wp.Shape = Enum.ParticleEmitterShape.Box
	wp.EmissionDirection = Enum.NormalId.Bottom
	wp.Orientation = Enum.ParticleOrientation.VelocityParallel
	wp.LockedToPart = true
	wp.Rate = 0
	wp.Lifetime = NumberRange.new(0.2, 0.28)
	wp.Speed = NumberRange.new(260, 320)
	wp.Size = NumberSequence.new({ NSK(0, 1.4), NSK(1, 0.9) })
	wp.Squash = NumberSequence.new(3)
	wp.Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.15, 0.35), NSK(0.8, 0.5), NSK(1, 1) })
	wp.Parent = wd
	H.warp, H.warpDisc = wp, wd
	-- 星点拉丝（A8）：同一块薄板再喷一层细小的星点，压成细长线；比跃迁光线更早出现（WARP_STAR 起），转场一开始就有速度感
	local st = Instance.new("ParticleEmitter")
	st.Name = "StarStreak"
	st.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	st.Color = ColorSequence.new(B.hex("D8ECFF"))
	st.LightEmission, st.LightInfluence = 1, 0
	st.Shape = Enum.ParticleEmitterShape.Box
	st.EmissionDirection = Enum.NormalId.Bottom
	st.Orientation = Enum.ParticleOrientation.VelocityParallel
	st.LockedToPart = true
	st.Rate = 0
	st.Lifetime = NumberRange.new(0.3, 0.45)
	st.Speed = NumberRange.new(180, 240)
	st.Size = NumberSequence.new({ NSK(0, 0.45), NSK(1, 0.2) })
	st.Squash = NumberSequence.new(5)
	st.Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.2, 0.2), NSK(1, 1) })
	st.Parent = wd
	H.stars = st
	-- 助推破风锥（F2）：罩在机头外的 ForceField 圆锥，尖朝前；FS.at 按助推衰减淡出
	local sh = B.cone(9 * s, 12 * s, anchor.CFrame, { Name = "BoostShock", Material = Enum.Material.ForceField, Color = BOOST,
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, folder)
	H.shock = sh
	-- 破风锥内壳：Neon 半透明，ForceField 外壳在高透明度下太淡
	H.shockCore = B.cone(6.5 * s, 10 * s, anchor.CFrame, { Name = "BoostShockCore", Material = Enum.Material.Neon, Color = BOOST,
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, folder)
	H.col, H.tier, H.anchor = col, tier, anchor
	return H
end

------------------------------------------------------------------ 轨道线 / 门的狂热态（本地）
local function orbitParts(body)
	local pf = planetsFolder()
	local m = pf and body and pf:FindFirstChild(modelOf(body))
	if not m then return {}, nil end
	local dashes = {}
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and p.Name == "OrbitDash" then table.insert(dashes, p) end
	end
	return dashes, m:FindFirstChild("OrbitGate")
end

local function setOrbitFever(S, body, on)
	if not O.bodies[body] then return end
	local dashes, gate = orbitParts(body)
	S.saved = S.saved or {}
	local c = O.bodies[body].c
	for _, p in ipairs(dashes) do
		if on then
			if not S.saved[p] then S.saved[p] = { p.Color, p.Transparency } end
			-- 按绕行角度给彩虹偏移，客户端 RainbowFX 让颜色沿轨道流动
			local d = p.Position - c
			local a = math.atan2(d.Z, d.X)
			p:SetAttribute("RainbowOffset", (a / (math.pi * 2)) % 1)
			p.Transparency = 0.15
			CS:AddTag(p, "RainbowFX")
		elseif S.saved[p] then
			CS:RemoveTag(p, "RainbowFX")
			p.Color, p.Transparency = S.saved[p][1], S.saved[p][2]
		end
	end
	if gate then
		if on then
			S.gateState = S.gateState or {}
			if S.gateState[gate] == nil then S.gateState[gate] = gate:GetAttribute("State") or "normal" end
			G.setState(gate, "fever")
		elseif S.gateState and S.gateState[gate] then
			G.setState(gate, S.gateState[gate])
		end
	end
end

------------------------------------------------------------------ 航线（M2：按逻辑门序列排）
-- 段内某处的速度向量（studs/s，数值差分）
local function segVel(sg, u)
	local e = 1e-3
	local a, b = math.clamp(u - e, 0, 1), math.clamp(u + e, 0, 1)
	return (sg.pos(b) - sg.pos(a)) / ((b - a) * sg.dur)
end

-- 三次 Hermite 缓动：u(0) = 0、u(1) = 1，两端斜率 m0 / m1（≤ 3 时单调）
local function hermite(x, m0, m1)
	local x2, x3 = x * x, x * x * x
	return (x3 - 2 * x2 + x) * m0 + (-2 * x3 + 3 * x2) + (x3 - x2) * m1
end

-- 一段平滑曲线：p0 / v0（起点位置、速度）→ p3 / v3（终点位置、速度）。贝塞尔控制点沿两端飞行方向、长 bend × 距离，
-- 弯摊在整段上；Hermite 缓动让两端速度对上（中间快、两头慢）
local function curveSeg(kind, body, p0, v0, p3, v3, t0, t1, bend)
	local dur = math.max(t1 - t0, 1e-3)
	local dist = (p3 - p0).Magnitude
	local L = math.max(dist * (bend or 0.4), 4)
	local straight = dist > 1e-3 and (p3 - p0).Unit or Vector3.zAxis
	local d0 = v0.Magnitude > 1e-3 and v0.Unit or straight
	local d3 = v3.Magnitude > 1e-3 and v3.Unit or straight
	local p1, p2 = p0 + d0 * L, p3 - d3 * L
	local m0 = math.clamp(v0.Magnitude * dur / (3 * L), 0.02, 2.5)
	local m1 = math.clamp(v3.Magnitude * dur / (3 * L), 0.02, 2.5)
	return { type = kind, body = body, t0 = t0, dur = dur, dist = dist,
		pos = function(u) return bez3(p0, p1, p2, p3, hermite(u, m0, m1)) end }
end

-- 两段之间的转场（星间 / 到目的地）
local function hopSeg(from, to, t0, t1, body)
	return curveSeg("transfer", body, from.pos(1), segVel(from, 1), to.pos(0), segVel(to, 0), t0, t1)
end

-- 掠过段（F2 v2，12-02 实飞后重做）：在门点沿「上一站 → 下一站」的方向直线穿门，方向投影到门点的切平面
-- （贴着星球外侧擦过、不会扎进星球）；门在 gate 时刻。FS.boost 之后，门后半段按 τ + k·τ² 加速冲出去。
local function flybySeg(b, G, D, radial, t0, dur, gateT, v, gateIndex)
	local sg = { type = "flyby", body = b.key, t0 = t0, dur = dur, gate = gateT, gateIndex = gateIndex,
		G = G, dir = D, radial = radial, v = v, ub = (gateT - t0) / dur }
	sg.pos = function(u)
		local s
		local bu = sg.boostU
		if bu and u > bu then
			local tau = (u - bu) / (1 - bu)
			s = sg.v * dur * ((bu - sg.ub) + (1 - bu) * (tau + sg.k * tau * tau))
		else
			s = sg.v * dur * (u - sg.ub)
		end
		return G + D * s
	end
	return sg
end

local function planRoute(S, plan, t0, padTop, fromPad)
	local flys, laps = {}, {}
	for i, g in ipairs(plan.laps) do
		if g.kind == "flyby" then table.insert(flys, { g = g, index = i }) else table.insert(laps, g) end
	end
	-- 逻辑在掠过门之间给了转场时间：整个掠过窗口都是掠过段；没给（门首尾相连）：窗口拆一部分出来做星间跃迁
	local share = 1
	for i = 2, #flys do
		if flys[i].g.start - flys[i - 1].g.finish < 0.3 then share = FLY_SHARE end
	end
	local dest = laps[1] and O.bodies[laps[1].body]
	local destIn = dest and O.pt(dest, dest.a0)
	-- 门点和门时刻（掠过门 + 目的地入轨点），用来算每道掠过门的穿门方向和速度
	local pts, times = { padTop }, { 0 }
	for _, f in ipairs(flys) do
		local b = O.bodies[f.g.body]
		table.insert(pts, O.pt(b, b.a0))
		table.insert(times, f.g.gate - t0)
	end
	if destIn then
		table.insert(pts, destIn)
		table.insert(times, laps[1].start - t0)
	end
	local anchors = {}
	for i, f in ipairs(flys) do
		local g = f.g
		local b = O.bodies[g.body]
		local G = pts[i + 1]
		local radial = (G - b.c).Unit
		-- 穿门方向 = 来路和去路的平均方向；指向星心的分量只压到「直线最低点仍高出星面 15%」为止，尽量少拐弯
		local raw = (pts[i + 2] or G + O.tan(b, b.a0)) - pts[i]
		raw = raw.Magnitude > 1e-3 and raw.Unit or O.tan(b, b.a0)
		local maxIn = math.sqrt(math.max(0, 1 - math.min(1, b.r * 1.15 / b.orbit) ^ 2))
		local along = raw:Dot(radial)
		local flat = raw - radial * along
		flat = flat.Magnitude > 1e-3 and flat.Unit or O.tan(b, b.a0)
		local inward = math.clamp(along, -maxIn, maxIn)
		local D = (flat * math.sqrt(1 - inward * inward) + radial * inward).Unit
		-- 掠过速度：相邻两段平均速度里较小那个的一半（进出星球时明显慢下来，转场中段再加速）
		local vin = (G - pts[i]).Magnitude / math.max(times[i + 1] - times[i], 0.1)
		local vout = pts[i + 2] and (pts[i + 2] - G).Magnitude / math.max(times[i + 2] - times[i + 1], 0.1) or vin
		local v = math.clamp(0.5 * math.min(vin, vout), 40, 420)
		local w = (g.finish - g.start) * share
		local frac = (g.gate - g.start) / math.max(g.finish - g.start, 1e-3) -- 门在掠过窗口里的位置（Economy.FLYBY_GATE_AT）
		local a0 = g.gate - t0 - w * frac
		table.insert(anchors, flybySeg(b, G, D, radial, a0, w, g.gate - t0, v, f.index))
	end
	for k, g in ipairs(laps) do
		local b = O.bodies[g.body]
		table.insert(anchors, { type = "orbit", body = g.body, lap = k, final = k == #laps, fever = false, t0 = g.start - t0, dur = g.gate - g.start,
			pos = function(u) return O.pt(b, b.a0 + math.pi * 2 * u) end })
	end
	local segs = S.segs
	-- 爬升：接着 LaunchShow 的位置（或台面）爬到第一站，末端速度和第一站对上
	local first = anchors[1]
	local s0 = fromPad and padTop or S.rocket:GetPivot().Position
	table.insert(segs, curveSeg("ascent", nil, s0, V(0, (fromPad and 8 or 60) * S13, 0), first.pos(0), segVel(first, 0), 0, math.max(first.t0, 0.1), 0.45))
	for i, a in ipairs(anchors) do
		local prev = anchors[i - 1]
		if prev and a.t0 - (prev.t0 + prev.dur) > 1e-3 then
			table.insert(segs, hopSeg(prev, a, prev.t0 + prev.dur, a.t0, a.body))
		end
		table.insert(segs, a)
	end
	-- 返航：从最后一圈的速度平滑接到台上空、竖直往下（降落段的速度）；降落（时刻同服务器：landStart、duration）
	local last = anchors[#anchors]
	local lastEnd = last.t0 + last.dur
	-- F10 关卡 2 预告（12-04，和逻辑商定）：plan.teaser = { body, start, finish }，最后一圈结束后插一段，火箭沿最后一圈的
	-- 轨道照原角速度继续绕，镜头和特效交给 Level2Teaser；返航从 teaser.finish 开始（landStart / duration 逻辑已顺延）
	local tz = plan.teaser
	if tz and last.type == "orbit" and tz.finish and tz.finish - t0 > lastEnd + 0.1 then
		local b, lapDur = O.bodies[last.body], math.max(last.dur, 0.1)
		local tsg = { type = "teaser", body = last.body, teaser = tz.body, t0 = lastEnd, dur = tz.finish - t0 - lastEnd }
		tsg.pos = function(u) return O.pt(b, b.a0 + math.pi * 2 * (u * tsg.dur / lapDur)) end
		table.insert(segs, tsg)
		last, lastEnd = tsg, tsg.t0 + tsg.dur
	end
	local hover = padTop + V(0, 45 * S13, 0)
	local landDur = math.max(plan.duration - plan.landStart, 0.1)
	local landV = (hover - padTop).Magnitude / landDur * (S.opts.live and 1 or 2.2)
	table.insert(segs, curveSeg("return", nil, last.pos(1), segVel(last, 1), hover, V(0, -landV, 0), lastEnd, math.max(plan.landStart - t0, lastEnd + 0.1), 0.4))
	local land = { type = "land", t0 = plan.landStart - t0, dur = landDur }
	land.pos = function(u) return hover:Lerp(padTop, S.opts.live and u or 1 - (1 - u) ^ 2.2) end
	table.insert(segs, land)
	S.duration = land.t0 + land.dur
	S.hover = hover
end

------------------------------------------------------------------ 航线
function FS.prepare(rocket, padCF, legs, opts)
	opts = opts or {}
	local S = { rocket = rocket, padCF = padCF, legs = legs, opts = opts, events = {}, ei = 1, segs = {} }
	local speed = opts.speed or 1.2
	local padTop = padCF.Position
	-- 原尺寸：调用方传入（接着 LaunchShow 时火箭已放大，要传它记下的起飞前比例）；从台面起飞时就是当前比例
	S.scale0 = opts.scale0 or (opts.fromPad and rocket:GetScale()) or 1
	S.flightScale = RK.FLIGHT_SCALE
	if opts.plan then
		local plan = opts.plan
		planRoute(S, plan, opts.t0 or 1 / (plan.speed or speed), padTop, opts.fromPad)
		-- 掠过门（M10）：自己的飞行里把途经星的门转到正对穿门方向（只在本地，cleanup 还原）；邻居（worldFever = false）不动
		if opts.worldFever ~= false then
			S.gatePivots = {}
			local pf = planetsFolder()
			for _, sg in ipairs(S.segs) do
				local m = sg.type == "flyby" and pf and pf:FindFirstChild(modelOf(sg.body))
				local gate = m and m:FindFirstChild("OrbitGate")
				if gate and not S.gatePivots[gate] then
					S.gatePivots[gate] = gate:GetPivot()
					G.setKind(gate, "skim") -- M10（12-04）：途经星的门换成掠过门样式并侧倾，cleanup 还原
					gate:PivotTo(CFrame.lookAt(sg.G, sg.G + sg.dir, sg.radial) * CFrame.Angles(0, G.SKIM_TILT, 0))
				end
			end
		end
	else
		local t = 0
		local function add(sg)
			sg.t0 = t
			table.insert(S.segs, sg)
			t += sg.dur
		end
		local b0 = O.bodies[legs[1].body]
		local e0, tan0 = O.pt(b0, b0.a0), O.tan(b0, b0.a0)
		-- 爬升：接着当前位置（LaunchShow 已升空）或从台面起飞
		local s0 = opts.fromPad and padTop or rocket:GetPivot().Position
		local s1 = s0 + V(0, (opts.fromPad and 90 or 45) * S13, 0)
		local s2 = e0 - tan0 * (45 * S13)
		add({ type = "ascent", dur = opts.ascentDuration or (opts.fromPad and 3.6 or 2.6) / speed, pos = function(u) return bez3(s0, s1, s2, e0, 0.35 * u + 0.65 * u * u) end })
		local last, lastTan = e0, tan0
		local lapIndex = 0
		for li, leg in ipairs(legs) do
			local b = O.bodies[leg.body]
			if li > 1 then
				local e, tn = O.pt(b, b.a0), O.tan(b, b.a0)
				local p0, p1, p2 = last, last + lastTan * (80 * S13), e - tn * (200 * S13)
				add({ type = "transfer", body = leg.body, dur = 4.8 / speed, pos = function(u) return bez3(p0, p1, p2, e, u) end })
			end
			for k = 1, leg.orbits do
				lapIndex += 1
				local timing = opts.timeline and opts.timeline.laps[lapIndex]
				local seconds = timing and (timing.gate - timing.start) or b.orbitDur / speed
				add({ type = "orbit", body = leg.body, lap = k, fever = leg.fever and leg.fever[k] or false, dur = seconds,
					pos = function(u) return O.pt(b, b.a0 + math.pi * 2 * u) end })
			end
			last, lastTan = O.pt(b, b.a0), O.tan(b, b.a0)
		end
		local hover = padTop + V(0, 45 * S13, 0)
		local r0, r1, r2 = last, last + lastTan * (70 * S13), hover + V(0, 60 * S13, 0)
		add({ type = "return", dur = ((#legs > 1) and 5.8 or 4.2) / speed, pos = function(u) return bez3(r0, r1, r2, hover, u) end })
		add({ type = "land", dur = 2.6, pos = function(u) return hover:Lerp(padTop, opts.live and u or 1 - (1 - u) ^ 2.2) end })
		S.duration = t
		S.hover = hover
	end

	-- 事件：过门闪光、狂热开始 / 结束、尾焰模式
	local function ev(tt, fn) table.insert(S.events, { tt, fn }) end
	local planned = false -- 排时间轴时的狂热状态（运行时看 S.fever）
	for i, sg in ipairs(S.segs) do
		if sg.type == "orbit" then
			local b = O.bodies[sg.body]
			ev(opts.live and sg.t0 + sg.dur or sg.t0, function()
				local gcf = O.gateCF(b)
				FX.ring(gcf * CFrame.Angles(math.pi / 2, 0, 0), b.gateR * 1.1, b.gateR * 2.2, sg.fever and Color3.new(1, 1, 1) or GOLD, 0.6, { width = 0.8, height = 0.3 })
				FX.sparks(gcf.Position, 24, 1.2, { Color3.new(1, 1, 1), sg.fever and RAINBOW[(i % #RAINBOW) + 1] or GOLD })
				if opts.live then return end
				if sg.fever and not S.fever then
					S:setFever(true, sg.body)
				elseif not sg.fever and S.fever then
					S:setFever(false, sg.body)
				end
			end)
			planned = sg.fever
		elseif sg.type == "flyby" then
			-- 掠过门（F2 / M10）：门比绕圈门小一号的闪光环 + 冰蓝火花；进弧时一声呼啸
			local b = O.bodies[sg.body]
			ev(sg.t0, function() Sound.play("flyby", nil, 0.9 + 0.08 * (i % 4)) end)
			ev(sg.gate, function()
				-- 门已转到正对穿门方向并侧倾 G.SKIM_TILT（M10）：闪光环的轴跟门的轴一致
				local axis = CFrame.fromAxisAngle(sg.radial.Unit, G.SKIM_TILT):VectorToWorldSpace(sg.dir)
				local side = axis:Cross(sg.radial).Unit
				local gcf = CFrame.fromMatrix(sg.G, side, axis)
				Sound.play("skim", nil, 0.95 + 0.05 * (i % 3))
				local c = S.fever and Color3.new(1, 1, 1) or FLYBY
				FX.ring(gcf, b.gateR * 0.9, b.gateR * 1.8, c, 0.45, { width = 0.6, height = 0.25 })
				FX.sparks(sg.G, 18, 1, { Color3.new(1, 1, 1), S.fever and RAINBOW[(i % #RAINBOW) + 1] or FLYBY })
				FX.flash(sg.G, FLYBY, 50, 3, 0.35)
			end)
		elseif sg.type ~= "ascent" and planned then
			local body = S.segs[i - 1].body
			ev(sg.t0, function()
				if S.fever then S:setFever(false, body) end
			end)
			planned = false
		end
		if sg.type == "return" then
			ev(sg.t0, function() S:flame(0.7, false, "flight") end)
		elseif sg.type == "land" then
			ev(sg.t0, function() S:flame(0.6, false, "retro") end)
			ev(sg.t0 + sg.dur - 0.05, function() S:flame(0, false, "flight") end)
		end
	end
	table.sort(S.events, function(a, b) return a[1] < b[1] end)
	S.H = FS.attach(rocket)
	-- 回收支架：从台面起飞时先张开；降落时张开，落地瞬间合拢
	local area = opts.launchArea or (rocket.Parent and rocket.Parent:FindFirstChild("CatchArms") and rocket.Parent)
	S.catch = area and area:FindFirstChild("CatchArms")
	-- 落地后的合拢角：调用方传入（宽火箭不能合到 0，见 AssemblyShow.closeAlpha）；
	-- 从台面起飞时支架还在原来的夹紧姿态，直接读它
	S.catchClosed = opts.catchClosed or (opts.fromPad and S.catch and S.catch:GetAttribute("Pose")) or 0
	if opts.landing and area then
		S.catchShow = CatchShow.prepare(area, rocket, opts.landing, opts.streak, S.scale0) -- 落地后的比例：合拢角按它量
		local land = S.segs[#S.segs]
		table.insert(S.events, { land.t0 + land.dur, function() S.catchShow:touchdown() end })
		table.sort(S.events, function(a, b) return a[1] < b[1] end)
	end
	S.fever = false
	S.lastQ = rocket:GetPivot() - rocket:GetPivot().Position
	return setmetatable(S, { __index = FS })
end

function FS.flame(S, power, rainbow, mode)
	RK.setFlame(S.rocket, { power = power, rainbow = rainbow, mode = mode })
	S.flameState = { power, rainbow, mode }
	local H = S.H
	if H then
		H.glow.Transparency = (power > 0.01) and 0.72 or 1
		H.light.Enabled = power > 0.01
		H.flameTrail.Enabled = power > 0.01 and not rainbow
		H.contrail.Enabled = power > 0.01
		H.rainbowTrail.Enabled = power > 0.01 and rainbow
	end
end

function FS.setFever(S, on, body)
	S.fever = on
	local H = S.H
	local pos = S.rocket:GetPivot().Position
	if on then
		for i = 1, 3 do
			FX.ring(CFrame.new(pos) * CFrame.Angles(math.pi / 2 * (i - 1) / 2, 0, 0), 2, 9 + i * 4, RAINBOW[i * 2], 0.7 + i * 0.2, { width = 0.8 })
		end
		for i, c in ipairs(RAINBOW) do FX.sparks(pos, 26, 2.2, { Color3.new(1, 1, 1), c }) end
		FX.flash(pos, B.hex("FF9AF5"), 40, 6, 0.8)
		if H then H.aura.Rate = 70 end
	else
		if H then H.aura.Rate = 0 end
	end
	S:flame(1, on, "flight")
	-- 轨道线和门变彩虹只跟自己的狂热走；邻居的狂热只显示在他的火箭上（opts.worldFever = false）
	if S.opts.worldFever ~= false then setOrbitFever(S, body, on) end
	if H then
		H.glow.Color = on and Color3.new(1, 1, 1) or H.col.outer
		H.light.Color = on and B.hex("FF9AF5") or H.col.outer
		if on then CS:AddTag(H.glow, "RainbowFX") else CS:RemoveTag(H.glow, "RainbowFX") H.glow.Color = H.col.outer end
	end
end

-- F2 助推（纯表现，用户 12-02 选 A）：掠过门 PERFECT 时由逻辑调 show:boost(i)（i = 这道门在 plan.laps 里的序号）。
-- 不改任何门的时刻：门后半段按 τ + k·τ² 加速冲出、下一段转场重排（起步更快、到下一站前减速）；
-- 同时尾焰爆亮、机头破风锥、两道冲击环、白闪、速度线加密，镜头由 FlightCamera 读 show.boostKick 推一下视野
local BOOST_K = 0.8 -- 门后半段末速度 = 掠过速度 × (1 + 2k)
local BOOST_TIME = 0.9 -- 特效衰减时长（s）
-- 助推特效：双环 + 闪光 + 音效 + 破风锥（FS.at 按 S.boostT 衰减，镜头读 show.boostKick）
local function boostFX(S, t)
	S.boostT = t
	local H = S.H
	local p = S.position or S.rocket:GetPivot().Position
	local d = (S.velocity and S.velocity.Magnitude > 1e-3) and S.velocity.Unit or Vector3.yAxis
	local side = d:Cross(math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis).Unit
	local sc = S.rocket:GetScale()
	local c1, c2 = Color3.new(1, 1, 1), S.fever and B.hex("FF9AF5") or BOOST
	FX.ring(CFrame.fromMatrix(p, side, d), 2 * sc, 16 * sc, c1, 0.5, { width = 0.7 * sc, height = 0.2 })
	FX.ring(CFrame.fromMatrix(p - d * 6 * sc, side, d), 3 * sc, 26 * sc, c2, 0.75, { width = 1 * sc, height = 0.2 })
	FX.flash(p, c2, 60, 5, 0.4)
	Sound.play("super", nil, 1.25)
	if H then H.shock.Transparency = 0.2 end
end

function FS.boost(S, i)
	local t = S.lastT or 0
	local idx, sg
	for k, s in ipairs(S.segs) do
		if s.type == "flyby" and ((i and s.gateIndex == i) or (not i and s == S.segment)) then idx, sg = k, s break end
	end
	-- 只对掠过门生效，每个门只触发一次（重复调用 / 非掠过门直接忽略）
	if not sg or sg.boosted then return end
	sg.boosted = true
	if t < sg.t0 + sg.dur - 0.05 then
		sg.boostU = math.clamp((t - sg.t0) / sg.dur, 0, 0.9)
		sg.k = BOOST_K
		local nxt, after = S.segs[idx + 1], S.segs[idx + 2]
		if nxt and nxt.type == "transfer" and after then
			S.segs[idx + 1] = hopSeg(sg, after, nxt.t0, nxt.t0 + nxt.dur, nxt.body)
		end
	end
	boostFX(S, t)
end

-- 入轨门 PERFECT（12-02 逻辑新增入轨门）：只播助推特效，不改航线（入轨后各圈时刻固定）；每次飞行一次
function FS.boostEntry(S)
	if S.entryBoosted then return end
	S.entryBoosted = true
	boostFX(S, S.lastT or 0)
end

-- 12-08 狂热 PERFECT 加强（用户经总控确认）：卡帧 → 慢动作 → 冲刺追平，纯画面。
-- runTo 收到的 t 不变，显示时间 = t − lag：先停住 hold 秒（lag 每秒涨 1，画面不动），再 HIT_SLOW 秒按 HIT_RATE 倍速慢放，
-- 然后 HIT_DASH 秒冲刺把 lag 追回 0（这段就是「火箭前冲」：尾焰爆、破风锥、双环、残影）。lag 增长率不超过 1，显示时间不倒退；
-- 约 0.7 s 内归零，判定、门时刻、飞行总时长都不变。连击越高停得越久（每多 1 连击 +0.015 s，上限 0.16 s）。
FS.HIT_SLOW, FS.HIT_RATE, FS.HIT_DASH = 0.3, 0.3, 0.3
FS.GHOSTS, FS.GHOST_GAP, FS.GHOST_LIFE, FS.GHOST_PARTS = 4, 0.07, 0.35, 60
function FS.feverHit(S, chain, opts)
	local hold = math.min(0.08 + 0.015 * math.max(0, (chain or 3) - 3), 0.16)
	if opts and opts.reduced then hold = 0 end
	S.hit = { t0 = os.clock(), hold = hold, slow = (opts and opts.reduced) and 0 or FS.HIT_SLOW, dashed = false, n = 0,
		ghosts = if opts and opts.lite then 2 else FS.GHOSTS }
	S.hit.L = hold + S.hit.slow * (1 - FS.HIT_RATE)
end
local function hitLag(h)
	local tau = os.clock() - h.t0
	if tau < h.hold then return tau end
	tau -= h.hold
	if tau < h.slow then return h.hold + tau * (1 - FS.HIT_RATE) end
	tau -= h.slow
	if not h.dashed then h.dashed, h.dashNow = true, true end
	if tau < FS.HIT_DASH then return h.L * (1 - smooth(tau / FS.HIT_DASH)) end
	h.done = true
	return 0
end
-- 残影：火箭可见零件的霓虹单色副本（最多 GHOST_PARTS 个最大的件；每次飞行只拆一次模板）
local function ghostTemplate(S)
	local sc = S.rocket:GetScale()
	if S.ghostTpl and S.ghostScale == sc then return S.ghostTpl end -- 火箭缩放变了就重拆
	S.ghostScale = sc
	local pivot = S.rocket:GetPivot()
	local list = {}
	for _, p in ipairs(S.rocket:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.6 then table.insert(list, p) end
	end
	table.sort(list, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
	local tpl = {}
	-- 每个零件单独保护：客户端运行时有的属性写不了、有的件克隆不了（12-08 Play 里残影一个都没出），跳过这件，记下第一个原因
	for i = 1, math.min(#list, FS.GHOST_PARTS) do
		local src = list[i]
		local ok, err = pcall(function()
			local arch = src.Archivable
			src.Archivable = true -- Archivable = false 的件 Clone 会返回 nil
			local c = src:Clone()
			src.Archivable = arch
			if not c then error("Clone nil: " .. src:GetFullName()) end
			c.Archivable = true
			for _, ch in ipairs(c:GetChildren()) do
				if ch:IsA("SpecialMesh") then pcall(function() ch.TextureId = "" end) else ch:Destroy() end
			end
			if c:IsA("MeshPart") then pcall(function() c.TextureID = "" end) end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Material = Enum.Material.Neon
			c.Reflectance = 0
			table.insert(tpl, { part = c, off = pivot:ToObjectSpace(src.CFrame) })
		end)
		if not ok and not S.ghostErr then
			S.ghostErr = tostring(err)
			warn("FlightShow ghost: " .. S.ghostErr)
		end
	end
	S.ghostTpl = tpl
	return tpl
end
local function spawnGhost(S, h)
	h.n += 1
	local folder = workspace:FindFirstChild("_FeverGhosts")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "_FeverGhosts"
		folder.Archivable = false
		folder.Parent = workspace
	end
	local pivot = S.rocket:GetPivot()
	local col = Color3.fromHSV(((h.chainHue or 0) + h.n * 0.16) % 1, 0.55, 1)
	local parts = {}
	for _, g in ipairs(ghostTemplate(S)) do
		local c = g.part:Clone()
		if c then
			c.CFrame = pivot * g.off
			c.Color = col
			c.Transparency = 0.45
			c.Parent = folder
			table.insert(parts, c)
		end
	end
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local u = (os.clock() - t0) / FS.GHOST_LIFE
			if u >= 1 then break end
			for _, c in ipairs(parts) do c.Transparency = 0.45 + 0.55 * u end
			task.wait()
		end
		for _, c in ipairs(parts) do c:Destroy() end
	end)
end

-- A 弹弓 WARP（12-14）：时长和包络
local SLING_FLASH, SLING_CRUISE, SLING_MINI = 0.15, 0.43, 0.3
function FS.slingTime(info)
	if type(info) ~= "table" or info.grade ~= "PERFECT" then return 0, false end
	if info.belt or (info.delta or 0) <= 0 or not info.newLen then return SLING_MINI, true end
	return math.clamp(info.newLen * 0.65, 0.45, 1.2), false
end
local function slingEnv(S)
	local T = S.slingDur
	if not T then return 0 end
	local e = os.clock() - S.slingClock
	if e >= T then
		S.slingDur = nil
		return 0
	end
	if S.slingMini then return math.sin(math.pi * e / T) end
	if e < SLING_FLASH then return e / SLING_FLASH end
	local cruise = (T - SLING_FLASH) * SLING_CRUISE
	if e < SLING_FLASH + cruise then return 1 end
	return 1 - smooth((e - SLING_FLASH - cruise) / (T - SLING_FLASH - cruise))
end
-- 全屏白闪：本地玩家 PlayerGui 里一块常驻 Frame（邻居的 FlightShow 不调 sling，不会建）
local function slingFlash(alpha, dur)
	local lp = game:GetService("Players").LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = pg:FindFirstChild("_SlingFlash")
	if not g then
		g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder = "_SlingFlash", true, false, 50
		local f = Instance.new("Frame")
		f.Name, f.Size, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = "F", UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 1, 0
		f.Active = false
		f.Parent = g
		g.Parent = pg
	end
	local f = g.F
	f.BackgroundTransparency = 1 - alpha
	game:GetService("TweenService"):Create(f, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end
function FS.sling(S, info)
	if type(info) ~= "table" then return end
	local p = S.position or S.rocket:GetPivot().Position
	local d = (S.velocity and S.velocity.Magnitude > 1e-3) and S.velocity.Unit or Vector3.yAxis
	local side = d:Cross(math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis).Unit
	local sc = S.rocket:GetScale()
	if info.grade == "PERFECT" then
		local T, mini = FS.slingTime(info)
		S.slingDur, S.slingMini, S.slingClock = T, mini, os.clock()
		-- 甩出：白闪 + 金色冲击环（FS.boost 另有青色双环和音效，这里不重复）
		slingFlash(mini and 0.25 or 0.4, mini and 0.1 or SLING_FLASH)
		FX.ring(CFrame.fromMatrix(p, side, d), 2 * sc, (mini and 14 or 22) * sc, GOLD, mini and 0.3 or 0.45, { width = 0.8 * sc, height = 0.2 })
	elseif info.grade == "GREAT" then
		FX.ring(CFrame.fromMatrix(p, side, d), 2 * sc, 12 * sc, BOOST, 0.35, { width = 0.6 * sc, height = 0.2 })
	end
end

local function segAt(S, t)
	for i = #S.segs, 1, -1 do
		if t >= S.segs[i].t0 then return S.segs[i], i end
	end
	return S.segs[1], 1
end

local function posAt(S, t)
	local sg = segAt(S, math.clamp(t, 0, S.duration))
	return sg.pos(clamp01((t - sg.t0) / sg.dur)), sg
end

function FS.at(S, t)
	local p, sg = posAt(S, t)
	local u = clamp01((t - sg.t0) / sg.dur)
	-- 朝向：机头沿速度方向；返航后半段慢慢转回竖直，降落保持竖直
	local a, b = posAt(S, math.max(0, t - 0.03)), posAt(S, t + 0.03)
	local dir = b - a
	S.velocity = dir / 0.06
	local target = CFrame.identity
	if dir.Magnitude > 1e-3 and sg.type ~= "land" then
		local d = dir.Unit
		local axis = Vector3.yAxis:Cross(d)
		if axis.Magnitude > 1e-4 then
			target = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(Vector3.yAxis:Dot(d), -1, 1)))
		elseif d.Y < 0 then
			target = CFrame.Angles(math.pi, 0, 0)
		end
		if sg.type == "return" then target = target:Lerp(CFrame.identity, smooth((u - 0.4) / 0.6)) end
		if sg.type == "ascent" and u < 0.03 then target = CFrame.identity end
	end
	local base = S.padCF - S.padCF.Position
	-- 朝向平滑按时间算（原来每帧 0.35，帧率低时转得慢）：60 FPS 下等同 0.35 / 帧
	local dt = S.lastT and math.clamp(t - S.lastT, 0, 0.25) or 0
	S.lastT = t
	local turn = (dt > 0) and (1 - 0.65 ^ (dt * 60)) or 0.35
	-- 转向限速（F2 v2）：最快 TURN_MAX 度 / 秒，曲线拐点处不会一帧甩过去
	local goal = target * base
	local _, gap = (S.lastQ:Inverse() * goal):ToAxisAngle()
	if dt > 0 and gap > 1e-4 then turn = math.min(turn, math.rad(TURN_MAX) * dt / gap) end
	local q = S.lastQ:Lerp(goal, turn)
	S.lastQ = q
	-- 尺寸：降落时缩回原尺寸
	local k = S.flightScale
	if sg.type == "ascent" and S.opts.fromPad then -- 从台面起飞：离台后再慢慢放大（同 LaunchShow）
		k = S.scale0 + (S.flightScale - S.scale0) * smooth((u - 0.3) / 0.7)
	end
	if sg.type == "land" then k = S.flightScale + (S.scale0 - S.flightScale) * smooth(u / 0.7) end
	if math.abs(S.rocket:GetScale() - k) > 0.02 or (sg.type == "land" and u >= 1 and S.rocket:GetScale() ~= k) then
		S.rocket:ScaleTo(k)
		if S.flameState then S:flame(table.unpack(S.flameState)) end
	end
	-- Follow the centre of the fuselage through the gate, then return to the foot pivot for landing.
	local centreWeight = 1
	if sg.type == "ascent" then centreWeight = smooth(u / .3)
	elseif sg.type == "return" then centreWeight = 1 - smooth((u-.2)/.5)
	elseif sg.type == "land" then centreWeight = 0 end
	local centreOffset = .5 * (S.rocket:GetAttribute("Height") or 0) * S.rocket:GetScale() * centreWeight
	S.rocket:PivotTo(q + p - q.UpVector * centreOffset)
	-- A8：从转场 / 上升进入一颗星的掠过 / 绕行段 → 减速冲击（只在自己的飞行里出冲击波，镜头读 show.arriveKick）
	local prev = S.segment
	if prev and prev ~= sg and (prev.type == "transfer" or prev.type == "ascent") and (sg.type == "flyby" or sg.type == "orbit") then
		S.arriveT = t
		if S.opts.worldFever ~= false and dir.Magnitude > 1e-3 then
			local d = dir.Unit
			local side = d:Cross(math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis).Unit
			local sc = S.rocket:GetScale()
			FX.ring(CFrame.fromMatrix(p + d * 10 * sc, side, d), 4 * sc, 42 * sc, B.hex("D8ECFF"), 0.75, { width = 1.4 * sc, height = 0.2, t0 = 0.35, grow = 0.5 })
		end
	end
	S.arriveKick = S.arriveT and clamp01(1 - (t - S.arriveT) / ARRIVE_TIME) or 0
	S.position, S.segment, S.progress = p, sg, u
	-- F10 关卡 2 预告：只在自己的飞行里播（邻居 worldFever = false 不播）
	if sg.type == "teaser" and S.opts.worldFever ~= false then
		if not S.teaser then S.teaser = Teaser.new(S, sg) end
		if not S.teaser.closed then S.teaser:at(t - sg.t0) end
	elseif S.teaser and not S.teaser.closed then
		S.teaser:close()
	end
	if S.catchShow and sg.type == "land" then
		S.catchShow:land(u, sg.dur)
	elseif S.catch and not S.catchShow then
		local pose
		if sg.type == "ascent" and S.opts.fromPad then pose = smooth(u / 0.06) end
		if sg.type == "land" then
			pose = 1 - smooth((u - 0.86) / 0.14) * (1 - S.catchClosed)
			if u >= 0.8 and not S.wingsFolded and RK.hasWings(S.rocket) then -- 12-04：先折太阳翼再合（演示路径）
				S.wingsFolded = true
				RK.setWings(S.rocket, true, 0.2)
			end
		end
		if pose then CA.setPose(S.catch, pose) end
	end
	-- 喷口光球跟着喷口
	local H = S.H
	if H then
		local sc = S.rocket:GetScale()
		H.glow.Size = V(2.6, 2.6, 2.6) * sc * (S.fever and 1.4 or 1)
		H.glow.CFrame = H.anchor.CFrame * CFrame.new(0, -0.8 * sc, 0)
		-- 跃迁光线：只在转场里、速度够快时出，薄板摆在火箭前方、法线朝飞行方向
		local v = dir.Magnitude / 0.06
		local w = (sg.type == "transfer" or sg.type == "return") and clamp01((v - WARP_SPEED) / (WARP_FULL - WARP_SPEED)) or 0
		S.warp = w
		-- 助推衰减：速度线加密、尾焰爆亮、破风锥罩在机头外（尖在机头前一点）
		local kick = S.boostT and clamp01(1 - (t - S.boostT) / BOOST_TIME) or 0
		S.boostKick = kick
		-- A 弹弓 WARP：星线和星点拉满（迷你 WARP 不出星线），尾焰按包络拉长
		local sk = slingEnv(S)
		S.slingKick = S.slingMini and 0 or sk
		w = math.max(w, kick, S.slingKick)
		H.warp.Rate = 260 * w * (1 + 0.6 * S.slingKick)
		local ws = (sg.type == "transfer" or sg.type == "return") and clamp01((v - WARP_STAR) / (WARP_FULL - WARP_STAR)) or 0
		H.stars.Rate = 140 * math.max(ws, kick, S.slingKick)
		kick = math.max(kick, sk * (S.slingMini and 0.8 or 1))
		if kick > 0 or H.shock.Transparency < 1 then
			local d = (dir.Magnitude > 1e-3) and dir.Unit or q.UpVector
			local side = d:Cross(math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis).Unit
			local nose = p + d * (0.5 * (S.rocket:GetAttribute("Height") or 12) * sc)
			H.shock.Size = V(9, 12, 9) * sc * (1 + 0.25 * (1 - kick))
			H.shock.CFrame = CFrame.fromMatrix(nose + d * (H.shock.Size.Y * 0.2), side, d) -- 锥尖伸到机头前方，底边略罩住机头
			H.shock.Transparency = kick > 0 and 1 - 0.8 * kick or 1
			H.shockCore.Size = H.shock.Size * V(0.72, 0.8, 0.72)
			H.shockCore.CFrame = H.shock.CFrame * CFrame.new(0, -H.shock.Size.Y * 0.08, 0)
			H.shockCore.Transparency = kick > 0 and 1 - 0.45 * kick * kick or 1
		end
		if S.flameState and sg.type ~= "land" and sg.type ~= "return" then
			local want = 1 + 0.9 * kick
			if math.abs(want - S.flameState[1]) > 0.12 or (kick == 0 and S.flameState[1] ~= 1 and (S.boostT or S.slingClock)) then
				S:flame(kick == 0 and 1 or want, S.flameState[2], S.flameState[3])
			end
		end
		if (w > 0 or H.stars.Rate > 0) and dir.Magnitude > 1e-3 then
			local d = dir.Unit
			local side = d:Cross(math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis).Unit
			H.warpDisc.CFrame = CFrame.fromMatrix(p + d * (34 * sc), side, d)
		end
	end
end

function FS.runTo(S, t)
	if not S.started then
		S.started = true
		S:flame(1, false, "flight")
	end
	local h = S.hit
	if h then
		-- 狂热 PERFECT 卡帧 / 慢动作 / 冲刺（FS.feverHit）：只改显示时间
		t = math.max(0, t - hitLag(h))
		if h.dashNow then
			h.dashNow = false
			boostFX(S, t)
			Sound.play("whoosh", nil, 1)
		end
		if h.done then S.hit = nil end
	end
	while S.events[S.ei] and S.events[S.ei][1] <= t do
		S.events[S.ei][2]()
		S.ei += 1
	end
	S:at(t)
	if h and h.dashed and h.n < h.ghosts and os.clock() >= (h.nextGhost or 0) then
		h.nextGhost = os.clock() + FS.GHOST_GAP
		local ok, err = pcall(spawnGhost, S, h) -- 残影出错不能拖垮飞行画面
		if not ok and not S.ghostErr then
			S.ghostErr = tostring(err)
			warn("FlightShow ghost: " .. S.ghostErr)
		end
	end
end

function FS.play(S)
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		S:runTo(math.min(t, S.duration))
		if t >= S.duration then break end
		task.wait()
	end
end

function FS.cleanup(S)
	S.hit, S.ghostTpl = nil, nil
	if S.teaser then Teaser.cleanup(S.teaser) end
	if S.fever and S.opts.worldFever ~= false then
		for _, sg in ipairs(S.segs) do
			if sg.body then setOrbitFever(S, sg.body, false) end
		end
	end
	if S.gatePivots then
		for gate, cf in pairs(S.gatePivots) do
			if gate.Parent then
				G.setKind(gate, nil)
				gate:PivotTo(cf)
			end
		end
		S.gatePivots = nil
	end
	if S.H then S.H.folder:Destroy() end
	for _, x in ipairs(S.rocket:GetDescendants()) do
		if x:IsA("Trail") and x:GetAttribute("FlightFX") then x:Destroy() end
		if x:IsA("Attachment") and (x.Name == "FlightAtt" or x.Name == "FeverAura") then x:Destroy() end
	end
	S.rocket:ScaleTo(S.scale0)
	S.rocket:PivotTo(S.padCF)
	RK.setFlame(S.rocket, { power = 0 })
end

return FS

