--[[
	CrashShow · P1 第 17 项 华丽坠毁 + 维修无人机（ReplicatedStorage.OrbitShared.CrashShow）
	客户端表现。没接住（landing = "crash"）时火箭落地那一刻（12-08 用户：立即坠毁，去掉原来 0–0.6 s 的倾倒）：
	  0.0      爆炸：白热闪光 + 主火球（核心黄白、外层橙 → 暗红，0.9 s 膨胀上浮淡出）+ 白色半透明气浪球（0.3 s 冲到 22 格）
	           + 橙 / 白两道地面冲击环 + 火花 / 弹跳火星 + 橙烟 + 强震；台面留一块焦痕（修好时淡出）
	  0.15     二次爆：偏一侧的小火球 + 冲击环 + 补震
	  0.2–2.0  黑烟柱往上翻（小蘑菇云）；0.5–2.9 台面低烟
	           火箭拆成发动机 / 燃料舱 / 鼻锥 / 四片尾翼，各自带速度和自转飞出去，落到台面 / 地面弹跳、冒烟，落过地的冒小火苗；
	           另有 14 块金属碎块 / 余烬拖烟飞出，2.4–2.9 缩小消失
	  2.2–2.9  维修无人机从组装舱上空飞来（四旋翼转动、上下浮动），悬停在台上方
	  2.9–4.5  青色修复光锥照住发射台；部件一件件（间隔 0.12 s）沿弧线飞回原位，卡上时冒火花；
	           无人机焊接臂迸蓝白焊花
	  全部归位：青色爆闪「修好了」；4.6–5.2 无人机升空飞走
	维修无人机（原画 E1 还没画，按组装舱龙门吊的造型语言设计）：深蓝机身 + 白色顶壳 + 橙色饰条，
	  四个机臂 + 半透明旋翼盘，机腹青色「眼睛」+ 点光源，机腹一支小焊接臂；约 6 × 1.6 × 6
	X.buildDrone(cf, parent) → 无人机 Model；X.play(launchArea, rocket, opts)：跑完整段（阻塞约 5.3 s）
	opts.droneFrom：无人机出发点（默认组装舱上空）
	F6（12-02，美术）维修改由玩家自己的机器人来（逻辑传 opts.robot = 机器人 ID）：
	  2.2–2.9  跟随在玩家身边的那只（_RobotFollow 里本玩家、同 ID 的模型）先隐藏，换成 1.8 倍的同款从它的位置飞到
	           发射台靠玩家一侧、火箭半高处，面朝火箭
	  2.9–4.5  绕火箭转 120°，工具头（ToolTip）射出稀有度颜色的修复光束，光束落点在火箭上下扫，落点冒火花（传说加彩虹火花）；
	           部件照旧一件件飞回
	  4.5–4.9  修好后原地开心转一圈；4.9–5.4 飞回玩家身边，换回跟随模型
	没有机器人（只会是首航）opts.rebuild = true：「回舱重组」
	  2.2–3.0  组装舱射出青色牵引光束，碎片一块块被吸进舱里；3.0–3.6 舱里焊花 + 闪光（重新组装）
	  3.7–4.9  部件从舱里沿高弧线一件件飞回发射台、卡位火花，最后青色爆闪
	两种都和原来一样阻塞约 5.4 s，结束后火箭直立在台上、支架合拢。没有 RobotKit 时退回无人机。
	F6 多机器人（12-04，用户：装备几个机器人就有几个一起修）：opts.robots = { id1, id2, … }（逻辑按稀有度高在前传，最多 5 只，多的忽略）；
	  兼容旧的 opts.robot（单个 ID 或列表）。这里还会按稀有度再排一次（同稀有度保持传入顺序）。
	  稀有度最高的那只做主修位：1.8 倍，站玩家一侧、火箭半高，绕火箭转 60°，光束最粗、火花最多；
	  第 2 只 1.45 倍站左侧（−75°、火箭 0.35 高），第 3 只站右侧（+75°、0.8 高），离火箭 7.5（避开支架立柱），第 4 / 5 只站火箭背后两侧（±150°、0.5 / 0.7 高），
	  各自小幅左右摆、光束细一些；
	  各只出发 / 开光束 / 庆祝 / 飞回错开 0.12 s（4–5 只时 0.08 s），光束扫的相位也错开；修理段仍是 2.9–4.5 s，总长不变。
	  每只都优先从本玩家同 ID 的跟随模型位置飞出（同 ID 有两只就各取一只），结束换回跟随模型。
]]

local B = require(script.Parent.BuildLib)
local FX = require(script.Parent.ShowFX)
local VS = require(script.Parent.VisitorShow)
local CA = require(script.Parent.CatchArms)
local CatchShow = require(script.Parent.CatchShow)
local RK = require(script.Parent.RocketKit)
local CS = game:GetService("CollectionService")
local RobotKit = script.Parent:FindFirstChild("RobotKit") and require(script.Parent.RobotKit)

local V = Vector3.new
local hex = B.hex
local X = {}
local CYAN = hex("6FD4FF")

local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x)
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end

local function folder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_ShowFX"
		f.Archivable = false
		f.Parent = workspace
	end
	return f
end

------------------------------------------------------------------ 维修无人机
function X.buildDrone(cf, parent)
	local C = B.C
	local m = B.model("RepairDrone")
	local NEON = Enum.Material.Neon
	-- 机身：深蓝底壳 + 白色顶壳 + 橙色饰条
	B.box(V(3.2, 0.9, 3.2), cf, { Name = "Body", Color = hex("2F365F") }, m)
	B.box(V(2.6, 0.4, 2.6), cf * CFrame.new(0, 0.62, 0), { Name = "TopShell", Color = C.white }, m)
	B.box(V(3.26, 0.18, 3.26), cf * CFrame.new(0, -0.1, 0), { Name = "Trim", Color = C.orange }, m)
	B.box(V(0.5, 0.2, 0.5), cf * CFrame.new(0, 0.92, 0), { Name = "StatusLight", Color = hex("3BD85C"), Material = NEON }, m)
	-- 四个机臂 + 电机 + 旋翼
	for _, d in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local tip = cf * CFrame.new(d[1] * 2.6, 0.2, d[2] * 2.6)
		B.beamBetween((cf * CFrame.new(d[1] * 1.2, 0.2, d[2] * 1.2)).Position, tip.Position, 0.4, 0.3, { Name = "Arm", Color = hex("2F365F") }, m)
		B.cylAt(0.7, 0, 0.6, tip * CFrame.new(0, -0.2, 0), { Name = "Motor", Color = hex("6E7CC4") }, m)
		B.box(V(0.3, 0.3, 0.3), tip * CFrame.new(0, -0.35, 0), { Name = "MotorTip", Color = C.orange }, m)
		local rotor = B.model("Rotor", m)
		B.cylAt(2.6, 0.45, 0.06, tip, { Name = "Disc", Color = hex("C9CEDE"), Transparency = 0.6 }, rotor)
		B.box(V(2.4, 0.05, 0.22), tip * CFrame.new(0, 0.5, 0), { Name = "Blade", Color = hex("E6E9F5") }, rotor)
		rotor.WorldPivot = tip
		rotor:SetAttribute("SpinSpeed", 40)
		CS:AddTag(rotor, "SpinFX")
	end
	-- 机腹「眼睛」+ 光
	local eye = B.ball(1.0, cf * CFrame.new(0, -0.65, 0), { Name = "Eye", Color = CYAN, Material = NEON }, m)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = CYAN, 16, 1.5
	l.Parent = eye
	-- 焊接臂（机腹一侧斜向下）+ 焊枪尖
	local a0 = (cf * CFrame.new(1.0, -0.5, 0)).Position
	local a1 = (cf * CFrame.new(1.6, -1.6, 0)).Position
	B.beamBetween(a0, a1, 0.25, 0.25, { Name = "WeldArm", Color = C.white }, m)
	B.ball(0.35, CFrame.new(a0), { Name = "WeldJoint", Color = C.orange }, m)
	B.ball(0.3, CFrame.new(a1), { Name = "WeldTip", Color = hex("D9F3FF"), Material = NEON }, m)
	B.decoAll(m)
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

------------------------------------------------------------------ 拆分火箭（发动机 / 燃料舱 / 鼻锥 / 四片尾翼 各自一组）
local function splitRocket(rocket)
	local pivot = rocket:GetPivot()
	local groups = {}
	local function add(name, parts)
		if #parts == 0 then return end
		-- 组中心 = 零件位置平均
		local c = Vector3.zero
		for _, p in ipairs(parts) do c += p.Position end
		c /= #parts
		local g = { name = name, cf = (pivot - pivot.Position) + c, parts = {} }
		for _, p in ipairs(parts) do table.insert(g.parts, { part = p, rel = g.cf:ToObjectSpace(p.CFrame) }) end
		g.home = g.cf
		table.insert(groups, g)
	end
	for _, ch in ipairs(rocket:GetChildren()) do
		if ch:IsA("Model") and ch.Name ~= "Flame" then
			local parts = {}
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("BasePart") and d.Transparency < 1 then table.insert(parts, d) end
			end
			if ch.Name == "Fins" then
				local quad = { {}, {}, {}, {} }
				for _, p in ipairs(parts) do
					local l = pivot:PointToObjectSpace(p.Position)
					local k = math.floor((math.atan2(l.X, l.Z) % (math.pi * 2)) / (math.pi / 2)) + 1
					table.insert(quad[math.clamp(k, 1, 4)], p)
				end
				for i, q in ipairs(quad) do add("Fin" .. i, q) end
			else
				add(ch.Name, parts)
			end
		end
	end
	return groups
end

local function place(g)
	for _, r in ipairs(g.parts) do r.part.CFrame = g.cf * r.rel end
end

------------------------------------------------------------------ F6 机器人维修 / 回舱重组 用到的小工具
-- 本玩家正在跟随的同款机器人（逻辑 RobotFollow 生成在 workspace._RobotFollow，名字 Robot_<玩家名>_<序号>）
local function followCopy(id, used)
	local f = workspace:FindFirstChild("_RobotFollow")
	local lp = game:GetService("Players").LocalPlayer
	if not (f and lp) then return nil end
	for _, m in ipairs(f:GetChildren()) do
		if m:GetAttribute("RobotId") == id and string.find(m.Name, "_" .. lp.Name .. "_", 1, true) and not (used and used[m]) then return m end
	end
	return nil
end
-- 隐藏 / 恢复一个模型（零件用 LocalTransparencyModifier，特效记下原来的 Enabled）
local function hideModel(m)
	local st = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			st[d] = d.Enabled
			d.Enabled = false
		end
	end
	return st
end
local function showModel(m, st)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end
	end
	for d, on in pairs(st or {}) do if d.Parent then d.Enabled = on end end
end
local function rarityColor(id)
	local r = (id:match("^limited") or id == "kun") and 4 or tonumber(id:match("_(%d)$")) or 1
	return RobotKit.RARITY_COLOR[r] or CYAN, r
end
local function anchorPart(name)
	local an = Instance.new("Part")
	an.Name = name
	an.Anchored, an.CanCollide, an.CanQuery, an.CanTouch = true, false, false, false
	an.Transparency = 1
	an.Size = V(0.2, 0.2, 0.2)
	an.Parent = folder()
	return an
end
local RAINBOW = { hex("FF5E7A"), hex("FFD050"), hex("7CF29A"), hex("4FB8FF"), hex("B46BFF") }

------------------------------------------------------------------ 整段
function X.play(area, rocket, opts)
	opts = opts or {}
	local hole = area:FindFirstChild("LaunchPad") and area.LaunchPad:FindFirstChild("FlameHole")
	local deck = hole and (hole.Position + V(0, hole.Size.X / 2, 0)) or rocket:GetPivot().Position
	local home = rocket:GetPivot()
	local h = rocket:GetAttribute("Height") or 12
	-- 无人机出发点：组装舱上空（默认）
	local bay = area.Parent and area.Parent:FindFirstChild("AssemblyBay")
	local from = opts.droneFrom or ((bay and bay:GetPivot().Position or deck + V(30, 0, 20)) + V(0, 26, 0))
	local at = deck + V(0, h + 8, 0)
	-- F6：维修方式
	local ids = (type(opts.robots) == "table" and #opts.robots > 0 and opts.robots)
		or (type(opts.robot) == "table" and opts.robot) or (opts.robot and { opts.robot }) or {}
	local mode = (#ids > 0 and RobotKit) and "robot" or (opts.rebuild and "rebuild") or "drone"
	local bots, side = {}, nil
	local R_ORBIT = 6.5
	-- 槽位：a0 = 相对玩家一侧的角度，k = 火箭高度比例，sw = 修理时的摆动 / 转动角度，sc = 缩放
	local SLOTS = {
		{ a0 = 0, k = 0.55, sw = math.pi / 3, sc = 1.8, r = R_ORBIT, main = true },
		{ a0 = -math.rad(75), k = 0.35, sw = math.rad(18), sc = 1.45, r = R_ORBIT + 1 },
		{ a0 = math.rad(75), k = 0.8, sw = math.rad(18), sc = 1.45, r = R_ORBIT + 1 },
		{ a0 = math.rad(150), k = 0.5, sw = math.rad(14), sc = 1.3, r = R_ORBIT + 1 },
		{ a0 = -math.rad(150), k = 0.7, sw = math.rad(14), sc = 1.3, r = R_ORBIT + 1 },
	}
	if mode == "robot" then
		local list = {}
		for i, id in ipairs(ids) do
			if i > #SLOTS then break end
			local col, rar = rarityColor(id)
			table.insert(list, { id = id, color = col, rar = rar, order = i })
		end
		table.sort(list, function(a, b) if a.rar ~= b.rar then return a.rar > b.rar end return a.order < b.order end)
		local lp = game:GetService("Players").LocalPlayer
		local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local used = {}
		for i, b in ipairs(list) do
			b.slot = SLOTS[i]
			b.delay = (i - 1) * (#list > 3 and 0.08 or 0.12) -- 4–5 只时错开缩小，尾巴不超过 0.32 s
			b.copy = followCopy(b.id, used)
			if b.copy then used[b.copy] = true end
			b.from = (b.copy and b.copy:GetPivot().Position) or opts.robotFrom or (root and root.Position + V(3, 3, 3)) or from
			b.nextWeld = 0
			bots[i] = b
		end
		side = (bots[1].from - deck) * V(1, 0, 1)
		side = side.Magnitude > 0.5 and side.Unit or V(1, 0, 0)
	end
	local function station(a, b)
		local d = CFrame.Angles(0, b.slot.a0 + a, 0):VectorToWorldSpace(side)
		return deck + d * b.slot.r + V(0, h * b.slot.k, 0)
	end
	local bayP = (bay and bay:GetPivot().Position or from - V(0, 20, 0)) + V(0, 5, 0)
	local REPAIR0 = mode == "rebuild" and 3.7 or 2.9 -- 部件开始飞回
	local ARC = mode == "rebuild" and 9 or 4
	local tractor
	local g_printed = false

	-- 先按直立姿态拆组（部件飞回时回到这里），记下嵌套模型轴心，暂停全息环自转
	local groups = splitRocket(rocket)
	local subPivots, spins = {}, {}
	for _, d in ipairs(rocket:GetDescendants()) do
		if d:IsA("Model") then
			subPivots[d] = home:ToObjectSpace(d:GetPivot())
			if CS:HasTag(d, "SpinFX") then
				table.insert(spins, d)
				CS:RemoveTag(d, "SpinFX")
			end
		end
	end
	-- 12-08 用户：没接住落地那一刻立即爆炸（去掉原来 0–0.6 s 的倾倒），爆炸做足
	-- 0.00 爆炸：白热闪光 + 主火球（核心黄白 → 外层橙 → 暗红淡出）+ 气浪球 + 两道地面冲击环 + 火花 / 火星 + 黑烟柱 + 强震
	-- 0.15 二次爆（偏一侧的小火球 + 一道冲击环 + 补震）；碎片 / 金属碎块拖烟飞出，落地冒小火；台面留焦痕，修好时消失
	local c = deck + V(0, 3, 0)
	-- 发光按规范第 2 节压着用：闪光短、橙色压深，Neon 火球带透明，避免被 Bloom 推成一片黄白
	FX.flash(c, hex("FFE6B8"), 70, 9, 0.3) -- 白热：近处一瞬发亮
	FX.flash(c, hex("FF7A2E"), 60, 5, 1.2) -- 橙色余光
	FX.sparks(c, 120, 2.2)
	FX.chunks(c, 24, 1.8)
	FX.puff(c, 16, hex("FF8A3D"), 12, 6, { life = 0.8, light = 1, influence = 0, t0 = 0.05 })
	FX.puff(c, 28, hex("24242C"), 12, 8, { life = 2.8, influence = 1, t0 = 0.15 })
	FX.ring(CFrame.new(deck + V(0, 0.12, 0)), 2, 26, hex("FF8A3D"), 0.55, { width = 1.4 })
	FX.ring(CFrame.new(deck + V(0, 0.14, 0)), 1, 16, hex("FFF1C8"), 0.35, { width = 0.6, t0 = 0.3 })
	FX.shake(deck, 1.7, 0.9)
	VS.knock(deck, 30) -- 爆炸掀翻附近的访客；爬起走回去后欢呼（看机器人修火箭）
	VS.cheer(deck, 2.5)
	local function ball(name, color, material, transparency)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Ball
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = material or Enum.Material.Neon
		p.Color = color
		p.Transparency = transparency or 0
		p.Size = V(1, 1, 1)
		p.CFrame = CFrame.new(c)
		p.Parent = folder()
		return p
	end
	-- 火球：fb 外层（橙 → 暗红）、core 核心（黄白）、shock 气浪球（白色半透明，0.25 s 冲到 22 格）、fb2 二次爆
	local FB_HOT, FB_MID, FB_DARK = hex("FF8A2A"), hex("E8501C"), hex("5A1A12")
	local fb = ball("Fireball", FB_HOT)
	local core = ball("FireballCore", hex("FFE2A0"), nil, 0.15)
	-- 气浪球用 SmoothPlastic 半透明（ForceField / Glass 会让背后的火球不渲染，规范 1.4）
	local shock = ball("Shockwave", hex("FFF4E8"), Enum.Material.SmoothPlastic, 0.75)
	local side2 = CFrame.Angles(0, math.random() * math.pi * 2, 0):VectorToWorldSpace(V(2.6, 0, 0))
	local c2 = c + side2 + V(0, 1.2, 0)
	local fb2 = ball("Fireball2", FB_HOT, nil, 1)
	local boom2 = false
	-- 焦痕：台面上一块深色圆斑（中心离台面 0.05、厚 0.05，不和台面共面），修好时淡出
	local scorch = Instance.new("Part")
	scorch.Name = "Scorch"
	scorch.Shape = Enum.PartType.Cylinder
	scorch.Anchored, scorch.CanCollide, scorch.CanQuery, scorch.CanTouch, scorch.CastShadow = true, false, false, false, false
	scorch.Material = Enum.Material.SmoothPlastic
	scorch.Color = hex("1C1714")
	scorch.Transparency = 0.2
	scorch.Size = V(0.05, 11, 11)
	scorch.CFrame = CFrame.new(deck + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2) -- 底面离台面 0.025
	scorch.Parent = folder()
	local scorchFade -- 修好时刻
	-- 金属碎块：深色小块 + 少量发光余烬，客户端逐帧算重力和反弹，拖烟，2.4–2.9 s 缩小消失
	local debris = {}
	for i = 1, 14 do
		local hot = i <= 4
		local p = Instance.new(i % 3 == 0 and "WedgePart" or "Part")
		p.Name = "Debris"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = hot and Enum.Material.Neon or Enum.Material.Metal
		p.Color = hot and hex("FF8A3D") or (math.random() < 0.5 and hex("3A3D4A") or hex("5A5F70"))
		local s = 0.35 + math.random() * 0.6
		p.Size = V(s, s * (0.3 + math.random() * 0.5), s * (0.6 + math.random() * 0.8))
		p.CFrame = CFrame.new(c + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2)
		p.Parent = folder()
		local a = math.random() * math.pi * 2
		local out = 14 + math.random() * 20
		table.insert(debris, { part = p, size = p.Size, cf = p.CFrame,
			v = V(math.cos(a) * out, 16 + math.random() * 26, math.sin(a) * out),
			w = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20 })
	end
	for _, g in ipairs(groups) do
		g.v = V((math.random() - 0.5) * 42, 24 + math.random() * 26, (math.random() - 0.5) * 42)
		g.w = V((math.random() - 0.5) * 14, (math.random() - 0.5) * 14, (math.random() - 0.5) * 14)
	end
	local flame = rocket:FindFirstChild("Flame")
	if flame then
		for _, d in ipairs(flame:GetDescendants()) do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
		end
	end

	-- 无人机
	local drone
	local boomT = os.clock()
	local last = boomT
	local nextWeld = 0
	local done = false
	local beam
	local nextSmoke, nextLow
	while true do
		local now = os.clock()
		local dt = math.min(0.05, now - last)
		last = now
		local t = now - boomT -- 以落地爆炸为 0（12-08 起没有倾倒段，后面各段时间点不变，总长仍约 5.4 s）
		-- 主火球 0–0.9：先猛涨（三次缓出）再慢慢上浮；外层颜色 橙黄 → 橙红 → 暗红，核心更早淡掉
		local fu = clamp01(t / 0.9)
		if fb.Parent then
			local grow = 1 - (1 - math.min(1, t / 0.35)) ^ 3
			local rise = c + V(0, 3.5 * fu * fu, 0)
			fb.Size = V(1, 1, 1) * (3 + 15 * grow + 2 * fu)
			core.Size = fb.Size * (0.6 - 0.2 * fu)
			fb.Color = if fu < 0.4 then FB_HOT:Lerp(FB_MID, fu / 0.4) else FB_MID:Lerp(FB_DARK, (fu - 0.4) / 0.6)
			fb.Transparency = 0.25 + 0.75 * fu ^ 1.5
			core.Transparency = math.min(1, 0.15 + fu * 1.8)
			fb.CFrame, core.CFrame = CFrame.new(rise), CFrame.new(rise)
			if fu >= 1 then fb:Destroy() core:Destroy() end
		end
		-- 气浪球 0–0.3：冲到 22 格，同时变透明
		if shock.Parent then
			local su = clamp01(t / 0.3)
			shock.Size = V(1, 1, 1) * (4 + 40 * (1 - (1 - su) ^ 2))
			shock.Transparency = 0.75 + 0.25 * su
			if su >= 1 then shock:Destroy() end
		end
		-- 二次爆 0.15–0.75：偏一侧的小火球
		if t >= 0.15 and not boom2 then
			boom2 = true
			FX.flash(c2, hex("FFB070"), 50, 8, 0.6)
			FX.sparks(c2, 50, 1.5)
			FX.puff(c2, 10, hex("FF8A3D"), 9, 4, { life = 0.7, light = 1, influence = 0, t0 = 0.05 })
			FX.ring(CFrame.new(deck + side2 + V(0, 0.16, 0)), 1, 14, hex("FFB347"), 0.45, { width = 0.9 })
			FX.shake(deck, 0.9, 0.3)
		end
		if boom2 and fb2.Parent then
			local u2 = clamp01((t - 0.15) / 0.6)
			fb2.Size = V(1, 1, 1) * (2 + 8 * (1 - (1 - math.min(1, u2 * 2.5)) ^ 3))
			fb2.Color = FB_HOT:Lerp(FB_DARK, u2)
			fb2.Transparency = 0.25 + 0.75 * u2 ^ 1.4
			fb2.CFrame = CFrame.new(c2 + V(0, 2 * u2, 0))
			if u2 >= 1 then fb2:Destroy() end
		end
		-- 黑烟柱 0.2–2.0：每 0.12 s 往上补一团，越往上越大，像小蘑菇云；台面低烟 0.5–2.9
		if t >= 0.2 and t < 2.0 and now >= (nextSmoke or 0) then
			nextSmoke = now + 0.12
			local hgt = 2 + t * 7
			FX.puff(deck + V((math.random() - 0.5) * 3, hgt, (math.random() - 0.5) * 3), 2, hex("2A2A33"), 3, 5 + t * 3,
				{ life = 1.8, influence = 1, t0 = 0.25, acc = V(0, 4, 0) })
		end
		if t >= 0.5 and t < 2.9 and now >= (nextLow or 0) then
			nextLow = now + 0.25
			local a = math.random() * math.pi * 2
			FX.puff(deck + V(math.cos(a) * 4, 0.6, math.sin(a) * 4), 1, hex("4A4A55"), 2, 4, { life = 1.6, influence = 1, t0 = 0.45, acc = V(0, 0.6, 0) })
		end
		-- 金属碎块：拖烟飞出、弹跳，2.4–2.9 缩小消失
		for _, b in ipairs(debris) do
			if b.part.Parent then
				b.v += V(0, -70 * dt, 0)
				local p = b.cf.Position + b.v * dt
				local d = Vector2.new(p.X - deck.X, p.Z - deck.Z).Magnitude
				local floor = ((d < 7.6) and deck.Y or (deck.Y - 1.5)) + b.size.Y / 2 + 0.03 -- 落地后离台面 0.03，不共面
				if p.Y < floor and b.v.Y < 0 then
					p = V(p.X, floor, p.Z)
					b.v = V(b.v.X * 0.6, -b.v.Y * 0.35, b.v.Z * 0.6)
					b.w *= 0.5
				end
				b.cf = CFrame.new(p) * (b.cf - b.cf.Position) * CFrame.Angles(b.w.X * dt, b.w.Y * dt, b.w.Z * dt)
				local k = 1 - smooth((t - 2.4) / 0.5)
				b.part.Size = b.size * math.max(0.05, k)
				b.part.CFrame = b.cf
				if b.v.Magnitude > 8 and math.random() < 0.35 then
					FX.puff(p, 1, hex("3A3A44"), 1, 1.4, { life = 0.7, influence = 1, t0 = 0.3 })
				end
				if k <= 0 then b.part:Destroy() end
			end
		end
		-- 焦痕：修好时 0.4 s 淡出
		if scorch.Parent and scorchFade then
			local su = clamp01((now - scorchFade) / 0.4)
			scorch.Transparency = 0.2 + 0.8 * su
			if su >= 1 then scorch:Destroy() end
		end
		-- 碎片弹跳（2.9 s 前）
		if t < (mode == "rebuild" and 2.2 or 2.9) then
			for _, g in ipairs(groups) do
				g.v += V(0, -70 * dt, 0)
				local p = g.cf.Position + g.v * dt
				local d = Vector2.new(p.X - deck.X, p.Z - deck.Z).Magnitude
				local floor = ((d < 7.6) and deck.Y or (deck.Y - 1.5)) + 0.6
				if p.Y < floor and g.v.Y < 0 then
					p = V(p.X, floor, p.Z)
					g.v = V(g.v.X * 0.7, -g.v.Y * 0.4, g.v.Z * 0.7)
					g.w *= 0.6
					g.landed = true
				end
				g.cf = CFrame.new(p) * (g.cf - g.cf.Position) * CFrame.Angles(g.w.X * dt, g.w.Y * dt, g.w.Z * dt)
				place(g)
				if math.random() < 0.12 then FX.puff(p, 1, hex("3A3A44"), 2, 2.4, { life = 1.2, influence = 1 }) end
				-- 余火：落过地的部件冒小火苗（2.6 s 前）
				if g.landed and t < 2.6 and math.random() < 0.18 then
					FX.puff(p + V(0, 0.4, 0), 1, hex("FF7A2E"), 3, 1.6, { life = 0.45, light = 1, influence = 0, t0 = 0.1, acc = V(0, 9, 0), spread = 25 })
				end
			end
		end
		-- 无人机 2.2–5.2
		if mode == "drone" and t >= 2.2 and not drone then
			drone = X.buildDrone(CFrame.new(from), folder())
		end
		if drone then
			local u = smooth((t - 2.2) / 0.7)
			local away = smooth((t - 4.6) / 0.6)
			local p = from:Lerp(at, u) + V(0, away * 30 + math.sin(t * 6) * 0.3, 0)
			local face = CFrame.lookAt(p, p + (at - from) * V(1, 0, 1) + V(0.001, 0, 0))
			drone:PivotTo(face * CFrame.Angles(math.rad(-10) * (1 - u) + math.rad(8) * away, 0, 0))
			if t >= 5.2 then drone:Destroy() drone = nil break end
		end
		-- F6 机器人维修（1–5 只，主修位 = 稀有度最高）
		if mode == "robot" then
			for i, b in ipairs(bots) do
				local tb = t - b.delay -- 这只的本地时间
				if tb >= 2.2 and not b.model and not b.gone then
					local ok, r = pcall(function() return RobotKit.build(b.id) end)
					if ok then
						r:ScaleTo(b.slot.sc) -- 进 DataModel 前缩放（SpinFX 进场时才记相对位置）
						r:PivotTo(CFrame.new(b.from))
						r.Parent = folder()
						b.model = r
						if b.copy then b.state = hideModel(b.copy) end
						FX.sparks(b.from, b.slot.main and 12 or 7, 0.5, { Color3.new(1, 1, 1), b.color })
					else
						b.gone = true
					end
				end
				local robot = b.model
				if robot then
					local sw = b.slot.sw
					local p
					local a = 0
					if tb < 2.9 then
						local u = smooth((tb - 2.2) / 0.7)
						p = b.from:Lerp(station(0, b), u) + V(0, math.sin(u * math.pi) * 4, 0)
					elseif tb < 4.5 then
						if b.slot.main then
							a = smooth((tb - 2.9) / 1.6) * sw
						else
							a = math.sin((tb - 2.9) * 2.4 + i) * sw
						end
						p = station(a, b) + V(0, math.sin(t * 3 + i * 1.7) * 0.3, 0)
					else
						a = b.slot.main and sw or 0
						if tb < 4.9 then
							p = station(a, b)
						else
							local back = (b.copy and b.copy.Parent and b.copy:GetPivot().Position) or b.from
							local u = smooth((tb - 4.9) / 0.5)
							p = station(a, b):Lerp(back, u) + V(0, math.sin(u * math.pi) * 3, 0)
						end
					end
					local look = V(deck.X, p.Y, deck.Z)
					local face = CFrame.lookAt(p, look + (p - look).Unit * -0.001 + V(0.0001, 0, 0))
					if tb >= 4.5 and tb < 4.9 then face *= CFrame.Angles(0, smooth((tb - 4.5) / 0.4) * math.pi * 2, 0) end
					robot:PivotTo(face)
					-- 修复光束：工具头 → 火箭上下扫（各只相位错开）
					if tb >= 2.9 and tb < 4.5 then
						local tipA = robot:FindFirstChild("ToolTip", true)
						if not b.beam then
							local an = anchorPart("RobotRepairBeam")
							local a1 = Instance.new("Attachment")
							a1.Parent = an
							local bm = Instance.new("Beam")
							bm.Attachment0 = tipA
							bm.Attachment1 = a1
							bm.Color = ColorSequence.new(Color3.new(1, 1, 1), b.color)
							if b.slot.main then bm.Width0, bm.Width1 = 0.35, 2.6 else bm.Width0, bm.Width1 = 0.25, 1.5 end
							bm.LightEmission, bm.LightInfluence = 1, 0
							bm.FaceCamera = true
							bm.Parent = an
							b.beam = { part = an, beam = bm }
						end
						local ph = (tb - 2.9) * (b.slot.main and 5 or 6.5) + (i - 1) * 2.1
						local yy = deck.Y + h * (0.12 + 0.76 * (0.5 + 0.5 * math.sin(ph)))
						b.beam.part.CFrame = CFrame.new(deck.X, yy, deck.Z) + (p - V(deck.X, p.Y, deck.Z)).Unit * 1.2
						b.beam.beam.Transparency = NumberSequence.new((b.slot.main and 0.25 or 0.35) + math.sin(t * 24 + i) * 0.08)
						if now >= b.nextWeld then
							b.nextWeld = now + (b.slot.main and 0.07 or 0.11)
							FX.sparks(b.beam.part.Position, b.slot.main and 5 or 3, b.slot.main and 0.5 or 0.35, b.rar >= 4 and RAINBOW or { Color3.new(1, 1, 1), b.color })
						end
					elseif b.beam then
						b.beam.part:Destroy()
						b.beam = nil
					end
					if tb >= 4.5 and not b.cheered then
						b.cheered = true
						FX.sparks(p, b.slot.main and 20 or 10, b.slot.main and 0.7 or 0.5, b.rar >= 4 and RAINBOW or { Color3.new(1, 1, 1), b.color })
					end
					if tb >= 5.4 then
						robot:Destroy()
						b.model = nil
						b.gone = true
						if b.copy then showModel(b.copy, b.state) b.copy = nil end
					end
				end
			end
			-- 一只都建不出来（2.9 s 前全部失败）：退回无人机
			if t < 2.9 then
				local alive = false
				for _, b in ipairs(bots) do alive = alive or not b.gone end
				if not alive then mode = "drone" end
			end
		end
		-- F6 回舱重组：牵引光束 + 碎片吸进组装舱 + 舱内焊花
		if mode == "rebuild" then
			if t >= 2.2 and t < 4.6 then
				if not tractor then
					local an = anchorPart("TractorBeam")
					local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
					a0.Parent, a1.Parent = an, an
					local bm = Instance.new("Beam")
					bm.Attachment0, bm.Attachment1 = a0, a1
					bm.Color = ColorSequence.new(Color3.new(1, 1, 1), CYAN)
					bm.Width0, bm.Width1 = 2.5, 6
					bm.LightEmission, bm.LightInfluence = 1, 0
					bm.FaceCamera = true
					bm.Parent = an
					tractor = { part = an, a0 = a0, a1 = a1, beam = bm }
				end
				tractor.part.CFrame = CFrame.new(bayP)
				tractor.a1.WorldPosition = deck + V(0, 1, 0)
				local k = math.min(1, (t - 2.2) / 0.2) * (1 - clamp01((t - 4.3) / 0.3))
				tractor.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.55 * k), NumberSequenceKeypoint.new(1, 1 - 0.3 * k) })
			elseif tractor then
				tractor.part:Destroy()
				tractor = nil
			end
			-- 2.2–3.0 碎片被吸走
			if t >= 2.2 and t < REPAIR0 then
				for i, g in ipairs(groups) do
					if not g.sucked then
						local u = clamp01((t - (2.2 + (i - 1) * 0.06)) / 0.6)
						if u > 0 then
							if not g.suck0 then g.suck0 = g.cf end
							local e = smooth(u)
							local p = g.suck0.Position:Lerp(bayP, e) + V(0, math.sin(e * math.pi) * 5, 0)
							g.cf = (g.suck0 - g.suck0.Position) * CFrame.Angles(0, e * 6, 0) + p
							place(g)
							if u >= 1 then
								g.sucked = true
								for _, r in ipairs(g.parts) do r.part.LocalTransparencyModifier = 1 end
								FX.sparks(bayP, 6, 0.4, { Color3.new(1, 1, 1), CYAN })
							end
						end
					end
				end
			end
			-- 3.0–3.6 舱里重新组装
			if t >= 3.0 and t < 3.6 and now >= nextWeld then
				nextWeld = now + 0.12
				FX.sparks(bayP + V((math.random() - 0.5) * 3, -2, (math.random() - 0.5) * 3), 10, 0.6, { Color3.new(1, 1, 1), hex("7CC0FF") })
				if not g_printed then
					g_printed = true
					FX.flash(bayP, CYAN, 24, 4, 0.6)
					FX.ring(CFrame.new(bayP - V(0, 4.8, 0)), 1, 7, CYAN, 0.6, { width = 0.4 })
				end
			end
		end
		-- 修复光锥 2.9–4.5（无人机）
		if mode == "drone" and t >= 2.9 and t < 4.5 then
			if not beam then
				local an = Instance.new("Part")
				an.Name = "RepairBeam"
				an.Anchored, an.CanCollide, an.CanQuery, an.CanTouch = true, false, false, false
				an.Transparency = 1
				an.Size = V(0.2, 0.2, 0.2)
				an.Parent = folder()
				local cone = Instance.new("ConeHandleAdornment")
				cone.Adornee = an
				cone.Color3 = CYAN
				cone.Radius = 5
				cone.Height = h + 7.5
				cone.ZIndex = 0
				cone.Parent = an
				beam = { part = an, cone = cone }
			end
			-- 光锥：尖端在无人机眼睛，底面在台面
			local top = at - V(0, 0.65, 0)
			beam.part.CFrame = CFrame.lookAt(deck, top)
			beam.cone.Height = (top - deck).Magnitude
			beam.cone.Transparency = 0.72 + math.sin(t * 20) * 0.06
			-- 焊花
			if drone and now >= nextWeld then
				nextWeld = now + 0.08
				local tip = drone:FindFirstChild("WeldTip")
				if tip then FX.sparks(tip.Position, 5, 0.5, { Color3.new(1, 1, 1), hex("7CC0FF") }) end
			end
		elseif mode == "drone" and beam then
			beam.part:Destroy()
			beam = nil
		end
		-- 部件飞回（无人机 / 机器人 2.9 起；回舱重组 3.7 起，从舱里出来）
		if t >= REPAIR0 then
			for i, g in ipairs(groups) do
				if not g.back then
					local u = clamp01((t - (REPAIR0 + (i - 1) * (mode == "rebuild" and 0.1 or 0.12))) / 0.7)
					if u > 0 then
						if not g.from then
							if mode == "rebuild" then
								g.from = (g.home - g.home.Position) + bayP
								for _, r in ipairs(g.parts) do r.part.LocalTransparencyModifier = 0 end
							else
								g.from = g.cf
							end
						end
						local e = smooth(u)
						local p = g.from.Position:Lerp(g.home.Position, e) + V(0, math.sin(e * math.pi) * ARC, 0)
						g.cf = (g.from - g.from.Position):Lerp(g.home - g.home.Position, e) + p
						place(g)
						if u >= 1 then
							g.back = true
							g.cf = g.home
							place(g)
							FX.sparks(g.home.Position, 10, 0.5, { Color3.new(1, 1, 1), CYAN })
						end
					end
				end
			end
			if not done then
				local all = true
				for _, g in ipairs(groups) do all = all and g.back == true end
				if all then
					done = true
					rocket.WorldPivot = home -- 零件已逐个摆好，只把轴心放回
					scorchFade = os.clock()
					FX.puff(deck + V(0, h * 0.5, 0), 20, CYAN, 10, 2.4, { light = 1, influence = 0, life = 0.9, t0 = 0.2 })
					FX.flash(deck + V(0, h * 0.5, 0), CYAN, 30, 5, 0.6)
					FX.ring(CFrame.new(deck + V(0, 0.15, 0)), 2, 10, CYAN, 0.6, { width = 0.6 })
				end
			end
		end
		local tEnd = 5.4 + ((mode == "robot" and #bots > 1) and bots[#bots].delay or 0)
		if t > tEnd then break end
		task.wait()
	end
	if drone then drone:Destroy() end
	for _, p in ipairs({ fb, core, shock, fb2, scorch }) do p:Destroy() end
	for _, b in ipairs(debris) do b.part:Destroy() end
	if beam then beam.part:Destroy() end
	if tractor then tractor.part:Destroy() end
	for _, b in ipairs(bots) do
		if b.beam then b.beam.part:Destroy() end
		if b.model then b.model:Destroy() end
		if b.copy then showModel(b.copy, b.state) end
	end
	for _, g in ipairs(groups) do
		g.cf = g.home
		place(g)
		for _, r in ipairs(g.parts) do r.part.LocalTransparencyModifier = 0 end
	end
	rocket.WorldPivot = home
	for d, rel in pairs(subPivots) do
		if d.Parent then d.WorldPivot = home * rel end
	end
	for _, d in ipairs(spins) do
		if d.Parent then CS:AddTag(d, "SpinFX") end
	end
	if flame then
		for _, d in ipairs(flame:GetDescendants()) do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end
		end
	end
	-- 修好后回收支架合拢（按火箭实际宽度）；带太阳翼的先折翼（12-04，和正常接住后一样折着停在台上）
	local arms = area:FindFirstChild("CatchArms")
	if RK.hasWings(rocket) and not RK.wingsFolded(rocket) then
		RK.setWings(rocket, true, CatchShow.FOLD)
		task.wait(CatchShow.FOLD)
	end
	if arms then
		local from = arms:GetAttribute("Pose") or 1
		local to = CatchShow.fitClose(arms, rocket)
		local t1 = os.clock()
		while os.clock() - t1 < 0.25 do
			CA.setPose(arms, from + (to - from) * smooth((os.clock() - t1) / 0.25))
			task.wait()
		end
		CA.setPose(arms, to)
	end
end

return X
