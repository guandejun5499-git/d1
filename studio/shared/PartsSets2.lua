--[[
	PartsSets2 · 星球套装第二期（ReplicatedStorage.OrbitShared.PartsSets2）—— 原画 A-G4 定稿（12-09 用户选件，12-10 海王星燃料舱改设计）
	  土星 · 星环（传说）：六角极涡鼻锥、层叠环塔舱、冰环护卫喷口、星环翼
	  天王星 · 冰晶（神话）：冰晶簇鼻锥、冰封舱、霜雾喷口、雪花尾翼
	  海王星 · 深渊（神话）：三叉戟鼻锥、怒海风暴舱、水母喷口、蝠鲼鳍
	由 PartsSets 在入口前调用：require(PartsSets2)(PS, H, BUILD)，H = PartsSets 的工具函数表；
	这里往 PS.SETS / NAMES / TIER / TEX / C / FIN 里追加第二期内容，把三套的 nose / tank / engine / fins 填进 BUILD。
	尺寸照原画坐标 1:1（单位 = 格）：鼻锥 / 发动机 0–3.4、燃料舱 0–8，接口环 4.4，部件宽 ≤ 6，尾翼展幅 ≤ 9.5；
	高度随档位按比例缩（k = H / 原画高度），横向不缩。
	CSG 模板（studio/world/21_set_templates.lua 生成，ReplicatedStorage.RocketAssets）：
	  SetHex40（六棱台，上下比 0.405）、SetHex100（六棱柱）、SetCrystal（六棱冰晶：柱身 0.72 + 尖头 0.28）、
	  SetFrustum85（桶形舱的半截）、SetRing90 / SetRing96 / SetRing70（圆环：内外径比 0.9 / 0.96 / 0.7）、SetFin_neptune（蝠鲼翼）。
	  六棱模板底面边心距 2（Y 向 = 两条平行边之间，Z 向 = 两个角之间）；圆环模板外径 4；都沿用圆柱的轴向（本地 X 竖直）。
	  模板缺失时退回普通方块 / 圆柱（只为不报错）。
	星环：一圈 = 4 层同心圆环（SetRing90 按 R、0.9R、0.81R、0.73R 缩放，颜色照原画 sat_layers），侧看也有厚度；
	  上下两面贴 tx_sat_rings 细纹（一片贴图盖满一块环）。
	注意：半透明的舱壳 / 水母伞不用 Glass（Glass 后面的透明件、Beam 不渲染），用半透明 SmoothPlastic；
	  冰晶、冰块用 Glass（里面是不透明的 Neon 芯，看得见）。
	客户端动画只用现有的 SpinFX / PulseFX：原画里「浪面 UV 滚动、伞一张一缩、触须摆动、翼尖起伏」暂时没有，
	  分别用浪线贴图 + 白色浪线环、伞内发光呼吸、S 形静态触须代替。
]]

local RS = game:GetService("ReplicatedStorage")
local V = Vector3.new
local hex = Color3.fromHex
local M = Enum.Material

return function(PS, H, BUILD)
	local pulse, spin, glowPart, host, att = H.pulse, H.spin, H.glowPart, H.host, H.att
	local beam, vein, texture, emitter, light = H.beam, H.vein, H.texture, H.emitter, H.light
	local seq, nseq, ellipsoid, frustum, finPlate = H.seq, H.nseq, H.ellipsoid, H.frustum, H.finPlate
	local SIDES, FSIDES = H.SIDES, H.FSIDES
	local NID = Enum.NormalId

	for _, s in ipairs({ "saturn", "uranus", "neptune" }) do table.insert(PS.SETS, s) end
	PS.NAMES.saturn = { set = "Saturn · Star Rings", nose = "Hex Vortex Nose", tank = "Ring Tower Tank", engine = "Ice Halo Engine", fins = "Star Ring Fins" }
	PS.NAMES.uranus = { set = "Uranus · Ice Crystal", nose = "Crystal Cluster Nose", tank = "Frozen Tank", engine = "Frost Mist Engine", fins = "Snowflake Fins" }
	PS.NAMES.neptune = { set = "Neptune · Abyss", nose = "Trident Nose", tank = "Raging Sea Tank", engine = "Jellyfish Engine", fins = "Manta Fins" }
	PS.TIER.saturn, PS.TIER.uranus, PS.TIER.neptune = 5, 6, 6 -- 传说 / 神话 / 神话
	PS.RATIO["85"] = 0.85

	-- 贴图（art/textures/rocket_sets，tools/art/rocket_sets_g4_textures.py 生成；上传后把 ID 填进来，空着就不贴）
	local TEX = PS.TEX
	TEX.satBands = "rbxassetid://107020867511906" -- tx_sat_bands_v（转 90°：截顶锥侧面 U 轴朝上）
	TEX.satRings = "rbxassetid://130487844023427" -- tx_sat_rings
	TEX.iceCrack = "rbxassetid://72875267153877" -- tx_ice_crack
	TEX.wave = "rbxassetid://71124149242602" -- tx_wave（圆顶）
	TEX.waveV = "rbxassetid://138328919132142" -- tx_wave_v（圆柱侧面）
	TEX.jelly = "rbxassetid://137687820537034" -- tx_jelly
	TEX.abyssSkin = "rbxassetid://98106239610750" -- tx_abyss_skin

	local C = PS.C
	-- 土星 · 星环
	C.satC, C.satT, C.satB, C.satN, C.satE = hex("F2DDA4"), hex("D8B27A"), hex("A87A44"), hex("FFD66B"), hex("6E4A1E")
	C.satGold, C.satStorm, C.satBody = hex("E2B45E"), hex("4FB8D0"), hex("E9CF98")
	C.satLayers = { hex("E9D7AE"), hex("C9A66E"), hex("F7ECCF"), hex("A9874F") }
	-- 天王星 · 冰晶
	C.ice, C.iceM, C.iceD, C.iceN, C.iceE, C.snow = hex("BFF4FF"), hex("6FDCEB"), hex("2F8FB0"), hex("7FF7FF"), hex("0E4A63"), hex("F2FDFF")
	C.snowS = hex("D6ECF5") -- 雪堆 / 雪顶：纯白 Snow 在 Play 里打光会过曝，压一档
	-- 海王星 · 深渊
	C.abyD, C.abyM, C.abyL, C.bio, C.bio2, C.abyE = hex("0A1640"), hex("1B3A9A"), hex("3F7BFF"), hex("3BF0FF"), hex("C04BFF"), hex("050B26")
	local WHITE = Color3.new(1, 1, 1)

	-- 蝠鲼翼轮廓（翼面平面内：x 离轴、y 相对燃料舱底面）：照原画 nep_fins_b，翼尖微卷
	PS.FIN.neptune = {
		outer = { { 2.0, 3.0 }, { 3.2, 2.75 }, { 4.3, 1.65 }, { 4.6, 0.95 }, { 4.75, 0.55 } },
		inner = { { 2.0, 0.4 }, { 2.6, 0.32 }, { 3.4, 0.55 }, { 4.05, 0.8 }, { 4.4, 0.42 } },
		thick = 0.3,
		taper = { 0.36, 0.05 }, -- 渐薄翼：翼弦中线厚度 根部 → 翼尖，前后缘收成薄边（菱形截面）
	}
	-- 渐薄翼的上表面三角形（z = 半厚）+ 根部 / 翼尖封口；下表面 = z 取反。模板脚本 21 和光斑贴面共用
	PS.finSurf = function(F)
		local n = #F.outer
		local function sec(j)
			local u = (j - 1) / (n - 1)
			local t = F.taper[1] + (F.taper[2] - F.taper[1]) * u
			local o, i = V(F.outer[j][1], F.outer[j][2], 0), V(F.inner[j][1], F.inner[j][2], 0)
			return o, (o + i) / 2 + V(0, 0, t / 2), i
		end
		local tris = {}
		for j = 1, n - 1 do
			local o0, m0, i0 = sec(j)
			local o1, m1, i1 = sec(j + 1)
			table.insert(tris, { o0, o1, m1 })
			table.insert(tris, { o0, m1, m0 })
			table.insert(tris, { m0, m1, i1 })
			table.insert(tris, { m0, i1, i0 })
		end
		local oa, ma, ia = sec(1)
		local ob, mb, ib = sec(n)
		return tris, { { oa, ma, ia }, { ob, mb, ib } }
	end
	-- 翼面 (x, y) 处的半厚
	PS.finHalf = function(F, x, y)
		for _, t in ipairs((PS.finSurf(F))) do
			local a, b, c = t[1], t[2], t[3]
			local d = (b.Y - c.Y) * (a.X - c.X) + (c.X - b.X) * (a.Y - c.Y)
			if math.abs(d) > 1e-6 then
				local l1 = ((b.Y - c.Y) * (x - c.X) + (c.X - b.X) * (y - c.Y)) / d
				local l2 = ((c.Y - a.Y) * (x - c.X) + (a.X - c.X) * (y - c.Y)) / d
				local l3 = 1 - l1 - l2
				if l1 >= -1e-3 and l2 >= -1e-3 and l3 >= -1e-3 then return l1 * a.Z + l2 * b.Z + l3 * c.Z end
			end
		end
		return 0.02
	end

	------------------------------------------------------------------ 共用
	local function tpl(name) return RS:WaitForChild("RocketAssets"):FindFirstChild(name) end
	-- 模板件：cf = 底面中心（模板轴沿 cf 的 Y），h = 高，s = 横向缩放（模板底面边心距 / 半径 2 → 实际），fallback 无模板时
	local function tplPart(B, name, h, s, cf, props, parent, fallback)
		local t = tpl(name)
		if not t then return fallback and fallback() or nil end
		local p = t:Clone()
		p.Size = V(h, t.Size.Y * s, t.Size.Z * s)
		p.CFrame = cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		pcall(function() p.UsePartColor = true end)
		p.Anchored = true
		for k, v in pairs(props) do p[k] = v end
		p.Parent = parent
		return p
	end
	-- 圆环（中心 cf，外半径 R，厚 th）；key = "90" / "96" / "70"
	local function ring(B, key, R, th, cf, props, parent)
		return tplPart(B, "SetRing" .. key, th, R / 2, cf * CFrame.new(0, -th / 2, 0), props, parent, function()
			local ratio = tonumber(key) / 100
			local rr = R * (1 + ratio) / 2
			local n = math.max(12, math.floor(rr * 7))
			B.segRing(cf, rr, n, 2 * math.pi * rr / n * 1.08, R * (1 - ratio), th, props, parent)
			return nil
		end)
	end
	local function ifaceRing(B, y, cf, m, col, glow)
		B.cylAt(4.4, y, 0.35, cf, { Name = "InterfaceRing", Color = col, Material = M.Metal }, m)
		glowPart(B, B.cylAt(4.46, y + 0.145, 0.06, cf, { Name = "RingGlow", Color = glow }, m))
	end
	-- 一串发光细条（pts 为世界坐标）
	local function strip(B, pts, w, d, props, parent)
		for j = 1, #pts - 1 do
			local p = B.beamBetween(pts[j], pts[j + 1], d, w, props, parent)
			if props.Material == M.Neon then glowPart(B, p) else B.deco(p) end
		end
	end
	-- 等腰三角片（两块楔块）：底边中点 (x, y0)，尖 (x, y1)，半宽 hw，厚 dep（沿 cf 的 Z）
	-- 楔块的高边在本地 +Z、斜面往 −Z 降到 0：让本地 −Z 朝外（sg 方向），高边就贴在中线上
	local function tri(B, cf, x, y0, y1, hw, dep, props, parent)
		local h = y1 - y0
		local up = cf.UpVector
		for _, sg in ipairs({ -1, 1 }) do
			local c = cf * V(x + sg * hw / 2, y0 + h / 2, 0)
			local out = cf.RightVector * sg
			B.wedge(V(dep, h, hw), CFrame.fromMatrix(c, out:Cross(up), up), props, parent)
		end
	end
	-- 星环：4 层同心圆环 + 细纹贴图 + 冰屑白点（白点让转动看得出来）
	local function satRing(B, R, th, cf, parent, dots, seed)
		local r = R
		for i, col in ipairs(C.satLayers) do
			local p = ring(B, "90", r, th * (i == 1 and 1 or 0.96), cf, { Name = "RingLayer", Color = col }, parent)
			if p then texture(p, TEX.satRings, { NID.Right, NID.Left }, 2 * r, 0.15) end
			r *= 0.9
		end
		local rng = Random.new(seed or 1)
		for _ = 1, dots or 0 do
			local a = rng:NextNumber(0, math.pi * 2)
			local rr = R * rng:NextNumber(0.72, 0.97)
			B.ball(rng:NextNumber(0.12, 0.22), cf * CFrame.new(math.sin(a) * rr, th / 2, math.cos(a) * rr), { Name = "IceDot", Color = WHITE, Material = M.Ice }, parent)
		end
	end
	local function boxHost(B, name, size, cf, parent)
		return B.deco(B.box(size, cf, { Name = name, Transparency = 1, CastShadow = false }, parent))
	end
	local function plume(B, hostPart, p0, p1, w0, w1, colors, name)
		vein(B, hostPart, p0, p1, { name = name, w0 = w0, w1 = w1, color = colors, t = nseq(0, 0.15, 0.6, 0.5, 1, 1), seg = 10 })
		vein(B, hostPart, p0, p0 + (p1 - p0) * 0.7, { name = name .. "Core", w0 = w0 * 0.42, w1 = w1 * 0.3, color = WHITE, t = nseq(0, 0, 1, 0.9), seg = 10 })
	end
	local SPARK = PS.TEX.spark
	local GLOW = PS.TEX.glow
	local SMOKE = PS.TEX.smoke
	-- 截顶锥（钟形喷口）半径：底 rb、比例 ratio、高 h，离底 dy 处
	local function frR(rb, ratio, h, dy) return rb - rb * (1 - ratio) * math.clamp(dy / h, 0, 1) end

	------------------------------------------------------------------ 土星 · 星环
	local SAT = {}

	-- 六角极涡鼻锥：六棱台（土星条带），顶面是青色的六角风暴（金边 + 白色漩涡 + 极光柱），腰上一道斜着慢转的小星环
	function SAT.nose(B, H, cf, m)
		local k = H / 3.4
		ifaceRing(B, 0, cf, m, C.satE, C.satN)
		local y0, y1 = 0.35, 2.75 * k
		local hcf = cf * CFrame.new(0, y0, 0) * CFrame.Angles(0, math.pi / 6, 0) -- 转 30°：正面是一条边（原画看得到三个面）
		local body = tplPart(B, "SetHex40", y1 - y0, 2.1 * 0.866 / 2, hcf, { Name = "HexBody", Color = C.satBody }, m, function()
			return frustum(B, "46", 2.0, y1 - y0, cf * CFrame.new(0, y0, 0), { Name = "HexBody", Color = C.satBody }, m)
		end)
		texture(body, TEX.satBands, FSIDES, y1 - y0, 0)
		-- 顶面：青色玻璃六角 + 金色发光边
		local topY = y1 + 0.2
		tplPart(B, "SetHex100", 0.22, 0.85 * 0.866 / 2, cf * CFrame.new(0, y1 - 0.02, 0) * CFrame.Angles(0, math.pi / 6, 0),
			{ Name = "HexStorm", Color = C.satStorm, Material = M.Glass, Transparency = 0.1 }, m,
			function() return B.cylAt(1.5, y1 - 0.02, 0.22, cf, { Name = "HexStorm", Color = C.satStorm, Material = M.Glass }, m) end)
		local corners = {}
		for i = 0, 6 do
			local a = math.rad(30 + 60 * i)
			table.insert(corners, (cf * CFrame.new(math.sin(a) * 0.9, topY, math.cos(a) * 0.9)).Position)
		end
		strip(B, corners, 0.08, 0.08, { Name = "HexRim", Color = C.satN, Material = M.Neon }, m)
		-- 六角风暴漩涡：白色螺旋（慢转）
		local vx = B.model("Vortex", m)
		local pts = {}
		for i = 0, 12 do
			local t = i / 12
			local a = t * 1.6 * math.pi * 2
			local r = 0.66 * (1 - t) + 0.05
			table.insert(pts, (cf * CFrame.new(math.sin(a) * r, topY + 0.02, math.cos(a) * r)).Position)
		end
		strip(B, pts, 0.03, 0.07, { Name = "Swirl", Color = hex("E8FCFF"), Material = M.Neon }, vx)
		spin(vx, cf * CFrame.new(0, topY, 0), 1.2)
		-- 极光柱：一小段发光折线 + 往上散的光束
		local a0, a1, a2 = (cf * V(0, topY, 0)), (cf * V(0.05, topY + 0.35 * k, 0)), (cf * V(-0.04, topY + 0.65 * k, 0))
		strip(B, { a0, a1, a2 }, 0.08, 0.08, { Name = "Aurora", Color = hex("9FF3FF"), Material = M.Neon }, m)
		local ah = host(B, "AuroraFX", CFrame.new(a2), m)
		vein(B, ah, a0, a2 + V(0, 1.4 * k, 0), { name = "AuroraBeam", w0 = 0.5, w1 = 0.08, color = seq(0, hex("9FF3FF"), 1, hex("E8FCFF")), t = nseq(0, 0.25, 1, 1) })
		light(ah, hex("9FF3FF"), 1.5, 8)
		-- 腰环：照原画斜 8°，绕自己的轴慢转
		local rcf = cf * CFrame.new(0, 1.25 * k, 0) * CFrame.Angles(0, 0, math.rad(-8))
		local rm = B.model("Ring", m)
		satRing(B, 2.75, 0.1, rcf, rm, 6, 3)
		spin(rm, rcf, 0.6)
		local rh = boxHost(B, "RingFX", V(5.2, 0.3, 5.2), rcf, m)
		emitter(rh, { name = "IceGlints", tex = SPARK, color = seq(0, WHITE, 1, hex("CFE6FF")), rate = 3, life = { 0.6, 1.2 }, speed = { 0.1, 0.4 },
			spread = 180, size = nseq(0, 0.3, 1, 0), shape = Enum.ParticleEmitterShape.Box })
	end

	-- 层叠环塔舱：金色细芯柱（三道金色芯线）上叠五层星环，中间那层最大，单双层正反转
	function SAT.tank(B, H, cf, m)
		local k = H / 8
		ifaceRing(B, 0, cf, m, C.satE, C.satN)
		ifaceRing(B, H - 0.35, cf, m, C.satE, C.satN)
		B.cylAt(2.5, 0.35, H - 0.7, cf, { Name = "Core", Color = C.satGold, Material = M.Metal }, m)
		for _, y in ipairs({ 0.35, H - 0.5 }) do
			B.cylAt(2.8, y, 0.15, cf, { Name = "Collar", Color = C.satB, Material = M.Metal }, m)
		end
		for i = 0, 2 do
			local a = math.rad(120 * i)
			local p = glowPart(B, B.box(V(0.1, 7.0 * k, 0.1), cf * CFrame.new(math.sin(a) * 1.25, 4 * k, math.cos(a) * 1.25) * CFrame.Angles(0, a, 0),
				{ Name = "CoreLine", Color = C.satN }, m))
			pulse(p, 0, 0.25, 2)
		end
		local disks = { { 1.2, 2.5 }, { 2.55, 2.8 }, { 3.95, 3.0 }, { 5.35, 2.8 }, { 6.75, 2.5 } }
		for i, d in ipairs(disks) do
			local dcf = cf * CFrame.new(0, d[1] * k, 0)
			local dm = B.model("Disk" .. i, m)
			satRing(B, math.min(d[2] + 0.1, 3.0), 0.16, dcf, dm, 5, 30 + i)
			spin(dm, dcf, i % 2 == 1 and 0.5 or -0.5)
		end
		local mh = boxHost(B, "RingFX", V(5.6, 0.3, 5.6), cf * CFrame.new(0, 3.95 * k, 0), m)
		emitter(mh, { name = "IceDust", tex = GLOW, color = seq(0, WHITE, 1, hex("CFE6FF")), rate = 4, life = { 1, 1.8 }, speed = { 0.2, 0.6 },
			spread = 180, size = nseq(0, 0.18, 1, 0), t = 0.2, shape = Enum.ParticleEmitterShape.Box })
		light(mh, C.satN, 1, 9)
	end

	-- 冰环护卫喷口：金色钟形喷口（三道金色发光带、奶黄发光的喷口），外面一圈斜 12° 的冰块环绕着转；喷金焰、冒冰晶
	function SAT.engine(B, H, cf, m)
		local k = H / 3.4
		local yb, hb = 0.25 * k, 2.1 * k
		frustum(B, "72", 2.4, hb, cf * CFrame.new(0, yb, 0), { Name = "Bell", Color = C.satGold, Material = M.Metal }, m)
		B.cylAt(3.1, yb + hb, H - 0.35 - yb - hb, cf, { Name = "Neck", Color = C.satGold, Material = M.Metal }, m)
		ifaceRing(B, H - 0.35, cf, m, C.satE, C.satN)
		for _, y in ipairs({ 2.6, 1.6, 0.7 }) do
			local yy = y * k
			local r = yy > yb + hb and 1.55 or frR(2.4, 0.72, hb, yy - yb)
			pulse(glowPart(B, B.cylAt(2 * r + 0.06, yy, 0.1, cf, { Name = "GoldBand", Color = C.satN }, m)), 0, 0.2, 2.5)
		end
		ring(B, "90", 2.48, 0.14, cf * CFrame.new(0, yb, 0), { Name = "Lip", Color = C.satB, Material = M.Metal }, m)
		glowPart(B, B.cylAt(4.4, yb - 0.06, 0.05, cf, { Name = "MouthGlow", Color = hex("FFF4C8"), Transparency = 0.05 }, m))
		-- 冰块环
		local c = cf * CFrame.new(0, 1.45 * k, 0) * CFrame.Angles(0, 0, math.rad(-12))
		local im = B.model("IceRing", m)
		ring(B, "96", 2.8, 0.05, c, { Name = "IceTrack", Color = hex("CFE6FF"), Transparency = 0.45 }, im)
		local rng = Random.new(4)
		for i = 0, 13 do
			local a = math.pi * 2 * i / 14 + rng:NextNumber(-0.1, 0.1)
			local r = rng:NextNumber(0.17, 0.3)
			local ccf = c * CFrame.new(math.cos(a) * 2.72, 0, math.sin(a) * 2.72)
				* CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
			local h = r * rng:NextNumber(1.6, 2.4)
			tplPart(B, "SetHex100", h, r / 2, ccf * CFrame.new(0, -h / 2, 0), { Name = "IceChunk", Color = hex("E6F0FF"), Material = M.Ice }, im,
				function() return B.box(V(r * 2, h, r * 2), ccf, { Name = "IceChunk", Color = hex("E6F0FF"), Material = M.Ice }, im) end)
		end
		spin(im, c, 0.8)
		-- 金焰 + 冰晶
		local mh = host(B, "MouthFX", cf * CFrame.new(0, yb - 0.1, 0), m)
		local p0 = (cf * V(0, yb - 0.1, 0))
		plume(B, mh, p0, p0 - cf.UpVector * 2.4 * k, 3.6, 0.6, seq(0, hex("FFFBEA"), 0.4, hex("FFE08A"), 1, hex("E8B860")), "GoldPlume")
		light(mh, C.satN, 2, 10)
		local rh = boxHost(B, "RingFX", V(5.6, 0.4, 5.6), c, m)
		emitter(rh, { name = "IceGlints", tex = SPARK, color = seq(0, WHITE, 1, hex("CFE6FF")), rate = 4, life = { 0.5, 1 }, speed = { 0.2, 0.6 },
			spread = 180, size = nseq(0, 0.35, 1, 0), shape = Enum.ParticleEmitterShape.Box })
	end

	-- 星环翼：一整圈星环绕在燃料舱底部当尾翼（外缘一道金色发光环，慢转），三根金色支杆连着舱体（不转）
	function SAT.fins(B, cf, m)
		local rcf = cf * CFrame.new(0, 1.0, 0)
		local rm = B.model("StarRing", m)
		satRing(B, 4.5, 0.2, rcf, rm, 10, 13)
		ring(B, "96", 4.75, 0.1, rcf, { Name = "RingRim", Color = C.satN, Material = M.Neon, Transparency = 0.15 }, rm)
		spin(rm, rcf, 0.35)
		for i = 0, 2 do
			local a = math.rad(120 * i)
			local d = V(math.sin(a), 0, math.cos(a))
			local pts = { cf * (d * 1.9 + V(0, 2.2, 0)), cf * (d * 3.1 + V(0, 1.75, 0)), cf * (d * 4.1 + V(0, 1.12, 0)) }
			strip(B, pts, 0.24, 0.24, { Name = "Strut", Color = C.satT, Material = M.Metal }, m)
			for _, q in ipairs(pts) do B.ball(0.34, CFrame.new(q), { Name = "StrutJoint", Color = C.satE, Material = M.Metal }, m) end
		end
		local rh = boxHost(B, "RingFX", V(9, 0.4, 9), rcf, m)
		emitter(rh, { name = "IceGlints", tex = SPARK, color = seq(0, WHITE, 1, hex("CFE6FF")), rate = 6, life = { 0.5, 1 }, speed = { 0.1, 0.4 },
			spread = 180, size = nseq(0, 0.35, 1, 0), shape = Enum.ParticleEmitterShape.Box })
	end

	------------------------------------------------------------------ 天王星 · 冰晶
	local URA = {}
	-- 六棱冰晶：底面中心 base（已带倾斜），宽 w（两角之间），高 h
	local function crystal(B, base, w, h, props, parent)
		return tplPart(B, "SetCrystal", h, (w / 2) / 2.309, base, props, parent, function()
			return B.box(V(w * 0.8, h, w * 0.8), base * CFrame.new(0, h / 2, 0), props, parent)
		end)
	end

	-- 冰晶簇鼻锥：五根六棱冰晶从雪堆里长出来（中间最高，后面再补两根矮的，转着看也满），中间那根芯里透青光，尖上闪
	function URA.nose(B, H, cf, m)
		local k = H / 3.4
		ifaceRing(B, 0, cf, m, C.iceE, C.iceN)
		B.dome(4.4, 0.75 * k, cf * CFrame.new(0, 0.35, 0), { Name = "SnowMound", Color = C.snowS, Material = M.Snow }, m)
		local list = { -- x, 高, 宽, 倾角, z, 自转
			{ -1.7, 0.95, 0.5, 40, 0.3, 10 }, { 1.75, 0.85, 0.5, -42, 0.2, 25 }, { -1.0, 1.75, 0.85, 22, -0.15, 5 }, { 1.05, 1.55, 0.8, -24, -0.25, 40 },
			{ -0.5, 1.2, 0.6, 12, -1.15, 20 }, { 0.65, 1.0, 0.55, -16, -1.05, 50 },
			{ 0, 2.75, 1.25, 0, 0, 0 },
		}
		for _, c in ipairs(list) do
			local base = cf * CFrame.new(c[1], (c[1] == 0 and 0.7 or 0.65) * k, c[5]) * CFrame.Angles(0, 0, math.rad(c[4])) * CFrame.Angles(0, math.rad(c[6]), 0)
			crystal(B, base, c[3], c[2] * k, { Name = "Crystal", Color = hex("5FC4DE"), Material = M.Glass, Transparency = 0.22, Reflectance = 0.3 }, m)
			-- 晶体棱线：大的三根描 6 条竖棱 + 6 条尖棱（细白条，不发光），切面一眼看得出是晶体
			if c[3] >= 0.8 then
				local h, r = c[2] * k, c[3] / 2 * 1.02
				local apex = base * V(0, h, 0)
				for q = 0, 5 do
					local th = math.rad(60 * q)
					local cx, cz = math.sin(th) * r, math.cos(th) * r
					strip(B, { base * V(cx, 0.06 * h, cz), base * V(cx, 0.72 * h, cz), apex }, 0.035, 0.035, { Name = "CrystalEdge", Color = hex("E8FCFF"), Transparency = 0.35 }, m)
				end
			end
		end
		local core = glowPart(B, B.box(V(0.14, 1.75 * k, 0.14), cf * CFrame.new(0.05, 1.9 * k, 0), { Name = "CrystalCore", Color = hex("2FA8C8"), Transparency = 0.2 }, m))
		pulse(core, 0.2, 0.5, 2)
		local tipP = cf * V(0, 3.4 * k, 0)
		local tip = glowPart(B, B.ball(0.2, CFrame.new(tipP), { Name = "TipGlint", Color = WHITE }, m))
		pulse(tip, 0.1, 0.7, 4)
		emitter(tip, { name = "TipStar", tex = SPARK, color = seq(0, WHITE, 1, C.iceN), rate = 2, life = { 0.3, 0.6 }, speed = { 0, 0.2 }, spread = 180, size = nseq(0, 0.6, 1, 0) })
		local mh = boxHost(B, "MistFX", V(4, 0.3, 4), cf * CFrame.new(0, 0.6 * k, 0), m)
		emitter(mh, { name = "IceMist", tex = SMOKE, color = seq(0, C.ice, 1, C.iceM), light = 0, influence = 1, rate = 1.5, life = { 1.6, 2.6 },
			speed = { 0.2, 0.5 }, spread = 60, size = nseq(0, 0.6, 1, 1.6), t = nseq(0, 0.8, 1, 1), shape = Enum.ParticleEmitterShape.Box })
		light(mh, C.iceN, 0.8, 8)
	end

	-- 冰封舱：发光的青色舱芯（正面一朵慢转的雪花）冻在不规则冰块里（四段错开的六棱玻璃冰块 + 冰裂纹），雪顶，底部一圈冰柱滴水
	function URA.tank(B, H, cf, m)
		local k = H / 8
		ifaceRing(B, 0, cf, m, C.iceE, C.iceN)
		ifaceRing(B, H - 0.35, cf, m, C.iceE, C.iceN)
		B.cylAt(3.4, 0.35, 0.4 * k, cf, { Name = "BasePlate", Color = C.iceD }, m)
		glowPart(B, B.cylAt(2.9, 0.6 * k, 6.8 * k, cf, { Name = "Core", Color = hex("2A9FBF") }, m)) -- 暗一档的 Neon：Play 里 Bloom 阈值 1.35，亮青大面积会糊成白光
		for _, y in ipairs({ 1.6, 6.3 }) do
			B.cylAt(2.98, y * k, 0.1 * k, cf, { Name = "CoreBand", Color = WHITE, Transparency = 0.4 }, m)
		end
		-- 雪花（舱芯正面，绕自己的法线慢转）
		local sf = B.model("Snowflake", m)
		local sc = cf * CFrame.new(0, 4 * k, 1.55)
		for i = 0, 5 do
			local a = math.rad(90 + 60 * i)
			local dir = V(math.cos(a), math.sin(a), 0)
			local tipP = sc * (dir * 1.15)
			strip(B, { sc.Position, tipP }, 0.09, 0.05, { Name = "Arm", Color = WHITE, Material = M.Neon }, sf)
			for _, tl in ipairs({ { 0.55, 0.38 }, { 0.8, 0.24 } }) do
				local b = dir * 1.15 * tl[1]
				for _, sg in ipairs({ -1, 1 }) do
					local a2 = a + sg * math.rad(55)
					strip(B, { sc * b, sc * (b + V(math.cos(a2), math.sin(a2), 0) * 1.15 * tl[2]) }, 0.07, 0.05, { Name = "Branch", Color = WHITE, Material = M.Neon }, sf)
				end
			end
		end
		spin(sf, sc * CFrame.Angles(math.pi / 2, 0, 0), 0.4)
		-- 冰块：四段六棱冰（Ice 半透明——Glass 叠在发光舱芯外面几乎看不见），半径 / 转角 / 倾斜各不相同，看着是一整块不规则的冰
		local segs = { { 0.7, 2.65, 2.62, 8, 2 }, { 2.6, 4.25, 2.5, 31, -2.5 }, { 4.2, 5.95, 2.74, 17, 1.5 }, { 5.9, 7.35, 2.55, 44, -2 } }
		for _, s in ipairs(segs) do
			local y0, y1 = s[1] * k, s[2] * k
			local bcf = cf * CFrame.new(0, y0, 0) * CFrame.Angles(math.rad(s[5]), math.rad(s[4]), math.rad(-s[5] * 0.6))
			local p = tplPart(B, "SetHex100", y1 - y0, s[3] * 0.866 / 2, bcf, { Name = "IceBlock", Color = hex("9AD6EA"), Material = M.Ice, Transparency = 0.45, Reflectance = 0.1 }, m,
				function() return B.cylAt(s[3] * 2, y0, y1 - y0, cf, { Name = "IceBlock", Color = hex("9AD6EA"), Material = M.Ice, Transparency = 0.45 }, m) end)
			if p then texture(p, TEX.iceCrack, FSIDES, 3.5, 0.15) end
		end
		-- 雪顶（盖过冰块上沿，往外垂几团）
		B.dome(5.3, 0.45 * k, cf * CFrame.new(0, 7.3 * k, 0), { Name = "SnowCap", Color = C.snowS, Material = M.Snow }, m)
		for i, a in ipairs({ 20, 140, 255 }) do
			local r = math.rad(a)
			ellipsoid(B, V(1.1, 0.4, 0.8), cf * CFrame.new(math.sin(r) * 2.45, 7.28 * k, math.cos(r) * 2.45) * CFrame.Angles(0, r, math.rad(10 * i)),
				{ Name = "SnowLump", Color = C.snowS, Material = M.Snow }, m)
		end
		-- 冰柱
		local lens = { 0.5, 0.35, 0.45, 0.3, 0.5, 0.38, 0.42, 0.33 }
		local drip
		for i, ln in ipairs(lens) do
			local a = math.rad(22.5 + 45 * (i - 1))
			local p = cf * CFrame.new(math.sin(a) * 2.15, 0.78 * k, math.cos(a) * 2.15) * CFrame.Angles(math.pi, 0, 0)
			B.cone(0.34, ln, p, { Name = "Icicle", Color = hex("DFFBFF"), Material = M.Ice }, m)
			if i == 1 then drip = host(B, "DripFX", CFrame.new((p * CFrame.new(0, ln, 0)).Position), m) end
		end
		emitter(drip, { name = "IcicleDrip", tex = GLOW, color = seq(0, WHITE, 1, C.ice), rate = 1.2, life = { 0.5, 0.8 }, speed = { 0, 0.1 },
			spread = 0, acc = V(0, -12, 0), dir = NID.Bottom, size = nseq(0, 0.16, 1, 0.1) })
		light(host(B, "CoreLight", cf * CFrame.new(0, 4 * k, 0), m), C.iceN, 0.8, 8)
	end

	-- 霜雾喷口：冻住的钟形冰喷口（冰裂纹、两道白霜带），口沿一圈玻璃冰壳 + 碎冰 + 冰柱，两边冒白色冷雾，喷冷光焰夹雪花
	function URA.engine(B, H, cf, m)
		local k = H / 3.4
		local yb, hb = 0.25 * k, 2.1 * k
		local bell = frustum(B, "72", 2.4, hb, cf * CFrame.new(0, yb, 0), { Name = "Bell", Color = hex("8FE6F5"), Material = M.Ice }, m)
		texture(bell, TEX.iceCrack, FSIDES, 3, 0.2)
		B.cylAt(3.1, yb + hb, H - 0.35 - yb - hb, cf, { Name = "Neck", Color = C.iceM, Material = M.Ice }, m)
		ifaceRing(B, H - 0.35, cf, m, C.iceE, C.iceN)
		for _, b in ipairs({ { 1.8, 0.15 }, { 0.9, 0.1 } }) do
			local yy = b[1] * k
			B.cylAt(2 * frR(2.4, 0.72, hb, yy - yb) + 0.06, yy, b[2] * k, cf, { Name = "FrostBand", Color = WHITE, Transparency = 0.35 }, m)
		end
		ring(B, "70", 2.55, 0.8 * k, cf * CFrame.new(0, (0.15 + 0.4) * k, 0), { Name = "IceCrust", Color = hex("BFEAF5"), Material = M.Glass, Transparency = 0.3 }, m)
		local rng = Random.new(3)
		for i = 0, 8 do
			local a = math.pi * 2 * i / 9 + rng:NextNumber(-0.15, 0.15)
			local r = rng:NextNumber(0.18, 0.26)
			local h = r * rng:NextNumber(1.5, 2.2)
			local ccf = cf * CFrame.new(math.sin(a) * 2.35, 0.95 * k, math.cos(a) * 2.35) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), a, rng:NextNumber(-0.6, 0.6))
			tplPart(B, "SetHex100", h, r / 2, ccf * CFrame.new(0, -h / 2, 0), { Name = "CrustShard", Color = hex("E8FDFF"), Material = M.Glass, Transparency = 0.2 }, m,
				function() return B.box(V(r * 2, h, r * 2), ccf, { Name = "CrustShard", Color = hex("E8FDFF"), Material = M.Glass }, m) end)
		end
		glowPart(B, B.cylAt(4.3, yb - 0.08, 0.05, cf, { Name = "MouthGlow", Color = hex("6FDCEB"), Transparency = 0.35 }, m))
		for i, ln in ipairs({ 0.6, 0.4, 0.7, 0.45, 0.65, 0.5, 0.55, 0.42 }) do
			local a = math.rad(22.5 + 45 * (i - 1))
			B.cone(0.3, ln * k, cf * CFrame.new(math.sin(a) * 2.3, 0.15 * k, math.cos(a) * 2.3) * CFrame.Angles(math.pi, 0, 0), { Name = "Icicle", Color = C.snow, Material = M.Ice }, m)
		end
		for _, sg in ipairs({ -1, 1 }) do
			local mh = host(B, "MistFX", cf * CFrame.new(sg * 2.7, 1.0 * k, 0), m)
			emitter(mh, { name = "FrostMist", tex = SMOKE, color = seq(0, C.ice, 1, C.iceM), light = 0, influence = 1, rate = 2.5, life = { 1.2, 2 },
				speed = { 0.6, 1.2 }, spread = 40, acc = V(0, 0.5, 0), size = nseq(0, 0.6, 1, 1.5), t = nseq(0, 0.7, 1, 1) })
		end
		local mh = host(B, "MouthFX", cf * CFrame.new(0, yb - 0.1, 0), m)
		local p0 = cf * V(0, yb - 0.1, 0)
		plume(B, mh, p0, p0 - cf.UpVector * 2.4 * k, 3.4, 0.6, seq(0, hex("CFFBFF"), 0.4, C.iceM, 1, C.iceD), "FrostPlume")
		emitter(mh, { name = "SnowFall", tex = SPARK, color = seq(0, WHITE, 1, hex("CFFBFF")), rate = 6, life = { 0.8, 1.2 }, speed = { 3, 5 },
			spread = 25, dir = NID.Bottom, size = nseq(0, 0.35, 1, 0.15) })
		light(mh, C.iceN, 0.8, 8)
	end

	-- 雪花尾翼：每片翼是半朵大雪花（三根冰枝各带两对分叉，枝尖星芒闪），根部一颗发光的六角冰核（呼吸）
	function URA.fins(B, cf, m)
		for i = 0, 3 do
			local a = math.rad(45 + 90 * i)
			local d = V(math.sin(a), 0, math.cos(a))
			local frame = PS.finFrame(cf, d)
			local hub = V(2.15, 2.3, 0)
			local function P(v) return frame * v end
			for j, arm in ipairs({ { 35, 1.7 }, { -8, 2.5 }, { -52, 2.95 } }) do
				local an = math.rad(arm[1])
				local dir = V(math.cos(an), math.sin(an), 0)
				local tipV = hub + dir * arm[2]
				B.deco(B.beamBetween(P(hub), P(tipV), 0.2, 0.26, { Name = "Arm", Color = hex("9AD6EA"), Material = M.Ice }, m))
				glowPart(B, B.beamBetween(P(hub), P(tipV), 0.24, 0.07, { Name = "ArmCore", Color = hex("7FE3F2"), Transparency = 0.35 }, m))
				for _, tl in ipairs({ { 0.45, 0.75 }, { 0.72, 0.5 } }) do
					local b = hub + dir * arm[2] * tl[1]
					for _, sg in ipairs({ -1, 1 }) do
						local a2 = an + sg * math.rad(55)
						B.deco(B.beamBetween(P(b), P(b + V(math.cos(a2), math.sin(a2), 0) * tl[2]), 0.16, 0.17, { Name = "Branch", Color = hex("9AD6EA"), Material = M.Ice }, m))
					end
				end
				local tip = glowPart(B, B.ball(0.2, CFrame.new(P(tipV)), { Name = "TipStar", Color = hex("DFFBFF") }, m))
				pulse(tip, 0, 0.7, 2.5 + j)
			end
			local core = tplPart(B, "SetHex100", 0.3, 0.38 * 0.866 / 2, frame * CFrame.new(hub) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.15, 0),
				{ Name = "IceCore", Color = hex("3FC8DC"), Material = M.Neon }, m, function() return B.ball(0.76, frame * CFrame.new(hub), { Name = "IceCore", Color = hex("3FC8DC"), Material = M.Neon }, m) end)
			if core then pulse(glowPart(B, core), 0, 0.35, 1.5) end
			if i == 0 or i == 3 then
				emitter(host(B, "SnowFX", frame * CFrame.new(hub), m), { name = "SnowDrift", tex = SPARK, color = seq(0, WHITE, 1, C.ice), rate = 3, life = { 1, 1.6 },
					speed = { 0.3, 0.8 }, spread = 90, acc = V(0, -1.5, 0), size = nseq(0, 0.3, 1, 0.1) })
			end
		end
	end

	------------------------------------------------------------------ 海王星 · 深渊
	local NEP = {}

	-- 三叉戟鼻锥：深蓝浪花底座（三道白色卷浪）托一柄银蓝海神三叉戟，三个戟尖发青光、之间有电光，底座溅水珠
	function NEP.nose(B, H, cf, m)
		local k = H / 3.65
		ifaceRing(B, 0, cf, m, C.abyD, C.bio)
		local bh = 1.0 * k
		local base = B.dome(4.2, bh, cf * CFrame.new(0, 0.35, 0), { Name = "WaveBase", Color = hex("12286E") }, m) -- 原画：底座 SmoothPlastic 深蓝
		texture(base, TEX.wave, SIDES, 2.1, 0.45)
		local function onDome(x, y)
			local t = math.clamp((y * k - 0.35) / bh, 0, 0.98)
			local R = 2.1 * math.sqrt(1 - t * t)
			return cf * V(x, y * k, math.sqrt(math.max(R * R - x * x, 0.01)) + 0.03)
		end
		for _, x in ipairs({ -1.3, 0, 1.3 }) do
			strip(B, { onDome(x - 0.5, 0.6), onDome(x - 0.1, 0.95), onDome(x + 0.25, 0.8), onDome(x + 0.1, 0.62) }, 0.07, 0.05,
				{ Name = "WaveCurl", Color = hex("BFEFFF"), Material = M.Neon }, m)
		end
		-- 三叉戟（厚 0.34）：戟身 Metal 银蓝，三个戟尖 Neon 青（原画规格）
		local TP = { Name = "Trident", Color = hex("A9B8D0"), Material = M.Metal, Reflectance = 0.25 }
		local TIP = { Name = "SpearTip", Color = hex("3BE6FF"), Material = M.Neon, CastShadow = false }
		local D = 0.34
		B.box(V(0.44, 1.2 * k, D), cf * CFrame.new(0, 1.6 * k, 0), TP, m)
		B.box(V(2.1, 0.38 * k, D), cf * CFrame.new(0, 1.97 * k, 0), TP, m)
		B.box(V(0.5, 0.85 * k, D), cf * CFrame.new(0, 2.575 * k, 0), TP, m)
		tri(B, cf, 0, 2.95 * k, 3.65 * k, 0.5, D, TIP, m)
		for _, sg in ipairs({ -1, 1 }) do
			B.beamBetween(cf * V(sg * 0.95, 1.97 * k, 0), cf * V(sg * 1.3, 2.35 * k, 0), D, 0.36, TP, m)
			B.box(V(0.3, 0.6 * k, D), cf * CFrame.new(sg * 1.3, 2.5 * k, 0), TP, m)
			tri(B, cf, sg * 1.27, 2.72 * k, 3.25 * k, 0.34, D, TIP, m)
		end
		glowPart(B, B.box(V(0.06, 1.5 * k, 0.02), cf * CFrame.new(0, 2.55 * k, D / 2 + 0.01), { Name = "Highlight", Color = WHITE, Transparency = 0.4 }, m))
		local tips = { cf * V(0, 3.65 * k, 0), cf * V(-1.27, 3.25 * k, 0), cf * V(1.27, 3.25 * k, 0) }
		for _, q in ipairs(tips) do pulse(glowPart(B, B.ball(0.2, CFrame.new(q), { Name = "TipGlow", Color = C.bio }, m)), 0, 0.4, 3) end
		local th = host(B, "TipFX", CFrame.new(tips[1]), m)
		for j = 2, 3 do
			vein(B, th, tips[1], tips[j], { name = "TipArc", w0 = 0.28, tex = TEX.bolt, texLen = 1.2, speed = 5 + j, color = seq(0, WHITE, 1, C.bio), t = 0.05, bend = V(0, 0.5, 0) })
		end
		emitter(th, { name = "TipStar", tex = SPARK, color = seq(0, WHITE, 1, C.bio), rate = 2, life = { 0.3, 0.6 }, speed = { 0, 0.2 }, spread = 180, size = nseq(0, 0.7, 1, 0) })
		light(th, C.bio, 1, 8)
		local wh = boxHost(B, "SplashFX", V(3.6, 0.2, 3.6), cf * CFrame.new(0, 0.9 * k, 0), m)
		emitter(wh, { name = "WaterDrops", tex = GLOW, color = seq(0, hex("E8FFFF"), 1, C.bio), rate = 4, life = { 0.5, 0.9 }, speed = { 1, 2 },
			spread = 30, acc = V(0, -8, 0), size = nseq(0, 0.16, 1, 0.1), shape = Enum.ParticleEmitterShape.Box })
	end

	-- 怒海风暴舱：半透明桶形舱里装一舱深海（越往下越深的五层海水、白色浪线、四个卷浪带白沫、小漩涡、气泡），
	-- 外面绕着三道白色风线（虚线环）和三朵白色伴云，一起慢转（两道风线拖 Trail）
	function NEP.tank(B, H, cf, m)
		local k = H / 8
		ifaceRing(B, 0, cf, m, C.abyD, C.bio)
		ifaceRing(B, H - 0.35, cf, m, C.abyD, C.bio)
		local mid = 4.0 * k
		local half = mid - 0.35
		local SHELL = { Name = "GlassShell", Color = hex("9FD8FF"), Transparency = 0.78, Reflectance = 0.2, CastShadow = false }
		frustum(B, "85", 2.35, half, cf * CFrame.new(0, mid, 0) * CFrame.Angles(math.pi, 0, 0), SHELL, m)
		frustum(B, "85", 2.35, H - 0.35 - mid, cf * CFrame.new(0, mid, 0), SHELL, m)
		local function shellR(y) return 2.35 - 0.35 * math.abs(y - mid) / half end
		-- 海水：五层，越往下越深
		local layers = { { 0.45, 1.6, "0A2470" }, { 1.6, 2.9, "0F3590" }, { 2.9, 4.2, "1B4FB8" }, { 4.2, 5.4, "2F7BE8" }, { 5.4, 6.3, "4FB4FF" } }
		local function waterR(y0, y1) return math.min(shellR(y0), shellR(y1)) - 0.14 end
		for _, l in ipairs(layers) do
			local y0, y1 = l[1] * k, l[2] * k
			B.cylAt(2 * waterR(y0, y1), y0, y1 - y0, cf, { Name = "Sea", Color = hex(l[3]), Transparency = 0.3, CastShadow = false }, m)
		end
		local foam = B.cylAt(3.9, 0.5 * k, 5.6 * k, cf, { Name = "FoamSkin", Transparency = 1, CastShadow = false }, m)
		texture(foam, TEX.waveV, FSIDES, 2.6, 0) -- 圆柱躺着建：侧面 = Front / Back / Top / Bottom
		-- 浪线：每层交界一道白色发光细环，交替倾斜，看着是起伏的浪线
		for i, y in ipairs({ 1.6, 2.9, 4.2, 5.4, 6.3 }) do
			local yy = y * k
			local tilt = (i % 2 == 0 and 1 or -1) * math.rad(i == 5 and 4 or 6)
			ring(B, "96", waterR(yy, yy) + 0.04, 0.07, cf * CFrame.new(0, yy, 0) * CFrame.Angles(tilt, 0, tilt * 0.5),
				{ Name = "WaveLine", Color = WHITE, Material = M.Neon, Transparency = 0.15 }, m)
		end
		-- 海面浪头：几团半透明蓝色浪峰 + 白色浪尖
		for i = 0, 5 do
			local a = math.rad(i * 60 + 15)
			local r = waterR(6.3 * k, 6.3 * k) - 0.55
			local q = cf * CFrame.new(math.sin(a) * r, 6.3 * k, math.cos(a) * r) * CFrame.Angles(0, a, 0)
			ellipsoid(B, V(1.1, 0.4, 0.7), q, { Name = "Swell", Color = hex("4FB4FF"), Transparency = 0.25 }, m)
			ellipsoid(B, V(0.6, 0.16, 0.36), q * CFrame.new(0, 0.17, 0.1), { Name = "Whitecap", Color = WHITE }, m)
		end
		-- 卷浪（正面海水表面上的白色螺旋 + 白沫点）+ 小漩涡
		local function onSea(x, y)
			local R = waterR(y * k, y * k) + 0.05
			return cf * V(x, y * k, math.sqrt(math.max(R * R - x * x, 0.01)))
		end
		local rng = Random.new(77)
		local function curl(x, y, r, col, w, turns)
			local pts = {}
			for i = 0, 14 do
				local t = i / 14
				local a = t * turns * math.pi * 2 + 0.6
				local rr = r * (1 - t * 0.8)
				table.insert(pts, onSea(x + rr * math.cos(a), y - r * 0.4 + rr * math.sin(a)))
			end
			strip(B, pts, w, 0.04, { Name = "Curl", Color = col, Material = M.Neon }, m)
		end
		for _, c in ipairs({ { -1.2, 6.2, 0.7, 1 }, { 1.1, 5.35, 0.65, -1 }, { -0.6, 4.15, 0.6, 1 }, { 1.3, 2.85, 0.5, -1 } }) do
			curl(c[1], c[2], c[3], WHITE, 0.08, 1.2)
			for _ = 1, 3 do
				B.ball(rng:NextNumber(0.1, 0.18), CFrame.new(onSea(c[1] + c[4] * c[3] * rng:NextNumber(0.3, 0.9), c[2] + rng:NextNumber(-0.05, 0.2))), { Name = "Foam", Color = WHITE }, m)
			end
		end
		curl(0.2, 3.5, 0.55, hex("7FE6FF"), 0.05, 1.6)
		for _ = 1, 6 do
			local q = cf * V(rng:NextNumber(-1.4, 1.4), rng:NextNumber(1, 5.8) * k, rng:NextNumber(0.4, 1.4))
			B.ball(rng:NextNumber(0.12, 0.22), CFrame.new(q), { Name = "Bubble", Color = hex("E8FAFF"), Transparency = 0.45, CastShadow = false }, m)
		end
		local bh = boxHost(B, "BubbleFX", V(3, 5 * k, 3), cf * CFrame.new(0, 3.4 * k, 0), m)
		emitter(bh, { name = "Bubbles", tex = GLOW, color = seq(0, hex("E8FAFF"), 1, hex("9FE8FF")), light = 0.4, rate = 6, life = { 2, 3 }, speed = { 0.8, 1.6 },
			spread = 10, size = nseq(0, 0.14, 1, 0.24), t = nseq(0, 0.3, 1, 0.8), shape = Enum.ParticleEmitterShape.Box })
		light(bh, hex("3F9BFF"), 2, 12)
		-- 玻璃高光
		local ha = math.rad(-50)
		local function onShell(y) local r = shellR(y * k) + 0.02 return cf * V(math.sin(ha) * r, y * k, math.cos(ha) * r) end
		strip(B, { onShell(1.0), onShell(4.0), onShell(7.0) }, 0.1, 0.03, { Name = "GlassGlint", Color = WHITE, Material = M.Neon, Transparency = 0.78 }, m)
		-- 风线 + 伴云（一起慢转）
		local gale = B.model("Gale", m)
		local trails = 0
		for _, w in ipairs({ { 2.2, 2.9, -7 }, { 5.0, 2.95, 5 }, { 6.9, 2.7, -4 } }) do
			local wcf = cf * CFrame.new(0, w[1] * k, 0) * CFrame.Angles(0, 0, math.rad(w[3]))
			local n = 12
			for i = 0, n - 1 do
				local a = (i + 0.5) / n * math.pi * 2
				local dcf = wcf * CFrame.new(math.sin(a) * w[2], 0, math.cos(a) * w[2]) * CFrame.Angles(0, a + math.pi / 2, 0)
				local p = glowPart(B, B.box(V(0.07, 0.07, 2 * math.pi * w[2] / n * 0.65), dcf, { Name = "WindLine", Color = hex("EAF6FF"), Transparency = 0.15 }, gale))
				if i == 0 and trails < 2 then
					trails += 1
					local t = Instance.new("Trail")
					t.Name = "WindTrail"
					t.Attachment0 = att(p, (dcf * CFrame.new(0, 0.05, 0)).Position, "T0")
					t.Attachment1 = att(p, (dcf * CFrame.new(0, -0.05, 0)).Position, "T1")
					t.Lifetime = 0.6
					t.Color = ColorSequence.new(hex("EAF6FF"))
					t.Transparency = nseq(0, 0.3, 1, 1)
					t.LightEmission = 0.6
					t.FaceCamera = true
					t.Parent = p
				end
			end
		end
		for _, c in ipairs({ { -70, 3.0, 1.0 }, { 65, 5.7, 0.85 }, { 120, 1.5, 0.6 } }) do
			local az = math.rad(c[1])
			local ccf = cf * CFrame.new(math.sin(az) * 2.55, c[2] * k, math.cos(az) * 2.55) * CFrame.Angles(0, az, 0)
			local s = c[3]
			for _, pf in ipairs({ { -0.45, 0, 0.32 }, { 0, 0.18, 0.42 }, { 0.48, 0.02, 0.3 }, { 0.15, -0.12, 0.3 } }) do
				B.ball(2 * pf[3] * s, ccf * CFrame.new(pf[1] * s, pf[2] * s, 0), { Name = "CloudPuff", Color = WHITE }, gale)
			end
			ellipsoid(B, V(1.5 * s, 0.28 * s, 0.8 * s), ccf * CFrame.new(0, -0.17 * s, 0), { Name = "CloudBase", Color = hex("C8DCF5") }, gale)
		end
		spin(gale, cf * CFrame.new(0, 4 * k, 0), 0.5)
	end

	-- 水母喷口：半透明蓝色水母伞当喷口（伞肋、紫色心形内脏一呼一吸），伞沿一圈扇贝 + 光点 + 青色发光沿，
	-- 喷一束青白等离子，拖九条青 / 紫相间的 S 形发光触须
	function NEP.engine(B, H, cf, m)
		local k = H / 3.4
		ifaceRing(B, H - 0.35, cf, m, C.abyD, C.bio)
		B.cylAt(2.2, 2.6 * k, H - 0.35 - 2.6 * k, cf, { Name = "Neck", Color = C.abyM, Material = M.Metal }, m)
		local y0, bh = 0.5 * k, 2.55 * k
		local bell = B.dome(4.8, bh, cf * CFrame.new(0, y0, 0), { Name = "Bell", Color = hex("3F8BFF"), Transparency = 0.45, Reflectance = 0.1, CastShadow = false }, m)
		texture(bell, TEX.jelly, SIDES, 4.8, 0.2)
		B.dome(4.2, bh * 0.86, cf * CFrame.new(0, y0 + 0.05, 0), { Name = "BellInner", Color = hex("9FF8FF"), Transparency = 0.72, CastShadow = false }, m)
		for _, sg in ipairs({ -1, 1 }) do
			local g = glowPart(B, ellipsoid(B, V(1.0, 0.45, 0.8), cf * CFrame.new(sg * 0.4, 1.85 * k, 0) * CFrame.Angles(0, 0, sg * math.rad(-25)),
				{ Name = "Heart", Color = C.bio2, Transparency = 0.35 }, m))
			pulse(g, 0.35, 0.3, 2.2)
		end
		local function onBell(r, az)
			local t = math.clamp(r / 2.4, 0, 1)
			return cf * V(math.sin(az) * (r + 0.03), y0 + bh * math.sqrt(1 - t * t) + 0.02, math.cos(az) * (r + 0.03))
		end
		for i = 0, 7 do
			local az = math.rad(22.5 + 45 * i)
			strip(B, { onBell(0.15, az), onBell(1.6, az), onBell(2.38, az) }, 0.05, 0.03, { Name = "Rib", Color = WHITE, Material = M.Neon, Transparency = 0.55 }, m)
		end
		for i = 0, 11 do
			local az = math.rad(30 * i)
			local q = cf * CFrame.new(math.sin(az) * 2.3, 0.4 * k, math.cos(az) * 2.3) * CFrame.Angles(0, az + math.pi / 2, 0)
			ellipsoid(B, V(1.15, 0.36, 0.5), q, { Name = "Scallop", Color = hex("3F8BFF"), Transparency = 0.35, CastShadow = false }, m)
			pulse(glowPart(B, B.ball(0.2, cf * CFrame.new(math.sin(az + 0.26) * 2.42, 0.24 * k, math.cos(az + 0.26) * 2.42), { Name = "RimLight", Color = WHITE }, m)), 0, 0.5, 2.5 + i % 3)
		end
		ring(B, "96", 2.46, 0.06, cf * CFrame.new(0, y0, 0), { Name = "RimGlow", Color = C.bio, Material = M.Neon, Transparency = 0.1 }, m)
		glowPart(B, B.cylAt(1.8, y0 - 0.06, 0.06, cf, { Name = "MouthGlow", Color = hex("6FF0FF") }, m))
		-- 等离子 + 触须
		local mh = host(B, "MouthFX", cf * CFrame.new(0, y0 - 0.1, 0), m)
		local p0 = cf * V(0, y0 - 0.1, 0)
		plume(B, mh, p0, p0 - cf.UpVector * 3.2 * k, 1.8, 0.25, seq(0, hex("E8FFFF"), 0.35, hex("6FF0FF"), 1, hex("2F6BFF")), "Plasma")
		local rng = Random.new(8)
		for i = 0, 8 do
			local az = math.rad(i * 40 + 10)
			local s = cf * V(math.sin(az) * 1.9, 0.3 * k, math.cos(az) * 1.9)
			local ln = rng:NextNumber(4.0, 5.8) * k
			local e = cf * V(math.sin(az) * 1.9 * (1 - ln / 9), 0.3 * k - ln, math.cos(az) * 1.9 * (1 - ln / 9))
			local tang = (cf.Rotation * V(math.cos(az), 0, -math.sin(az))) * (i % 2 == 0 and 0.8 or -0.8)
			vein(B, mh, s, e, { name = "Tentacle", w0 = 0.12, w1 = 0.04, seg = 16, color = i % 2 == 0 and C.bio or C.bio2, t = nseq(0, 0.1, 1, 0.6), bend = tang, back = 0.8 })
		end
		light(mh, C.bio, 2, 12)
	end

	-- 蝠鲼鳍：每侧一片宽大的深蓝蝠鲼翼（翼尖微卷，蝠鲼皮），外缘一道青色发光边，背上三排生物光斑依次亮；翼根下拖一根细尾刺，尖上一点青光
	function NEP.fins(B, cf, m)
		local F = PS.FIN.neptune
		for i, a in ipairs({ 90, 270 }) do -- 原画：每侧一片蝠鲼翼（左右各一）
			local r = math.rad(a)
			local d = V(math.sin(r), 0, math.cos(r))
			local frame = PS.finFrame(cf, d)
			-- 翼板（SetFin_neptune 渐薄模板：根部翼弦中线厚 0.36 → 翼尖 0.05，前后缘收成薄边）
			local plate = finPlate(B, "neptune", frame, { Name = "Wing", Color = C.abyM }, m)
			texture(plate, TEX.abyssSkin, { NID.Left, NID.Right }, 3, 0.1)
			local edge = {}
			for _, o in ipairs(F.outer) do table.insert(edge, frame * V(o[1] - 0.02, o[2] + 0.02, 0)) end
			strip(B, edge, 0.07, 0.07, { Name = "WingEdge", Color = C.bio, Material = M.Neon, Transparency = 0.1 }, m)
			-- 生物光斑：贴着各处的翼面厚度（两面都露 0.05）
			local rng = Random.new(40 + i)
			for row, rw in ipairs({ { 2.3, 3 }, { 1.6, 4 }, { 1.0, 3 } }) do
				for kk = 0, rw[2] - 1 do
					local x, y = 2.4 + kk * 0.55 + (row - 1) * 0.15, rw[1] - kk * 0.12
					local hz = PS.finHalf(F, x, y)
					local spot = glowPart(B, B.discZ(rng:NextNumber(0.15, 0.24), 2 * hz + 0.1, frame * CFrame.new(x, y, 0), { Name = "BioSpot", Color = C.bio }, m))
					pulse(spot, 0, 0.6, 1.2 + ((row * 4 + kk) % 5) * 0.35)
				end
			end
		end
		-- 腹下一根细尾刺（正面中线，避开水母伞）
		local frame = PS.finFrame(cf, V(0, 0, 1))
		strip(B, { frame * V(2.05, 0.5, 0), frame * V(2.6, -1.2, 0) }, 0.09, 0.1, { Name = "TailSpike", Color = C.abyL, Material = M.Metal }, m)
		pulse(glowPart(B, B.ball(0.22, CFrame.new(frame * V(2.6, -1.2, 0)), { Name = "SpikeGlow", Color = C.bio }, m)), 0, 0.4, 2)
	end

	BUILD.saturn, BUILD.uranus, BUILD.neptune = SAT, URA, NEP
	H.tplPart, H.ring, H.ifaceRing, H.strip, H.tri = tplPart, ring, ifaceRing, strip, tri -- 给 PartsSets3（星鲲号）用
end
