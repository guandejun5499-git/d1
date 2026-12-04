--[[
	RouteShow · 门序列 plan.laps 和场景星球之间的对照（客户端，逻辑会话）
	12-02：美术 F2 的 FlightShow 直接按 plan.laps 排航线（FS.prepare(rocket, home, nil, {plan = plan, t0 = …})），
	6 颗星都有自己的几何（Orbits.bodies），所以去掉了 P1 时期的「木星代演」和时刻映射 build / map。
	这里只剩：星球 key → 几何 / 场景模型名 / 英文名。
]]
local RS = game:GetService("ReplicatedStorage"):WaitForChild("OrbitShared")
local O = require(RS:WaitForChild("Orbits"))
local T = require(RS.logic:WaitForChild("Text"))
local M = {}

-- 演出用的星：Orbits 里有几何就是它自己（6 颗星都有），没有返回 nil（不显示门）
function M.body(key, kind)
	if key and O.bodies[key] then return key end
	return nil
end
function M.geometry(key, kind)
	local k = M.body(key, kind)
	return k and O.bodies[k]
end
function M.name(key)
	return T.planet(key)
end
-- 轨道线 / 门的狂热态：FlightShow:setFever(on, body) 6 颗星都认
function M.feverBody(key)
	return key
end
-- FlightShow 用的航线：去掉入轨门（kind = "entry"，12-02）。FlightShow 把非 flyby 的门都当绕圈段，入轨门只是
-- 转场终点的一次判定，航线本身不变；掠过门在前面，下标不受影响（flight:boost(i) 照用 plan.laps 的下标）
function M.showPlan(plan)
	local copy = table.clone(plan)
	copy.laps = {}
	for _, g in plan.laps do
		if g.kind ~= "entry" then table.insert(copy.laps, g) end
	end
	return copy
end
-- 场景里星球模型的名字（OrbitWorld.Planets.<Name>）
function M.model(key)
	return key:sub(1, 1):upper() .. key:sub(2)
end

return M
