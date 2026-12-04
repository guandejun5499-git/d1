--[[
	Kun · 星鲲巡游规则（ReplicatedStorage.OrbitShared.logic.Kun，T11）
	服务器（KunEvent）和客户端（KunShow）按同一个 seed 生成光球：每颗星的轨道上 Economy.KUN.perBody 颗，
	出现时刻分散在 duration 里，每颗亮 orbLife 秒。光球 = { id, body（星球 key）, t（开始后几秒出现）, a（轨道上的位置 0–1）, r / h（径向 / 竖直偏移，按轨道半径） }
	奖励：金币 = 玩家当前目的地每圈基础 × 1.5 × (1 + 机器人金币加成)；5% 幸运药水；1% 鲲鳞（10 片换鲲宝）。
	一趟飞行里抢到的东西记在服务器会话里，落地结算时和本趟收益一起写盘（Kun.grant）。
]]
local E = require(script.Parent.Economy)
local Robots = require(script.Parent.Robots)
local K = E.KUN
local Kun = {}

function Kun.orbs(seed)
	local rng = Random.new(seed)
	local out = {}
	for _, pl in E.PLANETS do
		for k = 1, K.perBody do
			local t = (k - 1 + rng:NextNumber(0.1, 0.9)) / K.perBody * (K.duration - 1)
			table.insert(out, { id = #out + 1, body = pl.key, t = t, a = rng:NextNumber(), r = rng:NextNumber(-0.12, 0.12), h = rng:NextNumber(-0.08, 0.08) })
		end
	end
	return out
end

-- Seconds after the event start when the last orb goes out
function Kun.length()
	return K.duration + K.orbLife
end

-- Is the orb out at this time (server check with a little slack for latency)
function Kun.open(orb, startAt, stamp)
	return stamp >= startAt + orb.t - 0.15 and stamp <= startAt + orb.t + K.orbLife + 0.3
end

function Kun.coins(destIndex, robotCoin)
	local pl = E.PLANETS[destIndex or 1] or E.PLANETS[1]
	return math.round(pl.base * K.orbMult * (1 + (robotCoin or 0)))
end

-- One claimed orb: {coins, potion, scale}
function Kun.roll(destIndex, robotCoin, rng)
	return { coins = Kun.coins(destIndex, robotCoin), potion = rng:NextNumber() < K.potionChance, scale = rng:NextNumber() < K.scaleChance }
end

-- Haul of one flight (session side)
function Kun.haul()
	return { orbs = 0, coins = 0, potions = 0, scales = 0 }
end
function Kun.add(haul, reward)
	haul.orbs += 1
	haul.coins += reward.coins
	if reward.potion then haul.potions += 1 end
	if reward.scale then haul.scales += 1 end
end

-- Write the haul into the save: coins, potion time (each potion adds 5 min from now or from the running one),
-- scales; every 10 scales become a kun robot. Returns the number of kun robots given.
function Kun.grant(data, haul, now, passes)
	if not haul or haul.orbs == 0 then return 0 end
	data.coins += haul.coins
	if haul.potions > 0 then
		data.luckPotionUntil = math.max(data.luckPotionUntil or 0, now) + K.potionTime * haul.potions
	end
	data.kunScales = (data.kunScales or 0) + haul.scales
	local given = 0
	while data.kunScales >= K.scalesNeeded do
		data.kunScales -= K.scalesNeeded
		Robots.give(data, "kun", passes)
		given += 1
	end
	return given
end

return Kun
