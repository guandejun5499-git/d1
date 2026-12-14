--[[
	Orbit Roll · 星鲲号验收台（Workspace.OrbitWorld._KunReview）—— 原画 A-G5 定稿 B 版「星海鲸」+ 极光纱尾，美术 12-10
	从 G4 台往北看：一排 4 件（星海鲸头、宇宙鲸腹舱、极光纱尾喷口、座头鲸长鳍——尾翼套一段燃料舱轮廓），右边一枚整箭（极光纱尾点着）+ R15 比例人。
	每件上方 BillboardGui 写名字（限定粉）。验收通过、用户说删再删。可重复运行。
	位置：G4 验收台北边（世界 x −176…−120、z 260…290），甲板南沿紧贴 G4 甲板北沿，从 G4 台直接走过来。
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
local old = root:FindFirstChild("_KunReview")
if old then old:Destroy() end
local m = B.model("_KunReview")

-- 本地坐标：+X = 观察者右手，+Z = 朝向观察者（家园方向）
local R = CFrame.new(-148, 0, 275) * CFrame.Angles(0, math.pi, 0) -- 甲板 x −176…−120、z 260…290，南边紧贴 G4 甲板
local function P(x, y, z) return R * CFrame.new(x, y, z) end

B.box(V(56, 1, 30), P(0, -0.5, 0), { Name = "Deck", Color = hex("2A2F55") }, m)
B.box(V(56.4, 0.2, 30.4), P(0, -0.2, 0), { Name = "DeckEdge", Color = hex("FF8AD8"), Material = Enum.Material.Neon, Transparency = 0.4 }, m)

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

local LC = hex("FF8AD8") -- 限定色
for k, slot in ipairs({ "nose", "tank", "engine", "fins" }) do
	local x = -22 + (k - 1) * 9
	local base = P(x, 0, 4)
	B.cylAt(5.4, 0, 0.4, base, { Name = "Plinth", Color = C.graphite }, m)
	local cf = base * CFrame.new(0, 0.4, 0)
	local top
	if slot == "nose" then
		top = B.skinPart("nose", 3, "kun", cf, m):GetAttribute("Height") + 1.6 -- 星星泉
	elseif slot == "tank" then
		top = B.skinPart("tank", 3, "kun", cf, m, HOME_COLOR):GetAttribute("Height")
	elseif slot == "engine" then
		top = B.skinPart("engine", 3, "kun", cf * CFrame.new(0, 3.2, 0), m):GetAttribute("Height") + 3.2 -- 架高，纱尾露出来
	else
		local ghost = B.cylAt(4, 0, 6, cf * CFrame.new(0, 2.2, 0), { Name = "TankGhost", Color = hex("1C1640"), Transparency = 0.6 }, m)
		B.deco(ghost)
		B.skinPart("fins", 3, "kun", cf * CFrame.new(0, 2.2, 0), m)
		top = 8.2
	end
	label(cf * CFrame.new(0, top + 1.8, 0), PS.NAMES.kun[slot], LC, "LIMITED")
end

-- 整箭（极光纱尾点着）
local cf = P(17, 0, 0)
B.cylAt(6.4, 0, 0.4, cf, { Name = "Plinth", Color = C.graphite }, m)
local lift = 7.5
local rocket = RK.build({ nose = 3, tank = 3, engine = 3, fins = 3, skin = { nose = "kun", tank = "kun", engine = "kun", fins = "kun" } }, HOME_COLOR, cf * CFrame.new(0, lift, 0), m)
RK.setFlame(rocket, { power = 1 })
for _, s in ipairs({ -1, 1 }) do
	B.box(V(0.5, lift + 1, 0.5), cf * CFrame.new(s * 2.9, (lift + 1) / 2, 0), { Name = "Strut", Color = C.graphite2 }, m)
	B.box(V(1.2, 0.3, 0.6), cf * CFrame.new(s * 2.5, lift + 0.6, 0), { Name = "Clamp", Color = C.graphite2 }, m)
end
label(cf * CFrame.new(0, lift + rocket:GetAttribute("Height") + 2.2, 0), "STAR KUN SET", LC, "4/4 · aurora veil flame")

-- R15 比例人（5 格高的简化人形）
local man = P(24, 0, 5)
B.box(V(1, 2, 1), man * CFrame.new(0, 1, 0), { Name = "Legs", Color = hex("2E3A6E") }, m)
B.box(V(2, 2, 1), man * CFrame.new(0, 3, 0), { Name = "Torso", Color = hex("3E7BFF") }, m)
B.box(V(1, 1, 1), man * CFrame.new(0, 4.5, 0), { Name = "Head", Color = hex("FFD3A6") }, m)

for _, d in ipairs(m:GetDescendants()) do
	if d:IsA("BasePart") and d.Name ~= "Deck" then B.deco(d) end
end
m.Parent = root
SH:Destroy()
return m:GetFullName()
