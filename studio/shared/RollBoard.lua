--[[
	RollBoard · Roll 按钮旁的升级全息牌（ReplicatedStorage.OrbitShared.RollBoard）—— S2 / A-C5 / A-F1-1 U1
	RB.build(cf, parent, opts)：cf = 底座中心（地面），正面朝 −Z；后仰 20° 的矮斜面板（6.8 × 2.6，顶高约 3.5），镜头从上方越过它看部件台。
	  返回 Model「RollBoard」；opts.lite = 邻居简化版（不建牌面文字）。
	RB.set(board, v)：v = { luck, luckNext, luckPrice, luckNeed, luckLevel, rolls, rollsNext, rollsPrice, rollsNeed, rollsRobux }
	  luck / luckNext：幸运倍率；rolls / rollsNext：每个部位的台数（牌上写 PADS）。
	  luckNext / rollsNext 为 nil = 已满级（灰色 MAX）。luckNeed / rollsNeed = 还差的金币（买得起为 nil）：价格变红 + 下方「NEED x」+ 绿色「GET COINS」小胶囊。
	  rollsRobux = true：下一级只能用 Robux（3 → 4），胶囊变白色「R$ 价格」（rollsPrice 填 R$ 价；没给就写「R$ +1 PAD」）。
	  luckLevel：幸运等级 1–6（不给就按倍率 1 / 1.25 / 1.5 / 2 / 2.5 / 3 推算），画 5 个等级圆点；台数画 4 个圆点，第 4 个是 Robux 绿圈。
	12-01 成品：三叶草 / 骰子图标（同 UIStyle.R.ICONS）、等级圆点、全息扫描线、青色边框呼吸（PulseFX，客户端 RocketFX 驱动）。
12-03 用户（游玩时字太小 / 背后的 Frame 板删掉）：牌高 2.6 → 3.0；删掉 Frame 霓虹板，边框改成牌面上一圈 4 px 青色圆角细线（RB.border，
  三块展示牌共用同一画法）；每行只剩图标 + 标题 + 数值两行大字 + 价格胶囊，等级圆点去掉。
12-05 用户批（总控转，逻辑传数据）：v.luckLock = 星名（"MARS"，未发现传 "???"）时幸运升级锁住（没到过火星，升幸运没有收益）——
  LUCK 胶囊变 MAX 同款灰色、写「REACH MARS」，不显示 NEED / GET COINS；数值只写当前倍率（「1x」）。nil 照旧。点击由逻辑在服务器挡。
]]

local B = require(script.Parent.BuildLib)
local hex = B.hex
local C = B.C
local V = Vector3.new
local CS = game:GetService("CollectionService")

local RB = {}
RB.W, RB.H, RB.BOTTOM, RB.TILT = 6.8, 3.0, 1.0, math.rad(20)
RB.ICONS = { -- 同 UIStyle.R.ICONS（12-01 上传）
	clover = "rbxassetid://132692447178804",
	dice = "rbxassetid://128843909697900",
}
RB.LUCK_STEPS = { 1, 1.25, 1.5, 2, 2.5, 3 }
-- 行布局（牌面比例）：两行的顶 / 行高；胶囊在行内 66–97% 宽、20–80% 高
RB.ROW_Y = { Luck = 0.19, Rolls = 0.6 }
RB.ROW_H = 0.385
-- 点击命中件（面板本地坐标；SurfaceGui 正面的左边 = 本地 +X）：盖在两个胶囊中心
RB.HIT_X = RB.W * (0.5 - (0.03 + 0.94 * 0.815))
RB.HIT_Y = { LuckButton = RB.H * (0.5 - (RB.ROW_Y.Luck + RB.ROW_H * 0.5)), RollsButton = RB.H * (0.5 - (RB.ROW_Y.Rolls + RB.ROW_H * 0.5)) }
RB.CLICK_DIST = 40
local CYAN, GREEN, RED, SLATE = hex("4FD8FF"), hex("3BD85C"), hex("FF5E5E"), hex("5A6080")

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function txt(parent, name, text, pos, size, color, align, z)
	local t = new("TextLabel", {
		Name = name, BackgroundTransparency = 1, Position = pos, Size = size, Text = text,
		Font = Enum.Font.FredokaOne, TextColor3 = color, TextScaled = true,
		TextXAlignment = align or Enum.TextXAlignment.Left, ZIndex = z or 3,
	}, parent)
	new("UIStroke", { Color = hex("101326"), Thickness = 2 }, t)
	return t
end

local function fmt(n)
	n = math.floor((n or 0) + 0.5)
	if n >= 1e6 then return (string.format("%.1fM", n / 1e6):gsub("%.0M", "M")) end
	if n >= 1e4 then return (string.format("%.1fK", n / 1e3):gsub("%.0K", "K")) end
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function mult(x)
	return (string.format("%.2f", x or 1):gsub("0+$", ""):gsub("%.$", "")) .. "x"
end

-- 三块展示牌（Roll 升级 / 概率 / Catcher）共用的边框：牌面内一圈 4 px 青色圆角细线（12-03 替代背后的 Frame 霓虹板）
function RB.border(root)
	local bd = new("Frame", { Name = "Border", Position = UDim2.new(0, 5, 0, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 1 }, root)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, bd)
	new("UIStroke", { Color = CYAN, Thickness = 4 }, bd)
	return bd
end

local function upgradeRow(root, name, title, icon)
	local row = new("Frame", { Name = name, Position = UDim2.fromScale(0.03, RB.ROW_Y[name]), Size = UDim2.fromScale(0.94, RB.ROW_H), BackgroundColor3 = hex("14385E"), BackgroundTransparency = 0.08, ZIndex = 2 }, root)
	new("UICorner", { CornerRadius = UDim.new(0.18, 0) }, row)
	new("UIStroke", { Color = hex("2C6FA0"), Thickness = 2 }, row)
	local img = new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = RB.ICONS[icon], Position = UDim2.fromScale(0.015, 0.1), Size = UDim2.fromScale(0.14, 0.8), ZIndex = 3 }, row)
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, img)
	txt(row, "Title", title, UDim2.fromScale(0.17, 0.08), UDim2.fromScale(0.47, 0.34), hex("BFEFFF"))
	txt(row, "Value", "1 → 2", UDim2.fromScale(0.17, 0.42), UDim2.fromScale(0.47, 0.5), Color3.new(1, 1, 1))
	local pill = new("Frame", { Name = "Pill", Position = UDim2.fromScale(0.66, 0.2), Size = UDim2.fromScale(0.31, 0.6), BackgroundColor3 = GREEN, ZIndex = 3 }, row)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	new("UIStroke", { Name = "Edge", Color = hex("101326"), Thickness = 2 }, pill)
	txt(pill, "Price", "800", UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.84, 0.76), Color3.new(1, 1, 1), Enum.TextXAlignment.Center, 4)
	local need = new("Frame", { Name = "Need", Position = UDim2.fromScale(0.62, 0.62), Size = UDim2.fromScale(0.37, 0.32), BackgroundColor3 = hex("2A0E0E"), Visible = false, ZIndex = 3 }, row)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, need)
	new("UIStroke", { Color = RED, Thickness = 1.5 }, need)
	txt(need, "Text", "NEED 0", UDim2.fromScale(0.06, 0.14), UDim2.fromScale(0.48, 0.72), hex("FFB3B3"), Enum.TextXAlignment.Left, 4)
	-- GET COINS 绿色小胶囊（和世界价格牌 NeedTag 同款，12-01 Loop1）
	local chip = new("Frame", { Name = "Chip", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.97, 0.5), Size = UDim2.fromScale(0.44, 0.76), BackgroundColor3 = GREEN, ZIndex = 4 }, need)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, chip)
	local ct = txt(chip, "Text", "GET COINS", UDim2.fromScale(0.06, 0.12), UDim2.fromScale(0.88, 0.76), hex("0E2A12"), Enum.TextXAlignment.Center, 5)
	ct.UIStroke.Enabled = false
	return row
end

function RB.build(cf, parent, opts)
	opts = opts or {}
	local m = B.model("RollBoard")
	B.cylAt(2.6, 0, 0.3, cf * CFrame.new(0, 0, 0.5), { Name = "Foot", Color = C.graphite }, m)
	B.box(V(0.45, RB.BOTTOM + 0.2, 0.45), cf * CFrame.new(0, (RB.BOTTOM + 0.2) / 2, 0.5), { Name = "Post", Color = C.graphite2 }, m)
	local center = cf * CFrame.new(0, RB.BOTTOM + RB.H / 2 * math.cos(RB.TILT), RB.H / 2 * math.sin(RB.TILT)) * CFrame.Angles(RB.TILT, 0, 0)
	local board = B.box(V(RB.W, RB.H, 0.2), center, { Name = "Board", Color = hex("0E2A4A") }, m)
	if not opts.lite then
		local sg = new("SurfaceGui", { Name = "Upgrades", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 70, LightInfluence = 0 }, board)
		local root = new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, sg)
		-- 12-03 用户：全息扫描线（蓝色条纹底）去掉；背后的 Frame 板去掉，边框画在牌面上
		RB.border(root)
		txt(root, "Title", "ROLL UPGRADES", UDim2.fromScale(0.05, 0.025), UDim2.fromScale(0.9, 0.15), hex("9FF3FF"), Enum.TextXAlignment.Center)
		upgradeRow(root, "Luck", "LUCK", "clover")
		upgradeRow(root, "Rolls", "PADS", "dice")
		RB.set(m, { luck = 1, luckNext = 1.25, luckPrice = 800, rolls = 1, rollsNext = 2, rollsPrice = 5000 })
	end
	for _, x in ipairs(m:GetDescendants()) do
		if x:IsA("BasePart") and x.Name ~= "Foot" and x.Name ~= "Post" then B.deco(x) end
	end
	-- 12-03 用户：价格胶囊直接点击升级。每个胶囊前面一块透明命中件 + ClickDetector（逻辑在服务器接 MouseClick）
	if not opts.lite then
		for name, y in pairs(RB.HIT_Y) do
			local hit = B.box(V(2.2, 0.9, 0.1), center * CFrame.new(RB.HIT_X, y, -0.16), { Name = name, Transparency = 1 }, m)
			hit.CanCollide, hit.CanTouch, hit.CanQuery = false, false, true
			local cd = Instance.new("ClickDetector")
			cd.MaxActivationDistance = RB.CLICK_DIST
			cd.Parent = hit
		end
	end
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

local function setDots(row, filled, robuxLast)
	if not row:FindFirstChild("Dots") then return end -- 12-03 起牌面不画等级圆点
	for _, d in ipairs(row.Dots:GetChildren()) do
		local i = tonumber(d.Name:match("%d+"))
		if i then
			local last = robuxLast and i == #row.Dots:GetChildren() - 1
			d.BackgroundColor3 = i <= filled and (last and hex("3FE07A") or hex("7CF29A")) or hex("1E2350")
			d.Ring.Color = last and hex("3FE07A") or hex("7CF29A")
			d.Ring.Thickness = last and 2.5 or 1.5
		end
	end
end

local function setPill(row, maxed, price, need, robux, lock)
	local pill, needF = row.Pill, row.Need
	needF.Visible = need ~= nil and not maxed and not robux and not lock
	pill.Position = needF.Visible and UDim2.fromScale(0.66, 0.06) or UDim2.fromScale(0.66, 0.2)
	pill.Size = needF.Visible and UDim2.fromScale(0.31, 0.52) or UDim2.fromScale(0.31, 0.6)
	if lock then
		pill.BackgroundColor3, pill.Price.Text, pill.Price.TextColor3 = SLATE, "REACH " .. tostring(lock), hex("D2D6E2")
	elseif maxed then
		pill.BackgroundColor3, pill.Price.Text, pill.Price.TextColor3 = SLATE, "MAX", hex("D2D6E2")
	elseif robux then
		pill.BackgroundColor3, pill.Price.TextColor3 = Color3.new(1, 1, 1), hex("0E2A12")
		pill.Price.Text = price and ("R$ " .. fmt(price)) or "R$ +1 PAD"
	elseif need then
		pill.BackgroundColor3, pill.Price.TextColor3 = hex("2A0E0E"), RED
		pill.Price.Text = fmt(price)
		needF.Text.Text = "NEED " .. fmt(need)
	else
		pill.BackgroundColor3, pill.Price.TextColor3, pill.Price.Text = GREEN, Color3.new(1, 1, 1), fmt(price)
	end
end

function RB.set(board, v)
	local root = board and board:FindFirstChild("Root", true)
	if not root or not v then return end
	local lr, rr = root:FindFirstChild("Luck"), root:FindFirstChild("Rolls")
	if lr then
		lr.Value.Text = (v.luckNext and not v.luckLock) and (mult(v.luck) .. " → " .. mult(v.luckNext)) or mult(v.luck)
		local lv = v.luckLevel
		if not lv then
			lv = 1
			for i, s in ipairs(RB.LUCK_STEPS) do if (v.luck or 1) >= s - 1e-6 then lv = i end end
		end
		setDots(lr, lv - 1, false)
		setPill(lr, v.luckNext == nil, v.luckPrice, v.luckNeed, false, v.luckLock)
	end
	if rr then
		rr.Value.Text = v.rollsNext and (tostring(v.rolls) .. " → " .. tostring(v.rollsNext)) or tostring(v.rolls)
		setDots(rr, v.rolls or 1, true)
		setPill(rr, v.rollsNext == nil, v.rollsPrice, v.rollsNeed, v.rollsRobux and v.rollsNext ~= nil)
	end
end

return RB
