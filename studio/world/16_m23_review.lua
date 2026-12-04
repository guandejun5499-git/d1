--[[
	Orbit Roll · M2 / M3 验收台：维修机器人 16 款 + 机器人蛋 3 个（Workspace.OrbitWorld._M23Review）
	放在 _M6Review 后面（世界 z ≈ 322），从家园方向（−Z 侧）看：
	  每排一个蛋：左边蛋（展示台上）→ 中间这颗蛋的 4 款机器人（普通 → 传说）→ 右边开蛋裂片（略微炸开）；
	  最后一排：限定 3 款 + 活动「鲲宝」。
	机器人悬浮在小底座上方，头顶 BillboardGui 写名字和稀有度。编辑模式静止，Play 里自转 / 呼吸 / 粒子会动。
	验收通过、用户说删再删。
]]
local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local RK = require(SH.RobotKit)
local EK = require(SH.EggKit)

local V = Vector3.new
local hex = B.hex

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_M23Review")
if old then old:Destroy() end
local m = B.model("_M23Review")

-- 本地坐标：+X = 观察者右手，+Z = 朝向观察者（家园方向）
local R = CFrame.new(0, 0, 322) * CFrame.Angles(0, math.pi, 0)
local function P(x, y, z) return R * CFrame.new(x, y, z) end
local FACE = CFrame.Angles(0, math.pi, 0) -- 模型的 −Z（脸）转向观察者

B.box(V(70, 1, 40), P(0, -0.5, 0), { Name = "Deck", Color = hex("2A2F55") }, m)
B.box(V(70.4, 0.2, 40.4), P(0, -0.2, 0), { Name = "DeckEdge", Color = hex("B46BFF"), Material = Enum.Material.Neon, Transparency = 0.4 }, m)

local NAMES = {
	moon_1 = "Wrenchy", moon_2 = "Bunny Fixer", moon_3 = "Crater Scanner", moon_4 = "Moonlight Knight",
	jupiter_1 = "Stripe Welder", jupiter_2 = "Storm Copter", jupiter_3 = "Red Spot Pincer", jupiter_4 = "Jovian Commander",
	neptune_1 = "Frosty Hammer", neptune_2 = "Deep Diver", neptune_3 = "Gale Patcher", neptune_4 = "Trident King",
	limited_1 = "Golden Smith", limited_2 = "Neon Kitty", limited_3 = "Pixel Dragon", kun = "Baby Kun",
}
local RARITY = { "Common", "Rare", "Epic", "Legendary" }

local function label(cf, text, color, sub)
	local a = B.box(V(0.2, 0.2, 0.2), cf, { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(3.6, sub and 0.95 or 0.55)
	bb.LightInfluence = 0
	bb.MaxDistance = 90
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

local function pedestal(x, z, color)
	B.cylAt(3.0, 0, 0.6, P(x, 0, z), { Name = "Pedestal", Color = hex("3B4060") }, m)
	B.deco(B.cylAt(3.1, 0.4, 0.12, P(x, 0, z), { Name = "PedestalRim", Color = color, Material = Enum.Material.Neon, Transparency = 0.3 }, m))
end

local ROWS = {
	{ egg = "moon", ids = { "moon_1", "moon_2", "moon_3", "moon_4" } },
	{ egg = "jupiter", ids = { "jupiter_1", "jupiter_2", "jupiter_3", "jupiter_4" } },
	{ egg = "neptune", ids = { "neptune_1", "neptune_2", "neptune_3", "neptune_4" } },
	{ ids = { "limited_1", "limited_2", "limited_3", "kun" } },
}
local XS = { -12, -4, 4, 12 }
for r, row in ipairs(ROWS) do
	local z = 13.5 - (r - 1) * 9 -- 第 1 排最靠近观察者
	if row.egg then
		pedestal(-24, z, EK.COLOR[row.egg])
		local egg = EK.build(row.egg)
		egg:PivotTo(P(-24, 2.15, z) * FACE)
		egg.Parent = m
		label(P(-24, 4.6, z), row.egg:upper() .. " EGG", EK.COLOR[row.egg])
		-- 裂片：原位基础上沿 Dir 略微炸开
		local sh = EK.shards(row.egg, P(24, 2.15, z) * FACE)
		for _, s in ipairs(sh:GetChildren()) do
			local d = s:GetAttribute("Dir")
			if d then s:PivotTo(s:GetPivot() + d * 0.7) end
		end
		pedestal(24, z, EK.COLOR[row.egg])
		sh.Parent = m
		label(P(24, 4.8, z), "Shards", EK.COLOR[row.egg])
	end
	for c, id in ipairs(row.ids) do
		local bot = RK.build(id)
		local rar = bot:GetAttribute("Rarity")
		local kind = bot:GetAttribute("Kind")
		pedestal(XS[c], z, RK.RARITY_COLOR[rar])
		bot:PivotTo(P(XS[c], 2.6, z) * FACE)
		bot.Parent = m
		local sub = kind == "limited" and "Limited · Robux" or kind == "event" and "Event" or RARITY[rar]
		label(P(XS[c], 5.0, z), NAMES[id], RK.RARITY_COLOR[rar], sub)
	end
end
B.box(V(1, 5, 1), P(31, 2.5, 17), { Name = "R15Ref", Color = hex("3B6BE8") }, m)
label(P(31, 6.2, 17), "R15 · 5 studs", hex("E6ECF5"))

m.Parent = root
SH:Destroy()
return "m23 review ok"
