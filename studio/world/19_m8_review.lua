--[[
	Orbit Roll · M8 拾取物验收台（Workspace.OrbitWorld._M8Review）
	12-03 搬到地面验收区（用户：M8 搬到地面）：M2·M3 台（_M23Review）东边，自带甲板 x 34.5–181、z 306–338（顶面 −0.02，西端压进 M23 甲板 0.5），
	z = 322，正面朝 −Z，每件离甲板 3 格悬浮：
	  大号（3 倍）一排：光球 x = 51、幸运药水 76、鲲鳞 101；
	  原大（1 倍，光球直径 6）一排：光球 131、药水 141、鲲鳞 151、被抢走变灰的光球 161；
	  甲板东端 x ≈ 172 是去 M7 星鲲观景台的传送点（20_review_area 建）。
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
local DX, Z = 201, 322
B.box(V(146.5, 1, 32), CFrame.new(107.75, -0.52, Z), { Name = "Deck", Color = hex("2A2F55") }, m)
B.deco(B.box(V(146.9, 0.2, 32.4), CFrame.new(107.75, -0.2, Z), { Name = "DeckEdge", Color = hex("B46BFF"), Material = Enum.Material.Neon, Transparency = 0.4 }, m))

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
	local y = 3 + 4.5 * s.k
	local base = CFrame.new(s.x + DX, y, Z)
	local p = PK.build(s.id, { scale = s.k })
	p.Name = string.format("%s_x%d%s", p.Name, s.k, s.taken and "_taken" or "")
	p:SetAttribute("Base", base)
	PK.animate(p, base, 0) -- Edit 里正面都朝 −Z（Play 里由 PickupReviewAnim 接着转）
	if s.taken then PK.setTaken(p) end
	p.Parent = m
	local n = NAMES[s.id]
	label(V(s.x + DX, y + 5.5 * s.k + 2, Z), s.taken and "TAKEN" or n[1], s.taken and "被抢走（变灰）" or (n[2] .. " ×" .. s.k))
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
