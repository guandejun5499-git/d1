--[[
	OrbitGate · 正式版轨道门（ReplicatedStorage.OrbitShared.OrbitGate）
	金色门环 + 内圈光边 + 四个科技卡座 + 光晕；虚线目标框 + 收缩光圈（判定提示）。
	状态：normal 金 / boost 紫（星尘增幅）/ fever 彩虹并放大 1.6 倍（轨道狂热）/ locked 灰紫（木星未解锁）。
	G.build(cf, R, parent, name)：cf = 门心，门环在本地 XY 平面，−Z = 飞行方向；R = 门半径（月球 9.1、木星 14.3）。
	G.setActive(gate, on)：显示虚线目标框（下一道要过的门）。
	G.setShrink(gate, k)：收缩光圈半径 = R × k（k 从约 2.6 收到 1 = 判定时刻）；k = nil 隐藏。
	光边、光晕、目标框、收缩光圈用 CylinderHandleAdornment（不受光照，像发光体），门环本体是零件。
	G.setKind(gate, "skim" | nil)：M10 掠过门（12-04）。途经星的门在本地临时换成掠过门的样子，nil 还原成轨道门：
	  门环管径 × 0.6、四个卡座收起、normal 态换成青蓝配色（G.COLORS.skim）、左右两片翼标、门顶三道朝飞行方向（−Z）
	  依次流动的箭头光条。侧倾由调用方在摆门时乘 G.SKIM_TILT（绕门的 Y 轴）；光边、目标框、收缩光圈都挂在 GateCore 上，
	  跟门一起倾斜，屏幕上始终和门环重合。boost / fever / locked 状态照旧可用。只在客户端本地调用。
]]

local B = require(script.Parent.BuildLib)
local hex = B.hex
local C = B.C
local V = Vector3.new
local NEON = Enum.Material.Neon
local CS = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local G = {}
G.FEVER_SCALE = 1.6
G.SEGS = 24
G.COLORS = {
	normal = { tube = hex("FFC93C"), edge = hex("FFB000"), glow = hex("FFF3C8"), dot = hex("FFF1B8") },
	boost = { tube = hex("B98CFF"), edge = hex("A46BFF"), glow = hex("EADFFF"), dot = hex("F0E2FF") },
	fever = { tube = hex("FFC93C"), edge = hex("FFB000"), glow = hex("FFF3C8"), dot = hex("FFFFFF") },
	locked = { tube = hex("6E6A8C"), edge = hex("8C84B8"), glow = hex("8C84B8"), dot = hex("8C84B8") },
	skim = { tube = hex("5FE3FF"), edge = hex("1FC8FF"), glow = hex("DDF8FF"), dot = hex("F0FFFF") }, -- M10 掠过门（normal 态）
}
G.SKIM_THIN = 0.6 -- 掠过门管径倍数
G.SKIM_TILT = math.rad(18) -- 掠过门侧倾（摆门时乘 CFrame.Angles(0, G.SKIM_TILT, 0)）

local function adorn(anchor, name, radius, inner, height, color, tr, angle, cf)
	local a = Instance.new("CylinderHandleAdornment")
	a.Name = name
	a.Adornee = anchor
	a.Radius = radius
	a.InnerRadius = inner
	a.Height = height
	a.Angle = angle or 360
	a.CFrame = cf or CFrame.identity
	a.Color3 = color
	a.Transparency = tr
	a.AlwaysOnTop = false
	a.ZIndex = 0
	a:SetAttribute("R0", radius)
	a:SetAttribute("IR0", inner)
	a:SetAttribute("H0", height)
	a:SetAttribute("T0", tr)
	a.Parent = anchor
	return a
end

function G.build(cf, R, parent, name)
	local m = B.model(name or "OrbitGate")
	local t = R * 0.13 -- 门环管径
	local col = G.COLORS.normal
	-- 门环：圆柱段 + 关节球
	local ring = B.model("Ring", m)
	local N = G.SEGS
	local function at(a, r) return (cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)).Position end
	for i = 0, N - 1 do
		local a0, a1 = i / N * math.pi * 2, (i + 1) / N * math.pi * 2
		local p0, p1 = at(a0, R), at(a1, R)
		local len = (p1 - p0).Magnitude + t * 0.15
		B.part({ Name = "Tube", Shape = Enum.PartType.Cylinder, Size = V(len, t, t), CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.Angles(0, math.pi / 2, 0), Color = col.tube, Reflectance = 0.08 }, ring)
		B.ball(t * 1.02, CFrame.new(p0), { Name = "Tube", Color = col.tube, Reflectance = 0.08 }, ring)
	end
	-- 四个科技卡座（45° 方向）：石墨块 + 金色盖板 + 小光点
	for k = 0, 3 do
		local a = math.rad(45 + 90 * k)
		local P = CFrame.new(at(a, R)) * (cf - cf.Position) * CFrame.Angles(0, 0, a)
		B.box(V(t * 1.6, t * 1.5, t * 1.7), P, { Name = "Clamp", Color = C.graphite }, ring)
		B.box(V(t * 0.5, t * 1.62, t * 1.8), P * CFrame.new(t * 0.6, 0, 0), { Name = "ClampCap", Color = col.tube }, ring)
		B.ball(t * 0.42, P * CFrame.new(t * 0.92, 0, 0), { Name = "Dot", Color = col.dot, Material = NEON, CastShadow = false }, ring)
	end
	B.decoAll(ring)

	local core = B.part({ Name = "GateCore", Size = V(0.3, 0.3, 0.3), CFrame = cf, Transparency = 1, CastShadow = false }, m)
	B.deco(core)
	adorn(core, "Edge", R - t * 0.42, R - t * 0.62, t * 0.5, col.edge, 0.05)
	adorn(core, "Glow", R + t * 1.5, R + t * 0.55, 0.06, col.glow, 0.88) -- 光晕用浅色 + 高透明：Roblox 是普通混合，饱和金色叠在夜空上会发褐
	adorn(core, "GlowOuter", R + t * 3.2, R + t * 1.5, 0.05, col.glow, 0.94)
	-- 虚线目标框：门外沿一圈 16 段短弧
	local n = 16
	for i = 0, n - 1 do
		local deg = 360 / n
		adorn(core, "Target", R + t * 1.25, R + t * 0.95, 0.12, Color3.new(1, 1, 1), 0.15, deg * 0.55, CFrame.Angles(0, 0, math.rad(i * deg)))
	end
	adorn(core, "Shrink", R * 2.4, R * 2.4 - t * 0.35, 0.12, Color3.new(1, 1, 1), 0.1)

	m.WorldPivot = cf
	m:SetAttribute("Radius", R)
	m.Parent = parent
	G.setState(m, "normal")
	G.setActive(m, false)
	G.setShrink(m, nil)
	return m
end

local function adorns(m, name)
	local out = {}
	local core = m:FindFirstChild("GateCore")
	if not core then return out end
	for _, a in ipairs(core:GetChildren()) do
		if a.Name == name then table.insert(out, a) end
	end
	return out
end

local function sizeAdorns(m, s)
	local core = m:FindFirstChild("GateCore")
	if not core then return end
	for _, a in ipairs(core:GetChildren()) do
		if a:IsA("CylinderHandleAdornment") and a.Name ~= "Shrink" then
			a.Radius = a:GetAttribute("R0") * s
			a.InnerRadius = a:GetAttribute("IR0") * s
			a.Height = a:GetAttribute("H0") * s
		end
	end
end

function G.setState(m, state)
	local col = G.COLORS[state] or G.COLORS.normal
	if (state or "normal") == "normal" and m:GetAttribute("Kind") == "skim" then col = G.COLORS.skim end
	local fever = state == "fever"
	local s = fever and G.FEVER_SCALE or 1
	if math.abs(m:GetScale() - s) > 1e-3 then m:ScaleTo(s) end
	sizeAdorns(m, s)
	for _, p in ipairs(m.Ring:GetChildren()) do
		if p.Name == "Tube" or p.Name == "ClampCap" then
			p.Color = col.tube
			if fever then CS:AddTag(p, "RainbowFX") else CS:RemoveTag(p, "RainbowFX") end
		elseif p.Name == "Dot" then
			p.Color = col.dot
		end
	end
	local skim = m:FindFirstChild("SkimFX")
	if skim then
		for _, p in ipairs(skim:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Color = (p.Name == "Fin") and col.tube or col.edge
				if fever then CS:AddTag(p, "RainbowFX") else CS:RemoveTag(p, "RainbowFX") end
			end
		end
	end
	for _, a in ipairs(m.GateCore:GetChildren()) do
		if a.Name == "Edge" or a.Name == "Glow" or a.Name == "GlowOuter" then
			a.Color3 = (a.Name == "Edge") and col.edge or col.glow
			local t0 = a:GetAttribute("T0")
			a.Transparency = (state == "locked") and math.min(1, t0 + 0.4) or (fever and math.max(0, t0 - 0.15) or t0)
			if fever then CS:AddTag(a, "RainbowFX") else CS:RemoveTag(a, "RainbowFX") end
			a:SetAttribute("RainbowOffset", a.Name == "Edge" and 0.4 or 0.1)
		end
	end
	m:SetAttribute("State", state)
end

function G.setActive(m, on)
	for _, a in ipairs(adorns(m, "Target")) do a.Visible = on end
	m:SetAttribute("Active", on)
end

------------------------------------------------------------------ M10 掠过门
local flows = {} -- gate → RenderStepped 连接（箭头光条流动）

local function skimFX(m)
	local R = m:GetAttribute("Radius") * m:GetScale()
	local t = R * 0.13 * G.SKIM_THIN
	local cf = m.GateCore.CFrame
	local f = B.model("SkimFX", m)
	-- 左右翼标：门环外侧一片朝外斜伸的板（在门环平面里，从后面追着看是正面）+ 外缘一道亮边
	for _, s in ipairs({ -1, 1 }) do
		local P = cf * CFrame.new(s * (R + R * 0.2), 0, 0) * CFrame.Angles(0, 0, -s * math.rad(20))
		B.box(V(R * 0.32, R * 0.15, t * 0.5), P, { Name = "Fin", Color = G.COLORS.skim.tube, Reflectance = 0.08 }, f)
		B.box(V(t * 0.5, R * 0.17, t * 0.7), P * CFrame.new(s * R * 0.16, 0, 0), { Name = "FinEdge", Color = G.COLORS.skim.edge, Material = NEON, CastShadow = false }, f)
	end
	-- 门顶三道箭头（∨ 形，尖朝 −Z = 飞行方向，箭头面朝后上方抬 30°，追尾镜头看得清），从后往前依次亮
	local w = R * 0.24
	for i = 1, 3 do
		local z = (2 - i) * R * 0.3 -- i = 1 在后（+Z），3 在前
		local tip = cf * CFrame.new(0, R + t * 2.5, z - w * 0.5) * CFrame.Angles(math.rad(30), 0, 0)
		for _, s in ipairs({ -1, 1 }) do
			local a = tip.Position
			local b = (tip * CFrame.new(s * w, 0, w)).Position
			local bar = B.part({ Name = "Arrow" .. i, Size = V(t * 0.7, t * 0.5, (b - a).Magnitude + t * 0.5), CFrame = CFrame.lookAt((a + b) / 2, b, tip.UpVector), Color = G.COLORS.skim.edge, Material = NEON, CastShadow = false }, f)
			bar.Transparency = 0.2
		end
	end
	B.decoAll(f)
	return f
end

function G.setKind(m, kind)
	local cur = m:GetAttribute("Kind")
	if (kind == "skim") == (cur == "skim") then return end
	local k = (kind == "skim") and G.SKIM_THIN or 1 / G.SKIM_THIN
	for _, p in ipairs(m.Ring:GetChildren()) do
		if p.Name == "Tube" then
			p.Size = (p.Shape == Enum.PartType.Cylinder) and V(p.Size.X, p.Size.Y * k, p.Size.Z * k) or p.Size * k
		elseif p.Name == "Clamp" or p.Name == "ClampCap" or p.Name == "Dot" then
			if kind == "skim" then
				p:SetAttribute("SkimT0", p.Transparency)
				p.Transparency = 1
			else
				p.Transparency = p:GetAttribute("SkimT0") or 0
			end
		end
	end
	if flows[m] then flows[m]:Disconnect() flows[m] = nil end
	local old = m:FindFirstChild("SkimFX")
	if old then old:Destroy() end
	if kind == "skim" then
		local f = skimFX(m)
		local arrows = {}
		for _, p in ipairs(f:GetChildren()) do
			local i = tonumber(p.Name:match("^Arrow(%d)"))
			if i then table.insert(arrows, { p, i }) end
		end
		if RunService:IsClient() then
			flows[m] = RunService.RenderStepped:Connect(function()
				if not f.Parent then return end
				local c = os.clock() * 2.4
				for _, a in ipairs(arrows) do -- 一道接一道往前亮，循环
					local x = (c - a[2] / 3) % 1
					a[1].Transparency = 0.15 + 0.75 * math.clamp(x * 1.6, 0, 1)
				end
			end)
		end
		m:SetAttribute("Kind", "skim")
	else
		m:SetAttribute("Kind", nil)
	end
	G.setState(m, m:GetAttribute("State") or "normal")
end

function G.setShrink(m, k)
	local sh = adorns(m, "Shrink")[1]
	if not sh then return end
	if k == nil then
		sh.Visible = false
		return
	end
	local R = m:GetAttribute("Radius") * m:GetScale()
	local w = sh:GetAttribute("R0") - sh:GetAttribute("IR0")
	sh.Radius = R * k
	sh.InnerRadius = R * k - w
	sh.Visible = true
end

return G

