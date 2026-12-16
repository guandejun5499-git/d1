--[[
	Index · M2 图鉴（ReplicatedStorage.OrbitShared.logic.Index，T8）
	存档 data.index = { rockets = {[id] = true}, robots = {[id] = true}, planets = {[key] = true},
	                    claimed = {rocket = 0, robot = 0, planet = 0},    -- 每栏已领到第几个节点（0–4）
	                    parts = {["nose_2"] = true, ...} }                -- 12-08：拿到过的部件（档位 ≥ 2），火箭卡按段上色用，只增不减
	三栏：火箭 27（D 阶段 12-12：套装火箭卡 f_<档位>_<变体> 原厂 4 套 + s_<套装>_<变体> 星球 5 套，变体 0 原版 / 1 闪光 / 2 超级闪光；
	星鲲号 s_kun_0–2 是限定行、不计进度；12-12 以前的 18 个拼装型号 id 还留在存档里，不再计数）、机器人（常规 12 = 3 蛋 × 4 稀有度；活动 kun、限定 limited_1–3 不计进度）、
	星球 6。进度条只数常规条目，到 25 / 50 / 75 / 100% 可领节点（Economy.INDEX_BAR，加成是累计值，100% 另加幸运）。
	指令 claimIndex(tab)：领下一个已到达的节点（一次一个）。
]]
local E = require(script.Parent.Economy)
local Index = {}

Index.TABS = { "rocket", "robot", "planet" }
Index.MODELS = { "full", "rich", "craft" }
-- Display names: Text.TAB / Text.MODEL / Text.MODEL_HINT (UI is English, 12-01)
Index.EVENT = { "kun" }
Index.LIMITED = { "limited_1", "limited_2", "limited_3" }
local STORE = { rocket = "rockets", robot = "robots", planet = "planets" }

-- Regular entries of a tab, in the panel order (rockets: planet by planet, robots: egg by egg, rarity 1–4)
function Index.entries(tab)
	local out = {}
	if tab == "rocket" then
		-- D stage: panel order = row by row (original / shiny / super), factory sets then planet sets
		for v = 0, E.SHINY_LEVELS do
			for _, t in E.FACTORY_TIERS do table.insert(out, "f_" .. t .. "_" .. v) end
			for _, set in E.SET_ORDER do table.insert(out, "s_" .. set .. "_" .. v) end
		end
	elseif tab == "robot" then
		for _, egg in E.EGGS do
			for rarity in egg.odds do table.insert(out, egg.key .. "_" .. rarity) end
		end
	elseif tab == "planet" then
		for _, pl in E.PLANETS do table.insert(out, pl.key) end
	end
	return out
end

-- D stage: the star whale's limited row (not counted in the bar)
Index.ROCKET_LIMITED = { "s_kun_0", "s_kun_1", "s_kun_2" }
-- Card id → {factory tier | set, variant}: "f_3_1" → {tier = 3, v = 1}, "s_mars_0" → {set = "mars", v = 0}
function Index.rocketCard(id)
	local t, v = string.match(id, "^f_(%d)_(%d)$")
	if t then return { tier = tonumber(t), v = tonumber(v) } end
	local set
	set, v = string.match(id, "^s_(%a+)_(%d)$")
	if set and E.SETS[set] then return { set = set, v = tonumber(v) } end
	return nil
end

function Index.initialize(data)
	local idx = data.index or {}
	idx.rockets, idx.robots, idx.planets = idx.rockets or {}, idx.robots or {}, idx.planets or {}
	idx.claimed = idx.claimed or {}
	idx.parts = idx.parts or {}
	for _, tab in Index.TABS do idx.claimed[tab] = idx.claimed[tab] or 0 end
	data.index = idx
end

function Index.has(data, tab, id)
	return data.index[STORE[tab]][id] == true
end

-- 12-08 rocket cards: every part the player holds now (bag, staged, pad) is marked as seen for good ("slot_tier", tier ≥ 2).
-- Called after each successful command and when the save opens (fills in saves written before parts existed).
function Index.noteParts(data)
	local parts, w = data.index.parts, data.workshop
	if not w then return end
	for key, n in w.bag do
		if n > 0 then parts[key] = true end
	end
	-- planet sets stage B: a shiny part also counts as that part ("slot_tier_shiny" → "slot_tier")
	for key, n in w.shinyBag or {} do
		local part = string.match(key, "^(%a+_%d)_%d$")
		if part and n > 0 then parts[part] = true end
	end
	for _, set in { w.staged, w.pad } do
		for _, slot in E.SLOTS do
			local tier = set and set[slot]
			if tier and tier > 1 then parts[slot .. "_" .. tier] = true end
		end
	end
end

-- D3 (12-13): what the workshop holds now, best shiny level per "slot_tier" (parts) and per "slot_set" (set pieces);
-- shared by noteSets and the index page (which slots of a card are owned)
function Index.held(w)
	local part, skin = {}, {} -- best shiny level held per "slot_tier" / "slot_set"
	local function hold(t, key, lv)
		if lv and lv >= 0 and (t[key] == nil or lv > t[key]) then t[key] = lv end
	end
	for key, n in w.bag do
		if n > 0 then hold(part, key, 0) end
	end
	for key, n in w.shinyBag or {} do
		local p, lv = string.match(key, "^(%a+_%d)_(%d)$")
		if p and n > 0 then hold(part, p, tonumber(lv)) end
	end
	for _, pair in { { w.staged, w.stagedShiny }, { w.pad, w.padShiny } } do
		local tiers, shiny = pair[1], pair[2] or {}
		for _, slot in E.SLOTS do
			local t = tiers and tiers[slot]
			if t and t > 1 then hold(part, slot .. "_" .. t, shiny[slot] or 0) end
		end
	end
	for key, n in w.skins or {} do
		local p, lv = string.match(key, "^(%a+_%a+)_(%d)$")
		if p and n > 0 then hold(skin, p, tonumber(lv)) end
	end
	for _, look in { w.look, w.padLook } do
		for _, slot in E.SLOTS do
			local set, lv = string.match(look and look[slot] or "", "^(%a+)_(%d)$")
			if set then hold(skin, slot .. "_" .. set, tonumber(lv)) end
		end
	end
	return part, skin
end
-- 12-14 (sets plan 5.2 #4 / #7): does the player own this set piece (slot of set, any shiny level, in the bag, the bay or
-- worn by the pad rocket)? One rule for the chase chip's "owned" slot and the price card's NEW tag (NEW = not owned).
-- skin = the second table of Index.held(w), when the caller already has it.
function Index.ownsPiece(w, slot, set, skin)
	if not skin then
		local _
		_, skin = Index.held(w)
	end
	return skin[slot .. "_" .. set] ~= nil
end
-- D3: owned slots of a rocket card id for the held tables above (any slot held at the card's variant or better)
function Index.cardOwned(id, part, skin)
	local rc = Index.rocketCard(id)
	local owned = {}
	if not rc then return owned end
	for _, slot in E.SLOTS do
		local lv = if rc.tier then part[slot .. "_" .. rc.tier] else skin[slot .. "_" .. rc.set]
		owned[slot] = lv ~= nil and lv >= rc.v
	end
	return owned
end

-- D stage (12-12): set rocket cards. A card lights when all 4 slots are owned at its variant or better: factory = a part
-- of that tier in each slot (its own shiny level), planet set = a piece of that set in each slot. Owned = bag, bay and the
-- pad rocket (parts: bag / shinyBag / staged / pad; set pieces: skins / look / padLook). Lit for good (selling or fusing
-- later does not turn it off), like the rest of the index. Called after each successful command and when the save opens.
function Index.noteSets(data)
	local w = data.workshop
	if not w then return end
	local part, skin = Index.held(w)
	local rockets = data.index.rockets
	local function full(t, suffix, v)
		for _, slot in E.SLOTS do
			local lv = t[slot .. "_" .. suffix]
			if lv == nil or lv < v then return false end
		end
		return true
	end
	for v = 0, E.SHINY_LEVELS do
		for _, t in E.FACTORY_TIERS do
			if full(part, t, v) then rockets["f_" .. t .. "_" .. v] = true end
		end
		for set in E.SETS do
			if full(skin, set, v) then rockets["s_" .. set .. "_" .. v] = true end
		end
	end
end

-- Lit regular entries of a tab and the total (Economy.INDEX_TOTAL)
function Index.count(data, tab)
	local n = 0
	for _, id in Index.entries(tab) do
		if Index.has(data, tab, id) then n += 1 end
	end
	return n, E.INDEX_TOTAL[tab]
end

-- Nodes reached by the current progress (0–4)
function Index.reached(data, tab)
	local n, total = Index.count(data, tab)
	local k = 0
	for i, node in E.INDEX_BAR do
		if n >= node.at * total - 1e-9 then k = i end
	end
	return k
end

-- Permanent bonus from the claimed nodes: coin adds up over the three tabs (each node value is cumulative),
-- the 100% node of a tab adds its luck
function Index.bonus(data)
	local coin, luck = 0, 0
	for _, tab in Index.TABS do
		local node = E.INDEX_BAR[data.index.claimed[tab] or 0]
		if node then
			coin += node.coin
			luck += node.luck or 0
		end
	end
	return { coin = coin, luck = luck }
end

-- What the client needs: the lit sets, claimed nodes, counts / reached per tab and the bonus
function Index.view(data)
	local tabs = {}
	for _, tab in Index.TABS do
		local n, total = Index.count(data, tab)
		tabs[tab] = { count = n, total = total, reached = Index.reached(data, tab), claimed = data.index.claimed[tab] }
	end
	return { index = data.index, tabs = tabs, bonus = Index.bonus(data) }
end

-- Rocket models earned by a flight (T3 settle): full = all 3 laps flown at the destination, rich = gold or crown nose,
-- craft = grid, blade or star fins. Only when the destination was actually reached (at least one lap flown).
-- D stage (12-12): the rocket tab is set rockets now (Index.noteSets), so flights no longer earn these; kept until the
-- old ids are cleaned up.
function Index.rocketModels(plan, eq, lapsFlown)
	if true then return {} end
	if not plan.dest or lapsFlown == 0 then return {} end
	local out = {}
	local cap = if plan.destIndex == 1 then E.MOON_MAX_LAPS else E.OUTER_MAX_LAPS
	if lapsFlown >= cap and plan.lapCount >= cap then table.insert(out, plan.dest .. "_full") end
	if eq.nose == 3 or eq.nose == 5 then table.insert(out, plan.dest .. "_rich") end
	if eq.fins >= 3 then table.insert(out, plan.dest .. "_craft") end
	return out
end

function Index.apply(data, op, tab)
	Index.initialize(data)
	if op == "claimIndex" then
		if not STORE[tab] then return "UNKNOWN TAB" end
		local claimed = data.index.claimed[tab]
		if claimed >= Index.reached(data, tab) then return "NOT THERE YET" end
		data.index.claimed[tab] = claimed + 1
	else
		return "UNKNOWN COMMAND"
	end
	data.workshop.revision += 1
end

Index.OPS = { claimIndex = true }
return Index
