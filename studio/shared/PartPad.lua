--[[
	PartPad · 部件台全部状态（ReplicatedStorage.OrbitShared.PartPad）
	部件台模型由 06_home_roll 建：WorldPivot = 台底中心，含 RingLight / Cap / HoloDisc，属性 Slot。
	P.setState(pad, st, opts)：
	  { mode = "idle" }                    待机：环灯暗、全息盘淡、无卡片
	  { mode = "rolling" }                 开箱中：环灯青色快闪、「? ? ?」卡
	  { mode = "offer", tier, name?, price? }  开出部件：环灯 = 稀有度色（银 / 蓝 / 金），悬浮部件 + 价格卡；
	                                        基础件卡片写「背包不限量 · 不出售」；精英加金色光柱 + 点光源
	  { mode = "sold" }                    已售出：环灯熄灭、SOLD 卡
	  { mode = "gift", tier, name? }       新手礼物已进背包（12-07 W1）：部件和环灯同 offer，卡片换成绿色「FREE GIFT · IN YOUR BAG」，无价格、无 NEED；
	                                        offer ↔ gift（tier、lite、homeColor 相同）只换卡，部件不动；属性 State = "Gift"
	  { mode = "offer", tier, skin = "mars", shiny?, name?, price? }  12-13 一台一件（P.SKIN = true）：台上是套装件（PartsSets，带闪光材质），
	                                        不建部件；tier = 光柱档位（环灯 / 卡片颜色）；光柱直接是常驻标记（揭晓的大特效在 RollReveal 品级爆点里）；
	                                        模型仍叫 Display（买下缩小、幂等判断照旧），属性 Skin = 套装名；sold 不需要 skin
	  st.shiny（可选 0 / 1 / 2）：台上那件（部件或套装件）加闪光外观（B.applyShiny，同一件只加一次）
	  opts.homeColor（燃料舱家园色带）、opts.lite（邻居简化版：不挂卡片、光柱、点光源）
	悬浮部件带 SpinFX 标签（客户端自转）。
	12-14 D1_星球套装方案 5.2：
	  第 1 条 买下后台子空置：逻辑买下后直接 setState{ mode = "idle" }（不再 sold）；idle 清掉部件 / 套装件、价格卡、光柱、点光源、属性 Skin，环灯回待机色。
	  第 3 条 P.TIERED = true：不再挂精英以上的常驻光柱；环灯只有传说以上或闪光才发光（闪光金、超级闪光粉，其余品级色），
	         基础–史诗原版环灯是不发光的品级色细线 —— 这一圈就是「常驻标记」（揭晓光柱在 RollReveal，2 s 内退掉）。
	  第 5 条 P.BOX：台上显示大小只由部位决定（最长边：鼻锥 3.0、燃料舱 3.6、发动机 3.2、尾翼 3.0 格），和品级 / 套装 / 闪光 / 排无关。
	  第 6 条 价格卡变体角标（U-G1 已确认）：st.shiny = 1 左上金色「SHINY」角标 + 金色外光；2 = 彩虹「SUPER」角标 + 彩虹外光；
	         名字去掉逻辑加的「SHINY / SUPER SHINY」前缀；卡底色仍按品级。大卡、紧凑卡都有。
	  第 4 条 套装件价格卡（U-G5 A，12-14 制作人审：不加套装色）：st.skin 有值时第一行换成「行星图标 + MARS SET」（品级字色），
	         卡底 / 边框 / 外光仍按品级；st.new = true（还没拥有这件）右上红色 NEW 角标。大卡、紧凑卡都有。台上不加任何套装标记（B 去掉）。
	12-05 幂等（逻辑会话要求）：状态键存在属性 StateKey 上（mode / tier / name / price / need / lite / homeColor）。
	  键完全相同且台上东西都在 → 直接返回，不重建（部件不跳、自转不重来、价格卡不再弹）；
	  只有价格 / 名字 / NEED 变了（mode、tier、lite、homeColor 相同，部件还在）→ 只换价格卡，部件和光柱不动；其余情况整台重建。

M2 S1 阶梯部件区（原画 A-C5）：P.buildPad(PC, slot, parent, name, { row = k }) 按排建台，
台面 / 悬浮区 / 价格卡高度取 P.ROWS[k]，记在属性 Row / Top / CardBottom / Compact / Style 上；第 2–4 排用紧凑卡。
不传 opts（P0 验收台）时仍是旧台：台高 2.15、悬浮 2.6、卡底 6.7。
st.need（还差的金币，买得起或基础件为 nil）：价格变红，卡片下方挂一条「NEED 18,600 · GET COINS」（A-F1-1 U2）。
P.setRows(rollArea, n, animate)：第 n 排以后的台沉到地板下、暗门合上（属性 Shown = false）；animate = true 时新升起的排播 F3 演出
	（约 2 秒：暗门向两侧滑开 → 台子带蒸汽升起、环灯青色扫过 → 暗门淡出）。演出由调用端（客户端）跑，服务器只设终态。
	P.riseFrame(rollArea, k, a)：把第 k 排摆到演出进度 a（0–1），演出和截图共用。
12-01 成品：第 3 排升级台（石墨底座 + 白台身 + 4 根镀铬支撑臂）、第 4 排 Robux 豪华台（紫晶台身 + 金包边 + 金顶 + 底座 8 个喷口冒金色光点 + 金色光幕 + R$ 铭牌）；
	紧凑卡按排放大（P.ROWS[k].scale）；默认价格读 logic.Economy.PRICE（读不到才用 P.PRICES），数字格式同 UIStyle.fmt（1,500 / 21K / 1.2M）。
]]

local B = require(script.Parent.BuildLib)
local hex = B.hex
local C = B.C
local V = Vector3.new
local NEON = Enum.Material.Neon
local CS = game:GetService("CollectionService")
local RS = game:GetService("RunService")

local P = {}
P.SKIN = true -- 12-13：认 st.skin（套装件上台）。逻辑看到它才传 skin，并去掉临时告示牌 _TempSkinOffer
P.SLOTS = { "nose", "tank", "engine", "fins" }
P.SLOT_NAMES = { nose = "NOSE", tank = "TANK", engine = "ENGINE", fins = "FINS" }
P.NAMES = {
	nose = { "Basic Nose Cone", "Aerodynamic Nose Cone", "Golden Nose Cone", "Meteor Nose Cone", "Crown Nose Cone" },
	tank = { "Basic Fuel Tank", "Large Fuel Tank", "Mega Fuel Tank", "Cryo Fuel Tank", "Antimatter Fuel Tank" },
	engine = { "Basic Engine", "Turbo Engine", "Plasma Engine", "Ion Engine", "Warp Engine" },
	fins = { "Basic Fins", "Swept Fins", "Grid Fins", "Blade Fins", "Star Fins" },
}
P.PRICES = { nose = { 0, 40, 150, 4000, 15000 }, tank = { 0, 50, 180, 5000, 18000 }, engine = { 0, 60, 220, 5600, 21000 }, fins = { 0, 30, 100, 3200, 10500 } }
do -- 数值以 Economy 为准（接口约定 3）；读不到（例如 P0 验收台单独克隆）才用上面的旧值
	local logic = script.Parent:FindFirstChild("logic")
	local eco = logic and logic:FindFirstChild("Economy")
	local ok, E = pcall(function() return eco and require(eco) end)
	if ok and E and E.PRICE then P.PRICES = E.PRICE end
end
-- 大数字格式，和 UIStyle.fmt 一致：1,234 / 12.4K / 1.2M
function P.fmt(n)
	n = math.floor(n + 0.5)
	if n >= 1e6 then return (string.format("%.1fM", n / 1e6):gsub("%.0M", "M")) end
	if n >= 1e4 then return (string.format("%.1fK", n / 1e3):gsub("%.0K", "K")) end
	local str = tostring(n)
	return (str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
P.RING = {
	idle = { Color = hex("4A5578"), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	rolling = { Color = C.cyan, Material = NEON, Transparency = 0.2 },
	sold = { Color = hex("2A2E44"), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
}
P.FLOAT_Y = 2.6 -- 悬浮区底部（离地，旧台）
P.FLOAT_H = 3.2 -- 悬浮区高度上限
P.TIERED = true -- 12-14 5.2 第 3 条（见文件头）
P.BOX = { nose = 3.0, tank = 3.6, engine = 3.2, fins = 3.0 } -- 12-14 5.2 第 5 条：每个部位的显示框（最长边，格）
-- 阶梯部件区四排（A-C5 定稿）：台面高、价格卡底边、是否紧凑卡、台座样式
P.ROWS = {
	{ top = 1.4, card = 6.0, compact = false, style = "plain", scale = 1 },
	{ top = 2.4, card = 8.8, compact = true, style = "plain", scale = 1 }, -- 卡底按默认相机（高 13、z −1）视线错开，相邻两排至少隔约 1°
	{ top = 3.4, card = 11.3, compact = true, style = "upgraded", scale = 1.15 },
	{ top = 4.4, card = 14.8, compact = true, style = "premium", scale = 1.3 },
}
P.HIDE_DEPTH = 0.6 -- 隐藏时台顶低于地面的深度

------------------------------------------------------------------ 价格卡（BillboardGui）
local RAR = {
	{ label = "BASIC", top = hex("8E9AB0"), bot = hex("3B4258"), stroke = hex("D7DEEA"), rc = hex("E6ECF5") },
	{ label = "ADVANCED", top = hex("2F8CFF"), bot = hex("102C6E"), stroke = hex("6DB5FF"), rc = hex("9ED0FF") },
	{ label = "ELITE", top = hex("FFC53D"), bot = hex("3A2508"), stroke = hex("FFE08A"), rc = hex("FFE7A3") },
	{ label = "EPIC", top = hex("A45CFF"), bot = hex("2A0F5E"), stroke = hex("D2A8FF"), rc = hex("E3C8FF") },
	{ label = "LEGEND", top = hex("FF9A2E"), bot = hex("4A1A06"), stroke = hex("FFD27A"), rc = hex("FFE3B0") },
}
P.RARITY = RAR -- 组装舱部件坞铭牌（AssemblyBay）用同一套稀有度配色

local function label(parent, text, y, h, color, font, strokeT)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0.04, y)
	t.Size = UDim2.fromScale(0.92, h)
	t.Text = text
	t.Font = font or Enum.Font.FredokaOne
	t.TextColor3 = color
	t.TextScaled = true
	t.ZIndex = 3
	t.Parent = parent
	if strokeT then
		local s = Instance.new("UIStroke")
		s.Color = hex("101326")
		s.Thickness = strokeT
		s.Parent = t
	end
	return t
end

local function darkCard(bb, text, stroke, color, compact, k)
	k = k or 1
	bb.Size = compact and UDim2.fromScale(3.6 * k, 1.5 * k) or UDim2.fromScale(4.4, 1.9)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = hex("16182E")
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.25, 0)
	local s = Instance.new("UIStroke", f)
	s.Color = stroke
	s.Thickness = 3
	label(f, text, 0.12, 0.76, color)
end

local RED = hex("FF5E5E")
local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- 买不起：卡片下方的「NEED x · GET COINS」条（单独一个 BillboardGui，挂在同一个锚点上，往下偏移）
local function needTag(att, need, cardH, compact, k)
	k = k or 1
	local bb = Instance.new("BillboardGui")
	bb.Name = "NeedTag"
	bb.LightInfluence = 0
	bb.MaxDistance = 90
	local w, h = (compact and 4.8 or 6.4) * k, (compact and 0.62 or 0.78) * k
	bb.Size = UDim2.fromScale(w, h)
	bb.StudsOffset = Vector3.new(0, -(cardH / 2 + h / 2 + 0.05), 0)
	bb.Parent = att
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = hex("2A0E0E")
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
	local s = Instance.new("UIStroke", f)
	s.Color = RED
	s.Thickness = 2
	local t = label(f, "NEED " .. P.fmt(need), 0.12, 0.76, hex("FFB3B3"), Enum.Font.FredokaOne, 1.5)
	t.Position = UDim2.fromScale(0.05, 0.12)
	t.Size = UDim2.fromScale(0.5, 0.76)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local chip = Instance.new("Frame")
	chip.AnchorPoint = Vector2.new(1, 0.5)
	chip.Position = UDim2.fromScale(0.97, 0.5)
	chip.Size = UDim2.fromScale(0.4, 0.78)
	chip.BackgroundColor3 = hex("3BD85C")
	chip.ZIndex = 3
	chip.Parent = f
	Instance.new("UICorner", chip).CornerRadius = UDim.new(0.5, 0)
	local ct = label(chip, "GET COINS", 0.1, 0.8, hex("0E2A12"), Enum.Font.FredokaOne)
	ct.Position = UDim2.fromScale(0.06, 0.1)
	ct.Size = UDim2.fromScale(0.88, 0.8)
	return bb
end

-- 紧凑卡（第 2–4 排）：只有名字 + 价格，4.8 × 2.2
local setRow -- 12-14 5.2 第 4 条：套装件「MARS SET」行，定义在下面（newTag 旁），紧凑卡先声明
local function compactCard(bb, st, k)
	k = k or 1
	bb.Size = UDim2.fromScale(4.8 * k, 2.2 * k)
	local r = RAR[st.tier]
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 0.84)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.ZIndex = 2
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.22, 0)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(r.top, r.bot)
	grad.Parent = f
	local stroke = Instance.new("UIStroke", f)
	stroke.Color = r.stroke
	stroke.Thickness = st.tier >= 3 and 4 or 3
	local ptr = Instance.new("Frame")
	ptr.AnchorPoint = Vector2.new(0.5, 0.5)
	ptr.Position = UDim2.fromScale(0.5, 0.84)
	ptr.Size = UDim2.fromScale(0.08, 0.17)
	ptr.Rotation = 45
	ptr.BackgroundColor3 = r.bot
	ptr.BorderSizePixel = 0
	ptr.ZIndex = 1
	ptr.Parent = bb
	Instance.new("UIAspectRatioConstraint", ptr).AspectRatio = 1
	local set = st.skin ~= nil -- 12-14 5.2 第 4 条：套装件第一行「MARS SET」，名字缩一号放第二行
	if set then setRow(f, st, r.rc, 0.05, 0.26) end
	label(f, st.name, set and 0.32 or 0.06, set and 0.28 or 0.46, Color3.new(1, 1, 1), Enum.Font.FredokaOne, 2)
	if st.tier == 1 then
		label(f, "FREE", set and 0.62 or 0.56, set and 0.32 or 0.36, hex("E6ECF5"), Enum.Font.FredokaOne, 2)
	else -- 实心金币 + 价格（和大卡同一种金币）
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromScale(0.04, set and 0.62 or 0.56)
		row.Size = UDim2.fromScale(0.92, set and 0.32 or 0.36)
		row.ZIndex = 3
		row.Parent = f
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0.03, 0)
		list.Parent = row
		local coin = Instance.new("Frame")
		coin.Size = UDim2.fromScale(0.16, 0.8)
		coin.BackgroundColor3 = hex("FFC53D")
		coin.ZIndex = 4
		coin.Parent = row
		Instance.new("UIAspectRatioConstraint", coin).AspectRatio = 1
		Instance.new("UICorner", coin).CornerRadius = UDim.new(1, 0)
		local cs = Instance.new("UIStroke", coin)
		cs.Color = hex("A26A00")
		cs.Thickness = 2
		local price = Instance.new("TextLabel")
		price.BackgroundTransparency = 1
		price.Size = UDim2.fromScale(0.5, 1)
		price.Text = P.fmt(st.price)
		price.Font = Enum.Font.FredokaOne
		price.TextColor3 = st.need and RED or hex("FFD84A")
		price.TextScaled = true
		price.ZIndex = 4
		price.Parent = row
		local ps = Instance.new("UIStroke", price)
		ps.Color = hex("101326")
		ps.Thickness = 2
	end
end

-- 12-14 5.2 第 6 条：价格卡变体角标 + 外光（U-G1 R.card 第 4 参数同一套样式；f = 卡面 Frame）
local RB_KP = { "FF5E7A", "FFB33D", "FFE14D", "3BD85C", "3EA0FF", "A46BFF" }
local function rainbowSeq()
	local kp = {}
	for i, h in ipairs(RB_KP) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (#RB_KP - 1), hex(h)) end
	return ColorSequence.new(kp)
end
local function variantDeco(bb, f, shiny)
	shiny = tonumber(shiny) or 0
	if shiny <= 0 then return end
	local super = shiny >= 2
	-- 外光：卡面后面一圈粗描边（超级闪光彩虹渐变描边）
	local g = Instance.new("Frame")
	g.Name = "VariantGlow"
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromScale(0.5, f.Size.Y.Scale / 2)
	g.Size = UDim2.fromScale(1, f.Size.Y.Scale)
	g.BackgroundTransparency = 1
	g.ZIndex = 1
	g.Parent = bb
	Instance.new("UICorner", g).CornerRadius = UDim.new(0.22, 0)
	local gs = Instance.new("UIStroke", g)
	gs.Thickness = 9
	gs.Transparency = 0.25
	gs.Color = super and Color3.new(1, 1, 1) or hex("FFD34A")
	if super then
		local gg = Instance.new("UIGradient")
		gg.Color = rainbowSeq()
		gg.Parent = gs
	end
	-- 左上角胶囊角标：底色渐变在 Frame 上，字另起一层（同一 TextLabel 上 UIGradient + UIStroke 会让字消失）
	local b = Instance.new("Frame")
	b.Name = "VariantTag"
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Position = UDim2.fromScale(-0.03, 0.02)
	b.Size = UDim2.fromScale(super and 0.34 or 0.31, 0.24 / math.max(f.Size.Y.Scale, 0.5))
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.ZIndex = 6
	b.Parent = bb
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local bs = Instance.new("UIStroke", b)
	bs.Color = hex("16162A")
	bs.Thickness = 2.5
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local bg = Instance.new("UIGradient")
	if super then
		bg.Color = rainbowSeq()
	else
		bg.Color = ColorSequence.new(hex("FFF4B8"), hex("E8A317"))
		bg.Rotation = 90
	end
	bg.Parent = b
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.86, 0.8)
	t.Position = UDim2.fromScale(0.07, 0.1)
	t.Text = super and "SUPER" or "SHINY"
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = 7
	t.Parent = b
	local ts = Instance.new("UIStroke", t)
	ts.Color = hex("16162A")
	ts.Thickness = 2
end
-- 逻辑在名字前加的变体前缀（WorkshopView）：卡上改用角标，名字去掉前缀
local function plainName(name)
	if type(name) ~= "string" then return name end
	return (name:gsub("^SUPER SHINY ", ""):gsub("^SHINY ", ""))
end

-- 12-14 5.2 第 4 条：套装件价格卡第一行「行星图标 + MARS SET」（品级字色，不引入套装色）；NEW 角标
local PLANET_ICON = "rbxassetid://85451230266026" -- 同 UIStyle R.ICONS.planet
setRow = function(f, st, color, y, h) -- 前面 local setRow 已声明（紧凑卡在上面就要用）
	local row = Instance.new("Frame")
	row.Name = "SetRow"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0.04, y)
	row.Size = UDim2.fromScale(0.92, h)
	row.ZIndex = 3
	row.Parent = f
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0.02, 0)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Image = PLANET_ICON
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Size = UDim2.fromScale(0.16, 1)
	icon.LayoutOrder = 1
	icon.ZIndex = 4
	icon.Parent = row
	Instance.new("UIAspectRatioConstraint", icon).AspectRatio = 1
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.78, 1)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Text = string.upper(tostring(st.skin)) .. " SET"
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.LayoutOrder = 2
	t.ZIndex = 4
	t.Parent = row
	local ts = Instance.new("UIStroke", t)
	ts.Color = hex("101326")
	ts.Thickness = 1.5
end
local function newTag(bb, f)
	local b = Instance.new("Frame")
	b.Name = "NewTag"
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.fromScale(1.03, 0.02)
	b.Size = UDim2.fromScale(0.24, 0.22 / math.max(f.Size.Y.Scale, 0.5))
	b.BackgroundColor3 = hex("FF3B4E")
	b.ZIndex = 6
	b.Parent = bb
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local bs = Instance.new("UIStroke", b)
	bs.Color = hex("16162A")
	bs.Thickness = 2.5
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.8, 0.78)
	t.Position = UDim2.fromScale(0.1, 0.11)
	t.Text = "NEW"
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = 7
	t.Parent = b
	local ts = Instance.new("UIStroke", t)
	ts.Color = hex("16162A")
	ts.Thickness = 2
end

local giftCard
-- 新手礼物卡（W1）：翡翠绿渐变 + 金描边，礼盒图标 +「FREE GIFT」/ 部件名 /「IN YOUR BAG」；紧凑卡只有两行
local GIFT = { top = hex("34D58A"), bot = hex("0A4631"), stroke = hex("FFD84A"), rc = hex("FFF1B0") }
local function giftIcon(parent, x, y, s)
	local box = Instance.new("Frame") -- 礼盒：金色方块 + 白色十字丝带 + 顶上两片蝴蝶结
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(x, y)
	box.Size = UDim2.fromScale(s, s)
	box.BackgroundColor3 = hex("FFC53D")
	box.ZIndex = 4
	box.Parent = parent
	local ar = Instance.new("UIAspectRatioConstraint", box)
	ar.DominantAxis = Enum.DominantAxis.Height -- 按卡片高度定大小
	Instance.new("UICorner", box).CornerRadius = UDim.new(0.18, 0)
	local bs = Instance.new("UIStroke", box)
	bs.Color = hex("101326")
	bs.Thickness = 2
	local function bar(px, py, sx, sy, rot)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(px, py)
		f.Size = UDim2.fromScale(sx, sy)
		f.Rotation = rot or 0
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.ZIndex = 5
		f.Parent = box
		return f
	end
	bar(0.5, 0.5, 0.22, 1)
	bar(0.5, 0.38, 1, 0.2)
	for _, side in { -1, 1 } do
		local bow = bar(0.5 + side * 0.17, -0.06, 0.32, 0.2, side * 30)
		Instance.new("UICorner", bow).CornerRadius = UDim.new(0.5, 0)
	end
end

function giftCard(bb, st, compact, k)
	k = k or 1
	if compact then
		bb.Size = UDim2.fromScale(4.8 * k, 2.2 * k)
	else
		bb.Size = UDim2.fromScale(6.4, 3.3)
	end
	local hgt = compact and 0.84 or 0.86
	local g = Instance.new("Frame") -- 柔和外发光（和精英卡同一手法，换成翡翠绿）
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromScale(0.5, hgt / 2)
	g.Size = UDim2.fromScale(1, hgt)
	g.BackgroundColor3 = GIFT.top
	g.BackgroundTransparency = 0.55
	g.ZIndex = 1
	g.Parent = bb
	Instance.new("UICorner", g).CornerRadius = UDim.new(0.22, 0)
	local gs = Instance.new("UIStroke", g)
	gs.Color = GIFT.top
	gs.Thickness = compact and 7 or 10
	gs.Transparency = 0.5
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, hgt)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.ZIndex = 2
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(compact and 0.22 or 0.2, 0)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(GIFT.top, GIFT.bot)
	grad.Parent = f
	local stroke = Instance.new("UIStroke", f)
	stroke.Color = GIFT.stroke
	stroke.Thickness = 4
	local ptr = Instance.new("Frame")
	ptr.AnchorPoint = Vector2.new(0.5, 0.5)
	ptr.Position = UDim2.fromScale(0.5, hgt)
	ptr.Size = UDim2.fromScale(compact and 0.08 or 0.09, 0.17)
	ptr.Rotation = 45
	ptr.BackgroundColor3 = GIFT.bot
	ptr.BorderSizePixel = 0
	ptr.ZIndex = 1
	ptr.Parent = bb
	Instance.new("UIAspectRatioConstraint", ptr).AspectRatio = 1
	if compact then
		giftIcon(f, 0.13, 0.3, 0.3)
		local t = label(f, "FREE GIFT", 0.06, 0.46, GIFT.rc, Enum.Font.FredokaOne, 2)
		t.Position = UDim2.fromScale(0.24, 0.06)
		t.Size = UDim2.fromScale(0.72, 0.46)
		label(f, "IN YOUR BAG", 0.56, 0.36, Color3.new(1, 1, 1), Enum.Font.FredokaOne, 2)
	else
		giftIcon(f, 0.17, 0.2, 0.26)
		local t = label(f, "FREE GIFT", 0.05, 0.26, GIFT.rc, Enum.Font.FredokaOne, 1.5)
		t.Position = UDim2.fromScale(0.27, 0.05)
		t.Size = UDim2.fromScale(0.62, 0.26)
		label(f, st.name or "", 0.32, 0.34, Color3.new(1, 1, 1), Enum.Font.FredokaOne, 2)
		label(f, "IN YOUR BAG", 0.69, 0.22, GIFT.rc, Enum.Font.GothamBold)
	end
end

function P.card(att, st, compact, k)
	local bb = Instance.new("BillboardGui")
	bb.Name = "PriceCard"
	bb.LightInfluence = 0
	bb.MaxDistance = 90
	bb.Parent = att
	if st.mode == "sold" then
		darkCard(bb, "SOLD", hex("4E5380"), hex("A9B0FF"), compact, k)
		return bb
	elseif st.mode == "gift" then
		giftCard(bb, st, compact, k)
		return bb
	elseif st.mode == "rolling" then
		darkCard(bb, "? ? ?", C.cyan, hex("BFF6FF"), compact, k)
		return bb
	end
	if (tonumber(st.shiny) or 0) > 0 then
		st = table.clone(st)
		st.name = plainName(st.name)
	end
	if compact then
		compactCard(bb, st, k)
		local f = bb:FindFirstChildOfClass("Frame")
		if f then
			variantDeco(bb, f, st.shiny)
			if st.new and st.skin then newTag(bb, f) end
		end
		return bb
	end
	bb.Size = UDim2.fromScale(6.4, 3.3)
	local r = RAR[st.tier]
	if st.tier == 3 then -- 精英外发光
		local g = Instance.new("Frame")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale(0.5, 0.43)
		g.Size = UDim2.fromScale(1.0, 0.86)
		g.BackgroundColor3 = r.top
		g.BackgroundTransparency = 0.5
		g.ZIndex = 1
		g.Parent = bb
		Instance.new("UICorner", g).CornerRadius = UDim.new(0.22, 0)
		local gs = Instance.new("UIStroke", g)
		gs.Color = r.top
		gs.Thickness = 10
		gs.Transparency = 0.45
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 0.86)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.ZIndex = 2
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.2, 0)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(r.top, r.bot)
	grad.Parent = f
	local stroke = Instance.new("UIStroke", f)
	stroke.Color = r.stroke
	stroke.Thickness = (st.tier == 3) and 4 or 3
	local ptr = Instance.new("Frame") -- 指示小三角
	ptr.AnchorPoint = Vector2.new(0.5, 0.5)
	ptr.Position = UDim2.fromScale(0.5, 0.86)
	ptr.Size = UDim2.fromScale(0.09, 0.17)
	ptr.Rotation = 45
	ptr.BackgroundColor3 = r.bot
	ptr.BorderSizePixel = 0
	ptr.ZIndex = 1
	ptr.Parent = bb
	Instance.new("UIAspectRatioConstraint", ptr).AspectRatio = 1

	if st.skin then -- 12-14 5.2 第 4 条：套装件第一行「行星图标 + MARS SET」代替品级字
		setRow(f, st, r.rc, 0.05, 0.24)
	else
		label(f, r.label, 0.05, 0.24, r.rc, Enum.Font.FredokaOne, 1.5)
	end
	label(f, st.name, 0.29, 0.36, Color3.new(1, 1, 1), Enum.Font.FredokaOne, 2)
	if st.tier == 1 then
		label(f, "FREE · UNLIMITED", 0.68, 0.22, hex("E6ECF5"), Enum.Font.GothamBold)
	else
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromScale(0.04, 0.66)
		row.Size = UDim2.fromScale(0.92, 0.28)
		row.ZIndex = 3
		row.Parent = f
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0.03, 0)
		list.Parent = row
		local coin = Instance.new("Frame")
		coin.Size = UDim2.fromScale(0.13, 0.82)
		coin.BackgroundColor3 = hex("FFC53D")
		coin.ZIndex = 4
		coin.Parent = row
		Instance.new("UIAspectRatioConstraint", coin).AspectRatio = 1
		Instance.new("UICorner", coin).CornerRadius = UDim.new(1, 0)
		local cs = Instance.new("UIStroke", coin)
		cs.Color = hex("A26A00")
		cs.Thickness = 2
		local price = Instance.new("TextLabel")
		price.BackgroundTransparency = 1
		price.Size = UDim2.fromScale(0.36, 1)
		price.Text = P.fmt(st.price)
		price.Font = Enum.Font.FredokaOne
		price.TextColor3 = st.need and RED or hex("FFD84A")
		price.TextScaled = true
		price.ZIndex = 4
		price.Parent = row
		local ps = Instance.new("UIStroke", price)
		ps.Color = hex("101326")
		ps.Thickness = 2
	end
	variantDeco(bb, f, st.shiny)
	if st.new and st.skin then newTag(bb, f) end
	return bb
end

------------------------------------------------------------------ 悬浮部件
-- 部件正面（舷窗）朝出生点一侧：FACE = 台心转 180°
-- skin（可选）= 套装名：建套装件（高度按 3 档，反正要缩到 FLOAT_H），尾翼同样配一根石墨芯
function P.display(slot, tier, PC, homeColor, parent, floatY, skin)
	floatY = floatY or P.FLOAT_Y
	local FACE = PC * CFrame.Angles(0, math.pi, 0)
	local d
	if skin then
		if slot == "fins" then
			d = B.model("FinsDisplay", parent)
			B.cylAt(4, 0, 4, FACE * CFrame.new(0, -1.5, 0), { Name = "Core", Color = C.graphite2 }, d)
			B.skinPart("fins", 3, skin, FACE, d, homeColor or hex("3BD85C"))
		else
			d = B.skinPart(slot, 3, skin, FACE, parent, homeColor or hex("3BD85C"))
		end
		d:SetAttribute("Skin", skin)
	elseif slot == "nose" then
		d = B.nose(tier, FACE, parent)
	elseif slot == "tank" then
		d = B.tank(tier, FACE, homeColor or hex("3BD85C"), parent)
	elseif slot == "engine" then
		d = B.engine(tier, FACE, parent)
	else
		d = B.model("FinsDisplay", parent)
		B.cylAt(4, 0, 4, FACE * CFrame.new(0, -1.5, 0), { Name = "Core", Color = C.graphite2 }, d)
		B.fins(tier, FACE, d)
	end
	local _, size0 = d:GetBoundingBox()
	local scale
	if P.BOX then -- 12-14 5.2 第 5 条：按部位的显示框等比缩放（最长边 = P.BOX[slot]）
		scale = d:GetScale() * P.BOX[slot] / math.max(size0.X, size0.Y, size0.Z)
	else
		scale = math.min(({ nose = 0.75, tank = 0.8, engine = 0.8, fins = 0.6 })[slot], P.FLOAT_H / size0.Y)
	end
	d:ScaleTo(scale)
	local bcf, bsize = d:GetBoundingBox()
	local target = PC * CFrame.new(0, floatY + bsize.Y / 2, 0)
	d:PivotTo(d:GetPivot() + (target.Position - bcf.Position))
	B.decoAll(d)
	-- 自转轴心 = 台心竖线；去掉部件内部的旋转标签，避免嵌套自转
	for _, x in ipairs(d:GetDescendants()) do
		if x:IsA("Model") then CS:RemoveTag(x, "SpinFX") end
	end
	d.WorldPivot = CFrame.new(target.Position) * (PC - PC.Position)
	d:SetAttribute("SpinSpeed", 0.9)
	CS:AddTag(d, "SpinFX")
	d.Name = "Display"
	return d
end

------------------------------------------------------------------ 台体（06_home_roll 和 P0 验收台共用）
-- PC = 台底中心：原石墨底座（黄虚线环）→ 白色圆筒 → 状态环灯 → 顶板（嵌全息盘），总高约 2.15；名牌朝 −Z
-- 阶梯部件区的台（S1 成品）：第 1–2 排朴素圆台；第 3 排升级台；第 4 排 Robux 豪华台
local GOLD, GOLD_D, VIOLET = hex("FFD84A"), hex("E0A92A"), hex("6A3BD6")
local function goldEmitter(att)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "GoldMotes"
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(hex("FFE9A0"), GOLD)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.2, 1.8)
	pe.Speed = NumberRange.new(2.5, 3.5)
	pe.SpreadAngle = Vector2.new(8, 8)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Rate = 4
	pe.Parent = att
	return pe
end

local function buildRowPad(PC, slot, parent, name, row, lite)
	local R = P.ROWS[row]
	local top = R.top
	local pm = B.model(name)
	pm:SetAttribute("Slot", slot)
	pm:SetAttribute("Row", row)
	pm:SetAttribute("Top", top)
	pm:SetAttribute("CardBottom", R.card)
	pm:SetAttribute("Compact", R.compact)
	pm:SetAttribute("CardScale", R.scale or 1)
	pm:SetAttribute("Style", R.style)
	pm:SetAttribute("Shown", true)
	local plateZ = 3.13
	if R.style == "plain" then -- 朴素圆台：圆柱台身 + 圆台面板，台面下沿一圈稀有度色细线（不发光）
		B.cylAt(4.4, 0, top - 0.47, PC, { Name = "Column", Color = hex("B9B3D6") }, pm)
		B.cylAt(5.25, top - 0.47, 0.07, PC, { Name = "RingLight", Color = P.RING.idle.Color }, pm)
		B.cylAt(5.2, top - 0.4, 0.4, PC, { Name = "Cap", Color = hex("E2DEF0") }, pm)
		B.cylAt(3.0, top, 0.03, PC, { Name = "HoloDisc", Color = hex("6C6496"), Transparency = 0.6 }, pm)
		plateZ = 2.25
	elseif R.style == "upgraded" then -- 升级台：石墨底座 + 白台身 + 4 根镀铬支撑臂 + 稀有度环灯 + 石墨顶板
		B.cylAt(6.2, 0, 0.5, PC, { Name = "Base", Color = C.graphite }, pm)
		B.cylAt(5.0, 0.5, top - 0.82, PC, { Name = "Column", Color = C.white }, pm)
		for k = 0, 3 do
			local a = math.rad(45 + 90 * k)
			local p0 = (PC * CFrame.new(math.cos(a) * 2.95, 0.5, math.sin(a) * 2.95)).Position
			local p1 = (PC * CFrame.new(math.cos(a) * 2.6, top - 0.45, math.sin(a) * 2.6)).Position
			B.beamBetween(p0, p1, 0.24, 0.24, { Name = "Strut", Color = hex("D5DAE3"), Material = Enum.Material.Metal, Reflectance = 0.1 }, pm)
		end
		B.cylAt(5.2, top - 0.32, 0.15, PC, { Name = "RingLight", Color = P.RING.idle.Color }, pm)
		B.cylAt(5.0, top - 0.17, 0.17, PC, { Name = "Cap", Color = C.graphite }, pm)
		B.cylAt(3.0, top, 0.05, PC, { Name = "HoloDisc", Color = C.teal, Material = NEON, Transparency = 0.6 }, pm)
	else -- Robux 豪华台
		B.cylAt(7.0, 0, 0.6, PC, { Name = "Base", Color = C.graphite }, pm)
		B.cylAt(7.1, 0.52, 0.08, PC, { Name = "BaseTrim", Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.15 }, pm)
		B.cylAt(7.1, -0.02, 0.06, PC, { Name = "UnderGlow", Color = GOLD, Material = NEON, Transparency = 0.35 }, pm)
		for k = 0, 7 do
			local a = math.rad(22.5 + 45 * k)
			local N = PC * CFrame.new(math.cos(a) * 3.05, 0, math.sin(a) * 3.05)
			B.cylAt(0.55, 0.6, 0.3, N, { Name = "Nozzle", Color = C.graphite3 }, pm)
			local tip = B.cylAt(0.42, 0.9, 0.05, N, { Name = "NozzleTip", Color = GOLD, Material = NEON }, pm)
			if not lite then
				local att = Instance.new("Attachment")
				att.Name = "Motes"
				att.Parent = tip
				goldEmitter(att)
			end
		end
		B.cylAt(4.8, 0.6, top - 0.92, PC, { Name = "Column", Color = VIOLET, Material = Enum.Material.Glass, Transparency = 0.05 }, pm)
		for _, yb in ipairs({ 1.1, top - 0.77 }) do
			B.cylAt(4.9, yb, 0.14, PC, { Name = "GoldBand", Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.15 }, pm)
		end
		B.cylAt(5.2, top - 0.32, 0.15, PC, { Name = "RingLight", Color = P.RING.idle.Color }, pm)
		B.cylAt(5.0, top - 0.17, 0.17, PC, { Name = "Cap", Color = GOLD_D, Material = Enum.Material.Metal, Reflectance = 0.12 }, pm)
		B.cylAt(3.0, top, 0.05, PC, { Name = "HoloDisc", Color = C.teal, Material = NEON, Transparency = 0.6 }, pm)
		local tag = B.box(V(0.9, 0.5, 0.1), PC * CFrame.new(0, 1.75, -2.43), { Name = "RobuxTag", Color = GOLD }, pm)
		B.surfaceText(tag, Enum.NormalId.Front, { { text = "R$", color = hex("3A2508") } }, { pps = 60 })
		-- 金色光幕：底座边缘向上渐隐（Beam，两组交叉朝向）
		local base = pm:FindFirstChild("Base")
		for k = 0, 1 do
			local a0 = Instance.new("Attachment")
			a0.Name = "AuraB" .. k
			a0.Parent = base
			a0.WorldPosition = (PC * CFrame.new(0, 0.3, 0)).Position
			local a1 = Instance.new("Attachment")
			a1.Name = "AuraT" .. k
			a1.Parent = base
			a1.WorldPosition = (PC * CFrame.new(0, 3.75, 0)).Position -- 12-01 Loop1：高度减半、更透明，只做氛围
			local bm = Instance.new("Beam")
			bm.Name = "GoldAura"
			bm.Attachment0, bm.Attachment1 = a0, a1
			bm.FaceCamera = true
			bm.Width0, bm.Width1 = 7.2, 6.4
			bm.Color = ColorSequence.new(GOLD)
			bm.LightEmission = 0.6
			bm.LightInfluence = 0
			bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.6, 0.92), NumberSequenceKeypoint.new(1, 1) })
			bm.Parent = base
			if k == 1 then bm.Enabled = false end -- 只留一层；第二组预留给每 4 秒的脉冲
		end
	end
	local plate = B.box(V(2.4, 0.45, 0.12), PC * CFrame.new(0, 0.4, -plateZ), { Name = "SlotPlate", Color = C.graphite3 }, pm)
	B.surfaceText(plate, Enum.NormalId.Front, { { text = P.SLOT_NAMES[slot], color = hex("E6ECF5") } }, { pps = 50 })
	for _, x in ipairs(pm:GetDescendants()) do
		if x:IsA("BasePart") and (x.Name == "HoloDisc" or x.Name == "SlotPlate" or x.Name == "Strut" or x.Name == "Nozzle" or x.Name == "NozzleTip"
			or x.Name == "BaseTrim" or x.Name == "UnderGlow" or x.Name == "GoldBand" or x.Name == "RobuxTag") then B.deco(x) end
	end
	local att = Instance.new("Attachment")
	att.Name = "CardAnchor"
	att.Parent = pm:FindFirstChild("Cap")
	pm.WorldPivot = PC
	pm:SetAttribute("HomePivot", PC)
	pm.Parent = parent
	return pm
end

-- 暗门（第 2–4 排每座台一扇）：两块地板沿中缝向 ±X 滑开；PC = 台底中心
function P.buildDoor(PC, parent, name)
	local m = B.model(name)
	for _, sgn in ipairs({ -1, 1 }) do
		-- 12-03 防闪：门深 7.2 → 6.4（排距 6.5，前后排的门不再重叠在同一高度）；整体抬高到 0.06–0.12（部件区地面顶 0.06）
		local plate = B.box(V(3.6, 0.06, 6.4), PC * CFrame.new(sgn * 1.8, 0.09, 0), { Name = sgn < 0 and "DoorL" or "DoorR", Color = hex("D6D1EC") }, m)
		plate:SetAttribute("Side", sgn)
		B.box(V(0.16, 0.07, 6.4), PC * CFrame.new(sgn * 0.08, 0.11, 0), { Name = "Seam", Color = C.yellow }, plate)
	end
	-- 蒸汽：从门缝下冒出（演出时才开）
	local steam = B.box(V(0.2, 0.2, 0.2), PC * CFrame.new(0, 0.05, 0), { Name = "SteamAnchor", Transparency = 1 }, m)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Steam"
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(hex("F2F0FF"))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 4.5) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.0, 1.6)
	pe.Speed = NumberRange.new(3, 5)
	pe.SpreadAngle = Vector2.new(35, 35)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Rate = 0
	pe.Parent = steam
	for _, x in ipairs(m:GetDescendants()) do
		if x:IsA("BasePart") then B.deco(x) end
	end
	m.WorldPivot = PC
	m:SetAttribute("HomePivot", PC)
	m.Parent = parent
	return m
end

function P.buildPad(PC, slot, parent, name, opts)
	if opts and opts.row then return buildRowPad(PC, slot, parent, name or "PartPad", opts.row, opts.lite) end
	local pm = B.model(name or "PartPad")
	pm:SetAttribute("Slot", slot)
	B.cylAt(6.2, 0, 0.75, PC, { Name = "Base", Color = C.graphite }, pm)
	-- 11-25 用户要求：台座底部的黄色虚线去掉
	B.cylAt(5.0, 0.75, 1.0, PC, { Name = "Column", Color = C.white }, pm)
	B.cylAt(5.2, 1.75, 0.18, PC, { Name = "RingLight", Color = P.RING.idle.Color }, pm)
	local cap = B.cylAt(5.0, 1.93, 0.17, PC, { Name = "Cap", Color = C.graphite }, pm)
	B.cylAt(3.0, 2.10, 0.05, PC, { Name = "HoloDisc", Color = C.teal, Material = NEON, Transparency = 0.6 }, pm)
	local plate = B.box(V(2.4, 0.45, 0.12), PC * CFrame.new(0, 0.4, -3.13), { Name = "SlotPlate", Color = C.graphite3 }, pm)
	B.surfaceText(plate, Enum.NormalId.Front, { { text = P.SLOT_NAMES[slot], color = hex("E6ECF5") } }, { pps = 50 })
	for _, x in ipairs(pm:GetDescendants()) do
		if x:IsA("BasePart") and (x.Name == "Dash" or x.Name == "HoloDisc" or x.Name == "SlotPlate") then B.deco(x) end
	end
	local att = Instance.new("Attachment")
	att.Name = "CardAnchor"
	att.Parent = cap
	pm.WorldPivot = PC
	pm.Parent = parent
	return pm
end

------------------------------------------------------------------ 状态切换
local PSets -- 套装件库 PartsSets（第一次用到再 require）
local function clear(pad)
	local d = pad:FindFirstChild("Display")
	if d then d:Destroy() end
	local cap = pad:FindFirstChild("Cap")
	if cap then
		for _, x in ipairs(cap:GetChildren()) do
			if x:IsA("Beam") or (x:IsA("Attachment") and x.Name ~= "CardAnchor") then x:Destroy() end
		end
		local att = cap:FindFirstChild("CardAnchor")
		if att then
			for _, g in ipairs(att:GetChildren()) do g:Destroy() end
		end
	end
	local ring = pad:FindFirstChild("RingLight")
	if ring then
		for _, x in ipairs(ring:GetChildren()) do
			if x:IsA("Light") then x:Destroy() end
		end
		CS:RemoveTag(ring, "PulseFX")
	end
end

-- 精英光柱（12-01 Loop1）：新揭晓时高 48 全亮约 6 秒，之后收成高约 14、透明 0.7 的常驻档位标记（所有排一致）
P.PILLAR_FULL, P.PILLAR_MARK, P.PILLAR_SHOW = 48, 14, 6
local function pillarShape(cap, PC, top, h, t0, w)
	local a1, bm = cap:FindFirstChild("PillarTop"), cap:FindFirstChild("ElitePillar")
	if not (a1 and bm) then return end
	a1.Position = cap.CFrame:PointToObjectSpace((PC * CFrame.new(0, top + h, 0)).Position)
	bm.Width0, bm.Width1 = 4.6 * w, 3.6 * w
	bm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(0.5, t0 + (1 - t0) * 0.55), NumberSequenceKeypoint.new(1, 1) })
end

-- F4（12-01）：史诗 / 传说同一套两段式，更高更宽；传说光柱是彩虹色带
P.PILLAR_TIER = {
	[3] = { full = 48, mark = 14, w = 1 },
	[4] = { full = 64, mark = 17, w = 1.2 },
	[5] = { full = 84, mark = 20, w = 1.4 },
}
local function pillarColor(tier)
	if tier >= 5 then
		local hs = { "FF4D6D", "FF9A2E", "FFE14D", "4DE07A", "3EC5FF", "C46BFF" }
		local kp = {}
		for i, h in ipairs(hs) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (#hs - 1), hex(h)) end
		return ColorSequence.new(kp), hex("FFB347")
	end
	local c = B.TIER_COLOR[tier] or C.elite
	return ColorSequence.new(c), c
end

local function elitePillar(cap, ring, PC, top, reveal, tier)
	top = top or 2.15
	tier = tier or 3
	local spec = P.PILLAR_TIER[tier] or P.PILLAR_TIER[3]
	local cs, lc = pillarColor(tier)
	local a0 = Instance.new("Attachment")
	a0.Name = "PillarBottom"
	a0.Parent = cap
	a0.Position = cap.CFrame:PointToObjectSpace((PC * CFrame.new(0, top, 0)).Position)
	local a1 = Instance.new("Attachment")
	a1.Name = "PillarTop"
	a1.Parent = cap
	local bm = Instance.new("Beam")
	bm.Name = "ElitePillar"
	bm.Attachment0, bm.Attachment1 = a0, a1
	bm.FaceCamera = true
	bm.Color = cs
	if tier >= 5 then bm.Segments = 10 end
	bm.LightEmission = 0.5
	bm.LightInfluence = 0
	bm.Brightness = 1
	bm.Parent = cap
	local pl = Instance.new("PointLight")
	pl.Color = lc
	pl.Range = 10
	pl.Brightness = 0.8
	pl.Parent = ring
	local fullH = spec.full - top
	local sw = spec.w
	if reveal and RS:IsRunning() then
		pillarShape(cap, PC, top, fullH, 0.55, sw)
		task.delay(P.PILLAR_SHOW, function()
			local t0 = os.clock()
			while bm.Parent do
				local a = math.min((os.clock() - t0) / 0.6, 1)
				pillarShape(cap, PC, top, fullH + (spec.mark - fullH) * a, 0.55 + 0.15 * a, sw * (1 - 0.3 * a))
				pl.Brightness = 0.8 - 0.4 * a
				if a >= 1 then break end
				task.wait()
			end
		end)
	else -- 刷新重画（价格、金币变化）或编辑模式：直接是常驻标记
		pillarShape(cap, PC, top, spec.mark, 0.7, 0.7 * sw)
		pl.Brightness = 0.4
	end
end

-- 价格卡 + NEED 条（简化版和待机不挂）
local function hangCard(pad, cap, PC, st, compact)
	local mode = st.mode
	local att = cap:FindFirstChild("CardAnchor")
	if not att then
		att = Instance.new("Attachment")
		att.Name = "CardAnchor"
		att.Parent = cap
	end
	for _, g in ipairs(att:GetChildren()) do g:Destroy() end
	local bottom = pad:GetAttribute("CardBottom") or 6.7
	local k = pad:GetAttribute("CardScale") or 1
	local h = ((mode == "offer" or mode == "gift") and (compact and 2.2 or 3.3) or (compact and 1.5 or 1.9)) * (compact and k or 1)
	att.Position = cap.CFrame:PointToObjectSpace((PC * CFrame.new(0, bottom + h / 2, 0)).Position)
	P.card(att, st, compact, k)
	if mode == "offer" and st.need and st.tier > 1 then needTag(att, st.need, h, compact, compact and k or 1) end
end

-- body = 台上实物（offer / gift 都是「悬浮部件」，同一个 body）；后半段 = 卡片内容（含 mode）
local function keyOf(st, opts)
	local hc = opts.homeColor
	local kind = (st.mode == "offer" or st.mode == "gift") and "part" or st.mode
	if kind == "part" and st.skin then kind = "skin:" .. st.skin .. ":" .. tostring(st.shiny or 0) end -- 套装件的闪光在建模时加，算进 body
	local body = table.concat({ kind, tostring(st.tier), opts.lite and "lite" or "", typeof(hc) == "Color3" and hc:ToHex() or tostring(hc) }, "|")
	-- 12-14：闪光（角标）和 NEW 也算卡片内容，变了就换卡
	return body .. "|" .. st.mode .. "|" .. tostring(st.name) .. "|" .. tostring(st.price) .. "|" .. tostring(st.need)
		.. "|" .. tostring(st.shiny or 0) .. "|" .. tostring(st.new == true), body
end

local function stateName(st)
	if st.mode == "offer" then return "Tier" .. st.tier end
	return st.mode:sub(1, 1):upper() .. st.mode:sub(2)
end

function P.setState(pad, st, opts)
	opts = opts or {}
	local slot = pad:GetAttribute("Slot")
	local PC = pad:GetPivot()
	local top = pad:GetAttribute("Top") or 2.15
	local plain = pad:GetAttribute("Style") == "plain"
	local compact = pad:GetAttribute("Compact") == true
	local ring, cap, disc = pad:FindFirstChild("RingLight"), pad:FindFirstChild("Cap"), pad:FindFirstChild("HoloDisc")
	local prevState = pad:GetAttribute("State")
	local mode = st.mode
	local part = mode == "offer" or mode == "gift" -- 台上有悬浮部件
	local skin = nil -- 套装件（P.SKIN）：只在 offer 上；套装名不认识就退回部件外观并警告
	if mode == "offer" and type(st.skin) == "string" then
		if PSets == nil then
			local ok, m = pcall(require, script.Parent.PartsSets)
			PSets = ok and m or false
		end
		if PSets and PSets.has(st.skin) then
			skin = st.skin
		else
			warn("PartPad: unknown set skin " .. tostring(st.skin))
		end
	end
	local shiny = part and tonumber(st.shiny) or 0
	if mode == "offer" then
		st = table.clone(st)
		st.skin = skin
		st.name = st.name or P.NAMES[slot][st.tier]
		st.price = st.price or P.PRICES[slot][st.tier]
	elseif mode == "gift" then
		st = table.clone(st)
		st.name = st.name or P.NAMES[slot][st.tier]
		st.price, st.need = nil, nil
	end
	-- 幂等：同一状态不重建；只有价格卡内容变了就只换卡
	local key, body = keyOf(st, opts)
	local prevKey = pad:GetAttribute("StateKey")
	local att = cap and cap:FindFirstChild("CardAnchor")
	local intact = (not part or pad:FindFirstChild("Display") ~= nil)
		and (opts.lite or mode == "idle" or (att ~= nil and #att:GetChildren() > 0))
	local function shineOn() -- 部件的闪光不算进 body（RollReveal 揭晓时已经加过），这里补加；同一件只加一次
		local d = pad:FindFirstChild("Display")
		if d and shiny > 0 and B.applyShiny then B.applyShiny(d, shiny) end
	end
	-- 环灯（台上有部件时）。12-14 5.2 第 3 条（P.TIERED）：只有传说以上 / 闪光的环灯发光（常驻标记），基础–史诗原版是不发光的品级色细线。
	-- 闪光不算进 body，同一件只换卡时也要重刷（RollReveal 落定时先按不带闪光的 offer 建台，逻辑随后才传 st.shiny）
	local function paintRing()
		local mark = st.tier >= 5 or shiny > 0
		ring.Color = (P.TIERED and shiny >= 2) and hex("FF7CE0") or (P.TIERED and shiny == 1) and GOLD or B.TIER_COLOR[st.tier]
		local glow = if P.TIERED then mark else not plain -- 朴素台：稀有度色细线，不发光
		ring.Material = glow and NEON or Enum.Material.SmoothPlastic
		ring.Transparency = glow and 0.25 or 0
	end
	if prevKey and intact then
		if prevKey == key then shineOn() if part and P.TIERED then paintRing() end return end
		if part and prevKey:sub(1, #body + 1) == body .. "|" then -- 同一件部件：只换卡（lite 不挂卡，只改属性）
			shineOn()
			if P.TIERED then paintRing() end
			if not opts.lite then hangCard(pad, cap, PC, st, compact) end
			pad:SetAttribute("State", stateName(st))
			pad:SetAttribute("StateKey", key)
			return
		end
	end
	clear(pad)

	-- 环灯
	if part then
		paintRing()
	else
		local r = P.RING[mode] or P.RING.idle
		ring.Color, ring.Material, ring.Transparency = r.Color, r.Material, r.Transparency
	end
	if mode == "rolling" then
		ring:SetAttribute("PulseBase", 0.05)
		ring:SetAttribute("PulseAmp", 0.6)
		ring:SetAttribute("PulseSpeed", 14)
		CS:AddTag(ring, "PulseFX")
	end
	-- 全息盘
	disc.Transparency = (part or mode == "rolling") and 0.35 or (mode == "idle" and 0.6 or 0.85)

	-- 悬浮部件
	if part then
		P.display(slot, st.tier, PC, opts.homeColor, pad, top + 0.45, skin)
		shineOn()
	end
	pad:SetAttribute("Skin", skin)

	-- 价格卡 / 光柱（简化版不挂）
	if not opts.lite and mode ~= "idle" then
		hangCard(pad, cap, PC, st, compact)
		if part and st.tier >= 3 and not P.TIERED then elitePillar(cap, ring, PC, top, not skin and prevState ~= ("Tier" .. st.tier) and prevState ~= "Gift", st.tier) end
	end
	pad:SetAttribute("State", stateName(st))
	pad:SetAttribute("StateKey", key)
end

------------------------------------------------------------------ 排的显隐 + F3 升起演出（S1）
local function rowItems(rollArea, k)
	local items = {}
	for i = 1, #P.SLOTS do
		local pad = rollArea:FindFirstChild("PartPad_" .. i .. "_" .. k)
		local door = rollArea:FindFirstChild("Trapdoor_" .. i .. "_" .. k)
		if pad then table.insert(items, { pad = pad, door = door }) end
	end
	return items
end

local function ease(t) return 1 - (1 - t) ^ 3 end

-- 第 k 排摆到演出进度 a：0 = 沉在地下、门关；0–0.2 门滑开；0.2–0.8 台子升起 + 蒸汽 + 环灯青色；0.8–1 门淡出；1 = 终态
function P.riseFrame(rollArea, k, a)
	for _, it in ipairs(rowItems(rollArea, k)) do
		local pad, door = it.pad, it.door
		local home = pad:GetAttribute("HomePivot")
		local depth = (pad:GetAttribute("Top") or 2.15) + P.HIDE_DEPTH
		local up = ease(math.clamp((a - 0.2) / 0.6, 0, 1))
		if home then pad:PivotTo(home * CFrame.new(0, -depth * (1 - up), 0)) end
		for _, g in ipairs(pad:GetDescendants()) do -- 价格卡只在台子完全升起后显示
			if g:IsA("BillboardGui") then g.Enabled = up > 0.98 end
		end
		local ring = pad:FindFirstChild("RingLight")
		if ring then
			if a > 0.2 and a < 0.95 then
				if ring:GetAttribute("RiseSaved") == nil then
					ring:SetAttribute("RiseSaved", true)
					ring:SetAttribute("RiseColor", ring.Color)
					ring:SetAttribute("RiseMat", ring.Material.Name)
				end
				ring.Color, ring.Material = C.cyan, NEON
			elseif ring:GetAttribute("RiseSaved") then
				ring.Color = ring:GetAttribute("RiseColor")
				ring.Material = Enum.Material[ring:GetAttribute("RiseMat")]
				ring:SetAttribute("RiseSaved", nil)
			end
		end
		if door then
			local dh = door:GetAttribute("HomePivot")
			local open = ease(math.clamp(a / 0.2, 0, 1))
			local fade = math.clamp((a - 0.8) / 0.2, 0, 1)
			for _, plate in ipairs(door:GetChildren()) do
				if plate:IsA("BasePart") and plate:GetAttribute("Side") then
					local sgn = plate:GetAttribute("Side")
					plate.CFrame = dh * CFrame.new(sgn * (1.8 + 3.4 * open), 0.09, 0)
					local seam = plate:FindFirstChild("Seam")
					if seam then seam.CFrame = plate.CFrame * CFrame.new(-sgn * 1.72, 0.02, 0) end
					plate.Transparency = fade
					if seam then seam.Transparency = fade end
				end
			end
			local anchor = door:FindFirstChild("SteamAnchor")
			local pe = anchor and anchor:FindFirstChild("Steam")
			if pe then pe.Rate = (a > 0.15 and a < 0.75) and 30 or 0 end
		end
	end
end

-- 第 n 排以后沉下、门合上；animate = true 时新升起的排播约 2 秒演出（客户端调用）
function P.setRows(rollArea, n, animate)
	for k = 2, #P.ROWS do
		local items = rowItems(rollArea, k)
		local shown = k <= n
		local was = items[1] and items[1].pad:GetAttribute("Shown")
		for _, it in ipairs(items) do it.pad:SetAttribute("Shown", shown) end
		if shown and animate and was == false then
			task.spawn(function()
				local t0 = os.clock()
				while true do
					local a = math.min((os.clock() - t0) / 2.0, 1)
					P.riseFrame(rollArea, k, a)
					if a >= 1 then break end
					task.wait()
				end
			end)
		else
			P.riseFrame(rollArea, k, shown and 1 or 0)
		end
	end
end
return P
