--[[
	ModelView · 卡片里的 3D 模型（客户端，逻辑会话，12-02）
	M2 方案 4.4 / 逻辑清单 T8：已拥有 = ViewportFrame 彩色模型、缓慢自转；未拥有 = 同一个 ViewportFrame 压成黑剪影。
	模型来自美术 RobotKit.build(id) / EggKit.build(id)；模块不在时返回 nil，调用方退回图标。
	ModelView.new(parent, kind, id, opts) → ViewportFrame 或 nil
		kind = "robot" | "egg"；opts.dark = 黑剪影；opts.spin = false 不转（3/4 侧面定格）；opts.zoom 推近（默认 1 = 包围球贴边）
	每个 id 只建一次模型（缓存模板，之后 Clone）；所有在显示的 ViewportFrame 共用一个 RenderStepped，没有了就断开。
]]
local Run = game:GetService("RunService")
local SH = game:GetService("ReplicatedStorage"):WaitForChild("OrbitShared")
local M = {}

local KIT = { robot = "RobotKit", egg = "EggKit" }
local FOV = 30
local SPIN = 0.8 -- rad / s
local templates = {}
local live = {}
local conn

local function template(kind, id)
	local key = kind .. ":" .. id
	if templates[key] == nil then
		templates[key] = false
		local kit = KIT[kind] and SH:FindFirstChild(KIT[kind])
		if kit then
			local ok, model = pcall(function() return require(kit).build(id) end)
			if ok and typeof(model) == "Instance" and model:IsA("Model") then
				-- 卡片里不需要粒子 / 拖尾 / 声音（ViewportFrame 也不渲染粒子）
				for _, d in model:GetDescendants() do
					if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") or d:IsA("Light") then d:Destroy() end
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
	local t = id and template(kind, id)
	if not t then return nil end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Model"
	vp.BackgroundTransparency = 1
	vp.LightDirection = Vector3.new(-0.5, -1, 0.8)
	if opts.dark then
		vp.Ambient, vp.LightColor = Color3.new(0, 0, 0), Color3.new(0, 0, 0)
		vp.ImageColor3 = Color3.fromRGB(14, 16, 30)
	else
		vp.Ambient, vp.LightColor = Color3.fromRGB(170, 172, 190), Color3.new(1, 1, 1)
	end
	local model = t.model:Clone()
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

return M
