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
	12-10 M-G1 星球套装：eq.skin = { nose = "mars", … }（可选）换外观件（PartsSets）；4 件同套 → 专属尾焰
	  K.FLAME_SET[set]（火星 · 赤沙：加粗的熔岩喷发焰 + 熔岩火团 + 火山弹 + 熔岩滴 + 两侧黑烟；
	  木星 · 风暴：不做火——白色电浆束 + 翻滚雷云 + 旋转雷云漩涡 + 4 道折线闪电 + 电火花）。
	  第二期 saturn / uranus / neptune：金焰 + 星芒冰晶、冷光焰 + 雪花白雾、深渊等离子焰 + 9 条发光触须 + 气泡。
	  12-10 加强（boost：焰锥 ×1.3 长宽、喷射粒子 ×1.6）：土星三道晃动的金色星环 + 金色火团；天王星六道冰棱光束 + 大冰晶；
	  海王星触须加长加粗、外裹蓝紫生物荧光雾 + 等离子火花。
	  星鲲号 kun（限定）：极光纱尾——三条 S 形极光纱带（每条两段 Beam，中段最宽，tx_kun_aurora 贴图流动）+ 星尘 + 极光柔光 + 星点水花。
	  K.part(slot, tier, homeColor, skin?) 同样接受外观件。彩虹尾焰时专属附加件暂停，彩虹优先。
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
-- 套装专属尾焰（4 件同套才换）：外焰 / 内焰 / 尾色
K.FLAME_SET = {
	-- 赤沙：熔岩喷发（尾焰更粗更猛，eruption = 喷射粒子 ×1.6、焰团 ×1.3）
	mars = { outer = hex("FF5A1F"), inner = hex("FFE9A8"), mid = hex("FFB347"), tail = hex("4A3A3C"), eruption = true },
	-- 风暴：不做火（storm）——外焰收成淡青辉光、内焰是一道白色电浆束，喷出翻滚的雷云 + 雷云漩涡 + 闪电
	jupiter = {
		outer = hex("BFE9FF"), inner = Color3.new(1, 1, 1), mid = hex("C9F2FF"), tail = hex("8E80AE"), bolt = hex("C9F2FF"),
		storm = true, cloud = { hex("B9AED6"), hex("7A6CA6"), hex("3E3560") }, -- 暗紫灰雷云，衬出青白闪电
	},
	-- 第二期（原画 A-G4）：星环金焰（星芒 + 冰晶）/ 霜雾冷光焰（雪花 + 白雾）/ 深渊等离子焰（9 条 S 形发光触须 + 气泡）
	-- 12-10 用户：三套尾焰再夸张些 → boost：焰锥加长 / 加粗、喷射粒子加量加大（附加件也按放大后的长宽摆）
	saturn = { outer = hex("FFD66B"), inner = hex("FFFBEA"), mid = hex("FFE08A"), tail = hex("C9A2FF"), boost = { len = 1.35, wid = 1.3, rate = 1.7, size = 1.4 } },
	uranus = { outer = hex("6FDCEB"), inner = Color3.new(1, 1, 1), mid = hex("CFFBFF"), tail = hex("3F7BFF"), boost = { len = 1.3, wid = 1.25, rate = 1.6, size = 1.35 } },
	neptune = {
		outer = hex("2F6BFF"), inner = hex("E8FFFF"), mid = hex("6FF0FF"), tail = hex("6A2BFF"), tentacle = { hex("3BF0FF"), hex("C04BFF") },
		boost = { len = 1.35, wid = 1.3, rate = 1.6, size = 1.4 },
	},
	-- 星鲲号（限定，原画 A-G5 B 版）：极光纱尾——白芯淡紫焰，三条青 → 紫 → 粉的极光纱带往下飘（S 形，贴图流动），星尘 + 极光柔光 + 下落的星点水花
	kun = {
		outer = hex("9F8CFF"), inner = Color3.new(1, 1, 1), mid = hex("BFF4FF"), tail = hex("FF8AD8"), aurora = { hex("7FFFE8"), hex("9F8CFF"), hex("FF8AD8") },
		boost = { len = 1.35, wid = 1.3, rate = 1.6, size = 1.4 },
	},
}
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

function K.addFlame(rocket, tier, set)
	local old = rocket:FindFirstChild("Flame")
	if old then old:Destroy() end
	local pivot = rocket:GetPivot()
	local f = B.model("Flame", rocket)
	f:SetAttribute("Tier", tier)
	if set and K.FLAME_SET[set] then f:SetAttribute("Set", set) end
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

	if f:GetAttribute("Set") then K.setExtras(f, anchor.CFrame, set) end
	B.decoAll(f)
	K.setFlame(rocket, { power = 0 })
	return f
end

-- 套装专属尾焰附加件（建一次，setFlame 里按长度摆放 / 开关）
local function fxEmitter(name, parent, o)
	local pe = emitter(name, parent)
	pe.Texture = o.tex
	pe.Color = o.color
	pe.LightEmission = o.light or 1
	pe.LightInfluence = o.influence or 0
	pe.Lifetime = o.life
	pe.SpreadAngle = Vector2.new(o.spread, o.spread)
	pe.Acceleration = o.acc or Vector3.zero
	pe.Drag = o.drag or 0
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.Transparency = o.t
	return pe
end
function K.setExtras(f, anchorCF, set)
	local col = K.FLAME_SET[set]
	local x = B.model("SetExtras", f)
	local sa = B.part({ Name = "SetAnchor", Size = V(0.2, 0.2, 0.2), CFrame = anchorCF, Transparency = 1, CastShadow = false }, x)
	B.deco(sa)
	local function seq3(a, b, c, d)
		local kp = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.35, b), ColorSequenceKeypoint.new(0.75, c) }
		table.insert(kp, ColorSequenceKeypoint.new(1, d or c))
		return ColorSequence.new(kp)
	end
	if set == "mars" then
		-- 喷发：大团翻滚的熔岩火（火焰贴图），火山弹往外迸（白热 → 冷却暗红），熔岩滴缓落，两侧黑烟斜着往外冒
		fxEmitter("EruptionBurst", sa, {
			tex = FIRE_TEX, color = seq3(col.inner, col.mid, col.outer, hex("5A2A1C")),
			life = NumberRange.new(0.35, 0.6), spread = 30,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		})
		fxEmitter("LavaBombs", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = seq3(col.inner, col.mid, col.outer, hex("4A1A0C")),
			life = NumberRange.new(0.8, 1.4), spread = 50, acc = V(0, -35, 0), drag = 0.3,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 0.8) }),
		})
		local drip = fxEmitter("LavaDrips", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = ColorSequence.new(col.inner, col.outer),
			life = NumberRange.new(1.6, 2.4), spread = 70, acc = V(0, -6, 0), drag = 0.6,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		})
		drip.RotSpeed = NumberRange.new(0, 0)
		drip.Rotation = NumberRange.new(0, 0)
		pcall(function() drip.Squash = NumberSequence.new(0.6) end)
		for _, n in ipairs({ "SmokeL", "SmokeR" }) do
			local a = Instance.new("Attachment")
			a.Name = n
			a.Parent = sa
			fxEmitter("BlackSmoke", a, {
				tex = SMOKE_TEX, light = 0, influence = 0.35, color = ColorSequence.new(hex("150E10"), col.tail),
				life = NumberRange.new(1.6, 2.6), spread = 18, drag = 1.4,
				t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			})
		end
	elseif set == "saturn" then
		fxEmitter("SetSparkles", sa, {
			tex = "rbxasset://textures/particles/sparkles_main.dds", color = ColorSequence.new(Color3.new(1, 1, 1), hex("CFE6FF")),
			life = NumberRange.new(0.5, 1.0), spread = 35, drag = 1.5, t = NumberSequence.new(0),
		})
		fxEmitter("IceShards", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = ColorSequence.new(hex("E6F0FF"), hex("9FC8FF")),
			life = NumberRange.new(0.6, 1.1), spread = 45, acc = V(0, -6, 0), drag = 0.5,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		})
		fxEmitter("GoldBurst", sa, {
			tex = FIRE_TEX, color = seq3(col.inner, col.mid, col.outer, hex("8A5A1C")),
			life = NumberRange.new(0.35, 0.6), spread = 28,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		})
		-- 星环：喷焰外套三道金色光环（各斜 10°，客户端 SpinFX 一转就是晃动的星环），layoutExtras 按焰长摆
		local assets = game:GetService("ReplicatedStorage"):FindFirstChild("RocketAssets")
		local ringT = assets and assets:FindFirstChild("SetRing90")
		if ringT then
			for i = 1, 3 do
				local hm = B.model("HaloRing" .. i, x)
				local p = ringT:Clone()
				p.Name = "Halo"
				p.Material = NEON
				p.Color = i == 2 and col.mid or col.outer
				p.Transparency = 1
				p.CastShadow = false
				pcall(function() p.UsePartColor = true end)
				p.CFrame = anchorCF
				p.Parent = hm
				B.deco(p)
				hm.WorldPivot = anchorCF
				hm:SetAttribute("SpinSpeed", (i % 2 == 0 and -1 or 1) * (2.2 + 0.6 * i))
				CS:AddTag(hm, "SpinFX")
			end
		end
	elseif set == "uranus" then
		fxEmitter("SnowFlakes", sa, {
			tex = "rbxasset://textures/particles/sparkles_main.dds", color = ColorSequence.new(Color3.new(1, 1, 1), hex("CFFBFF")),
			life = NumberRange.new(0.8, 1.4), spread = 40, drag = 1.2, t = NumberSequence.new(0),
		})
		fxEmitter("FrostMist", sa, {
			tex = SMOKE_TEX, light = 0.3, influence = 0.5, color = ColorSequence.new(Color3.new(1, 1, 1), hex("BFF4FF")),
			life = NumberRange.new(1.0, 1.8), spread = 50, drag = 1.5,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		})
		fxEmitter("IceCrystals", sa, {
			tex = "rbxasset://textures/particles/sparkles_main.dds", color = ColorSequence.new(Color3.new(1, 1, 1), hex("6FDCEB")),
			life = NumberRange.new(0.6, 1.1), spread = 65, acc = V(0, -10, 0), drag = 0.4, t = NumberSequence.new(0),
		})
		-- 冰棱光束：喷口一圈往外下方射出六道冰蓝光束
		for i = 1, 6 do
			local a0 = Instance.new("Attachment")
			a0.Name = "Frost" .. i .. "A"
			a0.Parent = sa
			local a1 = Instance.new("Attachment")
			a1.Name = "Frost" .. i .. "B"
			a1.Parent = sa
			local b = Instance.new("Beam")
			b.Name = "FrostStreak" .. i
			b.Attachment0, b.Attachment1 = a0, a1
			b.FaceCamera = true
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Segments = 1
			b.Color = ColorSequence.new(Color3.new(1, 1, 1), col.outer)
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
			b.Enabled = false
			b.Parent = sa
		end
	elseif set == "neptune" then
		for i = 1, 9 do
			local a0 = Instance.new("Attachment")
			a0.Name = "Ten" .. i .. "A"
			a0.Parent = sa
			local a1 = Instance.new("Attachment")
			a1.Name = "Ten" .. i .. "B"
			a1.Parent = sa
			local b = Instance.new("Beam")
			b.Name = "Tentacle" .. i
			b.Attachment0, b.Attachment1 = a0, a1
			b.FaceCamera = true
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Segments = 16
			b.Color = ColorSequence.new(col.tentacle[i % 2 + 1])
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.7) })
			b.Enabled = false
			b.Parent = sa
		end
		fxEmitter("Bubbles", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = ColorSequence.new(hex("E8FAFF"), hex("6FF0FF")),
			life = NumberRange.new(0.8, 1.5), spread = 30, drag = 1.2, light = 0.5,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		})
		-- 生物荧光雾：一团团蓝紫柔光裹着喷焰 + 等离子火花
		fxEmitter("AbyssGlow", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = ColorSequence.new(col.mid, col.tail),
			life = NumberRange.new(0.7, 1.3), spread = 35, drag = 1.6,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		})
		fxEmitter("PlasmaSparks", sa, {
			tex = "rbxasset://textures/particles/sparkles_main.dds", color = ColorSequence.new(Color3.new(1, 1, 1), col.tentacle[2]),
			life = NumberRange.new(0.3, 0.6), spread = 45, drag = 2, t = NumberSequence.new(0),
		})
	elseif set == "kun" then
		-- 极光纱尾：三条纱带，每条 A → M → B 两段 Beam（上段由窄变宽、下段收成细尾），两段弯向相反 = S 形；贴图沿纱带流动
		local tex = require(script.Parent.PartsSets).TEX.kunAurora
		for i = 1, 3 do
			local pts = {}
			for _, sfx in ipairs({ "A", "M", "B" }) do
				local a = Instance.new("Attachment")
				a.Name = "Veil" .. i .. sfx
				a.Parent = sa
				table.insert(pts, a)
			end
			for j, sfx in ipairs({ "a", "b" }) do
				local b = Instance.new("Beam")
				b.Name = "Veil" .. i .. sfx
				b.Attachment0, b.Attachment1 = pts[j], pts[j + 1]
				b.FaceCamera = true
				b.LightEmission = 1
				b.LightInfluence = 0
				b.Segments = 16
				if tex and tex ~= "" then
					b.Texture = tex
					b.TextureMode = Enum.TextureMode.Wrap
					b.TextureSpeed = 1.2
					b.Color = ColorSequence.new(Color3.new(1, 1, 1))
				else
					b.Color = j == 1 and ColorSequence.new(col.aurora[1], col.aurora[2]) or ColorSequence.new(col.aurora[2], col.aurora[3])
				end
				b.Transparency = j == 1 and NumberSequence.new(0.05, 0.12) or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) })
				b.Enabled = false
				b.Parent = sa
			end
		end
		fxEmitter("KunStarDust", sa, {
			tex = "rbxasset://textures/particles/sparkles_main.dds", color = ColorSequence.new(Color3.new(1, 1, 1), col.mid),
			life = NumberRange.new(0.6, 1.2), spread = 40, drag = 1.2, t = NumberSequence.new(0),
		})
		fxEmitter("AuroraGlow", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = seq3(col.aurora[1], col.aurora[2], col.aurora[3]),
			life = NumberRange.new(0.8, 1.4), spread = 35, drag = 1.5,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		})
		fxEmitter("StarSplash", sa, {
			tex = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png", color = seq3(Color3.new(1, 1, 1), col.aurora[1], col.aurora[3]),
			life = NumberRange.new(0.8, 1.4), spread = 60, acc = V(0, -8, 0), drag = 0.4,
			t = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		})
	else
		-- 风暴：不做火。喷口下一圈旋转的雷云（客户端 SpinFX）+ 4 道折线闪电（每道两段 Beam）+ 电火花；喷出的烟在 setFlame 里换成雷云
		local tex = require(script.Parent.PartsSets).TEX.bolt
		for i = 1, 4 do
			local pts = {}
			for _, s in ipairs({ "A", "M", "B" }) do
				local a = Instance.new("Attachment")
				a.Name = "Bolt" .. i .. s
				a.Parent = sa
				table.insert(pts, a)
			end
			for j, sub in ipairs({ "a", "b" }) do
				local b = Instance.new("Beam")
				b.Name = "StormBolt" .. i .. sub
				b.Attachment0, b.Attachment1 = pts[j], pts[j + 1]
				b.FaceCamera = true
				b.LightEmission = 1
				b.LightInfluence = 0
				b.Segments = 6
				b.Color = ColorSequence.new(Color3.new(1, 1, 1), col.bolt)
				b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, j == 1 and 0.1 or 0.5) })
				if tex ~= "rbxassetid://0" then
					b.Texture = tex
					b.TextureMode = Enum.TextureMode.Wrap
					b.TextureLength = 1.6
					b.TextureSpeed = 6 + i
				end
				b.Enabled = false
				b.Parent = sa
			end
		end
		local vx = B.model("Vortex", x)
		for i = 0, 12 do
			local p = B.part({ Name = "VortexPuff" .. i, Size = V(1, 1, 1), CFrame = anchorCF, Color = col.cloud[i % 3 + 1], Transparency = 1, CastShadow = false }, vx)
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Sphere
			sm.Parent = p
			B.deco(p)
		end
		vx.WorldPivot = anchorCF
		vx:SetAttribute("SpinSpeed", 3.5)
		CS:AddTag(vx, "SpinFX")
		fxEmitter("StormSparks", sa, {
			tex = "rbxasset://textures/particles/sparkles_main.dds",
			color = ColorSequence.new(Color3.new(1, 1, 1), col.bolt),
			life = NumberRange.new(0.25, 0.55), spread = 40, drag = 2,
			t = NumberSequence.new(0),
		})
	end
	return x
end

local function nsq(a, b, c)
	if c then
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.15, b), NumberSequenceKeypoint.new(1, c) })
	end
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

function K.layoutExtras(f, on, anchorCF, len, wid, s)
	local x = f:FindFirstChild("SetExtras")
	if not x then return end
	local sa = x:FindFirstChild("SetAnchor")
	sa.CFrame = anchorCF
	local Lh = OUTER.h * len * s
	for _, d in ipairs(sa:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = on
			local n = d.Name
			if n == "EruptionBurst" then
				d.Rate = 30 + 30 * len
				d.Speed = NumberRange.new(10 * len * s, 18 * len * s)
				d.Size = nsq(1.8 * wid * s, 6 * wid * s)
			elseif n == "LavaBombs" then
				d.Rate = 40 + 35 * len
				d.Speed = NumberRange.new(10 * len * s, 20 * len * s)
				d.Size = nsq(0.75 * s, 0.2 * s)
			elseif n == "LavaDrips" then
				d.Rate = 10 + 6 * len
				d.Speed = NumberRange.new(1 * s, 3 * s)
				d.Size = nsq(0.2 * s, 0.55 * s, 0.2 * s)
			elseif n == "BlackSmoke" then
				d.Rate = 14 + 12 * len
				d.Speed = NumberRange.new(5 * len * s, 10 * len * s)
				d.Size = nsq(1.4 * wid * s, 6.5 * wid * s)
			elseif n == "SetSparkles" then
				d.Rate = 40 + 30 * len
				d.Speed = NumberRange.new(8 * len * s, 16 * len * s)
				d.Size = nsq(0.8 * s, 0)
			elseif n == "IceShards" then
				d.Rate = 18 + 14 * len
				d.Speed = NumberRange.new(6 * len * s, 12 * len * s)
				d.Size = nsq(0.55 * s, 0.2 * s)
			elseif n == "GoldBurst" then
				d.Rate = 24 + 24 * len
				d.Speed = NumberRange.new(9 * len * s, 16 * len * s)
				d.Size = nsq(1.4 * wid * s, 4.5 * wid * s)
			elseif n == "SnowFlakes" then
				d.Rate = 34 + 26 * len
				d.Speed = NumberRange.new(6 * len * s, 12 * len * s)
				d.Size = nsq(0.7 * s, 0.35 * s)
			elseif n == "FrostMist" then
				d.Rate = 14 + 12 * len
				d.Speed = NumberRange.new(4 * len * s, 8 * len * s)
				d.Size = nsq(1.6 * wid * s, 5.5 * wid * s)
			elseif n == "IceCrystals" then
				d.Rate = 18 + 14 * len
				d.Speed = NumberRange.new(8 * len * s, 16 * len * s)
				d.Size = nsq(0.8 * s, 0.3 * s)
			elseif n == "Bubbles" then
				d.Rate = 28 + 20 * len
				d.Speed = NumberRange.new(6 * len * s, 12 * len * s)
				d.Size = nsq(0.35 * s, 0.6 * s)
			elseif n == "AbyssGlow" then
				d.Rate = 10 + 8 * len
				d.Speed = NumberRange.new(4 * len * s, 9 * len * s)
				d.Size = nsq(2 * wid * s, 5.5 * wid * s)
			elseif n == "PlasmaSparks" then
				d.Rate = 26 + 20 * len
				d.Speed = NumberRange.new(10 * len * s, 20 * len * s)
				d.Size = nsq(0.5 * s, 0)
			elseif n == "KunStarDust" then
				d.Rate = 36 + 26 * len
				d.Speed = NumberRange.new(8 * len * s, 16 * len * s)
				d.Size = nsq(0.8 * s, 0)
			elseif n == "AuroraGlow" then
				d.Rate = 12 + 10 * len
				d.Speed = NumberRange.new(4 * len * s, 9 * len * s)
				d.Size = nsq(2 * wid * s, 5.5 * wid * s)
			elseif n == "StarSplash" then
				d.Rate = 20 + 14 * len
				d.Speed = NumberRange.new(5 * len * s, 10 * len * s)
				d.Size = nsq(0.4 * s, 0.15 * s)
			elseif n == "StormSparks" then
				d.Rate = 24 + 20 * len
				d.Speed = NumberRange.new(10 * len * s, 20 * len * s)
				d.Size = nsq(0.45 * s, 0)
			end
		elseif d:IsA("Attachment") and (d.Name == "SmokeL" or d.Name == "SmokeR") then
			-- 黑烟口在喷口左右两侧，发射方向（本地 −Y）斜向外下方
			local sx = d.Name == "SmokeL" and -1 or 1
			d.CFrame = CFrame.new(sx * 0.95 * wid * s, -0.5 * s, 0) * CFrame.Angles(0, 0, sx * math.rad(35))
		elseif d:IsA("Beam") and d.Name:match("^Tentacle") then
			-- 深渊触须：喷口一圈往下垂、往中间收，S 形（两端弯向相反）
			d.Enabled = on
			local i = tonumber(d.Name:match("%d+"))
			local a = i * math.pi * 2 / 9
			local r0 = 0.9 * wid * s
			local A = V(math.cos(a) * r0, -0.3 * s, math.sin(a) * r0)
			local Bp = V(math.cos(a) * r0 * 0.7, -Lh * (1.0 + 0.15 * (i % 3)), math.sin(a) * r0 * 0.7)
			sa:FindFirstChild("Ten" .. i .. "A").Position = A
			sa:FindFirstChild("Ten" .. i .. "B").Position = Bp
			d.Width0 = 0.3 * s
			d.Width1 = 0.08 * s
			d.CurveSize0 = (i % 2 == 0 and 1 or -1) * 1.8 * s
			d.CurveSize1 = (i % 2 == 0 and 1 or -1) * 1.4 * s
		elseif d:IsA("Beam") and d.Name:match("^Veil") then
			-- 极光纱带：喷口左 / 中 / 右 → 往下飘，左右两条往外甩；上段由窄变宽、下段收成细尾，两段弯向相反（S 形）
			d.Enabled = on
			local i = tonumber(d.Name:match("%d+"))
			local sx = i - 2
			local first = d.Name:sub(-1) == "a"
			if first then
				local A = V(sx * 0.45 * wid * s, -0.3 * s, 0)
				local Mp = V(sx * 1.5 * wid * s + (i == 2 and 0.3 * s or 0), -Lh * 0.55, 0)
				local Bp = V(sx * 1.2 * wid * s, -Lh * (1.25 + 0.1 * (i % 2)), 0)
				sa:FindFirstChild("Veil" .. i .. "A").Position = A
				sa:FindFirstChild("Veil" .. i .. "M").Position = Mp
				sa:FindFirstChild("Veil" .. i .. "B").Position = Bp
			end
			local bend = (i == 3 and -1 or 1) * (first and 1 or -1)
			d.Width0 = (first and 0.45 or 1.35) * wid * s
			d.Width1 = (first and 1.35 or 0.1) * wid * s
			d.CurveSize0 = bend * 0.9 * s
			d.CurveSize1 = -bend * 0.6 * s
			d.TextureLength = 3 * s
		elseif d:IsA("Beam") and d.Name:match("^FrostStreak") then
			-- 冰棱光束：喷口一圈 → 往外下方直射，根部粗、尖端收成一点
			d.Enabled = on
			local i = tonumber(d.Name:match("%d+"))
			local a = i * math.pi / 3 + 0.25
			sa:FindFirstChild("Frost" .. i .. "A").Position = V(math.cos(a) * 0.5 * wid * s, -0.4 * s, math.sin(a) * 0.5 * wid * s)
			sa:FindFirstChild("Frost" .. i .. "B").Position = V(math.cos(a) * 1.9 * wid * s, -Lh * (0.5 + 0.08 * (i % 2)), math.sin(a) * 1.9 * wid * s)
			d.Width0 = 0.55 * wid * s
			d.Width1 = 0
		elseif d:IsA("Beam") then
			d.Enabled = on
			-- 折线闪电：喷口一圈 → 往外下方劈，中点往侧面偏
			local i = tonumber(d.Name:match("%d+"))
			local a = i * math.pi / 2 + 0.4
			local A = V(math.cos(a) * 0.6 * wid * s, -0.5 * s, math.sin(a) * 0.6 * wid * s)
			local Bp = V(math.cos(a + 0.5) * 1.6 * wid * s, -Lh * (0.55 + 0.12 * (i % 2)), math.sin(a + 0.5) * 1.6 * wid * s)
			local Mp = (A + Bp) / 2 + V(math.cos(a + math.pi / 2), 0, math.sin(a + math.pi / 2)) * 0.5 * wid * s
			sa:FindFirstChild("Bolt" .. i .. "A").Position = A
			sa:FindFirstChild("Bolt" .. i .. "M").Position = Mp
			sa:FindFirstChild("Bolt" .. i .. "B").Position = Bp
			local first = d.Name:sub(-1) == "a"
			d.Width0 = (first and 0.6 or 0.4) * wid * s
			d.Width1 = (first and 0.4 or 0.12) * wid * s
		end
	end
	-- 星环光环：焰长 22% / 45% / 68% 处，直径往下收；保留客户端转过的角度（同雷云漩涡）
	for i = 1, 3 do
		local hm = x:FindFirstChild("HaloRing" .. i)
		local p = hm and hm:FindFirstChild("Halo")
		if p then
			local _, phase = anchorCF:ToObjectSpace(hm.WorldPivot):ToOrientation()
			local piv = anchorCF * CFrame.new(0, -Lh * ({ 0.22, 0.45, 0.68 })[i], 0) * CFrame.Angles(0, phase, 0)
			local dia = ({ 2.9, 2.3, 1.7 })[i] * wid * s
			hm.WorldPivot = piv
			p.Size = V(0.15 * s, dia, dia)
			p.CFrame = piv * CFrame.Angles(math.rad(i == 2 and -10 or 10), 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
			p.Transparency = on and 0.3 or 1
			p:SetAttribute("PulseBase", 0.3)
			p:SetAttribute("PulseAmp", 0.3)
			p:SetAttribute("PulseSpeed", 5 + i)
			if on then CS:AddTag(p, "PulseFX") else CS:RemoveTag(p, "PulseFX") end
		end
	end
	-- 雷云漩涡：两圈扁云团（上圈 8 朵大、下圈 5 朵小，半透明互相叠）；保留客户端已转过的角度，免得每次改火焰长度都跳回原位
	local vx = x:FindFirstChild("Vortex")
	if vx then
		local _, phase = anchorCF:ToObjectSpace(vx.WorldPivot):ToOrientation()
		local piv = anchorCF * CFrame.Angles(0, phase, 0)
		for i = 0, 12 do
			local p = vx:FindFirstChild("VortexPuff" .. i)
			local lower = i >= 8
			local n = lower and 5 or 8
			local j = lower and i - 8 or i
			local a = j / n * math.pi * 2 + (lower and 0.5 or 0)
			local r = (lower and 0.75 or 1.15) * wid * s
			local y = -(lower and 1.9 or 0.85) * s * math.max(len, 0.3) - (j % 2) * 0.15 * s
			local sc = (lower and 0.75 or 1) * wid * s
			p.Size = V(1.5, 0.6, 0.95) * sc
			p.CFrame = piv * CFrame.new(math.cos(a) * r, y, math.sin(a) * r) * CFrame.Angles(0, -a, math.rad(20))
			p.Transparency = on and (lower and 0.55 or 0.4) or 1
		end
		vx.WorldPivot = piv
	end
end

function K.build(eq, homeColor, cf, parent)
	local r = B.rocket(eq, homeColor, cf, nil)
	r.WorldPivot = cf
	B.decoAll(r)
	local set = eq.skin and require(script.Parent.PartsSets).fullSet(eq.skin)
	K.addFlame(r, eq.engine, set)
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
	local fc = K.FLAME_SET[f:GetAttribute("Set") or ""] or K.FLAME[tier]
	local storm = fc.storm and not rainbow
	local erupt = fc.eruption and not rainbow
	local bo = (not rainbow) and fc.boost or nil -- 第二期三套：更夸张的尾焰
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
		if storm then -- 风暴：外焰收成一层淡青辉光，内焰收细拉长成一道白色电浆束
			d *= outer and 0.85 or 0.42
			h *= outer and 0.7 or 1.15
			tr = outer and 0.84 or 0.05
		elseif erupt then -- 赤沙：焰锥更粗
			d *= 1.2
		end
		if bo then
			d *= bo.wid
			h *= bo.len
		end
		p.Size = V(d, h, d)
		p.CFrame = down * CFrame.new(0, h / 2, 0)
		p.Transparency = on and tr or 1
		p.Color = rainbow and (outer and hex("FFF6E0") or Color3.new(1, 1, 1)) or fc[spec[4]]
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

	K.layoutExtras(f, on and not rainbow, anchor.CFrame, len * (bo and bo.len or 1), wid * (bo and bo.wid or 1), s)

	local col = fc
	local ex = anchor:FindFirstChild("Exhaust")
	ex.Enabled = on
	if storm then
		-- 风暴：喷出来的是翻滚的雷云（烟贴图、转得快），不是火
		local cl = fc.cloud
		ex.Texture = SMOKE_TEX
		ex.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, cl[1]), ColorSequenceKeypoint.new(0.45, cl[2]), ColorSequenceKeypoint.new(1, cl[3]) })
		ex.LightEmission = 0.1
		ex.LightInfluence = 0.6
		ex.Rate = 30 + 30 * power
		ex.Speed = NumberRange.new(7 * len * s, 13 * len * s)
		ex.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6 * wid * s), NumberSequenceKeypoint.new(1, 5.2 * wid * s) })
		ex.Lifetime = NumberRange.new(0.5, 0.9)
		ex.SpreadAngle = Vector2.new(22, 22)
		ex.RotSpeed = NumberRange.new(-320, 320)
	else
		ex.Texture = FIRE_TEX
		ex.LightInfluence = 0
		ex.SpreadAngle = erupt and Vector2.new(15, 15) or Vector2.new(9, 9)
		ex.RotSpeed = NumberRange.new(-120, 120)
		ex.Color = rainbow and K.RAINBOW or ColorSequence.new({
			ColorSequenceKeypoint.new(0, col.inner),
			ColorSequenceKeypoint.new(0.4, col.outer),
			ColorSequenceKeypoint.new(1, col.tail or hex("2A2440")),
		})
		ex.Rate = rainbow and 160 or (40 + 50 * power) * (erupt and 1.6 or 1) * (bo and bo.rate or 1)
		ex.Speed = NumberRange.new(16 * len * s, 26 * len * s)
		ex.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, (rainbow and 1.8 or 1.3) * wid * s * (erupt and 1.3 or 1) * (bo and bo.size or 1)),
			NumberSequenceKeypoint.new(1, (rainbow and 6 or 3.2) * wid * s * (erupt and 1.3 or 1) * (bo and bo.size or 1)),
		})
		ex.Lifetime = rainbow and NumberRange.new(0.4, 0.9) or (bo and NumberRange.new(0.3, 0.55) or NumberRange.new(0.22, 0.4))
		ex.LightEmission = rainbow and 1 or 0.9
	end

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
function K.part(slot, tier, homeColor, skin)
	local cf = CFrame.new()
	local m
	if skin then
		m = B.skinPart(slot, tier, skin, cf, nil, homeColor)
		if slot == "fins" then -- 和普通尾翼一样带一段芯柱（套装翼根在 2.7–3.5，芯柱加高到 3.6）
			B.cylAt(4, -1.5, 5.1, cf, { Name = "Core", Color = B.C.graphite2 }, m)
		end
	elseif slot == "nose" then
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
	if skin then m:SetAttribute("Skin", skin) end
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
