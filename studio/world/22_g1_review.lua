--[[
	Orbit Roll · G1 验收台：星球套装第一期（Workspace.OrbitWorld._G1Review）—— M-G1 + F-G1 尾焰，美术 12-10
	原画 A-G1 v4 定稿（燃料舱取 B 版）。从家园方向看：
	  前排 火星 · 赤沙（精英）4 件，后排 木星 · 风暴（史诗）4 件（尾翼套一段燃料舱轮廓）；
	  右边：火星整套（专属尾焰点着）、木星整套（专属尾焰点着）、混搭对照（火星外观套第 1 档部件，看高度跟随档位）+ R15 比例人。
	每件上方 BillboardGui 写名字（品级色：精英金 / 史诗紫）。验收通过、用户说删再删。可重复运行。
	位置：M1 台西边（世界 x −106…−36、z 223…257），甲板东沿紧贴 M1 甲板西沿，从 M1 台直接走过来。
]]

local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local RK = require(SH.RocketKit)
local PS = require(SH.PartsSets)

local C = B.C
local V = Vector3.new
local hex = B.hex
local HOME_COLOR = hex("3BD85C")

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_G1Review")
if old then old:Destroy() end
local m = B.model("_G1Review")

-- 本地坐标：+X = 观察者右手，+Z = 朝向观察者（家园方向）
local R = CFrame.new(-65, 0, 240) * CFrame.Angles(0, math.pi, 0) -- 甲板 x −106…−36、z 223…257，东边紧贴 M1 甲板
local function P(x, y, z) return R * CFrame.new(x, y, z) end

B.box(V(70, 1, 34), P(6, -0.5, 0), { Name = "Deck", Color = hex("2A2F55") }, m)
B.box(V(70.4, 0.2, 34.4), P(6, -0.2, 0), { Name = "DeckEdge", Color = hex("FF7A3A"), Material = Enum.Material.Neon, Transparency = 0.4 }, m)

local function label(cf, text, color, sub)
	local a = B.box(V(0.2, 0.2, 0.2), cf, { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(8, sub and 2 or 1.2)
	bb.LightInfluence = 0
	bb.MaxDistance = 200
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
		line(text, 0, 0.6, color)
		line(sub, 0.6, 0.4, hex("DDE3F5"))
	else
		line(text, 0, 1, color)
	end
end

local TC = { mars = hex("FFC53D"), jupiter = hex("C78CFF") } -- 精英金 / 史诗紫（A-G3 v2）
local TIER_TXT = { mars = "ELITE", jupiter = "EPIC" }
for row, set in ipairs({ "mars", "jupiter" }) do -- 第二期三套在 _G4Review
	local z = row == 1 and 7 or -7
	for k, slot in ipairs({ "nose", "tank", "engine", "fins" }) do
		local x = -24 + (k - 1) * 9
		local base = P(x, 0, z) -- 部件正面（+Z，舷窗 / 熔岩灯那面）朝观察者
		B.cylAt(5.4, 0, 0.4, base, { Name = "Plinth", Color = C.graphite }, m)
		local cf = base * CFrame.new(0, 0.4, 0)
		local top
		if slot == "nose" then
			top = B.skinPart("nose", 3, set, cf, m):GetAttribute("Height") + 0.8
		elseif slot == "tank" then
			top = B.skinPart("tank", 3, set, cf, m, HOME_COLOR):GetAttribute("Height")
		elseif slot == "engine" then
			top = B.skinPart("engine", 3, set, cf * CFrame.new(0, 2.6, 0), m):GetAttribute("Height") + 2.6 -- 架高，喷口下的喷发焰 / 电弧露出来
		else
			local ghost = B.cylAt(4, 0, 6, cf * CFrame.new(0, 1.8, 0), { Name = "TankGhost", Color = hex("1C1640"), Transparency = 0.6 }, m)
			B.deco(ghost)
			B.skinPart("fins", 3, set, cf * CFrame.new(0, 1.8, 0), m)
			top = 7.8
		end
		label(cf * CFrame.new(0, top + 1.8, 0), PS.NAMES[set][slot], TC[set], TIER_TXT[set])
	end
end

-- 整箭：火星整套 / 木星整套（专属尾焰点着），混搭对照（火星外观 × 第 1 档部件）
local FULL = { nose = 3, tank = 3, engine = 3, fins = 3 }
local rockets = {
	{ x = 16, eq = FULL, skin = "mars", title = "MARS SET", sub = "4/4 · lava flame" },
	{ x = 26, eq = FULL, skin = "jupiter", title = "JUPITER SET", sub = "4/4 · storm flame" },
	{ x = 36, eq = { nose = 1, tank = 1, engine = 1, fins = 1 }, skin = "mars", title = "MARS on Tier 1", sub = "height follows tier" },
}
for _, r in ipairs(rockets) do
	local cf = P(r.x, 0, 0)
	B.cylAt(6.4, 0, 0.4, cf, { Name = "Plinth", Color = C.graphite }, m)
	local eq = table.clone(r.eq)
	eq.skin = { nose = r.skin, tank = r.skin, engine = r.skin, fins = r.skin }
	local lift = 6.2
	local rocket = RK.build(eq, HOME_COLOR, cf * CFrame.new(0, lift, 0), m)
	RK.setFlame(rocket, { power = 1 })
	-- 发射架支柱（把火箭架在尾焰上方）
	for _, s in ipairs({ -1, 1 }) do
		B.box(V(0.5, lift + 1, 0.5), cf * CFrame.new(s * 2.9, (lift + 1) / 2, 0), { Name = "Strut", Color = C.graphite2 }, m)
		B.box(V(1.2, 0.3, 0.6), cf * CFrame.new(s * 2.5, lift + 0.6, 0), { Name = "Clamp", Color = C.graphite2 }, m)
	end
	label(cf * CFrame.new(0, lift + rocket:GetAttribute("Height") + 2.2, 0), r.title, TC[r.skin], r.sub)
end

-- R15 比例人（5 格高的简化人形）
local man = P(42, 0, 4)
B.box(V(1, 2, 1), man * CFrame.new(0, 1, 0), { Name = "Legs", Color = hex("2E3A6E") }, m)
B.box(V(2, 2, 1), man * CFrame.new(0, 3, 0), { Name = "Torso", Color = hex("3E7BFF") }, m)
B.box(V(1, 1, 1), man * CFrame.new(0, 4.5, 0), { Name = "Head", Color = hex("FFD3A6") }, m)

for _, d in ipairs(m:GetDescendants()) do
	if d:IsA("BasePart") and d.Name ~= "Deck" then B.deco(d) end
end
m.Parent = root
SH:Destroy()
return m:GetFullName()
