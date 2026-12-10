--[[
	Economy · M2 数值中心（ReplicatedStorage.OrbitShared.logic.Economy）
	所有数值和 tools/economy/m2_economy.py 顶部常量一一对应（档位 / 星球序号在这里从 1 起）。
	改数值：先改 m2_economy.py 并重跑，再改这里；然后跑 T10 对照（m2_economy.py --dump-json）。
	美术模块（PartPad / CatchArms / Orbits）里同名的数值只用于显示，规则和结算以这里为准。
]]
local E = {}

---------------------------------------------------------------- 部件（4 槽 × 5 档）
E.SLOTS = { "nose", "tank", "engine", "fins" }
E.SLOT_NAMES = { nose = "鼻锥", tank = "燃料舱", engine = "发动机", fins = "尾翼" }
E.TIER_NAMES = { "基础", "高级", "精英", "史诗", "传说" }
E.TIERS = 5
-- 鼻锥 {质量, 阻力, 金币倍率}
E.NOSE = { { 1.0, 1.0, 1.0 }, { 0.6, 0.7, 1.3 }, { 1.8, 0.9, 2.2 }, { 0.8, 0.5, 1.8 }, { 1.4, 0.35, 3.2 } }
-- 燃料舱 {质量, 燃料}
E.TANK = { { 1.0, 3 }, { 1.6, 6 }, { 2.6, 10 }, { 3.0, 15 }, { 3.6, 22 } }
-- 发动机 {质量, 推力, 效率, 速度}
E.ENGINE = { { 1.2, 14, 1.0, 1.0 }, { 1.6, 22, 1.05, 1.3 }, { 1.4, 20, 1.35, 1.5 }, { 1.9, 36, 1.65, 1.75 }, { 2.1, 52, 2.0, 2.0 } }
-- 尾翼 {质量, 稳定, PERFECT 窗口 s}
E.FINS = { { 0.4, 1.0, 0.24 }, { 0.5, 1.3, 0.28 }, { 0.8, 1.7, 0.33 }, { 0.5, 3.0, 0.36 }, { 0.55, 4.0, 0.40 } }
E.PART_NAMES = {
	nose = { "基础鼻锥", "气动鼻锥", "黄金鼻锥", "流星鼻锥", "王冠鼻锥" },
	tank = { "基础燃料舱", "大燃料舱", "巨型燃料舱", "冷凝燃料舱", "反物质燃料舱" },
	engine = { "基础发动机", "涡轮发动机", "等离子发动机", "离子发动机", "曲率发动机" },
	fins = { "基础尾翼", "后掠尾翼", "栅格尾翼", "鳍刃尾翼", "星翼尾翼" },
}
-- 价格（金币）；第 1 档不出售、不限量
E.PRICE = {
	nose = { 0, 400, 1500, 4000, 15000 },
	tank = { 0, 500, 1800, 5000, 18000 },
	engine = { 0, 600, 2200, 5600, 21000 },
	fins = { 0, 300, 1000, 3200, 10500 },
}
E.SELL_RATE = 0.4 -- 出售回收比例（开发期，最终测试时定）

---------------------------------------------------------------- 星球与直飞航线
-- dv = Δv 门槛、base = 每圈基础金币、lap = 一圈时长、transfer = 转场（去）、step = 多一圈所需 Δv（时长均为基础值，÷ 发动机速度）
E.PLANETS = {
	{ key = "moon", name = "月球", dv = 270, base = 100, lap = 6.0, transfer = 0.0, step = 120 },
	{ key = "mars", name = "火星", dv = 600, base = 200, lap = 7.0, transfer = 3.6, step = 150 },
	{ key = "jupiter", name = "木星", dv = 900, base = 400, lap = 8.0, transfer = 4.8, step = 220 },
	{ key = "saturn", name = "土星", dv = 1350, base = 800, lap = 9.0, transfer = 5.4, step = 220 },
	{ key = "uranus", name = "天王星", dv = 1780, base = 1600, lap = 9.0, transfer = 6.0, step = 200 },
	{ key = "neptune", name = "海王星", dv = 2200, base = 3200, lap = 9.0, transfer = 6.6, step = 200 }, -- 12-03 方案 C：一圈 10 → 9 s（单趟 ≤ 40 s）
}
E.PLANET_INDEX = {}
for i, pl in E.PLANETS do E.PLANET_INDEX[pl.key] = i end
E.ASCENT, E.FLYBY, E.LAND = 3.6, 2.0, 2.6 -- FLYBY = 掠过窗口（12-02 用户实飞后 1.2 → 2.0，看得清途经星）
-- 星间航行段：相邻两道掠过门之间，第 k 段 = 第 k 颗星 → 第 k+1 颗星（月→火 … 天王→海），÷ 发动机速度
-- 12-03 星系拉开 v2（方案 C，设计确认）：= 相邻星距离 ÷ 400，不封顶（809 / 1933 / 2012 / 3163 / 2678 studs）
E.HOPS = { 2.02, 4.83, 5.03, 7.91, 6.70 }
E.MOON_RETURN = 4.2
E.OUTER_RETURN_EXTRA = 1.0 -- 外层星返航 = 转场 + 1 s
E.L2_TEASER = 6 -- A5（12-04）：首次飞海王星，最后一圈后在海王星多停 6 s 看二级预告，再返航
E.MOON_LAP_OFFSET = 150 -- 月球圈数 ⌊(Δv − 150) ÷ 120⌋
E.MOON_MAX_LAPS = 3 -- 火星门槛 600 以下最多就是 3 圈
E.OUTER_MIN_LAPS, E.OUTER_MAX_LAPS = 2, 3
E.FLYBY_GATE_AT = 0.5 -- 掠过门在掠过窗口里的位置（0 = 开始，1 = 结束）

---------------------------------------------------------------- 每道门的金币
E.LAP_STEP = 0.5 -- 圈序加成：第 k 圈（从 0 起）× (1 + 0.5k)，只数目的地的圈
E.SHARD_BONUS = 0.25 -- 每颗点中的星尘碎片让这一圈 +25%
E.SHARD_COIN = 0.5 -- 每颗碎片另给 每圈基础 × 0.5 × 鼻锥倍率
E.FEVER_MULT = 2
E.FEVER_NEED = 3 -- 12-08（用户定）：连续 3 次 PERFECT 进轨道狂热（原 2 次）；掠过门照算，整趟跨星累计
E.EARLY_MISS = 0.3 -- 防连按（12-02 用户定）：在 OK 窗口之前这么多秒内按 BOOST，这道门直接判 MISS；更早的按压仍忽略
E.STREAK_STEP, E.STREAK_MAX = 0.25, 4 -- 连续完美接住：每次 +25%，最多 +100%

---------------------------------------------------------------- 回收支架、幸运、点位
-- bonus = 固定奖金、win = 完美接住窗口、cost = 升到下一级、share = 绕行金币分成
E.BRACKET = {
	{ name = "基础支架", bonus = 100, win = 0.16, cost = 300, share = 0 },
	{ name = "液压支架", bonus = 250, win = 0.22, cost = 1500, share = 0.05 },
	{ name = "重型支架", bonus = 550, win = 0.28, cost = 4000, share = 0.10 },
	{ name = "星辉支架", bonus = 1100, win = 0.36, cost = 20000, share = 0.15 },
	{ name = "极光支架", bonus = 3000, win = 0.42, cost = 300000, share = 0.20 },
	{ name = "星环支架", bonus = 9000, win = 0.48, cost = nil, share = 0.25 },
}
E.LUCK = { { mult = 1.0, cost = 800 }, { mult = 1.25, cost = 5000 }, { mult = 1.5, cost = 20000 }, { mult = 2.0, cost = 100000 }, { mult = 2.5, cost = 1000000 }, { mult = 3.0, cost = nil } }
E.ROLLS = { { pads = 1, cost = 5000 }, { pads = 2, cost = 500000 }, { pads = 3, cost = nil } } -- 第 4 台是 Robux
E.BASE_WEIGHT = { 50, 32, 13, 5, 1.2 } -- 第 1–5 档基础权重（%）；幸运乘在第 3–5 档，基础吃差额
-- v3.2（12-01 实测反馈）：按到达过的最远星球开放档位（maxDest 0 / 1 = 月球，2 = 火星，3 = 木星，4 起全开 BASE_WEIGHT）
E.TIER_GATE = { [1] = { 70, 30, 0, 0, 0 }, [2] = { 58, 32, 10, 0, 0 }, [3] = { 52, 32, 12, 4, 0 } }
E.PITY = 10 -- 连续 10 次没出精英及以上 → 必出精英及以上（精英没开放时不计数）

---------------------------------------------------------------- 维修机器人与蛋
-- 稀有度 1–4 = 普通、稀有、史诗、传说；机器人 ID = 蛋 ID .. "_" .. 稀有度
-- unlock = 需要到达过的星球序号（maxDest），0 = 进游戏就有；一次抽 1 或 3 个，3 抽不打折
E.RARITY_NAMES = { "普通", "稀有", "史诗", "传说" }
E.EGGS = {
	{ key = "moon", name = "月球蛋", unlock = 0, price = 200,
		odds = { { p = 0.60, coin = 0.05, luck = 0 }, { p = 0.28, coin = 0.10, luck = 0 }, { p = 0.10, coin = 0.15, luck = 0.10 }, { p = 0.02, coin = 0.25, luck = 0.25 } } },
	{ key = "jupiter", name = "木星蛋", unlock = 3, price = 10000,
		odds = { { p = 0.60, coin = 0.08, luck = 0 }, { p = 0.28, coin = 0.15, luck = 0 }, { p = 0.10, coin = 0.25, luck = 0.20 }, { p = 0.02, coin = 0.40, luck = 0.50 } } },
	{ key = "neptune", name = "海王星蛋", unlock = 6, price = 300000,
		odds = { { p = 0.60, coin = 0.15, luck = 0 }, { p = 0.28, coin = 0.25, luck = 0 }, { p = 0.10, coin = 0.40, luck = 0.30 }, { p = 0.02, coin = 0.60, luck = 0.75 } } },
}
E.EQUIP_SLOTS = 1 -- 默认装备位；首次到木星 +1，Robux 再 +1
E.EQUIP_BONUS_DEST = 3 -- 到达第 3 颗星（木星）送第 2 个装备位
E.HATCH_COUNTS = { 1, 3 }
E.ROBOT_CAP = 200 -- 背包里最多的机器人数（存档大小上限）

---------------------------------------------------------------- 图鉴进度条
-- 每栏到达节点后的累计永久金币加成；100% 节点另加幸运 +0.1x
E.INDEX_BAR = { { at = 0.25, coin = 0.03 }, { at = 0.50, coin = 0.06 }, { at = 0.75, coin = 0.10 }, { at = 1.0, coin = 0.15, luck = 0.1 } }
E.INDEX_TOTAL = { rocket = 18, robot = 12, planet = 6 }

---------------------------------------------------------------- 星鲲巡游
E.KUN = {
	first = 9 * 60, every = 4 * 60, warn = 20,
	orbMult = 1.5, -- 每颗光球 = 当前目的地每圈基础 × 1.5 × 机器人金币倍率
	potionChance = 0.05, potionMult = 1.5, potionTime = 300,
	scaleChance = 0.01, scalesNeeded = 10, kunCoin = 0.5, kunLuck = 0.5, -- 鲲宝：金币 +50%、幸运 +0.5x
	-- T11 实现参数：巨鲲游 15 s；每颗星的轨道上掉 8 颗光球（玩家只看得到自己正在绕的那颗星），每颗亮 5 s
	duration = 15, perBody = 8, orbLife = 5,
	-- 新玩家保底：进服 8 分钟后还没抢到过光球，下一次发射时给他单独来一次；到 10 分钟还没发射就直接预告
	personalFrom = 8 * 60, personalBy = 10 * 60,
}

---------------------------------------------------------------- 新手引导之后的一次性提示箭头（T13）
-- 第一次攒够 coins 时指向 target；点掉或用过目标就不再出现（500 金币的蛋台由首航后的 egg 引导负责）
E.HINTS = {
	{ key = "bracket", coins = 300, target = "upgrade", text = "攒够 300 金币 · 去橙色升级牌升级回收支架" },
	{ key = "rollUp", coins = 800, target = "roll", text = "攒够 800 金币 · 去 Roll 升级牌按 E 升级幸运" },
}

---------------------------------------------------------------- Robux（商品 ID 先占位，商业化阶段填）
E.PASSES = { money2 = 0, luck2 = 0, extraPad = 0, robotSlot = 0 } -- 通行证 ID（0 = 还没创建）
E.PASS_ORDER = { "money2", "luck2", "extraPad", "robotSlot" }
E.PASS_NAMES = { money2 = "金钱 ×2", luck2 = "幸运 ×2", extraPad = "额外点位", robotSlot = "机器人装备位" }
E.PASS_TEXT = { money2 = "每趟回收金币 ×2", luck2 = "总幸运 ×2", extraPad = "每个部位多 1 座部件台（最多 4）", robotSlot = "机器人装备位 +1" }
E.PASS_ROBUX = { money2 = 199, luck2 = 249, extraPad = 399, robotSlot = 149 } -- 占位价格
-- 限定机器人（只卖 Robux，不进进度条）：加成按传说档（取木星蛋传说，待定）
E.LIMITED_ROBOT = { coin = 0.40, luck = 0.50, robux = 199, names = { "黄金工匠", "霓虹喵", "像素龙" } } -- 显示名见 Text.ROBOT
E.PASS_MONEY, E.PASS_LUCK = 2, 2
E.TEST_PASSES = {} -- Studio 测试：{ money2 = true, ... } 模拟已拥有
-- 金币包：按已到达的最远星球（1 月球 … 6 海王星）{小, 中, 大}
E.COIN_PACKS = {
	{ 4000, 12000, 30000 }, { 12000, 40000, 100000 }, { 30000, 90000, 240000 },
	{ 70000, 200000, 550000 }, { 230000, 700000, 1000000 }, { 300000, 600000, 1000000 },
}
E.COIN_PACK_PRODUCTS = { 0, 0, 0 } -- 小 / 中 / 大 的开发者商品 ID
E.COIN_PACK_NAMES = { "小袋金币", "一箱金币", "金币宝库" }
E.COIN_PACK_ROBUX = { 49, 129, 299 } -- 占位价格
E.ROBOT_ROBUX = { 9, 19, 49, 99 } -- 机器人直购价格（按稀有度，占位）
E.ROBOT_PRODUCTS = {} -- [机器人 ID] = 开发者商品 ID

return E
