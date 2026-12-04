--[[
	Orbit Roll · M6 验收台：回收支架 L5 极光 / L6 星环（Workspace.OrbitWorld._M6Review）
	放在 _M1Review 后面（家园背后星空，中心世界 z ≈ 280），从家园方向（−Z 侧）看，从左到右：
	L4 星辉（对照）合拢夹满配传说火箭 → L5 合拢夹火箭 → L5 张开 → L6 合拢夹火箭 → L6 张开。
	每座台上方 BillboardGui 写级别、臂高和姿态。编辑模式静止，Play 里丝带 / 星环 / 碎片自转、彩虹、呼吸。
	验收通过、用户说删再删。
]]

local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local CA = require(SH.CatchArms)
local RK = require(SH.RocketKit)

local C = B.C
local V = Vector3.new
local hex = B.hex
local HOME_COLOR = hex("3BD85C")

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_M6Review")
if old then old:Destroy() end
local m = B.model("_M6Review")

-- 本地坐标：+X = 观察者右手，+Z = 朝向观察者（家园方向）
local R = CFrame.new(0, 0, 280) * CFrame.Angles(0, math.pi, 0)
local function P(x, y, z) return R * CFrame.new(x, y, z) end

B.box(V(116, 1, 30), P(0, -0.5, 0), { Name = "Deck", Color = hex("2A2F55") }, m)
B.box(V(116.4, 0.2, 30.4), P(0, -0.2, 0), { Name = "DeckEdge", Color = hex("4FE3D0"), Material = Enum.Material.Neon, Transparency = 0.4 }, m)

local function label(cf, text, color, sub)
	local a = B.box(V(0.2, 0.2, 0.2), cf, { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(12, sub and 2.4 or 1.4)
	bb.LightInfluence = 0
	bb.MaxDistance = 260
	bb.Parent = a
	local function line(t, y, h, col)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, y)
		l.Size = UDim2.fromScale(1, h)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = t
		l.TextColor3 = col
		l.Parent = bb
		local st = Instance.new("UIStroke", l)
		st.Color = hex("101326")
		st.Thickness = 2
	end
	if sub then
		line(text, 0, 0.58, color)
		line(sub, 0.62, 0.38, hex("C9D1E0"))
	else
		line(text, 0, 1, color)
	end
end

local CASES = {
	{ level = 4, pose = 0, rocket = true, note = "Closed · reference" },
	{ level = 5, pose = 0, rocket = true, note = "Closed · holding the rocket" },
	{ level = 5, pose = 1, note = "Open" },
	{ level = 6, pose = 0, rocket = true, note = "Closed · holding the rocket" },
	{ level = 6, pose = 1, note = "Open" },
}
local EQ = { nose = 5, tank = 5, engine = 5, fins = 5 }
for i, case in ipairs(CASES) do
	local x = -44 + (i - 1) * 22
	local Pd = P(x, 0, 0)
	B.cylAt(17, 0, 1.0, Pd, { Name = "PadBase", Color = C.graphite }, m)
	B.cylAt(16, 1.0, 0.5, Pd, { Name = "PadDeck", Color = C.graphite2 }, m)
	B.cylAt(7, 1.5, 0.08, Pd, { Name = "LaunchPlate", Color = hex("5A6178") }, m)
	-- 支架左右对着观察者排开：台心本地 X 轴转到观察者的左右方向
	local arms = CA.build(Pd, case.level, m)
	CA.setPose(arms, case.pose)
	if case.rocket then
		RK.build(EQ, HOME_COLOR, Pd * CFrame.new(0, 1.5, 0), m)
	end
	local lvl = CA.LEVELS[case.level]
	label(Pd * CFrame.new(0, 21, 0), ("L%d %s"):format(case.level, lvl.name), lvl.color, ("arm %g · %s"):format(lvl.h, case.note))
end
B.box(V(1, 5, 1), P(56, 2.5, 4), { Name = "R15Ref", Color = hex("3B6BE8") }, m)
label(P(56, 6.4, 4), "R15 · 5 studs", hex("E6ECF5"))

m.Parent = root
SH:Destroy()
return "m6 review ok"
