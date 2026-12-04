--[[
	OddsBoard · Roll 按钮旁的世界概率牌（ReplicatedStorage.OrbitShared.OddsBoard）—— A-F1-1 U3
	OB.build(cf, parent, opts)：cf = 牌子底座中心（地面），正面朝 −Z（朝站在 Roll 按钮前的玩家）；后仰 20° 的斜面板，顶高约 3.9。
	  返回 Model「OddsSign」；opts.lite = 邻居简化版（不建牌面文字）。
	OB.set(sign, odds, luck)：odds = { p1, …, p5 }（0–1，第 1–5 档：BASIC / ADVANCED / ELITE / EPIC / LEGEND），luck = 当前总幸运倍率。
	  标题「CHANCES」，底行「LUCK 1.25x」，五行 = 色块 + 档名 + 进度条 + 百分比（xx.x%）。付费随机物品要公示概率，牌子永远显示当前值。
	OB.DEFAULT：幸运 1x 时的五档概率（Economy.BASE_WEIGHT 换算：48.8 / 32 / 13 / 5 / 1.2）。
	12-03 用户「展示牌保持一致、简洁明了」：外观统一成 RollBoard / Catcher 牌同款——深蓝面板 + 青色霓虹边框呼吸（PulseFX）、
	  居中标题「CHANCES」、一块圆角行底里五档（色点 + 档名 + 进度条 + 百分比），底部一行三叶草「LUCK 1.25x」。纯公示，没有按钮。
	  节点名不变（Root / Luck / Row1–5 / Bar.Fill / Pct），OB.set 改成递归查找。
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
OB.DEFAULT = { 0.488, 0.32, 0.13, 0.05, 0.012 }
OB.TILT = math.rad(20)
OB.W, OB.H, OB.BOTTOM = 5.6, 3.0, 1.0

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("FF5E7A")), ColorSequenceKeypoint.new(0.2, hex("FFB33D")), ColorSequenceKeypoint.new(0.4, hex("FFE45C")),
	ColorSequenceKeypoint.new(0.6, hex("3BD85C")), ColorSequenceKeypoint.new(0.8, hex("4F8BFF")), ColorSequenceKeypoint.new(1, hex("A46BFF")),
})
local CS = game:GetService("CollectionService")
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
	local frame = B.box(V(OB.W + 0.2, OB.H + 0.2, 0.12), center * CFrame.new(0, 0, 0.08), { Name = "Frame", Color = hex("4FD8FF"), Material = Enum.Material.Neon, Transparency = 0.3 }, m)
	frame:SetAttribute("PulseBase", 0.25) -- 和 RollBoard 同款青边呼吸
	frame:SetAttribute("PulseAmp", 0.45)
	frame:SetAttribute("PulseSpeed", 2)
	CS:AddTag(frame, "PulseFX")
	if not opts.lite then
		local sg = new("SurfaceGui", { Name = "Odds", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 70, LightInfluence = 0 }, board)
		local root = new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, sg)
		txt(root, "Title", "CHANCES", UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.15), hex("9FF3FF"), Enum.TextXAlignment.Center)
		local list = new("Frame", { Name = "List", Position = UDim2.fromScale(0.03, 0.19), Size = UDim2.fromScale(0.94, 0.64), BackgroundColor3 = hex("14385E"), BackgroundTransparency = 0.08, ZIndex = 2 }, root)
		new("UICorner", { CornerRadius = UDim.new(0.08, 0) }, list)
		new("UIStroke", { Color = hex("2C6FA0"), Thickness = 2 }, list)
		for i, t in ipairs(OB.TIERS) do
			local row = new("Frame", { Name = "Row" .. i, Position = UDim2.fromScale(0.03, 0.04 + (i - 1) * 0.186), Size = UDim2.fromScale(0.94, 0.17), BackgroundTransparency = 1, ZIndex = 3 }, list)
			local dot = new("Frame", { Name = "Dot", Position = UDim2.fromScale(0, 0.2), Size = UDim2.fromScale(0.06, 0.6), BackgroundColor3 = t.rainbow and Color3.new(1, 1, 1) or t.color, ZIndex = 4 }, row)
			new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			new("UIStroke", { Color = hex("101326"), Thickness = 1.5 }, dot)
			if t.rainbow then new("UIGradient", { Color = RAINBOW, Rotation = 45 }, dot) end
			txt(row, "Name", t.name, UDim2.fromScale(0.07, 0.02), UDim2.fromScale(0.3, 0.96), Color3.new(1, 1, 1), nil, 4)
			local bar = new("Frame", { Name = "Bar", Position = UDim2.fromScale(0.39, 0.3), Size = UDim2.fromScale(0.38, 0.4), BackgroundColor3 = hex("0B1F38"), ZIndex = 4 }, row)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
			local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = t.rainbow and Color3.new(1, 1, 1) or t.color, ZIndex = 5 }, bar)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
			if t.rainbow then new("UIGradient", { Color = RAINBOW }, fill) end
			txt(row, "Pct", "0%", UDim2.fromScale(0.79, 0.02), UDim2.fromScale(0.21, 0.96), t.rainbow and hex("FFB347") or t.color, Enum.TextXAlignment.Right, 4)
		end
		-- 底部一行：三叶草 + LUCK 倍率（和 RollBoard 幸运行同一个图标）
		local foot = new("Frame", { Name = "LuckLine", Position = UDim2.fromScale(0.2, 0.855), Size = UDim2.fromScale(0.6, 0.12), BackgroundTransparency = 1 }, root)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.02, 0) }, foot)
		local icon = new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = CLOVER, Size = UDim2.fromScale(0.15, 1), ZIndex = 3, LayoutOrder = 1 }, foot)
		new("UIAspectRatioConstraint", { AspectRatio = 1 }, icon)
		local luck = txt(foot, "Luck", "LUCK 1x", UDim2.new(), UDim2.fromScale(0.62, 0.9), hex("7CF29A"))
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

function OB.set(sign, odds, luck)
	local root = sign and sign:FindFirstChild("Root", true)
	if not root then return end
	local luckLbl = root:FindFirstChild("Luck", true)
	if luckLbl then luckLbl.Text = "LUCK " .. luckText(luck) end
	for i = 1, #OB.TIERS do
		local row = root:FindFirstChild("Row" .. i, true)
		local p = odds and odds[i] or 0
		if row then
			local fill = row.Bar.Fill
			fill.Size = UDim2.fromScale(math.clamp(p / 0.6, p > 0 and 0.04 or 0, 1), 1)
			row.Pct.Text = string.format("%.1f%%", p * 100)
		end
	end
end

return OB
