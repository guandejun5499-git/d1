--[[
	ModelView · 卡片里的 3D 模型（客户端，逻辑会话，12-02）
	M2 方案 4.4 / 逻辑清单 T8：已拥有 = ViewportFrame 彩色模型、缓慢自转；未拥有 = 同一个 ViewportFrame 压成黑剪影。
	模型来自美术 RobotKit.build(id) / EggKit.build(id)；模块不在时返回 nil，调用方退回图标。
	ModelView.new(parent, kind, id, opts) → ViewportFrame 或 nil
		kind = "robot" | "egg"；opts.dark = 黑剪影；opts.tint = Color3 纯色平涂剪影（12-09 开蛋页未获得：浅紫柔和剪影，调用方再设 ImageTransparency）；opts.spin = false 不转（3/4 侧面定格）；opts.zoom 推近（默认 1 = 包围球贴边）
	每个 id 只建一次模型（缓存模板，之后 Clone）；所有在显示的 ViewportFrame 共用一个 RenderStepped，没有了就断开。
	12-07 W1 Build Rocket：
	  kind = "part"，id = "tank_2"：美术 RocketKit.part(slot, tier, homeColor) 的单个部件（opts.color = 家园色，静态卡片传 spin = false）
	    12-10 星球套装：id = "tank_2_mars_1"（档位_套装_闪光）→ RocketKit.part(slot, tier, homeColor, "mars")，闪光 > 0 时调美术的
	    BuildLib.applyShiny(model, level)（美术还没做时跳过）
	  kind = "rocket"，id = "3_2_2_1"（鼻锥_油箱_发动机_尾翼 档位）：BuildLib.rocket 整枚火箭（12-08 图鉴火箭卡，和部件卡同一种静态模型图标，opts.dark = 剪影）
	  ModelView.hologram(parent, staged, homeColor, look?)：组装舱同款青色全息火箭（look = w.look：套装外观，12-10）（AssemblyBay.setHolo：BuildLib.rocket + holo，
	    透明 0.72；缺的部位用基础件、透明 0.9），静止不转；每次重建（组合会变，不缓存）
]]
local Run = game:GetService("RunService")
local SH = game:GetService("ReplicatedStorage"):WaitForChild("OrbitShared")
local M = {}

local KIT = { robot = "RobotKit", egg = "EggKit", part = "RocketKit", rocket = "BuildLib" }
local FOV = 30
local SPIN = 0.8 -- rad / s
local templates = {}
local live = {}
local conn

local function template(kind, id, color)
	local key = kind .. ":" .. id
	if (kind == "rocket" or (kind == "part" and id:match("^tank_"))) and color then key ..= ":" .. color:ToHex() end
	if templates[key] == nil then
		templates[key] = false
		local kit = KIT[kind] and SH:FindFirstChild(KIT[kind])
		if kit then
			local ok, model = pcall(function()
				if kind == "part" then
					local slot, tier, set, shiny = string.match(id, "^(%a+)_(%d)_(%a+)_(%d)$")
					if not slot then slot, tier = string.match(id, "^(%a+)_(%d)$") end
					local m = require(kit).part(slot, tonumber(tier), color, set)
					local B = SH:FindFirstChild("BuildLib") and require(SH.BuildLib)
					if set and tonumber(shiny) > 0 and B and B.applyShiny then B.applyShiny(m, tonumber(shiny)) end
					return m
				end
				if kind == "rocket" then
					-- 12-08: a whole rocket for the index cards, id = "nose_tank_engine_fins" tiers ("3_2_2_1")
					local n, t, e, f = string.match(id, "^(%d)_(%d)_(%d)_(%d)$")
					return require(kit).rocket({ nose = tonumber(n), tank = tonumber(t), engine = tonumber(e), fins = tonumber(f) },
						color or Color3.fromRGB(90, 150, 255), CFrame.new())
				end
				return require(kit).build(id)
			end)
			if ok and typeof(model) == "Instance" and model:IsA("Model") then
				-- 卡片里不需要粒子 / 拖尾 / 声音（ViewportFrame 也不渲染粒子）；蛋的腰部裂纹 Crack 也不要（原画 A-F1-2：UI 里的蛋没有裂缝）
				for _, d in model:GetDescendants() do
					if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") or d:IsA("Light") then d:Destroy()
					elseif kind == "egg" and d:IsA("BasePart") and d.Name == "Crack" then d:Destroy() end
				end
				local cf, size = model:GetBoundingBox()
				templates[key] = { model = model, center = cf.Position, radius = size.Magnitude / 2 }
			end
		end
	end
	return templates[key] or nil
end

local function place(s)
	local offset = CFrame.Angles(0, s.angle, 0) * Vector3.new(0, s.radius * 0.22, -s.distance)
	s.camera.CFrame = CFrame.lookAt(s.center + offset, s.center)
end

local function step(dt)
	local any = false
	for vp, s in live do
		if not vp.Parent then
			live[vp] = nil
		else
			any = true
			s.angle += dt * SPIN
			place(s)
		end
	end
	if not any and conn then
		conn:Disconnect()
		conn = nil
	end
end

function M.new(parent, kind, id, opts)
	opts = opts or {}
	local t = id and template(kind, id, opts.color)
	if not t then return nil end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Model"
	vp.BackgroundTransparency = 1
	vp.LightDirection = Vector3.new(-0.5, -1, 0.8)
	if opts.dark then
		vp.Ambient, vp.LightColor = Color3.new(0, 0, 0), Color3.new(0, 0, 0)
		vp.ImageColor3 = Color3.fromRGB(14, 16, 30)
	elseif opts.tint then
		vp.Ambient, vp.LightColor = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	else
		vp.Ambient, vp.LightColor = Color3.fromRGB(170, 172, 190), Color3.new(1, 1, 1)
	end
	local model = t.model:Clone()
	if opts.tint then
		-- one flat colour: full ambient, no directional light, plain material, no textures
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color, d.Material = opts.tint, Enum.Material.SmoothPlastic
				if d:IsA("MeshPart") then d.TextureID = "" end
			elseif d:IsA("Decal") or d:IsA("SurfaceAppearance") then
				d:Destroy()
			end
		end
	end
	model.Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = vp
	vp.CurrentCamera = camera
	Instance.new("UIAspectRatioConstraint").Parent = vp
	local s = { camera = camera, center = t.center, radius = t.radius, distance = t.radius / math.sin(math.rad(FOV / 2)) * 1.02 / (opts.zoom or 1),
		angle = if opts.spin == false then -0.45 else math.random() * 0.6 - 0.3 }
	place(s)
	vp.Parent = parent
	if opts.spin ~= false then
		live[vp] = s
		if not conn then conn = Run.RenderStepped:Connect(step) end
	end
	return vp
end

local SLOT_OF = { Nose = "nose", Tank = "tank", Engine = "engine", Fins = "fins" }
function M.hologram(parent, staged, homeColor, look)
	local ok, B = pcall(require, SH:WaitForChild("BuildLib"))
	if not ok then return nil end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Hologram"
	vp.BackgroundTransparency = 1
	vp.Ambient, vp.LightColor = Color3.fromRGB(200, 220, 255), Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	local world = Instance.new("WorldModel")
	world.Parent = vp
	local full = {}
	for _, s in { "nose", "tank", "engine", "fins" } do full[s] = staged[s] or 1 end
	if look then
		-- planet sets: the worn looks (eq.skin / eq.shiny, same as Workshop.rocketEq)
		local eq = require(SH.logic.Workshop).rocketEq(full, look)
		full.skin, full.shiny = eq.skin, eq.shiny
	end
	local built, holo = pcall(B.rocket, full, homeColor, CFrame.new(), world)
	if not built or not holo then vp:Destroy() return nil end
	B.holo(holo, B.C.cyan)
	for _, ch in holo:GetChildren() do
		local slot = SLOT_OF[ch.Name]
		if slot and not staged[slot] then
			for _, d in ch:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 0.9 end end
		end
	end
	for _, d in holo:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") or d:IsA("Light") then d:Destroy() end
	end
	local cf, size = holo:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = vp
	vp.CurrentCamera = camera
	local dist = (size.Y * 0.5) / math.tan(math.rad(FOV / 2)) * 1.08
	camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(dist * 0.55, size.Y * 0.05, dist * 0.84), cf.Position)
	vp.Parent = parent
	return vp
end

return M
