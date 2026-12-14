--[[
	Pages · A-F1 定稿页面（StarterPlayerScripts.Pages，逻辑会话，12-01）
	WorkshopView 把辅助函数传进来（require(...)(helpers)），这里按原画 A-F1-1 ~ A-F1-4 搭各页的版式，只用 UIStyle.R 控件和 logic.Text 英文。
	  roll    U1 Roll 升级（12-04 简化：幸运 / 点位两张卡，图标同场景升级牌，只有数值变化和价格按钮）
	  sell    U4 回收站（左：重复件 / 单件清单，右：选中部件 + SELL 1，底部 SELL ALL DUPES）
	  egg     U5 开蛋页（12-09 完全按原画：蛋台 + 星星 + 两侧蛋 + 页点 + HATCH 1 / 3，右 2×2 机器人卡）      hatch  U6 开蛋结果（全屏光芒 + 卡片 + EQUIP / OK）
	  robots  U7 机器人背包 / 装备                         shop   U9 金币包 / U10 通行证（两个页签）
	  bay/bag U11 组装舱（部位页签 + 部件卡 + 航线）       upgrade U12 支架升级牌
	  receipt U16 结算单（正常 / 坠毁 · 保底金币）         unlock U19 新星球解锁提示
	12-04 L2：开蛋 / 机器人 / 回收和图鉴（IndexView）共用 P.split 左右分栏：左 60% 列表或网格可滚动，右 40% 固定卡片（选中项 + 按钮在底部）。
	12-02：机器人和蛋用 ModelView（美术 RobotKit / EggKit 的 ViewportFrame 自转模型，未拥有是黑剪影）；部件卡仍是 R.icon 图标。
]]
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local ModelView = require(script.Parent:WaitForChild("ModelView"))

return function(H)
	local new, corner, outline, label, button, tap = H.new, H.corner, H.outline, H.label, H.button, H.tap
	local R, style, T, E = H.R, H.style, H.T, H.E
	local Workshop, Robots, Rules = H.Workshop, H.Robots, H.Rules
	local SLOTS, SLOT_ICON = H.SLOTS, H.SLOT_ICON
	local P = {}
	P.tap = tap -- Activated + the touch pad (spec 3.3, 44 px), also used by IndexView
	local MUTED = style.muted
	local RED = Color3.fromHex("FF5A6E")
	local WHITE = Color3.new(1, 1, 1)
	local PLANET_COLOR = {
		moon = Color3.fromHex("AAB2C4"), mars = Color3.fromHex("D6603E"), jupiter = Color3.fromHex("D6A068"),
		saturn = Color3.fromHex("E2C478"), uranus = Color3.fromHex("6ED6DE"), neptune = Color3.fromHex("486EEC"),
	}
	P.PLANET_COLOR = PLANET_COLOR

	------------------------------------------------------------------ small builders
	local function z(parent) return (parent and parent:IsA("GuiObject") and parent.ZIndex or 6) + 1 end
	local function box(parent, props, color)
		local f = new("Frame", { BackgroundColor3 = color or R.ROW, BorderSizePixel = 0, ZIndex = z(parent) }, parent)
		for k, v in props or {} do f[k] = v end
		corner(f)
		outline(f)
		return f
	end
	local function text(parent, t, color, props, align, max)
		local l = label(parent, t, nil, color, { TextScaled = true, TextWrapped = false, ZIndex = z(parent) + 1,
			TextXAlignment = align or Enum.TextXAlignment.Left })
		for k, v in props or {} do l[k] = v end
		if max then new("UITextSizeConstraint", { MaxTextSize = max }, l) end
		return l
	end
	local function icon(parent, name, size, pos, anchor)
		local img = R.icon(parent, name)
		img.Size = size
		img.Position = pos
		img.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
		img.ZIndex = z(parent) + 1
		new("UIAspectRatioConstraint", {}, img)
		return img
	end
	-- 3D model (robot / egg) in the icon's place; falls back to the icon while the art kit is missing
	local function model(parent, kind, id, fallback, size, pos, anchor, opts)
		local vp = ModelView.new(parent, kind, id, opts)
		if not vp then return icon(parent, fallback, size, pos, anchor) end
		vp.Size = size
		vp.Position = pos
		vp.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
		vp.ZIndex = z(parent) + 1
		return vp
	end
	local function chip(parent, name, size, pos, bg)
		local f = new("Frame", { BackgroundColor3 = bg or R.PANEL, Size = UDim2.fromOffset(size, size), Position = pos, ZIndex = z(parent) }, parent)
		corner(f, UDim.new(0, 12))
		outline(f, 3)
		icon(f, name, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5))
		return f
	end
	local function pill(parent, t, color, pos, anchor, bg)
		local f = new("Frame", { BackgroundColor3 = bg or R.OUT, BackgroundTransparency = if bg then 0 else 0.2, Position = pos, AnchorPoint = anchor or Vector2.zero,
			Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z(parent) + 2 }, parent)
		corner(f, UDim.new(1, 0))
		if bg then outline(f, 2) end
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, f)
		label(f, t, 14, color, { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false, ZIndex = f.ZIndex + 1,
			TextXAlignment = Enum.TextXAlignment.Center })
		return f
	end
	local function checkMark(parent, pos)
		local k = new("Frame", { BackgroundColor3 = Color3.fromHex("2FD36B"), AnchorPoint = Vector2.new(1, 0), Position = pos or UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(28, 28), ZIndex = z(parent) + 3 }, parent)
		corner(k, UDim.new(1, 0))
		outline(k, 2.5)
		label(k, "✓", 18, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = k.ZIndex + 1 })
		return k
	end
	local function scroller(parent, props)
		local s = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = z(parent) }, parent)
		for k, v in props or {} do s[k] = v end
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8) }, s)
		return s
	end
	local function list(parent, pad)
		return new("UIListLayout", { Padding = UDim.new(0, pad or 8), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
	end
	-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）：columns 的竖排分支，P.split / P.egg / P.robots / P.bay 的 portrait 参数都传到这里
	-- Two columns side by side (desktop) or stacked (portrait); split = share of the first column
	local function columns(body, portrait, split)
		local a = new("Frame", { BackgroundTransparency = 1, ZIndex = z(body) }, body)
		local b = new("Frame", { BackgroundTransparency = 1, ZIndex = z(body) }, body)
		if portrait then
			a.Size = UDim2.new(1, 0, split, -6)
			b.Position, b.Size = UDim2.new(0, 0, split, 6), UDim2.new(1, 0, 1 - split, -6)
		else
			a.Size = UDim2.new(split, -8, 1, 0)
			b.Position, b.Size = UDim2.new(split, 8, 0, 0), UDim2.new(1 - split, -8, 1, 0)
		end
		return a, b
	end
	-- A card (U2 / U5 / U6 / U7 / U8 style): rarity background, icon, name, sub, corner pills
	local function card(parent, c)
		local f = new(if c.fn then "TextButton" else "Frame", { LayoutOrder = c.order or 0, ZIndex = z(parent), Size = c.size or UDim2.fromOffset(120, 150) }, parent)
		if c.fn then
			f.Text = ""
			f.AutoButtonColor = false
			tap(f, c.fn)
		end
		R.card(f, c.rarity, c.state)
		local bottom = if c.button then 50 else 8
		local subH = if c.sub then 18 else 0
		if c.model and c.state ~= "lock" then
			-- c.model = {kind, id}: spinning model, black silhouette while not owned ("dim")
			-- c.modelBox = {size, pos, zoom}: own placement (hatch reveal 12-08: bigger, centred)
			local mb = c.modelBox
			model(f, c.model[1], c.model[2], c.icon, if mb then mb[1] else UDim2.new(0.7, 0, 1, -bottom - subH - 52), if mb then mb[2] else UDim2.new(0.5, 0, 0, 24),
				if mb then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 0), { dark = c.state == "dim", zoom = mb and mb[3] })
		elseif c.icon then
			local img = icon(f, if c.state == "lock" then "lock" else c.icon, UDim2.new(0.62, 0, 1, -bottom - subH - 60), UDim2.new(0.5, 0, 0, 28), Vector2.new(0.5, 0))
			if c.state == "dim" or c.state == "lock" then img.ImageColor3 = Color3.fromRGB(40, 44, 70) end
			if c.tint and c.state ~= "dim" and c.state ~= "lock" then img.ImageColor3 = c.tint end
		end
		text(f, c.title or "", if c.state == "own" or not c.state then nil else MUTED,
			{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -bottom - subH), Size = UDim2.new(1, -10, 0, 24) }, Enum.TextXAlignment.Center)
		if c.sub then
			local s = text(f, c.sub, c.subColor or R.GOLD, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -bottom), Size = UDim2.new(1, -10, 0, 16) },
				Enum.TextXAlignment.Center)
			new("UITextSizeConstraint", { MaxTextSize = 15 }, s)
		end
		if c.pill then pill(f, c.pill, nil, UDim2.fromOffset(6, 6)) end
		if c.pct then
			text(f, c.pct, nil, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(64, 24) }, Enum.TextXAlignment.Right)
		end
		if c.check then checkMark(f) end
		if c.new then pill(f, "NEW", nil, UDim2.new(1, -4, 0, -10), Vector2.new(1, 0), Color3.fromHex("FF3B4E")) end
		if c.dot then R.reddot(f) end
		if c.button then
			local b = c.button
			button(f, b.text, b.tone or "ember", b.fn, { enabled = b.enabled, icon = b.icon, size = UDim2.new(1, -14, 0, 38),
				props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), ZIndex = f.ZIndex + 3 } })
		end
		return f
	end
	P.card = card
	-- A pile of coin icons (U9): rows from the bottom, e.g. {3} = three coins, {5, 4, 3, 2, 1} = a big heap
	local function coinPile(parent, rows)
		local pile = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.86, 0.34),
			ZIndex = z(parent) }, parent)
		local w, h = pile.AbsoluteSize.X / P.uiScale(pile), pile.AbsoluteSize.Y / P.uiScale(pile)
		if w < 10 then w, h = 200, 150 end
		local c = math.min(w / (rows[1] * 0.82 + 0.18), h / (#rows * 0.62 + 0.38), h * 0.62)
		for r, count in rows do
			for i = 1, count do
				local img = R.icon(pile, "coin")
				img.Size = UDim2.fromOffset(c, c)
				img.AnchorPoint = Vector2.new(0.5, 1)
				img.Position = UDim2.new(0.5, (i - (count + 1) / 2) * c * 0.82, 1, -(r - 1) * c * 0.62)
				img.ZIndex = pile.ZIndex + r
			end
		end
		return pile
	end
	-- Grid of equal cells that fills the width (cols columns, cell height = width × ratio)
	local function cardGrid(parent, cols, ratio, pad)
		local g = new("UIGridLayout", { CellPadding = UDim2.fromOffset(pad or 10, pad or 10), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
		local function fit()
			local width = parent.AbsoluteSize.X / P.uiScale(parent) - 16
			if width < 120 then return end
			local cell = math.floor((width - (cols - 1) * (pad or 10)) / cols)
			g.CellSize = UDim2.fromOffset(cell, math.floor(cell * ratio))
		end
		fit()
		parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		return g
	end
	-- Coin price button (ember with a coin when affordable; slate + red NEED x + GET COINS otherwise)
	local function priceButtons(view, parent, cost, fn, at, getAt, big)
		local gap = cost - view.coins.Value
		local b = button(parent, if gap <= 0 then T.n(cost) else style.fmt(cost), if gap <= 0 then "ember" else "slate", fn,
			{ enabled = gap <= 0, icon = "coin", size = UDim2.fromOffset(150, 44), props = { AnchorPoint = Vector2.new(1, 0), Position = at, ZIndex = z(parent) + 1 } })
		if gap > 0 then
			text(parent, "NEED " .. style.fmt(gap), RED, { AnchorPoint = Vector2.new(1, 0), Position = at + UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(150, 20) },
				Enum.TextXAlignment.Center)
			button(parent, "GET COINS", "robux", function() view:open("shop") end, { icon = "robux", size = UDim2.fromOffset(if getAt and not big then 124 else 150, if big then 44 elseif getAt then 34 else 36),
				props = { AnchorPoint = if getAt then Vector2.new(1, 1) else Vector2.new(1, 0), Position = getAt or at + UDim2.fromOffset(-160, 4), ZIndex = z(parent) + 1 } })
		end
		return b
	end
	P.priceButtons = priceButtons

	------------------------------------------------------------------ L2 (12-04) · one split layout for HATCH / ROBOTS / SELL / INDEX
	-- Left 60 %: tab rows and a scrolling list or grid (the items); right 40 %: a fixed card with the picked item on top and
	-- the page's buttons at the bottom. Portrait: list on top, card below. IndexView builds its page with the same function.
	P.SPLIT_SIZE = { 0.82, 0.8 } -- desktop panel width / height share, the same for the four pages
	-- Phone fit (12-04, L2): a full panel sits under the coin counter (o.top). Where the screen is too short for PANEL_MIN_H
	-- there (phones in landscape) it moves up to the top edge, is laid out PANEL_MIN_H tall and scaled down with a UIScale,
	-- so the page keeps its desktop layout instead of being cut off. o = {top, width, share, maxH, x (left offset; nil = centred)}
	P.PANEL_MIN_H = 380
	P.PANEL_ALPHA = 0.02 -- background transparency of a full page (UIStyle R.panel default 0.06)
	function P.place(panel, gui, o)
		local screen = gui.AbsoluteSize
		local top, scale = o.top, 1
		local h = math.min(o.share * screen.Y, screen.Y - top - 16, o.maxH or math.huge)
		local min = math.min(P.PANEL_MIN_H, o.maxH or math.huge)
		if h < min then
			top, h = 8, min
			scale = math.min(1, (screen.Y - 16) / min)
		end
		-- 12-04 (controller): full pages are nearly opaque so the character and scene behind do not show through the list
		panel.BackgroundTransparency = P.PANEL_ALPHA
		local ui = panel:FindFirstChild("PhoneScale") or new("UIScale", { Name = "PhoneScale" }, panel)
		ui.Scale = scale
		local width = o.width * screen.X
		local x = if o.x and o.x + width <= screen.X - 8 then o.x else nil
		panel.AnchorPoint = Vector2.new(if x then 0 else 0.5, 0)
		panel.Position = if x then UDim2.fromOffset(x, top) else UDim2.new(0.5, 0, 0, top)
		panel.Size = if scale < 1 then UDim2.fromOffset(width / scale, h) else UDim2.new(o.width, 0, 0, h)
		return scale
	end
	-- The UIScale over a frame (P.place); offsets computed from AbsoluteSize divide by it
	function P.uiScale(inst)
		local s = 1
		while inst do
			local u = inst:FindFirstChildWhichIsA("UIScale")
			if u then s *= u.Scale end
			inst = inst.Parent
		end
		return s
	end
	local SPLIT, FOOT = 0.6, 62
	local function tabRow(parent, y, tabs)
		local row = new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 40), ZIndex = z(parent) }, parent)
		for k, t in tabs do
			local b = new("TextButton", { Name = "Tab" .. k, Text = t.text, Position = UDim2.new((k - 1) / #tabs, if k > 1 then 3 else 0, 0, 0),
				Size = UDim2.new(1 / #tabs, -6, 1, -4), ZIndex = row.ZIndex + 1 }, row)
			R.tab(b, t.active)
			if t.dot then R.reddot(b, t.dot) end
			tap(b, t.fn)
		end
		return row
	end
	-- opts.tabs / opts.tabs2 = {{text, active, fn, dot}}; returns {left, list, right, detail, foot}
	function P.split(body, portrait, opts)
		opts = opts or {}
		local left, right = columns(body, portrait, if portrait then 0.52 else SPLIT)
		local top = 0
		if opts.tabs then tabRow(left, top, opts.tabs) top += 46 end
		if opts.tabs2 then tabRow(left, top, opts.tabs2) top += 46 end
		local list = scroller(left, { Name = "List", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top) })
		local card = box(right, { Name = "Detail", Size = UDim2.fromScale(1, 1) }, R.ROW)
		local detail = new("Frame", { Name = "Top", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -FOOT - 20),
			ZIndex = z(card) }, card)
		local foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10),
			Size = UDim2.new(1, -24, 0, FOOT - 6), ZIndex = z(card) }, card)
		return { left = left, list = list, right = card, detail = detail, foot = foot }
	end
	-- Gold outline on the picked row / card
	local function picked(f)
		local s = f:FindFirstChild("RStroke") or f:FindFirstChildOfClass("UIStroke")
		if s then
			s.Color = R.GOLD
			s.Thickness = 4.5
			s.Transparency = 0
		end
	end
	P.picked = picked
	local function heading(parent, t, order)
		return text(parent, t, MUTED, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 24) })
	end
	-- One list row: chip (rarity / tier colour + model or icon), title, sub, values on the right; c.fn = pick it
	local function pickRow(parent, c)
		local h = c.height or 68
		local f = new(if c.fn then "TextButton" else "Frame", { LayoutOrder = c.order or 0, Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = R.ROW,
			BorderSizePixel = 0, ZIndex = z(parent) }, parent)
		if c.fn then
			f.Text = ""
			f.AutoButtonColor = false
			tap(f, c.fn)
		end
		corner(f)
		outline(f)
		local chipF = new("Frame", { Size = UDim2.fromOffset(h - 16, h - 16), Position = UDim2.new(0, 8, 0.5, -(h - 16) / 2), ZIndex = f.ZIndex + 1 }, f)
		R.card(chipF, c.rarity, c.state)
		if c.model and c.state ~= "lock" then
			model(chipF, c.model[1], c.model[2], c.icon, UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.5, 0.5), nil, { dark = c.state == "dim", spin = false })
		else
			local img = icon(chipF, if c.state == "lock" then "lock" else c.icon, UDim2.fromScale(0.78, 0.78), UDim2.fromScale(0.5, 0.5))
			if c.state == "dim" or c.state == "lock" then img.ImageColor3 = Color3.fromRGB(40, 44, 70) end
		end
		local x, rw = h + 2, c.rightWidth or 120
		text(f, c.title or "", c.titleColor, { Position = UDim2.new(0, x, 0, 8), Size = UDim2.new(1, -x - rw - 10, 0, 28) })
		if c.sub then text(f, c.sub, c.subColor or MUTED, { Position = UDim2.new(0, x, 0, 38), Size = UDim2.new(1, -x - rw - 10, 0, 18) }) end
		if c.right then
			text(f, c.right, c.rightColor, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(rw, 28) }, Enum.TextXAlignment.Right)
		end
		if c.right2 then
			text(f, c.right2, c.right2Color or MUTED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 38), Size = UDim2.fromOffset(rw, 18) },
				Enum.TextXAlignment.Right)
		end
		if c.selected then picked(f) end
		return f
	end
	-- Coin balance in the title bar (A-F1-2 U5), left of the close button
	local function headerCoins(view)
		local bal = box(view.panel, { Name = "HeaderCoins", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 14), Size = UDim2.fromOffset(170, 36) }, R.PANEL)
		icon(bal, "coins", UDim2.fromOffset(30, 30), UDim2.fromOffset(22, 18))
		text(bal, T.n(view.coins.Value), R.GOLD, { Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -50, 0, 28) }, nil, 26)
	end
	-- Centred text line in a detail card at height y (share), h = height share
	local function line(parent, t, color, y, h, max)
		return text(parent, t, color, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(1, h) }, Enum.TextXAlignment.Center, max)
	end
	local function round2(x) return math.round(x * 100) / 100 end
	local function dvOf(eq) return Rules.performance(eq).dv or 0 end
	local function dvDelta(w, slot, tier)
		local eq = table.clone(Rules.basic)
		for s, v in w.staged do eq[s] = v end
		local base = Rules.performance(eq)
		eq[slot] = tier
		local p = Rules.performance(eq)
		if p.route == "ground" then return "TOO HEAVY", RED end
		local d = math.round((p.dv or 0) - (base.dv or 0))
		return ("Δv %+d"):format(d), if d > 0 then R.GREEN elseif d < 0 then RED else MUTED
	end

	------------------------------------------------------------------ U1 · Roll upgrades (12-04 simplified, user)
	-- Small page: one tile per upgrade with the board's own icon (clover / dice), the value change and a big price button.
	-- Short of coins: grey price, red NEED x MORE COINS and GET COINS. Parts and ROLL stay in the scene (pads, Roll button).
	local function dots(parent, level, levels, pos)
		local f = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = pos, Size = UDim2.new(1, -16, 0, 14), ZIndex = z(parent) }, parent)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center }, f)
		for i = 1, levels do
			local d = new("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(12, 12), BackgroundColor3 = R.GREEN, BackgroundTransparency = if i <= level then 0 else 1,
				ZIndex = f.ZIndex + 1 }, f)
			corner(d, UDim.new(1, 0))
			new("UIStroke", { Thickness = 2, Color = MUTED }, d)
		end
	end
	-- The price at the bottom of a tile: buy button, or (short) grey price + NEED x MORE COINS + GET COINS, or a fixed button (MAX / pass)
	local function buyBlock(view, parent, cost, fn, fixed)
		local at = function(y) return { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, y), ZIndex = z(parent) + 1 } end
		local size = UDim2.new(1, -24, 0, 46)
		if fixed then
			button(parent, fixed.text, fixed.tone, fixed.fn, { enabled = fixed.fn ~= nil, icon = fixed.icon, size = size, props = at(-10) })
			return
		end
		local gap = cost - view.coins.Value
		if gap <= 0 then
			button(parent, T.n(cost), "ember", fn, { icon = "coin", size = size, props = at(-10) })
			return
		end
		button(parent, style.fmt(cost), "slate", nil, { enabled = false, icon = "coin", size = size, props = at(-74) })
		text(parent, ("NEED %s MORE COINS"):format(T.n(gap)), RED, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -50), Size = UDim2.new(1, -16, 0, 20) },
			Enum.TextXAlignment.Center)
		button(parent, "GET COINS", "robux", function() view:open("shop") end, { icon = "robux", size = UDim2.new(1, -24, 0, 36), props = at(-10) })
	end
	-- One upgrade tile: badge / icon on top, name, value change (rich text), optional level dots and note, then the price
	local function tile(parent, spec)
		local f = box(parent, spec.props)
		if spec.badge then
			local bd = new("Frame", { BackgroundColor3 = Color3.fromHex("0B2038"), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
				Size = UDim2.fromOffset(68, 68), ZIndex = z(f) }, f)
			corner(bd, UDim.new(0, 12))
			new("UIStroke", { Thickness = 3, Color = Color3.fromHex("9AA3B5") }, bd)
			text(bd, spec.badge, nil, { Size = UDim2.fromScale(0.86, 0.5), Position = UDim2.fromScale(0.07, 0.25) }, Enum.TextXAlignment.Center)
		else
			chip(f, spec.icon, 68, UDim2.new(0.5, -34, 0, 12), spec.iconBg)
		end
		text(f, spec.name, MUTED, { Position = UDim2.new(0, 8, 0, 88), Size = UDim2.new(1, -16, 0, 20) }, Enum.TextXAlignment.Center)
		local v = text(f, spec.value, nil, { Position = UDim2.new(0, 8, 0, 110), Size = UDim2.new(1, -16, 0, 34) }, Enum.TextXAlignment.Center, 34)
		v.RichText = true
		if spec.levels then dots(f, spec.level, spec.levels, UDim2.new(0.5, 0, 0, 150)) end
		if spec.note then text(f, spec.note, MUTED, { Position = UDim2.new(0, 8, 0, 148), Size = UDim2.new(1, -16, 0, 18) }, Enum.TextXAlignment.Center) end
		buyBlock(spec.view, f, spec.cost, spec.fn, spec.fixed)
		return f
	end
	local function arrow(a, b)
		return if b then ('%s <font color="#%s">→ %s</font>'):format(a, R.GREEN:ToHex(), b) else a
	end
	function P.roll(view, body, w)
		local luck, rolls = E.LUCK[w.luckLv], E.ROLLS[w.rollsLv]
		local nextLuck, nextRolls = E.LUCK[w.luckLv + 1], E.ROLLS[w.rollsLv + 1]
		local half = { Size = UDim2.new(0.5, -6, 1, 0) }
		-- 12-05: before Mars luck has nothing to boost (elite and up are closed), so the tile shows REACH MARS instead of a price
		local lock = Workshop.tierLocks(view.maxDest, view.maxDest)[3]
		tile(body, { view = view, props = half, icon = "clover", iconBg = Color3.fromHex("2FA34E"), name = "LUCK",
			value = arrow(("%gx"):format(luck.mult), not lock and nextLuck and ("%gx"):format(nextLuck.mult)), level = w.luckLv, levels = not lock and #E.LUCK or nil,
			note = lock and "Luck boosts ELITE and up" or nil,
			cost = luck.cost, fn = function() view:command("upgradeLuck") end,
			fixed = if not luck.cost then { text = "MAX", tone = "slate" } elseif lock then { text = "REACH " .. lock, tone = "slate" } else nil })
		-- Pads past the last level: the Robux extra pad pass (same as the board's capsule)
		local pass
		if not rolls.cost then
			local has = view.passes and view.passes.extraPad
			pass = if has then { text = "MAX", tone = "slate" }
				else { text = T.PASS.extraPad, tone = "robux", icon = "robux", fn = function() view.robux("pass", "extraPad") end }
		end
		tile(body, { view = view, props = { Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 1, 0) }, icon = "dice", name = "PADS",
			value = arrow(tostring(rolls.pads), nextRolls and tostring(nextRolls.pads)), level = w.rollsLv, levels = #E.ROLLS,
			cost = rolls.cost, fn = function() view:command("upgradeRolls") end, fixed = pass })
	end

	------------------------------------------------------------------ U4 · Sell (was Recycle; renamed 12-08)
	-- 12-08 (user approved the art's U4 plan, docs/M2_回收页优化_方案.md): a small centred page, one card per part (3D part
	-- model, tier, count, name) whose price button sells one; dupes first, then tier high → low. The last copy asks once
	-- (CONFIRM?, 2 s). Gold count = has dupes, grey = the last one. Sold: +price floats up from the button; a card that runs out
	-- fades before the page re-lays. Bottom: SELL ALL DUPES (one of each part is always kept). Width follows the card count.
	local SELL_CELL_W, SELL_CELL_H, SELL_GAP, SELL_FOOT = 134, 184, 10, 50
	-- TEMPORARY text labels for planet sets stage B (12-11 producer; replaced by the U-G layout): English only
	local SHINY_TAG = { "SHINY", "SUPER SHINY" }
	local function setTag(set, sh) return (if SHINY_TAG[sh] then SHINY_TAG[sh] .. " " else "") .. string.upper(set) end
	-- card colour of a set piece: its grade on the 5 part tiers (grades 6+ and the limited kun use the top tier until U-G)
	local function setRarity(set) local g = E.SETS[set] and E.SETS[set].grade return if typeof(g) == "number" then math.clamp(g, 2, E.TIERS) else E.TIERS end
	local function sellRows(w)
		local rows, order = {}, {}
		for k, slot in SLOTS do order[slot] = k end
		for _, slot in SLOTS do
			for tier = 2, E.TIERS do
				local n = Workshop.sellable(w, slot, tier)
				if n > 0 then
					table.insert(rows, { slot = slot, tier = tier, count = n, key = slot .. "_" .. tier, price = Workshop.sellPrice(slot, tier),
						name = T.part(slot, tier), badge = "T" .. tier, rarity = tier, model = slot .. "_" .. tier, rank = tier })
				end
			end
		end
		-- TEMPORARY (planet sets stage B, 12-11 producer: text labels only; to be replaced by the U-G layout): shiny parts and
		-- set pieces join the list as the same cards, with SHINY / SUPER SHINY / the set name in the name line
		for key, c in w.shinyBag or {} do
			local slot, tier, sh = string.match(key, "^(%a+)_(%d)_(%d)$")
			tier, sh = tonumber(tier), tonumber(sh)
			local n = slot and order[slot] and tier and sh and SHINY_TAG[sh] and c > 0 and Workshop.sellable(w, slot, tier, sh) or 0
			if n > 0 then
				table.insert(rows, { slot = slot, tier = tier, count = n, key = key, price = Workshop.sellPrice(slot, tier, sh),
					name = SHINY_TAG[sh] .. " " .. T.part(slot, tier), badge = "T" .. tier, rarity = tier, model = slot .. "_" .. tier, rank = tier + sh * 0.1 })
			end
		end
		for key, c in w.skins or {} do
			local slot, set, sh = string.match(key, "^(%a+)_(%a+)_(%d)$")
			sh = tonumber(sh)
			local price = set and Workshop.skinSell(set, sh)
			local n = slot and order[slot] and price and c > 0 and Workshop.skinSellable(w, slot, set .. "_" .. sh) or 0
			if n > 0 then
				local grade = setRarity(set)
				table.insert(rows, { slot = slot, tier = grade, count = n, key = key, price = price, name = setTag(set, sh) .. " " .. T.SLOT[slot],
					badge = "SET", rarity = grade, model = slot .. "_3_" .. set .. "_" .. sh, rank = grade + 0.5 + sh * 0.1 })
			end
		end
		table.sort(rows, function(a, b)
			if (a.count >= 2) ~= (b.count >= 2) then return a.count >= 2 end
			if a.rank ~= b.rank then return a.rank > b.rank end
			if a.slot ~= b.slot then return order[a.slot] < order[b.slot] end
			return a.key < b.key
		end)
		return rows
	end
	-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）：sellCols / sellSize 的 portrait 分支（竖屏 3 列、宽 96%）
	local function sellCols(portrait) return if portrait then 3 else 5 end
	-- Panel width share and height (px) for WorkshopView:render → P.place. 12-08 (user): one fixed size, five cards wide and
	-- two rows tall, whatever the card count (more cards scroll), so the page does not jump while parts are sold
	function P.sellSize(w, screen, portrait)
		local cols = sellCols(portrait)
		local content = 14 + 2 * (SELL_CELL_H + SELL_GAP) - SELL_GAP
		local px = cols * SELL_CELL_W + (cols - 1) * SELL_GAP + 40
		local width = if portrait then 0.96 else math.min(px, screen.X * 0.9) / screen.X
		return width, 62 + content + 8 + SELL_FOOT + 16
	end
	-- Fade every visible part of a card (and its 3D model frame) out over t seconds
	local function fadeOut(f, t)
		local info = TweenInfo.new(t)
		for _, d in f:GetDescendants() do
			if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then Tween:Create(d, info, { BackgroundTransparency = 1 }):Play() end
			if d:IsA("TextLabel") or d:IsA("TextButton") then Tween:Create(d, info, { TextTransparency = 1 }):Play() end
			if d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("ViewportFrame") then
				Tween:Create(d, info, { ImageTransparency = 1 }):Play()
			end
			if d:IsA("UIStroke") then Tween:Create(d, info, { Transparency = 1 }):Play() end
		end
		if f.BackgroundTransparency < 1 then Tween:Create(f, info, { BackgroundTransparency = 1 }):Play() end
	end
	-- "+price" in gold rising 24 px from the top of the button and fading in 0.6 s (in the HUD: the panel slides away for F8)
	local function sellFloat(view, b, price)
		local at = b.AbsolutePosition
		local f = label(view.gui, "+" .. T.n(price), 22, R.GOLD, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(at.X + b.AbsoluteSize.X / 2, at.Y),
			Size = UDim2.fromOffset(160, 28), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 60 })
		local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Tween:Create(f, info, { Position = f.Position - UDim2.fromOffset(0, 24), TextTransparency = 1 }):Play()
		local st = f:FindFirstChildWhichIsA("UIStroke", true)
		if st then Tween:Create(st, info, { Transparency = 1 }):Play() end
		task.delay(0.65, function() f:Destroy() end)
	end
	function P.sell(view, body, w, portrait)
		headerCoins(view)
		local rows = sellRows(w)
		local dupes = Workshop.duplicates(w)
		local total = 0
		for _, item in dupes do total += item.coins end
		local cols = sellCols(portrait)
		local scroll = scroller(body, { Name = "List", Size = UDim2.new(1, 0, 1, -SELL_FOOT - 8) })
		-- no side padding: the width formula (cards + 40) leaves exactly the body margins, so five cards fit in one row
		local pad = scroll:FindFirstChildOfClass("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(), UDim.new()
		if #rows == 0 then
			list(scroll, 6)
			text(scroll, "NOTHING TO SELL · Roll for more parts", MUTED, { Size = UDim2.new(1, 0, 0, 60) }, Enum.TextXAlignment.Center, 20)
		else
			new("UIGridLayout", { CellSize = UDim2.fromOffset(SELL_CELL_W, SELL_CELL_H), CellPadding = UDim2.fromOffset(SELL_GAP, SELL_GAP),
				HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
		end
		for i, r in rows do
			local slot, tier, n = r.slot, r.tier, r.count
			local price, key = r.price, r.key
			local c = new("Frame", { Name = key, LayoutOrder = i, ZIndex = z(scroll) }, scroll)
			R.card(c, r.rarity, "own")
			local badge = new("Frame", { BackgroundColor3 = R.OUT, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(if #r.badge > 2 then 36 else 28, 20), ZIndex = c.ZIndex + 4 }, c)
			corner(badge, UDim.new(1, 0))
			label(badge, r.badge, 13, R.TIER[r.rarity][1], { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = badge.ZIndex + 1 })
			local many = n >= 2
			local count = new("Frame", { Name = "Count", BackgroundColor3 = if many then R.GOLD else Color3.fromHex("5A6180"), AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(34, 20), ZIndex = c.ZIndex + 4 }, c)
			corner(count, UDim.new(1, 0))
			local cl = label(count, "x" .. n, 13, if many then Color3.fromHex("3A2508") else WHITE, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
				TextWrapped = false, ZIndex = count.ZIndex + 1 })
			if many then
				local st = cl:FindFirstChildWhichIsA("UIStroke", true)
				if st then st.Enabled = false end
			end
			model(c, "part", r.model, SLOT_ICON[slot], UDim2.fromScale(0.8, 0.52), UDim2.fromScale(0.5, 0.38), nil, { spin = false, color = view.color })
			text(c, r.name, nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.71), Size = UDim2.new(1, -10, 0.1, 0), ZIndex = c.ZIndex + 3 },
				Enum.TextXAlignment.Center, 16)
			local armed, b, ctl = 0, nil, nil
			b, ctl = button(c, T.n(price), "blue", function()
				if n == 1 and armed == 0 then
					-- last copy: the first tap asks (CONFIRM?, ember) for 2 s; the label takes the icon's room meanwhile
					armed = os.clock()
					local mine = armed
					local lp, ls = ctl.label.Position, ctl.label.Size
					ctl:set("CONFIRM?", "ember")
					if ctl.icon then
						ctl.icon.Visible = false
						ctl.label.Position, ctl.label.Size = UDim2.fromScale(0.5, 0.5), UDim2.new(1, -16, 0.6, 0)
					end
					task.delay(2, function()
						if armed == mine and b.Parent then
							armed = 0
							ctl:set(T.n(price), "blue")
							if ctl.icon then ctl.icon.Visible = true end
							ctl.label.Position, ctl.label.Size = lp, ls
						end
					end)
					return
				end
				armed = 0
				sellFloat(view, b, price)
				if n == 1 then
					fadeOut(c, 0.2)
					task.delay(0.2, function() view:command("sell", key, 1) end)
				else
					view:command("sell", key, 1)
				end
			end, { icon = "coin", maxText = 16, size = UDim2.new(1, -14, 0, 32),
				props = { Name = "Sell", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), ZIndex = c.ZIndex + 4 } })
		end
		button(body, if #dupes > 0 then ("SELL ALL DUPES · %s"):format(T.n(total)) else "NO DUPES", if #dupes > 0 then "emerald" else "slate",
			function() view:command("sellDuplicates") end,
			{ enabled = #dupes > 0, icon = "coin", size = UDim2.new(1, 0, 0, SELL_FOOT), props = { Name = "SellAll", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) } })
	end
	------------------------------------------------------------------ D2 (12-12) · FUSE page at the fusion furnace (U-G4, art SetUI)
	-- Rows (SetUI.fuseRow): what can be fused now (Workshop.fusable: super shiny results first); ALMOST line under them; empty state
	-- when nothing has 5. The price button fuses one (command "fuse", key); the furnace show and the FUSED popup are WorkshopView's.
	local SetUI
	local FUSE_W = 1060 -- fuseRow lays out on fixed offsets (name 118–418, recipe 410–810, price button in the last 222 px)
	function P.fuseSize(screen)
		return math.min(1114, screen.X * 0.92) / screen.X
	end
	function P.fuse(view, body, w)
		SetUI = SetUI or require(game:GetService("ReplicatedStorage").OrbitShared:WaitForChild("SetUI"))
		headerCoins(view)
		local rows, almost = Workshop.fusable(w, view.coins.Value)
		-- narrower than the row layout (phones, small windows): lay the page out FUSE_W wide and shrink it to the body
		local fit = new("Frame", { Name = "Fit", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z(body) }, body)
		local ui = new("UIScale", {}, fit)
		local function refit()
			local bw = body.AbsoluteSize.X / P.uiScale(body)
			if bw <= 0 then return end
			local s = math.min(1, bw / FUSE_W)
			ui.Scale = s
			fit.Size = UDim2.fromScale(1 / s, 1 / s)
		end
		if view.fuseFit then view.fuseFit:Disconnect() end
		view.fuseFit = body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if fit.Parent then refit() else view.fuseFit:Disconnect() end
		end)
		refit()
		local names = {}
		for _, r in almost do table.insert(names, ("%s %d/%d"):format(view.fusePieceName(r.key), r.count, E.SHINY.merge)) end
		local almostH = if #names > 0 then 62 else 0
		if #rows == 0 then
			SetUI.fuseEmpty(fit).frame.Position = UDim2.fromOffset(0, 40)
		else
			local scroll = scroller(fit, { Name = "List", Size = UDim2.new(1, 0, 1, -almostH) })
			list(scroll, 10)
			for i, r in rows do
				local ctl = SetUI.fuseRow(scroll)
				ctl.frame.Name, ctl.frame.LayoutOrder = r.key, i
				ctl:set({ slot = r.slot, name = view.fusePieceName(r.key), tier = if r.kind == "part" then r.tier else r.grade,
					variant = if r.shiny == 1 then "shiny" else "normal", count = r.count, price = T.n(r.price), afford = r.afford,
					need = if r.afford then nil else T.n(r.need) })
				ctl.onFuse = function() view:command("fuse", r.key) end
			end
		end
		if #names > 0 then
			local a = SetUI.almost(fit)
			a.frame.AnchorPoint, a.frame.Position = Vector2.new(0, 1), UDim2.fromScale(0, 1)
			a:set(names)
		end
	end
	------------------------------------------------------------------ U5 · Hatch (12-09 v2: the A-F1-2 concept as drawn, user asked for a full match)
	-- Left: egg name + unlock line on top; the picked egg on a glowing cyan pad with a soft light behind and gold stars around;
	-- the previous / next egg at the sides (unlocked: dimmed; locked: dark egg + lock + FLY TO planet), name under each, < > between;
	-- page dots under the pad; HATCH 1 / HATCH 3 (ember; slate with dark text when locked or short, price red when short).
	-- Right: INSIDE THIS EGG + the HATCH 3 note, 2 × 2 robot cards (outlined rarity capsule, chance, model, name, coin / luck bonus;
	-- not hatched yet: dark see-through card, soft lavender silhouette, ???). Guide (w.guide == "egg"): SKIP FOR NOW above the buttons.
	local UIS = game:GetService("UserInputService")
	local function eggOpen(view, egg) return (view.maxDest or 0) >= egg.unlock end
	local function hideEggTip(view)
		if view.eggTip then view.eggTip.Visible = false end
		view.eggTipCard = nil
	end
	P.hideEggTip = hideEggTip
	-- A touch outside the cards closes the robot tip (one listener per view; the ROBOTS page uses it)
	local function eggTipTouchClose(view)
		if view.eggTipConn then return end
		view.eggTipConn = UIS.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Touch or not (view.eggTip and view.eggTip.Visible) then return end
			local p = Vector2.new(i.Position.X, i.Position.Y)
			for _, c in view.eggCards or {} do
				if c.Parent then
					local a, s = c.AbsolutePosition, c.AbsoluteSize
					if p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y then return end
				end
			end
			hideEggTip(view)
		end)
	end
	-- Coin / luck bonus as icons + numbers, centred in a row
	local function bonusRow(parent, o, props)
		local row = new("Frame", { Name = "Bonus", BackgroundTransparency = 1, ZIndex = z(parent) + 1 }, parent)
		for k, v in props do row[k] = v end
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local n = 0
		local function part(iconName, t, color)
			n += 1
			local img = R.icon(row, iconName)
			img.Size, img.LayoutOrder, img.ZIndex = UDim2.fromOffset(18, 18), n, row.ZIndex + 1
			n += 1
			label(row, t, 15, color, { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false, LayoutOrder = n, ZIndex = row.ZIndex + 1 })
		end
		part("coin", "+" .. H.percent(o.coin), R.GOLD)
		if o.luck > 0 then part("clover", ("+%gx"):format(o.luck), R.GREEN) end
		return row
	end
	-- Positions taken from the concept script (art/concept/src/a_f1_2_bots_sell.py egg_page): the left column is 660 px wide,
	-- the stage runs from y 70 to y 500 of the panel; cs(x, y) turns a concept point into a scale position in the stage.
	local CW, CY0, CH = 660, 70, 430
	-- 12-10 (user): narrow windows / phones. The art is laid out on the stage's width (x) but the eggs are sized on its height,
	-- so a stage narrower than the accepted desktop one (about 1.37 : 1 at 1566 x 964) let the side eggs, arrows and stars run into the big egg.
	-- Below MIN_ASPECT the art is laid out at MIN_ASPECT (height capped at REF_H, the desktop stage) and shrunk with a UIScale to the
	-- stage width, centred: text, outlines and arrows shrink with it, so it is the accepted layout made smaller. Wider stages are untouched.
	local MIN_ASPECT, REF_H = 1.15, 514
	local function cs(x, y) return UDim2.fromScale(x / CW, (y - CY0) / CH) end
	local SOFT_GLOW = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
	local SOFT_SIL = Color3.fromRGB(172, 178, 228) -- not hatched yet: soft lavender silhouette (concept), shown at 0.55 transparency
	local LOCK_EGG = Color3.fromRGB(52, 58, 104) -- locked egg: flat dark navy egg shape (concept silF), lock on top
	-- A true ellipse filling its parent: n horizontal strips, each as wide as the ellipse at that height (scale sizes, so it
	-- follows the parent at any resolution; ~1.3 px per strip at desktop size)
	local function oval(parent, name, color, size, pos, zi, n)
		local f = new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = size, Position = pos, ZIndex = zi }, parent)
		n = n or 48
		for k = 1, n do
			local y = (k - 0.5) / n * 2 - 1
			new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, (k - 1) / n),
				Size = UDim2.new(math.sqrt(1 - y * y), 0, 1 / n, 1), ZIndex = zi }, f)
		end
		return f
	end
	-- Egg in a square holder sized by the stage height (h = share of the height)
	local function eggAt(parent, e, pos, h, open, zoom, zi)
		local holder = new("Frame", { Name = "Egg_" .. e.key, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos,
			Size = UDim2.fromScale(h, h), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = zi }, parent)
		local m = model(holder, "egg", e.key, "egg_" .. e.key, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), nil, { tint = if open then nil else LOCK_EGG, zoom = zoom })
		m.ZIndex = zi + 1
		if m:IsA("ImageLabel") and not open then m.ImageColor3 = LOCK_EGG end
		if not open then icon(holder, "lock", UDim2.fromScale(0.34, 0.34), UDim2.fromScale(0.5, 0.5)).ZIndex = zi + 3 end
		return holder, m
	end
	local function unlockLine(view, e, open)
		if e.unlock <= 0 then return "STARTER EGG · UNLOCKED" end
		local planet = T.planet(E.PLANETS[e.unlock].key)
		return if open then ("FIRST FLIGHT TO %s · UNLOCKED"):format(planet) else ("FLY TO %s TO UNLOCK"):format(planet)
	end
	function P.egg(view, body, w, portrait)
		local eggs = E.EGGS
		if not view.eggIndex then
			view.eggIndex = 1
			for i, egg in eggs do if eggOpen(view, egg) then view.eggIndex = i end end
		end
		local i = math.clamp(view.eggIndex, 1, #eggs)
		view.eggIndex = i
		local egg = eggs[i]
		local open = eggOpen(view, egg)
		view.eggCards = {}
		headerCoins(view)
		local left, right = columns(body, portrait, if portrait then 0.56 else 0.57)
		local function pick(k)
			if k < 1 or k > #eggs or k == view.eggIndex then return end
			view.eggIndex = k
			view:render()
		end
		-- Left: the egg stage, (guide) SKIP, HATCH 1 / HATCH 3
		local guide = w.guide == "egg"
		local FOOT_H, SKIP_H = 76, if guide then 52 else 0
		local box = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -FOOT_H - SKIP_H - 4), ZIndex = z(left) }, left)
		local stage = new("Frame", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1), ZIndex = z(box) }, box)
		local shrink = new("UIScale", { Scale = 1 }, stage)
		local function refit()
			local s = box.AbsoluteSize
			if s.Y <= 0 then return end
			local k = 1
			if s.X / s.Y < MIN_ASPECT then
				local h = math.min(s.Y, REF_H)
				k = s.X / (h * MIN_ASPECT)
				stage.Size = UDim2.fromOffset(h * MIN_ASPECT, h)
			else
				stage.Size = UDim2.fromScale(1, 1)
			end
			shrink.Scale = k
			-- TextScaled labels fit their scaled box and cap at MaxTextSize in screen pixels, so the cap has to shrink too
			-- (not below 10 px, so FLY TO … stays readable)
			for _, c in stage:GetDescendants() do
				if c:IsA("UITextSizeConstraint") then
					local base = c:GetAttribute("BaseMax") or c.MaxTextSize
					c:SetAttribute("BaseMax", base)
					c.MaxTextSize = math.max(math.floor(base * k + 0.5), math.min(base, 10))
				end
			end
		end
		box:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
		local s0 = z(stage)
		-- name + unlock line on top
		text(stage, T.EGG[egg.key], nil, { Name = "EggName", AnchorPoint = Vector2.new(0.5, 0.5), Position = cs(330, 100), Size = UDim2.fromScale(0.8, 40 / CH) },
			Enum.TextXAlignment.Center, 36)
		text(stage, unlockLine(view, egg, open), if open then Color3.fromHex("7CF29A") else RED,
			{ Name = "Unlock", AnchorPoint = Vector2.new(0.5, 0.5), Position = cs(330, 134), Size = UDim2.fromScale(0.8, 20 / CH) }, Enum.TextXAlignment.Center, 16)
		-- soft light behind the egg, the glowing pad under it, gold stars around it
		new("ImageLabel", { Name = "EggGlow", BackgroundTransparency = 1, Image = SOFT_GLOW, ImageColor3 = if open then Color3.fromHex("FFF1C8") else Color3.fromHex("7884C4"),
			ImageTransparency = if open then 0.55 else 0.75, AnchorPoint = Vector2.new(0.5, 0.5), Position = cs(330, 290), Size = UDim2.fromScale(0.95, 0.95),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = s0 }, stage)
		for k = 1, 9 do -- k = 0 (straight up) would sit on the egg name: in the concept it hides behind it
			local a = math.rad(-90 + k * 36)
			local st = R.icon(stage, "star")
			st.Name = "Star" .. k
			st.AnchorPoint = Vector2.new(0.5, 0.5)
			st.Position = cs(330 + math.cos(a) * 200, 260 + math.sin(a) * 150)
			st.Size = UDim2.fromOffset(16 + (k % 3) * 5, 16 + (k % 3) * 5)
			st.ZIndex = s0 + 6
		end
		local big = eggAt(stage, egg, cs(330, 292), 250 / CH, open, 1.15, s0 + 5)
		big.Name = "BigEgg"
		-- the pad (concept: ellipse 300 × 56 with a cyan rim, a dark lip 6 px under it, a blurred cyan glow; the 250 px egg's
		-- bottom sits a little above the pad's centre). Sized from the egg's square holder (the egg fills ~0.76 of it); behind the egg.
		local pad = new("Frame", { Name = "Pad", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.9),
			Size = UDim2.fromScale(0.92, 1), ZIndex = s0 + 1 }, big)
		new("UIAspectRatioConstraint", { AspectRatio = 300 / 56 }, pad)
		new("ImageLabel", { Name = "PadGlow", BackgroundTransparency = 1, Image = SOFT_GLOW, ImageColor3 = Color3.fromHex("4FD8FF"), ImageTransparency = 0.25,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromScale(1.3, 1.9), ZIndex = s0 }, pad)
		oval(pad, "LipEdge", R.OUT, UDim2.new(1, 8, 1, 8), UDim2.new(0.5, 0, 0.5, 6), s0 + 1)
		oval(pad, "Lip", Color3.fromHex("1A1F48"), UDim2.fromScale(1, 1), UDim2.new(0.5, 0, 0.5, 6), s0 + 2)
		oval(pad, "Rim", Color3.fromHex("56E0FF"), UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), s0 + 3)
		oval(pad, "Top", Color3.fromHex("2A3270"), UDim2.new(1, -6, 1, -6), UDim2.fromScale(0.5, 0.5), s0 + 4)
		-- the neighbours (dimmed, name under; locked: dark egg + lock + FLY TO planet), the arrows between, page dots under the pad
		for side = -1, 1, 2 do
			local k = i + side
			local e = eggs[k]
			if e then
				local x = if side < 0 then 90 else 575
				local unlocked = eggOpen(view, e)
				local hit = new("TextButton", { Name = if side < 0 then "PrevEgg" else "NextEgg", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = cs(x, 330), Size = UDim2.fromScale(150 / CW, 170 / CH), ZIndex = s0 + 1 }, stage)
				tap(hit, function() pick(k) end)
				local _, m = eggAt(stage, e, cs(x, 300), 110 / CH, unlocked, 1.1, s0 + 2)
				if unlocked then
					m.ImageTransparency = 0.45 -- dimmed (concept: 0.55 opacity)
				end
				text(stage, T.EGG[e.key], nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = cs(x, 386), Size = UDim2.fromScale(170 / CW, 22 / CH) },
					Enum.TextXAlignment.Center, 18)
				if not unlocked and e.unlock > 0 then
					text(stage, ("FLY TO %s"):format(T.planet(E.PLANETS[e.unlock].key)), MUTED,
						{ AnchorPoint = Vector2.new(0.5, 0.5), Position = cs(x, 410), Size = UDim2.fromScale(170 / CW, 16 / CH) }, Enum.TextXAlignment.Center, 13)
				end
				local arrow = new("TextButton", { Name = if side < 0 then "ArrowL" else "ArrowR", Text = if side < 0 then "<" else ">", AnchorPoint = Vector2.new(0.5, 0.5),
					Position = cs(if side < 0 then 170 else 492, 300), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = WHITE, AutoButtonColor = true,
					ZIndex = s0 + 7 }, stage)
				R.text(arrow, 30, R.OUT, 0)
				arrow.BackgroundTransparency = 0
				corner(arrow, UDim.new(1, 0))
				outline(arrow, 3.5)
				tap(arrow, function() pick(k) end)
			end
		end
		local dots = new("Frame", { Name = "Dots", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = cs(330, 478),
			Size = UDim2.fromOffset(#eggs * 30, 16), ZIndex = s0 }, stage)
		for k = 1, #eggs do
			local d = new("Frame", { Name = "Dot" .. k, BackgroundColor3 = if k == i then WHITE else Color3.fromHex("3A4080"), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 15 + (k - 1) * 30, 0.5, 0), Size = UDim2.fromOffset(14, 14), ZIndex = s0 + 1 }, dots)
			corner(d, UDim.new(1, 0))
			outline(d, 2.5)
		end
		refit()
		if guide then
			button(left, "SKIP FOR NOW", "slate", function() view:command("skipEgg") end, { size = UDim2.new(0.5, 0, 0, 44),
				props = { Name = "SkipEgg", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -FOOT_H - 4) } })
		end
		local foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4),
			Size = UDim2.new(1, 0, 0, FOOT_H - 8), ZIndex = z(left) }, left)
		for k, n in E.HATCH_COUNTS do
			local cost = egg.price * n
			local short = cost > view.coins.Value
			local ok = open and not short and not view.busy
			local b = button(foot, "", "ember", function() view:command("hatch", egg.key, n) end, { enabled = ok, size = UDim2.new(0.42, 0, 1, 0),
				props = { Name = "Hatch" .. n, AnchorPoint = Vector2.new(if k == 1 then 1 else 0, 0), Position = UDim2.new(0.5, if k == 1 then -12 else 12, 0, 0) } })
			new("UISizeConstraint", { MaxSize = Vector2.new(260, math.huge) }, b)
			local tz = b.ZIndex + 5
			local ink = if ok then nil else Color3.fromHex("3A3F55") -- slate = the concept kit's disabled / can't-afford button: dark grey text, no outline
			local main = label(b, ("HATCH %d"):format(n), nil, ink, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.new(1, -24, 0.5, 0),
				TextScaled = true, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = tz })
			new("UITextSizeConstraint", { MaxTextSize = 28 }, main)
			local price = label(b, ("%s COINS"):format(T.n(cost)), nil, if open and short then RED else ink, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.58),
				Size = UDim2.new(1, -24, 0.32, 0), TextScaled = true, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = tz })
			new("UITextSizeConstraint", { MaxTextSize = 17 }, price)
			if not ok then
				for _, l in { main, price } do
					local s = l:FindFirstChild("RStroke")
					if s then s.Enabled = false end
				end
			end
		end
		-- Right: INSIDE THIS EGG + the HATCH 3 note, then the 4 robots 2 × 2
		local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), ZIndex = z(right) }, right)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder }, head)
		label(head, "INSIDE THIS EGG", 20, nil, { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false, LayoutOrder = 1, ZIndex = head.ZIndex + 1 })
		local note = label(head, "· HATCH 3 = 3x the price, opens 3 at once", 14, MUTED, { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
			TextWrapped = false, LayoutOrder = 2, ZIndex = head.ZIndex + 1 })
		local ns = note:FindFirstChild("RStroke")
		if ns then ns.Enabled = false end
		local lit = view.indexView.data and view.indexView.data.index.robots or {}
		local grid = new("Frame", { Name = "Inside", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), ZIndex = z(right) }, right)
		new("UIGridLayout", { CellSize = UDim2.new(0.5, -7, 0.5, -7), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for rarity, o in egg.odds do
			local id = egg.key .. "_" .. rarity
			local known = lit[id]
			local colors = R.RARITY[T.CARD_RARITY[rarity]] or R.RARITY["普通"]
			local c = new("Frame", { Name = "Robot_" .. rarity, LayoutOrder = rarity, ZIndex = z(grid) }, grid)
			R.card(c, T.CARD_RARITY[rarity], if known then "own" else "dim")
			if not known then c.BackgroundTransparency = 0.3 end -- dark, see-through (concept)
			-- rarity badge: filled capsule with an outline (legend: rainbow), chance top right
			local tag = pill(c, T.RARITY[rarity], WHITE, UDim2.fromOffset(9, 9), nil, if rarity == 4 then WHITE else colors[1])
			tag.Name = "Rarity"
			if rarity == 4 then new("UIGradient", { Color = R.RAINBOW }, tag) end
			text(c, ("%g%%"):format(o.p * 100), nil, { Name = "Chance", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(72, 28) },
				Enum.TextXAlignment.Right, 26)
			-- the robot: colour model when hatched, soft lavender see-through silhouette before
			-- 12-09 (user): robots bigger, but whole (zoom 1.3: 1.5+ cut wide ones like the epic at the card edge while spinning; box from under the badge to just above the name)
			local m = model(c, "robot", id, "bot", UDim2.new(0.98, 0, 1, -88), UDim2.new(0.5, 0, 0, 32), Vector2.new(0.5, 0),
				if known then { zoom = 1.3 } else { tint = SOFT_SIL, zoom = 1.3 })
			if not known then
				if m:IsA("ViewportFrame") then m.ImageTransparency = 0.55 else m.ImageColor3, m.ImageTransparency = SOFT_SIL, 0.55 end
			end
			text(c, if known then T.robot(id) else "???", if known then nil else MUTED,
				{ Name = "RobotName", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.new(1, -12, 0, 28) }, Enum.TextXAlignment.Center, 24)
			bonusRow(c, o, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, -10, 0, 20) })
		end
	end
	------------------------------------------------------------------ U6 · Hatch result (full screen)
	function P.hatch(view, robots, before)
		local gui = view.gui
		local old = gui:FindFirstChild("HatchResult")
		if old then old:Destroy() end
		local o = new("Frame", { Name = "HatchResult", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Active = true, ZIndex = 40 }, gui)
		local rays = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 41 }, o)
		for k = 1, 12 do
			local ray = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(90, 1400), BackgroundColor3 = Color3.fromHex("FFE27A"), Rotation = k * 15,
				BorderSizePixel = 0, ZIndex = 41 }, rays)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 1) }) }, ray)
		end
		local spin = Run.RenderStepped:Connect(function(dt) rays.Rotation += dt * 10 end)
		local title = label(o, if #robots == 1 then "YOU GOT A ROBOT!" else ("YOU GOT %d ROBOTS!"):format(#robots), 64, R.GOLD,
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromScale(0.8, 0.1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 45 })
		title.TextWrapped = false
		-- 12-08 (user approved the art's plan): bigger robots, epic and up get the art's CardFX (limited / event = top rank)
		local SH = game.ReplicatedStorage:FindFirstChild("OrbitShared")
		local CardFX = SH and SH:FindFirstChild("CardFX") and require(SH.CardFX)
		local function fxRank(info) return if CardFX then CardFX.RANK[CardFX.tier(info) or ""] or 0 else 0 end
		-- Best robot in the middle (and bigger)
		local sorted = table.clone(robots)
		table.sort(sorted, function(a, b)
			local ia, ib = Robots.info(a.id), Robots.info(b.id)
			if fxRank(ia) ~= fxRank(ib) then return fxRank(ia) > fxRank(ib) end
			if ia.rarity ~= ib.rarity then return ia.rarity > ib.rarity end
			return ia.coin > ib.coin
		end)
		local orderOf = if #sorted == 3 then { 2, 1, 3 } else { 1, 2, 3 }
		local row = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.5), ZIndex = 44 }, o)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 20), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local seen = {}
		local pops, bestTier, bestCard = {}, nil, nil
		for k, r in sorted do
			local info = Robots.info(r.id)
			local best = k == 1
			local slot = new("Frame", { LayoutOrder = orderOf[k], BackgroundTransparency = 1, Size = UDim2.fromScale(if best then 0.32 else 0.28, if best then 1 else 0.88), ZIndex = 44 }, row)
			local fresh = not before[r.id] and not seen[r.id]
			seen[r.id] = true
			local c = card(slot, { rarity = T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity], icon = "bot", model = { "robot", r.id }, title = T.robot(r.id), pill = T.RARITY[info.rarity],
				new = fresh, size = UDim2.new(1, 0, 0.84, 0), modelBox = { UDim2.fromScale(0.98, 0.76), UDim2.fromScale(0.5, 0.41), 1.45 } })
			c.ZIndex = 45
			local tier = CardFX and CardFX.tier(info)
			if tier then
				CardFX.apply(c, tier, { title = T.robot(r.id) })
				if not bestTier or CardFX.RANK[tier] > CardFX.RANK[bestTier] then bestTier, bestCard = tier, c end
			end
			text(slot, if fresh or not before[r.id] then ("+%s COINS%s"):format(H.percent(info.coin), info.luck > 0 and (" +%gx LUCK"):format(info.luck) or "")
				else "DUPLICATE · CAN SELL", if fresh or not before[r.id] then R.GREEN else MUTED,
				{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.87, 0), Size = UDim2.new(1, 0, 0, 22), ZIndex = 46 }, Enum.TextXAlignment.Center)
			local scale = new("UIScale", { Scale = 0.2 }, slot)
			table.insert(pops, { scale, 0.35 + 0.08 * k })
		end
		-- the reveal stage for the best one (legend and up charge first: the cards pop after that delay, epic = 0)
		local d = 0
		if CardFX and bestTier then
			d = CardFX.stage(o, bestTier, { rays = rays, title = title, card = bestCard, at = UDim2.fromScale(0.5, 0.5) }) or 0
		end
		for _, p in pops do
			if d > 0 then p[1].Scale = 0 end
			task.delay(d, function()
				if p[1].Parent then Tween:Create(p[1], TweenInfo.new(p[2], Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end
			end)
		end
		local function close()
			spin:Disconnect()
			o:Destroy()
			view:controls()
		end
		local bar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(470, 64), ZIndex = 46 }, o)
		button(bar, "EQUIP", "emerald", function() view:command("equipBest") close() end, { size = UDim2.new(0.5, -10, 1, 0), props = { ZIndex = 47 } })
		button(bar, "OK", "blue", close, { size = UDim2.new(0.5, -10, 1, 0), props = { Position = UDim2.new(0.5, 10, 0, 0), ZIndex = 47 } })
		label(o, "EQUIP puts on your best robots", 15, MUTED, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.88), Size = UDim2.fromOffset(470, 20),
			TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 46 })
		return o
	end

	------------------------------------------------------------------ U7 · Robots
	-- 12-08 v1.0 (user): ROBOTS bag. Left: one card per robot (by uid, no x3 badge), highest rarity first (limited / event,
	-- then legendary → common), then the bigger coin bonus, then equipped; big model, name + bonus, and one button at the
	-- bottom: EQUIP (green) / ✓ EQUIPPED (gold, tap again = unequip) / FULL (gray). Details are a hover tip (touch: tap the card),
	-- same tip frame and rules as the egg page. Right: EQUIPPED n / m, the slot tiles (tap = unequip, UNEQUIP on hover),
	-- the summed bonus and EQUIP BEST.
	local function robotFrom(info)
		if info.kind == "event" then return "FROM KUN EVENT" end
		if info.kind == "limited" then return "ROBUX LIMITED" end
		return "FROM " .. (T.EGG[info.egg] or "EGG")
	end
	local function robotKind(info)
		if info.kind == "limited" then return "LIMITED" elseif info.kind == "event" then return "EVENT" end
		return T.RARITY[info.rarity]
	end
	local function showRobotTip(view, card, r, owned, full)
		local gui = view.gui
		if not card.Parent or view.mode ~= "robots" or not view.panel.Visible then return end
		local tip = view.eggTip
		if not tip or not tip.Parent then
			tip = new("Frame", { Name = "EggTip", BackgroundColor3 = Color3.fromHex("0B0E26"), BorderSizePixel = 0, ZIndex = 60, Visible = false }, gui)
			corner(tip, UDim.new(0, 14))
			outline(tip, 3)
			view.eggTip = tip
		end
		for _, c in tip:GetChildren() do if c:IsA("GuiObject") or c:IsA("UIListLayout") or c:IsA("UIPadding") then c:Destroy() end end
		local info = Robots.info(r.id)
		local colors = R.RARITY[T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity]] or R.RARITY[T.CARD_RARITY[1]]
		local W, GAP = 240, 4
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, tip)
		new("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
		local h, n = 20, 0
		local function row(t, size, color, height)
			n += 1
			label(tip, t, size, color, { Size = UDim2.new(1, 0, 0, height), LayoutOrder = n, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 61 })
			h += height + GAP
		end
		row(T.robot(r.id), 20, nil, 24)
		n += 1
		local bar = new("Frame", { BackgroundColor3 = colors[1], BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = n, ZIndex = 61 }, tip)
		corner(bar, UDim.new(0, 6))
		label(bar, robotKind(info), 13, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 62 })
		h += 20 + GAP
		row(("COINS +%s"):format(H.percent(info.coin)), 16, R.GOLD, 20)
		if info.luck > 0 then row(("LUCK +%gx"):format(info.luck), 16, R.GREEN, 20) end
		row(("OWNED x%d"):format(owned), 14, MUTED, 18)
		row(robotFrom(info), 14, MUTED, 18)
		if full then row("SLOTS FULL · UNEQUIP ONE ON THE RIGHT", 12, RED, 16) end
		h += 20 - GAP
		tip.Size = UDim2.fromOffset(W, h)
		local screen = gui.AbsoluteSize
		local at = card.AbsolutePosition - gui.AbsolutePosition
		local x = at.X + card.AbsoluteSize.X + 8
		if x + W > screen.X - 8 then x = at.X - W - 8 end
		tip.Position = UDim2.fromOffset(math.clamp(x, 8, math.max(8, screen.X - W - 8)), math.clamp(at.Y, 8, math.max(8, screen.Y - h - 8)))
		tip.Visible = true
		view.eggTipCard = card
	end
	function P.robots(view, body, w, portrait)
		local bots = view.bots or { robots = {}, equipped = {}, slots = 1, bonus = { coin = 0, luck = 0 } }
		local on = {}
		for _, uid in bots.equipped do on[uid] = true end
		local full = #bots.equipped >= bots.slots
		view.robotTab = view.robotTab or "all"
		local filters = { { "all", "ALL" }, { "moon", "MOON" }, { "jupiter", "JUPITER" }, { "neptune", "NEPTUNE" } }
		local tabs = {}
		for k, f in filters do tabs[k] = { text = f[2], active = view.robotTab == f[1], fn = function() view.robotTab = f[1] view:render() end } end
		local S = P.split(body, portrait, { tabs = tabs })
		-- Left: one card per robot
		local owned, shown = {}, {}
		for _, r in bots.robots do
			owned[r.id] = (owned[r.id] or 0) + 1
			local egg = string.match(r.id, "^(%a+)_")
			if view.robotTab == "all" or egg == view.robotTab then table.insert(shown, r) end
		end
		local function rank(info) return if info.kind ~= "regular" then 9 else info.rarity end
		local infoOf = {}
		for _, r in shown do infoOf[r.uid] = Robots.info(r.id) end
		table.sort(shown, function(a, b)
			local ia, ib = infoOf[a.uid], infoOf[b.uid]
			if rank(ia) ~= rank(ib) then return rank(ia) > rank(ib) end
			if ia.coin ~= ib.coin then return ia.coin > ib.coin end
			if (on[a.uid] == true) ~= (on[b.uid] == true) then return on[a.uid] == true end
			if a.id ~= b.id then return a.id < b.id end
			return tostring(a.uid) < tostring(b.uid)
		end)
		-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）：竖屏 3 列
		cardGrid(S.list, if portrait then 3 else 4, 1.42, 8)
		if #shown == 0 then
			text(S.list, if #bots.robots == 0 then "No robots yet · HATCH one at the egg stand" else "None from this egg yet", MUTED, { Size = UDim2.new(1, 0, 0, 24) })
		end
		view.eggCards = {}
		eggTipTouchClose(view)
		for k, r in shown do
			local info = infoOf[r.uid]
			local isOn = on[r.uid] == true
			local c = new("TextButton", { Text = "", AutoButtonColor = false, LayoutOrder = k, ZIndex = z(S.list) }, S.list)
			c.Name = "Robot_" .. tostring(r.uid)
			R.card(c, T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity])
			model(c, "robot", r.id, "bot", UDim2.fromScale(0.95, 0.58), UDim2.fromScale(0.5, 0.03), Vector2.new(0.5, 0), { zoom = 1.3 })
			local nm = text(c, T.robot(r.id), nil, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.615), Size = UDim2.new(1, -10, 0.095, 0) },
				Enum.TextXAlignment.Center, 18)
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			text(c, ("+%s%s"):format(H.percent(info.coin), info.luck > 0 and (" +%gx"):format(info.luck) or ""), R.GOLD,
				{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.71), Size = UDim2.new(1, -10, 0.075, 0) }, Enum.TextXAlignment.Center, 15)
			button(c, if isOn then "✓ EQUIPPED" elseif full then "FULL" else "EQUIP", if isOn then "gold" elseif full then "slate" else "emerald", function()
				if isOn then view:command("unequip", r.uid) elseif not full then view:command("equip", r.uid) end
			end, { enabled = isOn or not full, maxText = 16, size = UDim2.new(1, -12, 0.16, 0),
				props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), ZIndex = c.ZIndex + 3 } })
			if view.newRobots and view.newRobots[r.id] then R.reddot(c) end
			table.insert(view.eggCards, c)
			-- mouse over for 0.15 s = the tip; a touch shows it on tap (a touch also fires MouseEnter: skipped)
			local hover = 0
			c.MouseEnter:Connect(function()
				if UIS:GetLastInputType() == Enum.UserInputType.Touch then return end
				hover += 1
				local m = hover
				task.delay(0.15, function() if hover == m and c.Parent then showRobotTip(view, c, r, owned[r.id], full and not isOn) end end)
			end)
			c.MouseLeave:Connect(function()
				hover += 1
				if view.eggTipCard == c then hideEggTip(view) end
			end)
			tap(c, function()
				if UIS:GetLastInputType() ~= Enum.UserInputType.Touch then return end
				if view.eggTipCard == c then hideEggTip(view) else showRobotTip(view, c, r, owned[r.id], full and not isOn) end
			end)
		end
		view.newRobots = nil
		-- Right: EQUIPPED n / m, the slot tiles (robot with a wrench = repairs crashes, 12-04 / empty / locked: Jupiter, Robux +1)
		local d = S.detail
		line(d, ("EQUIPPED %d / %d"):format(#bots.equipped, bots.slots), nil, 0, 0.08, 28)
		local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.54), ZIndex = z(d) }, d)
		local cap = E.EQUIP_SLOTS + 2
		local byUid, tiles = {}, {}
		for _, r in bots.robots do byUid[r.uid] = r end
		for _, uid in bots.equipped do if byUid[uid] then table.insert(tiles, { robot = byUid[uid] }) end end
		for _ = #tiles + 1, bots.slots do table.insert(tiles, { empty = true }) end
		if #tiles < cap and (view.maxDest or 0) < E.EQUIP_BONUS_DEST then table.insert(tiles, { reach = true }) end
		if #tiles < cap and not (view.passes and view.passes.robotSlot) then table.insert(tiles, { robux = true }) end
		for k = 1, math.min(#tiles, cap) do
			local t = tiles[k]
			-- art 12-08: every tile 1:1.4 like the bag cards (width leads), centred in the row
			local f = new(if t.robot then "TextButton" else "Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new((k - 1) / cap, if k > 1 then 4 else 0, 0.5, 0),
				Size = UDim2.new(1 / cap, -8, 1, 0), BackgroundTransparency = 1, ZIndex = z(row) }, row)
			new("UIAspectRatioConstraint", { AspectRatio = 0.71, DominantAxis = Enum.DominantAxis.Width }, f)
			if t.robot then
				local info = Robots.info(t.robot.id)
				f.Text = ""
				f.AutoButtonColor = false
				R.card(f, T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity])
				model(f, "robot", t.robot.id, "bot", UDim2.fromScale(0.95, 0.68), UDim2.fromScale(0.5, 0.37), nil, { spin = false, zoom = 1.3 })
				local nm = text(f, T.robot(t.robot.id), nil, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.new(1, -8, 0.1, 0) },
					Enum.TextXAlignment.Center, 16)
				nm.TextTruncate = Enum.TextTruncate.AtEnd
				text(f, "+" .. H.percent(info.coin), R.GOLD, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0.11, 0) },
					Enum.TextXAlignment.Center, 18)
				icon(f, "wrench", UDim2.fromOffset(24, 24), UDim2.new(1, -14, 0, 14))
				local cover = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Visible = false,
					ZIndex = f.ZIndex + 6 }, f)
				corner(cover)
				label(cover, "UNEQUIP", 20, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = cover.ZIndex + 1 })
				f.MouseEnter:Connect(function() if UIS:GetLastInputType() ~= Enum.UserInputType.Touch then cover.Visible = true end end)
				f.MouseLeave:Connect(function() cover.Visible = false end)
				local uid = t.robot.uid
				tap(f, function() view:command("unequip", uid) end)
			else
				corner(f)
				new("UIStroke", { Thickness = 2, Color = MUTED, Transparency = 0.3 }, f)
				if t.empty then
					text(f, "EMPTY", MUTED, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 0.14, 0) }, Enum.TextXAlignment.Center, 20)
				else
					icon(f, "lock", UDim2.fromScale(0.3, 0.3), UDim2.fromScale(0.5, 0.36))
					if t.reach then
						text(f, "REACH " .. T.where(E.PLANETS[E.EQUIP_BONUS_DEST].key, view.maxDest), MUTED,
							{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.new(1, -8, 0.14, 0) }, Enum.TextXAlignment.Center, 16)
					else
						button(f, T.PASS.robotSlot, "robux", function() view.robux("pass", "robotSlot") end, { icon = "robux", size = UDim2.new(1, -10, 0.2, 0),
							props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6) } })
					end
				end
			end
		end
		-- The summed bonus; foot: EQUIP BEST
		local sum = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.7), Size = UDim2.fromScale(1, 0.16), ZIndex = z(d) }, d)
		icon(sum, "coins", UDim2.fromOffset(30, 30), UDim2.new(0, 16, 0.5, 0))
		text(sum, ("COINS +%s"):format(H.percent(bots.bonus.coin)), R.GOLD, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 36, 0.5, 0), Size = UDim2.new(0.5, -40, 0.8, 0) }, nil, 24)
		icon(sum, "clover", UDim2.fromOffset(28, 28), UDim2.new(0.5, 16, 0.5, 0))
		text(sum, ("LUCK +%gx"):format(round2(bots.bonus.luck)), R.GREEN, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 36, 0.5, 0), Size = UDim2.new(0.5, -36, 0.8, 0) }, nil, 24)
		button(S.foot, "EQUIP BEST", "emerald", function() view:command("equipBest") end, { enabled = #bots.robots > 0, size = UDim2.fromScale(1, 1) })
	end
	------------------------------------------------------------------ U9 coin packs / U10 passes
	function P.shop(view, body, w)
		view.shopTab = view.shopTab or "coins"
		local tabs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = z(body) }, body)
		for k, t in { { "coins", "COIN PACKS", "coins" }, { "passes", "PASSES", "gift" } } do
			local b = new("TextButton", { Text = t[2], Position = UDim2.fromOffset((k - 1) * 186, 0), Size = UDim2.fromOffset(176, 40), ZIndex = tabs.ZIndex + 1 }, tabs)
			R.tab(b, view.shopTab == t[1])
			tap(b, function() view.shopTab = t[1] view:render() end)
		end
		local page = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), ZIndex = z(body) }, body)
		if view.shopTab == "coins" then
			local far = math.max(1, view.maxDest or 0)
			local key = E.PLANETS[far].key
			local tag = box(page, { Size = UDim2.fromOffset(290, 32) }, R.PANEL)
			local dot = new("Frame", { BackgroundColor3 = PLANET_COLOR[key], Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(10, 7), ZIndex = tag.ZIndex + 1 }, tag)
			corner(dot, UDim.new(1, 0))
			text(tag, "FARTHEST: " .. T.planet(key), nil, { Position = UDim2.fromOffset(36, 6), Size = UDim2.new(1, -44, 0, 20) })
			text(page, "Packs grow with the farthest planet you reached", MUTED, { Position = UDim2.fromOffset(304, 9), Size = UDim2.new(1, -310, 0, 16) })
			local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), ZIndex = z(page) }, page)
			new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -12, 1, -6), CellPadding = UDim2.fromOffset(16, 0), SortOrder = Enum.SortOrder.LayoutOrder }, row)
			local kit = Workshop.testKits[key]
			local perFlight = math.max(1, (Rules.performance(kit).coins or 1) * 4.6)
			local tones = { T.CARD_RARITY[2], T.CARD_RARITY[3], T.CARD_RARITY[4] }
			for size, amount in E.COIN_PACKS[far] do
				local f = new("Frame", { LayoutOrder = size, ZIndex = z(row) }, row)
				R.card(f, tones[size])
				local head = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 40),
					ZIndex = f.ZIndex + 1 }, f)
				corner(head)
				text(head, T.PACK[size], nil, { Size = UDim2.fromScale(1, 1) }, Enum.TextXAlignment.Center)
				coinPile(f, ({ { 3 }, { 3, 2, 1 }, { 5, 4, 3, 2, 1 } })[size])
				text(f, style.fmt(amount), nil, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.new(0.9, 0, 0.12, 0) }, Enum.TextXAlignment.Center)
				text(f, ("≈ %d %s FLIGHTS"):format(math.max(1, math.round(amount / perFlight)), T.planet(key)), MUTED,
					{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.73), Size = UDim2.new(0.9, 0, 0, 16) }, Enum.TextXAlignment.Center)
				button(f, ("R$ %d"):format(E.COIN_PACK_ROBUX[size]), "robux", function() view.robux("coins", size) end, { icon = "robux", size = UDim2.new(1, -20, 0, 46),
					props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = f.ZIndex + 3 } })
				if size == #E.COIN_PACKS[far] then
					local ribbon = pill(f, "BEST VALUE", nil, UDim2.new(1, 8, 0, -8), Vector2.new(1, 0), Color3.fromHex("FF3B4E"))
					ribbon.Rotation = 12
				end
			end
		else
			list(page, 14)
			local tone = { money2 = "sun_sky", luck2 = "lime_orange", extraPad = "slate", robotSlot = "pink" }
			local glyph = { money2 = "coins", luck2 = "clover", extraPad = "dice", robotSlot = "bot" }
			local value = { money2 = "x2", luck2 = "x2", extraPad = "+1", robotSlot = "+1" }
			for k, key in E.PASS_ORDER do
				local has = view.passes and view.passes[key]
				local f = new("Frame", { LayoutOrder = k, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 74), ZIndex = z(page) }, page)
				if has then checkMark(f, UDim2.new(0, 56, 0.5, -18)).Size = UDim2.fromOffset(40, 40)
				else
					icon(f, "robux", UDim2.fromOffset(26, 26), UDim2.new(0, 18, 0.5, 0))
					text(f, tostring(E.PASS_ROBUX[key]), R.GREEN, { Position = UDim2.new(0, 34, 0.5, -14), Size = UDim2.fromOffset(80, 28) })
				end
				local b = button(f, T.PASS_NAME[key], if has then "slate" else tone[key], function() view.robux("pass", key) end,
					{ enabled = not has or Run:IsStudio(), icon = glyph[key], size = UDim2.new(1, -130, 0, 64), props = { Position = UDim2.fromOffset(124, 5) } })
				text(b, if has then "OWNED" else value[key], if has then Color3.fromHex("2FD36B") else nil,
					{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(120, 40), ZIndex = b.ZIndex + 6 }, Enum.TextXAlignment.Right)
			end
		end
	end

	------------------------------------------------------------------ U11 · BUILD ROCKET (12-07 W1, user approved; was the WORKSHOP page)
	-- Left: ALL / NOSE / TANK / ENGINE / FINS tabs and a grid of owned parts only (slot order, then tier high → low). A card is
	-- the rarity background, the art's static 3D part (RocketKit.part), the tier badge and ✓ (in the rocket) or the count; the
	-- name and numbers show in a tip (mouse over, or hold 0.35 s on touch; a tap still puts the part in).
	-- Right: the assembly bay's cyan hologram between the four slot boxes (filled: part + red X to take it out; empty: breathing
	-- cyan outline, big +, PICK A PART), the route, four numbers and BUILD ROCKET (slate until all four slots are filled).
	-- compact (phones in landscape / portrait): 4 columns, the slot boxes in one row, the route as one line of text.
	local BAY_TABS = { "all", "nose", "tank", "engine", "fins" }
	local BAY_TAB_W = { 0.18, 0.19, 0.19, 0.25, 0.19 } -- by word length, so ENGINE stays on one line in the narrow column
	local CYAN = Color3.fromHex("5BE7FF")
	local CYAN_TEXT = Color3.fromHex("8FEFFF")
	local function tipRows(slot, tier)
		if slot == "nose" then local v = E.NOSE[tier] return { { "coin", ("x%g COINS"):format(v[3]) }, { "wrench", ("DRAG %g"):format(v[2]) }, { false, ("MASS %g"):format(v[1]) } } end
		if slot == "tank" then local v = E.TANK[tier] return { { "tank", ("FUEL %g"):format(v[2]) }, { false, ("MASS %g"):format(v[1]) } } end
		if slot == "engine" then local v = E.ENGINE[tier] return { { "engine", ("THRUST %g"):format(v[2]) }, { "rocket", ("SPEED %g"):format(v[4]) }, { false, ("MASS %g"):format(v[1]) } } end
		local v = E.FINS[tier]
		return { { "star", ("PERFECT %.2fs"):format(v[3]) }, { "fins", ("STABILITY %g"):format(v[2]) }, { false, ("MASS %g"):format(v[1]) } }
	end
	-- One tip per view, in the ScreenGui (above the panel, not clipped by the grid); next to the card, flips left at the edge
	local function hideTip(view)
		if view.partTip then view.partTip.Visible = false end
		view.tipCard = nil
		hideEggTip(view) -- U5 egg tip (12-08): WorkshopView closes both through P.hideTip
	end
	P.hideTip = hideTip
	local function showTip(view, card, slot, tier, compact)
		if not card.Parent or not view.panel.Visible or (view.mode ~= "bay" and view.mode ~= "bag") then return end
		local gui = view.gui
		local tip = view.partTip
		if not tip or not tip.Parent then
			tip = new("Frame", { Name = "PartTip", BackgroundColor3 = Color3.fromHex("0B0E26"), BorderSizePixel = 0, ZIndex = 60, Visible = false }, gui)
			corner(tip, UDim.new(0, 14))
			outline(tip, 3)
			view.partTip = tip
		end
		for _, c in tip:GetChildren() do if c:IsA("GuiObject") or c:IsA("UIListLayout") or c:IsA("UIPadding") then c:Destroy() end end
		local w = if compact then 184 else 228
		local gap, rh = if compact then 3 else 4, if compact then 20 else 24
		local titleH, tierH = if compact then 20 else 24, if compact then 14 else 16
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, tip)
		new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
		label(tip, T.part(slot, tier), if compact then 17 else 20, nil, { Size = UDim2.new(1, 0, 0, titleH), LayoutOrder = 1, TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 61 })
		label(tip, ("T%d · %s"):format(tier, T.TIER[tier]), if compact then 12 else 14, R.TIER[tier][1], { Size = UDim2.new(1, 0, 0, tierH), LayoutOrder = 2,
			TextWrapped = false, ZIndex = 61 })
		new("Frame", { BackgroundColor3 = Color3.fromHex("2C3A7A"), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), LayoutOrder = 3, ZIndex = 61 }, tip)
		local rows = tipRows(slot, tier)
		for i, r in rows do
			local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rh), LayoutOrder = 3 + i, ZIndex = 61 }, tip)
			if r[1] then
				local img = R.icon(row, r[1], rh - 2)
				img.AnchorPoint, img.Position = Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0)
			end
			label(row, r[2], if compact then 13 else 15, if i == 1 then R.GREEN else nil, { Position = UDim2.fromOffset(rh + 4, 0), Size = UDim2.new(1, -(rh + 4), 1, 0),
				TextWrapped = false, ZIndex = 62 })
		end
		label(tip, T.SLOT[slot], if compact then 11 else 12, MUTED, { Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 20, TextWrapped = false, ZIndex = 61 })
		local h = 20 + titleH + tierH + 2 + #rows * rh + 14 + (3 + #rows) * gap
		tip.Size = UDim2.fromOffset(w, h)
		local screen = gui.AbsoluteSize
		local at = card.AbsolutePosition - gui.AbsolutePosition
		local x = at.X + card.AbsoluteSize.X + 8
		if x + w > screen.X - 8 then x = at.X - w - 8 end
		tip.Position = UDim2.fromOffset(math.max(8, x), math.clamp(at.Y + 6, 8, math.max(8, screen.Y - h - 8)))
		tip.Visible = true
		view.tipCard = card
	end
	-- Hover (mouse) and hold (touch) on a part card
	local function tipOn(view, card, slot, tier, compact)
		card.MouseEnter:Connect(function() showTip(view, card, slot, tier, compact) end)
		card.MouseLeave:Connect(function() if view.tipCard == card then hideTip(view) end end)
		local holding = 0
		card.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Touch then return end
			card:SetAttribute("Held", nil)
			holding += 1
			local n = holding
			task.delay(0.35, function()
				if holding == n and card.Parent then
					card:SetAttribute("Held", true)
					showTip(view, card, slot, tier, compact)
				end
			end)
		end)
		card.InputEnded:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Touch then return end
			holding += 1
			if view.tipCard == card then hideTip(view) end
		end)
	end
	-- Breathing outline (1.2 s a cycle) on an empty slot box
	local function breathe(st)
		st.Thickness, st.Transparency = 2, 0.55
		Tween:Create(st, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 4.5, Transparency = 0 }):Play()
	end
	-- Tutorial arrow (guide "tank"): a bouncing gold ▼ over the Large Fuel Tank card, then over BUILD ROCKET; in the ScreenGui
	-- so the grid does not clip it, following the target every frame until it is gone
	local function bayArrow(view, target)
		if view.bayArrow then view.bayArrow:Destroy() view.bayArrow = nil end
		if not target then return end
		local a = label(view.gui, "▼", 44, R.GOLD, { Name = "BayGuideArrow", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(60, 52), TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 58 })
		view.bayArrow = a
		local conn
		conn = Run.RenderStepped:Connect(function()
			if not a.Parent or not target.Parent or not view.panel.Visible then
				conn:Disconnect()
				if a.Parent then a:Destroy() end
				return
			end
			local at = target.AbsolutePosition - view.gui.AbsolutePosition
			a.Position = UDim2.fromOffset(at.X + target.AbsoluteSize.X / 2, at.Y + 4 - 8 * math.abs(math.sin(os.clock() * 4)))
		end)
	end
	function P.bay(view, body, w, portrait, editable)
		hideTip(view)
		-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）：portrait 分支（compact 里横屏矮屏那半要保留）
		local compact = portrait or view.gui.AbsoluteSize.Y < 520
		-- title row: rocket icon left of BUILD ROCKET (WorkshopView.render puts the title back for the other pages)
		local ti = R.icon(view.panel, "rocket", if compact then 34 else 40)
		ti.Name = "TitleIcon"
		ti.Position = UDim2.fromOffset(20, if compact then 12 else 11)
		view.panelTitle.Position = UDim2.fromOffset(if compact then 60 else 66, 10)
		local left, right = columns(body, portrait, if portrait then 0.48 elseif compact then 0.47 else 0.38)
		local canEdit = editable and view.flights.Value > 0
		-- tabs
		local tab = if table.find(BAY_TABS, view.tab) then view.tab else "all"
		local tabs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = z(left) }, left)
		local x0 = 0
		for k, key in BAY_TABS do
			local b = new("TextButton", { Name = "Tab_" .. key, Text = if key == "all" then "ALL" else T.SLOT[key], Position = UDim2.new(x0, 2, 0, 0),
				Size = UDim2.new(BAY_TAB_W[k], -4, 1, 0), ZIndex = tabs.ZIndex + 1 }, tabs)
			x0 += BAY_TAB_W[k]
			R.tab(b, tab == key)
			local tl = b:FindFirstChild("Label")
			if tl then
				tl.TextScaled, tl.TextWrapped, tl.TextSize = false, false, 13
				tl.Size = UDim2.new(1, -4, 1, 0)
				local c = tl:FindFirstChildOfClass("UITextSizeConstraint")
				if c then c:Destroy() end
			end
			tap(b, function() view.tab = key view:render() end)
		end
		-- owned parts only: slot order, then tier high → low
		local owned, total = {}, 0
		local stagedShiny = w.stagedShiny or {}
		for _, slot in SLOTS do
			local here = tab == "all" or tab == slot
			for tier = E.TIERS, 1, -1 do
				local count = w.bag[slot .. "_" .. tier] or 0
				local inBay = w.staged[slot] == tier and (stagedShiny[slot] or 0) == 0
				if tier == 1 or count > 0 or inBay then
					total += 1
					if here then table.insert(owned, { slot = slot, tier = tier, count = count, shiny = 0, inBay = inBay }) end
				end
				-- TEMPORARY (planet sets stage B, 12-11 producer; replaced by the U-G layout): shiny parts as the same cards + a text tag
				for sh = 1, E.SHINY_LEVELS do
					local n = (w.shinyBag or {})[slot .. "_" .. tier .. "_" .. sh] or 0
					local bay = w.staged[slot] == tier and stagedShiny[slot] == sh
					if n > 0 or bay then
						total += 1
						if here then table.insert(owned, { slot = slot, tier = tier, count = n, shiny = sh, inBay = bay, tag = SHINY_TAG[sh] }) end
					end
				end
			end
			-- TEMPORARY: set pieces (bag + worn), tap = wear (look) / take off; tag = set name
			local looks = {}
			for key, n in w.skins or {} do
				local s, look = string.match(key, "^(%a+)_(%a+_%d)$")
				if s == slot and n > 0 then looks[look] = n end
			end
			local worn = w.look and Workshop.parseLook(w.look[slot]) and w.look[slot]
			if worn then looks[worn] = looks[worn] or 0 end
			local sorted = {}
			for look in looks do table.insert(sorted, look) end
			table.sort(sorted)
			for _, look in sorted do
				local set, sh = Workshop.parseLook(look)
				if set then
					total += 1
					if here then
						table.insert(owned, { slot = slot, tier = setRarity(set), count = looks[look], skin = look, set = set, shiny = sh,
							inBay = worn == look, tag = setTag(set, sh) })
					end
				end
			end
		end
		text(left, ("MY PARTS · %d OWNED"):format(total), R.GOLD, { Position = UDim2.fromOffset(4, 50), Size = UDim2.new(1, -8, 0, 22) }, nil, if compact then 15 else 18)
		local grid = scroller(left, { Name = "Parts", BackgroundTransparency = 0.35, BackgroundColor3 = R.ROW, Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 1, -76) })
		corner(grid)
		cardGrid(grid, if compact then 4 else 3, 1, if compact then 6 else 8)
		local guideCard
		for i, o in owned do
			local slot, tier = o.slot, o.tier
			local c = new("TextButton", { Name = slot .. "_" .. (o.skin or (tier .. (if o.shiny > 0 then "_" .. o.shiny else ""))), Text = "", AutoButtonColor = false,
				LayoutOrder = i, ZIndex = z(grid) }, grid)
			R.card(c, tier, "own")
			local badge = new("Frame", { BackgroundColor3 = R.OUT, Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(if o.skin then 36 else 28, 20), ZIndex = c.ZIndex + 4 }, c)
			corner(badge, UDim.new(1, 0))
			label(badge, if o.skin then "SET" else "T" .. tier, 13, R.TIER[tier][1], { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = badge.ZIndex + 1 })
			model(c, "part", if o.skin then slot .. "_3_" .. o.skin else slot .. "_" .. tier, SLOT_ICON[slot], UDim2.new(0.84, 0, 0.8, 0), UDim2.new(0.5, 0, 0.5, 6), nil, { spin = false, color = view.color })
			if o.tag then
				-- TEMPORARY text tag (12-11 producer; replaced by the U-G layout)
				label(c, o.tag, 11, if o.shiny == 2 then R.GOLD elseif o.shiny == 1 then Color3.fromHex("7FE8FF") else nil, { AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, -6, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false,
					TextScaled = true, ZIndex = c.ZIndex + 5 })
			end
			if o.inBay then
				local k = checkMark(c, UDim2.new(1, -4, 0, 4))
				k.Size = UDim2.fromOffset(22, 22)
			else
				local n = new("Frame", { BackgroundColor3 = R.OUT, BackgroundTransparency = 0.2, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4),
					Size = UDim2.fromOffset(30, 20), ZIndex = c.ZIndex + 4 }, c)
				corner(n, UDim.new(1, 0))
				label(n, if tier == 1 then "x∞" else "x" .. o.count, 12, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false,
					ZIndex = n.ZIndex + 1 })
			end
			local canStage = canEdit and not o.inBay
			tap(c, function()
				if c:GetAttribute("Held") then c:SetAttribute("Held", nil) return end -- a hold showed the tip: no tap
				if o.skin then
					-- set piece: wear it, or take it off when it is the worn one
					if canEdit then hideTip(view) if o.inBay then view:command("look", slot) else view:command("look", slot .. "_" .. o.set, o.shiny) end end
				elseif canStage then hideTip(view) view:command("stage", if o.shiny > 0 then slot .. "_" .. o.shiny else slot, tier) end
			end)
			if not o.skin then tipOn(view, c, slot, tier, compact) end
			if slot == "tank" and tier == 2 then guideCard = c end
		end
		-- right: hologram + slot boxes, route, numbers, BUILD ROCKET
		local filled = 0
		for _, s in SLOTS do if w.staged[s] then filled += 1 end end
		local btnH, statH, routeH = if compact then 48 else 58, if compact then 40 else 60, if compact then 18 else 48
		local footH = if editable then btnH else 22
		-- TEMPORARY (C stage, 12-11; existing text style until the U-G layout has a set-effect spot): the set and shiny bonus
		-- the bay's rocket will fly with (the same Workshop.activeSet / shinyBonus the server applies at launch). When there is
		-- one, the hologram gives up lineH so the line sits between the route and the numbers; without one nothing moves.
		local setText
		do
			local active = Workshop.activeSet(w.look)
			local four = active and active.n >= 4 and E.SETS[active.set].four or nil
			setText = T.setLine(active and active.set, active and active.n or 0, four, E.SET_TWO,
				Workshop.shinyBonus(Workshop.rocketEq(w.staged, w.look, w.stagedShiny)))
		end
		local lineH = if setText then (if compact then 14 else 20) else 0
		local stage = new("Frame", { Name = "Stage", BackgroundColor3 = Color3.fromHex("0A0D24"), BackgroundTransparency = 0.2, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, -(footH + statH + routeH + lineH + (if compact then 12 else 24))), ZIndex = z(right) }, right)
		corner(stage, UDim.new(0, 14))
		new("UIStroke", { Thickness = 2, Color = Color3.fromHex("2C3A7A"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, stage)
		local holo = ModelView.hologram(stage, w.staged, view.color, w.look) -- planet sets: the bay look on the hologram
		if holo then
			holo.AnchorPoint, holo.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			holo.Size = if compact then UDim2.new(0.3, 0, 1, -6) else UDim2.new(0.42, 0, 1, -16)
			holo.ZIndex = stage.ZIndex + 1
		end
		local slotBox = if compact then 56 else 104
		local where = if compact then { nose = { 0, 6 }, tank = { 0, 6 + slotBox + 6 }, engine = { 1, -(6 + slotBox + 6) }, fins = { 1, -6 } }
			else { nose = { 0, 12, 0.32 }, tank = { 0, 12, 0.74 }, engine = { 1, -12, 0.32 }, fins = { 1, -12, 0.74 } }
		for _, slot in SLOTS do
			local at = where[slot]
			local b = new("TextButton", { Name = "Slot_" .. slot, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(at[1], 0.5),
				Position = UDim2.new(at[1], at[2], at[3] or 0.6, 0), Size = UDim2.fromOffset(slotBox, slotBox + (if compact then 8 else 12)), ZIndex = stage.ZIndex + 2 }, stage)
			local tier = w.staged[slot]
			if tier then
				R.card(b, tier, "own")
				-- planet sets: a slot wearing a look shows the set piece (id "tank_2_mars_1")
				local look = w.look and Workshop.parseLook(w.look[slot]) and w.look[slot]
				model(b, "part", slot .. "_" .. tier .. (if look then "_" .. look else ""), SLOT_ICON[slot], if compact then UDim2.new(1, -6, 1, -20) else UDim2.new(1, -12, 1, -50),
					UDim2.new(0.5, 0, 0, if compact then 3 else 6), Vector2.new(0.5, 0), { spin = false, color = view.color })
				if not compact then
					-- TEMPORARY tag (12-11 producer): the staged shiny level / worn set in front of the part name
					local tag = if look then setTag(Workshop.parseLook(look)) else SHINY_TAG[(w.stagedShiny or {})[slot] or 0]
					label(b, (if tag then tag .. " · " else "") .. T.part(slot, tier), 14, nil, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.new(1, -8, 0, 16),
						TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = b.ZIndex + 3 })
				end
				label(b, T.SLOT[slot], 12, if compact then nil else Color3.fromHex("D2D6E2"), { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5),
					Size = UDim2.new(1, -4, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = b.ZIndex + 3 })
				if canEdit then
					-- removable: small red X on the corner, the whole box is the tap target
					local xb = new("Frame", { BackgroundColor3 = Color3.fromHex("FF3B5C"), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4),
						Size = UDim2.fromOffset(if compact then 18 else 22, if compact then 18 else 22), ZIndex = b.ZIndex + 5 }, b)
					corner(xb, UDim.new(1, 0))
					outline(xb, 2)
					label(xb, "X", if compact then 11 else 13, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = xb.ZIndex + 1 })
					tap(b, function()
						if b:GetAttribute("Held") then b:SetAttribute("Held", nil) return end
						hideTip(view)
						view:command("stage", slot, 0)
					end)
				end
				tipOn(view, b, slot, tier, compact)
			else
				-- missing part: breathing cyan outline, big +, slot name, PICK A PART; a tap shows that slot's parts
				b.BackgroundColor3 = Color3.fromHex("10203A")
				corner(b, UDim.new(0, 14))
				breathe(new("UIStroke", { Name = "PickPulse", Color = CYAN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b))
				label(b, "+", if compact then 34 else 56, CYAN_TEXT, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then -2 else 4),
					Size = UDim2.new(1, 0, 0, if compact then 34 else 56), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = b.ZIndex + 1 })
				label(b, T.SLOT[slot], if compact then 12 else 15, nil, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -15 else -24),
					Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = b.ZIndex + 1 })
				label(b, "PICK A PART", if compact then 10 else 12, CYAN_TEXT, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -3 else -8),
					Size = UDim2.new(1, -4, 0, 13), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = b.ZIndex + 1 })
				tap(b, function() view.tab = slot view:render() end)
			end
		end
		-- numbers: the staged rocket, with basic parts standing in for empty slots (the hologram shows them faint)
		local p, reason = Workshop.preview(w.staged)
		local eq = {}
		for _, s in SLOTS do eq[s] = w.staged[s] or 1 end
		local shown = p or Workshop.preview(eq)
		local dest = shown and shown.destIndex or 0
		local routeAt = UDim2.new(0, 0, 1, -(footH + statH + routeH + lineH + (if compact then 6 else 16)))
		if not compact then
			local rb = box(right, { Name = "Route", Position = routeAt, Size = UDim2.new(1, 0, 0, routeH), BackgroundTransparency = 0.3 }, R.ROW)
			text(rb, "ROUTE", MUTED, { Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(64, routeH) }, nil, 16)
			local list2 = {}
			for k, pl in E.PLANETS do if k <= dest or T.seen(pl.key, view.maxDest) then table.insert(list2, k) end end
			local n = #list2
			local function xAt(j) return if n == 1 then 0.55 else 0.2 + (j - 1) * (0.72 / (n - 1)) end
			for j, k in list2 do
				local pl = E.PLANETS[k]
				local isDest = k == dest
				if j < n then
					new("Frame", { BackgroundColor3 = if list2[j + 1] <= dest then R.GOLD else Color3.fromHex("1A1F48"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(xAt(j), 0, 0, 18), Size = UDim2.new(xAt(j + 1) - xAt(j), 0, 0, 4), ZIndex = rb.ZIndex + 1 }, rb)
				end
				local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(xAt(j), 0, 0, 18), Size = UDim2.fromOffset(if isDest then 24 else 16, if isDest then 24 else 16),
					BackgroundColor3 = if k <= dest then PLANET_COLOR[pl.key] else Color3.fromHex("141836"), ZIndex = rb.ZIndex + 2 }, rb)
				corner(d, UDim.new(1, 0))
				outline(d, 2)
				label(rb, T.planet(pl.key) .. (if isDest and shown.lapCount then (" x%d"):format(shown.lapCount) else ""), 12, if k <= dest then nil else MUTED,
					{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(xAt(j), 0, 0, 32), Size = UDim2.fromOffset(110, 14), TextXAlignment = Enum.TextXAlignment.Center,
						TextWrapped = false, ZIndex = rb.ZIndex + 2 })
			end
		else
			local where2 = if dest > 0 then T.planet(E.PLANETS[dest].key) .. (if shown.lapCount then (" x%d LAPS"):format(shown.lapCount) else "") else "CAN'T REACH ORBIT"
			text(right, "ROUTE  ·  " .. where2, R.GOLD, { Position = routeAt + UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, routeH) }, Enum.TextXAlignment.Center, 13)
		end
		local stats = new("Frame", { Name = "Stats", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -(footH + statH + (if compact then 4 else 8))),
			Size = UDim2.new(1, 0, 0, statH), ZIndex = z(right) }, right)
		local ok = shown and shown.duration
		local cells = {
			{ "Δv", shown and T.n(math.max(shown.dv or 0, 0)) or "—" }, { "TWR", shown and ("%.2f"):format(shown.twr or 0) or "—" },
			{ "COINS", ok and ("~" .. T.n(shown.coins or 0)) or "—" }, { "TIME", ok and ("%.1fs"):format(shown.duration) or "—" },
		}
		for i, cd in cells do
			local c = box(stats, { Position = UDim2.new((i - 1) / 4, 3, 0, 0), Size = UDim2.new(1 / 4, -6, 1, 0) }, R.ROW)
			if compact then
				text(c, cd[1] .. " " .. cd[2], if i == 3 then R.GOLD else nil, { Size = UDim2.fromScale(1, 1) }, Enum.TextXAlignment.Center, 14)
			else
				text(c, cd[1], MUTED, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 16) }, Enum.TextXAlignment.Center, 13)
				text(c, cd[2], if i == 3 then R.GOLD else nil, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 28) }, Enum.TextXAlignment.Center, 24)
			end
		end
		if setText then
			text(right, setText, R.GOLD, { Name = "SetLine", Position = UDim2.new(0, 4, 1, -(footH + statH + lineH + (if compact then 5 else 10))),
				Size = UDim2.new(1, -8, 0, lineH), ZIndex = z(right) + 2 }, Enum.TextXAlignment.Center, if compact then 12 else 15)
		end
		local buildButton
		if editable then
			-- grey until all four slots are filled; a full rocket that can't fly shows why (TOO HEAVY / NEED Δv)
			local label2 = if filled < 4 or not reason then "BUILD ROCKET" else reason
			buildButton = button(right, label2, if reason then "slate" else "ember", function() view:command("assemble") end, { enabled = reason == nil, icon = "rocket",
				size = UDim2.new(1, 0, 0, btnH), props = { Name = "BuildRocket", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) } })
		else
			text(right, "Go to BUILD ROCKET to change parts · SELL shop to sell", MUTED, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 20) },
				Enum.TextXAlignment.Center, 15)
		end
		-- tutorial (guide "tank"): the Large Fuel Tank card first, then BUILD ROCKET
		if editable and w.guide == "tank" then
			local target = if w.staged.tank ~= 2 then guideCard else buildButton
			if target == guideCard and guideCard then picked(guideCard) end
			bayArrow(view, target)
		else
			bayArrow(view, nil)
		end
	end

	------------------------------------------------------------------ U12 · Catcher upgrade
	function P.upgrade(view, body, w)
		-- 12-04 simplified (user): the board's LV badge, the two catcher names, the catch bonus change, the PERFECT window, the price
		local lv, nextLv = E.BRACKET[w.level], E.BRACKET[w.level + 1]
		local name = T.CATCHER[w.level] .. (if nextLv then ("  →  LV%d %s"):format(w.level + 1, T.CATCHER[w.level + 1]) else "  ·  MAX")
		tile(body, { view = view, props = { Size = UDim2.fromScale(1, 1) }, badge = "LV" .. w.level, name = name,
			value = arrow("+" .. T.n(lv.bonus), nextLv and ("+" .. T.n(nextLv.bonus))),
			note = "PERFECT " .. ("%.2f s"):format(lv.win) .. (if nextLv then ("  →  %.2f s"):format(nextLv.win) else ""),
			cost = lv.cost, fn = function() view:command("upgrade") end, fixed = if not lv.cost then { text = "MAX", tone = "slate" } else nil })
	end

	------------------------------------------------------------------ U16 · Receipt
	-- model = {title, color, crash, rows = {{label, value}}, boosts = {{icon, text}}, total, totalLabel, note}
	function P.receipt(frame, model)
		local body = frame:FindFirstChild("Body")
		if body then body:Destroy() end
		body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 60), Size = UDim2.new(1, -40, 1, -76), ZIndex = z(frame) }, frame)
		local reveal = {}
		frame.BackgroundColor3 = if model.crash then Color3.fromHex("26142A") else R.PANEL
		if model.crash then
			icon(body, "wrench", UDim2.fromOffset(110, 110), UDim2.new(0.5, 0, 0, 62))
			text(body, model.title, RED, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 124), Size = UDim2.new(1, 0, 0, 48) }, Enum.TextXAlignment.Center)
		end
		local y = if model.crash then 184 else 0
		for k, r in model.rows do
			local f = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 32), ZIndex = z(body), Visible = false }, body)
			text(f, r[1], r.color, { Size = UDim2.new(0.62, 0, 1, -4) })
			text(f, r[2], r.valueColor or R.GOLD, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.38, 0, 1, -4) }, Enum.TextXAlignment.Right)
			table.insert(reveal, f)
			y += 36
		end
		if model.boosts and #model.boosts > 0 then
			local f = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y + 4), Size = UDim2.new(1, 0, 0, 58), ZIndex = z(body), Visible = false }, body)
			text(f, "BOOSTS", Color3.fromHex("6FD2FF"), { Size = UDim2.new(1, 0, 0, 20) })
			local chips = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 28), ZIndex = f.ZIndex }, f)
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, chips)
			for k, b in model.boosts do
				local c = pill(chips, b, nil, UDim2.new(), nil, R.ROW)
				c.LayoutOrder = k
			end
			table.insert(reveal, f)
			y += 66
		end
		-- Total box (gold outline): TOTAL / SAFETY COINS
		local tb = new("Frame", { BackgroundColor3 = Color3.fromHex("2A2412"), Position = UDim2.fromOffset(0, y + 6), Size = UDim2.new(1, 0, 0, if model.crash then 96 else 72),
			ZIndex = z(body), Visible = false }, body)
		corner(tb, UDim.new(0, 14))
		new("UIStroke", { Thickness = 3.5, Color = R.GOLD, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tb)
		if model.crash then
			text(tb, model.totalLabel, R.GOLD, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(1, -20, 0, 22) }, Enum.TextXAlignment.Center)
			icon(tb, "coins", UDim2.fromOffset(40, 40), UDim2.new(0.3, 0, 0, 62))
			text(tb, "+" .. T.n(model.total), nil, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0.3, 26, 0, 40), Size = UDim2.new(0.6, 0, 0, 44) })
		else
			text(tb, model.totalLabel, R.GOLD, { Position = UDim2.fromOffset(16, 22), Size = UDim2.fromOffset(110, 28) })
			icon(tb, "coins", UDim2.fromOffset(44, 44), UDim2.new(0.42, 0, 0.5, 0))
			text(tb, T.n(model.total), nil, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0.5, 0, 0, 48) }, Enum.TextXAlignment.Right)
		end
		table.insert(reveal, tb)
		y += (if model.crash then 96 else 72) + 12
		if model.note then
			local n = text(body, model.note, MUTED, { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 18), Visible = false })
			table.insert(reveal, n)
			y += 22
		end
		-- Bottom button (A-F1-4): CLAIM (gold) / OK (blue); both cards share one height
		if model.button then
			local b = button(body, model.button[1], model.button[2], model.onButton, { size = UDim2.fromOffset(200, 52),
				props = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Visible = false } })
			table.insert(reveal, b)
		end
		frame.Size = UDim2.fromOffset(440, math.max(y + 150, 540))
		return reveal
	end

	------------------------------------------------------------------ U19 · New planet unlocked (once, 2.5 s, screen centre)
	function P.unlock(gui, key, sub)
		local old = gui:FindFirstChild("UnlockBanner")
		if old then old:Destroy() end
		local o = new("Frame", { Name = "UnlockBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(760, 200),
			BackgroundTransparency = 1, ZIndex = 35 }, gui)
		local rays = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 35 }, o)
		for k = 1, 10 do
			local ray = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(70, 560), BackgroundColor3 = Color3.fromHex("FFE27A"), Rotation = k * 18,
				BorderSizePixel = 0, ZIndex = 35 }, rays)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.78), NumberSequenceKeypoint.new(1, 1) }) }, ray)
		end
		local planet = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 70, 0.4, 0), Size = UDim2.fromOffset(110, 110), BackgroundColor3 = PLANET_COLOR[key] or WHITE,
			ZIndex = 37 }, o)
		corner(planet, UDim.new(1, 0))
		outline(planet, 4)
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new(WHITE, Color3.fromRGB(120, 120, 120)) }, planet)
		label(o, T.planet(key) .. " UNLOCKED!", nil, R.GOLD, { Position = UDim2.fromOffset(140, 10), Size = UDim2.new(1, -150, 0, 96), TextScaled = true, TextWrapped = false, ZIndex = 38 })
		if sub then
			label(o, sub, nil, nil, { Position = UDim2.fromOffset(150, 110), Size = UDim2.new(1, -170, 0, 40), TextScaled = true, TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 38 })
		end
		local scale = new("UIScale", { Scale = 0.3 }, o)
		Tween:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local spin = Run.RenderStepped:Connect(function(dt) rays.Rotation += dt * 14 end)
		task.delay(2.5, function()
			spin:Disconnect()
			if o.Parent then o:Destroy() end
		end)
		return o
	end
	-- 12-03 galaxy discovered (art planet reveal: Jupiter and beyond appear once Mars was reached): top-of-screen notice, ~4.5 s
	function P.announce(gui, title, sub)
		-- 12-07 (user): important notices share the top gold banner (Notice:big): drop-in, gold sweep, icon pulse, rays
		return require(script.Parent:WaitForChild("Notice")).get(gui):big("galaxy", title, sub, { icon = "planet", hold = 4.5 })
	end
	-- Unlock line under the banner: new egg and the extra equip slot (Economy)
	function P.unlockText(index)
		local parts = {}
		for _, egg in E.EGGS do if egg.unlock == index then table.insert(parts, "NEW EGG") end end
		if index == E.EQUIP_BONUS_DEST then table.insert(parts, "+1 SLOT") end
		if #parts == 0 then table.insert(parts, ("%s COINS PER LAP"):format(T.n(E.PLANETS[index].base))) end
		return table.concat(parts, " · ")
	end

	return P
end
