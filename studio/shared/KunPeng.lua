--[[
	KunPeng · M7 星际鲲鹏（美术，12-02，按用户新原画 art/concept/A-E4b_星际鲲鹏_参考.webp 重做）→ ReplicatedStorage.OrbitShared.KunPeng
	12-03 用户验收通过；旧版 KunKit 和它的验收台 _M7Review 已按用户要求删除。接口：build / pose / wave / LENGTH。
	  KP.build(opts) → Model "StarKun"
	    opts.lod   "near"（默认，全细节 + 特效）/ "far"（远景：贴图鲸身 + 少量羽片，无 Beam / 粒子）
	    opts.scale 默认 1（头到尾柄约 290 格，星尘流带再往后 100 多格）
	  KP.pose(kun, sample, t) / KP.wave(base, t, amp)：sample(d) = 身体上距头 d 格处的 CFrame，−Z 朝头。
	结构（朝向：本地 −Z = 头，+Y = 背）：
	  Head：贴图鲸头（深蓝金边碎甲 + 白色大下颌鲸喉褶）、金色头冠甲片往后掠、蓝色发光眼 + 金眉、胸鳍 Fin_L / Fin_R（羽片贴图）。
	  Seg_1..12：每节一个 UV 球网格椭球，贴 kp_body（上 2/3 碎甲、下 1/3 白腹），Seg_4 用 kp_body_galaxy（两侧旋涡星系）+ 星系辉光；
	    Seg_3..10 背上金边背鳍；Seg_2 背上鹏翼 Wing_L / Wing_R（覆羽 + 三列飞羽，全部 kp_feather 贴图羽片；kp_membrane 星纹翼膜；星尘流光 Beam）；
	    Seg_6 腹下一对后鳍。
	  Tail：细尾柄 + 羽片分叉尾 + 10 条 kp_strand 星尘流带（引力流线）+ 游动 Trail。
	贴图由 art/textures/src/make_kunpeng.py 生成并上传（ID 见 art/textures/asset_ids.json）。
	UV 球网格：Creator Store「Earth UV Sphere MESH」的网格 14255874510（200 格），同 03_planets。
	  贴图 u = 0.5 落在网格本地 −X：这里把网格本地 Y（两极）对准身体前后、本地 −X 对准背（见 texEll）。
]]
local CS = game:GetService("CollectionService")

local KP = {}
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local hex = Color3.fromHex
local rad, pi, sin, cos = math.rad, math.pi, math.sin, math.cos
local NEON, SMOOTH, MET = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local SOFT = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
local STAR = "rbxasset://textures/glow.png"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SPHERE_MESH, SPHERE_SIZE = "rbxassetid://14255874510", 200
local TEX = {
	body = "rbxassetid://78670858029550",
	bodyGalaxy = "rbxassetid://132555539486213",
	galaxyCap = "rbxassetid://123823818409141", -- 12-03 会转的体内星云：星系画在 UV 球赤道点（u = v = 0.5）周围（透明底）
	feather = "rbxassetid://82267626406702",
	membrane = "rbxassetid://80310764351548",
	strand = "rbxassetid://79243371700113",
}
KP.TEX = TEX

local C = {
	back = hex("26368F"), backD = hex("16216A"), belly = hex("EEF1FA"), gold = hex("FFC94D"), goldL = hex("FFE9A8"),
	eye = hex("5FD4FF"), feather = hex("9DB2FF"), featherL = hex("D6CCFF"), featherD = hex("6F86F0"), pink = hex("FF6FD8"), violet = hex("A46BFF"),
	white = hex("FFFFFF"), lav = hex("B9B2FF"), blue = hex("6F8BFF"),
}

local SEG_N = 12
local SEG_GAP = 14
local SEG_L = 50
local SEG0 = 30
local RADII = { 26.5, 26.5, 25.5, 24, 22, 19.5, 17, 14.5, 12, 9.5, 7.5, 6 }
local GALAXY_SEG = 4
local TAIL_D = SEG0 + SEG_N * SEG_GAP
KP.LENGTH = TAIL_D + 90

------------------------------------------------------------------ 基础件
local function part(m, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color = name, size, color
	p.Material = mat or SMOOTH
	if shape then p.Shape = shape end
	p.CFrame = cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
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
-- 贴图椭球：cf 的本地 Z = 身体前后（两极），+Y = 背；size = (宽, 高, 长)
local AXES = CFrame.fromMatrix(Vector3.zero, V(0, -1, 0), V(0, 0, 1))
local function texEll(m, name, size, cf, tex, tint)
	local p = part(m, name, V(size.Y, size.Z, size.X), cf * AXES, C.white)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.FileMesh
	sm.MeshId = SPHERE_MESH
	sm.TextureId = tex
	sm.Scale = V(size.Y, size.Z, size.X) / SPHERE_SIZE
	tint = tint or C.white
	sm.VertexColor = V(tint.R, tint.G, tint.B)
	sm.Parent = p
	return p
end
local function ball(m, name, d, cf, color, mat) return part(m, name, V(d, d, d), cf, color, mat, Enum.PartType.Ball) end
local function rod(m, name, a, b, w, color, mat)
	return part(m, name, V(w, w, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat)
end
local function cyl(m, name, a, b, w, color, mat)
	return part(m, name, V((b - a).Magnitude, w, w), CFrame.lookAt((a + b) / 2, b) * ANG(0, rad(90), 0), color, mat, Enum.PartType.Cylinder)
end
-- 扁片：从 a 到 b 的长边（本地 X），向 back 方向展开 width（本地 Z），本地 Y = 法线
local function plateCF(a, b, back, width)
	local x = (b - a).Unit
	local z = (back - x * back:Dot(x)).Unit
	local y = z:Cross(x)
	return CFrame.fromMatrix((a + b) / 2 + z * width / 2, x, y), (b - a).Magnitude
end
local function plate(m, name, a, b, back, width, thick, color, mat)
	local cf, len = plateCF(a, b, back, width)
	return part(m, name, V(len, thick, width), cf, color, mat)
end
-- 贴图片：透明薄板两面贴花（贴图横向 = 板的本地 X）
local function decalBoard(m, name, cf, len, width, tex, tint, transp)
	local p = part(m, name, V(len, 0.1, width), cf, C.white)
	p.Transparency = 1
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local d = Instance.new("Decal")
		d.Face = face
		d.Texture = tex
		d.Color3 = tint or C.white
		d.Transparency = transp or 0
		d.Parent = p
	end
	return p
end
local function pulse(p, base, amp, speed)
	p:SetAttribute("PulseBase", base)
	p:SetAttribute("PulseAmp", amp)
	p:SetAttribute("PulseSpeed", speed)
	CS:AddTag(p, "PulseFX")
	return p
end
local function attach(p, name, worldPos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = p
	a.WorldPosition = worldPos
	return a
end
local function beamX(a0, a1, o)
	local b = Instance.new("Beam")
	b.Name = o.name or "Beam"
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	b.Width0, b.Width1 = o.w0, o.w1 or o.w0
	b.Transparency = o.transp or NumberSequence.new(0.2)
	b.LightEmission, b.LightInfluence = o.emission or 1, 0
	b.FaceCamera = o.face ~= false
	b.Segments = o.segs or 16
	b.CurveSize0, b.CurveSize1 = o.c0 or 0, o.c1 or 0
	if o.tex then
		b.Texture = o.tex
		b.TextureMode = o.texMode or Enum.TextureMode.Stretch
		b.TextureLength = o.texLen or 1
		b.TextureSpeed = o.texSpeed or 0.3
	end
	b.Parent = o.parent or a0.Parent
	return b
end
local function emitter(p, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = o.name or "FX"
	pe.Texture = o.tex
	pe.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	pe.LightEmission, pe.LightInfluence = 1, 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1], o.speed[2])
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Size = o.size
	pe.Transparency = o.transp or NumberSequence.new({ NSK(0, 1), NSK(0.3, 0.2), NSK(1, 1) })
	pe.LockedToPart = o.locked or false
	pe.Parent = p
	return pe
end
local function seq(colors)
	local kp = {}
	for i, c in ipairs(colors) do kp[#kp + 1] = CSK((i - 1) / math.max(1, #colors - 1), c) end
	return ColorSequence.new(kp)
end
local function sub(parent, name, pivot, offset)
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = pivot
	if offset then m:SetAttribute("Offset", offset) end
	m.Parent = parent
	return m
end
local function mover(seg, name, rest, kind, side)
	local m = sub(seg, name, seg.WorldPivot * rest)
	m:SetAttribute("Rest", rest)
	m:SetAttribute("Flap", kind)
	m:SetAttribute("Side", side or 0)
	return m
end

-- 一片羽毛：kp_feather 贴图板（羽根在 root，沿 dir 长 len），roll 绕羽轴转；near 时加一条金色羽缘细条增加立体感
local function feather(m, root, dir, len, wid, tint, sx, roll, near, name)
	local cf = CFrame.lookAt(root + dir * len / 2, root + dir * len) * ANG(0, 0, sx * rad(roll or 20)) * ANG(0, rad(90), 0)
	local p = decalBoard(m, name or "Feather", cf, len, wid, TEX.feather, tint)
	if near and len > 18 then
		local r = part(m, "FeatherRim", V(len * 0.92, 0.35, 0.35), cf * CF(0, 0, -wid * 0.42), C.gold, NEON)
		r.Transparency = 0.25
	end
	return p
end

------------------------------------------------------------------ 鲸头
local HEAD = {
	top = { c = V(0, 3, 2), s = V(53, 49, 132) },
	snout = { c = V(0, 5, -54), s = V(40, 23, 92) },
	jaw = { c = V(0, -10, -20), s = V(55, 40, 132) },
	jawF = { c = V(0, -5, -76), s = V(38, 21, 60) },
}
local function buildHead(root, near)
	local h = sub(root, "Head", CF(), 0)
	texEll(h, "HeadTop", HEAD.top.s, CF(HEAD.top.c), TEX.body)
	texEll(h, "Snout", HEAD.snout.s, CF(HEAD.snout.c), TEX.body)
	-- 白色大下颌 + 鲸喉褶（下颌两侧要一直白到口裂，所以不用鲸身贴图）
	ell(h, "Jaw", HEAD.jaw.s, CF(HEAD.jaw.c), C.belly)
	ell(h, "JawFront", HEAD.jawF.s, CF(HEAD.jawF.c), C.belly)
	do
		local c, hs = HEAD.jaw.c, HEAD.jaw.s / 2
		local zs = near and { -84, -70, -56, -42, -28, -14, 0, 14, 28, 40 } or { -70, -40, -10, 20 }
		for k = -6, 6 do
			local x = k * (near and 3.8 or 7.6)
			if near or k % 2 == 0 then
				local prev
				for _, z in ipairs(zs) do
					local v = 1 - (x / hs.X) ^ 2 - ((z - c.Z) / hs.Z) ^ 2
					if v > 0.04 then
						local q = V(x, c.Y - hs.Y * math.sqrt(v) - 0.25, z)
						if prev then rod(h, "Groove", prev, q, near and 0.7 or 1.2, hex("B8C2E6")) end
						prev = q
					else
						prev = nil
					end
				end
			end
		end
	end
	-- 吻脊金线
	rod(h, "SnoutRidge", V(0, 16.2, -92), V(0, 21, -40), 0.9, C.goldL, MET)
	rod(h, "SnoutRidge", V(0, 21, -40), V(0, 26.4, -8), 0.9, C.goldL, MET)
	-- 口裂：吻尖一路往后上弯到眼下
	for _, sx in ipairs({ -1, 1 }) do
		local pts = { V(sx * 9.5, -4, -99), V(sx * 18.4, -4.5, -80), V(sx * 22.5, -4, -60), V(sx * 24, -2.5, -46), V(sx * 23.4, 0, -38) }
		for i = 1, #pts - 1 do rod(h, "MouthLine", pts[i], pts[i + 1], near and 0.7 or 1.2, C.backD) end
	end
	-- 眼：发光蓝眼 + 竖瞳 + 金色眼眶 / 眉甲（原画：蓝眼外一圈金甲往后掠）
	for _, sx in ipairs({ -1, 1 }) do
		local ep = V(sx * 22.2, 4, -34)
		local out = V(sx, 0.05, -0.3).Unit
		local t = (V(0, 0, -1) - out * out:Dot(V(0, 0, -1))).Unit
		local ecf = CFrame.fromMatrix(ep, t, out:Cross(t).Unit * sx) * ANG(0, 0, rad(-10))
		ell(h, "EyeRim", V(16, 8.6, 2.6), ecf + out * -0.05, C.gold, MET)
		ell(h, "EyeSocket", V(14.4, 7.2, 2.8), ecf + out * 0.05, C.backD)
		local iris = ell(h, "Eye", V(12, 5.6, 3.2), ecf + out * 0.3, C.eye, NEON)
		pulse(iris, 0, 0.15, 2.2)
		ell(h, "Pupil", V(1.5, 5.2, 3.5), ecf * CF(-0.6, 0, 0) + out * 0.45, hex("08102E"))
		ell(h, "EyeGlint", V(1.8, 1.4, 3.6), ecf * CF(-3.2, 1.3, 0) + out * 0.5, C.white, NEON)
		-- 金眉甲：两片往后上掠
		for k = 0, 1 do
			local a = (ecf * CF(5 - k * 7, 4.6 + k * 1.2, 0)).Position + out * 0.6
			local b = (ecf * CF(-14 - k * 10, 8 + k * 4, 0)).Position + out * (1.2 + k)
			local p = plate(h, "BrowPlate", a, b, out:Cross(V(0, 0, 1)).Unit * -sx + V(0, 0.4, 0), 3 - k * 0.6, 0.6, C.gold, MET)
			p.Reflectance = 0.1
			rod(h, "BrowEdge", a + V(0, 0.4, 0), b + V(0, 0.4, 0), 0.5, C.goldL, NEON)
		end
		if near then
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range = C.eye, 3, 28
			l.Parent = iris
			emitter(iris, { name = "EyeHalo", tex = SOFT, color = seq({ C.eye, hex("B8F2FF") }), rate = 3, life = { 0.8, 1.2 }, speed = { 0, 0 }, locked = true,
				size = NumberSequence.new({ NSK(0, 18), NSK(1, 24) }), transp = NumberSequence.new({ NSK(0, 1), NSK(0.3, 0.35), NSK(1, 1) }) })
			emitter(iris, { name = "EyeSparks", tex = STAR, color = seq({ C.white, C.eye }), rate = 5, life = { 0.4, 0.8 }, speed = { 1, 3 },
				size = NumberSequence.new({ NSK(0, 0), NSK(0.3, 2.2), NSK(1, 0) }) })
			local a0 = attach(iris, "GleamA", (ecf * CF(-5, 0.8, 0)).Position + out * 1.4)
			local a1 = attach(iris, "GleamB", (ecf * CF(-40, 7, 0)).Position + out * 3.5)
			beamX(a0, a1, { name = "EyeGleam", color = seq({ hex("CFF6FF"), C.eye }), w0 = 4, w1 = 0.3, segs = 6, transp = NumberSequence.new({ NSK(0, 0.05), NSK(1, 1) }) })
			local b0 = attach(iris, "TrailA", (ecf * CF(-3, 1.2, 0)).Position + out * 1)
			local b1 = attach(iris, "TrailB", (ecf * CF(-3, -1.2, 0)).Position + out * 1)
			local tr = Instance.new("Trail")
			tr.Name = "EyeTrail"
			tr.Attachment0, tr.Attachment1 = b0, b1
			tr.Color = ColorSequence.new(C.eye)
			tr.Transparency = NumberSequence.new({ NSK(0, 0.1), NSK(1, 1) })
			tr.Lifetime = 0.8
			tr.LightEmission, tr.LightInfluence = 1, 0
			tr.FaceCamera = true
			tr.Parent = iris
		end
	end
	-- 金色头冠：头顶两侧一排金鳞甲贴着头皮往后掠（从中线往外压一层，顺头顶弧面），越往后越大、越翘（原画「头部结构」）
	local n = near and 7 or 4
	for k = 0, n - 1 do
		local u = k / (n - 1)
		local z = -70 + u * 78
		local topY = HEAD.top.c.Y + HEAD.top.s.Y / 2 * math.sqrt(math.max(0, 1 - ((z - HEAD.top.c.Z) / (HEAD.top.s.Z / 2)) ^ 2))
		if z < -40 then topY = math.max(topY, HEAD.snout.c.Y + HEAD.snout.s.Y / 2 * math.sqrt(math.max(0, 1 - ((z - HEAD.snout.c.Z) / (HEAD.snout.s.Z / 2)) ^ 2))) end
		for _, sx in ipairs({ -1, 1 }) do
			local a = V(sx * (1.5 + u * 3), topY + 0.5, z)
			local b = a + V(sx * (3 + u * 4), 1 + u * 3.5, 14 + u * 8)
			local w = 4.5 + u * 3
			local p = plate(h, "CrestPlate", a, b, V(sx, -0.45, 0), w, 0.8, C.gold, MET)
			p.Reflectance = 0.12
			if near then rod(h, "CrestEdge", a + V(0, 0.4, 0), b + V(0, 0.4, 0), 0.4, C.goldL, NEON) end
		end
	end
	-- 头冠最后一对长刃 + 发光尖
	for _, sx in ipairs({ -1, 1 }) do
		local a = V(sx * 8, 26, 4)
		local b = a + V(sx * 9, 14, 30)
		cyl(h, "CrestBlade", a, b, 2.4, C.gold, MET)
		pulse(ball(h, "CrestTip", 2.2, CF(b), C.goldL, NEON), 0, 0.35, 1.4)
	end
	-- 胸鳍：喉下两侧，3 片长羽组成的刃状鳍，金骨
	for _, sx in ipairs({ -1, 1 }) do
		local fin = mover(h, sx < 0 and "Fin_L" or "Fin_R", CF(sx * 19, -20, 4), "fin", sx)
		local fo = fin.WorldPivot
		local tipP = fo:PointToWorldSpace(V(sx * 18, -46, 56))
		cyl(fin, "FinBone", fo.Position, tipP, 2, C.gold, MET)
		local nf = near and 4 or 2
		for i = 0, nf - 1 do
			local d = (fo:VectorToWorldSpace(V(sx * (0.3 - i * 0.05), -0.62 + i * 0.1, 0.72 + i * 0.05))).Unit
			feather(fin, fo.Position + V(0, -i * 1.2, i * 3), d, 62 - i * 9, 13 - i, i % 2 == 0 and C.feather or C.featherL, sx, 70, near, "FinBlade")
		end
	end
	return h
end

------------------------------------------------------------------ 鲸身一节
local function buildSeg(root, i, near)
	local d = SEG0 + (i - 1) * SEG_GAP
	local r = RADII[i]
	local s = sub(root, "Seg_" .. i, CF(0, 0, d), d)
	local o = s.WorldPivot
	local galaxy = i == GALAXY_SEG
	local body = texEll(s, "Body", V(2 * r, 1.9 * r, SEG_L), o * CF(0, 0, 0), TEX.body)
	if galaxy then
		-- 12-03 会转的体内星云：两侧各一个半径 30 的透明星云球，星系画在球的赤道点（贴图 u = v = 0.5，对应 cf 的 +Y）周围，
		-- cf +Y 对准体侧法线。球绕这根轴转（pose 里 kind = "spin"）几何不变，看上去就是星系在体侧旋转。
		-- （不放在极点：极点处网格三角形挤成一圈，核心会糊。）
		-- 球心 / 法线按鲸身外轮廓拟合：星系中心离身体约 3.8 格，外圈贴近身体；星系半径 20 格，外圈用浅紫 / 浅蓝。
		-- 贴图透明底要零件 Transparency 非 0 才生效（为 0 时透明处渲染成黑色）。
		for _, sx in ipairs({ -1, 1 }) do
			local n = V(sx * 0.9829, 0.1381, 0.1219)
			local xv = V(0, 0, 1):Cross(n).Unit
			local rest = CFrame.fromMatrix(V(sx * -2.231, -0.314, -0.199), xv, n)
			local mv = mover(s, sx < 0 and "GalaxySpin_L" or "GalaxySpin_R", rest, "spin", sx)
			local gc = texEll(mv, "GalaxyCap", V(60, 60, 60), mv.WorldPivot, TEX.galaxyCap)
			gc.Transparency = 0.02
		end
	end
	-- 背鳍：Seg_3..10 背上一片金缘羽刃，往后掠
	if i >= 3 and i <= 10 then
		local k = (i - 3) / 7
		local a = o:PointToWorldSpace(V(0, r * 0.93, -3))
		local dir = o:VectorToWorldSpace(V(0, 0.55, 1)).Unit
		local len = 20 - k * 12
		local cf = CFrame.lookAt(a + dir * len / 2, a + dir * len) * ANG(0, 0, rad(90)) * ANG(0, rad(90), 0)
		decalBoard(s, "DorsalFin", cf, len, 6 - k * 3, TEX.feather, C.featherL)
		if near then rod(s, "DorsalEdge", a, a + dir * len * 0.95, 0.5, C.gold, NEON) end
	end
	if galaxy then
		-- 星系辉光：两侧各一团（粒子 + 光）
		for _, sx in ipairs({ -1, 1 }) do
			local th = rad(82)
			local hp = o:PointToWorldSpace(V(sx * sin(th) * r * 1.02, cos(th) * r * 0.95, 0))
			local g = part(s, "GalaxyGlow", V(1, 1, 1), CFrame.new(hp), C.pink)
			g.Transparency = 1
			if near then
				local l = Instance.new("PointLight")
				l.Color, l.Brightness, l.Range = C.pink, 1.1, 40 -- 太亮会把白腹染粉
				l.Parent = g
				emitter(g, { name = "GalaxyHalo", tex = SOFT, color = seq({ C.pink, C.violet }), rate = 2, life = { 1.6, 2.2 }, speed = { 0, 0 }, locked = true,
					size = NumberSequence.new({ NSK(0, 34), NSK(1, 46) }), transp = NumberSequence.new({ NSK(0, 1), NSK(0.4, 0.65), NSK(1, 1) }) })
				emitter(g, { name = "GalaxyMotes", tex = STAR, color = seq({ C.white, C.pink, C.violet }), rate = 6, life = { 1.2, 2 }, speed = { 1, 3 },
					size = NumberSequence.new({ NSK(0, 0), NSK(0.3, 2.4), NSK(1, 0) }) })
			end
		end
	end
	if near and i % 3 == 1 then
		emitter(body, { name = "BodyStars", tex = STAR, color = seq({ C.white, C.lav }), rate = 3, life = { 1.2, 2 }, speed = { 0.5, 1.5 },
			size = NumberSequence.new({ NSK(0, 0), NSK(0.4, 3), NSK(1, 0) }) })
	end
	return s, r
end

------------------------------------------------------------------ 鹏翼（Seg_2 背上；原画「翼部结构 · 能量膜 · 星纹流动」）
local function buildWing(seg, r, sx, near)
	local w = mover(seg, sx < 0 and "Wing_L" or "Wing_R", CF(sx * 9, r * 0.86, 0), "wing", sx)
	local o = w.WorldPivot
	local P = { o.Position, o:PointToWorldSpace(V(sx * 32, 28, 10)), o:PointToWorldSpace(V(sx * 66, 44, 46)), o:PointToWorldSpace(V(sx * 100, 52, 108)) }
	for i = 1, 3 do
		cyl(w, "WingBone", P[i], P[i + 1], 3.2 - i * 0.5, C.gold, MET)
		if near then rod(w, "WingEdge", P[i] + V(0, 1.5, 0), P[i + 1] + V(0, 1.5, 0), 0.8, C.goldL, NEON) end
		if i > 1 then ball(w, "WingJoint", 4.6 - i * 0.5, CF(P[i]), C.gold, MET) end
	end
	local tipBall = ball(w, "WingTip", 3.4, CF(P[4]), C.goldL, NEON)
	pulse(tipBall, 0, 0.5, 1.8)
	-- 星纹翼膜（贴图板）：贴在前缘骨后面，往身体方向收
	local back = o:VectorToWorldSpace(V(-sx * 0.35, -0.38, 1))
	for i = 1, 3 do
		local wd = ({ 38, 36, 26 })[i]
		local cf, len = plateCF(P[i], P[i + 1], back, wd)
		decalBoard(w, "Membrane", cf, len, wd, TEX.membrane, C.white, 0.05)
	end
	local dir = o:VectorToWorldSpace(V(sx * 0.12, -0.5, 1)).Unit
	-- 覆羽：贴着前缘一排短羽（深一点的蓝）
	local nc = near and 18 or 0
	for k = 0, nc - 1 do
		local u = (k + 0.5) / nc
		local si = u < 0.3 and 1 or (u < 0.65 and 2 or 3)
		local lu = si == 1 and u / 0.3 or (si == 2 and (u - 0.3) / 0.35 or (u - 0.65) / 0.35)
		feather(w, P[si]:Lerp(P[si + 1], lu) + V(0, -0.5, 0), dir, 18 - u * 5, 7, C.featherD, sx, 12, false, "Covert")
	end
	-- 飞羽三列：外段最长 → 中段 → 根部
	local rows = near and { { 3, 12, 56, 34, 11 }, { 2, 10, 46, 38, 11 }, { 1, 7, 34, 32, 10 } } or { { 3, 5, 54, 34, 14 }, { 2, 4, 44, 38, 14 } }
	for _, row in ipairs(rows) do
		local si, n, l0, l1, wd = row[1], row[2], row[3], row[4], row[5]
		for k = 0, n - 1 do
			local u = (k + 0.5) / n
			local len = si == 3 and l0 + (l1 - l0) * u or l0 - (l0 - l1) * u
			feather(w, P[si]:Lerp(P[si + 1], u), dir, len, wd, k % 2 == 0 and C.feather or C.featherL, sx, 22, near)
		end
	end
	if near then
		-- 星纹流光：kp_strand 流带沿翼面往翼尖流
		for i = 1, 3 do
			local a0 = attach(tipBall, "FlowA" .. i, P[i] + back * 14)
			local a1 = attach(tipBall, "FlowB" .. i, P[i + 1] + back * 14)
			beamX(a0, a1, { name = "WingFlow", color = seq({ C.white, C.lav, C.eye }), w0 = 18, w1 = 16, transp = NumberSequence.new(0.25),
				tex = TEX.strand, texMode = Enum.TextureMode.Wrap, texLen = 40, texSpeed = 0.35 })
		end
		emitter(tipBall, { name = "TipStars", tex = STAR, color = seq({ C.white, C.goldL }), rate = 8, life = { 0.8, 1.4 }, speed = { 1, 3 },
			size = NumberSequence.new({ NSK(0, 0), NSK(0.3, 3.5), NSK(1, 0) }) })
		emitter(w:FindFirstChild("WingEdge"), { name = "EdgeStars", tex = STAR, color = seq({ C.white, C.goldL, C.lav }), rate = 10, life = { 1, 1.8 }, speed = { 0.5, 2 },
			size = NumberSequence.new({ NSK(0, 0), NSK(0.3, 2.4), NSK(1, 0) }) })
	end
	return w
end

-- 腹下后鳍（Seg_6）：一对较小的刃状鳍
local function buildPelvic(seg, r, sx, near)
	local fin = mover(seg, sx < 0 and "Pelvic_L" or "Pelvic_R", CF(sx * r * 0.6, -r * 0.7, 0), "fin", sx)
	local fo = fin.WorldPivot
	local nf = near and 3 or 1
	for i = 0, nf - 1 do
		local d = fo:VectorToWorldSpace(V(sx * 0.3, -0.6 + i * 0.1, 0.75)).Unit
		feather(fin, fo.Position + V(0, 0, i * 2.5), d, 34 - i * 6, 9 - i, i % 2 == 0 and C.feather or C.featherL, sx, 70, near, "PelvicBlade")
	end
end

------------------------------------------------------------------ 尾柄 + 羽尾 + 星尘流带（原画「尾迹形态 · 引力流线 · 星尘轨迹」）
local function buildTail(root, near)
	local t = sub(root, "Tail", CF(0, 0, TAIL_D), TAIL_D)
	local o = t.WorldPivot
	texEll(t, "Stalk", V(9, 9, 54), o * CF(0, 0, 8), TEX.body)
	texEll(t, "StalkTip", V(5.5, 5.5, 36), o * CF(0, 0, 30), TEX.body)
	local fl = mover(t, "Fluke", CF(0, 0, 44), "fluke", 0)
	local fo = fl.WorldPivot
	local host = ball(fl, "FlukeRoot", 5, fo, C.backD)
	pulse(ball(fl, "FlukeGem", 3, fo * CF(0, 2.4, 0), C.pink, NEON), 0, 0.3, 1.5)
	-- 羽尾：中间 1 根 + 每边 3 根，扇形
	local blades = near and { { 0, 2, 56 }, { 10, 5, 50 }, { 20, 1, 44 }, { 28, -3, 32 } } or { { 0, 2, 56 }, { 20, 1, 44 } }
	local tips = {}
	for _, sx in ipairs({ -1, 1 }) do
		for bi, bt in ipairs(blades) do
			if bt[1] ~= 0 or sx == 1 then
				local tip = fo:PointToWorldSpace(V(sx * bt[1], bt[2], bt[3]))
				local len = (tip - fo.Position).Magnitude
				feather(fl, fo.Position, (tip - fo.Position).Unit, len, bi == 1 and 8 or 10, bi % 2 == 1 and C.featherL or C.feather, sx, 0, near, "FlukeBlade")
				table.insert(tips, { tip = tip, sx = bt[1] == 0 and 0 or sx, bi = bi })
			end
		end
	end
	if near then
		-- 星尘流带：从羽尾和尾柄拖出 10 条长长的弯曲流线（常驻），贴 kp_strand，往后流动
		local starts = {}
		for _, tp in ipairs(tips) do table.insert(starts, tp) end
		for k = 1, 3 do table.insert(starts, { tip = fo:PointToWorldSpace(V((k - 2) * 5, (k % 2 == 0) and 3 or -3, 4)), sx = k - 2, bi = 4 }) end
		for n, tp in ipairs(starts) do
			local dir = (tp.tip - fo.Position)
			dir = dir.Magnitude > 1 and dir.Unit or fo.LookVector * -1
			local far = tp.tip + (dir + fo:VectorToWorldSpace(V(0, 0, 1))).Unit * (90 + (n % 4) * 22) + V(tp.sx * 14, (n % 2 == 0 and 10 or -10), 0)
			local a0 = attach(host, "StreamA" .. n, tp.tip)
			local a1 = attach(host, "StreamB" .. n, far)
			local col = (n % 3 == 0) and seq({ C.pink, C.violet, C.blue }) or seq({ C.lav, C.blue, C.violet })
			local cs = (n % 2 == 0 and 1 or -1) * (12 + (n % 3) * 6)
			beamX(a0, a1, { name = "StreamGlow", color = col, w0 = 12, w1 = 3, c0 = cs, c1 = -cs * 0.8, transp = NumberSequence.new({ NSK(0, 0.45), NSK(1, 1) }) })
			beamX(a0, a1, { name = "StreamStrand", color = seq({ C.white, C.lav }), w0 = 10, w1 = 3, c0 = cs, c1 = -cs * 0.8,
				transp = NumberSequence.new({ NSK(0, 0), NSK(0.7, 0.3), NSK(1, 1) }), tex = TEX.strand, texMode = Enum.TextureMode.Wrap, texLen = 50, texSpeed = -0.4 })
			if n <= #tips then
				local b0 = attach(host, "TrailA" .. n, tp.tip + V(0, 2.5, 0))
				local b1 = attach(host, "TrailB" .. n, tp.tip - V(0, 2.5, 0))
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = b0, b1
				tr.Color = col
				tr.Transparency = NumberSequence.new({ NSK(0, 0.35), NSK(1, 1) })
				tr.Lifetime = 2.6
				tr.LightEmission, tr.LightInfluence = 1, 0
				tr.FaceCamera = true
				tr.WidthScale = NumberSequence.new({ NSK(0, 1), NSK(1, 3) })
				tr.Texture = TEX.strand
				tr.TextureMode = Enum.TextureMode.Stretch
				tr.Parent = host
			end
		end
		emitter(host, { name = "TailDust", tex = STAR, color = seq({ C.white, C.lav, C.pink }), rate = 24, life = { 1.5, 2.8 }, speed = { 2, 6 },
			size = NumberSequence.new({ NSK(0, 0), NSK(0.3, 2.8), NSK(1, 0) }) })
		emitter(t:FindFirstChild("Stalk"), { name = "StalkStars", tex = STAR, color = seq({ C.white, C.lav }), rate = 6, life = { 1, 1.6 }, speed = { 0.5, 1.5 },
			size = NumberSequence.new({ NSK(0, 0), NSK(0.4, 2), NSK(1, 0) }) })
	end
	return t
end

------------------------------------------------------------------ 入口
function KP.build(opts)
	opts = opts or {}
	local near = opts.lod ~= "far"
	local root = Instance.new("Model")
	root.Name = "StarKun"
	root:SetAttribute("Lod", near and "near" or "far")
	root:SetAttribute("Kit", "KunPeng")
	buildHead(root, near)
	for i = 1, SEG_N do
		local s, r = buildSeg(root, i, near)
		if i == 2 then
			buildWing(s, r, -1, near)
			buildWing(s, r, 1, near)
		elseif i == 6 then
			buildPelvic(s, r, -1, near)
			buildPelvic(s, r, 1, near)
		end
	end
	buildTail(root, near)
	if not near then
		local hp = root.Seg_3:FindFirstChild("Body")
		emitter(hp, { name = "FarGlow", tex = SOFT, color = seq({ C.lav, C.violet }), rate = 1, life = { 2, 3 }, speed = { 0, 0 }, locked = true,
			size = NumberSequence.new({ NSK(0, 120), NSK(1, 140) }), transp = NumberSequence.new({ NSK(0, 1), NSK(0.4, 0.8), NSK(1, 1) }) })
	end
	root.PrimaryPart = root.Head:FindFirstChild("HeadTop")
	root.WorldPivot = CF()
	local s = opts.scale or 1
	if s ~= 1 then
		root:ScaleTo(s)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("Model") then
				local off = d:GetAttribute("Offset")
				if off then d:SetAttribute("Offset", off * s) end
				local rest = d:GetAttribute("Rest")
				if rest then d:SetAttribute("Rest", (rest - rest.Position) + rest.Position * s) end
			end
		end
	end
	root:SetAttribute("Scale", s)
	return root
end

------------------------------------------------------------------ 摆位 / 动画
local cache = setmetatable({}, { __mode = "k" })
local function rig(kun)
	local r = cache[kun]
	if r then return r end
	r = { segs = {}, movers = {} }
	for _, ch in ipairs(kun:GetChildren()) do
		if ch:IsA("Model") and ch:GetAttribute("Offset") then table.insert(r.segs, ch) end
	end
	for _, d in ipairs(kun:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("Flap") then table.insert(r.movers, d) end
	end
	cache[kun] = r
	return r
end

function KP.pose(kun, sample, t)
	local r = rig(kun)
	for _, s in ipairs(r.segs) do s:PivotTo(sample(s:GetAttribute("Offset"))) end
	for _, m in ipairs(r.movers) do
		local kind, side = m:GetAttribute("Flap"), m:GetAttribute("Side")
		local rot
		if kind == "wing" then
			rot = ANG(0, 0, -side * (0.24 * sin(t * 0.9) + 0.04))
		elseif kind == "fin" then
			rot = ANG(0.18 * sin(t * 1.2 + side), 0, side * 0.08 * sin(t * 1.2))
		elseif kind == "fluke" then
			rot = ANG(0.28 * sin(t * 1.5 - 1.2), 0, 0)
		elseif kind == "spin" then
			rot = ANG(0, -side * t * 0.35, 0) -- 体内星云绕体侧法线（本地 Y）慢转
		else
			rot = CF()
		end
		m:PivotTo(m.Parent:GetPivot() * m:GetAttribute("Rest") * rot)
	end
end

function KP.wave(base, t, amp)
	amp = amp or 10
	local function p(d)
		local k = 0.2 + d / 300
		return base:PointToWorldSpace(V(sin(t * 1.1 - d / 70) * amp * k, sin(t * 0.8 - d / 90) * amp * 0.45 * k, d))
	end
	return function(d)
		local here = p(d)
		local fwd = p(d - 3) - p(d + 3)
		return CFrame.lookAt(here, here + fwd, base.UpVector)
	end
end

return KP
