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
]]
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local player = Players.LocalPlayer
local SH = game.ReplicatedStorage:WaitForChild("OrbitShared")
local O = require(SH:WaitForChild("Orbits"))
local planets = workspace:WaitForChild("OrbitWorld"):WaitForChild("Planets")

local FADE = 2.5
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

local function reveal(n)
	local t = tier(n)
	if t.shown then return end
	t.shown = true
	t.fading = os.clock()
end

for _, m in ipairs(planets:GetChildren()) do hideModel(m) end
planets.ChildAdded:Connect(hideModel)

player:GetAttributeChangedSignal("MaxDest"):Connect(function()
	for n in pairs(tiers) do
		if maxDest() >= n then reveal(n) end
	end
end)

-- 靠近「上一颗」星就发现：RevealAt = n 看 O.order[n]
Run.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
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
