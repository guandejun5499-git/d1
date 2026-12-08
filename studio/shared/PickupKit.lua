--[[
	PickupKit · M8 拾取物 3 种（美术，12-03，按原画 A-E4「拾取物」栏）→ ReplicatedStorage.OrbitShared.PickupKit
	星鲲巡游（F7）身后撒的光球，以及光球里掉出的幸运药水 / 鲲鳞；也用作 UI 图标（ViewportFrame）。
	12-03 v2「高度还原原画」：币面、四叶草、鲲鳞正面改用自画贴图（art/textures/src/make_pickups.py，
	ID 在 TEX 和 art/textures/asset_ids.json），光晕改成 BillboardGui 柔光（和原画一样是一团圆形柔光），
	药水外轮廓用 Highlight 白描边。

	PK.IDS = { "orb", "potion", "scale" }
	  orb    光球：一枚金币（正反面币面贴图 + 金色币边，缓慢自转），外面一团金色柔光 + 星火
	  potion 幸运药水：灰青半透明圆底烧瓶 + 下半瓶绿色发光药水（平液面）+ 棕色软木塞，正面四叶草贴图，
	         左上竖条高光，白色描边，绿色柔光 + 上升气泡
	  scale  鲲鳞：上圆下尖的鳞片，正反面贴图（左上浅蓝 → 淡紫 → 右下粉，竖脉 + 弧线 + 右上四角星），
	         中间叠几层白色剪影做出白色厚边，紫色柔光
	PK.build(id, opts) → Model "Pickup_<id>"
	  opts.scale：整体缩放（默认 1，光球直径 6 格）；opts.fx = false 时不加粒子和灯（图标、远处用）
	  WorldPivot = 中心，正面朝 −Z。属性 PickupId。
	  子件 Hit：透明球（CanQuery = true），给 F7 点击 / 射线用，直径约 1.5 倍外形。
	PK.animate(m, cf, t)：摆在 cf 处，自转 + 上下浮动（每帧调用；光球只转里面的金币）
	PK.setTaken(m)：变灰、熄灯、停粒子（光球被别人抢走时用，F7 再做淡出）
	PK.viewport(id, px) → ViewportFrame（px × px），里面放一个不带特效的拾取物并摆好相机，给 UI 图标用
	PK.COLOR = 每种的主色（光晕、UI 用）
]]
local PK = {}
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local hex = Color3.fromHex
local rad, sin = math.rad, math.sin
local NEON, SMOOTH, METAL, WOOD = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Wood
local NSK = NumberSequenceKeypoint.new
local STAR = "rbxasset://textures/glow.png"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local TEX = {
	coin = "rbxassetid://121128587412676",
	clover = "rbxassetid://111098248929834",
	scale = "rbxassetid://117176598458442",
	scaleRim = "rbxassetid://74698643487167",
}

PK.IDS = { "orb", "potion", "scale" }
PK.COLOR = { orb = hex("FFD36A"), potion = hex("49E27F"), scale = hex("D9A6FF") }

-- 所有尺寸、位置都按 k 缩放（局部坐标，相对 WorldPivot）
local function part(m, name, size, lcf, color, mat, shape)
	local k = m:GetAttribute("K")
	local p = Instance.new("Part")
	p.Name, p.Color = name, color
	p.Size = size * k
	p.Material = mat or SMOOTH
	if shape then p.Shape = shape end
	p.CFrame = m.WorldPivot * (lcf - lcf.Position + lcf.Position * k)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local function ball(m, name, d, lcf, color, mat)
	return part(m, name, V(d, d, d), lcf, color, mat, Enum.PartType.Ball)
end
local function ell(m, name, size, lcf, color, mat)
	local p = part(m, name, size, lcf, color, mat)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end
-- 圆柱：轴沿局部 axis（"x" / "y" / "z"），长 len、直径 d
local function cyl(m, name, len, d, lcf, axis, color, mat)
	local rot = axis == "y" and ANG(0, 0, rad(90)) or axis == "z" and ANG(0, rad(90), 0) or CF()
	return part(m, name, V(len, d, d), lcf * rot, color, mat, Enum.PartType.Cylinder)
end
local function emitter(p, o)
	local k = p.Parent:GetAttribute("K")
	local pe = Instance.new("ParticleEmitter")
	pe.Name = o.name
	pe.Texture = o.tex
	pe.Color = typeof(o.color) == "ColorSequence" and o.color or ColorSequence.new(o.color)
	pe.LightEmission, pe.LightInfluence = 1, 0
	pe.Rate = o.rate
	pe.Lifetime = NumberRange.new(o.life[1], o.life[2])
	pe.Speed = NumberRange.new(o.speed[1] * k, o.speed[2] * k)
	pe.SpreadAngle = o.spread or Vector2.new(180, 180)
	pe.Acceleration = (o.acc or V(0, 0, 0)) * k
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-40, 40)
	local kp = {}
	for _, s in ipairs(o.size) do kp[#kp + 1] = NSK(s[1], s[2] * k) end
	pe.Size = NumberSequence.new(kp)
	pe.Transparency = o.transp or NumberSequence.new({ NSK(0, 0.2), NSK(1, 1) })
	pe.LockedToPart = o.locked or false
	pe.Parent = p
	return pe
end
local function light(p, color, b, r)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range = color, b, r * p.Parent:GetAttribute("K")
	l.Shadows = false
	l.Parent = p
	return l
end
-- 原画里的圆形柔光：BillboardGui 上 24 层同心圆叠出中间亮、边缘淡的柔光，染成主色（直径 size 格，随 K 缩放）
-- （引擎的 BackgroundGlow.png 在 BillboardGui 里几乎看不见，所以用圆角 Frame 叠）
local function glow(p, color, size, alpha)
	local k = p.Parent:GetAttribute("K")
	local bb = Instance.new("BillboardGui")
	bb.Name = "Glow"
	bb.Size = UDim2.fromScale(size * k, size * k)
	bb.LightInfluence = 0
	bb.Brightness = 1.4
	bb.MaxDistance = 400 * k
	bb.Parent = p
	local N = 24
	for i = 1, N do
		local f = Instance.new("Frame")
		f.Name = "Ring" .. i
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		local r = 1 - (i - 1) / N * 0.85
		f.Size = UDim2.fromScale(r, r)
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - (alpha or 0.035)
		f.BorderSizePixel = 0
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
		f.Parent = bb
	end
	return bb
end
-- 贴图板：薄透明板，正面（−Z）和 / 或背面贴同一张透明底贴图
local function card(m, name, w, h, lcf, tex, faces)
	local p = part(m, name, V(w, h, 0.04), lcf, hex("FFFFFF"))
	p.Transparency = 1
	for _, f in ipairs(faces) do
		local d = Instance.new("Decal")
		d.Texture = tex
		d.Face = f
		d.Parent = p
	end
	return p
end
local FRONT, BACK = Enum.NormalId.Front, Enum.NormalId.Back

------------------------------------------------------------------ 光球
local GOLD, GOLD_D = hex("FFC83A"), hex("D9981C")
local function buildOrb(m, fx)
	-- 金币（子 Model Coin，animate 时单独转）：金色币边圆柱 + 正反两面币面贴图（奶白外圈、渐变金面、深色内圈线）
	local coin = Instance.new("Model")
	coin.Name = "Coin"
	coin.WorldPivot = m.WorldPivot
	coin:SetAttribute("K", m:GetAttribute("K"))
	coin.Parent = m
	cyl(coin, "CoinEdge", 0.5, 3.92, CF(), "z", GOLD_D, METAL)
	card(coin, "CoinFront", 4, 4, CF(0, 0, -0.27), TEX.coin, { FRONT })
	card(coin, "CoinBack", 4, 4, CF(0, 0, 0.27), TEX.coin, { BACK })
	-- 看不见的光壳：挂灯、柔光、星火（原画里金币外面只有一团柔光，没有球壳）
	local shell = ball(m, "Shell", 6, CF(), hex("FFC24A"), NEON)
	shell.Transparency = 1
	if fx then
		light(shell, GOLD, 0.6, 16)
		glow(shell, hex("FFC94F"), 10.5, 0.035)
		emitter(shell, { name = "Sparks", tex = STAR, color = ColorSequence.new(hex("FFF3C4"), GOLD), rate = 5, life = { 0.6, 1.1 }, speed = { 1, 2.5 },
			size = { { 0, 0 }, { 0.3, 1.2 }, { 1, 0 } } })
	end
	return 6
end

------------------------------------------------------------------ 幸运药水
local function buildPotion(m, fx)
	local GLASSC, LIQ, LIQ_L = hex("86AAA4"), hex("1FAE48"), hex("6FEA8F")
	-- 圆底烧瓶：灰青半透明瓶身（不用 Glass：Glass 后面的半透明零件会整个看不见），药水不透明发光、占下半瓶、液面是平的
	local body = ball(m, "Flask", 4.6, CF(0, -0.6, 0), GLASSC, SMOOTH)
	body.Transparency = 0.5
	body.Reflectance = 0.15
	local liq = ell(m, "Liquid", V(4.15, 2.8, 4.15), CF(0, -1.5, 0), LIQ, NEON)
	local neck = cyl(m, "Neck", 1.8, 1.4, CF(0, 2.2, 0), "y", GLASSC, SMOOTH)
	neck.Transparency = 0.45
	neck.Reflectance = 0.15
	cyl(m, "Cork", 0.8, 1.75, CF(0, 3.45, 0), "y", hex("8E5E45"), WOOD)
	-- 正面四叶草（贴图板，贴在药水那段瓶身正面外侧）
	card(m, "Clover", 1.55, 1.55, CF(0, -1.25, -2.27), TEX.clover, { FRONT })
	-- 左上竖条高光（正面看过去的左边是局部 +X）
	ell(m, "Glint", V(0.42, 1.25, 0.2), CF(1.3, 0.35, -1.75) * ANG(0, rad(35), 0), hex("FFFFFF"), NEON).Transparency = 0.35
	-- 原画的白色描边
	local hl = Instance.new("Highlight")
	hl.Name = "Outline"
	hl.FillTransparency = 1
	hl.OutlineColor = hex("FFFFFF")
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = m
	if fx then
		light(liq, LIQ, 0.8, 14)
		glow(liq, hex("2FD46A"), 10, 0.03)
		emitter(liq, { name = "Bubbles", tex = STAR, color = ColorSequence.new(hex("E9FFF0"), LIQ_L), rate = 6, life = { 0.8, 1.4 }, speed = { 1, 2 },
			spread = Vector2.new(25, 25), acc = V(0, 2, 0), size = { { 0, 0.5 }, { 1, 0 } } })
	end
	return 6
end

------------------------------------------------------------------ 鲲鳞
local function buildScale(m, fx)
	local PINK, LAV, BLUE = hex("FF78C8"), hex("C9A0FF"), hex("AFC6FF")
	-- 贴图板叠层：最前 / 最后一层是鳞片正面贴图，中间 5 层白色剪影，斜着看就是一圈白色厚边
	-- 贴图 5.6 × 5.6，鳞片本身约 4.1 宽、5.4 高
	local W, N, T = 5.6, 7, 0.6
	local core
	for i = 0, N - 1 do
		local z = -T / 2 + T * i / (N - 1)
		if i == 0 then
			core = card(m, "ScaleFront", W, W, CF(0, 0, z), TEX.scale, { FRONT })
		elseif i == N - 1 then
			card(m, "ScaleBack", W, W, CF(0, 0, z), TEX.scale, { BACK })
		else
			card(m, "ScaleRim", W, W, CF(0, 0, z), TEX.scaleRim, { FRONT, BACK })
		end
	end
	if fx then
		light(core, LAV, 0.6, 14)
		glow(core, hex("8E4FD8"), 10, 0.035)
		emitter(core, { name = "Sparks", tex = STAR, color = ColorSequence.new(hex("FFFFFF"), PINK), rate = 5, life = { 0.6, 1.1 }, speed = { 0.8, 2 },
			size = { { 0, 0 }, { 0.3, 1 }, { 1, 0 } } })
		emitter(core, { name = "Shimmer", tex = SPARK, color = ColorSequence.new(PINK, BLUE), rate = 4, life = { 0.8, 1.2 }, speed = { 0, 0.5 },
			size = { { 0, 0.6 }, { 1, 0 } } })
	end
	return 6
end

local BUILD = { orb = buildOrb, potion = buildPotion, scale = buildScale }

function PK.build(id, opts)
	opts = opts or {}
	local k = opts.scale or 1
	local m = Instance.new("Model")
	m.Name = "Pickup_" .. id
	m.WorldPivot = CF()
	m:SetAttribute("K", k)
	m:SetAttribute("PickupId", id)
	local size = BUILD[id](m, opts.fx ~= false)
	local hit = ball(m, "Hit", size * 1.5, CF(), hex("FFFFFF"))
	hit.Transparency = 1
	hit.CanQuery = true
	return m
end

function PK.animate(m, cf, t)
	local k = m:GetAttribute("K") or 1
	local bob = CF(0, sin(t * 2) * 0.35 * k, 0)
	if m:GetAttribute("PickupId") == "orb" then
		m:PivotTo(cf * bob)
		local coin = m:FindFirstChild("Coin")
		if coin then coin:PivotTo(cf * bob * ANG(0, t * 1.6, 0)) end
	else
		m:PivotTo(cf * bob * ANG(0, t * 1.2, 0))
	end
end

function PK.setTaken(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Hit" then
			local h, s, v = d.Color:ToHSV()
			d.Color = Color3.fromHSV(h, s * 0.08, v * 0.55)
			if d.Material == Enum.Material.Neon then d.Material = SMOOTH end
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = false
		elseif d:IsA("PointLight") or d:IsA("BillboardGui") or d:IsA("Highlight") then
			d.Enabled = false
		elseif d:IsA("Decal") then
			d.Color3 = Color3.fromRGB(105, 105, 112)
		end
	end
	m:SetAttribute("Taken", true)
end

function PK.viewport(id, px)
	local vf = Instance.new("ViewportFrame")
	vf.Name = "Icon_" .. id
	vf.Size = UDim2.fromOffset(px or 100, px or 100)
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(200, 200, 210)
	vf.LightColor = Color3.fromRGB(255, 255, 255)
	vf.LightDirection = V(-1, -1, -2)
	local m = PK.build(id, { fx = false })
	m:PivotTo(CF() * ANG(0, rad(id == "orb" and 0 or -12), 0))
	m.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(V(0, 0.3, -15), V(0, 0.1, 0))
	cam.Parent = vf
	vf.CurrentCamera = cam
	return vf
end

return PK
