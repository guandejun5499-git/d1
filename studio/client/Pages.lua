--[[
	Pages · A-F1 定稿页面（StarterPlayerScripts.Pages，逻辑会话，12-01）
	WorkshopView 把辅助函数传进来（require(...)(helpers)），这里按原画 A-F1-1 ~ A-F1-4 搭各页的版式，只用 UIStyle.R 控件和 logic.Text 英文。
	  roll    U1 Roll 升级（幸运 / 点位卡）+ U3 概率条 + U2 部件卡
	  sell    U4 回收站（重复件清单 + 合计 + SELL）
	  egg     U5 开蛋页（左：蛋轮播，右：这颗蛋里有）      hatch  U6 开蛋结果（全屏光芒 + 卡片 + EQUIP / OK）
	  robots  U7 机器人背包 / 装备                         shop   U9 金币包 / U10 通行证（两个页签）
	  bay/bag U11 组装舱（部位页签 + 部件卡 + 航线）       upgrade U12 支架升级牌
	  receipt U16 结算单（正常 / 坠毁 · 保底金币）         unlock U19 新星球解锁提示
	12-02：机器人和蛋用 ModelView（美术 RobotKit / EggKit 的 ViewportFrame 自转模型，未拥有是黑剪影）；部件卡仍是 R.icon 图标。
]]
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local ModelView = require(script.Parent:WaitForChild("ModelView"))

return function(H)
	local new, corner, outline, label, button = H.new, H.corner, H.outline, H.label, H.button
	local R, style, T, E = H.R, H.style, H.T, H.E
	local Workshop, Robots, Rules = H.Workshop, H.Robots, H.Rules
	local SLOTS, SLOT_ICON = H.SLOTS, H.SLOT_ICON
	local P = {}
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
			f.Activated:Connect(c.fn)
		end
		R.card(f, c.rarity, c.state)
		local bottom = if c.button then 50 else 8
		local subH = if c.sub then 18 else 0
		if c.model and c.state ~= "lock" then
			-- c.model = {kind, id}: spinning model, black silhouette while not owned ("dim")
			model(f, c.model[1], c.model[2], c.icon, UDim2.new(0.7, 0, 1, -bottom - subH - 52), UDim2.new(0.5, 0, 0, 24), Vector2.new(0.5, 0),
				{ dark = c.state == "dim" })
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
		local w, h = pile.AbsoluteSize.X, pile.AbsoluteSize.Y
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
			local width = parent.AbsoluteSize.X - 16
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

	------------------------------------------------------------------ U1 + U2 + U3 · Roll upgrades
	-- Level dots: filled = reached, hollow = still to buy; a Robux dot (green ring) when a pass adds one more step
	local function dots(parent, level, levels, robux, owned, pos)
		local f = new("Frame", { BackgroundTransparency = 1, Position = pos, Size = UDim2.fromOffset(200, 16), ZIndex = z(parent) }, parent)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }, f)
		local n = levels + (if robux then 1 else 0)
		for i = 1, n do
			local d = new("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(14, 14), BackgroundColor3 = R.GREEN, BackgroundTransparency = if i <= level or (robux and i == n and owned) then 0 else 1,
				ZIndex = f.ZIndex + 1 }, f)
			corner(d, UDim.new(1, 0))
			new("UIStroke", { Thickness = 2, Color = if robux and i == n then Color3.fromHex("2FD36B") else MUTED }, d)
		end
	end
	local function upgradeCard(view, parent, spec)
		local f = box(parent, spec.props)
		chip(f, spec.icon, 66, UDim2.new(0, 12, 0.5, -33), spec.iconBg)
		text(f, spec.name, nil, { Position = UDim2.fromOffset(92, 10), Size = UDim2.fromOffset(86, 28) })
		text(f, spec.small, MUTED, { Position = UDim2.fromOffset(180, 18), Size = UDim2.fromOffset(110, 16) })
		local v = text(f, spec.value, nil, { Position = UDim2.fromOffset(92, 40), Size = UDim2.new(1, -260, 0, 40) }, nil, 40)
		v.RichText = true
		dots(f, spec.level, spec.levels, spec.robux, spec.owned, UDim2.new(0, 92, 1, -26))
		if spec.cost then
			priceButtons(view, f, spec.cost, function() view:command(spec.op) end, UDim2.new(1, -12, 0, 10), UDim2.new(1, -144, 1, -10))
		else
			button(f, "MAX", "slate", nil, { enabled = false, size = UDim2.fromOffset(150, 44), props = { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10) } })
		end
		local has = view.passes and view.passes[spec.pass]
		button(f, if has then "OWNED" else T.PASS[spec.pass], if has then "slate" else "robux", function() view.robux("pass", spec.pass) end,
			{ enabled = not has or Run:IsStudio(), icon = not has and "robux" or nil, size = UDim2.fromOffset(124, 34),
				props = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10) } })
		return f
	end
	function P.roll(view, body, w, portrait)
		local ctx = view.ctx
		local left, right = columns(body, portrait, if portrait then 0.5 else 0.47)
		local luck, rolls = E.LUCK[w.luckLv], E.ROLLS[w.rollsLv]
		local nextLuck, nextRolls = E.LUCK[w.luckLv + 1], E.ROLLS[w.rollsLv + 1]
		local GREEN = R.GREEN:ToHex()
		upgradeCard(view, left, { props = { Size = UDim2.new(1, 0, 0.27, -6) }, icon = "clover", iconBg = Color3.fromHex("2FA34E"), name = "LUCK", small = "TOTAL LUCK",
			value = ("%gx"):format(round2(ctx.luck)) .. (if nextLuck then (' <font color="#%s">→ %gx</font>'):format(GREEN, round2(ctx.luck - luck.mult + nextLuck.mult)) else ""),
			level = w.luckLv, levels = #E.LUCK, cost = luck.cost, op = "upgradeLuck", pass = "luck2" })
		upgradeCard(view, left, { props = { Position = UDim2.new(0, 0, 0.27, 0), Size = UDim2.new(1, 0, 0.27, -6) }, icon = "dice", name = "ROLLS", small = "PADS PER PART",
			value = tostring(ctx.pads) .. (if nextRolls then (' <font color="#%s">→ %d</font>'):format(GREEN, ctx.pads - rolls.pads + nextRolls.pads) else ""),
			level = w.rollsLv, levels = #E.ROLLS, robux = true, owned = view.passes and view.passes.extraPad, cost = rolls.cost, op = "upgradeRolls", pass = "extraPad" })
		-- U3 chances: one bar per tier (bar length relative to the most likely tier) and the luck sources
		local cb = box(left, { Position = UDim2.new(0, 0, 0.54, 0), Size = UDim2.new(1, 0, 0.46, 0) }, R.PANEL)
		text(cb, "CHANCES", nil, { Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(118, 26) })
		text(cb, ("TOTAL LUCK %gx"):format(round2(ctx.luck)), R.GREEN, { Position = UDim2.fromOffset(138, 12), Size = UDim2.new(1, -190, 0, 20) })
		icon(cb, "clover", UDim2.fromOffset(28, 28), UDim2.new(1, -24, 0, 22))
		local rows = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 1, -84), ZIndex = cb.ZIndex + 1 }, cb)
		list(rows, 4)
		local top = 0
		for _, p in ctx.odds do top = math.max(top, p) end
		for i, p in ctx.odds do
			local r = new("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.2, -4), ZIndex = rows.ZIndex }, rows)
			local c = R.TIER[i][1]
			local sw = new("Frame", { BackgroundColor3 = if i == 5 then WHITE else c, Size = UDim2.new(0, 8, 0.8, 0), Position = UDim2.fromScale(0, 0.1), ZIndex = r.ZIndex + 1 }, r)
			corner(sw, UDim.new(0, 3))
			if i == 5 then new("UIGradient", { Rotation = 90, Color = R.RAINBOW }, sw) end
			text(r, T.TIER[i], c, { Position = UDim2.new(0, 16, 0, 0), Size = UDim2.new(0, 96, 1, 0) }, nil, 22)
			local track = new("Frame", { BackgroundColor3 = Color3.fromHex("1A1F48"), Position = UDim2.new(0, 118, 0.3, 0), Size = UDim2.new(1, -196, 0.4, 0), ZIndex = r.ZIndex + 1 }, r)
			corner(track, UDim.new(1, 0))
			if p > 0 then
				local fill = new("Frame", { BackgroundColor3 = c, Size = UDim2.fromScale(math.max(0.04, p / math.max(top, 1e-6)), 1), ZIndex = track.ZIndex + 1 }, track)
				corner(fill, UDim.new(1, 0))
				-- Legend: the rainbow of R (same as the legendary card stroke)
				if i == 5 then fill.BackgroundColor3 = WHITE end
				new("UIGradient", { Color = if i == 5 then R.RAINBOW else ColorSequence.new(c:Lerp(WHITE, 0.35), c) }, fill)
			end
			text(r, ("%.1f%%"):format(p * 100), if p > 0 then c else MUTED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 72, 1, 0) },
				Enum.TextXAlignment.Right, 22)
		end
		-- Luck sources (green chips): level, robots, index, potion, Robux pass
		local src = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -28, 0, 28), ZIndex = cb.ZIndex + 1 }, cb)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }, src)
		local sources = { ("LEVEL %gx"):format(luck.mult) }
		local bots = view.bots and view.bots.bonus.luck or 0
		local idx = view.indexView.data and view.indexView.data.bonus.luck or 0
		if bots > 0 then table.insert(sources, ("ROBOTS +%gx"):format(round2(bots))) end
		if idx > 0 then table.insert(sources, ("INDEX +%gx"):format(round2(idx))) end
		if ctx.potionUntil and ctx.potionUntil > os.time() then table.insert(sources, "POTION x1.5") end
		if view.passes and view.passes.luck2 then table.insert(sources, "x2 LUCK") end
		for i, s in sources do
			local c = pill(src, s, R.GREEN, UDim2.new(), nil, R.PANEL)
			c.LayoutOrder = i
			c:FindFirstChildOfClass("UIStroke").Color = Color3.fromHex("2FD36B")
		end
		-- U2: the offers, one row per part (as many cards as pads), then ROLL AGAIN
		local head = text(right, ("PARTS · %d PER PART"):format(ctx.pads), MUTED, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.fromOffset(4, 2) })
		local s = scroller(right, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -88) })
		local cols = 1
		for _, slot in SLOTS do cols = math.max(cols, #(w.offers[slot] or {})) end
		cardGrid(s, math.max(cols, 2), 1.18)
		local short, order = false, 0
		for _, slot in SLOTS do
			for k, tier in w.offers[slot] or {} do
				order += 1
				local cost = E.PRICE[slot][tier]
				local sold = w.sold[slot][k]
				local btn
				if sold then btn = { text = "IN BAG", tone = "slate", enabled = false }
				elseif tier == 1 then btn = { text = "FREE", tone = "slate", enabled = false }
				elseif cost > view.coins.Value then short = true btn = { text = style.fmt(cost), tone = "slate", icon = "coin", enabled = false }
				else btn = { text = T.n(cost), tone = "ember", icon = "coin", fn = function() view:command("buy", slot, k) end } end
				local d, dc = dvDelta(w, slot, tier)
				card(s, { order = order, rarity = tier, state = if sold then "dim" else "own", icon = SLOT_ICON[slot], title = T.part(slot, tier),
					pill = T.TIER[tier], sub = d, subColor = dc, button = btn })
			end
		end
		if order == 0 then text(s, "Press ROLL to reveal parts", MUTED, { Size = UDim2.new(1, 0, 0, 24) }) end
		local bar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 52), ZIndex = z(right) }, right)
		button(bar, "ROLL AGAIN", "ember", function() view:command("roll") end, { icon = "dice", size = UDim2.new(if short then 0.5 else 1, -6, 0, 46),
			props = { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2) } })
		if short then
			button(bar, "GET COINS", "robux", function() view:open("shop") end, { icon = "robux", size = UDim2.new(0.5, -6, 0, 46), props = { Position = UDim2.fromOffset(0, 2) } })
		end
		head.Visible = true
	end

	------------------------------------------------------------------ U4 · Recycle
	function P.sell(view, body, w)
		local s = scroller(body, { Size = UDim2.new(1, 0, 1, -84) })
		list(s, 8)
		local dupes = Workshop.duplicates(w)
		local total, order = 0, 0
		local function row(slot, tier, count, coins, sellOne)
			order += 1
			local f = box(s, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 64) })
			local c = new("Frame", { Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0, 10, 0.5, -24), ZIndex = f.ZIndex + 1 }, f)
			R.card(c, tier)
			icon(c, SLOT_ICON[slot], UDim2.fromScale(0.78, 0.78), UDim2.fromScale(0.5, 0.5))
			text(f, T.part(slot, tier), nil, { Position = UDim2.fromOffset(72, 12), Size = UDim2.new(0.5, -72, 0, 28) })
			text(f, T.TIER[tier], R.TIER[tier][1], { Position = UDim2.fromOffset(72, 40), Size = UDim2.new(0.5, -72, 0, 16) })
			text(f, "x" .. count, nil, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if sellOne then -300 else -170, 0.5, 0), Size = UDim2.fromOffset(60, 28) },
				Enum.TextXAlignment.Right)
			icon(f, "coin", UDim2.fromOffset(28, 28), UDim2.new(1, if sellOne then -262 else -140, 0.5, 0))
			text(f, T.n(coins), R.GOLD, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, if sellOne then -244 else -122, 0.5, 0), Size = UDim2.fromOffset(110, 30) })
			if sellOne then
				button(f, "SELL", "danger", sellOne, { size = UDim2.fromOffset(110, 40), props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) } })
			end
		end
		if #dupes > 0 then
			order += 1
			text(s, "DUPLICATES · sold together", MUTED, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 24) })
		end
		for _, item in dupes do
			total += item.coins
			row(item.slot, item.tier, item.count, item.coins)
		end
		if #dupes == 0 then
			order += 1
			text(s, "NO DUPES · every part you own is kept once", MUTED, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26) })
		end
		-- Single copies not in use (sold one at a time, never automatically)
		local first = true
		for _, slot in SLOTS do
			for tier = 2, E.TIERS do
				local n = Workshop.sellable(w, slot, tier)
				local dupe = 0
				for _, item in dupes do if item.slot == slot and item.tier == tier then dupe = item.count end end
				if n - dupe > 0 then
					if first then
						order += 1
						text(s, "MORE PARTS · sell one by one", MUTED, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 24) })
						first = false
					end
					local price = Workshop.sellPrice(slot, tier)
					row(slot, tier, n - dupe, price, function() view:command("sell", slot .. "_" .. tier, 1) end)
				end
			end
		end
		-- Bottom: TOTAL of the dupes and the big SELL button (sells the dupes, one of each part is kept)
		local bar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 72), ZIndex = z(body) }, body)
		text(bar, "TOTAL", MUTED, { Position = UDim2.new(0, 8, 0.5, -14), Size = UDim2.fromOffset(80, 28) })
		icon(bar, "coins", UDim2.fromOffset(44, 44), UDim2.new(0, 118, 0.5, 0))
		text(bar, T.n(total), R.GOLD, { Position = UDim2.new(0, 146, 0.5, -22), Size = UDim2.fromOffset(220, 44) })
		button(bar, "SELL", "danger", function() view:command("sellDuplicates") end, { enabled = #dupes > 0, size = UDim2.fromOffset(200, 54),
			props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0) } })
	end

	------------------------------------------------------------------ U5 · Hatch
	local function eggOpen(view, egg) return (view.maxDest or 0) >= egg.unlock end
	function P.egg(view, body, w, portrait)
		local eggs = E.EGGS
		if not view.eggIndex then
			view.eggIndex = 1
			for i, egg in eggs do if eggOpen(view, egg) then view.eggIndex = i end end
		end
		local i = math.clamp(view.eggIndex, 1, #eggs)
		local egg = eggs[i]
		local open = eggOpen(view, egg)
		local lit = view.indexView.data and view.indexView.data.index.robots or {}
		local left, right = columns(body, portrait, 0.5)
		-- Coin balance in the title bar (A-F1-2 U5), left of the close button
		local bal = box(view.panel, { Name = "HeaderCoins", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 14), Size = UDim2.fromOffset(170, 36) }, R.PANEL)
		icon(bal, "coins", UDim2.fromOffset(30, 30), UDim2.fromOffset(22, 18))
		text(bal, T.n(view.coins.Value), R.GOLD, { Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -50, 0, 28) }, nil, 26)
		-- Left: name, unlock line, carousel (previous / current / next egg), page dots, HATCH 1 / HATCH 3
		text(left, T.EGG[egg.key], nil, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0.8, 0, 0, 40) }, Enum.TextXAlignment.Center)
		text(left, if open then ("UNLOCKED · %s EACH"):format(T.n(egg.price)) else ("REACH %s TO UNLOCK"):format(T.where(E.PLANETS[egg.unlock].key, view.maxDest)),
			if open then R.GREEN else RED, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.new(0.8, 0, 0, 20) }, Enum.TextXAlignment.Center)
		local stage = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 1, -150), ZIndex = z(left) }, left)
		local plat = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.75), Size = UDim2.fromScale(0.46, 0.09),
			BackgroundColor3 = Color3.fromHex("1F6BFF"), BackgroundTransparency = 0.55, ZIndex = stage.ZIndex }, stage)
		corner(plat, UDim.new(1, 0))
		new("UIStroke", { Thickness = 3, Color = Color3.fromHex("4FD8FF") }, plat)
		local big = model(stage, "egg", egg.key, "egg_" .. egg.key, UDim2.fromScale(0.5, 0.78), UDim2.fromScale(0.5, 0.52), nil, { dark = not open })
		if big:IsA("ImageLabel") then big.ImageColor3 = if open then WHITE else Color3.fromRGB(60, 64, 96) end
		if not open then icon(stage, "lock", UDim2.fromScale(0.16, 0.16), UDim2.fromScale(0.5, 0.52)) end
		for _, side in { -1, 1 } do
			local other = eggs[i + side]
			if other then
				local x = if side < 0 then 0.1 else 0.9
				local img = model(stage, "egg", other.key, "egg_" .. other.key, UDim2.fromScale(0.2, 0.34), UDim2.fromScale(x, 0.52), nil,
					{ dark = not eggOpen(view, other), spin = false })
				if img:IsA("ImageLabel") or eggOpen(view, other) then
					img.ImageColor3 = if eggOpen(view, other) then WHITE:Lerp(Color3.new(0, 0, 0), 0.35) else Color3.fromRGB(50, 54, 84)
				end
				if not eggOpen(view, other) then icon(stage, "lock", UDim2.fromScale(0.08, 0.08), UDim2.fromScale(x, 0.52)) end
				text(stage, T.EGG[other.key], MUTED, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.68), Size = UDim2.new(0.24, 0, 0, 18) }, Enum.TextXAlignment.Center)
				local arrow = new("TextButton", { Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if side < 0 then 0.25 else 0.75, 0.52),
					Size = UDim2.fromOffset(42, 42), BackgroundColor3 = WHITE, ZIndex = stage.ZIndex + 3 }, stage)
				corner(arrow, UDim.new(1, 0))
				outline(arrow, 3)
				label(arrow, if side < 0 then "<" else ">", 26, R.OUT, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = arrow.ZIndex + 1 }).TextStrokeTransparency = 1
				arrow.Activated:Connect(function() view.eggIndex = i + side view:render() end)
			end
		end
		local dotsBar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromOffset(80, 10),
			ZIndex = stage.ZIndex }, stage)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }, dotsBar)
		for k in eggs do
			local d = new("Frame", { LayoutOrder = k, Size = UDim2.fromOffset(10, 10), BackgroundColor3 = if k == i then WHITE else MUTED, ZIndex = dotsBar.ZIndex + 1 }, dotsBar)
			corner(d, UDim.new(1, 0))
		end
		local buttons = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 72), ZIndex = z(left) }, left)
		for k, n in E.HATCH_COUNTS do
			local cost = egg.price * n
			local gap = cost - view.coins.Value
			local t = if not open then ("HATCH %d"):format(n) elseif gap > 0 then ("HATCH %d · NEED %s"):format(n, style.fmt(gap)) else ("HATCH %d · %s"):format(n, style.fmt(cost))
			button(buttons, t, "ember", function() view:command("hatch", egg.key, n) end, { enabled = open and gap <= 0 and not view.busy, icon = "egg_" .. egg.key,
				size = UDim2.new(1 / #E.HATCH_COUNTS, -10, 0, 56), props = { Position = UDim2.new((k - 1) / #E.HATCH_COUNTS, 5, 0, 8) } })
		end
		if w.guide == "egg" then
			button(left, "SKIP FOR NOW", "slate", function() view:command("skipEgg") end, { size = UDim2.fromOffset(150, 32),
				props = { Position = UDim2.fromOffset(4, 4) } })
		end
		-- Right: what this egg holds (2 × 2 cards, chance top right, unknown robots as ???)
		text(right, "INSIDE THIS EGG", nil, { Position = UDim2.fromOffset(4, 2), Size = UDim2.new(0.5, 0, 0, 26) })
		text(right, "HATCH 3 = 3x the price, saves time", MUTED, { Position = UDim2.new(0.5, 4, 0, 8), Size = UDim2.new(0.5, -8, 0, 16) })
		local g = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), ZIndex = z(right) }, right)
		new("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0.5, -6), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		for rarity, o in egg.odds do
			local id = egg.key .. "_" .. rarity
			local known = lit[id]
			card(g, { order = rarity, rarity = T.CARD_RARITY[rarity], state = if known then "own" elseif open then "dim" else "lock", icon = "bot", model = { "robot", id },
				title = if known then T.robot(id) else "???", pill = T.RARITY[rarity], pct = ("%g%%"):format(o.p * 100),
				sub = ("+%s COINS%s"):format(H.percent(o.coin), o.luck > 0 and (" · +%gx LUCK"):format(o.luck) or "") })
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
		-- Best robot in the middle (and bigger)
		local sorted = table.clone(robots)
		table.sort(sorted, function(a, b)
			local ia, ib = Robots.info(a.id), Robots.info(b.id)
			if ia.rarity ~= ib.rarity then return ia.rarity > ib.rarity end
			return ia.coin > ib.coin
		end)
		local orderOf = if #sorted == 3 then { 2, 1, 3 } else { 1, 2, 3 }
		local row = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.5), ZIndex = 44 }, o)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 20), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local seen = {}
		for k, r in sorted do
			local info = Robots.info(r.id)
			local best = k == 1
			local slot = new("Frame", { LayoutOrder = orderOf[k], BackgroundTransparency = 1, Size = UDim2.fromScale(if best then 0.32 else 0.28, if best then 1 else 0.88), ZIndex = 44 }, row)
			local fresh = not before[r.id] and not seen[r.id]
			seen[r.id] = true
			local c = card(slot, { rarity = T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity], icon = "bot", model = { "robot", r.id }, title = T.robot(r.id), pill = T.RARITY[info.rarity],
				new = fresh, size = UDim2.new(1, 0, 0.84, 0) })
			c.ZIndex = 45
			text(slot, if fresh or not before[r.id] then ("+%s COINS%s"):format(H.percent(info.coin), info.luck > 0 and (" +%gx LUCK"):format(info.luck) or "")
				else "DUPLICATE · CAN SELL", if fresh or not before[r.id] then R.GREEN else MUTED,
				{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.87, 0), Size = UDim2.new(1, 0, 0, 22), ZIndex = 46 }, Enum.TextXAlignment.Center)
			local scale = new("UIScale", { Scale = 0.2 }, slot)
			Tween:Create(scale, TweenInfo.new(0.35 + 0.08 * k, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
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
	function P.robots(view, body, w, portrait)
		local bots = view.bots or { robots = {}, equipped = {}, slots = 1, bonus = { coin = 0, luck = 0 } }
		local left, right = columns(body, portrait, if portrait then 0.42 else 0.34)
		local on = {}
		for _, uid in bots.equipped do on[uid] = true end
		local repairer
		do
			local best
			for _, r in bots.robots do
				if on[r.uid] then
					local info = Robots.info(r.id)
					if not best or info.rarity > best.rarity or (info.rarity == best.rarity and info.coin > best.coin) then best, repairer = info, r.uid end
				end
			end
		end
		-- Left: equipped list, a locked slot (Robux +1) or empty slots, and the summed bonus
		text(left, ("EQUIPPED %d / %d"):format(#bots.equipped, bots.slots), nil, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 28) })
		local s = scroller(left, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -120) })
		list(s, 8)
		local order = 0
		for _, r in bots.robots do
			if on[r.uid] then
				order += 1
				local info = Robots.info(r.id)
				local f = new("TextButton", { Text = "", AutoButtonColor = false, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 92), ZIndex = z(s) }, s)
				R.card(f, T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity])
				f.Activated:Connect(function() view:command("unequip", r.uid) end)
				model(f, "robot", r.id, "bot", UDim2.fromOffset(76, 76), UDim2.new(0, 44, 0.5, 0))
				text(f, T.robot(r.id), nil, { Position = UDim2.fromOffset(84, 8), Size = UDim2.new(1, -124, 0, 28) })
				text(f, ("COINS +%s"):format(H.percent(info.coin)), R.GOLD, { Position = UDim2.fromOffset(84, 40), Size = UDim2.new(1, -94, 0, 20) })
				if info.luck > 0 then text(f, ("LUCK +%gx"):format(info.luck), R.GREEN, { Position = UDim2.fromOffset(84, 62), Size = UDim2.new(1, -94, 0, 20) }) end
				if r.uid == repairer then icon(f, "wrench", UDim2.fromOffset(30, 30), UDim2.new(1, -22, 0, 22)) end
			end
		end
		for _ = #bots.equipped + 1, bots.slots do
			order += 1
			local f = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, ZIndex = z(s) }, s)
			corner(f)
			new("UIStroke", { Thickness = 2, Color = MUTED, Transparency = 0.3 }, f)
			text(f, "EMPTY · tap a robot", MUTED, { Position = UDim2.fromOffset(16, 20), Size = UDim2.new(1, -32, 0, 24) })
		end
		-- Locked slots up to the cap of 3 (default 1 + Jupiter 1 + Robux 1): Reach Jupiter first, then the Robux pass
		local cells = bots.slots
		local function locked(fill)
			if cells >= E.EQUIP_SLOTS + 2 then return end
			cells += 1
			order += 1
			local f = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, ZIndex = z(s) }, s)
			corner(f)
			new("UIStroke", { Thickness = 2, Color = MUTED, Transparency = 0.3 }, f)
			icon(f, "lock", UDim2.fromOffset(34, 34), UDim2.new(0, 34, 0.5, 0))
			fill(f)
		end
		if (view.maxDest or 0) < E.EQUIP_BONUS_DEST then
			locked(function(f)
				text(f, "REACH " .. T.where(E.PLANETS[E.EQUIP_BONUS_DEST].key, view.maxDest), MUTED, { Position = UDim2.fromOffset(64, 22), Size = UDim2.new(1, -76, 0, 26) })
			end)
		end
		if not (view.passes and view.passes.robotSlot) then
			locked(function(f)
				button(f, T.PASS.robotSlot, "robux", function() view.robux("pass", "robotSlot") end, { icon = "robux", size = UDim2.fromOffset(150, 40),
					props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) } })
			end)
		end
		local sum = box(left, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 80) }, R.PANEL)
		icon(sum, "coins", UDim2.fromOffset(30, 30), UDim2.fromOffset(28, 22))
		text(sum, ("COINS +%s"):format(H.percent(bots.bonus.coin)), R.GOLD, { Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -60, 0, 28) })
		icon(sum, "clover", UDim2.fromOffset(28, 28), UDim2.fromOffset(28, 58))
		text(sum, ("LUCK +%gx"):format(round2(bots.bonus.luck)), R.GREEN, { Position = UDim2.fromOffset(52, 44), Size = UDim2.new(1, -60, 0, 28) })
		-- Right: egg filter tabs + EQUIP BEST, then the bag (one card per robot kind with a count badge)
		view.robotTab = view.robotTab or "all"
		local tabs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = z(right) }, right)
		local filters = { { "all", "ALL" }, { "moon", "MOON" }, { "jupiter", "JUPITER" }, { "neptune", "NEPTUNE" } }
		for k, f in filters do
			local b = new("TextButton", { Text = f[2], Position = UDim2.new((k - 1) * 0.16, 0, 0, 0), Size = UDim2.new(0.15, 0, 1, -4), ZIndex = tabs.ZIndex + 1 }, tabs)
			R.tab(b, view.robotTab == f[1])
			b.Activated:Connect(function() view.robotTab = f[1] view:render() end)
		end
		button(tabs, "EQUIP BEST", "emerald", function() view:command("equipBest") end, { enabled = #bots.robots > 0, size = UDim2.new(0.34, 0, 1, -4),
			props = { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) } })
		local g = scroller(right, { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46) })
		cardGrid(g, if portrait then 4 else 5, 1.2, 8)
		local kinds, byId = {}, {}
		for _, r in bots.robots do
			local egg = string.match(r.id, "^(%a+)_")
			if view.robotTab == "all" or egg == view.robotTab then
				if not byId[r.id] then
					byId[r.id] = { id = r.id, uids = {}, on = {} }
					table.insert(kinds, byId[r.id])
				end
				table.insert(byId[r.id].uids, r.uid)
				if on[r.uid] then table.insert(byId[r.id].on, r.uid) end
			end
		end
		table.sort(kinds, function(a, b)
			if (#a.on > 0) ~= (#b.on > 0) then return #a.on > 0 end
			local ia, ib = Robots.info(a.id), Robots.info(b.id)
			if ia.rarity ~= ib.rarity then return ia.rarity > ib.rarity end
			return ia.coin > ib.coin
		end)
		if #kinds == 0 then text(g, "No robots yet · HATCH one at the egg stand", MUTED, { Size = UDim2.new(1, 0, 0, 24) }) end
		for k, kind in kinds do
			local info = Robots.info(kind.id)
			local free
			for _, uid in kind.uids do if not on[uid] then free = uid break end end
			local fn
			if #kind.on > 0 then fn = function() view:command("unequip", kind.on[1]) end
			elseif free and #bots.equipped < bots.slots then fn = function() view:command("equip", free) end end
			local c = card(g, { order = k, rarity = T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity], icon = "bot", model = { "robot", kind.id }, title = T.robot(kind.id), check = #kind.on > 0,
				sub = ("+%s%s"):format(H.percent(info.coin), info.luck > 0 and (" +%gx"):format(info.luck) or ""), fn = fn,
				dot = view.newRobots and view.newRobots[kind.id] })
			if #kind.uids > 1 then pill(c, "x" .. #kind.uids, nil, UDim2.fromOffset(6, 6)) end
		end
		view.newRobots = nil
	end

	------------------------------------------------------------------ U9 coin packs / U10 passes
	function P.shop(view, body, w)
		view.shopTab = view.shopTab or "coins"
		local tabs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = z(body) }, body)
		for k, t in { { "coins", "COIN PACKS", "coins" }, { "passes", "PASSES", "gift" } } do
			local b = new("TextButton", { Text = t[2], Position = UDim2.fromOffset((k - 1) * 186, 0), Size = UDim2.fromOffset(176, 40), ZIndex = tabs.ZIndex + 1 }, tabs)
			R.tab(b, view.shopTab == t[1])
			b.Activated:Connect(function() view.shopTab = t[1] view:render() end)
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

	------------------------------------------------------------------ U11 · Workshop (bay) / parts bag
	function P.bay(view, body, w, portrait, editable)
		local left, right = columns(body, portrait, if portrait then 0.55 else 0.62)
		local tabs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), ZIndex = z(left) }, left)
		for k, slot in SLOTS do
			local b = new("TextButton", { Text = T.SLOT[slot] .. (if w.staged[slot] then "" else " !"), Position = UDim2.new((k - 1) * 0.25, 0, 0, 0),
				Size = UDim2.new(0.25, -8, 1, -4), ZIndex = tabs.ZIndex + 1 }, tabs)
			R.tab(b, view.tab == slot)
			b.Activated:Connect(function() view.tab = slot view:render() end)
		end
		local slot = view.tab
		local g = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, 0), ZIndex = z(left) }, left)
		local layout = cardGrid(g, 5, 1.32, 8)
		local function fitH() g.Size = UDim2.new(1, 0, 0, layout.CellSize.Y.Offset + 4) end
		fitH()
		layout:GetPropertyChangedSignal("CellSize"):Connect(fitH)
		for tier = 1, E.TIERS do
			local count = w.bag[slot .. "_" .. tier] or 0
			local has = tier == 1 or count > 0 or w.staged[slot] == tier
			local canStage = editable and view.flights.Value > 0 and w.staged[slot] ~= tier and (tier == 1 or count > 0)
			local c = card(g, { order = tier, rarity = tier, state = if has then "own" else "dim", icon = SLOT_ICON[slot], title = if has then T.part(slot, tier) else "???",
				check = w.staged[slot] == tier, fn = canStage and function() view:command("stage", slot, tier) end or nil })
			if has then pill(c, if tier == 1 then "x∞" else "x" .. count, nil, UDim2.fromOffset(6, 6)) end
		end
		local foot = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44), ZIndex = z(left) }, left)
		if editable and w.staged[slot] and view.flights.Value > 0 then
			button(foot, "TAKE OUT " .. T.SLOT[slot], "slate", function() view:command("stage", slot, 0) end, { size = UDim2.fromOffset(220, 40) })
		elseif not editable then
			text(foot, "Go to the WORKSHOP to change parts · RECYCLE to sell", MUTED, { Position = UDim2.fromOffset(4, 10), Size = UDim2.new(1, -8, 0, 20) })
		end
		-- Right: ROUTE (planet chain with the destination and laps, Δv bar with the planet marks), then ASSEMBLE
		local p, reason = Workshop.preview(w.staged)
		local rb = box(right, { Size = UDim2.new(1, 0, 1, if editable then -66 else 0) }, R.PANEL)
		text(rb, "ROUTE", nil, { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(120, 28) })
		local dest = p and p.destIndex or 0
		local chain = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 84), ZIndex = rb.ZIndex + 1 }, rb)
		local line = new("Frame", { BackgroundColor3 = Color3.fromHex("1A1F48"), Position = UDim2.new(0, 10, 0, 33), Size = UDim2.new(1, -20, 0, 4), ZIndex = chain.ZIndex }, chain)
		-- 12-03: only discovered planets (T.seen) and the staged rocket's own destination are on the chain
		local shown = {}
		for k, pl in E.PLANETS do if k <= dest or T.seen(pl.key, view.maxDest) then table.insert(shown, k) end end
		local span = math.max(1, #shown - 1)
		local reach = new("Frame", { BackgroundColor3 = R.GOLD, Size = UDim2.fromScale(math.max(0, (math.min(dest, #shown) - 1) / span), 1), ZIndex = chain.ZIndex }, line)
		reach.Visible = dest > 1
		for j, k in shown do
			local pl = E.PLANETS[k]
			local x = if #shown == 1 then 0.5 else (j - 1) / span
			local isDest = k == dest
			local size = if isDest then 40 else 22
			local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, if #shown == 1 then 0 elseif j == 1 then 10 elseif j == #shown then -10 else 0, 0, 35), Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = if k <= dest then PLANET_COLOR[pl.key] else Color3.fromHex("141836"), ZIndex = chain.ZIndex + 2 }, chain)
			corner(d, UDim.new(1, 0))
			outline(d, 2.5)
			text(chain, T.planet(pl.key), if k <= dest then nil else MUTED, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, if #shown == 1 then 0 elseif j == 1 then 10 elseif j == #shown then -10 else 0, 0, 60),
				Size = UDim2.fromOffset(66, 16) }, Enum.TextXAlignment.Center, 14)
			if isDest and p.lapCount then
				text(chain, ("x%d LAPS"):format(p.lapCount), R.GOLD, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 0, 12), Size = UDim2.fromOffset(90, 18) },
					Enum.TextXAlignment.Center)
			end
		end
		local dv = p and p.dv or 0
		text(rb, ("Δv %s"):format(T.n(math.max(dv, 0))), nil, { Position = UDim2.fromOffset(14, 150), Size = UDim2.fromOffset(200, 26) })
		local top = E.PLANETS[#E.PLANETS].dv * 1.12
		local track = new("Frame", { BackgroundColor3 = Color3.fromHex("1A1F48"), Position = UDim2.fromOffset(14, 184), Size = UDim2.new(1, -28, 0, 16), ZIndex = rb.ZIndex + 1 }, rb)
		corner(track, UDim.new(1, 0))
		local fill = new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(math.clamp(dv / top, 0, 1), 1), ZIndex = track.ZIndex + 1 }, track)
		corner(fill, UDim.new(1, 0))
		new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("4FD8FF"), Color3.fromHex("A45CFF")) }, fill)
		for k, pl in E.PLANETS do
			if k > dest and not T.seen(pl.key, view.maxDest) then continue end
			new("Frame", { BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(pl.dv / top, 0.5), Size = UDim2.fromOffset(2, 24), ZIndex = track.ZIndex + 2,
				BorderSizePixel = 0 }, track)
		end
		local info = if p and p.duration then ("TWR %.2f · %s COINS · %.1fs"):format(p.twr, T.n(p.coins or 0), p.duration) else (reason or "")
		text(rb, info, if p and p.duration then MUTED else RED, { Position = UDim2.fromOffset(14, 212), Size = UDim2.new(1, -28, 0, 18) })
		if editable then
			button(right, reason or "ASSEMBLE", if reason then "slate" else "gold", function() view:command("assemble") end, { enabled = reason == nil, icon = not reason and "rocket" or nil,
				size = UDim2.new(1, 0, 0, 58), props = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) } })
		end
	end

	------------------------------------------------------------------ U12 · Catcher upgrade
	function P.upgrade(view, body, w)
		local lv, nextLv = E.BRACKET[w.level], E.BRACKET[w.level + 1]
		local head = text(body, "", nil, { Size = UDim2.new(1, 0, 0, 40) })
		head.RichText = true
		head.Text = ('<font color="#6FD2FF">L%d %s</font>'):format(w.level, T.CATCHER[w.level])
			.. (if nextLv then ('   →   <font color="#%s">L%d %s</font>'):format(R.GOLD:ToHex(), w.level + 1, T.CATCHER[w.level + 1]) else "   ·   MAX")
		local rows = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 3 * 58), ZIndex = z(body) }, body)
		list(rows, 8)
		local function compare(k, name, a, b)
			local f = box(rows, { LayoutOrder = k, Size = UDim2.new(1, 0, 0, 50) })
			text(f, name, MUTED, { Position = UDim2.fromOffset(14, 13), Size = UDim2.new(0.45, -14, 0, 24) })
			text(f, a, if b then MUTED else nil, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if b then -190 else -14, 0, 13), Size = UDim2.fromOffset(130, 24) },
				Enum.TextXAlignment.Right)
			if b then
				text(f, "→", R.GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -150, 0, 13), Size = UDim2.fromOffset(30, 24) }, Enum.TextXAlignment.Center)
				text(f, b, R.GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 13), Size = UDim2.fromOffset(130, 24) }, Enum.TextXAlignment.Right)
			end
		end
		compare(1, "BONUS", T.n(lv.bonus), nextLv and T.n(nextLv.bonus))
		compare(2, "SHARE", H.percent(lv.share), nextLv and H.percent(nextLv.share))
		compare(3, "PERFECT WINDOW", ("%.2f s"):format(lv.win), nextLv and ("%.2f s"):format(nextLv.win))
		local foot = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 54 + 3 * 58 + 12), Size = UDim2.new(1, 0, 0, 80), ZIndex = z(body) }, body)
		if lv.cost then
			priceButtons(view, foot, lv.cost, function() view:command("upgrade") end, UDim2.fromOffset(160, 4), UDim2.fromOffset(320, 48), true)
		else
			button(foot, "MAX", "slate", nil, { enabled = false, size = UDim2.fromOffset(150, 44) })
		end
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
		local old = gui:FindFirstChild("GalaxyNotice")
		if old then old:Destroy() end
		local o = box(gui, { Name = "GalaxyNotice", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -120), Size = UDim2.fromOffset(620, 92), ZIndex = 34 }, R.PANEL)
		outline(o, 3)
		o:FindFirstChildOfClass("UIStroke").Color = R.GOLD
		icon(o, "planet", UDim2.fromOffset(60, 60), UDim2.new(0, 46, 0.5, 0))
		label(o, title, nil, R.GOLD, { Position = UDim2.fromOffset(88, 8), Size = UDim2.new(1, -100, 0, 46), TextScaled = true, TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 36 })
		if sub then
			label(o, sub, nil, nil, { Position = UDim2.fromOffset(88, 54), Size = UDim2.new(1, -100, 0, 28), TextScaled = true, TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 36 })
		end
		Tween:Create(o, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 86) }):Play()
		task.delay(4.5, function()
			if not o.Parent then return end
			Tween:Create(o, TweenInfo.new(0.4), { Position = UDim2.new(0.5, 0, 0, -120) }):Play()
			task.delay(0.45, function() if o.Parent then o:Destroy() end end)
		end)
		return o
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
