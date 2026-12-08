--[[
	RocketKit · 运行时火箭（ReplicatedStorage.OrbitShared.RocketKit）
	服务器和客户端都能调用：按部件组合实时生成火箭、挂尾焰、切换飞行放大。
	K.build(eq, homeColor, cf, parent)：eq = { nose, tank, engine, fins, deco? }（档次 1–3）；
	  cf = 发动机底面中心（WorldPivot），火箭全部不碰撞；自带尾焰（默认熄火）。
	K.setFlame(rocket, { power, mode, rainbow })：
	  power 0 熄火 / 0.2–1 点火蓄力与正常飞行 / 1.8 轨道狂热；
	  mode "flight"（默认）| "launch"（离台，加烟）| "retro"（返航反推：火焰短、带烟）；
	  rainbow = true：超级发射 / 狂热的彩虹尾焰（11-24 加强：加长 1.5 倍、白色辉光外焰 + 纯白核心、
	  6 片彩虹焰瓣、4 道彩虹激波环、喷口辉光、彩虹星火、彩虹拖尾；颜色由客户端 RainbowFX 流动）。
	尾焰三色：基础 橙 / 涡轮 蓝 / 等离子 紫（Web Demo FLAME_COL）。
	K.setScale(rocket, s)：飞行中放大（Roblox 定为 1.5）；尾焰会按当前缩放重算。
	K.setWings(rocket, folded, dur?)：太阳翼（第 4 档燃料舱的 SolarWing）折起 / 展开（12-04 A1）。
	  回收接住时折起再合支架，离台时展开；组装舱、台上待发射、图鉴 / 卡片保持展开（建出来就是展开的）。
	  folded = true / false（或 0–1），dur 秒（默认 0 = 立刻）；只动客户端本地，多次调用以最后一次为准。
	K.hasWings(rocket) / K.wingsFolded(rocket)：有没有太阳翼 / 现在是不是折起（折到一半以上算折起）。
	整箭的四个部位是直接子 Model：Nose / Tank / Engine / Fins（尾翼挂在燃料舱底部）；用 rocket:FindFirstChild("Tank") 取，不要递归找。
	K.part(slot, tier, homeColor) → Model（12-07 W1，Build Rocket 卡片的 ViewportFrame 用）：单独一个部位的实物，
	  slot = "nose" | "tank" | "engine" | "fins"，tier 1–5；直立、朝向和整箭相同；轴心 = 包围盒中心；
	  不带尾焰、粒子、光源、Billboard，也去掉全部 CollectionService 标签（不会被客户端的自转 / 脉动脚本抓到）；
	  燃料舱带家园色带（homeColor 不给用自家绿）；尾翼带一段石墨芯柱，不然四片翼是散的。属性 Slot / Tier。
	K.stripFX(inst)：去掉尾焰、粒子、光源、Beam / Trail、Billboard / Surface 文字和全部标签（ViewportFrame 里用）。
	K.silhouette(inst, color?, transparency?)：整体刷成剪影（默认近黑 141826、SmoothPlastic、去贴图），空槽用。
]]

local B = require(script.Parent.BuildLib)
local hex = B.hex
local V = Vector3.new
local NEON = Enum.Material.Neon
local CS = game:GetService("CollectionService")

local K = {}
K.FLIGHT_SCALE = 1.5
K.FLAME = {
	{ outer = hex("FF8A1F"), inner = hex("FFE36B") },
	{ outer = hex("2F9BFF"), inner = hex("D9F3FF") },
	{ outer = hex("B14DFF"), inner = hex("FFD7FF") },
	{ outer = hex("E05CFF"), inner = hex("FFE0FF") },
	{ outer = hex("FFB347"), inner = hex("FFF4C2") },
}
K.RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("FF5E7A")),
	ColorSequenceKeypoint.new(0.2, hex("FFCC33")),
	ColorSequenceKeypoint.new(0.4, hex("3BD85C")),
	ColorSequenceKeypoint.new(0.6, hex("2FD3C8")),
	ColorSequenceKeypoint.new(0.8, hex("3EA0FF")),
	ColorSequenceKeypoint.new(1, hex("A46BFF")),
})
K.RAINBOW_LEN = 1.5 -- 彩虹尾焰额外加长
K.RAINBOW_HUES = { hex("FF5E7A"), hex("FFB33D"), hex("FFE14D"), hex("3BD85C"), hex("3EA0FF"), hex("A46BFF") }
local OUTER = { d = 3.0, h = 4.5 }
local INNER = { d = 1.7, h = 2.8 }
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"

local function emitter(name, parent)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Enabled = false
	pe.Parent = parent
	return pe
end

function K.addFlame(rocket, tier)
	local old = rocket:FindFirstChild("Flame")
	if old then old:Destroy() end
	local pivot = rocket:GetPivot()
	local f = B.model("Flame", rocket)
	f:SetAttribute("Tier", tier)
	local anchor = B.part({ Name = "FlameAnchor", Size = V(0.4, 0.2, 0.4), CFrame = pivot, Transparency = 1, CastShadow = false }, f)
	local down = pivot * CFrame.Angles(math.pi, 0, 0)
	B.cone(OUTER.d, OUTER.h, down, { Name = "FlameOuter", Color = K.FLAME[tier].outer, Material = NEON, Transparency = 1, CastShadow = false }, f)
	B.cone(INNER.d, INNER.h, down * CFrame.new(0, 0.05, 0), { Name = "FlameInner", Color = K.FLAME[tier].inner, Material = NEON, Transparency = 1, CastShadow = false }, f)

	local ex = emitter("Exhaust", anchor)
	ex.Texture = FIRE_TEX
	ex.LightEmission = 0.9
	ex.LightInfluence = 0
	ex.Lifetime = NumberRange.new(0.22, 0.4)
	ex.SpreadAngle = Vector2.new(9, 9)
	ex.RotSpeed = NumberRange.new(-120, 120)
	ex.Rotation = NumberRange.new(0, 360)
	ex.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })

	local sm = emitter("Smoke", anchor)
	sm.Texture = SMOKE_TEX
	sm.Color = ColorSequence.new(hex("CFCBE0"), hex("6E6A86"))
	sm.LightEmission = 0
	sm.LightInfluence = 0.6
	sm.Lifetime = NumberRange.new(1.2, 2.0)
	sm.SpreadAngle = Vector2.new(28, 28)
	sm.Drag = 2
	sm.RotSpeed = NumberRange.new(-40, 40)
	sm.Rotation = NumberRange.new(0, 360)
	sm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })

	B.decoAll(f)
	K.setFlame(rocket, { power = 0 })
	return f
end

function K.build(eq, homeColor, cf, parent)
	local r = B.rocket(eq, homeColor, cf, nil)
	r.WorldPivot = cf
	B.decoAll(r)
	K.addFlame(r, eq.engine)
	r:SetAttribute("Runtime", true)
	r.Parent = parent
	return r
end

local function setTag(inst, tag, on)
	if on then CS:AddTag(inst, tag) else CS:RemoveTag(inst, tag) end
end

-- 彩虹附加件（彩虹点火时建一次，之后 setFlame 只原地改尺寸 / 位置，不重建，避免拖尾和星火每次被重置）：
--   6 片彩虹焰瓣绕轴一圈、略向外张（客户端 RainbowFX 让颜色沿圈流动）；
--   4 道彩虹激波环沿火焰排开（越往下越小）；喷口白色辉光球；彩虹星火粒子；
--   彩虹拖尾（Trail，火箭移动时才拉出来，飞行 / 狂热时可见）。
local SHOCK_FRACS = { 0.18, 0.38, 0.58, 0.78 }

function K.rainbowExtras(f, anchorCF)
	local x = B.model("RainbowExtras", f)
	local ra = B.part({ Name = "RainbowAnchor", Size = V(0.2, 0.2, 0.2), CFrame = anchorCF, Transparency = 1, CastShadow = false }, x)
	B.deco(ra)
	for k = 0, 5 do
		local p = B.cone(1, 1, anchorCF, { Name = "RainbowPetal" .. k, Color = K.RAINBOW_HUES[k + 1], Material = NEON, Transparency = 0.08, CastShadow = false }, x)
		B.deco(p)
		p:SetAttribute("RainbowOffset", k / 6)
		p:SetAttribute("PulseBase", 0.06)
		p:SetAttribute("PulseAmp", 0.2)
		p:SetAttribute("PulseSpeed", 18)
		CS:AddTag(p, "RainbowFX")
		CS:AddTag(p, "PulseFX")
	end
	for i in ipairs(SHOCK_FRACS) do
		local ad = Instance.new("CylinderHandleAdornment")
		ad.Name = "ShockRing" .. i
		ad.Adornee = ra
		ad.Color3 = K.RAINBOW_HUES[(i * 2 - 2) % 6 + 1]
		ad.Transparency = 0.1
		ad.AlwaysOnTop = false
		ad.ZIndex = 0
		ad:SetAttribute("RainbowOffset", i * 0.22)
		CS:AddTag(ad, "RainbowFX")
		ad.Parent = ra
	end
	local glow = Instance.new("SphereHandleAdornment")
	glow.Name = "NozzleGlow"
	glow.Adornee = ra
	glow.Color3 = Color3.new(1, 1, 1)
	glow.Transparency = 0.78
	glow.AlwaysOnTop = false
	glow.ZIndex = 0
	glow.Parent = ra

	local sp = Instance.new("ParticleEmitter")
	sp.Name = "RainbowSparks"
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.EmissionDirection = Enum.NormalId.Bottom
	sp.Color = K.RAINBOW
	sp.LightEmission = 1
	sp.LightInfluence = 0
	sp.Rate = 80
	sp.Lifetime = NumberRange.new(0.6, 1.2)
	sp.SpreadAngle = Vector2.new(35, 35)
	sp.Drag = 2
	sp.Rotation = NumberRange.new(0, 360)
	sp.RotSpeed = NumberRange.new(-180, 180)
	sp.Parent = ra

	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "TrailL", "TrailR"
	a0.Parent, a1.Parent = ra, ra
	local tr = Instance.new("Trail")
	tr.Name = "RainbowTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = K.RAINBOW
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.Lifetime = 1.0
	tr.FaceCamera = true
	tr.MinLength = 0.05
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	tr.Parent = ra
	return x
end

-- 按当前火焰长度 / 宽度 / 缩放原地摆放彩虹附加件（每次 setFlame 调用，只改属性）
function K.layoutRainbow(x, anchorCF, down, len, wid, s)
	local ra = x:FindFirstChild("RainbowAnchor")
	ra.CFrame = anchorCF
	local Lh = OUTER.h * len * s
	for k = 0, 5 do
		local p = x:FindFirstChild("RainbowPetal" .. k)
		local h = Lh * (k % 2 == 0 and 1 or 0.86)
		local cf = down * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0.7 * wid * s, 0, 0) * CFrame.Angles(0, 0, math.rad(-7))
		p.Size = V(1.5 * wid * s, h, 1.5 * wid * s)
		p.CFrame = cf * CFrame.new(0, h / 2, 0)
	end
	local outerR = OUTER.d * 0.5 * wid * 1.3 * s
	for i, frac in ipairs(SHOCK_FRACS) do
		local ad = ra:FindFirstChild("ShockRing" .. i)
		local r = outerR * (1 - 0.925 * frac) + 0.3 * s
		ad.Radius = r
		ad.InnerRadius = math.max(0, r - 0.3 * s)
		ad.Height = 0.2 * s
		ad.CFrame = CFrame.new(0, -Lh * frac, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	end
	local glow = ra:FindFirstChild("NozzleGlow")
	glow.Radius = 1.9 * wid * s
	glow.CFrame = CFrame.new(0, -0.4 * s, 0)
	local sp = ra:FindFirstChild("RainbowSparks")
	sp.Speed = NumberRange.new(12 * s, 26 * s)
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * s), NumberSequenceKeypoint.new(1, 0) })
	ra:FindFirstChild("TrailL").Position = V(-1.4 * wid * s, -0.3 * s, 0)
	ra:FindFirstChild("TrailR").Position = V(1.4 * wid * s, -0.3 * s, 0)
end

function K.setFlame(rocket, o)
	local f = rocket:FindFirstChild("Flame")
	if not f then return end
	o = o or {}
	local power = o.power or 1
	local mode = o.mode or "flight"
	local rainbow = o.rainbow == true
	local tier = f:GetAttribute("Tier") or 1
	local s = rocket:GetScale()
	local on = power > 0.01
	local anchor = f:FindFirstChild("FlameAnchor")
	local pivot = anchor.CFrame
	local down = pivot * CFrame.Angles(math.pi, 0, 0)
	-- 彩虹尾焰（11-24 用户要求更夸张）：整体加长 1.5 倍、加宽，外焰变成大块白色辉光，核心纯白
	local len = power * (mode == "retro" and 0.55 or 1) * (rainbow and K.RAINBOW_LEN or 1)
	local wid = math.clamp(0.7 + 0.3 * power, 0.6, 1.35) * (rainbow and 1.1 or 1)

	for _, spec in ipairs({ { "FlameOuter", OUTER, 0.35, "outer" }, { "FlameInner", INNER, 0.1, "inner" } }) do
		local p = f:FindFirstChild(spec[1])
		local outer = spec[4] == "outer"
		local h = math.max(0.05, spec[2].h * len * s * ((rainbow and not outer) and 0.6 or 1)) -- 彩虹时白色核心缩短，露出焰瓣颜色
		local d = spec[2].d * wid * s * ((rainbow and outer) and 1.3 or 1)
		local tr = rainbow and (outer and 0.88 or 0.05) or spec[3]
		p.Size = V(d, h, d)
		p.CFrame = down * CFrame.new(0, h / 2, 0)
		p.Transparency = on and tr or 1
		p.Color = rainbow and (outer and hex("FFF6E0") or Color3.new(1, 1, 1)) or K.FLAME[tier][spec[4]]
		setTag(p, "RainbowFX", false) -- 彩虹色交给下面的焰瓣
		-- 焰锥轻微闪烁（客户端 PulseFX：透明度呼吸）
		p:SetAttribute("PulseBase", tr)
		p:SetAttribute("PulseAmp", math.min(0.18, 1 - tr)) -- 呼吸峰值不超过透明度 1，否则外焰会周期性整段消失
		p:SetAttribute("PulseSpeed", 22)
		setTag(p, "PulseFX", on)
	end
	local extras = f:FindFirstChild("RainbowExtras")
	if on and rainbow then
		extras = extras or K.rainbowExtras(f, anchor.CFrame)
		K.layoutRainbow(extras, anchor.CFrame, down, len, wid, s)
	elseif extras then
		extras:Destroy()
	end

	local col = K.FLAME[tier]
	local ex = anchor:FindFirstChild("Exhaust")
	ex.Enabled = on
	ex.Color = rainbow and K.RAINBOW or ColorSequence.new({
		ColorSequenceKeypoint.new(0, col.inner),
		ColorSequenceKeypoint.new(0.4, col.outer),
		ColorSequenceKeypoint.new(1, hex("2A2440")),
	})
	ex.Rate = rainbow and 160 or (40 + 50 * power)
	ex.Speed = NumberRange.new(16 * len * s, 26 * len * s)
	ex.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, (rainbow and 1.8 or 1.3) * wid * s),
		NumberSequenceKeypoint.new(1, (rainbow and 6 or 3.2) * wid * s),
	})
	ex.Lifetime = rainbow and NumberRange.new(0.4, 0.9) or NumberRange.new(0.22, 0.4)
	ex.LightEmission = rainbow and 1 or 0.9

	local sm = anchor:FindFirstChild("Smoke")
	sm.Enabled = on and (mode == "launch" or mode == "retro")
	sm.Rate = (mode == "launch") and 45 or 18
	sm.Speed = NumberRange.new(6 * s, 11 * s)
	sm.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 * s), NumberSequenceKeypoint.new(1, 6.5 * s) })

	f:SetAttribute("Power", power)
	f:SetAttribute("Mode", mode)
	f:SetAttribute("Rainbow", rainbow)
end

function K.setScale(rocket, s)
	rocket:ScaleTo(s)
	local f = rocket:FindFirstChild("Flame")
	if f then
		K.setFlame(rocket, { power = f:GetAttribute("Power"), mode = f:GetAttribute("Mode"), rainbow = f:GetAttribute("Rainbow") })
	end
end

function K.place(rocket, cf)
	rocket:PivotTo(cf)
end

------------------------------------------------------------------ 单件部件 / 剪影（12-07 W1 Build Rocket 卡片）
local DROP = { "ParticleEmitter", "Light", "Beam", "Trail", "LayerCollector", "Fire", "Smoke", "Sparkles", "Sound" }
function K.stripFX(inst)
	local flame = inst:FindFirstChild("Flame")
	if flame then flame:Destroy() end
	for _, d in ipairs(inst:GetDescendants()) do
		if d.Parent then
			for _, cls in ipairs(DROP) do
				if d:IsA(cls) then
					d:Destroy()
					break
				end
			end
		end
	end
	for _, d in ipairs(inst:GetDescendants()) do
		for _, tag in ipairs(CS:GetTags(d)) do CS:RemoveTag(d, tag) end
	end
	for _, tag in ipairs(CS:GetTags(inst)) do CS:RemoveTag(inst, tag) end
	return inst
end

K.SLOT_MODEL = { nose = "Nose", tank = "Tank", engine = "Engine", fins = "Fins" }
function K.part(slot, tier, homeColor)
	local cf = CFrame.new()
	local m
	if slot == "nose" then
		m = B.nose(tier, cf, nil)
	elseif slot == "tank" then
		m = B.tank(tier, cf, homeColor or B.homeColor(0), nil)
	elseif slot == "engine" then
		m = B.engine(tier, cf, nil)
	elseif slot == "fins" then
		m = B.model("Fins", nil)
		B.cylAt(4, 0, 4, cf * CFrame.new(0, -1.5, 0), { Name = "Core", Color = B.C.graphite2 }, m)
		local f = B.fins(tier, cf, m)
		f.Name = "FinSet"
	else
		error("RocketKit.part: unknown slot " .. tostring(slot))
	end
	K.stripFX(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CastShadow = false
			B.deco(d)
		end
	end
	local bcf = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(bcf.Position)
	m.Name = K.SLOT_MODEL[slot]
	m:SetAttribute("Slot", slot)
	m:SetAttribute("Tier", tier)
	return m
end

K.SILHOUETTE = hex("141826")
function K.silhouette(inst, color, transparency)
	color = color or K.SILHOUETTE
	local list = inst:GetDescendants()
	table.insert(list, inst)
	for _, d in ipairs(list) do
		if d:IsA("BasePart") then
			d.Color = color
			d.Material = Enum.Material.SmoothPlastic
			if transparency then d.Transparency = math.max(d.Transparency, transparency) end
			if d:IsA("MeshPart") then d.TextureID = "" end
			if d:IsA("UnionOperation") then d.UsePartColor = true end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			d:Destroy()
		end
	end
	return inst
end

------------------------------------------------------------------ 太阳翼折叠（12-04 A1）
-- 翼根（肩部舱座 + 旋转关节）不动，桁架臂以外的部分绕关节中心沿舱体竖向折起 84°，同时绕翼展方向转 72°
-- （翼板原本前倾 18°，合起来平贴机身侧面，不像鳍一样立着；留 6° 外倾，翼尖让开头锥的环形节点，不插进机身）。
-- 折叠程度存在每个 SolarWing 模型的属性 Fold（0 展开 / 1 折起）；变换按肩座算，火箭平移 / 缩放后照样能折。
K.WING_KEEP = { Shoulder = true, ShoulderTrim = true, Bolt = true, StatusSlit = true, Joint = true, JointRing = true }
K.WING_ANGLE = math.rad(84)
K.WING_TWIST = math.rad(72)
K.WING_DIR = 1 -- 1 = 往上折（沿机身向上），-1 = 往下折

local function wings(rocket)
	local list = {}
	for _, d in ipairs(rocket:GetDescendants()) do
		if d:IsA("Model") and d.Name == "SolarWing" and d:FindFirstChild("Shoulder") then table.insert(list, d) end
	end
	return list
end

local function foldTo(w, f)
	local cur = w:GetAttribute("Fold") or 0
	if math.abs(f - cur) < 1e-4 then return end
	local sh = w.Shoulder
	local hinge = sh.CFrame * CFrame.new(sh.Size.X * 0.7, 0, 0) -- 关节中心（肩座中心往外 0.49 × 缩放）
	local function pose(x) return hinge * CFrame.Angles(0, 0, K.WING_DIR * K.WING_ANGLE * x) * CFrame.Angles(K.WING_DIR * K.WING_TWIST * x, 0, 0) * hinge:Inverse() end
	local rot = pose(f) * pose(cur):Inverse()
	for _, p in ipairs(w:GetDescendants()) do
		if p:IsA("BasePart") and not K.WING_KEEP[p.Name] then p.CFrame = rot * p.CFrame end
	end
	w:SetAttribute("Fold", f)
end

function K.hasWings(rocket)
	return #wings(rocket) > 0
end

function K.wingsFolded(rocket)
	local w = wings(rocket)[1]
	return w ~= nil and (w:GetAttribute("Fold") or 0) > 0.5
end

function K.setWings(rocket, folded, dur)
	local list = wings(rocket)
	if #list == 0 then return end
	local goal = (folded == true and 1) or (folded == false and 0) or math.clamp(tonumber(folded) or 0, 0, 1)
	local token = (rocket:GetAttribute("WingToken") or 0) + 1
	rocket:SetAttribute("WingToken", token)
	if not dur or dur <= 0 then
		for _, w in ipairs(list) do foldTo(w, goal) end
		return
	end
	local from = list[1]:GetAttribute("Fold") or 0
	task.spawn(function()
		local t0 = os.clock()
		while rocket.Parent and rocket:GetAttribute("WingToken") == token do
			local x = math.clamp((os.clock() - t0) / dur, 0, 1)
			local f = from + (goal - from) * x * x * (3 - 2 * x)
			for _, w in ipairs(list) do if w.Parent then foldTo(w, f) end end
			if x >= 1 then break end
			task.wait()
		end
	end)
end

return K
