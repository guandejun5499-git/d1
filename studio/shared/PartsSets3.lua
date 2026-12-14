--[[
	PartsSets3 · 星鲲号（限定）（ReplicatedStorage.OrbitShared.PartsSets3）—— 原画 A-G5 定稿 B 版「星海鲸」，美术 12-10
	  星海鲸头鼻锥：圆脑袋（蓝色鲸皮 + 星屑）、白下巴 + 喉褶、一对大眼睛（金边白眼、青色发光虹膜、黑瞳、高光）、粉腮红、微笑、
	    头顶气孔喷出两道星星泉（发光弧线 + 粉 / 青 / 白星芒 + 往上喷再落的星星粒子）
	  宇宙鲸腹舱（12-10 用户要求更科幻；第二轮：不太胖的木桶、鲸骨改贴在肚子上、星云放大）：半透明全息玻璃桶舱（六角网格贴图 + 高光）；舱里一整片星云（贴图内壁）、
	    正反两面各一个斜看的椭圆小星系（亮核呼吸）、三颗沿发光轨道绕舱飞的小行星、漂浮星点；
	    肚子上横贴四道金色鲸骨金边带（贴图：倒角 + 刻线 + 青色灯点）、左右两道极光能量脊（金色底座 + 青 → 紫 → 粉发光条）、
	    上下极光边环、腰上一道斜着慢转的青色扫描环
	  极光纱尾喷口：圆尾柄（蓝色鲸皮 + 青色菱形鳞格贴图）、青色接缝光环、白色发光喷口 + 青环、三条极光纱尾往下飘（贴图薄片，前后两组交叉）、星尘水花
	  座头鲸长鳍：左右各一条长胸鳍（渐薄翼模板 SetFin_kun，极光渐变贴图带白斑），前缘八个依次亮的青色圆疙瘩、白色高光线、鳍根蓝色包边；
	    正面一片极光小腹鳍（上段方片 + 下段倒三角）+ 尖端光点
	由 PartsSets 在 PartsSets2 之后调用：require(PartsSets3)(PS, H, BUILD)，H 里有 PartsSets2 导出的 tplPart / ring / ifaceRing / strip / tri。
	尺寸照原画坐标 1:1：鼻锥 / 发动机 0–3.4（星星泉另外 +1.2，不随档位缩）、燃料舱 0–8（腰宽 4.8）、长鳍翼展约 9.5；高度随档位按比例缩。
	客户端动画只用 SpinFX / PulseFX：原画「眨眼、星云 UV 慢漂、纱尾波动、长鳍划水」没有，
	  分别用星星泉粒子、星系亮核呼吸、小行星 / 扫描环旋转、圆疙瘩依次亮、飞行尾焰里 Beam 纱尾的贴图流动代替。
	ViewportFrame 不画 Beam：部件上的纱尾用贴图薄片做（卡片里也看得见），飞行时 RocketKit 再加长长的 Beam 纱尾。
]]

local V = Vector3.new
local hex = Color3.fromHex
local M = Enum.Material

return function(PS, H, BUILD)
	local pulse, spin, glowPart, host = H.pulse, H.spin, H.glowPart, H.host
	local texture, emitter, light = H.texture, H.emitter, H.light
	local seq, nseq, ellipsoid, frustum, finPlate = H.seq, H.nseq, H.ellipsoid, H.frustum, H.finPlate
	local ring, ifaceRing, strip, tri = H.ring, H.ifaceRing, H.strip, H.tri
	local SIDES, FSIDES = H.SIDES, H.FSIDES
	local NID = Enum.NormalId
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	local GLOW = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"

	table.insert(PS.SETS, "kun")
	PS.NAMES.kun = { set = "Star Kun", nose = "Star Whale Head", tank = "Cosmic Belly Tank", engine = "Aurora Veil Engine", fins = "Humpback Fins" }
	PS.TIER.kun = "limited" -- 限定：不排级，边框 = 限定色（A-G3 v2）

	-- 贴图（art/textures/rocket_sets，tools/art/rocket_sets_kun_textures.py 生成，1024；12-10 已上传；空着就不贴）
	local TEX = PS.TEX
	TEX.kunNebula = "rbxassetid://131242473097183" -- tx_kun_belly_bg_v（12-10 第三轮照原画：深空底 + 粉 / 紫 / 青柔光 + 星点；转 90°，躺着建的圆柱侧面 U 轴朝上；第一轮 tx_kun_nebula_v 93480006391096 不用）
	TEX.kunGalaxy = "rbxassetid://98171052439861" -- tx_kun_galaxy（旋涡星系，一片贴满一块圆盘；12-10 第三轮用户要回这张，第二轮 tx_kun_galaxy2 106082005385237 不用）
	TEX.kunHex = "rbxassetid://75150350309490" -- tx_kun_hex（全息六角网格）
	TEX.kunLattice = "rbxassetid://104817327073511" -- tx_kun_lattice（菱形鳞格）
	TEX.kunAurora = "rbxassetid://76273142859436" -- tx_kun_aurora（U = 沿纱带长度，V = 横跨：青 → 紫 → 粉）
	TEX.kunFin = "rbxassetid://99296353066053" -- tx_kun_fin（一片盖满一片鳍）
	TEX.kunSkin = "rbxassetid://76448605519702" -- tx_kun_skin（鲸皮）
	TEX.kunRib = "rbxassetid://113818683724298" -- tx_kun_ribband_v（鲸骨金边带：U = 带宽方向、V = 沿腰一圈可平铺）

	local C = PS.C
	C.kunD, C.kunM, C.kunL, C.kunGold, C.kunBelly, C.kunEye = hex("16206E"), hex("3552D8"), hex("7F9CFF"), hex("F5C86A"), hex("EEF2FF"), hex("7FE8FF")
	C.kunPink, C.kunVio, C.kunAqua, C.kunE = hex("FF8AD8"), hex("9F8CFF"), hex("7FFFE8"), hex("0A0E3A")
	local WHITE = Color3.new(1, 1, 1)
	local AUR = { C.kunAqua, C.kunVio, C.kunPink }
	local function aur(t) -- 0–1 → 极光渐变（青 → 紫 → 粉）
		t = math.clamp(t, 0, 1) * 2
		local i = math.min(math.floor(t), 1)
		return AUR[i + 1]:Lerp(AUR[i + 2], t - i)
	end

	-- 限定光环（12-10 用户：活动限定款，机身加粒子突出限定）：限定青绿 5CFFC0 → 紫 → 粉的四芒星光点，
	-- 从部件外表面往外飘、慢慢上升后淡出；鼻锥 / 腹舱 / 尾翼各 1 个发射器（喷口已有 2 个，按预算不加）
	local LIM = hex("5CFFC0")
	local function limitedAura(pe, rate)
		pe.Name = "LimitedAura"
		pe.Texture = SPARK
		pe.Color = seq(0, LIM, 0.5, C.kunVio, 1, C.kunPink)
		pe.LightEmission, pe.LightInfluence = 1, 0
		pe.Rate = rate
		pe.Lifetime = NumberRange.new(1.2, 2)
		pe.Speed = NumberRange.new(0.4, 0.9)
		pe.Drag = 0.6
		pe.Acceleration = V(0, 1.6, 0)
		pe.Size = NumberSequence.new({ -- 12-10 升级：忽大忽小一闪一闪（不是匀速淡出）
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 0.48), NumberSequenceKeypoint.new(0.3, 0.14),
			NumberSequenceKeypoint.new(0.5, 0.42), NumberSequenceKeypoint.new(0.7, 0.12), NumberSequenceKeypoint.new(0.85, 0.3), NumberSequenceKeypoint.new(1, 0),
		})
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Rotation = NumberRange.new(0, 360)
		pe.RotSpeed = NumberRange.new(-60, 60)
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		return pe
	end
	local FLARE = "rbxasset://textures/glow.png" -- 引擎自带星芒
	local function auraShell(B, cf, size, rate, flareRate, m) -- 透明圆柱壳（Y = 竖直）上发射：飘升星光 + 星芒闪
		local h = B.deco(B.box(size, cf, { Name = "LimitedAuraFX", Transparency = 1, CastShadow = false }, m))
		local pe = Instance.new("ParticleEmitter")
		pe.Shape = Enum.ParticleEmitterShape.Cylinder
		pe.Parent = h
		limitedAura(pe, rate)
		-- 星芒闪（12-10 升级）：贴着表面随机位置「叮」地亮一下大星芒，0.5 s 收掉，像限定款在闪
		local fl = Instance.new("ParticleEmitter")
		fl.Name = "LimitedFlare"
		fl.Texture = FLARE
		fl.Color = seq(0, WHITE, 0.6, LIM, 1, C.kunPink)
		fl.LightEmission, fl.LightInfluence = 1, 0
		fl.Rate = flareRate
		fl.Lifetime = NumberRange.new(0.4, 0.6)
		fl.Speed = NumberRange.new(0, 0)
		fl.Size = nseq(0, 0, 0.35, 1.5, 1, 0)
		fl.Transparency = nseq(0, 0, 1, 0.4)
		fl.Rotation = NumberRange.new(0, 0)
		fl.RotSpeed = NumberRange.new(-25, 25)
		fl.Shape = Enum.ParticleEmitterShape.Cylinder
		fl.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		fl.Parent = h
		return h
	end
	-- 限定彗星（12-10 升级）：两颗亮彗星沿斜轨道绕部件转，拖极光彩带（Trail）+ 一路洒星尘；客户端 SpinFX 转起来才有拖尾
	local function limitedComets(B, piv, r, speed, m)
		local cm = B.model("LimitedComets", m)
		for i, col in ipairs({ LIM, C.kunPink }) do
			local ccf = piv * CFrame.Angles(0, (i - 1) * math.pi, 0) * CFrame.new(0, 0, r)
			local core = glowPart(B, B.ball(0.3, ccf, { Name = "CometCore", Color = WHITE }, cm))
			glowPart(B, B.ball(0.62, ccf, { Name = "CometHalo", Color = col, Transparency = 0.55 }, cm))
			local up = piv.UpVector
			local t = Instance.new("Trail")
			t.Name = "CometTrail"
			t.Attachment0 = H.att(core, ccf.Position + up * 0.26, "T0")
			t.Attachment1 = H.att(core, ccf.Position - up * 0.26, "T1")
			t.Lifetime = 0.9
			t.Color = seq(0, WHITE, 0.25, col, 0.6, C.kunVio, 1, i == 1 and C.kunPink or LIM)
			t.Transparency = nseq(0, 0, 1, 1)
			t.WidthScale = nseq(0, 1, 1, 0.15)
			t.LightEmission, t.LightInfluence = 1, 0
			t.FaceCamera = true
			t.Parent = core
			emitter(core, { name = "CometDust", tex = SPARK, color = seq(0, WHITE, 1, col), rate = 14, life = { 0.5, 0.9 },
				speed = { 0, 0.3 }, spread = 180, size = nseq(0, 0.22, 1, 0) })
		end
		B.decoAll(cm)
		spin(cm, piv, speed)
		return cm
	end

	-- 两点之间的方条，宽度朝 side（和 a→b 垂直）：竖直的条用 beamBetween 朝向不定，这里自己定
	local function bar(B, a, b, w, h, side, props, parent)
		local dir = (b - a).Unit
		local x = (side - dir * side:Dot(dir)).Unit
		return B.box(V(w, (b - a).Magnitude, h), CFrame.fromMatrix((a + b) / 2, x, dir), props, parent)
	end

	-- 座头鲸长鳍轮廓（照原画 kun_fins_b 的中线 + 半宽算出的上 / 下缘），渐薄翼：根部翼弦中线厚 0.32 → 鳍尖 0.04
	PS.FIN.kun = {
		outer = { { 2.0, 3.08 }, { 3.33, 2.78 }, { 4.32, 1.57 }, { 4.75, 0.1 }, { 4.7, -1.29 } },
		inner = { { 2.0, 2.12 }, { 2.67, 1.82 }, { 3.48, 1.03 }, { 4.08, -0.11 }, { 4.6, -1.31 } },
		thick = 0.3,
		taper = { 0.32, 0.04 },
	}

	local function star(cf, size, col, parent, B)
		-- 四芒星：十字两根细条 + 斜十字两根短条 + 亮心（发光件，ViewportFrame 里也看得见）
		local m = B.model("Star", parent)
		glowPart(B, B.box(V(size * 2, 0.05, 0.04), cf, { Name = "Ray", Color = col }, m))
		glowPart(B, B.box(V(0.05, size * 2, 0.04), cf, { Name = "Ray", Color = col }, m))
		glowPart(B, B.box(V(size * 0.9, 0.035, 0.03), cf * CFrame.Angles(0, 0, math.pi / 4), { Name = "Ray", Color = col, Transparency = 0.3 }, m))
		glowPart(B, B.box(V(0.035, size * 0.9, 0.03), cf * CFrame.Angles(0, 0, math.pi / 4), { Name = "Ray", Color = col, Transparency = 0.3 }, m))
		local c = glowPart(B, B.ball(size * 0.5, cf, { Name = "Core", Color = WHITE }, m))
		return c
	end

	local KUN = {}

	-- 星海鲸头：圆脑袋 = 半椭球（中心 y0、横半径 a、竖半径 b），白下巴圆柱盖住下段
	local function headAt(cf, y0, a, b, x, y, out)
		local t = math.clamp((y - y0) / b, 0, 0.995)
		local R = a * math.sqrt(1 - t * t)
		local z = math.sqrt(math.max(R * R - x * x, 0.0001))
		local n = V(x / (a * a), (y - y0) / (b * b), z / (a * a)).Unit
		local p = V(x, y, z) + n * (out or 0)
		return CFrame.lookAt(cf * p, cf * (p + n)) -- LookVector = 朝外法线（本地 −Z 朝外）
	end
	function KUN.nose(B, H, cf, m)
		local k = H / 3.4
		ifaceRing(B, 0, cf, m, C.kunE, C.kunAqua)
		local y0, a, b = 0.9 * k, 2.15, 2.15 * k
		local head = B.dome(4.3, b, cf * CFrame.new(0, y0, 0), { Name = "Head", Color = C.kunM }, m)
		texture(head, TEX.kunSkin, SIDES, 2.4, 0.1)
		-- 白下巴（盖住圆顶下沿）+ 五道喉褶
		local chinTop = 1.1 * k
		local cr = 2.18
		B.cylAt(cr * 2, 0.35, chinTop - 0.35, cf, { Name = "Chin", Color = C.kunBelly }, m)
		B.cylAt(cr * 2 + 0.04, chinTop - 0.03, 0.05, cf, { Name = "ChinLine", Color = C.kunL }, m)
		for _, x in ipairs({ -1.2, -0.6, 0, 0.6, 1.2 }) do
			local z = math.sqrt(cr * cr - x * x) + 0.005
			local h = chinTop - 0.45 - 0.06
			B.box(V(0.07, h, 0.04), cf * CFrame.new(x, 0.42 + h / 2, z) * CFrame.Angles(0, math.atan2(x, z), 0), { Name = "ThroatGroove", Color = hex("9FB0E8") }, m)
		end
		-- 大眼睛：金边 → 白眼 → 青色发光虹膜 → 黑瞳 → 高光
		for _, sg in ipairs({ -1, 1 }) do
			local e = headAt(cf, y0, a, b, sg * 0.85, 1.75 * k)
			B.discZ(0.92, 0.08, e * CFrame.new(0, 0, -0.02), { Name = "EyeRim", Color = C.kunGold, Material = M.Metal, Reflectance = 0.2 }, m)
			B.discZ(0.78, 0.08, e * CFrame.new(0, 0, -0.05), { Name = "EyeWhite", Color = hex("E8FCFF") }, m)
			local iris = glowPart(B, B.discZ(0.46, 0.04, e * CFrame.new(-sg * 0.03, -0.01, -0.1), { Name = "Iris", Color = hex("3FC8E8") }, m))
			pulse(iris, 0, 0.25, 1.4)
			B.discZ(0.22, 0.04, e * CFrame.new(-sg * 0.03, -0.01, -0.13), { Name = "Pupil", Color = C.kunE }, m)
			glowPart(B, B.ball(0.12, e * CFrame.new(-0.08, 0.1, -0.16), { Name = "EyeGlint", Color = WHITE }, m))
			glowPart(B, B.ball(0.06, e * CFrame.new(0.08, -0.1, -0.15), { Name = "EyeGlint", Color = WHITE }, m))
			-- 粉腮红
			ellipsoid(B, V(0.56, 0.3, 0.05), headAt(cf, y0, a, b, sg * 1.45, 1.35 * k, 0.005), { Name = "Blush", Color = C.kunPink, Transparency = 0.3, CastShadow = false }, m)
		end
		-- 微笑
		local smile = {}
		for _, q in ipairs({ { -0.35, 1.3 }, { -0.18, 1.19 }, { 0, 1.15 }, { 0.18, 1.19 }, { 0.35, 1.3 } }) do
			table.insert(smile, headAt(cf, y0, a, b, q[1], q[2] * k, 0.01).Position)
		end
		strip(B, smile, 0.06, 0.04, { Name = "Smile", Color = C.kunE }, m)
		-- 头顶星屑（金 / 白小亮点，依次闪）
		local rng = Random.new(61)
		for i = 1, 9 do
			local x = rng:NextNumber(-1.5, 1.5)
			local y = rng:NextNumber(2.05, 2.75) * k
			local p = glowPart(B, B.ball(rng:NextNumber(0.07, 0.11), headAt(cf, y0, a, b, x, y, 0.01), { Name = "Sparkle", Color = i % 3 == 0 and WHITE or C.kunGold }, m))
			pulse(p, 0, 0.7, 1.5 + (i % 4) * 0.45)
		end
		-- 气孔 + 星星泉（两道发光弧线，弧上三颗星芒；泉顶光点；粒子往上喷再落）
		local fy = 3.05 * k
		B.cylAt(0.44, fy - 0.06, 0.08, cf, { Name = "Blowhole", Color = C.kunE }, m)
		glowPart(B, B.cylAt(0.5, fy - 0.07, 0.04, cf, { Name = "BlowholeGlow", Color = C.kunAqua, Transparency = 0.3 }, m))
		for _, sg in ipairs({ -1, 1 }) do
			local pts = {}
			for _, q in ipairs({ { 0, 3.05 }, { 0.05, 3.45 }, { 0.15, 3.8 }, { 0.4, 4.1 }, { 0.7, 4.25 }, { 1.05, 4.2 }, { 1.35, 4.0 }, { 1.6, 3.72 }, { 1.75, 3.45 } }) do
				table.insert(pts, cf * V(sg * q[1], fy + q[2] - 3.05, 0))
			end
			strip(B, pts, 0.07, 0.07, { Name = "Fountain", Color = WHITE, Material = M.Neon, Transparency = 0.1 }, m)
			strip(B, pts, 0.2, 0.12, { Name = "FountainGlow", Color = C.kunAqua, Material = M.Neon, Transparency = 0.7 }, m)
			for j, q in ipairs({ { 0.7, 4.25, 0.22, C.kunPink }, { 1.35, 4.0, 0.18, C.kunAqua }, { 1.75, 3.45, 0.15, WHITE } }) do
				local c = star(cf * CFrame.new(sg * q[1], fy + q[2] - 3.05, 0), q[3], q[4], m, B)
				pulse(c, 0, 0.6, 2 + j * 0.5 + (sg > 0 and 0.3 or 0))
			end
		end
		local top = glowPart(B, B.ball(0.22, cf * CFrame.new(0, fy + 0.8, 0), { Name = "FountainTop", Color = WHITE }, m))
		pulse(top, 0, 0.5, 3)
		local fh = host(B, "FountainFX", cf * CFrame.new(0, fy, 0), m)
		emitter(fh, { name = "StarFountain", tex = SPARK, color = seq(0, C.kunPink, 0.5, C.kunAqua, 1, WHITE), rate = 8, life = { 0.9, 1.4 },
			speed = { 4, 6 }, spread = 22, acc = V(0, -9, 0), size = nseq(0, 0.4, 1, 0.15) })
		light(fh, C.kunAqua, 1, 8)
		auraShell(B, cf * CFrame.new(0, 1.7 * k, 0), V(4.6, 2.6 * k, 4.6), 7, 0.8, m) -- 限定光环
	end

	-- 宇宙鲸腹舱：半透明全息桶舱 + 星云内壁 + 星系 + 绕舱小行星 + 金色鲸骨 + 极光能量脊 + 扫描环
	function KUN.tank(B, H, cf, m)
		local k = H / 8
		ifaceRing(B, 0, cf, m, C.kunE, C.kunAqua)
		ifaceRing(B, H - 0.35, cf, m, C.kunE, C.kunAqua)
		local mid = 4.0 * k
		local half = mid - 0.35
		local RB = 2.9 -- 12-10 第三轮用户：要胖木桶（腰径 5.8，两头 4.2）
		local hb, ht = mid - 0.35, H - 0.35 - mid -- 下半 / 上半高度
		local FLAT = 0.4 -- 腰部直段占半高的比例，往外用 72% 截顶锥收口（直肚子 + 收口 = 木桶）
		local function shellR(y)
			local hh = y < mid and hb or ht
			local t = math.abs(y - mid) / hh
			return t <= FLAT and RB or RB - RB * 0.28 * (t - FLAT) / (1 - FLAT)
		end
		-- 舱壳：腰部直筒 + 上下两段收口（半透明 SmoothPlastic——Glass 会把舱里的星系 / 轨道藏掉），贴全息六角网格
		local SHELL = { Name = "HoloShell", Color = hex("8FA8FF"), Transparency = 0.8, Reflectance = 0.15, CastShadow = false }
		for _, p in ipairs({
			B.cylAt(RB * 2, mid - FLAT * hb, FLAT * (hb + ht), cf, SHELL, m),
			frustum(B, "72", RB, (1 - FLAT) * hb, cf * CFrame.new(0, mid - FLAT * hb, 0) * CFrame.Angles(math.pi, 0, 0), SHELL, m),
			frustum(B, "72", RB, (1 - FLAT) * ht, cf * CFrame.new(0, mid + FLAT * ht, 0), SHELL, m),
		}) do
			texture(p, TEX.kunHex, FSIDES, 1.6, 0.15)
		end
		-- 星云内壁（不透明圆柱，贴星云；躺着建：侧面 = Front / Back / Top / Bottom）
		local wallR = 2.05 -- 12-10 第三轮：胖木桶里星云内壁跟着加粗（两头壳半径 2.09）
		local wall = B.cylAt(wallR * 2, 0.45 * k, 7.1 * k, cf, { Name = "NebulaWall", Color = hex("0C0A30"), CastShadow = false }, m)
		texture(wall, TEX.kunNebula, FSIDES, 7, 0) -- 舱内背景（12-10 第三轮换成照原画的 tx_kun_belly_bg_v）
		-- 小星系（12-10 第三轮用户：用回第一轮的旋涡星系 tx_kun_galaxy，放大）：正反两面各一片，绕自身法线慢转；白亮核 + 粉色光晕呼吸
		local gs = math.clamp(k * 1.5, 0.7, 1)
		for _, back in ipairs({ false, true }) do
			local c = cf * CFrame.Angles(0, back and math.pi or 0, 0) * CFrame.new(0.1, 4.2 * k, wallR + 0.07)
			local gm = B.model("Galaxy", m)
			local size = 4.4 * gs
			local disc = B.box(V(0.02, size, size), c * CFrame.Angles(0, math.pi / 2, 0), { Name = "GalaxyDisc", Transparency = 1, CastShadow = false }, gm)
			texture(disc, TEX.kunGalaxy, { NID.Right, NID.Left }, size, 0)
			glowPart(B, B.ball(0.26 * gs, c * CFrame.new(0, 0, 0.04), { Name = "GalaxyCore", Color = WHITE }, gm))
			pulse(glowPart(B, B.ball(0.8 * gs, c, { Name = "GalaxyHalo", Color = C.kunPink, Transparency = 0.6 }, gm)), 0.6, 0.2, 1.6)
			B.decoAll(gm)
			spin(gm, c * CFrame.Angles(math.pi / 2, 0, 0), 0.35)
		end
		-- 绕舱小行星：三条斜轨道（发光细环）+ 三颗发光小行星，各自绕舱转
		for i, o in ipairs({ { 2.5, 18, C.kunPink, 0.7 }, { 4.6, -14, C.kunAqua, -0.55 }, { 5.9, 24, C.kunVio, 0.45 } }) do
			local piv = cf * CFrame.new(0, o[1] * k, 0) * CFrame.Angles(math.rad(o[2]), math.rad(i * 70), 0)
			ring(B, "96", 2.32, 0.04, piv, { Name = "Orbit", Color = o[3], Material = M.Neon, Transparency = 0.65, CastShadow = false }, m)
			local om = B.model("Moon", m)
			glowPart(B, B.ball(0.22, piv * CFrame.new(0, 0, 2.28), { Name = "Moon", Color = o[3] }, om))
			glowPart(B, B.ball(0.36, piv * CFrame.new(0, 0, 2.28), { Name = "MoonHalo", Color = o[3], Transparency = 0.7 }, om))
			spin(om, piv, o[4])
		end
		-- 漂浮星点
		local sh = B.deco(B.box(V(3.2, 6.4 * k, 3.2), cf * CFrame.new(0, mid, 0), { Name = "StarFX", Transparency = 1, CastShadow = false }, m))
		emitter(sh, { name = "StarMotes", tex = SPARK, color = seq(0, WHITE, 0.5, C.kunAqua, 1, C.kunPink), rate = 6, life = { 1, 2 },
			speed = { 0, 0.2 }, spread = 180, size = nseq(0, 0, 0.5, 0.3, 1, 0), shape = Enum.ParticleEmitterShape.Box })
		light(host(B, "BellyLight", cf * CFrame.new(0, mid, 0), m), C.kunPink, 1, 9)
		auraShell(B, cf * CFrame.new(0, mid, 0), V(RB * 2 + 0.2, 7 * k, RB * 2 + 0.2), 12, 1.6, m) -- 限定光环
		limitedComets(B, cf * CFrame.new(0, mid, 0) * CFrame.Angles(math.rad(14), 0, math.rad(-8)), RB + 0.75, 1.5, m)
		-- 金色鲸骨（12-10 用户：去掉外凸的骨环，改成横贴在鲸肚子上的金边带）：四道贴着舱壳的薄环带（Metal 金，像木桶箍），
		-- 上面贴 tx_kun_ribband_v（金属倒角 + 刻线 + 铆钉）；带宽沿竖直方向正好一片贴图
		for _, yy in ipairs({ 1.3, 2.7, 5.5, 6.8 }) do
			local y = yy * k
			local bw = 0.22 * math.max(k, 0.7)
			local band = ring(B, "96", shellR(y) + 0.02, bw, cf * CFrame.new(0, y, 0), { Name = "RibBand", Color = C.kunGold, Material = M.Metal, Reflectance = 0.2 }, m)
			if band and TEX.kunRib ~= "" then
				texture(band, TEX.kunRib, FSIDES, 1, 0)
				for _, t in ipairs(band:GetChildren()) do
					if t:IsA("Texture") then t.StudsPerTileU, t.StudsPerTileV = bw, 1.5 end
				end
			end
		end
		-- 两侧金色鲸骨支架 + 极光能量脊：12-10 第三轮用户觉得像外壳支架、难看，去掉
		-- 上下极光边环 + 舱壳高光
		ring(B, "90", shellR(0.42) + 0.08, 0.1, cf * CFrame.new(0, 0.42, 0), { Name = "AuroraRim", Color = C.kunPink, Material = M.Neon, Transparency = 0.1 }, m)
		ring(B, "90", shellR(H - 0.42) + 0.08, 0.1, cf * CFrame.new(0, H - 0.42, 0), { Name = "AuroraRim", Color = C.kunAqua, Material = M.Neon, Transparency = 0.1 }, m)
		local aa = math.rad(-38)
		local gside = cf.Rotation * V(math.cos(aa), 0, -math.sin(aa))
		for j = 0, 5 do
			local y0, y1 = (0.9 + 6.2 * j / 6) * k, (0.9 + 6.2 * (j + 1) / 6) * k
			local p0 = cf * V(math.sin(aa) * (shellR(y0) + 0.01), y0, math.cos(aa) * (shellR(y0) + 0.01))
			local p1 = cf * V(math.sin(aa) * (shellR(y1) + 0.01), y1, math.cos(aa) * (shellR(y1) + 0.01))
			glowPart(B, bar(B, p0, p1, 0.14, 0.02, gside, { Name = "GlassGlint", Color = WHITE, Transparency = 0.8 }, m))
		end
		-- 扫描环：腰上一道斜 9° 的青色细环，客户端一转就上下晃
		local sm = B.model("ScanRing", m)
		local spiv = cf * CFrame.new(0, mid, 0)
		ring(B, "96", RB + 0.12, 0.06, spiv * CFrame.Angles(math.rad(9), 0, 0), { Name = "Scan", Color = C.kunAqua, Material = M.Neon, Transparency = 0.25, CastShadow = false }, sm)
		spin(sm, spiv, 1.1)
	end

	-- 极光纱尾喷口
	function KUN.engine(B, H, cf, m)
		local k = H / 3.4
		ifaceRing(B, H - 0.35, cf, m, C.kunE, C.kunAqua)
		local yb = 2.4 * k
		local band = B.cylAt(4.25, yb, H - 0.35 - yb, cf, { Name = "TailBand", Color = C.kunM }, m)
		texture(band, TEX.kunSkin, FSIDES, 2.4, 0.1)
		texture(band, TEX.kunLattice, FSIDES, 1.3, 0.2)
		local bulb = B.dome(4.4, 1.75 * k, cf * CFrame.new(0, yb, 0) * CFrame.Angles(math.pi, 0, 0), { Name = "TailBulb", Color = C.kunM }, m)
		texture(bulb, TEX.kunSkin, SIDES, 2.4, 0.1)
		texture(bulb, TEX.kunLattice, SIDES, 1.3, 0.2)
		ring(B, "90", 2.24, 0.06, cf * CFrame.new(0, yb, 0), { Name = "Seam", Color = C.kunAqua, Material = M.Neon, Transparency = 0.15 }, m)
		-- 喷口：白色发光盘 + 青环 + 深色喉圈
		local ny = 0.76 * k
		ring(B, "70", 1.08, 0.14, cf * CFrame.new(0, ny, 0), { Name = "NozzleRing", Color = C.kunAqua, Material = M.Neon }, m)
		B.cylAt(2.0, ny - 0.03, 0.06, cf, { Name = "NozzleThroat", Color = C.kunE }, m)
		glowPart(B, B.cylAt(1.5, ny - 0.07, 0.06, cf, { Name = "Nozzle", Color = hex("DFFFFA"), Transparency = 0.05 }, m))
		-- 极光纱尾：三条（照原画左 / 中 / 右的 S 形，部件上缩短），贴图薄片；前后一组 + 侧向一组交叉
		local function veil(pts, wids, plane)
			local u = 0
			for j = 1, #pts - 1 do
				local a, b = pts[j], pts[j + 1]
				local x = (b - a).Unit
				local y = plane:Cross(x).Unit
				local len = (b - a).Magnitude
				local w = (wids[j] + wids[j + 1]) / 2
				local p = B.deco(B.box(V(len * 1.03, w, 0.03), CFrame.fromMatrix((a + b) / 2, x, y), { Name = "AuroraVeil", Transparency = 1, CastShadow = false }, m))
				if TEX.kunAurora ~= "" then
					for _, f in ipairs({ NID.Front, NID.Back }) do
						local t = Instance.new("Texture")
						t.Name = "Skin"
						t.Texture = TEX.kunAurora
						t.Face = f
						t.StudsPerTileU = 2.5
						t.StudsPerTileV = w
						t.OffsetStudsU = u
						t.Parent = p
					end
				else
					p.Transparency = 0.5
					p.Color = aur(j / #pts)
				end
				u += len
			end
			strip(B, pts, 0.035, 0.035, { Name = "VeilCore", Color = WHITE, Material = M.Neon, Transparency = 0.45 }, m)
		end
		local SX, SY = 0.55, 0.45
		for _, side in ipairs({ 0, math.pi / 2 }) do
			local rot = cf * CFrame.Angles(0, side, 0)
			local plane = rot.ZVector
			for _, s in ipairs({ { { -0.6, 0.8 }, { -1.6, -1.2 }, { -2.6, -3.0 }, { -2.3, -5.0 } }, { { 0, 0.8 }, { 0.3, -2.0 }, { -0.2, -4.0 }, { 0.2, -6.0 } },
				{ { 0.6, 0.8 }, { 1.6, -1.2 }, { 2.6, -3.0 }, { 2.3, -5.0 } } }) do
				local pts = {}
				for _, q in ipairs(s) do table.insert(pts, rot * V(q[1] * SX, ny + (q[2] - 0.8) * SY, 0)) end
				veil(pts, { 0.25, 0.7, 0.75, 0.06 }, plane)
			end
		end
		local mh = host(B, "MouthFX", cf * CFrame.new(0, ny - 0.1, 0), m)
		emitter(mh, { name = "StarSplash", tex = GLOW, color = seq(0, C.kunAqua, 0.33, C.kunPink, 0.66, WHITE, 1, C.kunVio), rate = 8, life = { 0.8, 1.3 },
			speed = { 1.5, 3 }, spread = 35, dir = NID.Bottom, acc = V(0, -4, 0), size = nseq(0, 0.25, 1, 0.1) })
		emitter(mh, { name = "StarDust", tex = SPARK, color = seq(0, WHITE, 1, C.kunAqua), rate = 5, life = { 0.6, 1 },
			speed = { 1, 2.5 }, spread = 45, dir = NID.Bottom, size = nseq(0, 0.35, 1, 0) })
		light(mh, C.kunAqua, 1, 8)
	end

	-- 座头鲸长鳍：左右各一条 + 正面极光小腹鳍
	function KUN.fins(B, cf, m)
		local F = PS.FIN.kun
		for i, a in ipairs({ 90, 270 }) do
			local r = math.rad(a)
			local d = V(math.sin(r), 0, math.cos(r))
			local frame = PS.finFrame(cf, d)
			local plate = finPlate(B, "kun", frame, { Name = "Flipper", Color = C.kunVio }, m)
			texture(plate, TEX.kunFin, { NID.Left, NID.Right }, 3.3, 0)
			for _, t in ipairs(plate:GetChildren()) do -- 渐变贴图不平铺：一片贴图正好盖满整片鳍（否则鳍中间有一道粉 / 青接缝）
				if t:IsA("Texture") then t.StudsPerTileU, t.StudsPerTileV = plate.Size.Z, plate.Size.Y end
			end
			local pe = Instance.new("ParticleEmitter") -- 限定光环：从鳍面往外飘（两片鳍各 1 个）
			pe.Shape = Enum.ParticleEmitterShape.Box
			pe.Parent = plate
			limitedAura(pe, 4)
			-- 鳍根包边（蓝色，接住燃料舱）
			ellipsoid(B, V(0.5, 1.15, 0.55), frame * CFrame.new(2.02, 2.6, 0), { Name = "FlipperRoot", Color = C.kunM }, m)
			-- 前缘圆疙瘩：每段两个，越往鳍尖越小，依次亮
			local n = 0
			for j = 1, #F.outer - 1 do
				for _, t in ipairs({ 0.25, 0.75 }) do
					local o0, o1 = F.outer[j], F.outer[j + 1]
					local x, y = o0[1] + (o1[1] - o0[1]) * t, o0[2] + (o1[2] - o0[2]) * t
					local dsz = 0.16 * (1 - (j - 1) / 6) -- 12-10 用户：圆疙瘩改小
					local bump = glowPart(B, B.ball(dsz, frame * CFrame.new(x, y, 0), { Name = "Tubercle", Color = C.kunAqua }, m))
					pulse(bump, 0, 0.55, 1.1 + n * 0.22)
					n += 1
				end
			end
			-- 白色高光线（中线往上缘偏 0.12，两面都贴）
			for _, sg in ipairs({ -1, 1 }) do
				local pts = {}
				for j = 1, #F.outer - 1 do
					local o, ii = V(F.outer[j][1], F.outer[j][2], 0), V(F.inner[j][1], F.inner[j][2], 0)
					local c = (o + ii) / 2 + (o - ii).Unit * 0.12
					table.insert(pts, frame * V(c.X, c.Y, sg * (PS.finHalf(F, c.X, c.Y) + 0.012)))
				end
				strip(B, pts, 0.05, 0.02, { Name = "FlipperGlint", Color = WHITE, Transparency = 0.45 }, m)
			end
		end
		-- 正面极光小腹鳍：上段方片 + 下段倒三角（照原画 vs 中线），尖端光点
		local frame = PS.finFrame(cf, V(0, 0, 1))
		local kcf = frame * CFrame.new(2.42, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0) -- 本地 X = 横向、Y = 上、Z = 片厚
		local KP = { Name = "Keel", Color = C.kunVio }
		local top = B.box(V(0.5, 1.2, 0.1), kcf * CFrame.new(0, 1.2, 0), KP, m)
		texture(top, TEX.kunFin, { NID.Front, NID.Back }, 1.4, 0)
		tri(B, kcf * CFrame.Angles(0, 0, math.pi), 0, -0.6, 0.8, 0.3, 0.1, { Name = "Keel", Color = C.kunPink }, m)
		ellipsoid(B, V(0.5, 0.3, 0.12), kcf * CFrame.new(0, 1.8, 0), { Name = "KeelCap", Color = C.kunAqua }, m)
		pulse(glowPart(B, B.ball(0.2, kcf * CFrame.new(0, -0.8, 0), { Name = "KeelGlow", Color = C.kunAqua }, m)), 0, 0.4, 2)
	end

	BUILD.kun = KUN
end
