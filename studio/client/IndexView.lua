--[[
	IndexView · M2 图鉴面板（T8，客户端；A-F1 U8 定稿，UIStyle.R，英文）
	12-04 L2：和工坊页共用 Pages.split 左右分栏。左：三类页签（ROCKETS / ROBOTS / PLANETS，红点 = 本次进游戏后新点亮、还没看过的条数）、
	机器人类别再加 REGULAR / EVENT / LIMITED 页签、卡片网格；右：本类进度、竖向进度条（25 / 50 / 75 / 100% 四个节点 + 奖励 + CLAIM → claimIndex）、
	图鉴加成合计，底部 CLAIM 主按钮。
	12-08（用户确认新版式）：去掉右栏，卡片网格占满宽度（每行 6 张，机器人 REGULAR 页 = 蛋列 + 4 张；手机竖屏 4 张），上下滚动；
	底部一行底栏（约卡高 1/3，比卡片区深）：左 书本 +「已点亮/总数」；中 横向进度条 + 25 / 50 / 75 / 100% 四个圆形礼物节点
	（未达到灰、达到金；悬停 / 点击弹奖励气泡，可领取的节点点一下就领）；右 当前图鉴加成「+3%」+ 金币图标。三个页签共用，跟页签切换。
	卡片：已拥有 = 稀有度底色 + 名字；未拥有 = 剪影「???」+ 条件（可买的机器人带 R$ 按钮，T9）；未解锁 = 锁 +「REACH X」。
	卡面先用图标，ViewportFrame 模型和剪影等美术 RobotKit / 星球模型到位后替换。
	数据：WorkshopView 转发快照里的 Index.view（index、tabs、bonus）；领取走 WorkshopView:command，购买走 work.robux。
]]
local shared = game.ReplicatedStorage.OrbitShared
local E = require(shared.logic.Economy)
local T = require(shared.logic:WaitForChild("Text"))
local Index = require(shared.logic.Index)
local Robots = require(shared.logic.Robots)
local style = require(shared.UIStyle)
local ModelView = require(script.Parent:WaitForChild("ModelView"))
-- 12-03: art F9 claim show (optional): ready glow on claimable nodes, claim burst + badge into the coin counter
local IndexShow = shared:FindFirstChild("IndexShow") and require(shared.IndexShow)
-- 12-08 v1.0 (user confirmed): art's segmented hologram rocket for the rocket cards (ModelView until it is in place)
local IndexRocket = shared:FindFirstChild("IndexRocket") and require(shared.IndexRocket)
local R = style.R

local H = Color3.fromHex
local PLANET_COLOR = { moon = H("AAB2C4"), mars = H("D6603E"), jupiter = H("D6A068"), saturn = H("E2C478"), uranus = H("6ED6DE"), neptune = H("486EEC") }
local MODEL_RARITY = { full = T.CARD_RARITY[2], rich = T.CARD_RARITY[4], craft = T.CARD_RARITY[3] }
-- 12-08 (user): rocket cards show a static rocket model like the BUILD ROCKET part cards:
-- the cheapest rocket that reaches the planet (Workshop.testKits), with a gold nose (rich) or advanced fins (craft).
-- v1.0 (IndexRocket): planet not reached = whole rocket in gray hologram + small lock; lit = full color; otherwise every
-- segment the player ever held at that tier (data.index.parts, tier 1 always) is in color, the rest cyan hologram.
local Workshop = require(shared.logic.Workshop)
local function rocketModel(planet, kind)
	local kit = table.clone(Workshop.testKits[planet] or Workshop.testKits.moon)
	if kind == "rich" then kit.nose = 3 elseif kind == "craft" then kit.fins = math.max(kit.fins, 3) end
	return ("%d_%d_%d_%d"):format(kit.nose, kit.tank, kit.engine, kit.fins)
end
local ROBOT_TABS = { { key = "regular", name = "REGULAR" }, { key = "event", name = "EVENT" }, { key = "limited", name = "LIMITED" } }

local View = {}
View.__index = View

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, text, size, color, props)
	local l = new("TextLabel", { Text = text, TextScaled = true, TextWrapped = true }, parent)
	R.text(l, size, color)
	for k, v in props or {} do l[k] = v end
	return l
end

function View.new(work)
	local self = setmetatable({ work = work, tab = "rocket", robotTab = "regular", seen = {}, open = false }, View)
	local frame = new("Frame", { Name = "IndexPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Visible = false, ZIndex = 5 }, work.gui)
	local p = R.panel(frame, "INDEX", {})
	work.pages.tap(p.close, function() self:close() end)
	self.frame = frame
	-- L2 (12-04): the page is rebuilt in render() with the shared split layout (Pages.split, same as the workshop pages)
	self.body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 1, -78), BackgroundTransparency = 1, ZIndex = 6 }, frame)
	self.progress = { nodes = {} }
	return self
end

function View:toggle()
	if self.open then self:close() else self:openPanel() end
end
function View:openPanel()
	if not self.data then return end
	self.open = true
	self.frame.Visible = true
	self:show(self.tab)
	self.work:controls() -- 12-04: hides the status line behind the panel
end
function View:close()
	self.open = false
	self.frame.Visible = false
	self:glow({})
	self.work:controls()
end
-- F9: IndexShow.ready on the nodes that can be claimed while the panel is open (stop() when claimed, locked or closed)
function View:glow(states)
	self.glows = self.glows or {}
	for i in E.INDEX_BAR do
		local on = IndexShow ~= nil and self.open and states[i] == "ready"
		if on and not self.glows[i] then
			local ok, stop = pcall(IndexShow.ready, self.progress.nodes[i].frame)
			if ok and stop then self.glows[i] = stop end
		elseif not on and self.glows[i] then
			pcall(self.glows[i])
			self.glows[i] = nil
		end
	end
end
-- F9: after the claimIndex snapshot, play the claim show on the node just claimed; false = no show (caller plays the sound)
function View:claimed()
	local i = self.pending
	self.pending = nil
	if not (IndexShow and i and self.open) then return false end
	if self.glows and self.glows[i] then pcall(self.glows[i]) self.glows[i] = nil end
	local node = E.INDEX_BAR[i]
	task.spawn(function()
		local ok, err = pcall(IndexShow.claim, { node = self.progress.nodes[i].frame, text = ("+%d%%"):format(math.round(node.coin * 100)),
			counter = self.work.balance, luck = node.luck and self.summary or nil, luckText = node.luck and ("+%gx"):format(node.luck) or nil, gui = self.work.gui })
		if not ok then warn("IndexShow", err) end
	end)
	return true
end
-- The cards of the page on screen (robots: only the open sub tab, so EVENT / LIMITED keep their own red dots)
function View:page(tab)
	if tab == "robot" and self.robotTab == "event" then return Index.EVENT end
	if tab == "robot" and self.robotTab == "limited" then return Index.LIMITED end
	return Index.entries(tab)
end
-- Opening a page marks its lit entries as seen (badges count what was lit since then, this session only)
function View:markSeen()
	if not (self.data and self.data.index) then return end
	self.seen[self.tab] = self.seen[self.tab] or {}
	for _, id in self:page(self.tab) do if self:lit(self.tab, id) then self.seen[self.tab][id] = true end end
end
function View:show(tab)
	self.tab = tab
	self:markSeen()
	self:render()
end

-- Every card of a tab (regular entries plus the robot event / limited pages)
function View:all(tab)
	local out = Index.entries(tab)
	if tab == "robot" then
		for _, id in Index.EVENT do table.insert(out, id) end
		for _, id in Index.LIMITED do table.insert(out, id) end
	end
	return out
end
function View:lit(tab, id)
	local idx = self.data.index
	local store = if tab == "rocket" then idx.rockets elseif tab == "robot" then idx.robots else idx.planets
	return store[id] == true
end

-- Entries lit since joining and not seen yet (all tabs; WorkshopView puts it on the INDEX tile)
function View:unseen()
	if not self.data then return 0 end
	local n = 0
	for _, tab in Index.TABS do
		for _, id in self:all(tab) do
			if self:lit(tab, id) and not (self.seen[tab] and self.seen[tab][id]) then n += 1 end
		end
	end
	return n
end

function View:claim(i)
	local t = self.data and self.data.tabs[self.tab]
	if not t or t.claimed ~= i - 1 or t.reached < i then return end
	self.pending = i
	self.work:command("claimIndex", self.tab)
end

-- Card data: {title, sub, rarity (R.card key), state ("own" / "dim" / "lock"), icon, color (planet), robux (price → buy button)}
function View:card(tab, id)
	local maxDest = self.maxDest or 0
	local lit = self:lit(tab, id)
	if tab == "rocket" then
		local planet, kind = string.match(id, "^(%a+)_(%a+)$")
		local c = { title = T.model(id), sub = T.MODEL_HINT[kind], rarity = MODEL_RARITY[kind], icon = "rocket", state = "own", model = { "rocket", rocketModel(planet, kind) } }
		if not lit then
			c.title = "???"
			if E.PLANET_INDEX[planet] > maxDest then c.state, c.sub = "lock", "REACH " .. T.where(planet, maxDest) else c.state = "dim" end
		end
		return c
	elseif tab == "planet" then
		local pl = E.PLANETS[E.PLANET_INDEX[id]]
		if lit then return { title = T.planet(id), sub = ("%s PER LAP"):format(T.n(pl.base)), rarity = T.CARD_RARITY[1], color = PLANET_COLOR[id], icon = "planet", state = "own" } end
		return { title = "???", sub = "REACH " .. T.planet(id), rarity = T.CARD_RARITY[1], icon = "planet", state = "lock" }
	end
	local info = Robots.info(id)
	local rarity = T.CARD_KIND[info.kind] or T.CARD_RARITY[info.rarity]
	local c = { title = T.robot(id), sub = ("+%d%% COINS%s"):format(math.round(info.coin * 100), info.luck > 0 and (" +%gx LUCK"):format(info.luck) or ""), rarity = rarity, icon = "bot", model = { "robot", id }, state = "own",
		pill = if info.kind == "limited" then "LIMITED" elseif info.kind == "event" then "EVENT" else T.RARITY[info.rarity] }
	if lit then return c end
	c.title = "???"
	if info.kind == "regular" then
		local egg = Robots.EGG[info.egg]
		if maxDest < egg.unlock then c.state, c.sub = "lock", "REACH " .. T.where(E.PLANETS[egg.unlock].key, maxDest) return c end
		c.state, c.sub, c.robux = "dim", T.EGG[info.egg], E.ROBOT_ROBUX[info.rarity]
	elseif info.kind == "event" then
		c.state, c.sub = "dim", "KUN EVENT · 10 KUN SCALES"
	else
		c.state, c.sub, c.robux = "dim", "ROBUX ONLY", E.LIMITED_ROBOT.robux
	end
	return c
end

function View:render()
	if not self.open or not self.data then return end
	local Pages = self.work.pages
	local portrait = workspace.CurrentCamera.ViewportSize.X < 700
	-- Starts under the coin counter and the boost icons, same size as the workshop split pages
	-- 12-04 (L2 phone fit): Pages.place moves short screens to the top edge and scales the panel down
	Pages.place(self.frame, self.work.gui, { top = 152, width = if portrait then 0.96 else Pages.SPLIT_SIZE[1],
		share = if portrait then 0.86 else Pages.SPLIT_SIZE[2] })
	self:glow({}) -- the nodes are rebuilt below
	for _, child in self.body:GetChildren() do child:Destroy() end
	local tab, data = self.tab, self.data
	-- Left: category tabs (red dot = lit and not seen yet), robot sub tabs, card grid
	local tabs = {}
	for k, t in Index.TABS do
		local n = 0
		for _, id in self:all(t) do
			if self:lit(t, id) and not (self.seen[t] and self.seen[t][id]) then n += 1 end
		end
		tabs[k] = { text = T.TAB[t], active = t == tab, dot = if n > 0 and t ~= tab then n else nil, fn = function() self:show(t) end }
	end
	local robots = tab == "robot"
	local tabs2
	if robots then
		tabs2 = {}
		for k, sub in ROBOT_TABS do
			-- EVENT / LIMITED red dots: lit and not seen yet on that page
			local n = 0
			if sub.key ~= "regular" and sub.key ~= self.robotTab then
				for _, id in (if sub.key == "event" then Index.EVENT else Index.LIMITED) do
					if self:lit("robot", id) and not (self.seen.robot and self.seen.robot[id]) then n += 1 end
				end
			end
			tabs2[k] = { text = sub.name, active = sub.key == self.robotTab, dot = if n > 0 then n else nil,
				fn = function() self.robotTab = sub.key self:markSeen() self:render() end }
		end
	end
	-- 12-08: the split layout without its right column; the left column (tabs + grid) takes the full width above the foot bar
	local S = Pages.split(self.body, portrait, { tabs = tabs, tabs2 = tabs2 })
	S.right.Parent:Destroy()
	local grid = S.list
	local bar = new("Frame", { Name = "IndexBar", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = R.PANEL:Lerp(Color3.new(), 0.45), BorderSizePixel = 0, ZIndex = 7 }, self.body)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, bar)
	new("UIStroke", { Thickness = 2.5, Color = R.OUT }, bar)
	local function place(h)
		bar.Size = UDim2.new(1, 0, 0, h)
		S.left.Position, S.left.Size = UDim2.new(), UDim2.new(1, 0, 1, -h - 8)
	end
	place(56)
	local layout = new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	-- Grid columns: 6 cards a row (robot regular page: egg label column + 4 rarities), phones 4; planets taller
	local eggRows = robots and self.robotTab == "regular"
	local cols = if portrait then 4 elseif eggRows then 5 else 6
	local function fit()
		local width = grid.AbsoluteSize.X / Pages.uiScale(grid)
		if width < 100 then
			width = workspace.CurrentCamera.ViewportSize.X * (if portrait then 0.96 else Pages.SPLIT_SIZE[1]) - 60
		end
		local cell = math.max(64, math.floor((width - 8 * (cols - 1) - 20) / cols))
		layout.CellSize = UDim2.fromOffset(cell, math.floor(cell * (if tab == "planet" then 1.35 else 1.1)))
		-- foot bar: about a third of a (regular) card
		local h = math.clamp(math.floor(cell * 1.1 / 3), 46, 64)
		if bar.Size.Y.Offset ~= h then place(h) end
	end
	fit()
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local ids
	if robots and self.robotTab == "event" then ids = table.clone(Index.EVENT)
	elseif robots and self.robotTab == "limited" then ids = table.clone(Index.LIMITED)
	else ids = Index.entries(tab) end
	-- 12-03: undiscovered planets are not listed on the planet tab
	if tab == "planet" then
		local seen = {}
		for _, id in ids do if T.seen(id, self.maxDest) then table.insert(seen, id) end end
		ids = seen
	end
	local order = 0
	for i, id in ids do
		local egg = eggRows and not portrait and (i - 1) % 4 == 0 and string.match(id, "^(%a+)_")
		if egg then
			order += 1
			local open = (self.maxDest or 0) >= Robots.EGG[egg].unlock
			local cell = new("Frame", { LayoutOrder = order, BackgroundTransparency = 1, ZIndex = 7 }, grid)
			local e = open and ModelView.new(cell, "egg", egg) or R.icon(cell, if open then "egg_" .. egg else "lock")
			e.AnchorPoint = Vector2.new(0.5, 0.5)
			e.Position = UDim2.fromScale(0.5, 0.42)
			e.Size = UDim2.fromScale(0.62, 0.62)
			e.ZIndex = 8
			if not e:FindFirstChildOfClass("UIAspectRatioConstraint") then new("UIAspectRatioConstraint", {}, e) end
			local l = label(cell, if T.seen(egg, self.maxDest) then T.EGG[egg] else "???", 15, if open then nil else style.muted, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.78, 0),
				Size = UDim2.new(1, 0, 0, 20), ZIndex = 8 })
			new("UITextSizeConstraint", { MaxTextSize = 16 }, l)
		end
		order += 1
		local c = self:card(tab, id)
		local card = new("Frame", { LayoutOrder = order, ZIndex = 7 }, grid)
		R.card(card, c.rarity, c.state)
		if c.pill then
			local pill = new("Frame", { BackgroundColor3 = R.OUT, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(0, 20),
				AutomaticSize = Enum.AutomaticSize.X, ZIndex = 12 }, card)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
			new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, pill)
			label(pill, c.pill, 13, nil, { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, ZIndex = 13 })
		end
		if c.color and c.state == "own" then card.RarityGrad.Color = ColorSequence.new(c.color, c.color:Lerp(R.PANEL, 0.6)) end
		-- 12-02: robots are the art's spinning model (black silhouette while not owned), the rest stay icons
		local still = c.model and c.model[1] == "rocket"
		local img
		if still and IndexRocket then
			local owned = {}
			local tiers = string.split(c.model[2], "_")
			for k, slot in E.SLOTS do
				local tier = tonumber(tiers[k]) or 1
				owned[slot] = tier <= 1 or (data.index.parts or {})[slot .. "_" .. tier] == true
			end
			local mode = if c.state == "lock" then "lock" elseif c.state == "own" then "lit" else "collect"
			img = IndexRocket.new(card, c.model[2], { state = mode, owned = owned, color = self.work.color })
			if img and c.state == "lock" then
				local lock = R.icon(card, "lock")
				lock.AnchorPoint = Vector2.new(1, 0)
				lock.Position = UDim2.new(1, -6, 0, 6)
				lock.Size = UDim2.fromOffset(22, 22)
				lock.ZIndex = 12
			end
		else
			img = c.model and c.state ~= "lock" and ModelView.new(card, c.model[1], c.model[2], { dark = c.state == "dim", spin = if still then false else nil,
				color = if still then self.work.color else nil })
		end
		if img then
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Position = UDim2.new(0.5, 0, 0.04, 0)
			img.Size = UDim2.fromScale(0.56, 0.56)
			img.ZIndex = 9
			if still and IndexRocket then
				-- 12-08 (user: too small): the rocket is tall and thin, so its viewport takes the full card width and the space
				-- above the title; without the square constraint the camera (vertical FOV) keeps the rocket undistorted
				local ar = img:FindFirstChildOfClass("UIAspectRatioConstraint")
				if ar then ar:Destroy() end
				-- (user again: bigger) IndexRocket v1.1 frames the rocket edge to edge (2 % top and bottom); the title box is
				-- flatter on rocket cards so the rocket gets the space down to it
				img.Position = UDim2.new(0.5, 0, 0.01, 0)
				img.Size = UDim2.fromScale(1, 0.75)
			end
		else
			img = R.icon(card, if c.state == "lock" then "lock" else c.icon)
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Position = UDim2.new(0.5, 0, 0.08, 0)
			img.Size = UDim2.fromScale(0.46, 0.46)
			img.ZIndex = 9
			if c.state == "dim" then img.ImageColor3 = Color3.fromRGB(40, 44, 70) end
		end
		local bottom = if c.robux then 36 else 4
		label(card, c.title, 18, if c.state == "own" then nil else style.muted, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -bottom - 18),
			Size = UDim2.new(1, -10, if still and IndexRocket then 0.13 else 0.2, 0), ZIndex = 10 })
		local sub = label(card, c.sub or "", 13, if c.state == "own" then R.GOLD else style.muted, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -bottom),
			Size = UDim2.new(1, -8, 0, 18), ZIndex = 10 })
		new("UITextSizeConstraint", { MaxTextSize = 14 }, sub)
		if c.robux then
			-- T9: buy directly (the server prompts, or simulates it in Studio)
			local buy = new("TextButton", { Text = ("R$ %d"):format(c.robux), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6),
				Size = UDim2.new(1, -14, 0, 28), ZIndex = 11 }, card)
			R.button(buy, "robux", { icon = "robux", maxText = 16 })
			Pages.tap(buy, function() if self.work.robux then self.work.robux("robot", id) end end)
		end
	end
	-- 12-08 foot bar: book + lit / total · progress track with the four gift nodes (25 / 50 / 75 / 100 %) · current index bonus
	local t = data.tabs[tab]
	local states = {}
	for i in E.INDEX_BAR do states[i] = if i <= t.claimed then "done" elseif i == t.claimed + 1 and t.reached >= i then "ready" elseif t.reached >= i then "reached" else "lock" end
	local LEFT, RIGHT = if portrait then 92 else 128, if portrait then 84 else 112
	local book = R.icon(bar, "book")
	book.AnchorPoint, book.Position, book.Size, book.ZIndex = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0), UDim2.fromScale(0.62, 0.62), 9
	self.count = label(bar, ("%d/%d"):format(t.count, t.total), 26, nil, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if portrait then 40 else 50, 0.5, 0),
		Size = UDim2.new(0, LEFT - (if portrait then 40 else 50), 0.6, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 })
	new("UITextSizeConstraint", { MaxTextSize = 28 }, self.count)
	-- right: "+3%" (green) and a coin
	local coin = R.icon(bar, "coins")
	coin.AnchorPoint, coin.Position, coin.Size, coin.ZIndex = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0), UDim2.fromScale(0.56, 0.56), 9
	self.summary = label(bar, ("+%d%%"):format(math.round(data.bonus.coin * 100)), 26, R.GREEN, { AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.new(0, RIGHT - 46, 0.6, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 })
	new("UITextSizeConstraint", { MaxTextSize = 28 }, self.summary)
	-- middle: the track (nodes sit on it at their share; 100 % at the right end)
	local mid = new("Frame", { Name = "Progress", BackgroundTransparency = 1, Position = UDim2.new(0, LEFT + 14, 0, 0), Size = UDim2.new(1, -LEFT - RIGHT - 40, 1, 0), ZIndex = 8 }, bar)
	local track = new("Frame", { Name = "Track", BackgroundColor3 = Color3.fromHex("1A1F48"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 12), ZIndex = 8 }, mid)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	new("UIStroke", { Thickness = 2.5, Color = R.OUT }, track)
	local f = math.clamp(t.count / t.total, 0, 1)
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(f, 1), Visible = f > 0, ZIndex = 9 }, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("56E0FF"), Color3.fromHex("7C58FF")) }, fill)
	-- reward bubble: not shown all the time, only on hover / tap of a gift
	local bubble = new("Frame", { Name = "Bubble", AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = R.ROW, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X, Visible = false, ZIndex = 30 }, mid)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, bubble)
	new("UIStroke", { Thickness = 2.5, Color = R.GOLD }, bubble)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, bubble)
	local bubbleText = label(bubble, "", 16, R.GOLD, { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, ZIndex = 31 })
	local shown
	local function pop(i, on)
		if not on then if shown == i then bubble.Visible, shown = false, nil end return end
		local node = E.INDEX_BAR[i]
		local reward = ("+%d%% COINS%s"):format(math.round(node.coin * 100), node.luck and (" +%gx LUCK"):format(node.luck) or "")
		bubbleText.Text = if states[i] == "ready" then reward .. " · TAP TO CLAIM" elseif states[i] == "done" then reward .. " ✓" else reward
		bubble.Position = UDim2.new(node.at, 0, 0.5, -24)
		bubble.Visible, shown = true, i
	end
	self.progress = { nodes = {} }
	for i, node in E.INDEX_BAR do
		local st = states[i]
		local on = st ~= "lock"
		local size = if st == "ready" then 42 else 36
		local nd = new("TextButton", { Name = "Node" .. i, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(if node.at >= 1 then 1 else 0.5, 0.5),
			Position = UDim2.fromScale(node.at, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = if on then R.GOLD else Color3.fromHex("4A4F6E"),
			BorderSizePixel = 0, ZIndex = 11 }, mid)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, nd)
		new("UIStroke", { Thickness = 3, Color = R.OUT }, nd)
		local img = R.icon(nd, "gift")
		img.AnchorPoint, img.Position, img.Size, img.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.72, 0.72), 12
		if not on then img.ImageColor3, img.ImageTransparency = Color3.fromRGB(150, 154, 175), 0.2 end
		if st == "done" then
			local tick = label(nd, "✓", 16, R.GREEN, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 4, 1, 4), Size = UDim2.fromOffset(16, 16), TextScaled = false, ZIndex = 13 })
			tick.TextXAlignment = Enum.TextXAlignment.Center
		end
		self.progress.nodes[i] = { frame = nd, img = img }
		nd.MouseEnter:Connect(function() pop(i, true) end)
		nd.MouseLeave:Connect(function() pop(i, false) end)
		Pages.tap(nd, function()
			if st == "ready" then self:claim(i) return end
			if shown == i then pop(i, false) else pop(i, true) end
		end)
	end
	self:glow(states)
end

-- Snapshot: Index.view (index, tabs, bonus) and the farthest planet reached
function View:update(view, maxDest)
	if not view then return end
	self.data, self.maxDest = view, maxDest or 0
	-- Badges count entries lit after joining: everything already lit at the first snapshot counts as seen
	if not self.baseline then
		self.baseline = true
		for _, tab in Index.TABS do
			self.seen[tab] = {}
			for _, id in self:all(tab) do if self:lit(tab, id) then self.seen[tab][id] = true end end
		end
	end
	if self.open then
		-- the open tab keeps everything seen
		self:show(self.tab)
	end
end
return View
