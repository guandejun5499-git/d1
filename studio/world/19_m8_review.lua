--[[
	Orbit Roll · M8 拾取物验收台（Workspace.OrbitWorld._M8Review）
	摆在星鲲新版验收台 _M7ReviewB（z = 800 / 960）南边的天上，z = 1080、高 70，正面朝 −Z：
	  大号（3 倍）一排：光球 x = −150、幸运药水 −125、鲲鳞 −100；
	  原大（1 倍，光球直径 6）一排：光球 −70、药水 −60、鲲鳞 −50、被抢走变灰的光球 −40；
	  UI 图标（PK.viewport）放在 ScreenGui 里用，世界里的 SurfaceGui 在 Edit 里不显示 ViewportFrame，所以这里不摆图标板。
	Play 里客户端脚本 PickupReviewAnim 让它们自转、浮动。验收通过、用户说删再删。
]]
local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local PK = require(SH.PickupKit)
local V = Vector3.new
local hex = B.hex

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_M8Review")
if old then old:Destroy() end
local m = B.model("_M8Review")
m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

local function label(pos, text, sub)
	local a = B.box(V(0.4, 0.4, 0.4), CFrame.new(pos), { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(16, 4)
	bb.LightInfluence = 0
	bb.MaxDistance = 600
	bb.Parent = a
	for i, t in ipairs({ text, sub }) do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, i == 1 and 0 or 0.6)
		l.Size = UDim2.fromScale(1, i == 1 and 0.58 or 0.4)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = t
		l.TextColor3 = i == 1 and hex("FFD36A") or hex("C9D1E0")
		l.Parent = bb
		local st = Instance.new("UIStroke", l)
		st.Color = hex("101326")
		st.Thickness = 3
	end
end

local NAMES = { orb = { "ORB", "光球" }, potion = { "LUCK POTION", "幸运药水" }, scale = { "KUN SCALE", "鲲鳞" } }
local SPOTS = {
	{ id = "orb", k = 3, x = -150 }, { id = "potion", k = 3, x = -125 }, { id = "scale", k = 3, x = -100 },
	{ id = "orb", k = 1, x = -70 }, { id = "potion", k = 1, x = -60 }, { id = "scale", k = 1, x = -50 },
	{ id = "orb", k = 1, x = -40, taken = true },
}
for i, s in ipairs(SPOTS) do
	local base = CFrame.new(s.x, 70, 1080)
	local p = PK.build(s.id, { scale = s.k })
	p.Name = string.format("%s_x%d%s", p.Name, s.k, s.taken and "_taken" or "")
	p:SetAttribute("Base", base)
	PK.animate(p, base, 0) -- Edit 里正面都朝 −Z（Play 里由 PickupReviewAnim 接着转）
	if s.taken then PK.setTaken(p) end
	p.Parent = m
	local n = NAMES[s.id]
	label(V(s.x, 70 + 5.5 * s.k + 2, 1080), s.taken and "TAKEN" or n[1], s.taken and "被抢走（变灰）" or (n[2] .. " ×" .. s.k))
end

local anim = Instance.new("Script")
anim.Name = "PickupReviewAnim"
anim.RunContext = Enum.RunContext.Client
anim.Source = [[
local PK = require(game.ReplicatedStorage:WaitForChild("OrbitShared"):WaitForChild("PickupKit"))
local m = script.Parent
local t0 = os.clock()
game:GetService("RunService").RenderStepped:Connect(function()
	local t = os.clock() - t0
	for i, p in ipairs(m:GetChildren()) do
		local base = p:IsA("Model") and p:GetAttribute("Base")
		if base then PK.animate(p, base, t + i) end
	end
end)
]]
anim.Parent = m

m.Parent = root
SH:Destroy()
return "m8 review ok"
