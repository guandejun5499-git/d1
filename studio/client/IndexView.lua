--[[
	IndexView · M2 图鉴面板（T8，客户端；A-F1 U8 定稿，UIStyle.R，英文）
	12-04 L2：和工坊页共用 Pages.split 左右分栏。左：三类页签（ROCKETS / ROBOTS / PLANETS，红点 = 本次进游戏后新点亮、还没看过的条数）、
	机器人类别再加 REGULAR / EVENT / LIMITED 页签、卡片网格；右：本类进度、竖向进度条（25 / 50 / 75 / 100% 四个节点 + 奖励 + CLAIM → claimIndex）、
	图鉴加成合计，底部 CLAIM 主按钮。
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
local R = style.R

local H = Color3.fromHex
local PLANET_COLOR = { moon = H("AAB2C4"), mars = H("D6603E"), jupiter = H("D6A068"), saturn = H("E2C478"), uranus = H("6ED6DE"), neptune = H("486EEC") }
local MODEL_RARITY = { full = T.CARD_RARITY[2], rich = T.CARD_RARITY[4], craft = T.CARD_RARITY[3] }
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
		local c = { title = T.model(id), sub = T.MODEL_HINT[kind], rarity = MODEL_RARITY[kind], icon = "rocket", state = "own" }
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
	local S = Pages.split(self.body, portrait, { tabs = tabs, tabs2 = tabs2 })
	local grid = S.list
	local layout = new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	-- Grid columns: 4 cards a row (robot regular page: egg label column + 4 rarities), planets taller
	local eggRows = robots and self.robotTab == "regular"
	local cols = if portrait then 3 elseif eggRows then 5 else 4
	local function fit()
		local width = grid.AbsoluteSize.X / Pages.uiScale(grid)
		if width < 100 then
			width = workspace.CurrentCamera.ViewportSize.X * (if portrait then 0.96 else Pages.SPLIT_SIZE[1] * 0.6) - 60
		end
		local cell = math.max(64, math.floor((width - 8 * (cols - 1) - 20) / cols))
		layout.CellSize = UDim2.fromOffset(cell, math.floor(cell * (if tab == "planet" then 1.35 else 1.1)))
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
		local img = c.model and c.state ~= "lock" and ModelView.new(card, c.model[1], c.model[2], { dark = c.state == "dim" })
		if img then
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Position = UDim2.new(0.5, 0, 0.04, 0)
			img.Size = UDim2.fromScale(0.56, 0.56)
			img.ZIndex = 9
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
			Size = UDim2.new(1, -10, 0.2, 0), ZIndex = 10 })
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
	-- Right: count of this tab, vertical progress (25 / 50 / 75 / 100 % nodes with their reward and CLAIM), the index bonus;
	-- foot: CLAIM for the next node (only regular entries count)
	local t = data.tabs[tab]
	local states = {}
	for i in E.INDEX_BAR do states[i] = if i <= t.claimed then "done" elseif i == t.claimed + 1 and t.reached >= i then "ready" else "lock" end
	local d = S.detail
	local book = R.icon(d, "book", 44)
	book.Position = UDim2.fromOffset(0, 2)
	self.count = label(d, ("%d / %d"):format(t.count, t.total), 30, nil, { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
	label(d, T.TAB[tab] .. " FOUND", 15, style.muted, { Position = UDim2.fromOffset(54, 34), Size = UDim2.new(1, -54, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
	local TOP, SPAN = 0.2, 0.62
	local track = new("Frame", { Name = "Track", BackgroundColor3 = Color3.fromHex("1A1F48"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0, 24, TOP, 0), Size = UDim2.new(0, 14, SPAN, 0), ZIndex = 8 }, d)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	new("UIStroke", { Thickness = 3, Color = R.OUT }, track)
	local f = math.clamp(t.count / t.total, 0, 1)
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, f), Visible = f > 0, ZIndex = 9 }, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("56E0FF"), Color3.fromHex("7C58FF")) }, fill)
	self.progress = { nodes = {} }
	for i, node in E.INDEX_BAR do
		local st = states[i]
		local size = if st == "ready" then 44 else 34
		local nd = new("Frame", { Name = "Node" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, node.at), Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1, ZIndex = 11 }, track)
		local img = R.icon(nd, "gift")
		img.Size = UDim2.fromScale(1, 1)
		img.ZIndex = 11
		img.ImageTransparency = if st == "lock" then 0.5 else 0
		self.progress.nodes[i] = { frame = nd, img = img }
		local y = UDim2.new(0, 0, TOP + SPAN * node.at, -13)
		local muted = if st == "lock" then style.muted else nil
		label(d, ("%d%%"):format(math.round(node.at * 100)), 20, muted, { Position = y + UDim2.fromOffset(52, 0), Size = UDim2.fromOffset(54, 26),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
		local reward = ("+%d%% COINS%s"):format(math.round(node.coin * 100), node.luck and (" +%gx LUCK"):format(node.luck) or "")
		local r = label(d, reward, 16, if st == "lock" then style.muted else R.GOLD, { Position = y + UDim2.fromOffset(108, 2), Size = UDim2.new(1, -108 - 92, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
		new("UITextSizeConstraint", { MaxTextSize = 18 }, r)
		if st == "ready" then
			local claim = new("TextButton", { Text = "CLAIM", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, TOP + SPAN * node.at, -15), Size = UDim2.fromOffset(84, 30),
				ZIndex = 12 }, d)
			R.button(claim, "gold", { maxText = 16 })
			Pages.tap(claim, function() self:claim(i) end)
			local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 10, 1, 10), Position = UDim2.fromOffset(-5, -5), ZIndex = 20 }, nd)
			hit.Activated:Connect(function() self:claim(i) end)
		elseif st == "done" then
			label(d, "✓", 22, R.GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -30, TOP + SPAN * node.at, -13), Size = UDim2.fromOffset(26, 26),
				TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8 })
		end
	end
	self.summary = label(d, ("INDEX BONUS +%d%% COINS%s"):format(math.round(data.bonus.coin * 100), data.bonus.luck > 0 and (" +%gx LUCK"):format(data.bonus.luck) or ""), 18, R.GREEN,
		{ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
	local nxt = t.claimed + 1
	local nextNode = E.INDEX_BAR[nxt]
	local main = new("TextButton", { Text = if not nextNode then "ALL CLAIMED" elseif states[nxt] == "ready" then ("CLAIM +%d%% COINS"):format(math.round(nextNode.coin * 100))
		else ("NEXT AT %d%%"):format(math.round(nextNode.at * 100)), Size = UDim2.fromScale(1, 1), ZIndex = 9 }, S.foot)
	R.button(main, if nextNode and states[nxt] == "ready" then "gold" else "slate", { maxText = 24 })
	if nextNode and states[nxt] == "ready" then Pages.tap(main, function() self:claim(nxt) end) end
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
