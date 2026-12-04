--[[
	Orbit Roll · M1 验收台：第 4–5 档部件（Workspace.OrbitWorld._M1Review）
	放在 _PartsReview 后面（家园背后星空，中心世界 z ≈ 232），从家园方向（−Z 侧）看：
	前排 4 件史诗（鼻锥 / 燃料舱 / 发动机 / 尾翼套燃料舱轮廓），后排 4 件传说，右边两枚整箭（全史诗 / 全传说）+ R15 比例人。
	每件上方 BillboardGui 名字（取 PartPad.NAMES）。验收通过、用户说删再删。
]]

local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local PP = require(SH.PartPad)

local C = B.C
local V = Vector3.new
local hex = B.hex
local HOME_COLOR = hex("3BD85C")

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_M1Review")
if old then old:Destroy() end
local m = B.model("_M1Review")

-- 本地坐标：+X = 观察者右手，+Z = 朝向观察者（家园方向）
local R = CFrame.new(0, 0, 232) * CFrame.Angles(0, math.pi, 0)
local function P(x, y, z) return R * CFrame.new(x, y, z) end

B.box(V(64, 1, 34), P(4, -0.5, 0), { Name = "Deck", Color = hex("2A2F55") }, m)
B.box(V(64.4, 0.2, 34.4), P(4, -0.2, 0), { Name = "DeckEdge", Color = hex("A45CFF"), Material = Enum.Material.Neon, Transparency = 0.4 }, m)

local function label(cf, text, color)
	local a = B.box(V(0.2, 0.2, 0.2), cf, { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(7, 1.2)
	bb.LightInfluence = 0
	bb.MaxDistance = 200
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Parent = bb
	local st = Instance.new("UIStroke", t)
	st.Color = hex("101326")
	st.Thickness = 2
end

local TC = { [4] = hex("C78CFF"), [5] = hex("FFD050") }
for row, tier in ipairs({ 4, 5 }) do
	local z = row == 1 and 6 or -8
	for k, slot in ipairs({ "nose", "tank", "engine", "fins" }) do
		local x = -22 + (k - 1) * 9
		local base = P(x, 0, z) * CFrame.Angles(0, math.pi, 0) -- 部件正面朝观察者
		B.cylAt(5.2, 0, 0.4, base, { Name = "Plinth", Color = C.graphite }, m)
		local cf = base * CFrame.new(0, 0.4, 0)
		local top
		if slot == "nose" then
			top = B.nose(tier, cf, m):GetAttribute("Height")
		elseif slot == "tank" then
			top = B.tank(tier, cf, HOME_COLOR, m):GetAttribute("Height")
		elseif slot == "engine" then
			top = B.engine(tier, cf * CFrame.new(0, 1.7, 0), m):GetAttribute("Height") + 1.7
		else
			local ghost = B.cylAt(4, 0, 6, cf * CFrame.new(0, 0.4, 0), { Name = "TankGhost", Color = hex("1C1640"), Transparency = 0.6 }, m)
			B.deco(ghost)
			B.fins(tier, cf * CFrame.new(0, 1.6, 0), m)
			top = 6.4
		end
		label(cf * CFrame.new(0, top + 1.6, 0), PP.NAMES[slot][tier], TC[tier])
	end
end

-- 整箭：全史诗 / 全传说（真实比例）+ R15 比例人
for i, tier in ipairs({ 4, 5 }) do
	local cf = P(18 + (i - 1) * 10, 0, -1) * CFrame.Angles(0, math.pi, 0)
	B.cylAt(6, 0, 0.4, cf, { Name = "Plinth", Color = C.graphite }, m)
	local r = B.rocket({ nose = tier, tank = tier, engine = tier, fins = tier }, HOME_COLOR, cf * CFrame.new(0, 2.2, 0), m)
	label(cf * CFrame.new(0, r:GetAttribute("Height") + 4.5, 0), tier == 4 and "ALL EPIC" or "ALL LEGEND", TC[tier])
end
B.box(V(1, 5, 1), P(31, 2.5, 3), { Name = "R15Ref", Color = hex("3B6BE8") }, m)
label(P(31, 6.2, 3), "R15 · 5 studs", hex("E6ECF5"))

m.Parent = root
SH:Destroy()
return "m1 review ok"
