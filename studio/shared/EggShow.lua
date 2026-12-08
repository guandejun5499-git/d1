--[[
	EggShow · F5 开蛋演出（美术，12-02）→ ReplicatedStorage.OrbitShared.EggShow
	客户端表现，不改数据。逻辑在服务器回 hatch 结果后调用，演出结束再弹 U6 结果页。
	  ES.play(opts)          阻塞跑完整段（抽 1 约 4.4 s，抽 3 约 5.3 s）
	  ES.prepare(opts) → S;  S:at(t) 按时间摆好蛋 / 裂片 / 机器人（编辑模式可逐帧检查）；S:finish() 清理
	opts：
	  stand   蛋台（家园 ShopSlots 里 ShopKind = "eggs" 的 Model）；演出在台顶（Tier2）上，台上展示蛋暂时隐藏
	  at      或直接给台面中心 CFrame（LookVector = 朝观众）
	  egg     蛋 ID（moon / jupiter / neptune）
	  robots  抽到的机器人 ID 列表（1 或 3 个）
	  camera  默认 true：镜头切到台前，演完还给玩家
	  onReveal(i, id)  第 i 只破壳时回调（逻辑可在这里亮结果卡 / 发公告）
	时间轴（抽 1）：
	  0.00–0.55 蛋从 9 格高处落到台上 → 冲击环 + 尘土 + 轻震，小回弹
	  0.80–2.00 摇晃越来越快，裂纹从淡到全亮，最后 0.4 s 裂纹变成稀有度颜色（悬念），裂缝冒火花
	  2.00      破壳：闪光 + 冲击环 + 火花，裂片沿 Dir 炸开、翻滚、淡出；按稀有度加料：
	              稀有+ 竖向光柱；史诗+ 纸屑；传说 全屏白闪 + 金色放射光芒旋转 + 彩虹纸屑 + 强震
	  2.00–2.70 机器人（1.35 倍）从蛋心升起，转一整圈面朝镜头，之后悬浮
	  4.40      收尾：机器人化成光点消失，镜头还原
	抽 3：三颗蛋并排同时落下、一起摇，按稀有度从低到高依次破壳（间隔 0.45 s），最好的最后出。
]]
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Shared = script.Parent
local EK = require(Shared.EggKit)
local RK = require(Shared.RobotKit)
local FX = require(Shared.ShowFX)
local Sound = require(Shared.SoundBank)

local V = Vector3.new
local CF = CFrame.new
local hex = Color3.fromHex
local NSK = NumberSequenceKeypoint.new
local RAINBOW = { hex("FF5E7A"), hex("FF9A2E"), hex("FFD050"), hex("7CF29A"), hex("4FB8FF"), hex("6C7BFF"), hex("B46BFF") }

local ES = {}
ES.DROP, ES.SHAKE0, ES.BURST, ES.GAP, ES.HOLD = 0.55, 0.8, 2.0, 0.45, 2.4
local DROP_H = 9
local ROBOT_SCALE = 1.35

local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end
local function live() return RunService:IsRunning() and RunService:IsClient() end

local function fxFolder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_ShowFX"
		f.Archivable = false
		f.Parent = workspace
	end
	return f
end
local function anchor(name, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = V(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = fxFolder()
	return p
end
local function fade(model, k)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = k end
	end
end
local function setFX(model, on)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then d.Enabled = on end
	end
end

-- 稀有度（和 RobotKit 一致：限定 / 活动按 4）
function ES.rarity(id)
	if not id then return 1 end
	if id:match("^limited") or id == "kun" then return 4 end
	return tonumber(id:match("_(%d)$")) or 1
end

------------------------------------------------------------------ 准备
function ES.prepare(opts)
	local S = setmetatable({ opts = opts, eggs = {}, hidden = {}, extras = {} }, { __index = ES })
	local at = opts.at
	if not at and opts.stand then
		local stand = opts.stand
		local top = stand:FindFirstChild("Tier2", true)
		local piv = stand:GetPivot()
		local p = top and (top.Position + V(0, top.Size.X / 2, 0)) or (piv.Position + V(0, 2.1, 0))
		at = CFrame.lookAt(p, p + piv.LookVector * V(1, 0, 1))
		-- 台上的展示蛋演出期间藏起来
		for _, d in ipairs(stand:GetDescendants()) do
			if d:IsA("BasePart") and (d.Name == "ShowEgg" or d.Name == "Crater") then
				table.insert(S.hidden, d)
				d.LocalTransparencyModifier = 1
			end
		end
	end
	S.stage = at
	local ids = opts.robots or {}
	local n = math.max(1, #ids)
	local f = Instance.new("Folder")
	f.Name = "_EggShow"
	f.Archivable = false
	f.Parent = fxFolder()
	S.folder = f
	-- 破壳顺序：稀有度从低到高（同级按原顺序）
	local order = {}
	for i = 1, n do order[i] = i end
	local rar = {}
	for i, id in ipairs(ids) do rar[i] = ES.rarity(id) end
	table.sort(order, function(a, b) if (rar[a] or 1) ~= (rar[b] or 1) then return (rar[a] or 1) < (rar[b] or 1) end return a < b end)
	for k, i in ipairs(order) do
		local x = n == 1 and 0 or (i - 2) * 3.0
		local base = at * CF(x, 0, 0)
		-- 蛋：本地 −Z 朝观众
		local pos = base.Position + V(0, 1.5, 0)
		local home = CFrame.lookAt(pos, pos + at.LookVector)
		local egg = EK.build(opts.egg or "moon")
		egg:PivotTo(home + V(0, DROP_H, 0))
		egg.Parent = f
		local cracks = {}
		for _, d in ipairs(egg:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "Crack" then table.insert(cracks, { part = d, color = d.Color, t = d.Transparency }) end
		end
		S.eggs[i] = {
			id = ids[i], egg = egg, home = home, base = base, cracks = cracks, rarity = rar[i] or 1,
			drop = (i - 1) * 0.08, burst = ES.BURST + (k - 1) * ES.GAP, landed = false, popped = false,
		}
	end
	S.total = ES.BURST + (n - 1) * ES.GAP + ES.HOLD
	S.n = n
	return S
end

------------------------------------------------------------------ 按时间摆位（纯摆位，事件在 play 里触发）
function ES.at(S, t)
	for _, e in pairs(S.eggs) do
		if e.egg.Parent then
			local td = t - e.drop
			local y
			if td < ES.DROP then
				local u = clamp01(td / ES.DROP)
				y = DROP_H * (1 - u * u)
			else
				local b = td - ES.DROP
				y = b < 0.25 and math.sin(b / 0.25 * math.pi) * 0.45 or 0
			end
			-- 摇晃：幅度和频率都越来越大，最后 0.25 s 小跳
			local ang, hop = 0, 0
			if t > ES.SHAKE0 and t < e.burst then
				local u = clamp01((t - ES.SHAKE0) / (e.burst - ES.SHAKE0))
				local amp = math.rad(3 + 13 * u * u)
				local freq = 16 + 22 * u
				ang = math.sin((t - ES.SHAKE0) * freq) * amp
				if e.burst - t < 0.25 then hop = math.sin((e.burst - t) / 0.25 * math.pi) * 0.35 end
				if live() and t >= (e.nextShake or 0) then -- 12-04 F13：摇晃咔嗒声，越晃越密、越高
					Sound.play("eggShake", nil, 1 + 0.3 * u)
					e.nextShake = t + 0.32 - 0.16 * u
				end
			end
			e.egg:PivotTo(e.home * CF(0, y + hop, 0) * CFrame.Angles(0, 0, ang) * CFrame.Angles(ang * 0.4, 0, 0))
			-- 裂纹：0.45 → 0，最后 0.4 s 变成稀有度色
			local cu = clamp01((t - ES.SHAKE0) / (e.burst - ES.SHAKE0))
			local rc = RK.RARITY_COLOR[e.rarity] or Color3.new(1, 1, 1)
			local ck = clamp01((t - (e.burst - 0.4)) / 0.4)
			for _, c in ipairs(e.cracks) do
				c.part.Transparency = c.t * (1 - cu)
				c.part.Color = c.color:Lerp(rc, ck)
			end
		end
		-- 裂片
		if e.shards then
			local tau = t - e.burst
			for _, s in ipairs(e.shards) do
				local p = s.p0 + s.dir * (5.5 * tau) + V(0, -9 * tau * tau, 0)
				s.model:PivotTo(CF(p) * s.rot0 * CFrame.Angles(s.w.X * tau, s.w.Y * tau, s.w.Z * tau))
				fade(s.model, clamp01((tau - 0.45) / 0.55))
			end
		end
		-- 机器人：升起 + 转一圈，之后悬浮
		if e.robot then
			local tau = t - e.burst
			local u = smooth(tau / 0.7)
			local rise = 0.2 + 2.0 * (1 - (1 - u) ^ 2)
			local spin = (1 - u) * math.pi * 2
			local bob = math.sin(tau * 2.4) * 0.12 * u
			e.robot:PivotTo(e.home * CF(0, rise + bob, 0) * CFrame.Angles(0, spin, 0))
		end
	end
	-- 传说光芒旋转
	for _, r in ipairs(S.extras) do
		if r.kind == "rays" then
			local tau = t - r.t0
			r.part.CFrame = r.cf * CFrame.Angles(0, 0, tau * 0.8)
			for _, b in ipairs(r.beams) do
				b.Transparency = NumberSequence.new({ NSK(0, 0.15 + 0.85 * clamp01((tau - 1.6) / 0.6)), NSK(1, 1) })
			end
		elseif r.kind == "column" then
			local tau = t - r.t0
			local k = tau < 0.15 and tau / 0.15 or 1 - clamp01((tau - 0.3) / 1.4)
			r.beam.Transparency = NumberSequence.new({ NSK(0, 1 - 0.75 * k), NSK(0.7, 1 - 0.4 * k), NSK(1, 1) })
			r.beam.Width0, r.beam.Width1 = 2.4 + tau, 1.2 + tau
		end
	end
end

------------------------------------------------------------------ 事件
local function screenFlash(color)
	if not live() then return end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui")
	g.Name = "_EggFlash"
	g.IgnoreGuiInset = true
	g.DisplayOrder = 50
	g.ResetOnSpawn = false
	local fr = Instance.new("Frame")
	fr.Size = UDim2.fromScale(1, 1)
	fr.BackgroundColor3 = color
	fr.BorderSizePixel = 0
	fr.Parent = g
	g.Parent = pg
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local u = clamp01((os.clock() - t0) / 0.7)
			fr.BackgroundTransparency = 0.05 + 0.95 * u
			if u >= 1 then break end
			task.wait()
		end
		g:Destroy()
	end)
end

local function land(S, e)
	local p = e.base.Position + V(0, 0.05, 0)
	FX.ring(CF(p), 0.8, 3.4, EK.COLOR[S.opts.egg] or Color3.new(1, 1, 1), 0.45, { width = 0.3 })
	FX.puff(p + V(0, 0.2, 0), 6, hex("C9D1E0"), 4, 1.2, { life = 0.6, influence = 1, t0 = 0.4 })
	FX.shake(p, 0.15, 0.1)
	if live() then Sound.play("lock", nil, 1.1) end
end

local function pop(S, e, i, t)
	local rc = RK.RARITY_COLOR[e.rarity] or Color3.new(1, 1, 1)
	local c = e.egg:GetPivot()
	local pc = c.Position
	e.egg:Destroy()
	-- 裂片
	local sh = EK.shards(S.opts.egg or "moon", c)
	sh.Parent = S.folder
	e.shards = {}
	for _, s in ipairs(sh:GetChildren()) do
		local d = s:GetAttribute("Dir")
		if d then
			local piv = s:GetPivot()
			table.insert(e.shards, { model = s, p0 = piv.Position, rot0 = piv - piv.Position, dir = d,
				w = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9 })
		end
	end
	-- 机器人
	if e.id then
		local ok, r = pcall(function() return RK.build(e.id) end)
		if ok then
			r:ScaleTo(ROBOT_SCALE) -- 入场前缩放（SpinFX 在进 DataModel 时记相对位置）
			r:PivotTo(e.home * CF(0, 0.2, 0))
			r.Parent = S.folder
			e.robot = r
		end
	end
	-- 爆点
	FX.flash(pc, rc, 26, 6, 0.6)
	FX.ring(CF(e.base.Position + V(0, 0.08, 0)), 1, 7 + e.rarity, rc, 0.7, { width = 0.45, grow = 1.2 })
	FX.sparks(pc, 30 + e.rarity * 8, 1, { Color3.new(1, 1, 1), rc })
	FX.shake(pc, 0.2 + 0.15 * e.rarity, 0.2)
	if live() then -- 12-04 F13：碎裂 + 按档位升调的出货音
		Sound.play("eggCrack")
		Sound.play("eggReveal" .. math.clamp(e.rarity, 1, 4))
	end
	if e.rarity >= 2 then
		local host = anchor("EggColumn", e.base)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a1.Position = V(0, 16, 0)
		a0.Parent, a1.Parent = host, host
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a0, a1
		bm.Color = ColorSequence.new(rc:Lerp(Color3.new(1, 1, 1), 0.3), rc)
		bm.LightEmission, bm.LightInfluence = 1, 0
		bm.FaceCamera = true
		bm.Transparency = NumberSequence.new(1)
		bm.Parent = host
		table.insert(S.extras, { kind = "column", part = host, beam = bm, t0 = t })
	end
	if e.rarity >= 3 then FX.confetti(pc + V(0, 1.5, 0), e.rarity >= 4 and 60 or 30, 0.8, e.rarity >= 4 and RAINBOW or nil) end
	if e.rarity >= 4 then
		screenFlash(Color3.new(1, 1, 1))
		FX.shake(pc, 0.8, 0.4)
		FX.ring(CF(e.base.Position + V(0, 0.12, 0)), 2, 16, hex("FFD050"), 1.1, { width = 0.6, grow = 1.5 })
		if live() then Sound.play("legendary") Sound.play("super", nil, 1.2) end
		-- 金色放射光芒：竖在蛋后面、面朝观众，慢转
		local cf = CFrame.lookAt(pc + V(0, 1.6, 0), pc + V(0, 1.6, 0) + S.stage.LookVector) * CF(0, 0, 0.8)
		local host = anchor("LegendRays", cf)
		local center = Instance.new("Attachment")
		center.Parent = host
		local beams = {}
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local tip = Instance.new("Attachment")
			tip.Position = V(math.cos(a), math.sin(a), 0) * (k % 2 == 0 and 7 or 4.5)
			tip.Parent = host
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = center, tip
			b.Color = ColorSequence.new(hex("FFF4C2"), k % 2 == 0 and hex("FFD050") or RAINBOW[k % 7 + 1])
			b.Width0, b.Width1 = 0.9, 0.05
			b.LightEmission, b.LightInfluence = 1, 0
			b.FaceCamera = false
			b.Parent = host
			table.insert(beams, b)
		end
		table.insert(S.extras, { kind = "rays", part = host, cf = cf, beams = beams, t0 = t })
	end
	if S.opts.onReveal then task.spawn(S.opts.onReveal, i, e.id) end
end

local function tick(S, e, t)
	-- 摇晃期间每 0.25 s 一声、从裂纹冒火花
	if t > ES.SHAKE0 and t < e.burst then
		e.nextTick = e.nextTick or ES.SHAKE0
		if t >= e.nextTick then
			local u = clamp01((t - ES.SHAKE0) / (e.burst - ES.SHAKE0))
			e.nextTick = t + 0.28 - 0.14 * u
			local rc = u > 0.75 and (RK.RARITY_COLOR[e.rarity] or Color3.new(1, 1, 1)) or Color3.new(1, 1, 1)
			FX.sparks(e.egg:GetPivot().Position, 4 + math.floor(6 * u), 0.4, { Color3.new(1, 1, 1), rc })
			if live() then Sound.play("count", nil, 0.9 + 0.6 * u) end
		end
	end
end

------------------------------------------------------------------ 镜头
local function cameraTo(S)
	if S.opts.camera == false or not live() then return end
	local cam = workspace.CurrentCamera
	S.cam = { type = cam.CameraType, cf = cam.CFrame }
	cam.CameraType = Enum.CameraType.Scriptable
	local dist = S.n == 1 and 11 or 14
	local focus = S.stage.Position + V(0, 2.4, 0)
	S.camFrom = cam.CFrame
	S.camTo = CFrame.lookAt(S.stage.Position + S.stage.LookVector * dist + V(0, 4.2, 0), focus)
end
local function cameraAt(S, t)
	if not S.cam then return end
	workspace.CurrentCamera.CFrame = S.camFrom:Lerp(S.camTo, smooth(t / 0.6))
end
local function cameraBack(S)
	if not S.cam then return end
	local cam = workspace.CurrentCamera
	cam.CameraType = S.cam.type == Enum.CameraType.Scriptable and Enum.CameraType.Custom or S.cam.type
	S.cam = nil
end

------------------------------------------------------------------ 收尾 / 整段
function ES.finish(S)
	for _, e in pairs(S.eggs) do
		if e.robot and e.robot.Parent then
			FX.sparks(e.robot:GetPivot().Position, 16, 0.6, { Color3.new(1, 1, 1), RK.RARITY_COLOR[e.rarity] })
		end
	end
	for _, r in ipairs(S.extras) do if r.part then r.part:Destroy() end end
	S.extras = {}
	if S.folder then S.folder:Destroy() end
	for _, d in ipairs(S.hidden) do if d.Parent then d.LocalTransparencyModifier = 0 end end
	S.hidden = {}
	cameraBack(S)
end

function ES.play(opts)
	local S = ES.prepare(opts)
	cameraTo(S)
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		cameraAt(S, t)
		for i, e in pairs(S.eggs) do
			if not e.landed and t - e.drop >= ES.DROP then e.landed = true land(S, e) end
			if not e.popped and t >= e.burst then e.popped = true pop(S, e, i, t) end
			if not e.popped then tick(S, e, t) end
		end
		S:at(t)
		if t >= S.total then break end
		task.wait()
	end
	-- 机器人收成光点
	for _, e in pairs(S.eggs) do if e.robot then setFX(e.robot, false) end end
	S:finish()
end

return ES
