--[[
	Orbit Roll · 熔合炉成品（A-G7b，12-12 总控审过）—— 美术 12-12。替代 12-11 的白模 _FuseWhite（本脚本会删掉它）。
	位置不变（12-12 代验收通过）：每个家园组装舱（中心 L(33.8, 0, −6.5)，底座北沿 z = 2.5）北边，
	  中心 L(FUSE_X, 0, FUSE_Z) = L(33.8, 0, 12.6)，底板 12.2 和组装舱底座之间 4 格走道；正面朝家园中心（−X）。
	  6 个家园都建，邻居（k ≠ 0）是简化版：去掉灯、文字，不挂转动 / 浮动标签，只留光柱呼吸。
	和白模相比（尺寸一样，1 倍搭好后整体 ScaleTo 1.6）：
	  ① 玻璃舱：SmoothPlastic 近白，透明 0.6，反光 0.12（不用 Glass 材质：Glass 背后的半透明件不渲染，光柱会看不见，
	     见《制作规范》1 节）；外侧两条竖向白色高光条，舱顶 / 舱底各一道磨砂环
	  ② 舱内光柱：Neon 粉细芯 Ø0.6（Ø1.4 会把金件染成粉白，12-12 实测改细），PulseFX 呼吸（透明 0.45 ↔ 0.65，2 s 一次）
	  ③ 导管：每根 5 段拼成弧（石墨外管 + 关节小球 + 粉色 Neon 芯），正前那座不接管
	  ④ 投料座：只留光盘，白模的灰色小件占位删掉；合成时由 FuseFX 冒小件
	  ⑤ 金件 FuseProduct：先放一件金色闪光鼻锥占位（属性 Placeholder），逻辑按 Workshop.fusable 第一行调 FuseFX.setProduct 换掉 / 藏起来
	  ⑥ 两道粉环改成 12 段 Neon 小块的空心环（白模是实心圆盘，玻璃变清楚后会横切光柱），各自 SpinFX 反向慢转 8 s 一圈
	  天线球 PulseFX 慢闪；舱座里一个粉色点光源（亮度 0.6、范围 8，放低一点免得把金件照粉；邻居版没有）
	给 FuseFX 的挂点（都在 Base 上，Attachment，缩放之后按世界坐标挂）：
	  ShopPrompt（E 交互点，逻辑挂 Prompt，距离 8–10）、HintAnchor（招牌）、
	  FeederTop_0..4（投料座顶，0 = 正前）、Path_i_A / _C / _B（i = 1..4，导管芯的二次贝塞尔：起点 / 控制点 / 终点）、
	  ChamberBase（舱底）、ChamberMid（舱中）、ProductAnchor（金件悬浮位）
	标签：Model 带 CollectionService 标签 FuseStation、属性 ShopKind = "fuse"、HomeIndex = k。可重复运行。
]]

local CollectionService = game:GetService("CollectionService")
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
local TOP = 1.75 -- 台面高
local SEAT_H, GLASS_H = 0.65, 3.65
local GLASS_Y = TOP + SEAT_H -- 玻璃筒底
local CAP_Y = GLASS_Y + GLASS_H

local function bez(a, c, b, t)
	return a * (1 - t) ^ 2 + c * 2 * (1 - t) * t + b * t * t
end

local function build(K, LITE)
	local H = B.homeFrame(K)
	local folder = B.homeFolder(K)
	for _, n in ipairs({ "_FuseWhite", "FuseStation" }) do
		local old = folder:FindFirstChild(n)
		if old then old:Destroy() end
	end
	local s = B.model("FuseStation")
	local P = H * CFrame.new(FUSE_X, 0, FUSE_Z) * CFrame.Angles(0, math.pi / 2, 0) -- 本地 −Z（正面）朝 −X = 家园中心
	local anchors = {} -- 名字 → 本地坐标（1 倍），缩放之后挂到 Base 上

	-- 底板（和三家店一样）
	local base = B.box(V(7.6, 0.4, 7.6), P * CFrame.new(0, 0.2, 0), { Name = "Base", Color = C.graphite }, s)
	B.box(V(7.8, 0.08, 7.8), P * CFrame.new(0, 0.34, 0), { Name = "BaseTrim", Color = PINK }, s)

	-- 圆台
	B.cylAt(7.2, 0.4, 0.45, P, { Name = "Foot", Color = C.graphite }, s)
	B.cylAt(6.4, 0.85, 0.85, P, { Name = "Body", Color = C.white }, s)
	B.cylAt(6.46, 1.18, 0.2, P, { Name = "Band", Color = PINK }, s)
	B.cylAt(6.0, 1.7, 0.05, P, { Name = "Top", Color = hex("E9E6F6") }, s)

	-- ① ② 玻璃舱 + 光柱
	local seat = B.cylAt(2.6, TOP, SEAT_H, P, { Name = "ChamberSeat", Color = C.graphite }, s)
	local column = B.cylAt(0.6, GLASS_Y, GLASS_H, P, { Name = "Column", Color = PINK, Material = NEON, Transparency = 0.55, CastShadow = false }, s)
	column:SetAttribute("PulseBase", 0.45)
	column:SetAttribute("PulseAmp", 0.2)
	column:SetAttribute("PulseSpeed", math.pi) -- 2 s 一次呼吸
	column:SetAttribute("FXMaxDist", 150)
	CollectionService:AddTag(column, "PulseFX")
	B.cylAt(2.0, GLASS_Y, GLASS_H, P, { Name = "Glass", Color = hex("F4F2FF"), Transparency = 0.6, Reflectance = 0.12, CastShadow = false }, s)
	for _, y in ipairs({ GLASS_Y, CAP_Y - 0.24 }) do
		B.cylAt(2.06, y, 0.24, P, { Name = "Frost", Color = hex("F4F2FF"), Transparency = 0.25 }, s)
	end
	for _, h in ipairs({ { -40, 0.12, 3.2 }, { 25, 0.07, 2.4 } }) do -- 竖向高光条（正面 = −Z，角度从正面往右为正）
		local a = math.rad(h[1])
		local cf = P * CFrame.Angles(0, -a, 0) * CFrame.new(0, GLASS_Y + GLASS_H / 2, -1.02)
		B.box(V(h[2], h[3], 0.04), cf, { Name = "GlassShine", Color = Color3.new(1, 1, 1), Transparency = 0.3, CastShadow = false }, s)
	end
	if not LITE then
		local light = Instance.new("PointLight")
		light.Name = "ChamberLight"
		light.Color = PINK
		light.Brightness = 0.6
		light.Range = 8
		light.Shadows = false
		light.Parent = seat
	end
	anchors.ChamberBase = V(0, GLASS_Y + 0.2, 0)
	anchors.ChamberMid = V(0, GLASS_Y + GLASS_H / 2, 0)
	anchors.ProductAnchor = V(0, GLASS_Y + 1.9, 0)

	-- ⑥ 两道粉环（空心，12 段）
	for i, y in ipairs({ TOP + 1.45, TOP + 3.3 }) do
		local ring = B.model("GlassRing_" .. i, s)
		local anchor = B.box(V(0.1, 0.1, 0.1), P * CFrame.new(0, y, 0), { Name = "RingPivot", Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, ring)
		B.segRing(P * CFrame.new(0, y, 0), 1.15, 12, 0.5, 0.1, 0.1, { Name = "RingSeg", Color = PINK, Material = NEON, Transparency = 0.2, CastShadow = false }, ring)
		ring.PrimaryPart = anchor
		if not LITE then
			ring:SetAttribute("SpinSpeed", (i == 1 and 1 or -1) * math.pi / 4) -- 8 s 一圈，两道反向
			ring:SetAttribute("SpinMaxDist", 150)
			CollectionService:AddTag(ring, "SpinFX")
		end
	end

	-- 顶盖 + 天线
	B.cylAt(2.7, CAP_Y, 0.55, P, { Name = "Cap", Color = C.graphite }, s)
	B.cylAt(2.2, CAP_Y + 0.55, 0.04, P, { Name = "CapRim", Color = PINK, Material = NEON, Transparency = 0.3 }, s)
	B.cylAt(0.16, CAP_Y + 0.55, 0.6, P, { Name = "Antenna", Color = C.graphite }, s)
	local tip = B.ball(0.32, P * CFrame.new(0, CAP_Y + 1.25, 0), { Name = "AntennaTip", Color = PINK, Material = NEON }, s)
	tip:SetAttribute("PulseBase", 0)
	tip:SetAttribute("PulseAmp", 0.45)
	tip:SetAttribute("PulseSpeed", 2)
	tip:SetAttribute("FXMaxDist", 150)
	if not LITE then CollectionService:AddTag(tip, "PulseFX") end

	-- ⑤ 金件占位
	local nose = RK.part("nose", 3, B.homeColor(K))
	if B.applyShiny then B.applyShiny(nose, 1) end
	do
		local _, sz = nose:GetBoundingBox()
		nose:ScaleTo(1.55 / math.max(sz.X, sz.Y, sz.Z))
		local bb = nose:GetBoundingBox()
		nose.WorldPivot = CFrame.new(bb.Position) * nose:GetPivot().Rotation -- 轴心放到包围盒中心，自转不绕圈
		nose:PivotTo(P * CFrame.new(anchors.ProductAnchor))
		nose.Name = "FuseProduct"
		nose:SetAttribute("Placeholder", true)
		nose.Parent = s
		if not LITE then -- 转 + 浮（RocketFX）：和 FuseFX.setProduct 换上来的件同一套参数
			nose:SetAttribute("SpinSpeed", math.pi * 2 / 6)
			nose:SetAttribute("SpinFollowParent", true)
			nose:SetAttribute("BobAmp", 0.4)
			nose:SetAttribute("BobSpeed", math.pi * 2 / 2.4)
			CollectionService:AddTag(nose, "SpinFX")
		end
	end

	-- ③ ④ 投料座 + 弧形导管（正前方 = 本地 −Z）
	for i = 0, 4 do
		local a = math.rad(72 * i)
		local F = P * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -2.35) -- i = 0 正前方
		B.box(V(0.84, 0.75, 0.84), F * CFrame.new(0, TOP + 0.375, 0), { Name = "Feeder", Color = C.white }, s)
		B.box(V(1.0, 0.17, 1.0), F * CFrame.new(0, TOP + 0.835, 0), { Name = "FeederCap", Color = C.graphite }, s)
		B.cylAt(0.8, TOP + 0.92, 0.04, F, { Name = "FeederGlow", Color = PINK, Material = NEON, Transparency = 0.15 }, s)
		anchors["FeederTop_" .. i] = P:PointToObjectSpace((F * CFrame.new(0, TOP + 1.35, 0)).Position)
		if i ~= 0 then -- 正前方那座挡在舱座前面，不接管
			local a0 = (F * CFrame.new(0, TOP + 0.6, 0.45)).Position
			local a1 = (P * CFrame.Angles(0, -a, 0) * CFrame.new(0, TOP + 0.45, -1.3)).Position
			local c = (a0 + a1) / 2 + V(0, 0.9, 0)
			local prev = a0
			for k = 1, 5 do
				local q = bez(a0, c, a1, k / 5)
				B.beamBetween(prev, q, 0.22, 0.22, { Name = "Conduit", Color = C.graphite }, s)
				B.beamBetween(prev + V(0, 0.12, 0), q + V(0, 0.12, 0), 0.08, 0.08, { Name = "ConduitGlow", Color = PINK, Material = NEON, CastShadow = false }, s)
				if k < 5 then B.ball(0.22, CFrame.new(q), { Name = "ConduitJoint", Color = C.graphite }, s) end
				prev = q
			end
			local up = V(0, 0.12, 0)
			anchors["Path_" .. i .. "_A"] = P:PointToObjectSpace(a0 + up)
			anchors["Path_" .. i .. "_C"] = P:PointToObjectSpace(c + up)
			anchors["Path_" .. i .. "_B"] = P:PointToObjectSpace(a1 + up)
		end
	end

	for _, x in ipairs(s:GetDescendants()) do
		if x:IsA("BasePart") then x.Anchored = true end
	end
	s.WorldPivot = P
	s:ScaleTo(SCALE)

	-- 挂点（缩放之后按世界坐标挂）
	local function attach(name, localPos)
		local at = Instance.new("Attachment")
		at.Name = name
		at.Parent = base
		at.WorldPosition = (P * CFrame.new(localPos * SCALE)).Position
		return at
	end
	for name, v in pairs(anchors) do attach(name, v) end
	attach("ShopPrompt", V(0, 2.5 / SCALE, -6.6 / SCALE))
	local ha = attach("HintAnchor", V(0, 13.2 / SCALE, 0))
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
	s:SetAttribute("HomeIndex", K)
	CollectionService:AddTag(s, "FuseStation")
	if LITE then B.lite(s, {}) end
	s.Parent = folder
	return s
end

local out = {}
for _, k in ipairs(TARGETS) do
	local s = build(k, k ~= 0)
	local n = 0
	for _, d in ipairs(s:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	table.insert(out, k .. "=" .. tostring(s:GetPivot().Position) .. " parts " .. n)
	task.wait()
end
SH:Destroy()
return "fuse station · " .. table.concat(out, " · ")
