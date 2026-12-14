--[[
	OddsBoard · Roll 按钮旁的世界概率牌（ReplicatedStorage.OrbitShared.OddsBoard）—— A-F1-1 U3
	OB.build(cf, parent, opts)：cf = 牌子底座中心（地面），正面朝 −Z（朝站在 Roll 按钮前的玩家）；后仰 20° 的斜面板，顶高约 3.9。
	  返回 Model「OddsSign」；opts.lite = 邻居简化版（不建牌面文字）。
	OB.set(sign, odds, luck)：odds = { p1, …, p5 }（0–1，第 1–5 档：BASIC / ADVANCED / ELITE / EPIC / LEGEND），luck = 当前总幸运倍率。
	  标题「CHANCES」，底行「LUCK 1.25x」，五行 = 色块 + 档名 + 进度条 + 百分比（xx.x%）。付费随机物品要公示概率，牌子永远显示当前值。
	OB.DEFAULT：幸运 1x 时的五档概率（Economy.BASE_WEIGHT 换算：49.7 / 32 / 13 / 4.5 / 0.8，12-11 制作人定）。只管建造时的初始牌面，运行时逻辑用 Workshop.odds 刷新。
	12-03 用户「展示牌保持一致、简洁明了」：外观统一成 RollBoard / Catcher 牌同款——深蓝面板 + 青色霓虹边框呼吸（PulseFX）、
	  居中标题「CHANCES」、一块圆角行底里五档（色点 + 档名 + 进度条 + 百分比），底部一行三叶草「LUCK 1.25x」。纯公示，没有按钮。
	  节点名不变（Root / Luck / Row1–5 / Bar.Fill / Pct），OB.set 改成递归查找。
	12-03 用户（游玩时字太小 / 背后的 Frame 板删掉）：牌高 3.0 → 3.4；去掉 Frame 霓虹板，边框用 RollBoard.border（牌面细线）；
	  进度条去掉，每档一行只剩色点 + 档名 + 百分比，字放大。
	12-05 用户批（总控转）：未开放的档不再显示 0.0%。OB.set(sign, odds, luck, locks)：locks[i] = 星名（"MARS" / "JUPITER" / "SATURN"，
	  未发现的星传 "???"）时第 i 行换成「锁图标 + REACH MARS」，色点变暗、档名变灰；locks 不传或 locks[i] = nil 照常显示百分比。
	  锁图标用 Frame 拼（不上传贴图）；锁定件在 set 时按需补建（场景里已建好的牌不用重建），REACH 字号固定，各行一致。
	  精英 / 史诗 / 传说三档全锁（locks[3..5] 都有值，幸运还没有作用的档）时，底部 LUCK 行连三叶草一起变灰。
]]

local B = require(script.Parent.BuildLib)
local hex = B.hex
local C = B.C
local V = Vector3.new

local OB = {}
OB.TIERS = {
	{ name = "BASIC", color = hex("B8C2D1") },
	{ name = "ADVANCED", color = hex("2F8CFF") },
	{ name = "ELITE", color = hex("FFC53D") },
	{ name = "EPIC", color = hex("A45CFF") },
	{ name = "LEGEND", color = hex("FF9A2E"), rainbow = true },
}
OB.DEFAULT = { 0.497, 0.32, 0.13, 0.045, 0.008 }
OB.TILT = math.rad(20)
OB.W, OB.H, OB.BOTTOM = 5.6, 3.4, 1.0

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("FF5E7A")), ColorSequenceKeypoint.new(0.2, hex("FFB33D")), ColorSequenceKeypoint.new(0.4, hex("FFE45C")),
	ColorSequenceKeypoint.new(0.6, hex("3BD85C")), ColorSequenceKeypoint.new(0.8, hex("4F8BFF")), ColorSequenceKeypoint.new(1, hex("A46BFF")),
})
local RBD = require(script.Parent.RollBoard)
local CLOVER = "rbxassetid://132692447178804" -- 同 RollBoard.ICONS.clover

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

-- 锁定行：右侧「锁图标 + REACH 星名」，字号固定（各行一致；SurfaceGui 按 PixelsPerStud 70，行高约 29 px）
local LOCK_COL, LOCK_NAME = hex("AAB8D0"), hex("8794AE")
OB.REACH_SIZE = 22
local function lockIcon(parent, color)
	local ic = new("Frame", { Name = "LockIcon", BackgroundTransparency = 1, Size = UDim2.new(0, OB.REACH_SIZE, 0, OB.REACH_SIZE), LayoutOrder = 1, ZIndex = 4 }, parent)
	local sh = new("Frame", { Name = "Shackle", BackgroundTransparency = 1, Position = UDim2.fromScale(0.24, 0.02), Size = UDim2.fromScale(0.52, 0.62), ZIndex = 4 }, ic)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, sh)
	new("UIStroke", { Color = color, Thickness = 2.5 }, sh)
	local body = new("Frame", { Name = "Body", BackgroundColor3 = color, Position = UDim2.fromScale(0.1, 0.42), Size = UDim2.fromScale(0.8, 0.56), ZIndex = 5 }, ic)
	new("UICorner", { CornerRadius = UDim.new(0.25, 0) }, body)
	new("UIStroke", { Color = hex("101326"), Thickness = 1.5 }, body)
	local hole = new("Frame", { Name = "Hole", BackgroundColor3 = hex("101326"), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.22, 0.38), ZIndex = 6 }, body)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, hole)
	return ic
end
local function lockRow(row)
	local lk = row:FindFirstChild("Lock")
	if lk then return lk end
	lk = new("Frame", { Name = "Lock", BackgroundTransparency = 1, Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.64, 1), Visible = false, ZIndex = 4 }, row)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, lk)
	lockIcon(lk, LOCK_COL)
	local t = new("TextLabel", { Name = "Reach", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0),
		Text = "REACH ???", Font = Enum.Font.FredokaOne, TextColor3 = LOCK_COL, TextSize = OB.REACH_SIZE, LayoutOrder = 2, ZIndex = 4 }, lk)
	new("UIStroke", { Color = hex("101326"), Thickness = 2 }, t)
	return lk
end

local function luckText(luck)
	local s = string.format("%.2f", luck or 1):gsub("0+$", ""):gsub("%.$", "")
	return s .. "x"
end

function OB.build(cf, parent, opts)
	opts = opts or {}
	local m = B.model("OddsSign")
	B.cylAt(2.4, 0, 0.3, cf * CFrame.new(0, 0, 0.5), { Name = "Foot", Color = C.graphite }, m)
	B.box(V(0.35, OB.BOTTOM + 0.2, 0.35), cf * CFrame.new(0, (OB.BOTTOM + 0.2) / 2, 0.5), { Name = "Post", Color = C.graphite2 }, m)
	local center = cf * CFrame.new(0, OB.BOTTOM + OB.H / 2 * math.cos(OB.TILT), OB.H / 2 * math.sin(OB.TILT)) * CFrame.Angles(OB.TILT, 0, 0)
	local board = B.box(V(OB.W, OB.H, 0.2), center, { Name = "Board", Color = hex("0E2A4A") }, m)
	if not opts.lite then
		local sg = new("SurfaceGui", { Name = "Odds", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 70, LightInfluence = 0 }, board)
		local root = new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, sg)
		RBD.border(root)
		txt(root, "Title", "CHANCES", UDim2.fromScale(0.05, 0.025), UDim2.fromScale(0.9, 0.13), hex("9FF3FF"), Enum.TextXAlignment.Center)
		local list = new("Frame", { Name = "List", Position = UDim2.fromScale(0.04, 0.165), Size = UDim2.fromScale(0.92, 0.68), BackgroundColor3 = hex("14385E"), BackgroundTransparency = 0.08, ZIndex = 2 }, root)
		new("UICorner", { CornerRadius = UDim.new(0.08, 0) }, list)
		new("UIStroke", { Color = hex("2C6FA0"), Thickness = 2 }, list)
		for i, t in ipairs(OB.TIERS) do
			local row = new("Frame", { Name = "Row" .. i, Position = UDim2.fromScale(0.04, 0.03 + (i - 1) * 0.19), Size = UDim2.fromScale(0.92, 0.18), BackgroundTransparency = 1, ZIndex = 3 }, list)
			local dot = new("Frame", { Name = "Dot", Position = UDim2.fromScale(0, 0.18), Size = UDim2.fromScale(0.1, 0.64), BackgroundColor3 = t.rainbow and Color3.new(1, 1, 1) or t.color, ZIndex = 4 }, row)
			new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			new("UIStroke", { Color = hex("101326"), Thickness = 1.5 }, dot)
			if t.rainbow then new("UIGradient", { Color = RAINBOW, Rotation = 45 }, dot) end
			txt(row, "Name", t.name, UDim2.fromScale(0.08, 0), UDim2.fromScale(0.55, 1), Color3.new(1, 1, 1), nil, 4)
			txt(row, "Pct", "0%", UDim2.fromScale(0.6, 0), UDim2.fromScale(0.4, 1), t.rainbow and hex("FFB347") or t.color, Enum.TextXAlignment.Right, 4)
			lockRow(row)
		end
		-- 底部一行：三叶草 + LUCK 倍率（和 RollBoard 幸运行同一个图标）
		local foot = new("Frame", { Name = "LuckLine", Position = UDim2.fromScale(0.15, 0.855), Size = UDim2.fromScale(0.7, 0.12), BackgroundTransparency = 1 }, root)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.02, 0) }, foot)
		local icon = new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = CLOVER, Size = UDim2.fromScale(0.15, 1), ZIndex = 3, LayoutOrder = 1 }, foot)
		new("UIAspectRatioConstraint", { AspectRatio = 1 }, icon)
		local luck = txt(foot, "Luck", "LUCK 1x", UDim2.new(), UDim2.fromScale(0.6, 1), hex("7CF29A"))
		luck.LayoutOrder = 2
		OB.set(m, OB.DEFAULT, 1)
	end
	for _, x in ipairs(m:GetDescendants()) do
		if x:IsA("BasePart") and x.Name ~= "Foot" and x.Name ~= "Post" then B.deco(x) end
	end
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

function OB.set(sign, odds, luck, locks)
	local root = sign and sign:FindFirstChild("Root", true)
	if not root then return end
	local luckLbl = root:FindFirstChild("Luck", true)
	local luckOff = locks ~= nil and locks[3] ~= nil and locks[4] ~= nil and locks[5] ~= nil -- 幸运只作用于精英以上，三档全锁 = 幸运暂时没用
	if luckLbl then
		luckLbl.Text = "LUCK " .. luckText(luck)
		luckLbl.TextColor3 = luckOff and LOCK_NAME or hex("7CF29A")
		local icon = luckLbl.Parent:FindFirstChild("Icon")
		if icon then
			icon.ImageColor3 = luckOff and hex("8A93A6") or Color3.new(1, 1, 1)
			icon.ImageTransparency = luckOff and 0.35 or 0
		end
	end
	for i, t in ipairs(OB.TIERS) do
		local row = root:FindFirstChild("Row" .. i, true)
		local p = odds and odds[i] or 0
		if row then
			local bar = row:FindFirstChild("Bar") -- 12-03 起不画进度条
			if bar then bar.Fill.Size = UDim2.fromScale(math.clamp(p / 0.6, p > 0 and 0.04 or 0, 1), 1) end
			local reach = locks and locks[i]
			local lk = (reach or row:FindFirstChild("Lock")) and lockRow(row)
			if lk then
				lk.Visible = reach ~= nil
				if reach then lk.Reach.Text = "REACH " .. tostring(reach) end
			end
			row.Pct.Visible = reach == nil
			row.Pct.Text = string.format("%.1f%%", p * 100)
			local nm = row:FindFirstChild("Name") -- 注意：row.Name 是实例名属性，不是子节点
			if nm then nm.TextColor3 = reach and LOCK_NAME or Color3.new(1, 1, 1) end
			local dot = row:FindFirstChild("Dot")
			if dot then dot.BackgroundTransparency = reach and 0.6 or 0 end
		end
	end
end

return OB
