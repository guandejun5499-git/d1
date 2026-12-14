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
local spin = setmetatable({}, { __mode = "k" }) -- UIGradient → 每秒转多少度（M2 卡片：超级闪光光圈、神话内圈流光）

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
		if not Style.reduced() then
			for g, sp in pairs(spin) do
				if g.Parent then g.Rotation = (clock * sp) % 360 end
			end
		end
	end)
end

------------------------------------------------------------------ M2 · Roblox 风格控件（A-F1 定稿，12-01）
--[[
	Style.R：M2 面板和 HUD 新元素用的控件（粗黑描边 + 底部厚边 + 亮色渐变 + 白字黑描边），只管外观，不接逻辑。
	旧的 Style.apply / Style.button / Style.TONES 不变（飞行 HUD 的点火 / BOOST / CATCH 继续用霓虹样式，12-01 用户定）。
	  R.text(label, size?, color?)             白字（或指定色）+ 粗黑描边，FredokaOne 字体
	  R.panel(frame, title?, {close=bool})     夜空面板 + 粗黑外描边 + 内侧亮边；返回 { frame, title, close }
	  R.close(parent)                          红圆白叉关闭按钮（TextButton）
	  R.button(textButton, tone, {icon=name})  胶囊按钮；返回控制器 ctl:set(text?, tone?)；tone 见 R.BTN
	  R.tab(textButton, active)                页签：选中 = 蓝色按钮，未选 = 深色胶囊灰字
	  R.tile(textButton, color, icon, label)   分类方块按钮（U14 入口栏、商店页签）；color 见 R.TILE
	  R.card(frame, rarity, state?, variant?)  稀有度卡底：rarity = "普通" / "稀有" / "史诗" / "传说" / "限定" / "活动" 或品级 1–8 / "limited"；
	                                           state = "own"（默认）/ "dim"（未拥有）/ "lock"（未解锁）；传说及以上加内圈描边；variant 见下面 U-G1 一节
	  R.icon(parent, name, size?)              图标 ImageLabel（R.ICONS 里的资产；未上传时显示占位字）
	  R.reddot(parent, n?)                     红点角标（n 为数字时显示数字，nil 时小圆点，false 时隐藏）
	  R.progress(frame, nodes)                 节点进度条（U8 图鉴）；ctl:set(f, states)，states[i] = "done" / "ready" / "lock"
	  R.counter(frame)                         金币计数器（U13）；ctl:set(n)，ctl.plus 是绿色「+」按钮
	  Style.fmt(n)                             大数字缩写：不到 1 万写全数（1,234），1 万起 12.4K，100 万起 1.2M
]]
local R = {}
Style.R = R
local H = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
R.OUT = H("16162A")
R.PANEL = H("0F122C")
R.ROW = H("1D2350")
R.GOLD = H("FFD84A")
R.GREEN = H("7CF29A")
R.font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold) -- 中文走系统回退字体（不随字重变粗），靠粗描边撑住
-- 按钮色调 { 左上, 右下, 文字 }
R.BTN = {
	ember = { H("FFE14D"), H("FF8A1F"), WHITE }, -- 金币购买（主操作）
	gold = { H("FFF27A"), H("FFB21F"), WHITE }, -- 领取
	emerald = { H("C6FF5C"), H("2FD36B"), WHITE }, -- 确认 / 装备
	robux = { H("8CFFC0"), H("19C46A"), WHITE }, -- Robux / 获取金币
	blue = { H("6FD2FF"), H("1F7BFF"), WHITE }, -- 通用 / 选中页签
	danger = { H("FF9A9A"), H("FF3B5C"), WHITE }, -- 卖出 / 警告
	pink = { H("FF9AD6"), H("FF3B8E"), WHITE },
	sun_sky = { H("FFE45C"), H("4FE0FF"), WHITE }, -- 通行证（金钱）
	lime_orange = { H("C6F05C"), H("FFA62B"), WHITE }, -- 通行证（幸运）
	slate = { H("D2D6E2"), H("8C92AA"), H("3A3F55") }, -- 买不起 / 禁用 / MAX / 已拥有
	off = { H("1A1F48"), H("1A1F48"), Style.muted }, -- 未选中的页签
}
R.TILE = {
	orange = { H("FFB23D"), H("FF5A1F") }, yellow = { H("FFF04D"), H("FFB21F") }, blue = { H("5CD6FF"), H("1F7BFF") },
	green = { H("7CFFB0"), H("19C46A") }, purple = { H("D08CFF"), H("7C3BFF") }, pink = { H("FF9AD6"), H("FF3B8E") },
}
-- 稀有度：{ 亮, 暗 }
R.RARITY = {
	["普通"] = { H("B8C2D1"), H("2E3550") }, ["稀有"] = { H("2F8CFF"), H("0E2A66") }, ["史诗"] = { H("A45CFF"), H("2A0F5E") },
	["传说"] = { H("FF9A2E"), H("4A1A06") }, ["限定"] = { H("FFC53D"), H("4A3206") }, ["活动"] = { H("4FD8FF"), H("0B3A52") },
}
R.TIER = { { H("8E9AB0"), H("3B4258") }, { H("2F8CFF"), H("102C6E") }, { H("FFC53D"), H("3A2508") }, { H("A45CFF"), H("2A0F5E") }, { H("FF9A2E"), H("4A1A06") } }
do
	local cs, kp = { "FF5E7A", "FFB33D", "FFE45C", "3BD85C", "2FD3C8", "4F8BFF", "A46BFF" }, {}
	for i, c in ipairs(cs) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (#cs - 1), H(c)) end
	R.RAINBOW = ColorSequence.new(kp)
end
------------------------------------------------------------------ M2 · 品级阶梯（U-G1，12-11；色值 = A-G3 v2，12-10 用户验收）
--[[
	R.TIER[1..8]      { 亮, 暗 }：1 基础 / 2 高级 / 3 精英 / 4 史诗 / 5 传说（沿用）+ 6 神话 / 7 星耀（预留）/ 8 宇宙（预留）
	R.TIER.limited    限定（星鲲号等活动火箭，不排级）：青绿。机器人 / 蛋的 R.RARITY["限定"] 仍是金色，不动
	R.TIER_GRAD[k]    卡底三段渐变（6–8、limited）；没有的用 { 亮, 暗 } 两段
	R.TIER_INNER[k]   内圈描边：5 彩虹、6 红白（慢速流光）、7 白金 + 星芒、8 星云 + 星点、limited 极光
	R.TIER_NAME[k]    英文名（卡上标签用）；R.TIER_TEXT[k] 名字文字色 / 未拥有时的描边色（星耀太浅、宇宙太暗，另给）
	R.VARIANT         闪光 / 超级闪光：卡外的光和角标（shiny 金、super 彩虹）
	R.card(frame, k, state?, variant?)  k = 1–8 / "limited" / R.RARITY 的中文键；variant = nil / "shiny" / "super"（只在 state = "own" 时显示）
	R.variant(frame, variant?)          单独换变体光 + 角标（nil = 去掉）
	R.tierKey(k)                        "传说" / "神话" / "星耀" / "宇宙" → 5–8（内圈、装饰用），其他原样返回
]]
local function cs3(a, b, c) return ColorSequence.new({ ColorSequenceKeypoint.new(0, H(a)), ColorSequenceKeypoint.new(0.5, H(b)), ColorSequenceKeypoint.new(1, H(c)) }) end
local function csN(list)
	local kp = {}
	for i, c in ipairs(list) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (#list - 1), H(c)) end
	return ColorSequence.new(kp)
end
R.TIER[6] = { H("FF4D6A"), H("3A0410") }
R.TIER[7] = { H("FFFFFF"), H("2A2F6E") }
R.TIER[8] = { H("2A1E66"), H("020108") }
R.TIER.limited = { H("5CFFC0"), H("042E28") }
R.TIER_GRAD = { [6] = cs3("FF4D6A", "C8102E", "3A0410"), [7] = cs3("FFFFFF", "C9D4FF", "2A2F6E"), [8] = cs3("2A1E66", "0C0828", "020108"),
	limited = cs3("5CFFC0", "12A884", "042E28") }
R.TIER_INNER = { [5] = R.RAINBOW, [6] = csN({ "FFFFFF", "FF3B5C", "FFC2CC", "FF3B5C", "FFFFFF" }), [7] = csN({ "FFFFFF", "C9D4FF", "FFFFFF", "9FB4FF", "FFFFFF" }),
	[8] = csN({ "3BD8FF", "7C3BFF", "FF5EC8", "7C3BFF", "3BD8FF" }), limited = csN({ "5CFFC0", "9F8CFF", "FF8AD8", "9F8CFF", "5CFFC0" }) }
R.TIER_NAME = { "BASIC", "ADVANCED", "ELITE", "EPIC", "LEGEND", "MYTHIC", "CELESTIAL", "COSMIC", limited = "LIMITED" }
R.TIER_TEXT = { [7] = H("E6ECFF"), [8] = H("B9A4FF") }
R.RARITY["神话"] = R.TIER[6]
R.RARITY["星耀"] = R.TIER[7]
R.RARITY["宇宙"] = R.TIER[8]
local RARITY_TIER = { ["传说"] = 5, ["神话"] = 6, ["星耀"] = 7, ["宇宙"] = 8 } -- 只给内圈 / 装饰用；卡底颜色仍按 R.RARITY（普通 ≠ 基础色）
function R.tierKey(k) return RARITY_TIER[k] or k end
-- { 光色, 角标渐变, 角标文字, 角标字 }
R.VARIANT = {
	shiny = { H("FFD84A"), ColorSequence.new(H("FFF27A"), H("FFB21F")), H("3A2008"), "SHINY" },
	super = { H("FF9AD6"), R.RAINBOW, H("2A0F3A"), "SUPER" },
}
-- 图标资产（art/ui/icons/icon_<名字>.png，12-01 上传；生成脚本 art/concept/src/export_icons.py）
R.ICONS = {
	coin = "rbxassetid://72797585371714",
	coins = "rbxassetid://129557697448048",
	robux = "rbxassetid://106990643943626",
	clover = "rbxassetid://132692447178804",
	dice = "rbxassetid://128843909697900",
	book = "rbxassetid://98839228910014",
	bag = "rbxassetid://111624347582348",
	basket = "rbxassetid://128813362077126",
	egg = "rbxassetid://93553064564464",
	potion = "rbxassetid://132350470852694",
	rocket = "rbxassetid://95051618595881",
	planet = "rbxassetid://85451230266026",
	x2 = "rbxassetid://132204588561302",
	lock = "rbxassetid://140369882228979",
	gift = "rbxassetid://112763768444707",
	trophy = "rbxassetid://74209260759672",
	crown = "rbxassetid://120907683395957",
	star = "rbxassetid://107131440192673",
	wrench = "rbxassetid://100272510916724",
	gear = "rbxassetid://111506921171241",
	bot = "rbxassetid://102712883447779",
	-- 12-01 第二批（用户确认上传）：部位通用图标 + 三种蛋
	nose = "rbxassetid://92162848282484",
	tank = "rbxassetid://118399715198693",
	engine = "rbxassetid://94041820312147",
	fins = "rbxassetid://77538479158681",
	egg_moon = "rbxassetid://87452724771303",
	egg_jupiter = "rbxassetid://93204898586617",
	egg_neptune = "rbxassetid://78969494976468",
}
local FALLBACK = { coin = "$", coins = "$", robux = "R", clover = "L", dice = "D", book = "B", bag = "P", basket = "S", egg = "E", potion = "+",
	rocket = "^", planet = "O", x2 = "x2", lock = "#", gift = "G", trophy = "T", crown = "C", star = "*", wrench = "W", gear = "@", bot = "R",
	nose = "N", tank = "F", engine = "M", fins = "W", egg_moon = "E", egg_jupiter = "E", egg_neptune = "E" }

local function rstroke(o, th, col, border)
	local s = new("UIStroke", { Thickness = th, Color = col or R.OUT, LineJoinMode = Enum.LineJoinMode.Round }, o)
	if border then s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end
	return s
end

function Style.fmt(n)
	n = math.floor(n + 0.5)
	if n >= 1e6 then return (string.format("%.1fM", n / 1e6):gsub("%.0M", "M")) end
	if n >= 1e4 then return (string.format("%.1fK", n / 1e3):gsub("%.0K", "K")) end
	local s = tostring(n)
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

function R.text(lbl, size, color, thick)
	lbl.FontFace = R.font
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color or WHITE
	if size then lbl.TextSize = size end
	local s = lbl:FindFirstChild("RStroke") or new("UIStroke", { Name = "RStroke" }, lbl)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = R.OUT
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Thickness = thick or math.clamp((size or 24) * 0.14, 2, 4.5)
	return lbl
end

function R.icon(parent, name, size)
	local id = R.ICONS[name]
	local img = new("ImageLabel", { Name = "Icon_" .. name, BackgroundTransparency = 1, Image = id or "", ScaleType = Enum.ScaleType.Fit,
		Size = size and UDim2.fromOffset(size, size) or UDim2.fromScale(1, 1), ZIndex = parent.ZIndex + 3 }, parent)
	new("UIAspectRatioConstraint", {}, img)
	if not id or id == "" then
		local t = new("TextLabel", { Name = "Fallback", Text = FALLBACK[name] or "?", Size = UDim2.fromScale(1, 1), TextScaled = true, ZIndex = img.ZIndex }, img)
		R.text(t, nil, R.GOLD, 2.5)
	end
	return img
end

function R.close(parent)
	local b = new("TextButton", { Name = "Close", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(42, 42), BackgroundColor3 = H("FF3B4E"), BorderSizePixel = 0, ZIndex = parent.ZIndex + 4 }, parent)
	corner(b)
	rstroke(b, 3.5, nil, true)
	R.text(new("TextLabel", { Text = "X", Size = UDim2.fromScale(1, 1), TextSize = 24, ZIndex = b.ZIndex + 1 }, b), 24)
	return b
end

function R.panel(frame, title, opts)
	opts = opts or {}
	frame.BackgroundColor3 = R.PANEL
	frame.BackgroundTransparency = 0.06
	frame.BorderSizePixel = 0
	corner(frame, UDim.new(0, 18))
	rstroke(frame, 4, nil, true)
	local edge = new("Frame", { Name = "Edge", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = frame.ZIndex }, frame)
	corner(edge, UDim.new(0, 14))
	local es = new("UIStroke", { Color = WHITE, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, edge)
	new("UIGradient", { Rotation = 90, Transparency = seq(0, 0.3, 1, 0.9) }, es)
	local ctl = { frame = frame }
	if title then
		ctl.title = new("TextLabel", { Name = "Title", Text = title, Position = UDim2.fromOffset(22, 10), Size = UDim2.new(1, -90, 0, 40),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = frame.ZIndex + 2 }, frame)
		R.text(ctl.title, 28)
	end
	if opts.close ~= false then ctl.close = R.close(frame) end
	return ctl
end

-- 按钮
local RBtn = {}
RBtn.__index = RBtn
local ctls = setmetatable({}, { __mode = "k" })

function R.button(btn, tone, opts)
	opts = opts or {}
	for _, c in ipairs(btn:GetChildren()) do
		if c:IsA("UICorner") or c:IsA("UIStroke") or c:IsA("UIGradient") then c:Destroy() end
	end
	btn.AutoButtonColor = false
	btn.BackgroundTransparency = 1
	btn.TextTransparency = 1
	btn.BorderSizePixel = 0
	btn.ClipsDescendants = false
	local z = btn.ZIndex
	local scale = btn:FindFirstChildOfClass("UIScale") or new("UIScale", {}, btn)
	local lip = new("Frame", { Name = "Lip", BackgroundColor3 = R.OUT, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), ZIndex = z }, btn)
	corner(lip)
	rstroke(lip, 3, nil, true)
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1 }, btn)
	corner(fill)
	rstroke(fill, 3, nil, true)
	local grad = new("UIGradient", { Rotation = 30 }, fill)
	local shine = new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BackgroundTransparency = 0.62, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.1, 0), Size = UDim2.new(1, -18, 0.32, 0), ZIndex = z + 2 }, btn)
	corner(shine)
	local label = new("TextLabel", { Name = "Label", Text = btn.Text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -24, 0.6, 0), TextScaled = true, ZIndex = z + 4 }, btn)
	R.text(label, nil, nil, opts.thick or 3)
	new("UITextSizeConstraint", { MaxTextSize = opts.maxText or 40 }, label)
	local icon
	if opts.icon then
		icon = R.icon(btn, opts.icon)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 12, 0.5, 0)
		icon.Size = UDim2.fromScale(0.72, 0.72)
		icon.ZIndex = z + 4
		label.Position = UDim2.new(0.5, 16, 0.5, 0)
		label.Size = UDim2.new(1, -64, 0.6, 0)
	end
	local self = setmetatable({ btn = btn, grad = grad, label = label, fill = fill, shine = shine, scale = scale, icon = icon }, RBtn)
	self:set(nil, tone or "ember")
	btn:GetPropertyChangedSignal("Text"):Connect(function() label.Text = btn.Text end)
	btn.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.94 }):Play()
	end)
	btn.InputEnded:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	ctls[btn] = self
	return self
end

function RBtn:set(text, tone)
	if text then self.btn.Text = text end
	if tone then
		local t = R.BTN[tone] or R.BTN.ember
		self.toneName = tone
		self.grad.Color = ColorSequence.new(t[1], t[2])
		self.label.TextColor3 = t[3]
		self.label.RStroke.Enabled = t[3] == WHITE
		self.shine.Visible = tone ~= "off"
	end
end

function R.tab(btn, active)
	local c = ctls[btn] or R.button(btn, "blue", { maxText = 24 })
	c:set(nil, active and "blue" or "off")
	return c
end

function R.reddot(parent, n)
	local d = parent:FindFirstChild("RedDot")
	if n == false then
		if d then d.Visible = false end
		return d
	end
	if not d then
		d = new("Frame", { Name = "RedDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), BackgroundColor3 = H("FF3B5C"),
			BorderSizePixel = 0, ZIndex = parent.ZIndex + 8 }, parent)
		corner(d)
		rstroke(d, 3, nil, true)
		R.text(new("TextLabel", { Name = "N", Size = UDim2.fromScale(1, 1), TextSize = 16, ZIndex = d.ZIndex + 1 }, d), 16)
	end
	d.Visible = true
	d.N.Text = n and tostring(n) or ""
	d.Size = n and UDim2.fromOffset(math.max(26, 14 + #tostring(n) * 10), 26) or UDim2.fromOffset(18, 18)
	return d
end

function R.tile(btn, color, icon, label, dot)
	local c = R.TILE[color] or R.TILE.blue
	btn.AutoButtonColor = false
	btn.BackgroundTransparency = 1
	btn.TextTransparency = 1
	btn.BorderSizePixel = 0
	local z = btn.ZIndex
	new("UIAspectRatioConstraint", {}, btn)
	local scale = btn:FindFirstChildOfClass("UIScale") or new("UIScale", {}, btn)
	local lip = new("Frame", { Name = "Lip", BackgroundColor3 = R.OUT, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0.05, 0), Size = UDim2.fromScale(1, 1), ZIndex = z }, btn)
	corner(lip, UDim.new(0.2, 0))
	rstroke(lip, 3.5, nil, true)
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1 }, btn)
	corner(fill, UDim.new(0.2, 0))
	rstroke(fill, 3.5, nil, true)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c[1], c[2]) }, fill)
	local shine = new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BackgroundTransparency = 0.65, BorderSizePixel = 0, Position = UDim2.fromScale(0.1, 0.06),
		Size = UDim2.fromScale(0.8, 0.22), ZIndex = z + 2 }, btn)
	corner(shine)
	local img = R.icon(btn, icon)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.44)
	img.Size = UDim2.fromScale(0.72, 0.72)
	img.ZIndex = z + 3
	if label then
		local l = new("TextLabel", { Name = "Label", Text = label, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.98),
			Size = UDim2.fromScale(1.1, 0.3), TextScaled = true, ZIndex = z + 5 }, btn)
		R.text(l, nil, nil, 3)
	end
	if dot ~= nil then R.reddot(btn, dot) end
	btn.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 0.92 }):Play()
	end)
	btn.InputEnded:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	return btn
end

local STAR = Style.glow -- 12-11：glow.png 在卡上显示成灰色小方块，改用白色柔光
local function deco(parent, props)
	local o = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = parent.ZIndex + 1 }, parent)
	for k, v in pairs(props) do o[k] = v end
	return o
end
-- 品级装饰（6 神话 / 7 星耀 / 8 宇宙 / limited）：放在卡里一层裁切 Frame 里，未拥有时隐藏
local function tierFX(frame, k)
	local fx = frame:FindFirstChild("TierFX")
	if fx and fx:GetAttribute("Tier") == tostring(k) then return fx end
	if fx then fx:Destroy() end
	if not (k == 6 or k == 7 or k == 8 or k == "limited") then return nil end
	fx = new("Frame", { Name = "TierFX", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ClipsDescendants = true,
		ZIndex = frame.ZIndex }, frame)
	fx:SetAttribute("Tier", tostring(k))
	if k == 6 then -- 神话：内圈外侧一圈红色柔光
		local g = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = fx.ZIndex }, fx)
		corner(g, UDim.new(0, 11))
		new("UIStroke", { Color = H("FF8A9E"), Thickness = 6, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, g)
	elseif k == 7 then -- 星耀：三颗白色星芒
		for _, s in ipairs({ { 0.08, 0.06, 0.34 }, { 0.92, 0.94, 0.28 }, { 0.78, 0.2, 0.18 } }) do
			deco(fx, { Image = STAR, Position = UDim2.fromScale(s[1], s[2]), Size = UDim2.fromScale(s[3], s[3]), SizeConstraint = Enum.SizeConstraint.RelativeXX, ImageTransparency = 0.05 })
		end
	elseif k == 8 then -- 宇宙：三团星云 + 星点
		for _, s in ipairs({ { 0.3, 0.3, 0.9, "7C3BFF", 0.45 }, { 0.75, 0.65, 0.8, "FF5EC8", 0.6 }, { 0.6, 0.2, 0.55, "3BD8FF", 0.6 } }) do
			deco(fx, { Image = Style.glow, Position = UDim2.fromScale(s[1], s[2]), Size = UDim2.fromScale(s[3], s[3]), SizeConstraint = Enum.SizeConstraint.RelativeXX,
				ImageColor3 = H(s[4]), ImageTransparency = s[5] })
		end
		local rng = Random.new(8)
		for _ = 1, 14 do
			local d = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = rng:NextNumber(0.1, 0.6), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(rng:NextNumber(0.06, 0.94), rng:NextNumber(0.05, 0.95)), Size = UDim2.fromOffset(2, 2), ZIndex = fx.ZIndex + 1 }, fx)
			corner(d)
		end
	else -- 限定：一条斜向极光飘带
		deco(fx, { Image = Style.glow, Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromScale(1.6, 0.34), Rotation = -10, ImageTransparency = 0.78 })
	end
	return fx
end

function R.card(frame, rarity, state, variant)
	state = state or "own"
	local k = R.tierKey(rarity)
	local c = ((type(rarity) == "number" or rarity == "limited") and R.TIER[rarity]) or R.RARITY[rarity] or R.RARITY["普通"]
	local inner = R.TIER_INNER[k]
	frame.BorderSizePixel = 0
	if not frame:FindFirstChildOfClass("UICorner") then corner(frame, UDim.new(0, 14)) end
	local s = frame:FindFirstChild("RStroke") or rstroke(frame, 3.5, nil, true)
	s.Name = "RStroke"
	local g = frame:FindFirstChild("RarityGrad") or new("UIGradient", { Name = "RarityGrad", Rotation = 90 }, frame)
	local rb = frame:FindFirstChild("Rainbow") -- 内圈描边（名字沿用：最早只有传说的彩虹圈）
	local fx = tierFX(frame, k)
	if state == "own" then
		frame.BackgroundColor3 = WHITE
		frame.BackgroundTransparency = 0
		g.Enabled = true
		g.Color = R.TIER_GRAD[k] or ColorSequence.new(c[1], c[2])
		s.Color = R.OUT
		s.Transparency = 0
		if inner and not rb then
			rb = new("Frame", { Name = "Rainbow", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = frame.ZIndex + 1 }, frame)
			corner(rb, UDim.new(0, 11))
			local rs = new("UIStroke", { Thickness = 3, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, rb)
			new("UIGradient", {}, rs)
		end
		if rb then
			rb.Visible = inner ~= nil
			if inner then
				local rg = rb.UIStroke.UIGradient
				rg.Color = inner
				spin[rg] = k == 6 and 45 or nil
			end
		end
		if fx then fx.Visible = true end
	else
		frame.BackgroundColor3 = H("141836")
		frame.BackgroundTransparency = 0
		g.Enabled = false
		s.Color = R.TIER_TEXT[k] or c[1]
		s.Transparency = state == "lock" and 0.6 or 0.4
		if rb then rb.Visible = false end
		if fx then fx.Visible = false end
	end
	R.variant(frame, state == "own" and variant or nil)
	return frame
end

-- 闪光 / 超级闪光：卡外两圈光（实线 + 柔光）+ 顶部居中角标 + 两颗星芒；super 的光圈慢慢转
function R.variant(frame, variant)
	local v = variant and R.VARIANT[variant]
	local vg, tag = frame:FindFirstChild("VariantGlow"), frame:FindFirstChild("VariantTag")
	if not v then
		if vg then vg.Visible = false end
		if tag then tag.Visible = false end
		return frame
	end
	local z = frame.ZIndex
	if not vg then
		vg = new("Frame", { Name = "VariantGlow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 10, 1, 10), ZIndex = z }, frame)
		corner(vg, UDim.new(0, 18))
		new("UIGradient", { Name = "G" }, new("UIStroke", { Name = "Line", Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE }, vg))
		local soft = new("Frame", { Name = "Soft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 12, 1, 12), ZIndex = z }, vg)
		corner(soft, UDim.new(0, 22))
		new("UIGradient", { Name = "G" }, new("UIStroke", { Name = "Line", Thickness = 6, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE }, soft))
		for i, p in ipairs({ { 0.06, 0.3, 0.2 }, { 0.95, 0.72, 0.16 } }) do
			deco(vg, { Name = "Spark" .. i, Image = STAR, Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(p[3], p[3]), SizeConstraint = Enum.SizeConstraint.RelativeXX,
				ZIndex = z + 6 })
		end
	end
	if not tag then
		tag = new("Frame", { Name = "VariantTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.62, 0, 0, 22),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 7 }, frame)
		new("UISizeConstraint", { MaxSize = Vector2.new(110, 30) }, tag)
		corner(tag)
		rstroke(tag, 2.5, nil, true)
		new("UIGradient", { Name = "G" }, tag)
		local t = new("TextLabel", { Name = "T", Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), TextScaled = true, ZIndex = z + 8 }, tag)
		R.text(t, nil, nil, 0)
		t.RStroke.Enabled = false
	end
	vg.Visible, tag.Visible = true, true
	for _, line in ipairs({ vg.Line, vg.Soft.Line }) do
		line.Color = variant == "super" and WHITE or v[1]
		line.G.Color = variant == "super" and R.RAINBOW or ColorSequence.new(WHITE)
		spin[line.G] = variant == "super" and 60 or nil
	end
	for i = 1, 2 do vg["Spark" .. i].ImageColor3 = i == 1 and WHITE or v[1] end
	tag.G.Color = v[2]
	tag.T.Text = v[4]
	tag.T.TextColor3 = v[3]
	return frame
end

function R.progress(frame, nodes)
	frame.BackgroundColor3 = H("1A1F48")
	frame.BorderSizePixel = 0
	corner(frame)
	rstroke(frame, 3.5, nil, true)
	local z = frame.ZIndex
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = z + 1 }, frame)
	corner(fill)
	rstroke(fill, 3.5, nil, true)
	new("UIGradient", { Color = ColorSequence.new(H("56E0FF"), H("7C58FF")) }, fill)
	local ctl = { frame = frame, fill = fill, nodes = {} }
	for i, nd in ipairs(nodes or {}) do
		local n = new("Frame", { Name = "Node" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(nd.f, 0.5), Size = UDim2.new(0, 34, 0, 34),
			BackgroundTransparency = 1, ZIndex = z + 3 }, frame)
		local img = R.icon(n, "gift")
		img.ZIndex = z + 3
		local t = new("TextLabel", { Name = "Text", Text = nd.text or "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4),
			Size = UDim2.fromOffset(90, 26), TextSize = 22, ZIndex = z + 3 }, n)
		R.text(t, 22, R.GOLD)
		ctl.nodes[i] = { frame = n, img = img, text = t }
	end
	function ctl:set(f, states)
		self.fill.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)
		self.fill.Visible = f > 0
		for i, nd in ipairs(self.nodes) do
			local st = states and states[i] or "lock"
			nd.img.ImageTransparency = st == "lock" and 0.5 or 0
			nd.frame.Size = st == "ready" and UDim2.fromOffset(46, 46) or UDim2.fromOffset(34, 34)
			nd.text.TextColor3 = st == "lock" and Style.muted or R.GOLD
		end
	end
	return ctl
end

function R.counter(frame)
	frame.BackgroundColor3 = R.PANEL
	frame.BackgroundTransparency = 0.05
	frame.BorderSizePixel = 0
	corner(frame)
	rstroke(frame, 4, nil, true)
	local z = frame.ZIndex
	local img = R.icon(frame, "coins")
	img.AnchorPoint = Vector2.new(0, 0.5)
	img.Position = UDim2.new(0, 6, 0.5, 0)
	img.Size = UDim2.fromScale(0.9, 0.9)
	local v = new("TextLabel", { Name = "Value", Text = "0", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 64, 0.5, 0), Size = UDim2.new(1, -116, 0.72, 0),
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 2 }, frame)
	R.text(v, nil, R.GOLD, 3)
	local plus = new("TextButton", { Name = "Plus", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromScale(0.78, 0.78), BackgroundColor3 = H("2FD36B"), BorderSizePixel = 0, ZIndex = z + 2 }, frame)
	new("UIAspectRatioConstraint", {}, plus)
	corner(plus)
	local plusStroke = rstroke(plus, 3.5, nil, true)
	R.text(new("TextLabel", { Text = "+", Size = UDim2.fromScale(1, 1), TextScaled = true, ZIndex = z + 3 }, plus), nil, nil, 2.5)
	-- 12-13 矮屏（栏高 < 52，手机横屏 190×44）：「+」0.78 倍只有 34，低于可点底线 38 → 固定 40、描边 3；
	-- 数字区右缘在栏宽 −52，「+」左缘在栏宽 −46，留 6 px，不挤数字。PC（54 高）仍是 0.78 倍。
	local function fitPlus()
		local h = frame.AbsoluteSize.Y
		if h > 0 and h < 52 then
			plus.Size = UDim2.fromOffset(40, 40)
			if plusStroke then plusStroke.Thickness = 3 end
		else
			plus.Size = UDim2.fromScale(0.78, 0.78)
			if plusStroke then plusStroke.Thickness = 3.5 end
		end
	end
	fitPlus()
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPlus)
	local ctl = { frame = frame, value = v, plus = plus }
	function ctl:set(n) self.value.Text = Style.fmt(n) end
	return ctl
end

return Style
