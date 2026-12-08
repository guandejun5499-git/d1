--[[
	Orbit Roll · 验收区整理（Workspace.OrbitWorld._ReviewArea + _M7ReviewB 里的观景台，美术，12-03）
	用户批准 docs/验收台整理方案.md：招牌和立牌写中文；M8 搬到地面（19_m8_review 已改）；M7 星鲲用传送点。
	  · 步道 A：M1 → M6（x −8…0，z 248.5–265.5）；步道 B：M6 → M23（x −4…4，z 294.5–302.5）。
	    宽 8，顶面 −0.02（比甲板低 0.02、两端各压进甲板 0.5，避免 Z-fighting），两侧黄色矮护栏。
	  · 入口：家园 0 后沿的连桥（_PartsReview.Walkway，已经 10 宽）桥头立一块门头招牌「验收区」。
	  · 每座台一块地面立牌（深蓝底 + 青色细边 + 白字，正反两面都有字），只写名称。
	  · M7 星鲲：M8 甲板东端一个发光传送圆台 → 星鲲西侧悬空观景台（x −290，顶面 y 80，40 × 40，放在 _M7ReviewB 里，Persistent）；
	    观景台上一个返回圆台。服务器脚本 _ReviewTeleport 也放在 _M7ReviewB 里，跟着验收台一起删。
	全部在地面 y ≤ 9、家园 0 背后；观景台在星鲲旁的天上，不挡家园和航线。可重复运行（替换 _ReviewArea、观景台和传送脚本）。
]]
local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local V = Vector3.new
local hex = B.hex

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_ReviewArea")
if old then old:Destroy() end
local m = B.model("_ReviewArea")

local WALK, RAIL = hex("6F79C2"), hex("FFC93C")
local PANEL, EDGE, POST = hex("0E2A4A"), hex("4FD8FF"), hex("1B3A5C")

---------------------------------------------------------------- 步道
local function walkway(name, x0, x1, z0, z1)
	local f = B.model(name, m)
	local cx, cz, w, l = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0
	B.box(V(w, 1, l), CFrame.new(cx, -0.52, cz), { Name = "Deck", Color = WALK }, f)
	for _, x in ipairs({ x0 + 0.4, x1 - 0.4 }) do
		B.box(V(0.6, 1.1, l - 1), CFrame.new(x, 0.53, cz), { Name = "Rail", Color = RAIL }, f)
	end
	return f
end
walkway("WalkwayA", -8, 0, 248.5, 265.5)
walkway("WalkwayB", -4, 4, 294.5, 302.5)

---------------------------------------------------------------- 立牌
local function face(part, faceEnum, text)
	local g = Instance.new("SurfaceGui")
	g.Face = faceEnum
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0
	g.Parent = part
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = PANEL
	bg.BorderSizePixel = 0
	bg.Parent = g
	local inset = Instance.new("Frame")
	inset.AnchorPoint = Vector2.new(0.5, 0.5)
	inset.Position = UDim2.fromScale(0.5, 0.5)
	inset.Size = UDim2.new(1, -10, 1, -10)
	inset.BackgroundTransparency = 1
	inset.Parent = bg
	Instance.new("UICorner", inset).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness, st.Transparency = EDGE, 4, 0.15
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = inset
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(0.88, 0.72)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = inset
	local ts = Instance.new("UIStroke")
	ts.Color, ts.Thickness = hex("08182C"), 3
	ts.Parent = t
end

-- ground：立牌脚下（甲板顶面 y 0）；dir：牌面朝向（玩家走来的方向）
local function sign(name, text, ground, dir, w, h, y)
	w, h, y = w or 6, h or 1.8, y or 3.4
	local f = B.model(name, m)
	local c = ground + V(0, y, 0)
	local cf = CFrame.lookAt(c, c + dir)
	local panel = B.box(V(w, h, 0.25), cf, { Name = "Panel", Color = PANEL }, f)
	face(panel, Enum.NormalId.Front, text)
	face(panel, Enum.NormalId.Back, text)
	local postH = y + h / 2 - 0.2
	for _, s in ipairs({ -1, 1 }) do
		local p = ground + cf.RightVector * s * (w / 2 - 0.5)
		B.box(V(0.35, postH, 0.35), CFrame.new(p + V(0, postH / 2, 0)) * cf.Rotation, { Name = "Post", Color = POST }, f)
	end
	return f
end

local NZ, NX, PX = V(0, 0, -1), V(-1, 0, 0), V(1, 0, 0)
sign("Sign_Entrance", "验收区", V(0, 0, 168.6), NZ, 12, 2.4, 7.2)
sign("Sign_Parts", "部件 F3", V(-12, 0, 178), NZ)
sign("Sign_M1", "M1 高档部件", V(-20, 0, 219), NZ, 7)
sign("Sign_M6", "M6 支架", V(8, 0, 267.5), NZ)
sign("Sign_M23", "M2·M3", V(10, 0, 304.5), NZ)
sign("Sign_M8", "M8 拾取物", V(30, 0, 304.5), NZ, 6.5)
sign("Sign_P0", "P0 运行态资产", V(52.5, 0, 190.5), NX, 7.5)
sign("Sign_Paid", "付费支架", V(151.5, 0, 190.5), NX)
sign("Sign_Drone", "维修无人机", V(219.5, 0, 221), NZ, 6.5)
sign("Sign_M7", "M7 星鲲 · 传送", V(178, 0, 322), NX, 7.5)

---------------------------------------------------------------- 传送圆台
local function pad(name, pos, parent)
	local f = B.model(name, parent)
	local base = B.cyl(6, 0.3, CFrame.new(pos + V(0, 0.13, 0)), { Name = "Pad", Color = PANEL }, f)
	B.deco(B.cyl(5, 0.06, CFrame.new(pos + V(0, 0.31, 0)), { Name = "Glow", Color = EDGE, Material = Enum.Material.Neon, Transparency = 0.25 }, f))
	B.deco(B.cyl(3.4, 0.08, CFrame.new(pos + V(0, 0.33, 0)), { Name = "Core", Color = PANEL }, f))
	local hit = B.box(V(5, 4, 5), CFrame.new(pos + V(0, 2.3, 0)), { Name = "Hit", Transparency = 1, CanCollide = false, CanQuery = false }, f)
	hit.CanTouch = true
	local att = Instance.new("Attachment", base)
	att.Position = V(0, 0.4, 0)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(EDGE)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(1, 1.6)
	pe.Speed = NumberRange.new(2.5, 4)
	pe.SpreadAngle = Vector2.new(12, 12)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Rate = 14
	pe.Parent = att
	return f
end
pad("TeleportPad", V(172, 0, 322), m)

---------------------------------------------------------------- M7 观景台（放在 _M7ReviewB 里）
local m7 = root:FindFirstChild("_M7ReviewB")
local report = "review area ok"
if m7 then
	for _, n in ipairs({ "ViewDeck", "_ReviewTeleport" }) do
		local o = m7:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local vd = B.model("ViewDeck", m7)
	local C, TOP = V(-290, 0, 887), 80
	B.box(V(40, 1, 40), CFrame.new(C + V(0, TOP - 0.5, 0)), { Name = "Deck", Color = hex("2A2F55") }, vd)
	B.deco(B.box(V(40.4, 0.2, 40.4), CFrame.new(C + V(0, TOP - 0.8, 0)), { Name = "DeckEdge", Color = hex("B46BFF"), Material = Enum.Material.Neon, Transparency = 0.4 }, vd))
	for _, s in ipairs({ { V(0, 0, -19.7), V(39, 1.1, 0.6) }, { V(0, 0, 19.7), V(39, 1.1, 0.6) }, { V(-19.7, 0, 0), V(0.6, 1.1, 39) }, { V(19.7, 0, 0), V(0.6, 1.1, 39) } }) do
		B.box(s[2], CFrame.new(C + s[1] + V(0, TOP + 0.55, 0)), { Name = "Rail", Color = RAIL }, vd)
	end
	pad("ReturnPad", C + V(-12, TOP, 0), vd)
	local keep = m
	m = vd -- sign() 往当前 m 里放
	sign("Sign_Return", "返回验收区", C + V(-17, TOP, 0), PX, 6.5)
	sign("Sign_View", "M7 星鲲", C + V(17, TOP, -16), PX, 6)
	m = keep

	local s = Instance.new("Script")
	s.Name = "_ReviewTeleport"
	s.Source = [[
-- 验收区传送（美术，12-03；发布前随验收台一起删）：验收区 TeleportPad ⇄ 星鲲观景台 ReturnPad
local m7 = script.Parent
local area = workspace:WaitForChild("OrbitWorld"):WaitForChild("_ReviewArea")
local Players = game:GetService("Players")
local last = {}
local function hook(padModel, dest, lookAt)
	padModel:WaitForChild("Hit").Touched:Connect(function(hit)
		local ch = hit.Parent
		local plr = ch and Players:GetPlayerFromCharacter(ch)
		if not plr or (last[plr] and os.clock() - last[plr] < 2) then return end
		last[plr] = os.clock()
		pcall(function() plr:RequestStreamAroundAsync(dest, 5) end)
		ch:PivotTo(CFrame.lookAt(dest, Vector3.new(lookAt.X, dest.Y, lookAt.Z)))
	end)
end
local vd = m7:WaitForChild("ViewDeck")
hook(area:WaitForChild("TeleportPad"), Vector3.new(-280, 83.5, 887), Vector3.new(0, 83.5, 887))
hook(vd:WaitForChild("ReturnPad"), Vector3.new(172, 3.5, 313), Vector3.new(100, 3.5, 313))
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
]]
	s.Parent = m7
else
	report = report .. " (no _M7ReviewB: teleport skipped)"
end

m.Parent = root
SH:Destroy()
return report
