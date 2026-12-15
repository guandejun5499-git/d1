--[[
	SetUI · M2 火箭套装 UI 构件（客户端，12-11 美术）
	版式：U-G2 Roll 台选套装（B）、U-G3 新火箭图鉴（A）、U-G4 合成页（B），12-11 制作人确认（art/concept/rocket_sets/U-G*_版式.png）。
	只管外观：数据由调用方 ctl:set(...) 给，点击通过 ctl.onXxx 回调交出去（调用方赋值函数）；模型预览（ViewportFrame / IndexRocket）放进 ctl.view。
	尺寸是 1920 × 1080 下的像素（offset），手机由调用方套 UIScale。游戏内文字英文，由调用方传。
	品级 tier = 1–8 或 "limited"（颜色见 UIStyle 的 U-G1 一节）；variant = nil / "shiny" / "super"。

	公用
	  SetUI.SLOTS                              { "nose", "tank", "engine", "fins" }（= Economy.SLOTS）
	  SetUI.partIcon(parent, slot, variant?)  部位图标 ImageLabel；shiny 金色渐变、super 彩虹渐变
	  SetUI.slots(parent, size?, gap?)        4 个部位格 → ctl:set(owned)：owned[slot] = true 亮 + 绿点；ctl:pop(slot) 轻弹一下
	U-G2 Roll 台选套装
	  SetUI.chip(parent)                       屏幕下方胶囊 520 × 76（默认屏幕下方正中，离底 74；12-15 U-G5d B：440 → 520，多出的宽度全给槽位）
	                                           12-13 U-H1 矮屏固定像素版（SetUI.CHIP_FIXED = true）：parent 有属性 ChipFixed（Vector2，逻辑的 SetChipLayer
	                                           在 HUD 高 < 520 时给 240 × 44）就按这个尺寸重排：CHASING 12、星名 16（太长自动缩到 12）、4/4 ✓ / NEW 14、
	                                           部位格 17（12-15 U-G5d B：逻辑给 320 × 44，部位格 28 / 槽距 42）；属性变了（换屏幕 / 转屏）自动重排，nil = 回到 520 × 76。Position 归逻辑（setChipShow），这里不改
	                                           ctl:set{ state = "none" | "chasing" | "done" | "new", name, tier, owned, slots? }；ctl.onClick()；ctl:pop(slot)
	                                           12-14 5.2 第 7 条（U-G5 C，制作人审：不用套装色）：slots[slot] = { state = "owned" } 亮 + 绿勾 /
	                                           { state = "pad", price } 台上有、未拥有：亮 + 白虚线外圈脉动（1.0 ↔ 1.15，0.8 s）；12-14 制作人：胶囊上不显示金额（不挂价格角标、不挂「$」）/
	                                           { state = "none" } 暗；没给 slots 时按 owned。点槽位不做指引（D）。
	                                           12-14 胶囊直接买（制作人，推翻 U-G5「不在胶囊上买」，二次确认）：亮着的槽位（pad）可点 → ctl.onSlot(slot)；
	                                           PC 悬停 / 按下有反馈。逻辑定确认流程：ctl:confirmShow(slot, price) 弹「BUY [金币] 1,500」气泡（胶囊上唯一显示价格的时候，
	                                           在胶囊上沿外、尖对准槽位，不挡相邻槽位）→ 点气泡 ctl.onConfirm(slot)；ctl:confirmOk / confirmCancel(slot) 收气泡；
	                                           ctl.bubble = 气泡本体（逻辑判断「点别处」用）。ctl:busy(slot, on) 请求在路上（槽位半透明、不响应）；
	                                           ctl:bought(slot) 图标沿弧线飞向 BAG（ctl.bagTarget 或 ScreenGui 里的 TilePARTS）+ 落点白圈；ctl:failed(slot) 槽位红一下 + 抖一下。
	                                           ctl:bump(slots)：揭晓出了正在追的那套（第 4 条）→ 胶囊整体上跳 10 px、0.25 s 回落，slots 里的槽位各弹一下
	                                           12-14 U-G5b B 版（制作人选，SetUI.BANNER = true）：bump 先出横幅 SetUI.banner（列这次台上、还没拥有的件），
	                                           停 3 s（点一下提前收）→ 缩成光点飞进胶囊对应槽位 → 胶囊跳 10 px + 槽位弹一下；横幅期间这几个槽位先不出虚线圈，光点到了才出。
	                                           胶囊本身不放大。价格只在横幅小卡上（胶囊不显示金额）。颜色只用现有配色（白 + 品级色），不加套装色。
	  SetUI.banner(gui)                        12-14 U-G5b B 版横幅 → ctl:show{ name, tier, short, items = { { slot, price, shiny } } }（动画落下）/
	                                           ctl:show(d, true)（静态摆好，Edit 预览用）；ctl:collapse(onArrive?)：缩起 + 每件一个光点飞向 ctl.target(slot) 给的屏幕坐标；
	                                           ctl:hide()；ctl.onTap()。PC：屏幕顶部居中 900 × 132（4 件加宽），按屏高缩放；
	                                           矮屏（short）：第二行居中 400 × 52（= Notice 提示条位置 y 72），只写标题 + 部位小图标，价格看卡
	                                           显示 / 隐藏（走进 Roll 区）由调用方切 ctl.frame.Visible
	  SetUI.setCard(parent)                    套装大卡 240 × 424 → ctl:set{ name, tier, owned, chasing, locked, lockText }；ctl.view；ctl.onClick()
	  SetUI.noneCard(parent)                   「NONE」卡 240 × 424 → ctl:set{ chasing }；ctl.onClick()
	  SetUI.setPopup(parent)                   弹窗 1060 × 660 + 背后压暗 50% → ctl:set(list, chase)：list[i] = { key, name, tier, owned, locked, lockText }，
	                                           chase = 正在追的 key 或 nil；ctl.onPick(key | nil)、ctl.onClose()；ctl.cards[key].view 放模型；ctl:show(bool)
	                                           选好后由调用方 chaseSet(key) 并 0.3 s 后关
	U-G3 新火箭图鉴
	  SetUI.codexCard(parent, w?, h?)          图鉴卡（默认 89 × 128）→ ctl:set{ tier, state = "own" | "dim" | "lock", variant, name, sub }；ctl.view；ctl.onClick()
	  SetUI.rowTag(parent, variant)            行头：NORMAL 灰字 / SHINY 金角标 / SUPER 彩虹角标
	  SetUI.colHead(parent, name, tier)        列头：名字 + 品级色条
	  SetUI.limitedStrip(parent)               限定行底条（青绿 + LIMITED 角标）→ ctl:set{ name, tags, title, lines }；ctl.cards 里放 3 张 codexCard
	  SetUI.detail(parent)                     点卡详情小窗 360 × 470 → ctl:set{ tier, state, variant, title, cond, owned }；ctl.view；ctl.onClose()
	U-G4 合成页
	  SetUI.fuseRow(parent)                    合成行（宽随父级，高 108）→ ctl:set{ slot, name, tier, variant = "normal" | "shiny", count, price, afford, need }；ctl.onFuse()
	  SetUI.almost(parent)                     不够 5 件的一行灰字 → ctl:set(list)（{ "STORM TANK 3/5", … }，最多 4 个）
	  SetUI.fuseResult(parent)                 合成成功小窗 420 × 400 → ctl:show{ slot, name, variant, bonus }；ctl:hide()；ctl.onOk()、ctl.onEquip()
	  SetUI.fuseEmpty(parent)                  一件都不够 5 个时的空状态
	预览
	  SetUI.demo(screenGui, page)              page = "roll" / "codex" / "fuse"：按版式摆一屏假数据（Studio 验收用，不进游戏）
]]

local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Style = require(script.Parent.UIStyle)
local R = Style.R

local H = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local MUTED = Style.muted
local DIM = H("5A64A0")
local GREEN = R.GREEN
local SetUI = {}
SetUI.SLOTS = { "nose", "tank", "engine", "fins" }

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function zOf(o) return if o and o:IsA("GuiObject") then o.ZIndex else 1 end
local function corner(o, r) return new("UICorner", { CornerRadius = r or UDim.new(1, 0) }, o) end
local function stroke(o, th, col, tr)
	return new("UIStroke", { Thickness = th, Color = col or R.OUT, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, o)
end
local function label(parent, text, size, color, props)
	local l = new("TextLabel", { Text = text, Size = UDim2.new(1, 0, 0, size + 6), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = zOf(parent) + 2 }, parent)
	R.text(l, size, color)
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end
local function tierColor(tier)
	local c = R.TIER[tier]
	return R.TIER_TEXT[tier] or (c and c[1]) or R.GOLD
end
-- 按下缩小、松开回弹（同 R.button）
local function press(btn)
	local sc = btn:FindFirstChildOfClass("UIScale") or new("UIScale", {}, btn)
	btn.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(sc, TweenInfo.new(0.08), { Scale = 0.95 }):Play()
	end)
	btn.InputEnded:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	return sc
end
local function button(parent, name, props)
	local b = new("TextButton", { Name = name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = zOf(parent) + 1 }, parent)
	for k, v in pairs(props or {}) do b[k] = v end
	return b
end
local function fire(ctl, key, ...)
	local f = ctl[key]
	if f then task.spawn(f, ...) end
end
-- 小胶囊角标：auto 宽度
local function pill(parent, text, bg, fg, h, props)
	local p = new("Frame", { Name = "Pill", BackgroundColor3 = bg, BorderSizePixel = 0, Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = zOf(parent) + 3 }, parent)
	corner(p)
	stroke(p, 2.5)
	new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, p)
	local t = new("TextLabel", { Name = "T", Text = text, Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X, ZIndex = p.ZIndex + 1 }, p)
	R.text(t, math.floor(h * 0.62), fg, 0)
	t.RStroke.Enabled = false
	-- 12-13：调用方事后改胶囊的 ZIndex（如 setCard 的 CHASING、0/4）时，字跟着抬，始终压在胶囊上面（Global 层级下字曾被胶囊盖住）
	p:GetPropertyChangedSignal("ZIndex"):Connect(function() t.ZIndex = p.ZIndex + 1 end)
	for k, v in pairs(props or {}) do p[k] = v end
	return p
end
local function gradient(o, cs, rot)
	local g = o:FindFirstChild("G") or new("UIGradient", { Name = "G" }, o)
	g.Color = cs
	g.Rotation = rot or 0
	return g
end

------------------------------------------------------------------ 公用
function SetUI.partIcon(parent, slot, variant)
	local img = R.icon(parent, slot)
	local g = img:FindFirstChild("VariantTint")
	if variant == "shiny" or variant == "super" then
		g = g or new("UIGradient", { Name = "VariantTint", Rotation = 45 }, img)
		g.Color = variant == "super" and R.RAINBOW or ColorSequence.new(H("FFF1B0"), H("FFB21F"))
	elseif g then
		g:Destroy()
	end
	return img
end

function SetUI.slots(parent, size, gap)
	size, gap = size or 30, gap or 38
	local f = new("Frame", { Name = "Slots", BackgroundTransparency = 1, Size = UDim2.fromOffset(gap * 3 + size, size), ZIndex = zOf(parent) + 1 }, parent)
	local ctl = { frame = f, icons = {}, dots = {} }
	for i, slot in ipairs(SetUI.SLOTS) do
		local cell = new("Frame", { Name = slot, BackgroundTransparency = 1, Position = UDim2.fromOffset((i - 1) * gap, 0), Size = UDim2.fromOffset(size, size), ZIndex = f.ZIndex }, f)
		local img = R.icon(cell, slot)
		img.ZIndex = cell.ZIndex + 1
		new("UIScale", {}, img)
		local dot = new("Frame", { Name = "Got", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.9, 0.9), Size = UDim2.fromScale(0.38, 0.38),
			BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = cell.ZIndex + 2 }, cell)
		corner(dot)
		stroke(dot, 2)
		local tick = new("TextLabel", { Name = "Tick", Text = "✓", Size = UDim2.fromScale(1, 1), TextScaled = true, ZIndex = dot.ZIndex + 1 }, dot) -- 12-14 绿勾
		R.text(tick, nil, WHITE, 0)
		tick.RStroke.Enabled = false
		ctl.icons[slot], ctl.dots[slot] = img, dot
	end
	function ctl:set(owned)
		owned = owned or {}
		for _, slot in ipairs(SetUI.SLOTS) do
			local on = owned[slot] and true or false
			self.icons[slot].ImageTransparency = on and 0 or 0.55
			self.icons[slot].ImageColor3 = on and WHITE or DIM
			self.dots[slot].Visible = on
		end
	end
	function ctl:pop(slot)
		local sc = self.icons[slot] and self.icons[slot]:FindFirstChildOfClass("UIScale")
		if not sc then return end
		sc.Scale = 1.4
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	ctl:set({})
	return ctl
end

------------------------------------------------------------------ U-G2 Roll 台选套装
SetUI.CHIP_FIXED = true -- 12-13 U-H1：chip 认 parent 的 ChipFixed（矮屏固定像素版），逻辑看到它就不再缩放胶囊层

-- 胶囊两套尺寸：PC（440 × 76，原版）/ 矮屏固定像素版（240 × 44，U-H1 定稿）
-- 12-15 U-G5d B（制作人：槽位太挤太小，手指会盖住邻格）：PC 胶囊 440 → 520、槽位 30 / 槽距 38 → 42 / 56；矮屏 240 → 320（逻辑的 CHIP_SHORT）、
-- 槽位 17 / 槽距 21 → 28 / 42；文字区不动。点按区 = 槽距 × 胶囊内高（PC 56 × 64、矮屏 42 × 44），相邻两个刚好挨着、不重叠
local CHIP_L = { stroke = 4, edge = 4, edgeT = 1.5, disc = 56, discX = 10, discS = 3, q = 32, textX = 80,
	small = { 10, 180, 18, 14 }, name = { 30, 200, 34, 28 }, big = { 330, 40, 30 }, slot = { 42, 56, -20 }, pill = { 26, 8 }, dot = nil }
local CHIP_S = { stroke = 2.5, edge = 3, edgeT = 1, disc = 34, discX = 5, discS = 2, q = 20, textX = 46,
	small = { 4, 100, 14, 12 }, name = { 18, 100, 20, 16 }, big = { 186, 26, 18 }, slot = { 28, 42, -10 }, pill = { 23, 6 }, dot = 12 }

-- 12-14 U-G5b B 版：追套横幅（颜色只用现有配色：深底 + 白边 + 品级色光晕 / 卡；不加套装色）
SetUI.BANNER = true -- bump 时先出横幅；false = 回到 12-14 第 4 条（只跳一下）
SetUI.BANNER_HOLD = 3 -- 横幅停留秒数（点一下提前收）
local GLOW = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
local SLOT_WORD = { nose = "NOSE", tank = "TANK", engine = "ENGINE", fins = "FINS" }

function SetUI.banner(gui)
	local layer = new("Frame", { Name = "SetBannerLayer", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 45 }, gui)
	local ctl = { layer = layer, token = 0 }
	local frame, items
	local function clear()
		if frame then frame:Destroy() end
		frame, items = nil, nil
	end
	-- 一张件卡（PC）：品级卡底 + 白边 + 部位图标 + 金币价格 + NEW
	local function pieceCard(parent, it, tier, x)
		local c = new("Frame", { Name = "Piece_" .. it.slot, Position = UDim2.fromOffset(x, 16), Size = UDim2.fromOffset(104, 100), ZIndex = parent.ZIndex + 2 }, parent)
		R.card(c, tier or 3)
		local rs = c:FindFirstChild("RStroke")
		if rs then rs.Color, rs.Thickness = WHITE, 3.5 end
		local variant = (tonumber(it.shiny) or 0) >= 2 and "super" or (tonumber(it.shiny) or 0) == 1 and "shiny" or nil
		local icon = SetUI.partIcon(c, it.slot, variant)
		icon.AnchorPoint, icon.Position, icon.Size, icon.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(52, 38), UDim2.fromOffset(46, 46), c.ZIndex + 4
		local row = new("Frame", { Name = "Price", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -8, 0, 26),
			ZIndex = c.ZIndex + 4 }, c)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local coin = R.icon(row, "coin")
		coin.Size, coin.LayoutOrder, coin.ZIndex = UDim2.fromOffset(18, 18), 1, row.ZIndex + 1
		local t = label(row, Style.fmt(tonumber(it.price) or 0), 19, WHITE, { Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 })
		t.ZIndex = row.ZIndex + 1
		local nw = pill(c, "NEW", H("FF3B4E"), WHITE, 20, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 8, 0, 0) })
		nw.ZIndex = c.ZIndex + 6
		return c
	end
	function ctl:show(d, static)
		self.token += 1
		clear()
		local short = d.short == true
		local list = d.items or {}
		local n = #list
		local tc = tierColor(d.tier or 3)
		local w, h = 400, 52
		if not short then w, h = math.max(900, 580 + 116 * n), 132 end
		-- b = 透明容器（点一下收、整体缩放）；子级按 ZIndex：光晕 → 底影 → 横幅本体（内容都放本体里，Sibling / Global 层级都不会盖住）
		local b = button(layer, "SetBanner", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if short then 72 else 64),
			Size = UDim2.fromOffset(w, h), ZIndex = layer.ZIndex + 1 })
		frame = b
		local sc = new("UIScale", {}, b)
		if not short then sc.Scale = math.clamp(layer.AbsoluteSize.Y / 1080, 0.6, 1) end
		ctl.baseScale = sc.Scale
		-- 光晕（品级色）+ 底影 + 上沿高光
		local z = b.ZIndex
		new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = GLOW, ImageColor3 = tc, ImageTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, if short then 60 else 160, 1, if short then 50 else 120), ZIndex = z + 1 }, b)
		local shadow = new("Frame", { Name = "Shadow", BackgroundColor3 = R.OUT, Position = UDim2.fromOffset(0, if short then 4 else 6), Size = UDim2.fromScale(1, 1), ZIndex = z + 2 }, b)
		corner(shadow, UDim.new(0, if short then 20 else 24))
		local body = new("Frame", { Name = "Body", BackgroundColor3 = H("1A1440"), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 3 }, b)
		corner(body, UDim.new(0, if short then 20 else 24))
		stroke(body, if short then 3 else 4.5, WHITE)
		local sheen = new("Frame", { Name = "Sheen", BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 0.42, 0),
			ZIndex = body.ZIndex + 1 }, body)
		corner(sheen, UDim.new(0, if short then 16 else 20))
		local title = string.upper(d.name or "") .. (if n == 1 then " SET PIECE!" else " SET PIECES!")
		local planet = R.icon(body, "planet")
		planet.AnchorPoint = Vector2.new(0.5, 0.5)
		items = {}
		if short then
			planet.Position, planet.Size = UDim2.fromOffset(28, h / 2), UDim2.fromOffset(32, 32)
			local right = 14 + 34 * n
			local tl = label(body, title, 21, WHITE, { Position = UDim2.fromOffset(52, 3), Size = UDim2.fromOffset(w - 52 - right, 26), TextScaled = true })
			new("UITextSizeConstraint", { MaxTextSize = 21 }, tl)
			local words = {}
			for _, it in ipairs(list) do table.insert(words, SLOT_WORD[it.slot] or string.upper(it.slot)) end
			local sub = label(body, table.concat(words, " + ") .. (if n == 1 then " IS ON A PAD" else " ON THE PADS"), 13, R.GOLD,
				{ Position = UDim2.fromOffset(52, 28), Size = UDim2.fromOffset(w - 52 - right, 18), TextScaled = true })
			new("UITextSizeConstraint", { MaxTextSize = 13 }, sub)
			sub.RStroke.Thickness = 2
			for i, it in ipairs(list) do
				local disc = new("Frame", { Name = "Piece_" .. it.slot, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w - right + 17 + (i - 1) * 34, h / 2),
					Size = UDim2.fromOffset(30, 30), BackgroundColor3 = tc, ZIndex = body.ZIndex + 2 }, body)
				corner(disc)
				stroke(disc, 2.5, WHITE)
				local ic = R.icon(disc, it.slot)
				ic.AnchorPoint, ic.Position, ic.Size, ic.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.66, 0.66), disc.ZIndex + 2
				items[it.slot] = disc
			end
		else
			planet.Position, planet.Size = UDim2.fromOffset(62, 56), UDim2.fromOffset(68, 68)
			label(body, title, 42, WHITE, { Position = UDim2.fromOffset(118, 20), Size = UDim2.fromOffset(w - 140 - 116 * n, 50) })
			local sub = label(body, if n == 1 then "1 piece you don't have is on the pads" else (n .. " pieces you don't have are on the pads"), 20, R.GOLD,
				{ Position = UDim2.fromOffset(120, 78), Size = UDim2.fromOffset(w - 140 - 116 * n, 26) })
			sub.RStroke.Thickness = 3
			for i, it in ipairs(list) do items[it.slot] = pieceCard(body, it, d.tier, w - 20 - 116 * (n - i + 1) + 12) end
		end
		b.Activated:Connect(function() fire(ctl, "onTap") end)
		if static then return end
		local token = self.token
		local y = b.Position.Y.Offset
		b.Position = UDim2.new(0.5, 0, 0, -h - 40)
		TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, y) }):Play()
		return token
	end
	-- 缩起：横幅缩小淡出，每件一个光点飞到 ctl.target(slot)（屏幕坐标 Vector2；nil = 不飞），0.4 s 后调 onArrive
	function ctl:collapse(onArrive)
		if not frame then if onArrive then onArrive() end return end
		local b = frame
		frame = nil
		local token = self.token
		local sc = b:FindFirstChildOfClass("UIScale")
		local root = layer.AbsolutePosition
		local flying = 0
		for slot, src in pairs(items or {}) do
			local to = self.target and self.target(slot)
			if to then
				local p = src.AbsolutePosition + src.AbsoluteSize / 2 - root
				local dot = new("Frame", { Name = "FlyDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(26, 26),
					BackgroundColor3 = WHITE, ZIndex = layer.ZIndex + 5 }, layer)
				corner(dot)
				new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = GLOW, ImageColor3 = tierColor(self.tier or 3), AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(3.2, 3.2), ZIndex = dot.ZIndex - 1 }, dot)
				flying += 1
				local q = to - root
				TweenService:Create(dot, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(q.X, q.Y), Size = UDim2.fromOffset(12, 12) }):Play()
				task.delay(0.42, function() dot:Destroy() end)
			end
		end
		if sc then TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.05 }):Play() end
		task.delay(0.26, function() b:Destroy() end)
		task.delay(if flying > 0 then 0.4 else 0.26, function()
			if token == self.token and onArrive then onArrive() end
		end)
		items = nil
	end
	function ctl:hide()
		self.token += 1
		clear()
	end
	return ctl
end

function SetUI.chip(parent)
	local b = button(parent, "SetChip", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -74), Size = UDim2.fromOffset(520, 76),
		BackgroundTransparency = 0.05, BackgroundColor3 = R.PANEL })
	corner(b)
	stroke(b, 4)
	local edge = new("Frame", { Name = "Edge", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = b.ZIndex }, b)
	corner(edge)
	gradient(stroke(edge, 1.5, WHITE), ColorSequence.new(WHITE), 90).Transparency = NumberSequence.new(0.3, 0.9)
	local z = b.ZIndex
	local disc = new("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = WHITE,
		BorderSizePixel = 0, ZIndex = z + 1 }, b)
	corner(disc)
	stroke(disc, 3)
	local discG = gradient(disc, ColorSequence.new(R.GOLD), 90)
	local discIcon = R.icon(disc, "rocket")
	discIcon.AnchorPoint, discIcon.Position, discIcon.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.72, 0.72)
	local q = label(disc, "?", 32, WHITE, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	local small = label(b, "CHASING", 14, MUTED, { Position = UDim2.fromOffset(80, 10), Size = UDim2.fromOffset(180, 18) })
	small.RStroke.Enabled = false
	local name = label(b, "", 28, WHITE, { Position = UDim2.fromOffset(80, 30), Size = UDim2.fromOffset(200, 34) })
	local big = label(b, "CHOOSE A SET", 30, R.GOLD, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 80, 0.5, 0), Size = UDim2.fromOffset(330, 40) })
	local slots = SetUI.slots(b, 42, 56)
	slots.frame.AnchorPoint = Vector2.new(1, 0.5)
	slots.frame.Position = UDim2.new(1, -22, 0.5, 0)
	local done = pill(b, "4/4 ✓", GREEN, H("0B3A1E"), 26, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 8, 0, 0) })
	local fresh = pill(b, "NEW", H("FF3B5C"), WHITE, 26, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 8, 0, 0) })
	local ctl = { frame = b, slots = slots, name = name }
	-- 按 parent 的 ChipFixed 选尺寸（Position 不动，归逻辑）
	local L = CHIP_L
	local fitToken = 0
	local function fitName() -- 矮屏版星名太长就从 16 缩到 12（量字宽，不靠 TextFits：没渲染时它是 false）
		fitToken += 1
		local token = fitToken
		name.TextSize = L.name[4]
		if L ~= CHIP_S or name.Text == "" then return end
		task.spawn(function()
			local p = Instance.new("GetTextBoundsParams")
			p.Text, p.Font, p.Width = name.Text, name.FontFace, 10000
			local size = L.name[4]
			while size > 12 do
				p.Size = size
				local ok, v = pcall(TextService.GetTextBoundsAsync, TextService, p)
				if not ok or v.X <= L.name[2] then break end
				size -= 1
			end
			if token == fitToken then name.TextSize = size end
		end)
	end
	local paintSlots -- 12-14：fit 换尺寸后要重刷槽位角标（定义在下面）
	local function fit()
		local v = SetUI.CHIP_FIXED == true and parent:GetAttribute("ChipFixed") or nil
		L = (typeof(v) == "Vector2") and CHIP_S or CHIP_L
		b.Size = (L == CHIP_S) and UDim2.fromOffset(v.X, v.Y) or UDim2.fromOffset(520, 76)
		b:FindFirstChildOfClass("UIStroke").Thickness = L.stroke
		edge.Position, edge.Size = UDim2.fromOffset(L.edge, L.edge), UDim2.new(1, -2 * L.edge, 1, -2 * L.edge)
		edge:FindFirstChildOfClass("UIStroke").Thickness = L.edgeT
		disc.Position, disc.Size = UDim2.new(0, L.discX, 0.5, 0), UDim2.fromOffset(L.disc, L.disc)
		disc:FindFirstChildOfClass("UIStroke").Thickness = L.discS
		q.TextSize = L.q
		q.RStroke.Thickness = math.clamp(L.q * 0.14, 2, 4.5)
		small.Position, small.Size, small.TextSize = UDim2.fromOffset(L.textX, L.small[1]), UDim2.fromOffset(L.small[2], L.small[3]), L.small[4]
		name.Position, name.Size = UDim2.fromOffset(L.textX, L.name[1]), UDim2.fromOffset(L.name[2], L.name[3])
		name.RStroke.Thickness = math.clamp(L.name[4] * 0.14, 2, 4.5)
		fitName()
		big.Position, big.Size, big.TextSize = UDim2.new(0, L.textX, 0.5, 0), UDim2.fromOffset(L.big[1], L.big[2]), L.big[3]
		big.RStroke.Thickness = math.clamp(L.big[3] * 0.14, 2, 4.5)
		local sz, gap = L.slot[1], L.slot[2]
		slots.frame.Size = UDim2.fromOffset(gap * 3 + sz, sz)
		slots.frame.Position = UDim2.new(1, L.slot[3], 0.5, 0)
		for i, slot in ipairs(SetUI.SLOTS) do
			local cell = slots.frame:FindFirstChild(slot)
			if cell then cell.Position, cell.Size = UDim2.fromOffset((i - 1) * gap, 0), UDim2.fromOffset(sz, sz) end
			local got = slots.dots[slot] -- 12-15 U-G5d：胶囊上的绿勾缩小、挪到格子右下外沿，不再压住图标（燃料舱的横杠）
			if got then got.Size, got.Position = UDim2.fromScale(0.32, 0.32), UDim2.fromScale(1, 0.95) end
		end
		for _, p in ipairs({ done, fresh }) do
			local h = L.pill[1]
			p.Size, p.Position = UDim2.fromOffset(0, h), UDim2.new(1, L.pill[2], 0, 0)
			p.T.Size, p.T.TextSize = UDim2.fromOffset(0, h), math.floor(h * 0.62)
		end
		local dot = b:FindFirstChild("RedDot")
		if dot and L.dot and not dot.N.Text:match("%S") then dot.Size = UDim2.fromOffset(L.dot, L.dot) end
		if paintSlots then paintSlots() end -- 12-14：换尺寸后虚线圈跟着切
	end
	-- 12-14 5.2 第 7 条：槽位「台上有」= 亮 + 白虚线外圈脉动（U-G5 C）。12-14 制作人：胶囊上不显示金额，价格角标 / 「$」都去掉
	local slotData, deco = nil, {}
	local hover, ask, busyOn = nil, nil, {} -- 12-14 胶囊直接买：悬停的槽位 / 正在确认的槽位 / 请求在路上的槽位
	local held = {} -- 12-14 U-G5b：横幅期间先不出虚线圈的槽位（光点飞到才出）
	local meta = {} -- 最近一次 set 的 name / tier（横幅用）
	local DASHES = 12
	local function decoOf(slot)
		if deco[slot] then return deco[slot] end
		local cell = slots.frame:FindFirstChild(slot)
		local ring = new("Frame", { Name = "PadRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.15, 1.15), -- 12-14：1.45 时相邻两个圈叠在一起，缩到 1.2；12-15 U-G5d B 槽位放大后 1.15（PC Ø48、圈间隙 8；矮屏 Ø32、间隙 10）
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, ZIndex = cell.ZIndex, Visible = false }, cell)
		corner(ring)
		local sc = new("UIScale", {}, ring)
		-- 白虚线外圈：12 段短线沿圆周摆（引擎的 UIStroke 没有虚线）
		local dashes = {}
		for k = 1, DASHES do
			local a = (k - 1) / DASHES * 2 * math.pi
			dashes[k] = new("Frame", { Name = "Dash", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.5 * math.cos(a), 0.5 + 0.5 * math.sin(a)),
				Rotation = math.deg(a) + 90, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = ring.ZIndex + 1 }, ring)
		end
		-- 12-14 胶囊直接买：亮着的槽位上盖一个透明按钮（只在 pad 时显示；其他地方照旧走整颗胶囊的 onClick）
		local hit = button(cell, "Hit", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 46),
			ZIndex = cell.ZIndex + 8, Visible = false })
		local isc = slots.icons[slot]:FindFirstChildOfClass("UIScale")
		local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
		hit.MouseEnter:Connect(function() hover = slot paintSlots() end)
		hit.MouseLeave:Connect(function() if hover == slot then hover = nil paintSlots() end end)
		hit.InputBegan:Connect(function(i)
			if isPress(i) and isc and not busyOn[slot] then TweenService:Create(isc, TweenInfo.new(0.08), { Scale = 0.85 }):Play() end
		end)
		hit.InputEnded:Connect(function(i)
			if isPress(i) and isc then TweenService:Create(isc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end
		end)
		hit.Activated:Connect(function() if not busyOn[slot] then fire(ctl, "onSlot", slot) end end)
		deco[slot] = { ring = ring, scale = sc, dashes = dashes, hit = hit }
		return deco[slot]
	end
	paintSlots = function()
		local short = L == CHIP_S
		-- 虚线段长 ≈ 周长的 55%（其余是空隙），粗 2.5 / 矮屏 1.5
		local dashLen = math.max(2, math.floor(math.pi * L.slot[1] * 1.15 / DASHES * 0.55 + 0.5))
		local dashSize = UDim2.fromOffset(dashLen, if short then 1.5 else 2.5)
		for _, slot in ipairs(SetUI.SLOTS) do
			local sd = slotData and slotData[slot]
			local pad = type(sd) == "table" and sd.state == "pad"
			if pad then
				slots.icons[slot].ImageTransparency = if busyOn[slot] then 0.55 else 0
				slots.icons[slot].ImageColor3 = WHITE
			end
			local o = (pad or deco[slot]) and decoOf(slot)
			if o then
				o.ring.Visible = pad and not held[slot]
				o.ring.BackgroundTransparency = if pad and (hover == slot or ask == slot) and not busyOn[slot] then 0.5 else 0.82 -- 悬停 / 确认中：圈里更亮
				o.hit.Visible = pad and not held[slot]
				o.hit.Size = if short then UDim2.fromOffset(L.slot[2], 44) else UDim2.fromOffset(L.slot[2], 64) -- 12-15 U-G5d：槽距 × 胶囊内高
				for _, d in ipairs(o.dashes) do d.Size = dashSize end
				if pad and not o.pulse then
					o.scale.Scale = 1
					o.pulse = TweenService:Create(o.scale, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.15 })
					o.pulse:Play()
				elseif not pad and o.pulse then
					o.pulse:Cancel()
					o.pulse = nil
				end
			end
		end
	end
	-- 12-14 胶囊直接买：二次确认气泡「BUY [金币] 1,500」（绿底白边 + 往下指的尖）。放在胶囊上沿外面，不挡任何槽位；
	-- 靠右的槽位气泡往左收、尖仍对准槽位。逻辑调 confirmShow / confirmOk / confirmCancel，点气泡 → onConfirm(slot)
	local bub = button(b, "BuyBubble", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = b.ZIndex + 20, Visible = false })
	local bsc = new("UIScale", {}, bub)
	local bptr = new("Frame", { Name = "Ptr", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), Rotation = 45, BackgroundColor3 = GREEN,
		BorderSizePixel = 0, ZIndex = bub.ZIndex + 1 }, bub)
	local bptrS = stroke(bptr, 3, WHITE)
	local body = new("Frame", { Name = "Body", BackgroundColor3 = GREEN, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = bub.ZIndex + 2 }, bub)
	corner(body)
	local bodyS = stroke(body, 3, WHITE)
	local bpad = new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, body)
	local blay = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	local bbuy = new("TextLabel", { Name = "Buy", Text = "BUY", Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, ZIndex = body.ZIndex + 2 }, body)
	R.text(bbuy, 19, WHITE, 3)
	local bcoin = R.icon(body, "coin")
	bcoin.Size, bcoin.LayoutOrder, bcoin.ZIndex = UDim2.fromOffset(20, 20), 2, body.ZIndex + 2
	local bprice = new("TextLabel", { Name = "Price", Text = "", Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3, ZIndex = body.ZIndex + 2 }, body)
	R.text(bprice, 19, WHITE, 3)
	ctl.bubble = bub
	local bubToken = 0
	local function placeBubble()
		if not ask or math.abs(bsc.Scale - 1) > 1e-3 then return end -- 弹出动画期间不量尺寸，播完再摆
		local s = b.AbsoluteSize.X / math.max(b.Size.X.Offset, 1) -- 胶囊层被逻辑整体缩放时的比例
		local cell = slots.frame:FindFirstChild(ask)
		if s <= 0 or not cell then return end
		local w = body.AbsoluteSize.X / s
		local sx = (cell.AbsolutePosition.X + cell.AbsoluteSize.X / 2 - b.AbsolutePosition.X) / s
		local left = math.clamp(sx - w / 2, 0, math.max(b.Size.X.Offset + 6 - w, 0))
		bub.Position = UDim2.fromOffset(left, if L == CHIP_S then -6 else -9)
		bptr.Position = UDim2.new(0, sx - left, 1, 0)
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeBubble)
	b:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeBubble)
	bub.Activated:Connect(function() if ask then fire(ctl, "onConfirm", ask) end end)
	function ctl:confirmShow(slot, price)
		bubToken += 1
		ask = slot
		local short = L == CHIP_S
		local h = if short then 24 else 38
		bub.Size, body.Size = UDim2.fromOffset(0, h), UDim2.fromOffset(0, h)
		bodyS.Thickness, bptrS.Thickness = if short then 2 else 3, if short then 2 else 3
		bptr.Size = if short then UDim2.fromOffset(8, 8) else UDim2.fromOffset(12, 12)
		bpad.PaddingLeft, bpad.PaddingRight = UDim.new(0, if short then 8 else 12), UDim.new(0, if short then 8 else 12)
		blay.Padding = UDim.new(0, if short then 3 else 5)
		for _, t in ipairs({ bbuy, bprice }) do
			t.TextSize = if short then 13 else 19
			t.Size = UDim2.fromOffset(0, if short then 18 else 26)
			t.RStroke.Thickness = if short then 2 else 3
		end
		bcoin.Size = if short then UDim2.fromOffset(14, 14) else UDim2.fromOffset(20, 20)
		bprice.Text = Style.fmt(tonumber(price) or 0)
		bsc.Scale = 1
		bub.Visible = true
		placeBubble()
		bsc.Scale = 0.6
		local tw = TweenService:Create(bsc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		tw.Completed:Connect(placeBubble)
		tw:Play()
		paintSlots()
	end
	local function hideBubble(ok)
		bubToken += 1
		local token = bubToken
		ask = nil
		paintSlots()
		if not ok or not bub.Visible then bub.Visible = false return end
		local tw = TweenService:Create(bsc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.4 }) -- 确认：缩一下再收
		tw.Completed:Connect(function() if token == bubToken then bub.Visible = false end end)
		tw:Play()
	end
	function ctl:confirmCancel(slot) if ask == nil or slot == nil or slot == ask then hideBubble(false) end end
	function ctl:confirmOk(slot) hideBubble(true) end
	function ctl:busy(slot, on)
		busyOn[slot] = if on then true else nil
		paintSlots()
	end
	-- 买成功：图标沿弧线飞向 BAG（逻辑可给 ctl.bagTarget；默认找同一 ScreenGui 里的 TilePARTS / TileBAG），落点一圈白光；槽位弹一下
	function ctl:bought(slot)
		local icon = slots.icons[slot]
		local gui = b:FindFirstAncestorWhichIsA("ScreenGui")
		if not icon or not gui then return end
		local target = self.bagTarget
		if typeof(target) ~= "Instance" then target = gui:FindFirstChild("TilePARTS", true) or gui:FindFirstChild("TileBAG", true) end
		local ok = target and target:IsA("GuiObject") -- 12-15：逻辑在请求期间会把磁贴藏一下，所以不看 Visible，落点每帧实时取磁贴位置
		local from = icon.AbsolutePosition + icon.AbsoluteSize / 2
		local to = if ok then target.AbsolutePosition + target.AbsoluteSize / 2 else from + Vector2.new(-160, -220)
		local sz = math.max(icon.AbsoluteSize.X, 16)
		local fly = new("ImageLabel", { Name = "BoughtFly", BackgroundTransparency = 1, Image = icon.Image, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from.X, from.Y), Size = UDim2.fromOffset(sz, sz), ZIndex = 80 }, gui)
		new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = GLOW, ImageColor3 = WHITE, ImageTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.6, 2.6), ZIndex = 79 }, fly)
		local mid = (from + to) / 2 + Vector2.new(0, -math.max(80, (from - to).Magnitude * 0.25))
		local v = new("NumberValue", { Value = 0 }, fly)
		v.Changed:Connect(function(t)
			if ok and target.Parent then to = target.AbsolutePosition + target.AbsoluteSize / 2 end
			local a = from * ((1 - t) ^ 2) + mid * (2 * (1 - t) * t) + to * (t * t)
			local k = if t < 0.3 then 1 + t / 0.3 * 0.5 else 1.5 - (t - 0.3) / 0.7 * 0.9
			fly.Position, fly.Size = UDim2.fromOffset(a.X, a.Y), UDim2.fromOffset(sz * k, sz * k)
		end)
		local tw = TweenService:Create(v, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Value = 1 })
		tw.Completed:Connect(function()
			fly:Destroy()
			if not ok or not target.Visible then return end
			local d = math.max(target.AbsoluteSize.X, target.AbsoluteSize.Y) * 0.9
			local burst = new("Frame", { Name = "BagBurst", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, ZIndex = 79 }, gui)
			corner(burst)
			TweenService:Create(burst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(d * 1.6, d * 1.6), BackgroundTransparency = 1 }):Play()
			task.delay(0.4, function() burst:Destroy() end)
		end)
		tw:Play()
		task.delay(0.05, function() slots:pop(slot) end)
	end
	-- 买不成：槽位图标红一下 + 左右抖 0.25 s（原因文字逻辑走提示条）
	function ctl:failed(slot)
		local icon = slots.icons[slot]
		if not icon then return end
		local c0 = icon.ImageColor3
		icon.ImageColor3 = H("FF6B6B")
		task.spawn(function()
			for _, x in ipairs({ 5, -5, 4, -3, 2, 0 }) do
				icon.Position = UDim2.fromOffset(x, 0)
				task.wait(0.04)
			end
			icon.ImageColor3 = c0
			paintSlots()
		end)
	end
	function ctl:set(d)
		local st = d.state or "none"
		local none = st == "none"
		discIcon.Visible, q.Visible = not none, none
		discG.Color = none and ColorSequence.new(H("3A4380"), H("1D2350")) or ColorSequence.new(R.GOLD, H("FF8A1F"))
		small.Visible, name.Visible, slots.frame.Visible, big.Visible = not none, not none, not none, none
		name.Text = d.name or ""
		fitName()
		local owned = d.owned
		if type(d.slots) == "table" then -- 12-14 第 7 条：slots 优先（owned = 已拥有）
			owned = {}
			for _, slot in ipairs(SetUI.SLOTS) do owned[slot] = type(d.slots[slot]) == "table" and d.slots[slot].state == "owned" end
		end
		slots:set(owned)
		slotData = if none then nil else d.slots
		meta.name, meta.tier = d.name, d.tier
		paintSlots()
		R.reddot(b, if none then nil else false)
		local dot = b:FindFirstChild("RedDot")
		if dot and L.dot and none then dot.Size = UDim2.fromOffset(L.dot, L.dot) end
		done.Visible, fresh.Visible = st == "done", st == "new"
	end
	function ctl:pop(slot) slots:pop(slot) end
	-- 12-14 5.2 第 4 条：出了正在追的那套 → 整体上跳 10 px、0.25 s 回落 + 对应槽位弹一下（Position 归逻辑：只在跳的这 0.25 s 里借用，
	-- 期间逻辑改了 Position 就以逻辑为准、不再拉回）
	local jumping = 0
	local function jump(list)
		for _, slot in ipairs(type(list) == "table" and list or {}) do slots:pop(slot) end
		jumping += 1
		local token, base = jumping, b.Position
		local up = base + UDim2.fromOffset(0, -10)
		b.Position = up
		local tw = TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = base })
		local moved
		moved = b:GetPropertyChangedSignal("Position"):Connect(function()
			if token ~= jumping then moved:Disconnect() return end
			local p = b.Position
			if p ~= up and p ~= base and (p.Y.Offset > base.Y.Offset or p.Y.Offset < up.Y.Offset or p.X ~= base.X or p.Y.Scale ~= base.Y.Scale) then
				tw:Cancel() -- 逻辑接管了位置
				moved:Disconnect()
			end
		end)
		tw.Completed:Connect(function() if moved.Connected then moved:Disconnect() end end)
		tw:Play()
	end
	-- 12-14 U-G5b B 版：横幅 → 3 s（点一下提前收）→ 光点飞进槽位 → 跳 10 px + 槽位弹一下；SetUI.BANNER = false 时直接跳
	local banner, bannerToken = nil, 0
	function ctl:bump(list)
		list = type(list) == "table" and list or {}
		local items = {}
		for _, slot in ipairs(list) do
			local sd = slotData and slotData[slot]
			if type(sd) == "table" and sd.state == "pad" then table.insert(items, { slot = slot, price = sd.price, shiny = sd.shiny }) end
		end
		local gui = parent:FindFirstAncestorWhichIsA("ScreenGui")
		if not SetUI.BANNER or #items == 0 or not gui then jump(list) return end
		if not banner or banner.layer.Parent ~= gui then
			if banner then banner.layer:Destroy() end
			banner = SetUI.banner(gui)
		end
		bannerToken += 1
		local token = bannerToken
		table.clear(held)
		for _, it in ipairs(items) do held[it.slot] = true end
		paintSlots()
		banner.tier = meta.tier
		banner.target = function(slot)
			local cell = slots.frame:FindFirstChild(slot)
			if not cell or not b.Visible or not b:IsDescendantOf(gui) then return nil end
			return cell.AbsolutePosition + cell.AbsoluteSize / 2
		end
		banner:show({ name = meta.name, tier = meta.tier, short = L == CHIP_S, items = items })
		local done = false
		local function finish()
			if done or token ~= bannerToken then return end
			done = true
			banner:collapse(function()
				if token ~= bannerToken then return end
				table.clear(held)
				paintSlots()
				jump(list)
			end)
		end
		banner.onTap = finish
		task.delay(SetUI.BANNER_HOLD, finish)
	end
	press(b)
	b.Activated:Connect(function() fire(ctl, "onClick") end)
	ctl:set({ state = "none" })
	fit()
	parent:GetAttributeChangedSignal("ChipFixed"):Connect(fit)
	return ctl
end

local CARD_W, CARD_H, ART_H = 240, 424, 300

-- 选中框：卡外一圈绿
local function pickRing(parent)
	local f = new("Frame", { Name = "Pick", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -6),
		Size = UDim2.new(1, 12, 0, ART_H + 12), ZIndex = zOf(parent) + 1, Visible = false }, parent)
	corner(f, UDim.new(0, 20))
	stroke(f, 4, GREEN)
	return f
end

function SetUI.setCard(parent)
	local b = button(parent, "SetCard", { Size = UDim2.fromOffset(CARD_W, CARD_H) })
	local z = b.ZIndex
	local ring = pickRing(b)
	local art = new("Frame", { Name = "Art", Size = UDim2.fromOffset(CARD_W, ART_H), ZIndex = z + 1 }, b)
	local view = new("Frame", { Name = "View", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 1, -44), ZIndex = z + 3 }, art)
	local chasing = pill(art, "CHASING", GREEN, H("0B3A1E"), 26, { Position = UDim2.fromOffset(10, 10) })
	chasing.ZIndex = z + 6
	local count = pill(art, "0/4", R.OUT, WHITE, 26, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10) })
	count.ZIndex = z + 6
	local lock = R.icon(art, "lock")
	lock.AnchorPoint, lock.Position, lock.Size, lock.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(52, 52), z + 5
	local name = label(b, "", 26, WHITE, { Position = UDim2.fromOffset(0, ART_H + 12), Size = UDim2.new(1, 0, 0, 32), TextXAlignment = Enum.TextXAlignment.Center })
	local tierRow = new("Frame", { Name = "TierRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, ART_H + 48), Size = UDim2.new(1, 0, 0, 22), ZIndex = z + 1 }, b)
	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center }, tierRow)
	local tierPill = pill(tierRow, "", R.GOLD, R.OUT, 22)
	local lockText = label(b, "", 18, MUTED, { Position = UDim2.fromOffset(0, ART_H + 48), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center })
	local slots = SetUI.slots(b, 30, 46)
	slots.frame.AnchorPoint = Vector2.new(0.5, 0)
	slots.frame.Position = UDim2.new(0.5, 0, 0, ART_H + 84)
	local ctl = { frame = b, view = view, slots = slots }
	function ctl:set(d)
		local locked = d.locked == true
		R.card(art, d.tier or 3, if locked then "lock" else "own")
		ring.Visible = d.chasing == true and not locked
		chasing.Visible = d.chasing == true and not locked
		local n = 0
		for _, slot in ipairs(SetUI.SLOTS) do if d.owned and d.owned[slot] then n += 1 end end
		count.T.Text = n .. "/4"
		count.Visible = not locked
		lock.Visible, view.Visible = locked, not locked
		name.Text = if locked then "???" else (d.name or "")
		name.TextColor3 = if locked then MUTED else WHITE
		tierRow.Visible, slots.frame.Visible, lockText.Visible = not locked, not locked, locked
		lockText.Text = d.lockText or ""
		tierPill.BackgroundColor3 = tierColor(d.tier or 3)
		tierPill.T.Text = R.TIER_NAME[d.tier or 3] or ""
		slots:set(d.owned)
	end
	press(b)
	b.Activated:Connect(function() fire(ctl, "onClick") end)
	return ctl
end

function SetUI.noneCard(parent)
	local b = button(parent, "NoneCard", { Size = UDim2.fromOffset(CARD_W, CARD_H) })
	local z = b.ZIndex
	local ring = pickRing(b)
	local art = new("Frame", { Name = "Art", Size = UDim2.fromOffset(CARD_W, ART_H), BackgroundColor3 = H("141836"), BorderSizePixel = 0, ZIndex = z + 1 }, b)
	corner(art, UDim.new(0, 14))
	stroke(art, 3, DIM, 0.3)
	local o = new("Frame", { Name = "No", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1,
		ZIndex = z + 2 }, art)
	corner(o)
	stroke(o, 7, DIM)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 7), Rotation = -45, BackgroundColor3 = DIM,
		BorderSizePixel = 0, ZIndex = z + 2 }, o)
	corner(bar)
	local hint = label(art, "No set parts\nwill drop", 17, MUTED, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.66, 0), Size = UDim2.new(1, -20, 0, 48),
		TextXAlignment = Enum.TextXAlignment.Center })
	hint.RStroke.Enabled = false
	local nb = new("TextButton", { Name = "NoneButton", Text = "NONE", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, ART_H + 20), Size = UDim2.fromOffset(180, 54),
		ZIndex = z + 2 }, b)
	local nbc = R.button(nb, "slate", { maxText = 28 })
	local ctl = { frame = b, button = nbc }
	function ctl:set(d)
		ring.Visible = d.chasing == true
	end
	press(b)
	b.Activated:Connect(function() fire(ctl, "onClick") end)
	nb.Activated:Connect(function() fire(ctl, "onClick") end)
	return ctl
end

function SetUI.setPopup(parent)
	local z = zOf(parent)
	local shade = new("Frame", { Name = "SetPopup", BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), ZIndex = z + 20, Active = true }, parent)
	local p = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1060, 660), ZIndex = z + 21 }, shade)
	local sc = new("UIScale", {}, p)
	local P = R.panel(p, "CHOOSE A SET", { close = true })
	local sub = label(p, "Rolls drop parts from this set only", 18, MUTED, { Position = UDim2.fromOffset(270, 22), Size = UDim2.fromOffset(500, 24) })
	sub.RStroke.Enabled = false
	local list = new("ScrollingFrame", { Name = "Cards", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(24, 80), Size = UDim2.new(1, -48, 0, 452),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 6,
		ScrollBarImageColor3 = DIM, ZIndex = p.ZIndex + 1 }, p)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, list)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local foot = new("Frame", { Name = "Footer", Position = UDim2.fromOffset(24, 560), Size = UDim2.new(1, -48, 0, 70), BackgroundColor3 = R.ROW, BorderSizePixel = 0,
		ZIndex = p.ZIndex + 1 }, p)
	corner(foot, UDim.new(0, 14))
	stroke(foot, 2.5)
	local coin = R.icon(foot, "coin")
	coin.AnchorPoint, coin.Position, coin.Size = Vector2.new(0, 0.5), UDim2.new(0, 18, 0.5, 0), UDim2.fromOffset(30, 30)
	local footText = label(foot, "2 PARTS: +5% COINS  ·  4 PARTS: SET BONUS + SET TRAIL", 20, R.GOLD, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 60, 0.5, 0),
		Size = UDim2.new(1, -80, 0, 28) })
	local ctl = { frame = shade, panel = p, cards = {}, footer = footText }
	function ctl:set(items, chase)
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		self.cards = {}
		for i, it in ipairs(items) do
			local c = SetUI.setCard(list)
			c.frame.LayoutOrder = i
			c:set({ name = it.name, tier = it.tier, owned = it.owned, locked = it.locked, lockText = it.lockText, chasing = chase ~= nil and it.key == chase })
			if not it.locked then c.onClick = function() fire(self, "onPick", it.key) end end
			self.cards[it.key] = c
		end
		local n = SetUI.noneCard(list)
		n.frame.LayoutOrder = #items + 1
		n:set({ chasing = chase == nil })
		n.onClick = function() fire(self, "onPick", nil) end
		self.none = n
	end
	function ctl:show(on)
		shade.Visible = on ~= false
		if on ~= false then
			sc.Scale = 0.85
			TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	P.close.Activated:Connect(function() fire(ctl, "onClose") end)
	return ctl
end

------------------------------------------------------------------ U-G3 新火箭图鉴
function SetUI.codexCard(parent, w, h)
	w, h = w or 89, h or 128
	local b = button(parent, "CodexCard", { Size = UDim2.fromOffset(w, h) })
	local z = b.ZIndex
	local view = new("Frame", { Name = "View", BackgroundTransparency = 1, Position = UDim2.fromOffset(5, 8), Size = UDim2.new(1, -10, 0.66, 0), ZIndex = z + 3 }, b)
	local fs = math.max(11, math.floor(w * 0.155))
	local name = label(b, "", fs, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -6, 0, fs + 4),
		TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = fs }, name)
	local sub = label(b, "", fs - 1, MUTED, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -fs - 9), Size = UDim2.new(1, -6, 0, fs + 3),
		TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = fs - 1 }, sub)
	sub.RStroke.Enabled = false
	local lock = R.icon(b, "lock")
	lock.AnchorPoint, lock.Position, lock.Size, lock.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.3, 0.3), z + 5
	local ctl = { frame = b, view = view }
	function ctl:set(d)
		local st = d.state or "own"
		R.card(b, d.tier or 1, st, d.variant)
		view.Visible = st ~= "lock"
		lock.Visible = st == "lock"
		name.Text = d.name or ""
		name.TextColor3 = if st == "own" then WHITE else MUTED
		name.RStroke.Enabled = st == "own"
		sub.Text = d.sub or ""
		sub.Visible = st ~= "own" and (d.sub or "") ~= ""
		sub.TextWrapped = st == "lock"
		sub.Size = UDim2.new(1, -6, 0, if st == "lock" then fs * 2 + 6 else fs + 3)
		sub.Position = UDim2.new(0.5, 0, 1, if st == "lock" then -6 else -fs - 9)
	end
	press(b)
	b.Activated:Connect(function() fire(ctl, "onClick") end)
	return ctl
end

function SetUI.rowTag(parent, variant)
	local f = new("Frame", { Name = "RowTag", BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 24), ZIndex = zOf(parent) + 1 }, parent)
	local v = variant and R.VARIANT[variant]
	if not v then
		local l = label(f, "NORMAL", 14, MUTED, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
		l.RStroke.Enabled = false
		return f
	end
	local p = new("Frame", { Name = "Pill", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(62, 22), ZIndex = f.ZIndex + 1 }, f)
	corner(p)
	stroke(p, 2.5)
	gradient(p, v[2])
	local t = label(p, v[4], 13, v[3], { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	t.RStroke.Enabled = false
	return f
end

function SetUI.colHead(parent, name, tier)
	local f = new("Frame", { Name = "ColHead", BackgroundTransparency = 1, Size = UDim2.fromOffset(89, 34), ZIndex = zOf(parent) + 1 }, parent)
	local l = label(f, name, 15, WHITE, { Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = 15 }, l)
	local bar = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, -16, 0, 5), BackgroundColor3 = tierColor(tier),
		BorderSizePixel = 0, ZIndex = f.ZIndex + 1 }, f)
	corner(bar)
	return f
end

function SetUI.limitedStrip(parent)
	local TEAL = R.TIER.limited[1]
	local f = new("Frame", { Name = "LimitedStrip", Size = UDim2.new(1, 0, 0, 148), BackgroundColor3 = H("0E2A2A"), BackgroundTransparency = 0.45, BorderSizePixel = 0,
		ZIndex = zOf(parent) + 1 }, parent)
	corner(f, UDim.new(0, 16))
	stroke(f, 2, TEAL, 0.45)
	pill(f, "LIMITED", TEAL, H("0B3A2A"), 26, { Position = UDim2.fromOffset(14, 12) })
	local nm = label(f, "STAR KUN", 18, WHITE, { Position = UDim2.fromOffset(16, 50), Size = UDim2.fromOffset(200, 24) })
	local tags = label(f, "", 14, H("8CF5D0"), { Position = UDim2.fromOffset(16, 78), Size = UDim2.fromOffset(200, 44), TextYAlignment = Enum.TextYAlignment.Top })
	tags.RStroke.Enabled = false
	local cards = new("Frame", { Name = "Cards", BackgroundTransparency = 1, Position = UDim2.fromOffset(220, 10), Size = UDim2.fromOffset(300, 128), ZIndex = f.ZIndex + 1 }, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, cards)
	local title = label(f, "", 18, TEAL, { Position = UDim2.new(0, 560, 0, 40), Size = UDim2.new(1, -580, 0, 24) })
	local lines = label(f, "", 15, H("C9F7E6"), { Position = UDim2.new(0, 560, 0, 70), Size = UDim2.new(1, -580, 0, 50), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	lines.RStroke.Enabled = false
	local ctl = { frame = f, cards = cards }
	function ctl:set(d)
		nm.Text = d.name or ""
		tags.Text = table.concat(d.tags or {}, "\n")
		title.Text = d.title or ""
		lines.Text = table.concat(d.lines or {}, " ")
	end
	return ctl
end

function SetUI.detail(parent)
	local f = new("Frame", { Name = "CodexDetail", Size = UDim2.fromOffset(360, 470), ZIndex = (zOf(parent)) + 10 }, parent)
	local P = R.panel(f, nil, { close = true })
	local card = new("Frame", { Name = "Card", Position = UDim2.fromOffset(70, 30), Size = UDim2.fromOffset(220, 300), ZIndex = f.ZIndex + 1 }, f)
	local view = new("Frame", { Name = "View", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -42), ZIndex = card.ZIndex + 3 }, card)
	local lock = R.icon(card, "lock")
	lock.AnchorPoint, lock.Position, lock.Size, lock.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(56, 56), card.ZIndex + 5
	local title = label(f, "", 24, WHITE, { Position = UDim2.fromOffset(0, 346), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = 24 }, title)
	local cond = label(f, "", 16, MUTED, { Position = UDim2.fromOffset(0, 380), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center })
	cond.RStroke.Enabled = false
	local slots = SetUI.slots(f, 40, 56)
	slots.frame.AnchorPoint = Vector2.new(0.5, 0)
	slots.frame.Position = UDim2.new(0.5, 0, 0, 412)
	local ctl = { frame = f, view = view, slots = slots }
	function ctl:set(d)
		local st = d.state or "own"
		R.card(card, d.tier or 1, st, d.variant)
		view.Visible, lock.Visible = st ~= "lock", st == "lock"
		title.Text = d.title or ""
		cond.Text = d.cond or ""
		slots.frame.Visible = st ~= "lock"
		slots:set(d.owned)
	end
	P.close.Activated:Connect(function() fire(ctl, "onClose") end)
	return ctl
end

------------------------------------------------------------------ U-G4 合成页
local BONUS = { shiny = "+2% COINS", super = "+5% COINS" }

-- 结果圈：闪光金圈 / 超级彩虹圈
local function resultDisc(parent, size, variant)
	local d = new("Frame", { Name = "Result", BackgroundColor3 = variant == "super" and H("1E1644") or H("2A1E12"), BorderSizePixel = 0, Size = UDim2.fromOffset(size, size),
		ZIndex = zOf(parent) + 1 }, parent)
	corner(d)
	local s = stroke(d, math.max(3, size * 0.05), variant == "super" and WHITE or H("FFE98A"))
	if variant == "super" then gradient(s, R.RAINBOW, 45) end
	return d
end

function SetUI.fuseRow(parent)
	local f = new("Frame", { Name = "FuseRow", Size = UDim2.new(1, 0, 0, 108), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = zOf(parent) + 1 }, parent)
	corner(f, UDim.new(0, 16))
	gradient(f, ColorSequence.new(H("232A5C"), H("161B44")), 90)
	local edge = stroke(f, 2.5, R.GOLD)
	local z = f.ZIndex
	local box = new("Frame", { Name = "IconBox", Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(88, 88), BackgroundColor3 = H("1A1F48"), BorderSizePixel = 0, ZIndex = z + 1 }, f)
	corner(box, UDim.new(0, 14))
	local boxEdge = stroke(box, 3, R.GOLD)
	local name = label(f, "", 24, WHITE, { Position = UDim2.fromOffset(118, 16), Size = UDim2.fromOffset(300, 30) })
	local meta = new("Frame", { Name = "Meta", BackgroundTransparency = 1, Position = UDim2.fromOffset(118, 58), Size = UDim2.fromOffset(300, 26), ZIndex = z + 1 }, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder }, meta)
	local tierPill = pill(meta, "", R.GOLD, R.OUT, 26, { LayoutOrder = 1 })
	local count = label(meta, "", 22, GREEN, { LayoutOrder = 2, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X })
	-- 配方：5 个小图标 → 结果圈 + 名字 + 加成
	local recipe = new("Frame", { Name = "Recipe", BackgroundTransparency = 1, Position = UDim2.fromOffset(410, 0), Size = UDim2.fromOffset(400, 108), ZIndex = z + 1 }, f)
	local minis = {}
	for i = 1, 5 do
		local m = new("Frame", { Name = "Mini" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((i - 1) * 30, 54), Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = H("1A1F48"), BorderSizePixel = 0, ZIndex = recipe.ZIndex + (6 - i) }, recipe)
		corner(m)
		minis[i] = { frame = m, edge = stroke(m, 2, R.GOLD) }
	end
	label(recipe, "→", 30, R.GOLD, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(160, 54), Size = UDim2.fromOffset(40, 36), TextXAlignment = Enum.TextXAlignment.Center })
	local holder = new("Frame", { Name = "ResultHolder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(222, 54),
		Size = UDim2.fromOffset(80, 80), ZIndex = recipe.ZIndex }, recipe)
	local resName = label(recipe, "", 19, R.GOLD, { Position = UDim2.fromOffset(270, 26), Size = UDim2.fromOffset(160, 24) })
	local coin = R.icon(recipe, "coin")
	coin.Position, coin.Size = UDim2.fromOffset(270, 62), UDim2.fromOffset(20, 20)
	local bonus = label(recipe, "", 16, H("E6E3FF"), { Position = UDim2.fromOffset(294, 60), Size = UDim2.fromOffset(140, 22) })
	bonus.RStroke.Enabled = false
	-- 价格按钮 = 合成
	local btn = new("TextButton", { Name = "Price", Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(200, 64),
		ZIndex = z + 2 }, f)
	local bc = R.button(btn, "ember", { icon = "coin", maxText = 30 })
	local need = label(f, "", 15, H("FF5A6E"), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(1, -122, 0, 84), Size = UDim2.fromOffset(200, 18),
		TextXAlignment = Enum.TextXAlignment.Center })
	local ctl = { frame = f, button = bc }
	local afford = true
	function ctl:set(d)
		local tc = tierColor(d.tier or 1)
		local from = d.variant == "shiny" and "shiny" or nil
		local to = from and "super" or "shiny"
		edge.Color, boxEdge.Color = tc, tc
		for _, c in ipairs(box:GetChildren()) do if c:IsA("ImageLabel") then c:Destroy() end end
		local ic = SetUI.partIcon(box, d.slot, from)
		ic.AnchorPoint, ic.Position, ic.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.75, 0.75)
		name.Text = d.name or ""
		tierPill.BackgroundColor3 = tc
		tierPill.T.Text = (R.TIER_NAME[d.tier or 1] or "") .. (if from then " · SHINY" else "")
		count.Text = "×" .. tostring(d.count or 0)
		for _, m in ipairs(minis) do
			m.edge.Color = tc
			for _, c in ipairs(m.frame:GetChildren()) do if c:IsA("ImageLabel") then c:Destroy() end end
			local mi = SetUI.partIcon(m.frame, d.slot, from)
			mi.AnchorPoint, mi.Position, mi.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.7, 0.7)
		end
		for _, c in ipairs(holder:GetChildren()) do c:Destroy() end
		local disc = resultDisc(holder, 80, to)
		local ri = SetUI.partIcon(disc, d.slot, to)
		ri.AnchorPoint, ri.Position, ri.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.72, 0.72)
		resName.Text = to == "super" and "SUPER SHINY" or "SHINY"
		resName.TextColor3 = to == "super" and H("FF9AD6") or R.GOLD
		bonus.Text = BONUS[to]
		afford = d.afford ~= false
		bc:set(d.price and tostring(d.price) or "", afford and "ember" or "slate")
		btn.Position = UDim2.new(1, -22, 0.5, afford and 0 or -8)
		need.Visible = not afford and d.need ~= nil
		need.Text = d.need and ("NEED " .. tostring(d.need)) or ""
	end
	btn.Activated:Connect(function() if afford then fire(ctl, "onFuse") end end)
	return ctl
end

function SetUI.almost(parent)
	local f = new("Frame", { Name = "Almost", Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = H("141838"), BorderSizePixel = 0, ZIndex = zOf(parent) + 1 }, parent)
	corner(f, UDim.new(0, 14))
	stroke(f, 2, H("2A2F66"))
	local t = label(f, "", 17, H("6E76A8"), { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.new(1, -44, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd })
	t.RStroke.Enabled = false
	local ctl = { frame = f }
	function ctl:set(list)
		local four = {}
		for i = 1, math.min(4, #(list or {})) do four[i] = list[i] end
		f.Visible = #four > 0
		t.Text = "ALMOST:  " .. table.concat(four, "  ·  ")
	end
	return ctl
end

function SetUI.fuseResult(parent)
	local z = zOf(parent)
	local f = new("Frame", { Name = "FuseResult", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 400), ZIndex = z + 20,
		Visible = false }, parent)
	local sc = new("UIScale", {}, f)
	local glow = new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = Style.glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 160),
		Size = UDim2.fromOffset(680, 680), ImageColor3 = H("FFC531"), ImageTransparency = 0.45, ZIndex = f.ZIndex }, f)
	local inner = new("Frame", { Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex + 1 }, f)
	R.panel(inner, nil, { close = false })
	local head = label(inner, "FUSED!", 36, R.GOLD, { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 44), TextXAlignment = Enum.TextXAlignment.Center })
	local glow2 = new("ImageLabel", { Name = "InnerGlow", BackgroundTransparency = 1, Image = Style.glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 160),
		Size = UDim2.fromOffset(320, 320), ImageColor3 = H("FFC531"), ImageTransparency = 0.5, ZIndex = inner.ZIndex + 1 }, inner)
	local holder = new("Frame", { Name = "ResultHolder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 160),
		Size = UDim2.fromOffset(160, 160), ZIndex = inner.ZIndex + 2 }, inner)
	local name = label(inner, "", 24, WHITE, { Position = UDim2.fromOffset(10, 262), Size = UDim2.new(1, -20, 0, 30), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = 24 }, name)
	local bonus = label(inner, "", 16, H("E6E3FF"), { Position = UDim2.fromOffset(0, 298), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center })
	bonus.RStroke.Enabled = false
	local ok = new("TextButton", { Name = "Ok", Text = "OK", Position = UDim2.fromOffset(70, 332), Size = UDim2.fromOffset(130, 54), ZIndex = inner.ZIndex + 2 }, inner)
	local eq = new("TextButton", { Name = "Equip", Text = "EQUIP", Position = UDim2.fromOffset(220, 332), Size = UDim2.fromOffset(130, 54), ZIndex = inner.ZIndex + 2 }, inner)
	R.button(ok, "blue", { maxText = 26 })
	R.button(eq, "emerald", { maxText = 26 })
	local ctl = { frame = f }
	function ctl:show(d)
		local v = d.variant or "shiny"
		for _, c in ipairs(holder:GetChildren()) do c:Destroy() end
		local disc = resultDisc(holder, 160, v)
		local ic = SetUI.partIcon(disc, d.slot, v)
		ic.AnchorPoint, ic.Position, ic.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.75, 0.75)
		glow.ImageColor3 = v == "super" and H("FF9AD6") or H("FFC531")
		glow2.ImageColor3 = glow.ImageColor3
		head.TextColor3 = v == "super" and H("FF9AD6") or R.GOLD
		name.Text = d.name or ""
		bonus.Text = (d.bonus or BONUS[v] or "") .. " when equipped"
		f.Visible = true
		sc.Scale = 0.6
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	function ctl:hide() f.Visible = false end
	ok.Activated:Connect(function() fire(ctl, "onOk") end)
	eq.Activated:Connect(function() fire(ctl, "onEquip") end)
	return ctl
end

function SetUI.fuseEmpty(parent)
	local f = new("Frame", { Name = "FuseEmpty", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 200), ZIndex = zOf(parent) + 1 }, parent)
	local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = H("1A1F48"),
		BorderSizePixel = 0, ZIndex = f.ZIndex + 1 }, f)
	corner(c)
	stroke(c, 3, DIM, 0.2)
	local n = label(c, "5", 30, DIM, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	n.RStroke.Enabled = false
	label(f, "Nothing to fuse yet", 20, WHITE, { Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center })
	local s = label(f, "Collect 5 of the same part", 16, MUTED, { Position = UDim2.fromOffset(0, 136), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center })
	s.RStroke.Enabled = false
	return { frame = f }
end

------------------------------------------------------------------ 预览（Studio 验收用）
local DEMO_OWN = { nose = true, engine = true }
-- 预览里卡面没接模型，先放火箭图标占位（游戏里由逻辑放 IndexRocket）
local function stub(view, dark)
	local i = R.icon(view, "rocket")
	i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8)
	if dark then i.ImageColor3, i.ImageTransparency = Color3.new(), 0.5 end
end

function SetUI.demo(gui, page)
	local root = new("Frame", { Name = "SetUIDemo_" .. tostring(page), BackgroundColor3 = H("0E0B2C"), BackgroundTransparency = 0.15, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, gui)
	if page == "roll" then
		local chips = { { state = "none" }, { state = "chasing", name = "RED DUNE", tier = 3, owned = DEMO_OWN },
			{ state = "done", name = "RED DUNE", tier = 3, owned = { nose = true, tank = true, engine = true, fins = true } }, { state = "new", name = "RED DUNE", tier = 3, owned = DEMO_OWN },
			-- 12-14 5.2 第 7 条：槽位三态（已拥有 / 台上有 / 没有；胶囊不显示金额）
			{ state = "chasing", name = "RED DUNE", tier = 3, slots = { nose = { state = "owned" }, tank = { state = "pad", price = 180 },
				engine = { state = "pad", price = 12400 }, fins = { state = "none" } } } }
		for i, d in ipairs(chips) do
			local c = SetUI.chip(root)
			c.frame.AnchorPoint, c.frame.Position = Vector2.new(0, 0), UDim2.fromOffset(30, 40 + (i - 1) * 100)
			c:set(d)
			if i == #chips then c:confirmShow("engine", 12400) end -- 12-14 胶囊直接买：确认气泡
		end
		-- 12-14 U-G5b B 版横幅（静态）：PC 顶部居中；矮屏版往下挪 170 px 摆着对照
		local items = { { slot = "tank", price = 1500 }, { slot = "fins", price = 1500, shiny = 1 } }
		SetUI.banner(root):show({ name = "Mars", tier = 3, items = items }, true)
		local bs = SetUI.banner(root)
		bs.layer.Position = UDim2.fromOffset(0, 170)
		bs:show({ name = "Mars", tier = 3, short = true, items = items }, true)
		local pop = SetUI.setPopup(root)
		pop.panel.Position = UDim2.new(0.5, 230, 0.5, 0)
		pop:set({ { key = "mars", name = "RED DUNE", tier = 3, owned = DEMO_OWN }, { key = "jupiter", name = "STORM", tier = 4, owned = {} },
			{ key = "saturn", locked = true, tier = 5, lockText = "REACH SATURN" } }, "mars")
		for _, c in pairs(pop.cards) do
			if c.view.Visible then stub(c.view) end
		end
	elseif page == "codex" then
		local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -120, 0.5, 60), Size = UDim2.fromOffset(1114, 843), ZIndex = 2 }, root)
		R.panel(panel, "INDEX", { close = true })
		local cols = { { "ADV.", 2 }, { "ELITE", 3 }, { "EPIC", 4 }, { "LEGEND", 5 }, { "RED DUNE", 3 }, { "STORM", 4 }, { "RING", 5 }, { "FROST", 6 }, { "ABYSS", 6 } }
		local own = { ["1-1"] = true, ["1-2"] = true, ["2-1"] = true, ["5-1"] = true }
		local lockCol = { [4] = "SATURN", [7] = "SATURN", [8] = "URANUS", [9] = "NEPTUNE" }
		local variants = { nil, "shiny", "super" }
		local conds = { "4 PARTS", "4 SHINY", "4 SUPER" }
		local x0 = 214
		for i, c in ipairs(cols) do
			local x = x0 + (i - 1) * 97 + (if i >= 5 then 12 else 0)
			local h = SetUI.colHead(panel, c[1], c[2])
			h.Position = UDim2.fromOffset(x, 70)
			for r = 1, 3 do
				local cc = SetUI.codexCard(panel)
				cc.frame.Position = UDim2.fromOffset(x, 118 + (r - 1) * 140)
				local st = if lockCol[i] then "lock" elseif own[i .. "-" .. r] then "own" else "dim"
				cc:set({ tier = c[2], state = st, variant = variants[r], name = if st == "lock" then "" else c[1],
					sub = if st == "lock" then (if r == 1 then "REACH " .. lockCol[i] else "") elseif st == "dim" then conds[r] else nil })
				if st ~= "lock" then stub(cc.view, st == "dim") end
			end
		end
		for r = 1, 3 do
			local t = SetUI.rowTag(panel, variants[r])
			t.Position = UDim2.fromOffset(146, 170 + (r - 1) * 140)
		end
		local strip = SetUI.limitedStrip(panel)
		strip.frame.Position, strip.frame.Size = UDim2.fromOffset(150, 548), UDim2.fromOffset(940, 148)
		strip:set({ name = "STAR KUN", tags = { "Event only", "Not counted" }, title = "STAR KUN SEASON", lines = { "Trade Kun Scales at the event booth" } })
		for r = 1, 3 do
			local cc = SetUI.codexCard(strip.cards)
			cc.frame.LayoutOrder = r
			cc:set({ tier = "limited", state = if r == 1 then "own" else "dim", variant = variants[r], name = "STAR KUN", sub = if r == 1 then nil else "TRADE" })
			stub(cc.view, r ~= 1)
		end
		local tiers = new("Frame", { Name = "TierRow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(1500, 128), ZIndex = 2 }, root)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center }, tiers)
		for k = 1, 9 do
			local key = if k == 9 then "limited" else k
			local cc = SetUI.codexCard(tiers)
			cc.frame.LayoutOrder = k
			cc:set({ tier = key, state = "own", variant = if k == 3 then "shiny" elseif k == 4 then "super" else nil, name = R.TIER_NAME[key] })
			stub(cc.view)
		end
		tiers.Position = UDim2.new(0.5, 0, 0, 10)
		tiers.AnchorPoint = Vector2.new(0.5, 0)
		local d = SetUI.detail(root)
		d.frame.Position = UDim2.new(1, -380, 0.5, -235)
		d:set({ tier = 3, state = "dim", variant = "shiny", title = "RED DUNE · SHINY", cond = "Own all 4 parts as SHINY", owned = { nose = true } })
		stub(d.view, true)
	else
		local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -200, 0.5, 0), Size = UDim2.fromOffset(1114, 843), ZIndex = 2 }, root)
		R.panel(panel, "FUSE", { close = true })
		local list = new("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 82), Size = UDim2.new(1, -48, 1, -140), ZIndex = 3 }, panel)
		new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local rows = { { slot = "nose", name = "RED DUNE NOSE", tier = 3, variant = "normal", count = 7, price = "2,000" },
			{ slot = "engine", name = "RED DUNE ENGINE", tier = 3, variant = "normal", count = 5, price = "2,000" },
			{ slot = "nose", name = "RED DUNE NOSE", tier = 3, variant = "shiny", count = 5, price = "20,000", afford = false, need = "12,400" },
			{ slot = "fins", name = "ADVANCED FINS", tier = 2, variant = "normal", count = 12, price = "800" } }
		for i, d in ipairs(rows) do
			local r = SetUI.fuseRow(list)
			r.frame.LayoutOrder = i
			r:set(d)
		end
		local a = SetUI.almost(list)
		a.frame.LayoutOrder = 9
		a:set({ "STORM TANK 3/5", "ADVANCED TANK 4/5", "STORM FINS 2/5" })
		local res = SetUI.fuseResult(root)
		res.frame.Position = UDim2.new(1, -240, 0.5, -200)
		res:show({ slot = "nose", name = "SHINY RED DUNE NOSE", variant = "shiny" })
		local emptyBox = new("Frame", { Name = "EmptyBox", Position = UDim2.new(1, -450, 0.5, 40), Size = UDim2.fromOffset(420, 230), ZIndex = 2 }, root)
		R.panel(emptyBox, "FUSE", { close = false })
		local e = SetUI.fuseEmpty(emptyBox)
		e.frame.Position = UDim2.fromOffset(0, 30)
	end
	return root
end

return SetUI
