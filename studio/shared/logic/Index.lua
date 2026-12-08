--[[
	Index · M2 图鉴（ReplicatedStorage.OrbitShared.logic.Index，T8）
	存档 data.index = { rockets = {[id] = true}, robots = {[id] = true}, planets = {[key] = true},
	                    claimed = {rocket = 0, robot = 0, planet = 0},    -- 每栏已领到第几个节点（0–4）
	                    parts = {["nose_2"] = true, ...} }                -- 12-08：拿到过的部件（档位 ≥ 2），火箭卡按段上色用，只增不减
	三栏：火箭型号 18（<星球>_full / _rich / _craft）、机器人（常规 12 = 3 蛋 × 4 稀有度；活动 kun、限定 limited_1–3 不计进度）、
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
		for _, kind in Index.MODELS do
			for _, pl in E.PLANETS do table.insert(out, pl.key .. "_" .. kind) end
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
	for _, set in { w.staged, w.pad } do
		for _, slot in E.SLOTS do
			local tier = set and set[slot]
			if tier and tier > 1 then parts[slot .. "_" .. tier] = true end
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
function Index.rocketModels(plan, eq, lapsFlown)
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
