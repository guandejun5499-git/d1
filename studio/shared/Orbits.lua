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
	12-03 星系拉开 v2（docs/M2_星系尺度与F7星鲲巡游_方案.md A 节；用户：星球之间还是太密，最后几颗星在家园看不到，
	  到了木星才发现后面还有星）：下面 bodies 里写的是拉开前的数值，文件末尾按 O.LAYOUT 重新摆：
	  每颗星给出「从家园 O.HOME 仰望」的方位角 / 仰角 / 距离和新半径 r；轨道 / 门 / 碎片跟半径同比放大（rk = 新 r ÷ 旧 r）。
	  7 颗在家园天空里两两相隔 ≥ 25°（v2.1）；月球 / 火星 / 木星视角 8° / 4.5° / 8.4°，土星以外从木星看过去 4–11°。
	  逐颗发现（用户 12-03）：O.REVEAL[key] = 玩家属性 MaxDest 至少多少才显示（b.revealAt）。
	    一开始只看得到月球；到过月球（MaxDest ≥ 1）火星浮现；到过火星（≥ 2）木星和其余所有星、虫洞一起浮现并一直显示。
	    客户端 FarSky 负责星球本身和锁定牌；HUD 航线 / 星球图标用 O.visible(key, maxDest) 判断。
	  c0 / r0 留着拉开前的中心和半径（03 建造脚本搬月球、木星用）。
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
		a0 = math.pi, gateR = 10 * S, base = 3200, orbitDur = 9, shard = 2.2, -- 12-03 方案 C：一圈 10 → 9 s
	},
}

-- 虫洞之门（太阳系边缘，关卡 2 预告；M9 / F10）：门心 c、外环半径 r（世界坐标）
O.wormhole = { c = V(-768, 1498, -112) * S, r = 135 } -- S4 成品验收：放大 1.5 倍，家园看得出旋涡

-- 12-03 星系拉开 v2：{ 方位角°, 仰角°, 距家园, 新半径 }（方位角从 −Z 往 +X 量，仰角从水平往上量）
O.HOME = V(0, 5, 122)
O.LAYOUT = {
	-- v2.1（用户：家园看上去月球离木星很远、木星离第三颗星很近）：7 颗在天空里任意两颗相隔 ≥ 25°，
	-- 月球 / 火星 / 木星两两相隔 34–36°；距离按「相邻段长度 = 方案 C 定稿的 812 / 1935 / 2014 / 3163 / 2678」反推，时长和经济不变
	moon = { -20, 34, 700, 49 },
	mars = { -62, 40, 1295, 51 },
	jupiter = { 25, 38, 2095, 154 },
	saturn = { 70, 46, 3380, 200 },
	uranus = { 25, 74, 5325, 230 },
	neptune = { -55, 68, 6345, 260 },
	wormhole = { -105, 50, 7900, 300 },
}
-- 逐颗发现：MaxDest 至少多少才显示（1 = 到过月球，2 = 到过火星）
O.REVEAL = { moon = 0, mars = 1, jupiter = 2, saturn = 2, uranus = 2, neptune = 2, wormhole = 2 }
local function place(L)
	local az, el = math.rad(L[1]), math.rad(L[2])
	return O.HOME + V(math.sin(az) * math.cos(el), math.sin(el), -math.cos(az) * math.cos(el)) * L[3]
end
for key, b in pairs(O.bodies) do
	local L = O.LAYOUT[key]
	local rk = L[4] / b.r
	b.c0, b.r0, b.rk = b.c, b.r, rk
	b.revealAt = O.REVEAL[key]
	b.far = b.revealAt > 0 -- 兼容旧字段：一开始藏着的星
	b.c = place(L)
	b.r, b.orbit, b.gateR = L[4], b.orbit * rk, b.gateR * rk
	b.shard = (b.shard or (key == "jupiter" and 2.4 or 1.3)) * rk
end
do
	local w, L = O.wormhole, O.LAYOUT.wormhole
	w.c0, w.r0, w.revealAt, w.far = w.c, w.r, O.REVEAL.wormhole, true
	w.c, w.r = place(L), L[4]
end

-- 由近到远的顺序（航线、图鉴、解锁都按这个顺序）
O.order = { "moon", "mars", "jupiter", "saturn", "uranus", "neptune" }

-- 12-04 A8 空气透视：越远的星越暗、越偏星云蓝紫（解锁后也保持，近星暖、远星冷）。
-- O.DEPTH = 亮度系数；O.depthColor(key) = 解锁后的本体颜色（VertexColor）；锁定态再乘 LOCK_DIM
O.DEPTH = { moon = 1, mars = 0.92, jupiter = 0.86, saturn = 0.78, uranus = 0.7, neptune = 0.62 }
O.LOCK_DIM = 0.8
O.HAZE = Color3.fromHex("8E9BFF") -- 远星外面那层淡蓝紫雾
function O.depth(key) return O.DEPTH[key] or 1 end
function O.depthColor(key)
	local k = O.depth(key)
	local cool = 1 - k -- 越远越偏蓝紫：红绿压得多、蓝压得少
	return Color3.new(k * (1 - 0.1 * cool), k * (1 - 0.05 * cool), math.min(1, k * (1 + 0.35 * cool)))
end

-- 玩家（MaxDest = maxDest）是否已经发现了这颗星（key 可以是 "wormhole"）；HUD 航线、星球图标用
function O.visible(key, maxDest)
	return (maxDest or 0) >= (O.REVEAL[key] or 0)
end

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
