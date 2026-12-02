--[[
	IgnitionGauge · 点火蓄力条（客户端，FirstFlight 使用）
	玻璃面板：标题 + 提示 → 发光胶囊轨道（良好区淡绿、完美区翡翠、第三段彩虹区流动彩虹）+ 带光晕和拖影的指针 → 三个阶段芯片。
	完美 / 彩虹窗口内：轨道白色描边 + 面板描边变色发光、提示字闪动；超载段面板轻抖。
	update(v, stage, act, held)：act = UIStyle.button 控制器（主按钮跟着换色 / 文案 / 脉冲）
]]
local Style = require(game.ReplicatedStorage.OrbitShared.UIStyle)
local T = Style.TONES
local Gauge = {}
Gauge.__index = Gauge

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = r or UDim.new(1, 0) }, o) end
local function seq(...)
	local a, kp = { ... }, {}
	for i = 1, #a, 2 do kp[#kp + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1]) end
	return NumberSequence.new(kp)
end
local STAGE_TONE = { "emerald", "amber", "rainbow" }
local CHIPS = { "1 IGNITION  +25%", "2 OVERLOAD", "3 SUPER  +60%" }

function Gauge.new(gui)
	local panel = new("Frame", { Name = "IgnitionGauge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.86, 0.18), Visible = false }, gui)
	new("UISizeConstraint", { MaxSize = Vector2.new(580, 130) }, panel)
	Style.apply(panel)
	local edge = panel:FindFirstChildOfClass("UIStroke")
	local title = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.3, 0.24), TextScaled = true,
		FontFace = Style.heavy, TextColor3 = Style.ink, TextXAlignment = Enum.TextXAlignment.Left }, panel)
	local tip = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.34, 0.09), Size = UDim2.fromScale(0.62, 0.19), TextScaled = true,
		FontFace = Style.fontFace, TextColor3 = Style.muted, TextXAlignment = Enum.TextXAlignment.Right }, panel)
	-- 轨道
	local track = new("Frame", { Name = "Track", BackgroundColor3 = Color3.fromRGB(8, 10, 28), BorderSizePixel = 0, Position = UDim2.fromScale(0.04, 0.38), Size = UDim2.fromScale(0.92, 0.2) }, panel)
	corner(track)
	local trackStroke = new("UIStroke", { Color = Color3.fromRGB(70, 80, 140), Thickness = 1.2 }, track)
	local clip = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, track)
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, clip)
	corner(fill)
	local fillGrad = new("UIGradient", { Transparency = seq(0, 0.85, 1, 0.1) }, fill)
	local good = new("Frame", { Name = "Good", BackgroundColor3 = T.emerald[2], BackgroundTransparency = 0.72, BorderSizePixel = 0, Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.37, 1) }, clip)
	local zone = new("Frame", { Name = "Zone", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromScale(0.75, 0), Size = UDim2.fromScale(0.2, 1) }, clip)
	local zoneGrad = new("UIGradient", { Rotation = 90 }, zone)
	for _, x in ipairs({ 0.25, 0.5, 0.75 }) do
		new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, Position = UDim2.new(x, -1, 0.25, 0), Size = UDim2.new(0, 2, 0.5, 0) }, clip)
	end
	-- 窗口外发光（在轨道上方）
	local zoneGlow = new("ImageLabel", { BackgroundTransparency = 1, Image = Style.glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.85, 0.5),
		Size = UDim2.new(0.3, 0, 3.4, 0), ImageTransparency = 0.4 }, track)
	-- 指针：发光短棒 + 拖影
	local trail = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 60, 0.7, 0) }, track)
	corner(trail)
	new("UIGradient", { Transparency = seq(0, 1, 1, 0.45) }, trail)
	local needleGlow = new("ImageLabel", { BackgroundTransparency = 1, Image = Style.glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 46, 3.2, 0), ImageColor3 = Color3.new(1, 1, 1), ImageTransparency = 0.1 }, track)
	local needle = new("Frame", { Name = "Needle", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 5, 1.7, 0) }, track)
	corner(needle)
	-- 阶段芯片
	local chips = {}
	for i, txt in ipairs(CHIPS) do
		local chip = new("Frame", { BackgroundColor3 = Color3.fromRGB(26, 30, 66), BorderSizePixel = 0, Position = UDim2.fromScale(0.04 + (i - 1) * 0.31, 0.7), Size = UDim2.fromScale(0.29, 0.22) }, panel)
		corner(chip)
		local st = new("UIStroke", { Color = Style.edge, Thickness = 1, Transparency = 0.5 }, chip)
		local g = new("UIGradient", { Enabled = false }, chip)
		local sc = new("UIScale", {}, chip)
		local l = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), TextScaled = true,
			FontFace = Style.fontFace, TextColor3 = Style.muted, Text = txt }, chip)
		chips[i] = { f = chip, st = st, g = g, sc = sc, l = l }
	end
	return setmetatable({ panel = panel, edge = edge, title = title, tip = tip, track = track, trackStroke = trackStroke, fill = fill, fillGrad = fillGrad,
		good = good, zone = zone, zoneGrad = zoneGrad, zoneGlow = zoneGlow, trail = trail, needle = needle, needleGlow = needleGlow, chips = chips, x0 = 0.5 }, Gauge)
end

function Gauge:update(v, stage, act, held)
	local super = stage == 2 and v >= 0.78 and v <= 0.93
	local perfect = stage == 0 and v >= 0.75 and v <= 0.95
	local hot = super or perfect
	local now = os.clock()
	local tone = T[STAGE_TONE[stage + 1]]
	local col = stage == 2 and Color3.fromHSV((now * 0.8) % 1, 0.55, 1) or tone[1]
	self.panel.Visible = true
	-- 超载段面板轻抖
	local jitter = (stage >= 1 and held and not Style.reduced()) and (math.random() - 0.5) * (stage == 2 and 5 or 3) or 0
	self.panel.Position = UDim2.new(0.5, jitter, 0.7, 0)
	self.title.Text = ({ "CHARGING", "OVERLOAD", "RAINBOW ZONE" })[stage + 1]
	self.title.TextColor3 = stage == 0 and Style.ink or col
	self.tip.Text = super and "LET GO NOW!" or perfect and "GREEN · LET GO FOR A PERFECT IGNITION" or ({ "Let go in green, or keep holding", "KEEP HOLDING · rainbow is next", "Let go in the rainbow · SUPER LAUNCH" })[stage + 1]
	self.tip.TextColor3 = hot and Color3.new(1, 1, 1) or Style.muted
	self.tip.TextTransparency = hot and (0.5 + 0.5 * math.sin(now * 22)) * 0.5 or 0
	-- 区段
	self.good.Visible = stage == 0
	self.zone.Visible = stage ~= 1
	if stage == 2 then
		self.zone.Position, self.zone.Size = UDim2.fromScale(0.78, 0), UDim2.fromScale(0.15, 1)
		self.zoneGrad.Rotation = 0
		self.zoneGrad.Color = Style.rainbow((now * 1.2) % 1)
		self.zoneGlow.Position, self.zoneGlow.Size = UDim2.fromScale(0.855, 0.5), UDim2.new(0.3, 0, 3.8, 0)
		self.zoneGlow.ImageColor3 = Color3.fromHSV((now * 0.8) % 1, 0.6, 1)
	else
		self.zone.Position, self.zone.Size = UDim2.fromScale(0.75, 0), UDim2.fromScale(0.2, 1)
		self.zoneGrad.Rotation = 90
		self.zoneGrad.Color = ColorSequence.new(T.emerald[1], T.emerald[2])
		self.zoneGlow.Position, self.zoneGlow.Size = UDim2.fromScale(0.85, 0.5), UDim2.new(0.36, 0, 3.4, 0)
		self.zoneGlow.ImageColor3 = T.emerald[3]
	end
	self.zoneGlow.Visible = stage ~= 1
	self.zoneGlow.ImageTransparency = hot and 0 or 0.55
	-- 进度填充 + 指针
	self.fill.Size = UDim2.fromScale(v, 1)
	self.fill.BackgroundColor3 = col
	self.needle.Position = UDim2.fromScale(v, 0.5)
	self.needleGlow.Position = UDim2.fromScale(v, 0.5)
	self.needleGlow.ImageColor3 = hot and Color3.new(1, 1, 1) or col
	self.trail.Position = UDim2.fromScale(v, 0.5)
	self.trail.BackgroundColor3 = col
	self.trail.Visible = held and v > 0.02
	self.trackStroke.Color = hot and Color3.new(1, 1, 1) or Color3.fromRGB(70, 80, 140)
	self.trackStroke.Thickness = hot and 2.5 or 1.2
	-- 面板描边跟阶段色
	self.edge.Color = hot and Color3.new(1, 1, 1) or col
	self.edge.Thickness = hot and 2.4 or 1.4
	-- 阶段芯片
	for i, c in ipairs(self.chips) do
		local active, done = i == stage + 1, i < stage + 1
		local tn = T[STAGE_TONE[i]]
		c.g.Enabled = active
		if active then
			c.f.BackgroundColor3 = Color3.new(1, 1, 1)
			c.g.Rotation = i == 3 and 0 or 90
			c.g.Color = i == 3 and Style.rainbow((now * 0.8) % 1) or ColorSequence.new(tn[1], tn[2])
			c.l.TextColor3 = Color3.new(1, 1, 1)
			c.l.Text = CHIPS[i]
			c.st.Color, c.st.Transparency = Color3.new(1, 1, 1), 0.2
			c.sc.Scale = 1.06
		else
			c.f.BackgroundColor3 = Color3.fromRGB(26, 30, 66)
			c.l.TextColor3 = done and T.emerald[1] or Style.muted
			c.l.Text = done and ("✓ " .. CHIPS[i]:sub(5)) or CHIPS[i]
			c.st.Color, c.st.Transparency = done and T.emerald[2] or Style.edge, 0.5
			c.sc.Scale = 1
		end
	end
	-- 主按钮
	if not held then
		act:set("HOLD TO LAUNCH", "ember")
	elseif super then
		act:set("LET GO · SUPER LAUNCH!", "rainbow", { pulse = true, shake = true })
	elseif perfect then
		act:set("LET GO · PERFECT!", "emerald", { pulse = true })
	elseif stage == 0 then
		act:set("HOLDING · wait for green", "ember")
	elseif stage == 1 then
		act:set("KEEP HOLDING...", "amber", { shake = true })
	else
		act:set("WAIT FOR THE RAINBOW...", "rainbow", { shake = true })
	end
end

function Gauge:hide(act)
	self.panel.Visible = false
	if act then act:set(nil, "ember") end
end

return Gauge
