--[[
	Orbits · 星球、轨道、轨道门位置与航线（ReplicatedStorage.OrbitShared.Orbits）
	数值沿用 Web Demo 的 BODIES，并乘以 11-25 场景放大系数 1.3（世界原点 = 广场中心）。
	轨道：p(a) = c + u·orbit·cos a + v·orbit·sin a；轨道门在 a0，门面法线 = 该点切线（飞行方向）。
	星尘碎片：每圈 36% / 64% 处各一颗，径向偏移 ±13% 轨道半径、竖直偏移 ∓7%。
	月球 → 木星转场：三次贝塞尔，从月球门出发沿切线飞出 80·S，再从木星门反切线方向 200·S 接入。
	M2（11-30，美术会话）：新增火星、土星、天王星、海王星的占位几何，按原画 A-B4「越往后越大、越远、越暗」排开，
	正式位置等 S4 六星布局白模再调。base / orbitDur 只作显示，数值以逻辑会话的 Economy 为准（美术清单 8.2 约定 3）。
	S4 白模（12-01）：四颗新星按「从家园 (0, 5, 122) 仰望」的方位角 / 仰角 / 距离重排（世界坐标）：
	  火星 −45° / 58° / 475 → (−178, 408, −56)；土星 60° / 55° / 1100 → (546, 906, −194)；
	  天王星 −10° / 70° / 1400 → (−83, 1321, −350)；海王星 35° / 72° / 1750 → (310, 1669, −321)。
	  （月球 −18° / 49° / 320、木星 28° / 48° / 690 不动。）虫洞之门 O.wormhole：−75° / 62° / 2200 → (−998, 1948, −145)，半径 90。
	  仰角越高方位差越被压扁，所以外圈几颗星往左右拉开；相邻两星视角间隔 ≥ 14°，轨道互不相交。
	  S4 成品：天王星 / 海王星半径和轨道 ×1.4（家园视角下天王星直径约 6.7°，月球 13°），保证长线目标看得见。
]]

local O = {}
O.S = 1.3
local S = O.S
local V = Vector3.new

O.bodies = {
	moon = {
		key = "moon", name = "月球",
		c = V(-50, 190, -60) * S, r = 28 * S, orbit = 52 * S,
		u = Vector3.xAxis, v = V(0, -0.3, 1).Unit,
		a0 = math.pi / 2, gateR = 7 * S, base = 10, orbitDur = 6,
	},
	jupiter = {
		key = "jupiter", name = "木星",
		c = V(170, 400, -220) * S, r = 72 * S, orbit = 115 * S,
		u = Vector3.xAxis, v = V(0, -0.25, 1).Unit,
		a0 = math.pi, gateR = 11 * S, base = 60, orbitDur = 8,
	},
	-- 以下四颗为 M2 占位（距玩家家园约 475 / 1190 / 1400 / 1730 studs）
	mars = {
		key = "mars", name = "火星",
		c = V(-137, 314, -43) * S, r = 23 * S, orbit = 44 * S,
		u = Vector3.xAxis, v = V(0, -0.3, 1).Unit,
		a0 = math.pi / 2, gateR = 7 * S, base = 200, orbitDur = 7, shard = 1.6,
	},
	saturn = {
		key = "saturn", name = "土星",
		c = V(420, 697, -149) * S, r = 62 * S, orbit = 165 * S, -- 环外径约 2.25r，轨道放在环外
		u = Vector3.xAxis, v = V(0, -0.18, 1).Unit,
		a0 = math.pi, gateR = 12 * S, base = 800, orbitDur = 9, shard = 2.6,
	},
	uranus = {
		key = "uranus", name = "天王星",
		c = V(-64, 1016, -269) * S, r = 63 * S, orbit = 129 * S, -- 竖环外径约 1.6r
		u = Vector3.xAxis, v = V(0, -0.35, 1).Unit,
		a0 = math.pi / 2, gateR = 10 * S, base = 1600, orbitDur = 9, shard = 2.2,
	},
	neptune = {
		key = "neptune", name = "海王星",
		c = V(238, 1284, -247) * S, r = 67 * S, orbit = 115 * S,
		u = Vector3.xAxis, v = V(0, -0.22, 1).Unit,
		a0 = math.pi, gateR = 10 * S, base = 3200, orbitDur = 10, shard = 2.2,
	},
}

-- 虫洞之门（太阳系边缘，关卡 2 预告；M9 / F10）：门心 c、外环半径 r（世界坐标）
O.wormhole = { c = V(-768, 1498, -112) * S, r = 135 } -- S4 成品验收：放大 1.5 倍，家园看得出旋涡

-- 由近到远的顺序（航线、图鉴、解锁都按这个顺序）
O.order = { "moon", "mars", "jupiter", "saturn", "uranus", "neptune" }

function O.pt(b, a)
	return b.c + b.u * (b.orbit * math.cos(a)) + b.v * (b.orbit * math.sin(a))
end

function O.tan(b, a)
	return (b.u * -math.sin(a) + b.v * math.cos(a)).Unit
end

-- 轨道门框架：原点在门心，−Z（LookVector）= 飞行方向，门环在本地 XY 平面
function O.gateCF(b)
	local p = O.pt(b, b.a0)
	local t = O.tan(b, b.a0)
	local up = (p - b.c).Unit -- 门的「上」指向星球外侧
	return CFrame.lookAt(p, p + t, up)
end

-- 一圈里的两颗星尘碎片位置（lap 从 0 开始）
function O.shardPoints(b)
	local out = {}
	for i, u in ipairs({ 0.36, 0.64 }) do
		local p = O.pt(b, b.a0 + math.pi * 2 * u)
		local rad = (p - b.c).Unit
		local sgn = (i == 1) and 1 or -1
		out[i] = p + rad * (sgn * b.orbit * 0.13) + V(0, -sgn * b.orbit * 0.07, 0)
	end
	return out
end

-- 碎片尺寸（Web：月球 1.3、木星 2.4，八面体半径 1.5，乘放大系数；新星球用 b.shard）
function O.shardSize(b)
	return (b.shard or (b.key == "jupiter" and 2.4 or 1.3)) * 1.5 * S
end

local function bez3(p0, p1, p2, p3, t)
	local m = 1 - t
	return p0 * (m * m * m) + p1 * (3 * m * m * t) + p2 * (3 * m * t * t) + p3 * (t * t * t)
end

-- 月球 → 木星转场航线上的点（t ∈ [0, 1]）
function O.transfer(t)
	local mo, ju = O.bodies.moon, O.bodies.jupiter
	local p0 = O.pt(mo, mo.a0)
	local e = O.pt(ju, ju.a0)
	local p1 = p0 + O.tan(mo, mo.a0) * (80 * S)
	local p2 = e - O.tan(ju, ju.a0) * (200 * S)
	return bez3(p0, p1, p2, e, t)
end

return O
