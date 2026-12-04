--[[
	Orbit Roll · 任务二 · 07 出生点标记 + 家园店位（家园 K）
	出生点 (0, −6.5)：青色圆环 + 指向发射台（−Z）的箭头，纯装饰不碰撞（SpawnLocation 本体在 02 里设为透明薄片）。
	三个店铺 (−30, −18 / 0 / 18)，正面朝家园中心（+X）——S3 成品（12-01，原画 A-C4；按 1 倍搭好后整店 ScaleTo 1.6，底板 12.2）：
	  Shop_1 机器人蛋台：双层圆台 + 青色光圈 + 光柱 + 展示蛋（子 Model「EggSpin」，属性 EggKey，默认 moon；慢转 + 上下浮）
	    + 右侧传说机器人全息（带扫描线）+ 紫色圆弧拱门；招牌「ROBOT EGGS」+ 第二行金币蛋价（Economy.EGGS[1].price）
	  Shop_2 Robux 礼包台：矮圆台 + 大金礼盒（子 Model「Gift」，轻弹跳）+ 彩虹丝带 + 白蝴蝶结 + 星芒；招牌「R$ GIFT」/「4 PASSES」
	  Shop_3 回收站：白色大回收桶 + 绿腰带 + 绿光投料口（星点）+ 正面三箭头循环标；招牌「SELL PARTS」；F8 挂点 Attachment「SellMouth」（投料口上方）
	  每店 Base 上挂 Attachment「ShopPrompt」（正面中间、离地 2.5），Model 属性 ShopKind = eggs / gift / sell，逻辑在这里接 E 交互；
	  头顶大招牌 = Base 上 Attachment「HintAnchor」里的 BillboardGui「ShopSign」（Card.Title / Card.Sub.Price，逻辑可改字）。
	  动效全在客户端 RocketFX：SpinFX + SpinFollowParent + BobAmp / BobSpeed（蛋、礼盒），PulseFX（光圈、光柱、全息、投料口），RainbowFX（丝带）。
]]

-- 克隆整个 OrbitShared 再 require：模块之间互相 require，克隆能避开编辑器里的模块缓存
local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)

-- 要建的家园：0 = 玩家自家（全量），1–5 = 邻居（简化版 LITE：保留轮廓和主色，去掉细节件、文字牌和点光源）
local TARGETS = { 0, 1, 2, 3, 4, 5 }

-- 邻居简化版：不建出生点标记；店铺去掉全息机器人、光柱、蛋面细节、星芒和头顶招牌
local LITE_DROP = { HoloBot = true, LightCone = true, Crater = true, Sparkles = true }

local function build(K, LITE)
	local HOME_COLOR = B.homeColor(K)
	local H = B.homeFrame(K)
	local C = B.C
	local V = Vector3.new
	local hex = B.hex
	local folder = B.homeFolder(K)
	local function L(x, y, z) return H * CFrame.new(x, y, z) end

	------------------------------------------------------------------ 出生点
	local old = folder:FindFirstChild("SpawnMarker")
	if old and LITE then old:Destroy() end
	if not LITE then
		local sp = B.replace(folder, "SpawnMarker")
		local S = L(0, 0, -6.5)
		B.cylAt(5.2, 0, 0.06, S, { Name = "Ring", Color = hex("2FB8C8") }, sp)
		B.cylAt(4.3, 0.005, 0.07, S, { Name = "Inner", Color = hex("D6F6F8") }, sp)
		B.cylAt(1.6, 0.01, 0.08, S, { Name = "Dot", Color = hex("2FB8C8") }, sp)
		-- 朝发射台的小箭头
		local tip = (S * CFrame.new(0, 0.09, -3.4)).Position
		for _, sx in ipairs({ -0.7, 0.7 }) do
			B.beamBetween(tip, (S * CFrame.new(sx, 0.09, -2.6)).Position, 0.3, 0.06, { Name = "Arrow", Color = hex("2FB8C8") }, sp)
		end
		B.decoAll(sp)
		sp.Parent = folder
	end

	------------------------------------------------------------------ 店铺 ×3（S3 成品）
	-- 先按 1 倍尺寸搭（和白模同一套数），整店 ScaleTo(SCALE) 后再挂交互点和招牌（Billboard 不随缩放）
	local shops = B.replace(folder, "ShopSlots")
	local SCALE = 1.6
	local GREEN, GOLD, VIOLET, CYAN = hex("3BD85C"), hex("FFC53D"), hex("A879FF"), hex("4FD8FF")
	-- 12-03 霓虹件专用的暗一档颜色（Neon 材质亮度随颜色走，原色 + Bloom 离近了会曝白）
	local NEON_GREEN, NEON_GOLD, NEON_CYAN, ARCH_GLOW = hex("2FB04A"), hex("D9A22E"), hex("3FB2D6"), hex("B49BFF")
	local NEON = Enum.Material.Neon
	local CS = game:GetService("CollectionService")
	local DECO = {}
	local function d(p) DECO[p] = true return p end
	local function pulse(p, base, amp, speed)
		p:SetAttribute("PulseBase", base)
		p:SetAttribute("PulseAmp", amp)
		p:SetAttribute("PulseSpeed", speed)
		CS:AddTag(p, "PulseFX")
	end
	local function float(m, spin, bob, speed) -- 子 Model 跟着店铺转 + 上下浮（RocketFX）
		m:SetAttribute("SpinFollowParent", true)
		m:SetAttribute("SpinSpeed", spin)
		m:SetAttribute("BobAmp", bob)
		m:SetAttribute("BobSpeed", speed)
		CS:AddTag(m, "SpinFX")
	end
	local function light(part, color)
		if LITE then return end
		local pl = Instance.new("PointLight")
		pl.Color = color
		pl.Range = 8 -- 12-03 防过曝：12 / 1 → 8 / 0.5（白色店体被照得发白）
		pl.Brightness = 0.5
		pl.Parent = part
	end
	local function fmt(n)
		local str = tostring(math.floor(n + 0.5))
		return (str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local EGG_PRICE = 200
	pcall(function() EGG_PRICE = require(SH.logic.Economy).EGGS[1].price end)

	-- 头顶大招牌（同部件台大卡：彩色渐变底 + 浅色描边 + 白色粗体字，字高约 2 格）；sub = 第二行文字，或 { coin = 价格 }
	local function bigSign(base, P, y, title, color, sub)
		if LITE then return end
		local at = Instance.new("Attachment")
		at.Name = "HintAnchor"
		at.Parent = base
		at.Position = base.CFrame:PointToObjectSpace((P * CFrame.new(0, y, 0)).Position)
		local h = sub and 4.2 or 2.8
		local bb = Instance.new("BillboardGui")
		bb.Name = "ShopSign"
		bb.Size = UDim2.fromScale(13, h)
		bb.MaxDistance = 160
		bb.LightInfluence = 0
		bb.Parent = at
		local f = Instance.new("Frame")
		f.Name = "Card"
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = color
		f.Parent = bb
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.25, 0)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3), color:Lerp(Color3.new(0, 0, 0), 0.3))
		g.Parent = f
		local st = Instance.new("UIStroke")
		st.Color = color:Lerp(Color3.new(1, 1, 1), 0.6)
		st.Thickness = 4
		st.Parent = f
		local function text(parent, name, str, pos, size, col, align)
			local t = Instance.new("TextLabel")
			t.Name = name
			t.BackgroundTransparency = 1
			t.Position = pos
			t.Size = size
			t.Text = str
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = col
			t.TextXAlignment = align or Enum.TextXAlignment.Center
			t.Parent = parent
			local ts = Instance.new("UIStroke")
			ts.Color = hex("101326")
			ts.Thickness = 3
			ts.Parent = t
			return t
		end
		text(f, "Title", title, UDim2.fromScale(0.05, sub and 0.06 or 0.1), UDim2.fromScale(0.9, sub and 0.54 or 0.8), Color3.new(1, 1, 1))
		if sub then
			local row = Instance.new("Frame")
			row.Name = "Sub"
			row.BackgroundTransparency = 1
			row.Position = UDim2.fromScale(0.05, 0.6)
			row.Size = UDim2.fromScale(0.9, 0.32)
			row.Parent = f
			local list = Instance.new("UIListLayout")
			list.FillDirection = Enum.FillDirection.Horizontal
			list.HorizontalAlignment = Enum.HorizontalAlignment.Center
			list.VerticalAlignment = Enum.VerticalAlignment.Center
			list.Padding = UDim.new(0.02, 0)
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Parent = row
			local coin = type(sub) == "table"
			if coin then
				local c = Instance.new("Frame")
				c.Name = "Coin"
				c.Size = UDim2.fromScale(0.1, 0.9)
				c.BackgroundColor3 = hex("FFC53D")
				c.Parent = row
				Instance.new("UIAspectRatioConstraint", c).AspectRatio = 1
				Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
				local cs = Instance.new("UIStroke", c)
				cs.Color = hex("A26A00")
				cs.Thickness = 3
			end
			local p = text(row, "Price", coin and fmt(sub.coin) or sub, UDim2.new(), UDim2.fromScale(coin and 0.3 or 0.9, 1),
				coin and hex("FFE27A") or Color3.new(1, 1, 1), coin and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center)
			p.LayoutOrder = 2
		end
	end

	-- ① 机器人蛋台
	local function eggStand(P, s)
		B.cylAt(6.6, 0.4, 0.5, P, { Name = "Tier1", Color = C.white }, s)
		B.cylAt(5.0, 0.9, 0.4, P, { Name = "Tier2", Color = hex("E6ECF5") }, s)
		-- 12-03 防过曝：霓虹圆盘顶面整片发光、离近了占满屏 → Bloom 曝白。盖一块不发光的盖板，只留 0.2 宽的一圈边，颜色调暗，呼吸不到全亮
		local ring = d(B.cylAt(4.6, 1.3, 0.1, P, { Name = "HoloRing", Color = NEON_CYAN, Material = NEON, Transparency = 0.2 }, s))
		d(B.cylAt(4.2, 1.4, 0.04, P, { Name = "HoloCap", Color = hex("E6ECF5") }, s))
		light(ring, CYAN)
		pulse(ring, 0.2, 0.25, 2.4)
		local cone = d(B.cylAt(3.2, 1.4, 0.6, P * CFrame.new(0.5, 0, 0), { Name = "LightCone", Color = CYAN, Material = NEON, Transparency = 0.82 }, s)) -- 只到蛋底，蛋保持实色
		pulse(cone, 0.78, 0.12, 1.6)
		-- 展示蛋（当前最好的蛋，默认月球蛋：珍珠白 + 浅灰陨坑）
		local eggM = B.model("EggSpin", s)
		local EC = P * CFrame.new(0.5, 3.9, 0)
		local egg = d(B.ball(2.8, EC, { Name = "ShowEgg", Color = hex("D9DDE6"), Transparency = 0 }, eggM))
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 1.3, 1)
		mesh.Parent = egg
		for _, c in ipairs({ { 0, 0.3, 1.3 }, { 110, -0.5, 1.25 }, { 220, 0.9, 1.12 }, { 300, -1.1, 1.0 } }) do
			local a = math.rad(c[1])
			d(B.ball(0.5, EC * CFrame.new(math.cos(a) * c[3], c[2], math.sin(a) * c[3]), { Name = "Crater", Color = hex("A3ABBD") }, eggM))
		end
		eggM.WorldPivot = EC
		eggM:SetAttribute("EggKey", "moon")
		float(eggM, 0.6, 0.4, 1.6)
		-- 传说机器人全息（本地 −X = 站在家园中心看过去的右手边），带三条扫描线
		for _, part in ipairs({
			B.box(V(1.3, 1.2, 0.9), P * CFrame.new(-2.1, 3.2, 0.2), { Name = "HoloBot" }, s),
			B.ball(1.1, P * CFrame.new(-2.1, 4.3, 0.2), { Name = "HoloBot" }, s),
			B.box(V(0.9, 0.35, 0.3), P * CFrame.new(-2.1, 2.35, 0.2), { Name = "HoloBot" }, s),
		}) do
			part.Color, part.Material, part.Transparency = CYAN, NEON, 0.55
			d(part)
			pulse(part, 0.45, 0.3, 3)
		end
		for k = 0, 2 do
			local sl = d(B.box(V(1.7, 0.05, 1.2), P * CFrame.new(-2.1, 2.6 + k * 0.75, 0.2), { Name = "HoloBot", Color = hex("BFF6FF"), Material = NEON, Transparency = 0.35 }, s))
			pulse(sl, 0.2, 0.6, 5 + k)
		end
		-- 紫色圆弧拱门（两根立柱 + 半圆弧，前面贴一道浅紫霓虹）
		local AR, AY, AZ = 3.3, 4.0, 1.2
		for _, x in ipairs({ -AR, AR }) do
			B.box(V(0.6, AY - 0.4, 0.6), P * CFrame.new(x, 0.4 + (AY - 0.4) / 2, AZ), { Name = "ArchPost", Color = VIOLET }, s)
			d(B.box(V(0.2, AY - 0.6, 0.2), P * CFrame.new(x, 0.5 + (AY - 0.6) / 2, AZ - 0.35), { Name = "ArchGlow", Color = ARCH_GLOW, Material = NEON, Transparency = 0.25 }, s))
		end
		local N = 10
		for i = 1, N do
			local th = (i - 0.5) / N * math.pi
			local cf = P * CFrame.new(math.cos(th) * AR, AY + math.sin(th) * AR, AZ) * CFrame.Angles(0, 0, th + math.pi / 2)
			B.box(V(1.15, 0.6, 0.6), cf, { Name = "ArchTop", Color = VIOLET }, s)
			d(B.box(V(1.12, 0.2, 0.2), cf * CFrame.new(0, 0, -0.35), { Name = "ArchGlow", Color = ARCH_GLOW, Material = NEON, Transparency = 0.25 }, s))
		end
	end

	-- ② Robux 礼包台
	local function giftStand(P, s)
		B.cylAt(6.4, 0.4, 0.35, P, { Name = "Plinth", Color = C.graphite2 }, s)
		local rim = d(B.cylAt(6.6, 0.75, 0.1, P, { Name = "PlinthRim", Color = NEON_GOLD, Material = NEON, Transparency = 0.2 }, s))
		d(B.cylAt(6.2, 0.85, 0.04, P, { Name = "PlinthCap", Color = C.graphite2 }, s)) -- 12-03 防过曝：盖住霓虹圆盘中间，只留一圈边
		light(rim, GOLD)
		pulse(rim, 0.2, 0.25, 2)
		local g = B.model("Gift", s)
		local box = B.box(V(4.4, 4.0, 4.4), P * CFrame.new(0, 2.85, 0), { Name = "GiftBox", Color = hex("F2B530") }, g)
		B.box(V(4.7, 0.6, 4.7), P * CFrame.new(0, 4.7, 0), { Name = "Lid", Color = GOLD }, g)
		for k, sz in ipairs({ V(0.8, 4.22, 4.8), V(4.8, 4.22, 0.8) }) do -- 彩虹丝带（RocketFX 循环色相）
			local r = d(B.box(sz, P * CFrame.new(0, 2.95, 0), { Name = "Ribbon", Color = C.white }, g))
			r:SetAttribute("RainbowOffset", (k - 1) * 0.5)
			CS:AddTag(r, "RainbowFX")
		end
		for _, sx in ipairs({ -1, 1 }) do
			d(B.box(V(1.8, 1.0, 0.5), P * CFrame.new(sx * 0.85, 5.55, 0) * CFrame.Angles(0, 0, sx * math.rad(28)), { Name = "Bow", Color = C.white }, g))
		end
		d(B.ball(0.8, P * CFrame.new(0, 5.3, 0), { Name = "Bow", Color = C.white }, g))
		g.WorldPivot = P * CFrame.new(0, 2.85, 0)
		float(g, 0, 0.12, 3.2)
		if not LITE then B.fx.sparkles(box, hex("FFF1B0"), 5, 0.5) end
	end

	-- ③ 回收站
	local function recycler(P, s)
		B.cylAt(5.8, 0.4, 0.3, P, { Name = "Foot", Color = C.graphite2 }, s)
		B.cylAt(5.0, 0.7, 4.6, P, { Name = "Bin", Color = C.white }, s)
		d(B.cylAt(5.08, 1.2, 0.55, P, { Name = "Band", Color = GREEN }, s))
		local rim = d(B.cylAt(5.4, 5.3, 0.35, P, { Name = "Rim", Color = NEON_GREEN, Material = NEON, Transparency = 0.2 }, s)) -- 12-03 防过曝：调暗 + 不到全亮
		light(rim, GREEN)
		pulse(rim, 0.2, 0.25, 2.2)
		local mouth = d(B.cylAt(4.4, 5.32, 0.36, P, { Name = "Mouth", Color = hex("0E2A16") }, s))
		local sm = Instance.new("Attachment") -- F8：部件光点飞进这里，金币从这里喷出
		sm.Name = "SellMouth"
		sm.Parent = mouth
		sm.Position = mouth.CFrame:PointToObjectSpace((P * CFrame.new(0, 5.8, 0)).Position)
		if not LITE then B.fx.sparkles(mouth, hex("9CFFB4"), 4, 0.35) end
		-- 正面三箭头循环标：深绿圆牌 + 3 段弧形箭头（绿色霓虹）
		d(B.discZ(2.7, 0.12, P * CFrame.new(0, 3.4, -2.5), { Name = "Logo", Color = hex("163F24") }, s))
		local LC = P * CFrame.new(0, 3.4, -2.6)
		local R0 = 0.85
		for k = 0, 2 do
			local a0, span = math.rad(90 + 120 * k + 18), math.rad(84)
			for i = 1, 4 do
				local th = a0 + (i - 0.5) / 4 * span
				d(B.box(V(0.36, 0.17, 0.1), LC * CFrame.new(math.cos(th) * R0, math.sin(th) * R0, 0) * CFrame.Angles(0, 0, th + math.pi / 2), { Name = "LogoArrow", Color = GREEN, Material = NEON }, s))
			end
			local te = a0 + span
			local ta = te + math.pi / 2
			local tx, ty = math.cos(te) * R0 + math.cos(ta) * 0.12, math.sin(te) * R0 + math.sin(ta) * 0.12
			for _, sg in ipairs({ -1, 1 }) do
				local a = ta + sg * math.rad(145)
				d(B.box(V(0.38, 0.15, 0.1), LC * CFrame.new(tx + math.cos(a) * 0.18, ty + math.sin(a) * 0.18, 0) * CFrame.Angles(0, 0, a), { Name = "LogoArrow", Color = GREEN, Material = NEON }, s))
			end
		end
	end

	-- 种类、建造函数、底边颜色、招牌高度（缩放后的世界高度）、招牌字
	local KINDS = {
		{ "eggs", eggStand, VIOLET, 14.8, "ROBOT EGGS", { coin = EGG_PRICE } },
		{ "gift", giftStand, GOLD, 12.6, "R$ GIFT", "4 PASSES" },
		{ "sell", recycler, GREEN, 11.4, "SELL PARTS" },
	}
	for i, z in ipairs({ -18, 0, 18 }) do
		local K = KINDS[i]
		local P = L(-30, 0, z) * CFrame.Angles(0, -math.pi / 2, 0) -- 本地 −Z（正面）朝 +X = 家园中心
		local s = B.model("Shop_" .. i, shops)
		local base = B.box(V(7.6, 0.4, 7.6), P * CFrame.new(0, 0.2, 0), { Name = "Base", Color = C.graphite }, s)
		d(B.box(V(7.8, 0.08, 7.8), P * CFrame.new(0, 0.34, 0), { Name = "BaseTrim", Color = K[3] }, s)) -- 12-03 防闪：顶面比 Base 低 0.02，不再同高
		K[2](P, s)
		s.WorldPivot = P
		s:ScaleTo(SCALE)
		local pa = Instance.new("Attachment")
		pa.Name = "ShopPrompt"
		pa.Parent = base
		pa.Position = base.CFrame:PointToObjectSpace((P * CFrame.new(0, 2.5, -6.6)).Position)
		bigSign(base, P, K[4], K[5], K[3], K[6])
		s:SetAttribute("ShopIndex", i)
		s:SetAttribute("ShopKind", K[1])
	end
	for p in pairs(DECO) do B.deco(p) end
	if LITE then B.lite(shops, LITE_DROP) end
	shops.Parent = folder
end

for _, k in ipairs(TARGETS) do
	build(k, k ~= 0)
	task.wait()
end

SH:Destroy()
return "misc ok · homes " .. table.concat(TARGETS, ",")
