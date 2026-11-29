--[[
	UIStyle · 轨道工坊 UI 外观（客户端）
	风格：夜空玻璃 + 霓虹渐变。面板 = 深墨蓝半透明 + 上亮下淡的细描边；主按钮 = 胶囊形渐变 + 顶部高光 + 外发光 + 流光扫过。
	  Style.apply(obj, tone?)：面板 / 次级按钮外观（WorkshopView、HarborView、HUD 文本框共用）
	  Style.button(textButton, tone) → 控制器：主按钮（FirstFlight 的点火 / BOOST / CATCH / 领取）
	      ctl:set(text, tone, { pulse = bool, shake = bool })、ctl:burst()（白闪 + 外扩环）
	      本体是几层胶囊 Frame（不用 CanvasGroup，编辑器和低端机上 CanvasGroup 裁切不可靠）；按下缩小 + 闪白、松开回弹；每 2.8 s 一道流光；外发光呼吸；pulse 时外圈一圈圈扩散；rainbow 色调彩虹流动；
	      颜色切换 0.1 s 平滑过渡；按钮的 Text 改了会自动同步到内层文字
	  Style.TONES：ember 落日橙（主操作）/ emerald 翡翠（完美窗口）/ amber 琥珀（超载）/ rainbow 彩虹（超级发射）/
	      boost 电光青紫（BOOST）/ hot 白热（BOOST 对准）/ catch 薄荷（CATCH）/ gold 金（领取、PERFECT）/ slate 灰蓝（次要、禁用）
	  Style.reduced()：系统「减弱动态」
]]

local Gui = game:GetService("GuiService")
local Run = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local C = Color3.fromRGB
local Style = {
	font = Enum.Font.BuilderSansBold,
	fontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold),
	heavy = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy),
	ink = C(246, 243, 255), -- 主文字
	muted = C(165, 173, 214), -- 次要文字
	panel = C(15, 18, 44), -- 面板底
	edge = C(120, 132, 196), -- 弱描边 / 未激活
	radius = 12,
	glow = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png",
}
-- { 上, 下, 发光, 文字描边 }
Style.TONES = {
	ember = { C(255, 158, 82), C(236, 62, 104), C(255, 112, 90), C(120, 22, 48) },
	emerald = { C(96, 246, 182), C(10, 170, 148), C(64, 236, 170), C(6, 84, 70) },
	amber = { C(255, 222, 104), C(244, 146, 28), C(255, 196, 64), C(122, 66, 6) },
	rainbow = { C(255, 255, 255), C(255, 255, 255), C(255, 140, 240), C(40, 18, 70) },
	boost = { C(86, 224, 255), C(124, 88, 255), C(110, 170, 255), C(30, 24, 110) },
	hot = { C(214, 252, 255), C(56, 196, 255), C(170, 245, 255), C(10, 52, 104) },
	catch = { C(140, 255, 220), C(36, 186, 226), C(96, 236, 224), C(8, 80, 96) },
	gold = { C(255, 232, 140), C(240, 160, 36), C(255, 210, 90), C(110, 64, 6) },
	slate = { C(92, 102, 150), C(52, 58, 98), C(90, 100, 160), C(18, 20, 44) },
}
Style.accent = Style.TONES.ember[2] -- 兼容旧代码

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
local function rainbow(off)
	local kp = {}
	for i = 0, 6 do kp[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6 + off) % 1, 0.62, 1)) end
	return ColorSequence.new(kp)
end
Style.rainbow = rainbow

function Style.reduced()
	return Gui.ReducedMotionEnabled
end

-- 面板 / 次级按钮：深色半透明 + 圆角 + 上亮下淡的细描边；tone 给按钮行染色（纯色底，不加渐变，避免影响文字）
function Style.apply(o, tone)
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o.FontFace = Style.fontFace
		o.TextColor3 = Style.ink
	end
	local t = tone and Style.TONES[tone]
	o.BackgroundColor3 = t and t[2]:Lerp(t[1], 0.25) or Style.panel
	o.BackgroundTransparency = t and 0.05 or 0.14
	o.BorderSizePixel = 0
	local c = o:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", o)
	c.CornerRadius = UDim.new(0, Style.radius)
	local s = o:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", o)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = 1.2
	s.Transparency = 0
	local g = s:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient", s)
	g.Rotation = 90
	g.Transparency = seq(0, t and 0.35 or 0.62, 1, t and 0.75 or 0.9)
	return o
end

------------------------------------------------------------------ 主按钮
local Btn = {}
Btn.__index = Btn
local live = {}
local clock = 0

function Style.button(btn, tone)
	for _, c in ipairs(btn:GetChildren()) do
		if c:IsA("UICorner") or c:IsA("UIStroke") or c:IsA("UIGradient") then c:Destroy() end
	end
	btn.AutoButtonColor = false
	btn.BackgroundTransparency = 1
	btn.TextTransparency = 1
	btn.ClipsDescendants = false
	local z = btn.ZIndex
	local scale = new("UIScale", {}, btn)
	if not btn:FindFirstChildOfClass("UISizeConstraint") then new("UISizeConstraint", { MaxSize = Vector2.new(460, 74), MinSize = Vector2.new(220, 52) }, btn) end
	-- 外发光（按钮后面）+ 外扩环
	local glow = new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = Style.glow, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.new(1.5, 30, 2.6, 30), ImageTransparency = 0.2, ZIndex = z }, btn)
	local ping = new("Frame", { Name = "Ping", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), ZIndex = z }, btn)
	corner(ping)
	local pingStroke = new("UIStroke", { Thickness = 3, Transparency = 1 }, ping)
	-- 按钮本体：几层同样是胶囊形的 Frame 叠起来（底色渐变 / 顶部高光 / 流光 / 闪白），天然按圆角裁切
	local function layer(name, zi, props)
		local f = new("Frame", { Name = name, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = zi }, btn)
		for k, v in pairs(props or {}) do f[k] = v end
		corner(f)
		return f
	end
	local fill = layer("Fill", z + 1)
	local grad = new("UIGradient", { Rotation = 90 }, fill)
	local shine = layer("Shine", z + 2, { BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.new(1, -14, 0.46, 0) })
	new("UIGradient", { Rotation = 90, Transparency = seq(0, 0.25, 1, 1) }, shine)
	-- 流光：整块胶囊白色，渐变透明度只留一条斜向亮带，动画移动 Offset
	local sweep = layer("Sweep", z + 3)
	local sweepGrad = new("UIGradient", { Rotation = 18, Transparency = seq(0, 1, 0.42, 1, 0.5, 0.5, 0.58, 1, 1, 1) }, sweep)
	local flash = layer("Flash", z + 4, { BackgroundTransparency = 1 })
	local body = fill
	-- 玻璃边：上亮下淡
	local rim = new("Frame", { Name = "Rim", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 5 }, btn)
	corner(rim)
	local rimStroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.6 }, rim)
	new("UIGradient", { Rotation = 90, Transparency = seq(0, 0.15, 1, 0.75) }, rimStroke)
	-- 文字（按钮自身的 Text 隐藏，改到这里显示）
	local label = new("TextLabel", { Name = "Label", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, -30, 0.62, 0), Position = UDim2.fromScale(0.5, 0.5),
		FontFace = Style.heavy, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = btn.Text, ZIndex = z + 6 }, btn)
	new("UITextSizeConstraint", { MaxTextSize = 34 }, label)
	local labelStroke = new("UIStroke", { Thickness = 2.6, Transparency = 0 }, label)
	local self = setmetatable({ btn = btn, scale = scale, glow = glow, ping = ping, pingStroke = pingStroke, grad = grad, sweep = sweep, sweepGrad = sweepGrad,
		flashF = flash, label = label, labelStroke = labelStroke, rimStroke = rimStroke, t0 = math.random() * 3, pulseT = 0 }, Btn)
	self:tone(tone or "ember", true)
	btn:GetPropertyChangedSignal("Text"):Connect(function() label.Text = btn.Text end)
	-- 按下：缩小 + 闪白；松开：回弹
	btn.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.93 }):Play()
		flash.BackgroundTransparency = 0.55
		TweenService:Create(flash, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end)
	btn.InputEnded:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	live[self] = true
	btn.Destroying:Connect(function() live[self] = nil end)
	return self
end

function Btn:tone(name, instant)
	local t = Style.TONES[name] or Style.TONES.ember
	self.toneName = name
	self.target = t
	if instant or not self.cur then self.cur = { t[1], t[2], t[3], t[4] } end
end

-- text 为 nil 时不改文字；opts.pulse 外圈扩散提示「现在！」；opts.shake 轻微抖动（超载）
function Btn:set(text, tone, opts)
	if text then self.btn.Text = text end
	if tone and tone ~= self.toneName then self:tone(tone) end
	opts = opts or {}
	self.pulse = opts.pulse == true
	self.shake = opts.shake == true
end

-- 一次性强调：白闪 + 外扩环（判定命中、领取）
function Btn:burst()
	self.flashF.BackgroundTransparency = 0.25
	TweenService:Create(self.flashF, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	self.pulseT = 0
	self.burstT = os.clock()
end

local function step(self, dt)
	local reduced = Style.reduced()
	local k = 1 - math.exp(-dt * 14)
	local cur, tg = self.cur, self.target
	for i = 1, 4 do cur[i] = cur[i]:Lerp(tg[i], k) end
	local t = clock + self.t0
	if self.toneName == "rainbow" then
		self.grad.Rotation = 0
		self.grad.Color = rainbow((t * 0.6) % 1)
		self.glow.ImageColor3 = Color3.fromHSV((t * 0.6) % 1, 0.55, 1)
	else
		self.grad.Rotation = 90
		self.grad.Color = ColorSequence.new(cur[1], cur[2])
		self.glow.ImageColor3 = cur[3]
	end
	self.labelStroke.Color = cur[4]
	-- 外发光呼吸
	local breathe = reduced and 0.5 or (0.5 + 0.5 * math.sin(t * 2.4))
	self.glow.ImageTransparency = (self.pulse and 0 or 0.15) + (self.pulse and 0 or 0.2 * (1 - breathe))
	-- 流光：每 2.8 s 扫过一次（pulse 时更快）
	if not reduced then
		local period = self.pulse and 1.1 or 2.8
		local u = (t % period) / 0.7
		self.sweepGrad.Offset = Vector2.new(-1 + 2 * math.min(u, 1), 0)
		self.sweep.Visible = u < 1
	else
		self.sweep.Visible = false
	end
	-- 外扩环：pulse 时每 0.6 s 一圈；burst 时一圈大的
	local ringU
	if self.burstT and os.clock() - self.burstT < 0.5 then
		ringU = (os.clock() - self.burstT) / 0.5
	elseif self.pulse and not reduced then
		self.pulseT += dt
		ringU = (self.pulseT % 0.6) / 0.6
	end
	if ringU then
		local grow = 26 * ringU -- 按像素外扩，宽屏上也只是一圈细环
		self.ping.Size = UDim2.new(1, grow, 1, grow)
		self.pingStroke.Transparency = 0.1 + 0.9 * ringU
		self.pingStroke.Color = self.toneName == "rainbow" and Color3.fromHSV((t * 0.6) % 1, 0.5, 1) or cur[1]
	else
		self.pingStroke.Transparency = 1
	end
	-- 抖动（超载）
	if self.shake and not reduced then
		self.btn.Rotation = math.sin(t * 61) * 1.2
	elseif self.btn.Rotation ~= 0 then
		self.btn.Rotation = 0
	end
end

if Run:IsClient() or not Run:IsRunning() then
	Run.RenderStepped:Connect(function(dt)
		clock += dt
		for b in pairs(live) do
			if b.btn.Parent and b.btn.Visible then step(b, dt) end
		end
	end)
end

return Style
