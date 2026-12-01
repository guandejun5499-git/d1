--[[
	IndexView · M2 图鉴面板（T8，客户端；按 M2 方案 4.4 的布局，UIStyle 夜空玻璃）
	左栏三类（火箭 / 机器人 / 星球，角标 = 本次进游戏后新点亮、还没看过的条数）、机器人栏三个页签（常规 / 活动 / 限定）、
	卡片网格、底部进度条（25 / 50 / 75 / 100% 四个节点，到达后点击领取 → claimIndex）。
	卡片先用文字卡：已拥有 = 底色 + 名字；未拥有 = 「???」+ 点亮条件；未解锁 = 锁 +「飞到 X 解锁」。
	ViewportFrame 模型和剪影等美术的 U 项视觉稿（RobotKit / 星球模型到位后替换卡面）。
	数据：WorkshopView 转发快照里的 Index.view（index、tabs、bonus）；领取走 WorkshopView:command。
]]
local shared = game.ReplicatedStorage.OrbitShared
local E = require(shared.logic.Economy)
local Index = require(shared.logic.Index)
local Robots = require(shared.logic.Robots)
local style = require(shared.UIStyle)

local C = Color3.fromRGB
local PLANET_COLOR = { moon = C(170, 178, 196), mars = C(214, 96, 62), jupiter = C(214, 160, 104), saturn = C(226, 196, 120), uranus = C(110, 214, 222), neptune = C(72, 110, 236) }
local RARITY_COLOR = { C(150, 176, 210), C(70, 140, 255), C(170, 90, 255), C(255, 170, 60) }
local ROBOT_TABS = { { key = "regular", name = "常规" }, { key = "event", name = "活动" }, { key = "limited", name = "限定" } }

local View = {}
View.__index = View

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, TextColor3 = style.ink, FontFace = style.fontFace, TextScaled = true, TextWrapped = true }, parent)
	for k, v in props do t[k] = v end
	return t
end
local function button(parent, text, fn, tone)
	local b = new("TextButton", { Text = text, AutoButtonColor = true, TextScaled = true, TextWrapped = true }, parent)
	style.apply(b, tone)
	new("UITextSizeConstraint", { MaxTextSize = 18 }, b)
	b.Activated:Connect(fn)
	return b
end
local function planetName(key) return E.PLANETS[E.PLANET_INDEX[key]].name end

function View.new(work)
	local self = setmetatable({ work = work, tab = "rocket", robotTab = "regular", seen = {}, open = false }, View)
	local frame = new("Frame", { Name = "IndexPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = 5 }, work.gui)
	style.apply(frame)
	frame.BackgroundTransparency = 0.06
	self.frame = frame
	label(frame, { Text = "图鉴", Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(0.3, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, FontFace = style.heavy })
	local close = button(frame, "×", function() self:close() end)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 8)
	close.Size = UDim2.fromOffset(36, 30)
	-- Left column: three category buttons with a "new" badge
	self.tabButtons = {}
	for i, tab in Index.TABS do
		local b = button(frame, Index.TAB_NAMES[tab], function() self:show(tab) end)
		b.Position = UDim2.new(0, 10, 0, 48 + (i - 1) * 58)
		b.Size = UDim2.new(0.18, -10, 0, 50)
		local badge = label(b, { Name = "Badge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -6), Size = UDim2.fromOffset(24, 20), Visible = false })
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = style.TONES.ember[2]
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
		self.tabButtons[tab] = b
	end
	-- Robot sub tabs
	self.subBar = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.18, 6, 0, 46), Size = UDim2.new(0.82, -16, 0, 32) }, frame)
	self.subButtons = {}
	for i, sub in ROBOT_TABS do
		local b = button(self.subBar, sub.name, function() self.robotTab = sub.key self:render() end)
		b.Position = UDim2.new((i - 1) / 3, 2, 0, 0)
		b.Size = UDim2.new(1 / 3, -4, 1, 0)
		self.subButtons[sub.key] = b
	end
	-- Card grid
	local grid = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y }, frame)
	self.grid = grid
	self.layout = new("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	-- Progress bar with four nodes
	local bar = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.18, 6, 1, -8), Size = UDim2.new(0.82, -16, 0, 74) }, frame)
	self.summary = label(bar, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0.3, -6, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	new("UITextSizeConstraint", { MaxTextSize = 18 }, self.summary)
	local track = new("Frame", { BackgroundColor3 = style.edge, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.new(0.3, 0, 0, 8), Size = UDim2.new(0.7, -4, 0, 8) }, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	self.fill = new("Frame", { BackgroundColor3 = style.TONES.gold[1], BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, self.fill)
	self.nodes = {}
	for i, node in E.INDEX_BAR do
		local b = button(bar, "", function() self:claim(i) end)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.3 + 0.7 * node.at, -4 - (node.at == 1 and 34 or 0), 0, 22)
		b.Size = UDim2.fromOffset(78, 48)
		self.nodes[i] = b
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
function View:show(tab)
	self.tab = tab
	-- Opening a tab marks its lit entries as seen (badges count what was lit since then, this session only)
	local idx = self.data and self.data.index
	if idx then
		self.seen[tab] = {}
		for _, id in self:all(tab) do if self:lit(tab, id) then self.seen[tab][id] = true end end
	end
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

function View:claim(i)
	local t = self.data and self.data.tabs[self.tab]
	if not t or t.claimed ~= i - 1 or t.reached < i then return end
	self.work:command("claimIndex", self.tab)
end

-- Card text and colour: {title, sub, color, state} (state = "lit" | "dark" | "locked")
function View:card(tab, id)
	local maxDest = self.maxDest or 0
	local lit = self:lit(tab, id)
	if tab == "rocket" then
		local planet, kind = string.match(id, "^(%a+)_(%a+)$")
		local name = planetName(planet) .. " · " .. Index.MODEL_NAMES[kind]
		if lit then return name, "已点亮", PLANET_COLOR[planet], "lit" end
		if E.PLANET_INDEX[planet] > maxDest then return "???", ("飞到%s解锁"):format(planetName(planet)), nil, "locked" end
		return "???", Index.MODEL_HINTS[kind], nil, "dark"
	elseif tab == "planet" then
		if lit then return planetName(id), ("每圈基础 %d 金币"):format(E.PLANETS[E.PLANET_INDEX[id]].base), PLANET_COLOR[id], "lit" end
		return "???", ("飞到%s"):format(planetName(id)), nil, "locked"
	end
	local info = Robots.info(id)
	if info and info.kind == "regular" then
		local egg = Robots.EGG[info.egg]
		if lit then return info.name, ("金币 +%d%%%s"):format(math.round(info.coin * 100), info.luck > 0 and (" · 幸运 +%gx"):format(info.luck) or ""), RARITY_COLOR[info.rarity], "lit" end
		if maxDest < egg.unlock then return "???", ("飞到%s解锁"):format(E.PLANETS[egg.unlock].name), nil, "locked" end
		-- T9: robots of an unlocked egg can be bought directly (the card is a button)
		return "???", ("%s · %s\n或 %d R$ · 点击购买"):format(egg.name, E.RARITY_NAMES[info.rarity], E.ROBOT_ROBUX[info.rarity]), nil, "dark", true
	end
	if id == "kun" then
		if lit then return "鲲宝", "金币 +50% · 幸运 +0.5x", RARITY_COLOR[4], "lit" end
		return "???", "星鲲巡游 · 集齐 10 片鳞片", nil, "dark"
	end
	if lit then return info.name, ("金币 +%d%% · 幸运 +%gx"):format(math.round(info.coin * 100), info.luck), RARITY_COLOR[4], "lit" end
	return "???", ("Robux 限定 · %d R$ · 点击购买"):format(E.LIMITED_ROBOT.robux), nil, "dark", true
end

function View:render()
	if not self.open or not self.data then return end
	local portrait = workspace.CurrentCamera.ViewportSize.X < 650
	self.frame.Size = if portrait then UDim2.fromScale(0.96, 0.82) else UDim2.fromScale(0.7, 0.76)
	local tab, data = self.tab, self.data
	for t, b in self.tabButtons do
		style.apply(b, if t == tab then "boost" else nil)
		local n = 0
		for _, id in self:all(t) do
			if self:lit(t, id) and not (self.seen[t] and self.seen[t][id]) then n += 1 end
		end
		b.Badge.Visible = n > 0 and t ~= tab
		b.Badge.Text = tostring(n)
	end
	local robots = tab == "robot"
	self.subBar.Visible = robots
	for key, b in self.subButtons do style.apply(b, if key == self.robotTab then "boost" else nil) end
	local top = if robots then 84 else 48
	self.grid.Position = UDim2.new(0.18, 6, 0, top)
	self.grid.Size = UDim2.new(0.82, -16, 1, -top - 90)
	-- Grid columns: rockets 6 (one per planet) × 3 rows, robots 4 (rarity) × 3 rows (egg), planets 6 big cards
	local cols = if tab == "robot" then 4 else 6
	local width = self.grid.AbsoluteSize.X
	if width < 100 then width = workspace.CurrentCamera.ViewportSize.X * (if portrait then 0.96 else 0.7) * 0.82 - 16 end
	local cell = math.max(60, math.floor((width - 6 * (cols - 1) - 6) / cols))
	self.layout.CellSize = UDim2.fromOffset(cell, if tab == "planet" then math.floor(cell * 1.4) else math.floor(cell * 0.9))
	for _, child in self.grid:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	local ids
	if robots and self.robotTab == "event" then ids = table.clone(Index.EVENT)
	elseif robots and self.robotTab == "limited" then ids = table.clone(Index.LIMITED)
	else ids = Index.entries(tab) end
	for order, id in ids do
		local title, sub, color, state, buy = self:card(tab, id)
		local card = new(if buy then "TextButton" else "Frame", { LayoutOrder = order, BorderSizePixel = 0 }, self.grid)
		if buy then
			card.Text = ""
			card.Activated:Connect(function() if self.work.robux then self.work.robux("robot", id) end end)
		end
		style.apply(card)
		if color then card.BackgroundColor3 = color:Lerp(style.panel, 0.45) card.BackgroundTransparency = 0.05 end
		if state ~= "lit" then card.BackgroundTransparency = 0.35 end
		label(card, { Text = (state == "locked" and "[锁] " or "") .. title, Position = UDim2.new(0, 4, 0, 4), Size = UDim2.new(1, -8, 0.42, -4),
			TextColor3 = if state == "lit" then style.ink else style.muted, FontFace = style.heavy })
		label(card, { Text = sub, Position = UDim2.new(0, 4, 0.42, 2), Size = UDim2.new(1, -8, 0.58, -6), TextColor3 = style.muted })
	end
	-- Progress bar of the current tab (only regular entries count)
	local t = data.tabs[tab]
	self.fill.Size = UDim2.fromScale(math.clamp(t.count / t.total, 0, 1), 1)
	self.summary.Text = ("%s 已发现 %d/%d（%d%%）\n图鉴总加成 金币 +%d%%%s"):format(Index.TAB_NAMES[tab], t.count, t.total, math.floor(100 * t.count / t.total),
		math.round(data.bonus.coin * 100), data.bonus.luck > 0 and (" · 幸运 +%gx"):format(data.bonus.luck) or "")
	for i, b in self.nodes do
		local node = E.INDEX_BAR[i]
		local text = ("+%d%%%s\n%d%%"):format(math.round(node.coin * 100), node.luck and (" 幸运+%gx"):format(node.luck) or "", math.round(node.at * 100))
		if i <= t.claimed then
			style.apply(b, "emerald")
			b.Text = "✓ " .. text
		elseif i == t.claimed + 1 and t.reached >= i then
			style.apply(b, "gold")
			b.Text = "领取 " .. text
		else
			style.apply(b, nil)
			b.TextColor3 = style.muted
			b.Text = text
		end
	end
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
