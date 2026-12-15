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
local Workshop = require(shared.logic.Workshop)
-- D3 (12-13, U-G3): the rocket page is a fixed table, 9 columns (4 factory sets, then the 5 planet sets) × 3 rows
-- (normal / shiny / super) plus the limited strip (Star Kun, not counted). Laid out at 1920 × 1080 sizes and scaled to
-- the page width (phones scroll down). Cards are art's SetUI.codexCard with a still IndexRocket (eq table, 12-12);
-- tapping a card opens SetUI.detail with the 4 slots.
-- 12-14 (producer, U-G3b version B with changes): three grouped rows instead of the 9 × 3 table, FACTORY (4), PLANET SETS (5)
-- and LIMITED (Star Kun, not counted), each with its name written up the left on a tinted strip. One card per set: the
-- whole rocket on the left (always the best variant collected), three gems on the right for the variants (blue-white
-- normal, gold shiny, rainbow super). No NORMAL / SHINY / SUPER switch, no split columns. Progress: the foot bar on PC,
-- one line right of the title on short screens (height < 520, A06 landscape). Laid out at these sizes and scaled to fit.
local SetUI = shared:FindFirstChild("SetUI") and require(shared.SetUI)
local CODEX = { cw = 200, ch = 196, gem = 52, gap = 12, cols = 5, label = 34, pad = 8, band = 208, bandGap = 10 }
CODEX.w = CODEX.label + CODEX.pad + CODEX.cols * CODEX.cw + (CODEX.cols - 1) * CODEX.gap + 8
CODEX.h = 3 * CODEX.band + 2 * CODEX.bandGap
local GROUP = {
	{ key = "factory", name = "FACTORY", color = H("2F8CFF") },
	{ key = "planet", name = "PLANET SETS", color = H("FF9A2E") },
	{ key = "limited", name = "LIMITED", color = H("2FD3B4") },
}
local GEM = { [0] = ColorSequence.new(H("FFFFFF"), H("7FB6FF")), ColorSequence.new(H("FFF27A"), H("FFB21F")) } -- [2] = rainbow (style.R.RAINBOW)
local VARIANT = { "shiny", "super" } -- by shiny level (0 = nil)
local VNAME = { [0] = "", " · SHINY", " · SUPER SHINY" }
local COND = { [0] = "4 PARTS", "4 SHINY", "4 SUPER" }
local COND_LONG = { [0] = "Own all 4 parts", "Own all 4 parts as SHINY", "Own all 4 parts as SUPER SHINY" }
local FACTORY_NAME = { [2] = "ADV.", [3] = "ELITE", [4] = "EPIC", [5] = "LEGEND" }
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
	-- 12-13 (总控): the panel sits in its own ScreenGui one DisplayOrder above the HUD. The HUD is ZIndexBehavior Global, so on
	-- short screens (A06 landscape, panel moved to the top edge) the STAR MAP card, the coin counter and the tile red dots drew
	-- over the panel. Same size and inset as the HUD, so positions and AbsoluteSize match (Pages.place, IndexShow).
	local layer = Instance.new("ScreenGui")
	layer.Name, layer.ResetOnSpawn, layer.DisplayOrder = "IndexLayer", false, work.gui.DisplayOrder + 1
	layer.IgnoreGuiInset, layer.ZIndexBehavior, layer.ScreenInsets = work.gui.IgnoreGuiInset, work.gui.ZIndexBehavior, work.gui.ScreenInsets
	layer.Parent = work.gui.Parent
	self.layer = layer
	local frame = new("Frame", { Name = "IndexPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Visible = false, ZIndex = 5 }, layer)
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
			counter = self.work.balance, luck = node.luck and self.summary or nil, luckText = node.luck and ("+%gx"):format(node.luck) or nil, gui = self.layer })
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
	if tab == "planet" then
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
	-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）。12-12 起按方向判断（宽 < 高才算竖屏），原来按宽 < 700 会让横屏小手机（如 iPhone 7 横屏 667 宽）走竖排；横屏矮屏的 compact 按高度判断，不受影响
	local vp = workspace.CurrentCamera.ViewportSize
	local portrait = vp.X < vp.Y
	-- Starts under the coin counter and the boost icons, same size as the workshop split pages
	-- 12-04 (L2 phone fit): Pages.place moves short screens to the top edge and scales the panel down
	Pages.place(self.frame, self.work.gui, { top = 152, width = if portrait then 0.96 else Pages.SPLIT_SIZE[1],
		share = if portrait then 0.86 else Pages.SPLIT_SIZE[2] })
	self:glow({}) -- the nodes are rebuilt below
	for _, child in self.body:GetChildren() do child:Destroy() end
	if self.header then self.header:Destroy() self.header = nil end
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
	-- h = 0: no foot bar (rocket page on short screens), the grid takes the full height
	local function place(h)
		bar.Size = UDim2.new(1, 0, 0, h)
		bar.Visible = h > 0
		S.left.Position, S.left.Size = UDim2.new(), UDim2.new(1, 0, 1, if h > 0 then -h - 8 else 0)
	end
	place(56)
	-- D3 (12-13): the rocket page is the U-G3 table (rocketPage → fit(width) returning the foot bar height), not the card grid
	-- 12-14 (U-G3b B): three grouped rows; on short screens the progress is one line right of the title instead of the bar
	local codex = if tab == "rocket" and SetUI then self:rocketPage(grid) else nil
	local function short() return codex ~= nil and self.work.gui.AbsoluteSize.Y < 520 end
	local layout = if codex then nil else new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	-- Grid columns: 6 cards a row (robot regular page: egg label column + 4 rarities), phones 4; planets taller
	local eggRows = robots and self.robotTab == "regular"
	local cols = if portrait then 4 elseif eggRows then 5 else 6
	local function fit()
		local width = grid.AbsoluteSize.X / Pages.uiScale(grid)
		if width < 100 then
			width = workspace.CurrentCamera.ViewportSize.X * (if portrait then 0.96 else Pages.SPLIT_SIZE[1]) - 60
		end
		if codex then
			local h = codex(width, grid.AbsoluteSize.Y / Pages.uiScale(grid), short())
			if short() then h = 0 end
			if self.header then self.header.Visible = h == 0 end
			if bar.Size.Y.Offset ~= h then place(h) end
			return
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
	if codex then ids = {}
	elseif robots and self.robotTab == "event" then ids = table.clone(Index.EVENT)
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
	-- 12-14 (U-G3b B): rocket page on short screens, one line right of the title: "4/27 · +3%", plus a gift button while a
	-- node can be claimed (the bar with its nodes is hidden there; the claim show then starts from this button)
	if codex then
		local head = new("Frame", { Name = "IndexHeader", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 14),
			Size = UDim2.fromOffset(320, 34), Visible = short(), ZIndex = 8 }, self.frame)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, head)
		local line = label(head, ("%d/%d · +%d%%"):format(t.count, t.total, math.round(data.bonus.coin * 100)), 24, nil, { LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextWrapped = false, ZIndex = 9 })
		local ready = t.claimed + 1
		if states[ready] == "ready" then
			local gift = new("TextButton", { Name = "Claim", Text = "", AutoButtonColor = false, LayoutOrder = 1, Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = R.GOLD, BorderSizePixel = 0, ZIndex = 9 }, head)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, gift)
			new("UIStroke", { Thickness = 3, Color = R.OUT }, gift)
			local img = R.icon(gift, "gift")
			img.AnchorPoint, img.Position, img.Size, img.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.72, 0.72), 10
			Pages.tap(gift, function() self:claim(ready) end)
			if short() then self.progress.nodes[ready] = { frame = gift, img = img } end
		end
		if short() then self.summary = line end
		self.header = head
	end
	self:glow(states)
end

-- D3: the 9 columns of the rocket table (lock = "REACH X" place name while the set cannot be had yet)
function View:rocketCols()
	local cols, maxDest = {}, self.maxDest or 0
	local locks = Workshop.tierLocks(maxDest, maxDest)
	for _, t in E.FACTORY_TIERS do
		table.insert(cols, { key = "f_" .. t, tier = t, name = FACTORY_NAME[t] or T.TIER[t], full = T.TIER[t], lock = locks[t] })
	end
	for _, set in E.SET_ORDER do
		local planet = E.SETS[set].planet
		table.insert(cols, { key = "s_" .. set, set = set, tier = E.SETS[set].grade, name = T.planet(set), full = T.planet(set),
			lock = if E.PLANET_INDEX[planet] > maxDest then T.where(planet, maxDest) else nil })
	end
	return cols
end
-- Still rocket of a card (IndexRocket eq table): factory = that tier in every slot, planet set = its pieces in every slot
-- (body tier = the set's grade, 2–5); nil when IndexRocket is missing or cannot build it
function View:codexModel(parent, col, v, state, owned)
	if not IndexRocket then return nil end
	local k = if col.set then math.clamp(tonumber(col.tier) or 5, 2, 5) else col.tier
	local eq = { nose = k, tank = k, engine = k, fins = k }
	if col.set then eq.skin = { nose = col.set, tank = col.set, engine = col.set, fins = col.set } end
	if v > 0 then eq.shiny = { nose = v, tank = v, engine = v, fins = v } end
	local ok, vp = pcall(IndexRocket.new, parent, eq, { state = state, owned = owned, color = self.work.color })
	if not ok or not vp then return nil end
	local ar = vp:FindFirstChildOfClass("UIAspectRatioConstraint")
	if ar then ar:Destroy() end
	vp.Size, vp.ZIndex = UDim2.fromScale(1, 1), parent.ZIndex
	return vp
end
-- 12-14 (U-G3b B): one card of the rocket page. ids[v + 1] = the card id of variant v (0 normal, 1 shiny, 2 super). The card
-- shows the best variant collected (or the normal one while none is); the gems on the right show which variants are
-- collected. Tapping the card opens the detail of the variant on show, tapping a gem the detail of that variant.
function View:variantCard(parent, col, ids, part, skin)
	local C = CODEX
	local box = new("Frame", { Name = col.key, BackgroundTransparency = 1, Size = UDim2.fromOffset(C.cw, C.ch), ZIndex = parent.ZIndex + 1 }, parent)
	local function stateOf(v)
		if self:lit("rocket", ids[v + 1]) then return "own" end
		return if col.lock then "lock" else "dim"
	end
	local best
	for v = 0, E.SHINY_LEVELS do if stateOf(v) == "own" then best = v end end
	local v = best or 0
	local st = stateOf(v)
	local owned = Index.cardOwned(ids[v + 1], part, skin)
	local cc = SetUI.codexCard(box, C.cw - C.gem, C.ch)
	cc.frame.Name = "Card"
	cc:set({ tier = col.tier, state = st, variant = VARIANT[v], name = if st == "lock" then "" else col.name,
		sub = if st == "lock" then "REACH " .. col.lock elseif st == "dim" then (col.cond or COND[0]) else nil })
	-- the rocket gets the card's height down to the name (codexCard's view is the top 66 %; its name font is 15.5 % of the
	-- card width, the sub line above the name only shows while not collected)
	local fs = math.max(11, math.floor((C.cw - C.gem) * 0.155))
	cc.view.Position = UDim2.fromOffset(5, 6)
	cc.view.Size = UDim2.new(1, -10, 1, -(if st == "own" then fs + 14 else 2 * fs + 20))
	if st ~= "lock" and not col.limited then self:codexModel(cc.view, col, v, if st == "own" then "lit" else "collect", owned) end
	local function open(gv)
		if col.limited then return end -- Star Kun: event only until stage E (no model, no parts), no detail yet
		self:rocketDetail(col, gv, stateOf(gv), Index.cardOwned(ids[gv + 1], part, skin))
	end
	cc.onClick = function() open(v) end
	-- gems: blue-white normal, gold shiny, rainbow super; collected = coloured dot + green tick, not yet = dim dot, locked = lock
	local gems = new("Frame", { Name = "Gems", BackgroundTransparency = 1, Position = UDim2.fromOffset(C.cw - C.gem + 6, 0), Size = UDim2.new(0, C.gem - 6, 1, 0),
		ZIndex = box.ZIndex + 1 }, box)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, gems)
	for gv = 0, E.SHINY_LEVELS do
		local gst = stateOf(gv)
		local gem = new("TextButton", { Name = "Gem" .. gv, Text = "", AutoButtonColor = false, LayoutOrder = gv, Size = UDim2.fromOffset(C.gem - 8, 26),
			BackgroundColor3 = Color3.fromHex("141836"), BorderSizePixel = 0, ZIndex = gems.ZIndex + 1 }, gems)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, gem)
		local edge = new("UIStroke", { Thickness = 2.5, Color = R.OUT, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, gem)
		if gst == "lock" then
			edge.Transparency = 0.4
			local lock = R.icon(gem, "lock")
			lock.AnchorPoint, lock.Position, lock.Size, lock.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(16, 16), gem.ZIndex + 1
			lock.ImageTransparency = 0.3
		else
			local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if gst == "own" then 0 else 0.65, BorderSizePixel = 0, ZIndex = gem.ZIndex + 1 }, gem)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			new("UIGradient", { Color = GEM[gv] or R.RAINBOW or GEM[1], Rotation = 45 }, dot)
			if gst == "own" then
				local tick = label(gem, "✓", 16, R.GREEN, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(18, 18),
					TextScaled = false, ZIndex = gem.ZIndex + 2 })
				tick.TextXAlignment = Enum.TextXAlignment.Center
				edge.Color = if gv == 1 then R.GOLD elseif gv == 2 then Color3.fromHex("FF9AD6") else Color3.fromHex("9CC8FF")
			end
		end
		self.work.pages.tap(gem, function() open(gv) end)
	end
	return box
end
-- 12-14 (U-G3b B): builds the three grouped rows in the grid; returns fit(width, height, short) → foot bar height
function View:rocketPage(grid)
	local C = CODEX
	local holder = new("Frame", { Name = "Codex", BackgroundTransparency = 1, Size = UDim2.fromOffset(C.w, C.h), ZIndex = 7 }, grid)
	local root = new("Frame", { Name = "Rows", BackgroundTransparency = 1, Size = UDim2.fromOffset(C.w, C.h), ZIndex = 7 }, holder)
	local scale = new("UIScale", {}, root)
	local part, skin = {}, {}
	if self.w then part, skin = Index.held(self.w) end
	local cols = self:rocketCols()
	local rows = { factory = {}, planet = {}, limited = {} }
	for _, col in cols do table.insert(if col.set then rows.planet else rows.factory, col) end
	table.insert(rows.limited, { key = "s_kun", name = "STAR KUN", full = "STAR KUN", tier = "limited", limited = true, cond = "EVENT",
		ids = Index.ROCKET_LIMITED })
	for g, group in GROUP do
		local y = (g - 1) * (C.band + C.bandGap)
		local band = new("Frame", { Name = group.name, BackgroundColor3 = group.color, BackgroundTransparency = 0.88, BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(C.w, C.band), ZIndex = 7 }, root)
		new("UICorner", { CornerRadius = UDim.new(0, 14) }, band)
		new("UIStroke", { Thickness = 2, Color = group.color, Transparency = 0.6 }, band)
		-- the group name up the left, on a stronger strip of the group colour
		local strip = new("Frame", { Name = "Strip", BackgroundColor3 = group.color, BackgroundTransparency = 0.6, BorderSizePixel = 0,
			Size = UDim2.new(0, C.label, 1, 0), ZIndex = 8 }, band)
		new("UICorner", { CornerRadius = UDim.new(0, 14) }, strip)
		local name = label(strip, group.name, 17, nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(C.band - 16, 24),
			Rotation = -90, TextScaled = false, ZIndex = 9 })
		name.TextXAlignment = Enum.TextXAlignment.Center
		for i, col in rows[group.key] do
			local ids = col.ids
			if not ids then
				ids = {}
				for v = 0, E.SHINY_LEVELS do ids[v + 1] = col.key .. "_" .. v end
			end
			local card = self:variantCard(band, col, ids, part, skin)
			card.Position = UDim2.fromOffset(C.label + C.pad + (i - 1) * (C.cw + C.gap), (C.band - C.ch) / 2)
		end
		if group.key == "limited" then
			-- not counted in the progress (the 27 cards are the factory and planet rows)
			local note = label(band, "EVENT ROCKETS · NOT COUNTED", 18, group.color, { AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, C.label + C.pad + C.cw + C.gap + 6, 0.5, 0), Size = UDim2.fromOffset(420, 26), TextScaled = false, ZIndex = 9 })
			note.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	-- PC: the whole page on screen (width and height), centred across. 12-14 (producer, option a): short screens (A06
	-- landscape) fit the width only and the grid scrolls down (LIMITED below the fold); fitting the height there left
	-- 40 px cards and 12 px gems
	return function(width, height, short)
		local wide = (width - 22) / C.w
		local s = math.clamp(if short then wide else math.min(wide, (height - 8) / C.h), 0.25, 1.4)
		scale.Scale = s
		holder.Size = UDim2.fromOffset(math.floor(C.w * s), math.floor(C.h * s))
		holder.Position = UDim2.fromOffset(math.max(0, math.floor((width - 22 - C.w * s) / 2)), 0)
		return math.clamp(math.floor(C.ch * s / 3.2), 46, 64)
	end
end
-- D3: card detail (SetUI.detail) over the page, scaled down to fit short screens; closes on its X or the next render
function View:rocketDetail(col, v, st, owned)
	if self.detailBox then self.detailBox:Destroy() end
	local box = new("Frame", { Name = "RocketDetail", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 470), ZIndex = 40 }, self.body)
	new("UIScale", { Scale = math.min(1, self.body.AbsoluteSize.Y / (490 * self.work.pages.uiScale(self.body))) }, box)
	local d = SetUI.detail(box)
	d:set({ tier = col.tier, state = st, variant = VARIANT[v], title = col.full .. " SET" .. VNAME[v],
		cond = if st == "lock" then "REACH " .. col.lock elseif st == "own" then "COLLECTED" else COND_LONG[v], owned = owned })
	if st ~= "lock" then self:codexModel(d.view, col, v, if st == "own" then "lit" else "collect", owned) end
	d.onClose = function() box:Destroy() if self.detailBox == box then self.detailBox = nil end end
	self.detailBox = box
end

-- Snapshot: Index.view (index, tabs, bonus), the farthest planet reached and (D3) the workshop (owned slots on rocket cards)
function View:update(view, maxDest, w)
	if not view then return end
	self.data, self.maxDest = view, maxDest or 0
	self.w = w or self.w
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
