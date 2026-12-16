--[[
	StarLog · 星图数据（ReplicatedStorage.OrbitShared.logic.StarLog，12-08，docs/D1_星图方案.md v0.3 第 2.1.1 / 4 节）
	存档（新键，存档版本不变）：
	  data.flightLog = { {n, dest, laps, dv, coins, perfects, gates, crashed, t, records}, ... }  最近 10 趟，新的在前
	      records = 本趟破的纪录（按优先级，最多 2 条）：{kind="planet", key} / {kind="laps", key, before} / {kind="coins", before}
	      before 为 nil = 以前没有记录（界面写「—」）
	  data.planets[key] = { firstFlight, visits, bestLaps, bestCoins, legacy }   缺的字段 = null（界面「—」）
	      legacy = 老存档过渡时按 maxDest 补出来的条目（只说明「到过」，数字都是 null）
	  data.lastDv = 最近一次组装好的火箭 Δv（NEXT 卡在没组装好时用）
	  data.starMap = { dot = nil | "planet" | "record" | "intro", newPlanet = key | nil, cardSeen = true | nil }
	      dot：入口卡红点（一趟只亮一个）；newPlanet：首次抵达新星（金框 + StarMapFX）；cardSeen：卡片出现过、打开过
	老存档（4.1）：flights > 0 但没有 flightLog 的存档，maxDest 以内的星记 legacy，cardSeen = true（不亮「第一次出现」红点）；
	坠毁：不算最多圈 / 单趟金币纪录，但首次抵达新星照算（12-08 用户定）。
	legacy 星第一次再飞到时，圈数 / 金币只记录不算新纪录（不亮红点）。
	指令 starSeen：打开星图面板，清红点和金框。
]]
local E = require(script.Parent.Economy)
local Rules = require(script.Parent.Rules)
local StarLog = {}

StarLog.MAX = 10
StarLog.OPS = { starSeen = true }

function StarLog.initialize(data)
	if data.flightLog == nil then
		data.flightLog = {}
		data.planets = data.planets or {}
		data.starMap = data.starMap or {}
		if (data.flights or 0) > 0 then
			-- 老存档：不补算、不猜
			for k = 1, math.min(data.maxDest or 0, #E.PLANETS) do
				local key = E.PLANETS[k].key
				data.planets[key] = data.planets[key] or { legacy = true }
			end
			data.starMap.cardSeen = true
		end
	end
	data.planets = data.planets or {}
	data.starMap = data.starMap or {}
	StarLog.noteRocket(data)
end

-- Δv of the rocket on the pad (nil when none is built or it does not reach orbit)
function StarLog.padDv(data)
	local pad = data.workshop and data.workshop.pad
	if not pad then return nil end
	local p = Rules.performance(pad)
	return if p.dv then math.floor(p.dv + 0.5) else nil
end

function StarLog.noteRocket(data)
	local dv = StarLog.padDv(data)
	if dv then data.lastDv = dv end
end

--[[ One settled flight. f = {dest = key | nil, laps, dv, coins, perfects, gates, crashed, reached (planet index), maxBefore}
	Returns the records list (also stored on the log entry). Call inside the save transform, after flights += 1. ]]
function StarLog.record(data, f)
	StarLog.initialize(data)
	local records = {}
	local entry = { n = data.flights, dest = f.dest, laps = f.laps, dv = f.dv, coins = f.coins, perfects = f.perfects,
		gates = f.gates, crashed = f.crashed or nil, t = f.t, records = records }
	local light = false
	-- 1. 首次抵达新星（maxDest 变大）：标签写最远那颗。12-08 用户定：坠毁的那趟也算（红点、特效、firstFlight），
	--    但坠毁那趟的圈数 / 金币不进 bestLaps / bestCoins
	if (f.reached or 0) > (f.maxBefore or 0) then
		local key = E.PLANETS[f.reached].key
		table.insert(records, { kind = "planet", key = key })
		data.starMap.newPlanet = key
		local pl = data.planets[key] or {}
		data.planets[key] = pl
		pl.firstFlight = pl.firstFlight or data.flights
		light = true
	end
	if not f.crashed then
		-- 2. 目的地最多圈 / 3. 单趟金币最高
		local pl = f.dest and data.planets[f.dest]
		if f.dest and (f.laps or 0) > 0 then
			local before = pl and pl.bestLaps
			if before == nil or f.laps > before then
				local legacy = pl and pl.legacy and pl.visits == nil
				local isNew = records[1] and records[1].key == f.dest
				if not isNew then
					table.insert(records, { kind = "laps", key = f.dest, before = before })
					if not legacy then light = true end
				end
			end
		end
		if (f.coins or 0) > (f.bestBefore or 0) and (f.bestBefore or 0) > 0 then
			table.insert(records, { kind = "coins", before = f.bestBefore })
			light = true
		end
		while #records > 2 do table.remove(records) end
		-- per-planet stats (destination only)
		if f.dest and (f.laps or 0) > 0 then
			pl = data.planets[f.dest] or {}
			data.planets[f.dest] = pl
			if not pl.legacy then pl.firstFlight = pl.firstFlight or data.flights end
			pl.visits = (pl.visits or 0) + 1
			pl.bestLaps = math.max(pl.bestLaps or 0, f.laps)
			pl.bestCoins = math.max(pl.bestCoins or 0, f.coins or 0)
		end
	end
	if light then
		local planet = records[1] and records[1].kind == "planet"
		if planet or data.starMap.dot ~= "planet" then data.starMap.dot = if planet then "planet" else "record" end
	end
	table.insert(data.flightLog, 1, entry)
	while #data.flightLog > StarLog.MAX do table.remove(data.flightLog) end
	return records
end

function StarLog.apply(data, op)
	StarLog.initialize(data)
	if op == "starSeen" then
		data.starMap.dot, data.starMap.newPlanet, data.starMap.cardSeen = nil, nil, true
		return nil
	end
	return "BAD COMMAND"
end

-- What the client needs (sent with every workshop snapshot)
function StarLog.view(data)
	StarLog.initialize(data)
	local sm = data.starMap
	return {
		log = data.flightLog, planets = data.planets, lastDv = data.lastDv,
		dot = sm.dot or (if not sm.cardSeen then "intro" else nil), newPlanet = sm.newPlanet,
		bestFlight = data.bestFlight, flights = data.flights, maxDest = data.maxDest,
	}
end

return StarLog
