--[[
	Orbit Roll · 合成台（熔合炉）白模（A-G7 A 版，12-11 用户选定）—— 美术 12-11，交总控预检，预检过了再出成品
	位置（12-11 制作人定「组装台北侧」）：每个家园组装舱（中心 L(33.8, 0, −6.5)，底座 18 × 18，北沿 z = 2.5）的北边，
	  中心 L(FUSE_X, 0, FUSE_Z)，底板 12.2 和组装舱底座之间留 GAP 走道；正面朝家园中心（−X）。家园本地 +Z = 背离广场 = 家园 0 的世界北。
	  6 个家园都建（邻居简化版去掉灯和文字）；12-11 第一版放在回收站旁边，制作人改到这里。
	结构（1 倍尺寸，原画同一套数；整体 ScaleTo 1.6）：
	  石墨方底板 7.6 + 品红底边（和三家店一样）
	  圆台：石墨脚 7.2 → 白色台身（品红腰带）→ 浅色台面 6.0，台面高 1.75
	  中央玻璃舱：石墨舱座 2.6 → 玻璃筒 2.0（高 3.65，两道品红光环）→ 石墨顶盖 + 品红圈 + 天线小球；舱里悬一件金色闪光鼻锥（合成产物示意）
	  5 个投料座：围一圈（正前方一个，其余每隔 72°），白座 + 石墨盖 + 品红光盘 + 小部件占位；每座一根导管（石墨 + 品红芯）接到舱座
	  交互：Base 上 Attachment「ShopPrompt」（正面中间、离地 2.5），Model 属性 ShopKind = "fuse"；招牌白模「FUSE」
	白模不加动效（成品再上：舱内光柱、光点沿导管飞、金件慢转 + 浮）。模型名 _FuseWhite，每个 Home_k 下一个，预检后删或转成品。可重复运行。
]]

local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local RK = require(SH.RocketKit)

local TARGETS = { 0, 1, 2, 3, 4, 5 }
local BAY_X, BAY_NORTH = 33.8, 2.5 -- 组装舱中心 x、底座北沿 z（家园本地）
local GAP = 4 -- 组装舱底座和熔合炉底板之间的走道
local FUSE_X, FUSE_Z = BAY_X, BAY_NORTH + GAP + 6.1
local C = B.C
local V = Vector3.new
local hex = B.hex
local NEON = Enum.Material.Neon
local PINK, PINK_D = hex("FF5EC8"), hex("B3237F")
local SCALE = 1.6

local function build(K, LITE)
local H = B.homeFrame(K)
local folder = B.homeFolder(K)
local function L(x, y, z) return H * CFrame.new(x, y, z) end
local old = folder:FindFirstChild("_FuseWhite")
if old then old:Destroy() end
local s = B.model("_FuseWhite")
local P = L(FUSE_X, 0, FUSE_Z) * CFrame.Angles(0, math.pi / 2, 0) -- 本地 −Z（正面）朝 −X = 家园中心

-- 底板（和三家店一样）
local base = B.box(V(7.6, 0.4, 7.6), P * CFrame.new(0, 0.2, 0), { Name = "Base", Color = C.graphite }, s)
B.box(V(7.8, 0.08, 7.8), P * CFrame.new(0, 0.34, 0), { Name = "BaseTrim", Color = PINK }, s)

-- 圆台
B.cylAt(7.2, 0.4, 0.45, P, { Name = "Foot", Color = C.graphite }, s)
B.cylAt(6.4, 0.85, 0.85, P, { Name = "Body", Color = C.white }, s)
B.cylAt(6.46, 1.18, 0.2, P, { Name = "Band", Color = PINK }, s)
B.cylAt(6.0, 1.7, 0.05, P, { Name = "Top", Color = hex("E9E6F6") }, s)
local TOP = 1.75

-- 中央玻璃舱
B.cylAt(2.6, TOP, 0.65, P, { Name = "ChamberSeat", Color = C.graphite }, s)
B.cylAt(2.0, TOP + 0.65, 3.65, P, { Name = "Glass", Color = hex("BFEFFF"), Material = Enum.Material.Glass, Transparency = 0.6 }, s)
for _, y in ipairs({ TOP + 1.45, TOP + 3.3 }) do
	B.cylAt(2.3, y, 0.08, P, { Name = "GlassRing", Color = PINK, Material = NEON, Transparency = 0.2 }, s)
end
local capY = TOP + 0.65 + 3.65
B.cylAt(2.7, capY, 0.55, P, { Name = "Cap", Color = C.graphite }, s)
B.cylAt(2.2, capY + 0.55, 0.04, P, { Name = "CapRim", Color = PINK, Material = NEON, Transparency = 0.2 }, s)
B.cylAt(0.16, capY + 0.55, 0.6, P, { Name = "Antenna", Color = C.graphite }, s)
B.ball(0.32, P * CFrame.new(0, capY + 1.25, 0), { Name = "AntennaTip", Color = PINK, Material = NEON }, s)

-- 舱里的金色闪光鼻锥（合成产物示意）
local nose = RK.part("nose", 3, B.homeColor(K))
if B.applyShiny then B.applyShiny(nose, 1) end
do
	local _, sz = nose:GetBoundingBox()
	nose:ScaleTo(1.55 / math.max(sz.X, sz.Y, sz.Z))
	nose:PivotTo(P * CFrame.new(0, TOP + 0.65 + 1.9, 0))
	nose.Name = "FuseProduct"
	nose.Parent = s
end

-- 5 个投料座 + 导管（正前方 = 本地 −Z）
for i = 0, 4 do
	local a = math.rad(72 * i)
	local F = P * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -2.35) -- i = 0 正前方
	B.box(V(0.84, 0.75, 0.84), F * CFrame.new(0, TOP + 0.375, 0), { Name = "Feeder", Color = C.white }, s)
	B.box(V(1.0, 0.17, 1.0), F * CFrame.new(0, TOP + 0.835, 0), { Name = "FeederCap", Color = C.graphite }, s)
	B.cylAt(0.8, TOP + 0.92, 0.04, F, { Name = "FeederGlow", Color = PINK, Material = NEON, Transparency = 0.15 }, s)
	-- 小部件占位：白色小锥（成品换成该格部件的缩小件 / 光团）
	local mp = RK.part("nose", 1, B.homeColor(K))
	local _, msz = mp:GetBoundingBox()
	mp:ScaleTo(0.55 / math.max(msz.X, msz.Y, msz.Z))
	mp:PivotTo(F * CFrame.new(0, TOP + 1.3, 0))
	mp.Name = "FeederPart"
	mp.Parent = s
	-- 导管：投料座背面 → 舱座侧面（直管白模，成品做成弧形）
	local a0 = (F * CFrame.new(0, TOP + 0.6, 0.45)).Position
	local a1 = (P * CFrame.Angles(0, -a, 0) * CFrame.new(0, TOP + 0.45, -1.3)).Position
	if i ~= 0 then -- 正前方那座挡在舱座前面，不接管
		B.beamBetween(a0, a1, 0.22, 0.22, { Name = "Conduit", Color = C.graphite }, s)
		B.beamBetween(a0 + V(0, 0.12, 0), a1 + V(0, 0.12, 0), 0.08, 0.08, { Name = "ConduitGlow", Color = PINK, Material = NEON }, s)
	end
end

for _, x in ipairs(s:GetDescendants()) do
	if x:IsA("BasePart") then x.Anchored = true end
end
s.WorldPivot = P
s:ScaleTo(SCALE)

-- 交互点 + 招牌白模（缩放之后挂，Billboard 不随缩放）
local pa = Instance.new("Attachment")
pa.Name = "ShopPrompt"
pa.Parent = base
pa.Position = base.CFrame:PointToObjectSpace((P * CFrame.new(0, 2.5, -6.6)).Position)
local ha = Instance.new("Attachment")
ha.Name = "HintAnchor"
ha.Parent = base
ha.Position = base.CFrame:PointToObjectSpace((P * CFrame.new(0, 13.2, 0)).Position)
local bb = Instance.new("BillboardGui")
bb.Name = "ShopSign"
bb.Size = UDim2.fromScale(9, 2.4)
bb.LightInfluence = 0
bb.MaxDistance = 160
bb.Parent = ha
local card = Instance.new("TextLabel")
card.Size = UDim2.fromScale(1, 1)
card.BackgroundColor3 = PINK_D
card.Text = "FUSE"
card.TextScaled = true
card.Font = Enum.Font.GothamBlack
card.TextColor3 = Color3.new(1, 1, 1)
card.Parent = bb
Instance.new("UICorner", card).CornerRadius = UDim.new(0.3, 0)
local st = Instance.new("UIStroke")
st.Color = PINK
st.Thickness = 3
st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
st.Parent = card
s:SetAttribute("ShopKind", "fuse")
if LITE then B.lite(s, { FeederPart = true }) end
s.Parent = folder
return s
end

local out = {}
for _, k in ipairs(TARGETS) do
	local s = build(k, k ~= 0)
	table.insert(out, k .. "=" .. tostring(s:GetPivot().Position))
	task.wait()
end
SH:Destroy()
return "fuse white · " .. table.concat(out, " · ")
