--[[
	IndexView · M2 图鉴面板（T8，客户端；A-F1 U8 定稿，UIStyle.R，英文）
	左栏三类方块（ROCKETS / ROBOTS / PLANETS，红点 = 本次进游戏后新点亮、还没看过的条数）、机器人栏三个页签（REGULAR / EVENT / LIMITED）、
	稀有度卡片网格、底部进度条（R.progress，25 / 50 / 75 / 100% 四个节点，到达后点 CLAIM → claimIndex）。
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
local R = style.R

local H = Color3.fromHex
local PLANET_COLOR = { moon = H("AAB2C4"), mars = H("D6603E"), jupiter = H("D6A068"), saturn = H("E2C478"), uranus = H("6ED6DE"), neptune = H("486EEC") }
local MODEL_RARITY = { full = T.CARD_RARITY[2], rich = T.CARD_RARITY[4], craft = T.CARD_RARITY[3] }
local TAB_TILE = { rocket = { "orange", "rocket" }, robot = { "blue", "bot" }, planet = { "purple", "planet" } }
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
	p.close.Activated:Connect(function() self:close() end)
	self.frame = frame
	-- Left column: three category tiles with a red dot
	self.tabButtons = {}
	for i, tab in Index.TABS do
		local b = new("TextButton", { Name = "Tab_" .. tab, Text = "", Position = UDim2.new(0, 16, 0, 64 + (i - 1) * 104), Size = UDim2.fromOffset(84, 84), ZIndex = 7 }, frame)
		R.tile(b, TAB_TILE[tab][1], TAB_TILE[tab][2], T.TAB[tab], false)
		b.Activated:Connect(function() self:show(tab) end)
		self.tabButtons[tab] = b
	end
	-- Robot sub tabs
	self.subBar = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 120, 0, 60), Size = UDim2.new(1, -140, 0, 44), ZIndex = 6 }, frame)
	self.subButtons = {}
	for i, sub in ROBOT_TABS do
		local b = new("TextButton", { Text = sub.name, Position = UDim2.new(0, (i - 1) * 150, 0, 0), Size = UDim2.fromOffset(140, 40), ZIndex = 7 }, self.subBar)
		R.tab(b, i == 1)
		b.Activated:Connect(function() self.robotTab = sub.key self:markSeen() self:render() end)
		self.subButtons[sub.key] = b
	end
	-- Card grid
	local grid = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 6 }, frame)
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, grid)
	self.grid = grid
	self.layout = new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	-- Bottom: book + count, progress bar with four nodes (text = cumulative coin bonus), CLAIM under the ready node
	local bar = new("Frame", { BackgroundColor3 = R.ROW, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 120, 1, -14), Size = UDim2.new(1, -140, 0, 96), ZIndex = 6 }, frame)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, bar)
	local book = R.icon(bar, "book", 44)
	book.Position = UDim2.fromOffset(12, 14)
	self.count = label(bar, "0 / 0", 28, nil, { Position = UDim2.fromOffset(62, 14), Size = UDim2.fromOffset(120, 40), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
	self.summary = label(bar, "", 15, R.GREEN, { Position = UDim2.fromOffset(12, 62), Size = UDim2.fromOffset(180, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
	local nodes = {}
	for i, node in E.INDEX_BAR do nodes[i] = { f = node.at, text = ("+%d%%"):format(math.round(node.coin * 100)) } end
	local track = new("Frame", { Position = UDim2.new(0, 210, 0, 24), Size = UDim2.new(1, -250, 0, 16), ZIndex = 7 }, bar)
	self.progress = R.progress(track, nodes)
	self.nodeButtons = {}
	for i, nd in self.progress.nodes do
		local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 10, 1, 40), Position = UDim2.fromOffset(-5, -5), ZIndex = 20 }, nd.frame)
		hit.Activated:Connect(function() self:claim(i) end)
		local claim = new("TextButton", { Text = "CLAIM", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 30), Size = UDim2.fromOffset(84, 28), Visible = false, ZIndex = 21 }, nd.frame)
		R.button(claim, "gold", { maxText = 16 })
		claim.Activated:Connect(function() self:claim(i) end)
		self.nodeButtons[i] = claim
	end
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
end
function View:close()
	self.open = false
	self.frame.Visible = false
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
	local portrait = workspace.CurrentCamera.ViewportSize.X < 700
	-- Starts under the coin counter and the boost icons (same as the WorkshopView panels)
	local screen = self.work.gui.AbsoluteSize.Y
	self.frame.AnchorPoint = Vector2.new(0.5, 0)
	self.frame.Position = UDim2.new(0.5, 0, 0, 152)
	self.frame.Size = UDim2.new(if portrait then 0.96 else 0.72, 0, 0, math.min(0.8 * screen, screen - 168))
	local tab, data = self.tab, self.data
	for t, b in self.tabButtons do
		b.BackgroundTransparency = 1
		local n = 0
		for _, id in self:all(t) do
			if self:lit(t, id) and not (self.seen[t] and self.seen[t][id]) then n += 1 end
		end
		R.reddot(b, if n > 0 and t ~= tab then n else false)
		local scale = b:FindFirstChildOfClass("UIScale")
		if scale then scale.Scale = if t == tab then 1.08 else 0.92 end
	end
	local robots = tab == "robot"
	self.subBar.Visible = robots
	for key, b in self.subButtons do
		R.tab(b, key == self.robotTab)
		-- EVENT / LIMITED red dots: lit and not seen yet on that page
		local n = 0
		if key ~= "regular" and key ~= self.robotTab then
			for _, id in (if key == "event" then Index.EVENT else Index.LIMITED) do
				if self:lit("robot", id) and not (self.seen.robot and self.seen.robot[id]) then n += 1 end
			end
		end
		R.reddot(b, if n > 0 then n else false)
	end
	local top = if robots then 112 else 64
	self.grid.Position = UDim2.new(0, 120, 0, top)
	self.grid.Size = UDim2.new(1, -140, 1, -top - 120)
	-- Grid columns: rockets 6 (one per planet) × 3 rows, robots 4 (rarity) × 3 rows (egg), planets 6 tall cards
	-- Robot regular page: one row per egg with the egg in a label column on the left (A-F1-3)
	local eggRows = robots and self.robotTab == "regular"
	local cols = if tab == "robot" then 4 else 6
	if portrait then cols = if tab == "robot" then 3 else 4 end
	if eggRows and not portrait then cols = 5 end
	local width = self.grid.AbsoluteSize.X
	if width < 100 then width = workspace.CurrentCamera.ViewportSize.X * (if portrait then 0.96 else 0.72) - 160 end
	local cell = math.max(70, math.floor((width - 8 * (cols - 1) - 16) / cols))
	self.layout.CellSize = UDim2.fromOffset(cell, math.floor(cell * (if tab == "planet" then 1.35 else 1.05)))
	for _, child in self.grid:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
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
			local cell = new("Frame", { LayoutOrder = order, BackgroundTransparency = 1, ZIndex = 7 }, self.grid)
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
		local card = new("Frame", { LayoutOrder = order, ZIndex = 7 }, self.grid)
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
			buy.Activated:Connect(function() if self.work.robux then self.work.robux("robot", id) end end)
		end
	end
	-- Progress bar of the current tab (only regular entries count)
	local t = data.tabs[tab]
	self.count.Text = ("%d / %d"):format(t.count, t.total)
	self.summary.Text = ("INDEX BONUS +%d%% COINS%s"):format(math.round(data.bonus.coin * 100), data.bonus.luck > 0 and (" +%gx LUCK"):format(data.bonus.luck) or "")
	local states = {}
	for i in E.INDEX_BAR do
		states[i] = if i <= t.claimed then "done" elseif i == t.claimed + 1 and t.reached >= i then "ready" else "lock"
		self.nodeButtons[i].Visible = states[i] == "ready"
	end
	self.progress:set(t.count / t.total, states)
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
