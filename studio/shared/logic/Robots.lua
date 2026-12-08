--[[
	Robots · M2 维修机器人（ReplicatedStorage.OrbitShared.logic.Robots，T7）
	存档：data.robots = { {id = "moon_3", uid = "12"}, ... }、data.equipped = { uid, ... }、data.robotSerial（uid 计数）
	机器人 ID = 蛋 key .. "_" .. 稀有度（1 普通 … 4 传说），约定 6；数值都在 Economy.EGGS。
	指令（HomeSession.transact → Robots.apply，和 Workshop 共用 revision / lastCommand 幂等）：
	  hatch(eggKey, n)：n = 1 或 3；扣费、按概率抽、点亮图鉴、有空装备位就自动装备
	  equip(uid) / unequip(uid)
	  skipEgg：跳过首航后的抽蛋引导（guide "egg" → "roll"，T13）
]]
local E = require(script.Parent.Economy)
local T = require(script.Parent.Text)
local Robots = {}

Robots.EGG = {}
for i, egg in E.EGGS do Robots.EGG[egg.key] = egg end

-- {kind, egg, rarity, coin, luck, name} of a robot ID, nil for an unknown ID.
-- kind: "regular" (egg robots), "event" (kun, the star-whale treasure, T11), "limited" (limited_1–3, Robux only, T9)
function Robots.info(id)
	if id == "kun" then
		return { kind = "event", rarity = 4, coin = E.KUN.kunCoin, luck = E.KUN.kunLuck, name = T.robot("kun") }
	end
	local n = tonumber(string.match(typeof(id) == "string" and id or "", "^limited_(%d)$"))
	if n and E.LIMITED_ROBOT.names[n] then
		return { kind = "limited", rarity = 4, coin = E.LIMITED_ROBOT.coin, luck = E.LIMITED_ROBOT.luck, name = T.robot(id) }
	end
	local key, rarity = string.match(typeof(id) == "string" and id or "", "^(%a+)_(%d)$")
	local egg = key and Robots.EGG[key]
	rarity = tonumber(rarity)
	local odds = egg and egg.odds[rarity]
	if not odds then return nil end
	return { kind = "regular", egg = key, rarity = rarity, coin = odds.coin, luck = odds.luck, name = T.robot(id) }
end

-- Robux price of a robot the player may buy directly (T9), nil when it is not for sale: regular robots of an
-- unlocked egg that the player has not lit yet, and the limited ones; the event robot is never sold.
function Robots.robux(data, id)
	local info = Robots.info(id)
	if not info then return nil end
	if info.kind == "limited" then return E.LIMITED_ROBOT.robux end
	if info.kind ~= "regular" or not Robots.unlocked(data, info.egg) then return nil end
	if data.index and data.index.robots[id] then return nil end
	return E.ROBOT_ROBUX[info.rarity]
end

function Robots.initialize(data)
	data.robots = data.robots or {}
	data.equipped = data.equipped or {}
	data.robotSerial = data.robotSerial or 0
end

-- Moon egg from the start, the others once their planet was reached (maxDest uses Economy planet indices)
function Robots.unlocked(data, key)
	local egg = Robots.EGG[key]
	return egg ~= nil and (data.maxDest or 0) >= egg.unlock
end

-- Equip slots: 1, +1 after the first Jupiter arrival, +1 with the Robux pass (passes = {robotSlot = true})
function Robots.slots(data, passes)
	return E.EQUIP_SLOTS + (if (data.maxDest or 0) >= E.EQUIP_BONUS_DEST then 1 else 0) + (if passes and passes.robotSlot then 1 else 0)
end

local function find(data, uid)
	for i, r in data.robots do
		if r.uid == uid then return r, i end
	end
end

-- Equipped robots that still exist, at most the current slot count (a lost pass keeps the first ones)
function Robots.active(data, passes)
	local out = {}
	for _, uid in data.equipped do
		local r = find(data, uid)
		if r and #out < Robots.slots(data, passes) then table.insert(out, r) end
	end
	return out
end

-- Coin and luck bonus of the equipped robots (added together; T3 coin multiplier, T4 total luck)
function Robots.bonus(data, passes)
	local coin, luck = 0, 0
	for _, r in Robots.active(data, passes) do
		local info = Robots.info(r.id)
		coin += info.coin
		luck += info.luck
	end
	return { coin = coin, luck = luck }
end

-- The robots that fly in to repair a crashed rocket (12-04 user: every equipped robot helps; coins unchanged):
-- ids of all active robots, highest rarity first (then the biggest coin bonus), so [1] is the lead repairer.
-- Empty without robots (only possible on the first flight): the rocket is rebuilt in the assembly bay.
function Robots.repairer(data, passes)
	local list = {}
	for i, r in Robots.active(data, passes) do
		local info = Robots.info(r.id)
		table.insert(list, { id = r.id, rarity = info.rarity, coin = info.coin, i = i })
	end
	table.sort(list, function(a, b)
		if a.rarity ~= b.rarity then return a.rarity > b.rarity end
		if a.coin ~= b.coin then return a.coin > b.coin end
		return a.i < b.i
	end)
	local ids = {}
	for _, x in list do table.insert(ids, x.id) end
	return ids
end

-- What the client needs (snapshot): the list, equipped uids, slot count and the summed bonus
function Robots.view(data, passes)
	local equipped = {}
	for _, r in Robots.active(data, passes) do table.insert(equipped, r.uid) end
	return { robots = data.robots, equipped = equipped, slots = Robots.slots(data, passes), bonus = Robots.bonus(data, passes) }
end

local function draw(egg, rng)
	local r = rng:NextNumber()
	for rarity, odds in egg.odds do
		r -= odds.p
		if r <= 0 then return rarity end
	end
	return #egg.odds
end

-- Auto-equip: a new robot goes into a free equip slot (full slots stay as the player set them)
local function autoEquip(data, passes, robot)
	local active = Robots.active(data, passes)
	if #active < Robots.slots(data, passes) then
		data.equipped = {}
		for _, r in active do table.insert(data.equipped, r.uid) end
		table.insert(data.equipped, robot.uid)
	end
end

-- A robot that does not come from an egg (kun scales, Robux purchase): into the bag, lit, auto-equipped.
-- Ignores the bag cap so a paid or earned robot is never lost. Does not touch the revision.
function Robots.give(data, id, passes)
	Robots.initialize(data)
	data.robotSerial += 1
	local robot = { id = id, uid = tostring(data.robotSerial) }
	table.insert(data.robots, robot)
	if data.index then data.index.robots[id] = true end
	autoEquip(data, passes, robot)
	return robot
end

function Robots.apply(data, op, arg, count, rng, passes)
	Robots.initialize(data)
	local w = data.workshop
	if op == "hatch" then
		local egg = Robots.EGG[arg]
		if not egg then return "UNKNOWN EGG" end
		if not table.find(E.HATCH_COUNTS, count) then return "INVALID COUNT" end
		if not Robots.unlocked(data, arg) then return ("REACH %s FIRST"):format(T.planet(E.PLANETS[egg.unlock].key)) end
		if #data.robots + count > E.ROBOT_CAP then return "ROBOT BAG FULL" end
		local price = egg.price * count
		if data.coins < price then return ("NEED %s MORE COINS"):format(T.n(price - data.coins)) end
		data.coins -= price
		for _ = 1, count do
			data.robotSerial += 1
			local robot = { id = arg .. "_" .. draw(egg, rng), uid = tostring(data.robotSerial) }
			table.insert(data.robots, robot)
			if data.index then data.index.robots[robot.id] = true end
			autoEquip(data, passes, robot)
		end
		if w.guide == "egg" then w.guide = "roll" end
	elseif op == "equip" then
		local robot = find(data, arg)
		if not robot then return "NO SUCH ROBOT" end
		local active = Robots.active(data, passes)
		for _, r in active do if r.uid == arg then return "ALREADY EQUIPPED" end end
		if #active >= Robots.slots(data, passes) then return "SLOTS FULL · UNEQUIP ONE FIRST" end
		data.equipped = {}
		for _, r in active do table.insert(data.equipped, r.uid) end
		table.insert(data.equipped, arg)
	elseif op == "unequip" then
		local i = table.find(data.equipped, arg)
		if not i then return "NOT EQUIPPED" end
		table.remove(data.equipped, i)
	elseif op == "equipBest" then
		-- U6 / U7: the best robots by rarity, then coin and luck bonus, fill every equip slot
		if #data.robots == 0 then return "NO ROBOTS YET" end
		local all = table.clone(data.robots)
		table.sort(all, function(a, b)
			local ia, ib = Robots.info(a.id), Robots.info(b.id)
			if ia.rarity ~= ib.rarity then return ia.rarity > ib.rarity end
			if ia.coin ~= ib.coin then return ia.coin > ib.coin end
			return ia.luck > ib.luck
		end)
		data.equipped = {}
		for i = 1, math.min(#all, Robots.slots(data, passes)) do table.insert(data.equipped, all[i].uid) end
	elseif op == "skipEgg" then
		if w.guide ~= "egg" then return "NOTHING TO SKIP" end
		w.guide = "roll"
	else
		return "UNKNOWN COMMAND"
	end
	w.revision += 1
end

Robots.OPS = { hatch = true, equip = true, unequip = true, equipBest = true, skipEgg = true }
return Robots
