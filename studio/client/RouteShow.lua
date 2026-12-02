--[[
	RouteShow · 把服务器的门序列 plan.laps 接到现有 FlightShow（客户端，逻辑会话）
	过渡用：美术 F2 让 FlightShow 直接读门序列之前，用 P1 的「月球 → 木星」航线表演所有目的地：
	  月球：照旧绕月 N 圈。
	  其他星：先把途经星的掠过窗口演成一段快速绕月，再转场到目的地绕 N 圈。
	  目的地在 Orbits 里还没有几何时（火星、土星、天王星、海王星等美术 S4），用木星代演。
	FlightShow 的转场 / 返航时长是固定的，所以返回一个时刻映射 map(t)：服务器航线时刻 → 演出时刻，
	保证每道绕圈门、返航到达和落地都和服务器对齐。
]]
local RS = game:GetService("ReplicatedStorage"):WaitForChild("OrbitShared")
local O = require(RS:WaitForChild("Orbits"))
local E = require(RS:WaitForChild("logic"):WaitForChild("Economy"))
local T = require(RS.logic:WaitForChild("Text"))
local M = {}

local STAND_IN = "jupiter"
-- FlightShow（MODEL_OF）在美术 F2 之前只认识月球和木星；其他星即使 Orbits 里有了几何也先由木星代演
local SHOWN = { moon = true, jupiter = true }
local SHOW_TRANSFER, SHOW_RETURN = 4.8, 5.8 -- FlightShow 两段航线的固定转场 / 返航（÷ 速度）

-- 演出用的星：有几何就用自己，否则目的地由木星代演；没有几何的途经星返回 nil（不显示门）
function M.body(key, kind)
	if SHOWN[key] and O.bodies[key] then return key end
	if kind ~= "flyby" then return STAND_IN end
	return nil
end
function M.geometry(key, kind)
	local k = M.body(key, kind)
	return k and O.bodies[k]
end
function M.name(key)
	return T.planet(key)
end
-- FlightShow 的轨道线 / 门狂热态（setFever）目前只认识月球和木星的模型，其他星先交给木星（美术 F2 之后去掉）
function M.feverBody(key)
	if SHOWN[key] then return key end
	return STAND_IN
end
-- 场景里星球模型的名字（OrbitWorld.Planets.<Name>）
function M.model(key)
	return key:sub(1, 1):upper() .. key:sub(2)
end

local function identity(t) return t end

-- → legs, timeline, map
function M.build(plan)
	local laps = {}
	for _, g in plan.laps do
		if g.kind == "lap" then table.insert(laps, g) end
	end
	if plan.destIndex == 1 then
		return { { body = "moon", orbits = #laps } }, { laps = laps }, identity
	end
	local s = plan.speed
	local first, last = laps[1], laps[#laps]
	local ascentEnd = E.ASCENT / s
	local transferStart = first.start - E.PLANETS[plan.destIndex].transfer / s
	local timeline = { laps = { { start = ascentEnd, gate = transferStart } } }
	for _, g in laps do table.insert(timeline.laps, g) end
	local legs = { { body = "moon", orbits = 1 }, { body = M.body(plan.dest, "lap"), orbits = #laps } }
	local planTransfer, showTransfer = first.start - transferStart, SHOW_TRANSFER / s
	local planReturn, showReturn = plan.landStart - last.gate, SHOW_RETURN / s
	local shift = showTransfer - planTransfer
	local function map(t)
		if t <= transferStart then return t end
		if t <= first.start then return transferStart + (t - transferStart) * showTransfer / planTransfer end
		if t <= last.gate then return t + shift end
		if t <= plan.landStart then return last.gate + shift + (t - last.gate) * showReturn / planReturn end
		return t + shift + showReturn - planReturn
	end
	return legs, timeline, map
end

return M
