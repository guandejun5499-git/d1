--[[
	FarSky · 星球逐颗发现（StarterPlayerScripts.FarSky，美术，12-03 星系拉开 v2）
	规则（用户 12-03）：一开始只看得到月球；到过月球后火星浮现；到过火星后木星、土星、天王星、海王星和虫洞之门一起浮现，
	之后一直显示。Workspace.OrbitWorld.Planets 里每颗星有属性 RevealAt（= Orbits.REVEAL）：
	玩家属性 MaxDest ≥ RevealAt 就显示（逻辑在加载存档和每次落地结算后写 MaxDest）。
	另外飞行中第一次靠近「上一颗」星（RevealAt = 1 看月球，= 2 看火星；相机离星心 < 轨道半径 × 4）就当场发现，不用等落地。
	隐藏只在本地做：零件 / 贴花用 LocalTransparencyModifier = 1；粒子、光束、拖尾、灯、Billboard / SurfaceGui（锁定牌）、Highlight 关掉。
	月球 → 木星的旧航线虚线 TransferRoute 也打了 RevealAt = 2，和木星一起出现。
	模型不移动、不删除（FirstFlight / FlightShow / PlanetReveal 按名字在 Planets 下找星球）。
	发现时 2.5 s 淡入（LocalTransparencyModifier 1 → 0），再把关掉的东西恢复成别的脚本最后设的值。
	隐藏期间新加进模型的东西（解锁特效等）也会被藏起来；远星是 Persistent 模型，进服后才串流下来，用 ChildAdded 接住。
	HUD 航线 / 星球图标和「解锁本星系所有星球」公告是逻辑会话的 UI，用 Orbits.visible(key, MaxDest) 判断。
	12-04 A8 精修：
	- 发现时刻：进服 6 s 后才发生的发现（落地结算 / 飞行中靠近），每颗新星先亮成一颗星芒（发光球 + 十字光条，朝向镜头），
	  0.5 s 后星球开始淡入，同时出一圈扩散光环 + planetUnlock 音（每档一次）。进服读存档时的显示不放这段。
	- 轨道虚线远近（月球除外）：已显示的星，镜头离星心 < 轨道半径 × 3 时虚线全亮，> × 10 时再淡一半（LocalTransparencyModifier 0 → 0.5），每 0.25 s 更新。
]]
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local player = Players.LocalPlayer
local SH = game.ReplicatedStorage:WaitForChild("OrbitShared")
local O = require(SH:WaitForChild("Orbits"))
local FX = require(SH:WaitForChild("ShowFX"))
local Bank = require(SH:WaitForChild("SoundBank"))
local planets = workspace:WaitForChild("OrbitWorld"):WaitForChild("Planets")

local FADE = 2.5
local START = os.clock()
local LIVE_AFTER = 6 -- 进服这么久之后的发现才放「发现时刻」
local DELAY = 0.5 -- 星芒亮起后星球开始淡入的延迟
local ICE = Color3.fromHex("D8ECFF")
local TOGGLE = { "ParticleEmitter", "Beam", "Trail", "PointLight", "SpotLight", "SurfaceLight", "BillboardGui", "SurfaceGui", "Highlight" }

-- 每一档（RevealAt = 1、2）一组：{ shown, fading（开始时刻）, hidden = { [实例] = 别的脚本想要的值 }, conns }
-- 锁定状态下 JupiterReveal / PlanetReveal / PlanetFX 会主动把护盾、锁图标、锁定牌设回显示：藏着期间别人改的值记进 hidden，
-- 但立刻压回隐藏；发现时按记下的值恢复（所以发现后锁定 / 解锁外观仍由它们决定）。
local tiers = {}
local function tier(n)
	tiers[n] = tiers[n] or { shown = false, fading = nil, hidden = {}, conns = {} }
	return tiers[n]
end

local function maxDest()
	return player:GetAttribute("MaxDest") or 0
end

local function isToggle(d)
	for _, c in ipairs(TOGGLE) do
		if d:IsA(c) then return true end
	end
	return false
end

-- 自己写的值记在 mine 里：属性改变信号是延迟触发的（SignalBehavior = Deferred），回调里看当前值是不是自己最后写的
local mine = setmetatable({}, { __mode = "k" })
local function put(d, prop, v)
	mine[d] = v
	d[prop] = v
end
local function isMine(d, v)
	local m = mine[d]
	if type(v) == "number" and type(m) == "number" then return math.abs(v - m) < 1e-4 end
	return v == m
end

local function hideOne(t, d)
	if t.hidden[d] ~= nil then return end
	local prop, off
	if d:IsA("BasePart") or d:IsA("Decal") then
		prop, off = "LocalTransparencyModifier", 1
	elseif isToggle(d) then
		prop, off = "Enabled", false
	else
		return
	end
	t.hidden[d] = d[prop]
	put(d, prop, off)
	table.insert(t.conns, d:GetPropertyChangedSignal(prop):Connect(function()
		local v = d[prop]
		if t.hidden[d] == nil or isMine(d, v) then return end
		t.hidden[d] = v
		if not t.fading then put(d, prop, off) end
	end))
end

local function hideModel(m)
	local n = m:GetAttribute("RevealAt")
	if not n or n <= 0 or maxDest() >= n then return end
	local t = tier(n)
	if t.shown then return end
	for _, d in ipairs(m:GetDescendants()) do hideOne(t, d) end
	table.insert(t.conns, m.DescendantAdded:Connect(function(d)
		if not t.shown then hideOne(t, d) end
	end))
end

local function finish(t)
	for _, c in ipairs(t.conns) do c:Disconnect() end
	t.conns = {}
	for d, want in pairs(t.hidden) do
		if d.Parent then
			put(d, (d:IsA("BasePart") or d:IsA("Decal")) and "LocalTransparencyModifier" or "Enabled", want)
		end
	end
	t.hidden = {}
end

-- 发现时刻：星芒（发光球 + 两条十字光条，每帧朝向镜头）→ 收成星球；光环从星球边缘扩出去
local function part(name, size, color, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.Parent = parent
	return p
end

local function flare(c, r)
	local f = Instance.new("Folder")
	f.Name = "_DiscoverFX"
	f.Archivable = false
	f.Parent = workspace
	local ball = part("Flare", Vector3.one, ICE, f)
	ball.Shape = Enum.PartType.Ball
	local bars = { part("RayA", Vector3.one, ICE, f), part("RayB", Vector3.one, ICE, f) }
	local t0, DUR = os.clock(), 2.2
	local conn
	conn = Run.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local cam = workspace.CurrentCamera
		if t >= DUR or not cam then
			conn:Disconnect()
			f:Destroy()
			return
		end
		-- 0–0.35 s 亮起放大，0.35–DUR 收小淡出（星球同时在淡入）
		local up = math.clamp(t / 0.35, 0, 1)
		local down = math.clamp((t - 0.35) / (DUR - 0.35), 0, 1)
		local k = (1 - (1 - up) ^ 3) * (1 - down * down)
		local toCam = (cam.CFrame.Position - c).Unit
		local right = toCam:Cross(Vector3.yAxis)
		if right.Magnitude < 0.01 then right = Vector3.xAxis end
		right = right.Unit
		local upV = right:Cross(toCam).Unit
		local fc = CFrame.fromMatrix(c + toCam * r * 1.05, right, upV)
		ball.Size = Vector3.one * math.max(0.1, r * (0.25 + 0.75 * k))
		ball.CFrame = fc
		ball.Transparency = 1 - k * 0.9
		local len, th = r * (1.2 + 3.3 * k), math.max(0.2, r * 0.05 * k)
		bars[1].Size, bars[1].CFrame = Vector3.new(len, th, th), fc * CFrame.Angles(0, 0, math.rad(12 + 20 * t))
		bars[2].Size, bars[2].CFrame = Vector3.new(len * 0.7, th, th), fc * CFrame.Angles(0, 0, math.rad(102 + 20 * t))
		bars[1].Transparency, bars[2].Transparency = 1 - k * 0.85, 1 - k * 0.85
	end)
	task.delay(DELAY, function()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local toCam = (cam.CFrame.Position - c).Unit
		local right = toCam:Cross(Vector3.yAxis)
		right = (right.Magnitude < 0.01 and Vector3.xAxis or right.Unit)
		local ring = FX.ring(CFrame.fromMatrix(c, right, toCam), r * 1.1, r * 2.8, ICE, 1.4, { width = r * 0.1, grow = 0.6, t0 = 0.25 })
		if ring then ring.Name = "DiscoverRing" end
	end)
end

local function discover(n)
	local first = true
	local function one(c, r)
		flare(c, r)
		if first then
			first = false
			Bank.play(n <= 1 and "planetUnlock1" or "planetUnlock3")
		end
	end
	for key, b in pairs(O.bodies) do
		if b.revealAt == n then one(b.c, b.r) end
	end
	if O.wormhole.revealAt == n then one(O.wormhole.c, O.wormhole.r) end
end

local function reveal(n)
	local t = tier(n)
	if t.shown then return end
	t.shown = true
	local live = os.clock() - START > LIVE_AFTER and next(t.hidden) ~= nil
	t.fading = os.clock() + (live and DELAY or 0)
	if live then discover(n) end
end

for _, m in ipairs(planets:GetChildren()) do hideModel(m) end
planets.ChildAdded:Connect(hideModel)

player:GetAttributeChangedSignal("MaxDest"):Connect(function()
	for n in pairs(tiers) do
		if maxDest() >= n then reveal(n) end
	end
end)

-- 轨道虚线远近（已显示、不在淡入中的星）
local dashes = {} -- [model] = { OrbitDash parts }
local function tierBusy(m)
	local n = m:GetAttribute("RevealAt")
	local t = n and tiers[n]
	return t ~= nil and (not t.shown or t.fading ~= nil)
end
local lastDash = 0
local function updateDashes(cam)
	local pos = cam.CFrame.Position
	for key, b in pairs(O.bodies) do
		local m = planets:FindFirstChild(key:sub(1, 1):upper() .. key:sub(2))
		if m and key ~= "moon" and not tierBusy(m) then -- 月球是首飞的指引，虚线保持全亮
			local list = dashes[m]
			if not list or #list == 0 then
				list = {}
				for _, d in ipairs(m:GetDescendants()) do
					if d.Name == "OrbitDash" and d:IsA("BasePart") then table.insert(list, d) end
				end
				dashes[m] = list
			end
			local x = math.clamp(((pos - b.c).Magnitude / b.orbit - 3) / 7, 0, 1)
			local want = 0.5 * x * x * (3 - 2 * x)
			for _, d in ipairs(list) do
				if math.abs(d.LocalTransparencyModifier - want) > 0.02 then d.LocalTransparencyModifier = want end
			end
		end
	end
end

-- 靠近「上一颗」星就发现：RevealAt = n 看 O.order[n]
Run.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if cam and os.clock() - lastDash > 0.25 then
		lastDash = os.clock()
		updateDashes(cam)
	end
	for n, t in pairs(tiers) do
		if t.fading then
			local u = math.clamp((os.clock() - t.fading) / FADE, 0, 1)
			local k = 1 - u * u * (3 - 2 * u)
			for d, want in pairs(t.hidden) do
				if d.Parent and (d:IsA("BasePart") or d:IsA("Decal")) then
					put(d, "LocalTransparencyModifier", want + (1 - want) * k)
				end
			end
			if u >= 1 then
				t.fading = nil
				finish(t)
			end
		elseif not t.shown and cam then
			local b = O.bodies[O.order[n]]
			if b and (cam.CFrame.Position - b.c).Magnitude < b.orbit * 4 then reveal(n) end
		end
	end
end)
