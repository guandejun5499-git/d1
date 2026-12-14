--[[
	Orbit Roll · 部件台「套装件」摆位白模验收台（Workspace.OrbitWorld._SkinPadReview）—— 美术 12-11
	PartPad st.skin 的摆位对比（逻辑 B 阶段：Roll 时套装件额外掉落，不占部件位置，和部件同一座台、单独价格胶囊、单独买）。
	两组，每组 4 列（鼻锥 / 燃料舱 / 发动机 / 尾翼）× 3 排（和家园 Roll 区同间距、同排高、同卡高）：
	  A 组（左）卫星小台：部件台前右侧悬一块小圆台，套装件缩小放在上面，胶囊挂在小台上方；部件、部件价格卡完全不动
	  C 组（右）同台并排：部件缩到 0.78 往左让，套装件放右边，胶囊挂在套装件上方、部件价格卡下方
	每座台都带一件套装件，覆盖品级 3–6、原版 / 闪光 / 超级闪光。胶囊是白模（品级色渐变 + 名字 + 价格 + 闪光角标），等摆位定了再按版式做正式样式。
	位置：_M23Review 北边（世界 x −42…42、z 342…372），甲板南沿紧贴 M23 甲板北沿。验收通过、用户说删再删。可重复运行。
]]

local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local RK = require(SH.RocketKit)
local PP = require(SH.PartPad)
local Style = require(SH.UIStyle)
local R = Style.R

local V = Vector3.new
local hex = B.hex
local HOME_COLOR = hex("3BD85C")

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_SkinPadReview")
if old then old:Destroy() end
local m = B.model("_SkinPadReview")

-- 本地坐标：+X = 观察者右手，+Z = 朝向观察者（家园方向，世界 −Z）
local RT = CFrame.new(0, 0, 357.2) * CFrame.Angles(0, math.pi, 0)
local function P(x, y, z) return RT * CFrame.new(x, y, z) end

B.box(V(84, 1, 30), P(0, -0.5, 0), { Name = "Deck", Color = hex("2A2F55") }, m)
B.box(V(84.4, 0.2, 30.4), P(0, -0.2, 0), { Name = "DeckEdge", Color = hex("FFC53D"), Material = Enum.Material.Neon, Transparency = 0.5 }, m)

local function sign(cf, title, sub, color)
	local a = B.box(V(0.2, 0.2, 0.2), cf, { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(22, 3.4)
	bb.LightInfluence = 0
	bb.MaxDistance = 220
	bb.Parent = a
	local function line(t, y, h, col)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, h)
		l.Position = UDim2.fromScale(0, y)
		l.Text = t
		l.TextScaled = true
		l.Font = Enum.Font.GothamBlack
		l.TextColor3 = col
		l.TextStrokeTransparency = 0.3
		l.Parent = bb
	end
	line(title, 0, 0.55, color)
	line(sub, 0.58, 0.4, hex("E6ECF5"))
end

------------------------------------------------------------------ 胶囊（白模）
local SLOT_EN = { nose = "NOSE", tank = "TANK", engine = "ENGINE", fins = "FINS" }
local function fmt(n)
	local s = tostring(n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
local function capsule(parent, it, w, h)
	local c = R.TIER[it.grade]
	local bb = Instance.new("BillboardGui")
	bb.Name = "SkinCard"
	bb.Size = UDim2.fromScale(w, h)
	bb.LightInfluence = 0
	bb.MaxDistance = 90
	bb.Parent = parent
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 0.78)
	pill.Position = UDim2.fromScale(0, 0.22)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.Parent = bb
	Instance.new("UICorner", pill).CornerRadius = UDim.new(0.5, 0)
	local g = Instance.new("UIGradient")
	g.Color = R.TIER_GRAD[it.grade] or ColorSequence.new(c[1], c[2])
	g.Rotation = 90
	g.Parent = pill
	local st = Instance.new("UIStroke")
	st.Color = Color3.new(1, 1, 1)
	st.Thickness = 2
	st.Transparency = 0.25
	st.Parent = pill
	local function txt(t, y, hh, col, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(0.86, hh)
		l.Position = UDim2.fromScale(0.07, y)
		l.Text = t
		l.TextScaled = true
		l.Font = font or Enum.Font.GothamBlack
		l.TextColor3 = col
		l.TextStrokeTransparency = 0.35
		l.Parent = pill
		return l
	end
	txt(string.upper(it.set) .. " " .. SLOT_EN[it.slot], 0.1, 0.36, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	txt("● " .. fmt(it.price), 0.48, 0.44, R.GOLD)
	-- 闪光角标（左上，压在胶囊边上）
	if it.shiny > 0 then
		local v = R.VARIANT[it.shiny == 2 and "super" or "shiny"]
		local tag = Instance.new("TextLabel")
		tag.Size = UDim2.fromScale(0.5, 0.36)
		tag.Position = UDim2.fromScale(0.04, 0)
		tag.BackgroundColor3 = Color3.new(1, 1, 1)
		tag.Text = v[4]
		tag.TextScaled = true
		tag.Font = Enum.Font.GothamBlack
		tag.TextColor3 = v[3]
		tag.ZIndex = 3
		tag.Parent = bb
		Instance.new("UICorner", tag).CornerRadius = UDim.new(0.5, 0)
		local tg = Instance.new("UIGradient")
		tg.Color = v[2]
		tg.Parent = tag
	end
	return bb
end

------------------------------------------------------------------ 套装件（缩放到给定最大边长，底部落在 baseCF 上）
local function piece(it, baseCF, size, parent)
	local pm = RK.part(it.slot, 3, HOME_COLOR, it.set)
	if it.shiny > 0 and B.applyShiny then B.applyShiny(pm, it.shiny) end
	local _, s = pm:GetBoundingBox()
	pm:ScaleTo(size / math.max(s.X, s.Y, s.Z))
	local cf2, s2 = pm:GetBoundingBox()
	local dy = pm:GetPivot().Position.Y - (cf2.Position.Y - s2.Y / 2)
	pm:PivotTo(baseCF * CFrame.new(0, dy, 0)) -- baseCF 是观察者朝向的框架，和部件台 Display 的 FACE 一致
	pm.Name = "SkinDisplay"
	pm.Parent = parent
	return pm
end

------------------------------------------------------------------ 每座台的内容（两组相同，便于对比）
-- [排][列] = { 部件档位, 套装件 }；套装件品级按 Economy.SETS（火星 3 / 木星 4 / 土星 5 / 天王星、海王星 6），价格 = SETS.price × buy[闪光]
local SETS = { mars = { 3, 1500 }, jupiter = { 4, 5000 }, saturn = { 5, 15000 }, uranus = { 6, 40000 }, neptune = { 6, 100000 } }
local BUY = { [0] = 1, 1.5, 5 }
local PLAN = {
	{ { 2, "mars", 0 }, { 1, "jupiter", 1 }, { 3, "saturn", 0 }, { 4, "uranus", 2 } },
	{ { 1, "neptune", 0 }, { 2, "mars", 2 }, { 1, "jupiter", 0 }, { 3, "saturn", 1 } },
	{ { 3, "uranus", 0 }, { 1, "mars", 1 }, { 2, "neptune", 0 }, { 5, "jupiter", 0 } },
}
local ROWS = 3
local COLS = { -12, -4, 4, 12 } -- 组内列 x（间距 8 = 家园）
local ROW_Z = { 6.5, 0, -6.5 } -- 第 1 排离观察者最近（间距 6.5 = 家园）

local function group(name, cx, variant)
	local g = B.model(name, m)
	for k = 1, ROWS do
		for i, slot in ipairs(PP.SLOTS) do
			local PC = P(cx + COLS[i], 0, ROW_Z[k]) * CFrame.Angles(0, math.pi, 0) -- 和家园一样：台的 −Z（名牌、部件正面）朝观察者
			local pad = PP.buildPad(PC, slot, g, k == 1 and ("PartPad_" .. i) or ("PartPad_" .. i .. "_" .. k), { row = k })
			if k > 1 then PP.buildDoor(PC, g, "Trapdoor_" .. i .. "_" .. k) end
		end
	end
	PP.setRows(g, ROWS)
	for k = 1, ROWS do
		for i, slot in ipairs(PP.SLOTS) do
			local pad = g:FindFirstChild(k == 1 and ("PartPad_" .. i) or ("PartPad_" .. i .. "_" .. k))
			local p = PLAN[k][i]
			local it = { slot = slot, set = p[2], shiny = p[3], grade = SETS[p[2]][1], price = math.floor(SETS[p[2]][2] * BUY[p[3]]) }
			PP.setState(pad, { mode = "offer", tier = p[1] }, { homeColor = HOME_COLOR })
			local PC = pad:GetPivot() * CFrame.Angles(0, math.pi, 0) -- 转回观察者框架：+X = 观察者右手，+Z = 朝观察者
			local top = pad:GetAttribute("Top") or 1.4
			local compact = pad:GetAttribute("Compact") == true
			local ks = pad:GetAttribute("CardScale") or 1
			local skin = B.model("SkinOffer", pad)
			local gc = R.TIER[it.grade][1]
			if variant == "A" then
				-- 卫星小台：台前右侧（x +3.0、z +3.3 朝观察者），比台面低 0.3，细支柱落地
				local S = PC * CFrame.new(3.0, 0, 3.3)
				local h = math.max(top - 0.3, 1.0)
				B.cylAt(0.35, 0, h - 0.12, S, { Name = "Stem", Color = hex("B9B3D6") }, skin)
				B.cylAt(2.9, h - 0.12, 0.06, S, { Name = "SkinRing", Color = gc, Material = Enum.Material.Neon }, skin)
				B.cylAt(2.8, h - 0.06, 0.2, S, { Name = "SkinDisc", Color = hex("E2DEF0") }, skin)
				local pm = piece(it, S * CFrame.new(0, h + 0.2, 0), 2.1, skin)
				local a = B.box(V(0.2, 0.2, 0.2), S * CFrame.new(0, h + 2.6 + 0.65, 0), { Name = "SkinCardAnchor", Transparency = 1 }, skin)
				B.deco(a)
				capsule(a, it, compact and 3.4 * ks or 4.0, compact and 1.35 * ks or 1.6)
			else
				-- 同台并排：部件缩 0.78 往左 1.25，套装件放右 1.25；胶囊在套装件上方、部件价格卡下方
				local d = pad:FindFirstChild("Display")
				if d then
					d:ScaleTo(d:GetScale() * 0.78)
					d:PivotTo(CFrame.new((PC * CFrame.new(-1.25, 0, 0)).Position - PC.Position) * d:GetPivot())
				end
				local S = PC * CFrame.new(1.25, 0, 0)
				B.cylAt(2.3, top, 0.05, S, { Name = "SkinRing", Color = gc, Material = Enum.Material.Neon, Transparency = 0.2 }, skin)
				local pm = piece(it, S * CFrame.new(0, top + 0.35, 0), 2.3, skin)
				local a = B.box(V(0.2, 0.2, 0.2), S * CFrame.new(0, top + 3.0 + 0.6, 0), { Name = "SkinCardAnchor", Transparency = 1 }, skin)
				B.deco(a)
				capsule(a, it, compact and 3.0 * ks or 3.4, compact and 1.2 * ks or 1.4)
			end
			for _, x in ipairs(skin:GetDescendants()) do
				if x:IsA("BasePart") then x.Anchored = true x.CanCollide = false x.CastShadow = false end
			end
		end
	end
	return g
end

group("A_Satellite", -21, "A")
group("C_SideBySide", 21, "C")
sign(P(-21, 15, 12), "A · 卫星小台", "台前右侧悬一块小台放套装件，部件和价格卡不动", R.GOLD)
sign(P(21, 15, 12), "C · 同台并排", "部件缩小左让，套装件放右边，胶囊在价格卡下方", hex("7FE0FF"))
sign(P(0, 19, 12), "部件台套装件 · 摆位白模（12-11）", "每座台都带一件套装件：品级 3–6 · 原版 / SHINY / SUPER · 胶囊是白模", Color3.new(1, 1, 1))

m.Parent = root
SH:Destroy()
return m
