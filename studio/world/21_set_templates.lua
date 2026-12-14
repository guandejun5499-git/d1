--[[
	Orbit Roll · 套装件截顶锥模板（ReplicatedStorage.RocketAssets.SetFrustum46 / SetFrustum72）—— M-G1，美术 12-10
	圆柱减去一圈 32 块切平面方块 = 上小下大的截顶锥（32 面，SmoothingAngle 平滑成圆滑锥面）。
	模板尺寸 (2, 4, 4)：轴沿本地 X（和圆柱一样，窄口在 +X），底直径 4、高 2，顶直径 = 4 × 比例
	（0.46 火山体 / 0.72 喷口、喇叭口）；运行时 Size = (高, 底径, 底径)、CFrame 绕 Z 转 90°。
	另有两片尾翼模板 SetFin_mars / SetFin_jupiter：按 PartsSets.FIN 的外缘 / 内缘轮廓，每个四边形拆两个三角形、
	每个三角形用两块楔块拼（翼厚 = FIN.thick），再 CSG 合成一片；属性 Origin = 合成件在翼面坐标系
	（X 离轴、Y 向上、Z 翼厚，原点 = 机轴上燃料舱底面）里的 CFrame，PartsSets 用 frame * Origin 摆放。
	第二期（A-G4，PartsSets2）另加：SetFrustum85（桶形舱半截）、SetHex40（六棱台，上下比 0.405）、SetHex100（六棱柱）、
	  SetCrystal（六棱冰晶：柱身 0.72 + 尖头 0.28，CSG 合成）、SetRing90 / SetRing96 / SetRing70（圆环，内外径比；外径 4、厚 1）、
	  SetFin_neptune / SetFin_kun（渐薄翼：FIN.taper 有值时按 PS.finSurf 拼菱形截面，根部厚、往翼尖变薄，前后缘是薄边）。
	  六棱件底面边心距 2：圆柱先放大到外接圆再切 6 刀，角不会被削圆；转角：两个角在本地 ±Z，两条平行边在本地 ±Y。
	PartsSets 用 UsePartColor 上色。可重复运行（替换同名模板）。只在 Studio 里存在，不受 Rojo 管理（同 ConeTemplate）。
]]
local GS = game:GetService("GeometryService")
local assets = game.ReplicatedStorage:WaitForChild("RocketAssets")

-- 截顶锥 / 棱台本体（底面边心距 2，高 h，中心高 y）：返回 CSG 结果（还在 workspace 里，调用方收尾）
local function solid(ratio, N, h, y)
	local rb = 2
	local rt = rb * ratio
	local cr = N < 12 and rb / math.cos(math.pi / N) or rb -- 棱台：圆柱放大到外接圆，角不被削
	local cyl = Instance.new("Part")
	cyl.Shape = Enum.PartType.Cylinder
	cyl.Size = Vector3.new(h, cr * 2, cr * 2)
	cyl.CFrame = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2)
	cyl.Anchored = true
	cyl.Parent = workspace
	local cutters = {}
	local BIG = 20
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local d = Vector3.new(math.sin(a), 0, math.cos(a))
		-- 切平面：过 (rb·d, −h/2) 和 (rt·d, h/2)；外法线 n
		local n = (d * h + Vector3.new(0, rb - rt, 0)).Unit
		local mid = d * (rb + rt) / 2 + Vector3.new(0, y, 0)
		local c = Instance.new("Part")
		c.Size = Vector3.new(BIG, BIG, BIG)
		c.CFrame = CFrame.lookAt(mid + n * BIG / 2, mid + n * BIG)
		c.Anchored = true
		c.Parent = workspace
		table.insert(cutters, c)
	end
	local ok, res = pcall(function()
		return GS:SubtractAsync(cyl, cutters, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	end)
	cyl:Destroy()
	for _, c in ipairs(cutters) do c:Destroy() end
	assert(ok and res and res[1], "CSG failed: " .. tostring(res))
	res[1].Parent = workspace
	return res[1]
end

local function finalize(p, name, smoothing, attrs)
	local old = assets:FindFirstChild(name)
	if old then old:Destroy() end
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.Material = Enum.Material.SmoothPlastic
	pcall(function() p.SmoothingAngle = smoothing end)
	pcall(function() p.UsePartColor = true end)
	for k, v in pairs(attrs or {}) do p:SetAttribute(k, v) end
	p.Parent = assets
	return p
end

local function build(ratio, name, N)
	N = N or 32
	return finalize(solid(ratio, N, 2, 0), name, N < 12 and 0 or 40, { Ratio = ratio })
end

-- 六棱冰晶：柱身（高 1.44）+ 尖头（高 0.56），总高 2，底面在 −1
local function crystalT(name)
	local body = solid(1, 6, 1.44, -0.28)
	local tip = solid(0.02, 6, 0.56, 0.72)
	local ok, res = pcall(function()
		return GS:UnionAsync(body, { tip }, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	end)
	body:Destroy()
	tip:Destroy()
	assert(ok and res and res[1], "crystal CSG failed: " .. tostring(res))
	return finalize(res[1], name, 0)
end

-- 圆环：外径 4、厚 1（轴沿本地 X），内径 = 4 × ratio
local function ringT(ratio, name)
	local function cyl(h, d)
		local c = Instance.new("Part")
		c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(h, d, d)
		c.CFrame = CFrame.Angles(0, 0, math.pi / 2)
		c.Anchored = true
		c.Parent = workspace
		return c
	end
	local o, i = cyl(1, 4), cyl(3, 4 * ratio)
	local ok, res = pcall(function()
		return GS:SubtractAsync(o, { i }, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	end)
	o:Destroy()
	i:Destroy()
	assert(ok and res and res[1], "ring CSG failed: " .. tostring(res))
	return finalize(res[1], name, 40, { Ratio = ratio })
end

-- 三角形 → 两块楔块（EgoMoose 画法），th = 厚度
local function tri(a, b, c, th, out)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	if ac:Cross(ab).Magnitude < 1e-4 then return end -- 退化三角形
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	for k, spec in ipairs({ { (a + b) / 2, right, back, math.abs(ab:Dot(back)) }, { (a + c) / 2, -right, -back, math.abs(ac:Dot(back)) } }) do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = Vector3.new(th, height, spec[4])
		w.CFrame = CFrame.fromMatrix(spec[1], spec[2], up, spec[3])
		w.Parent = workspace
		table.insert(out, w)
	end
end

local function fin(set)
	local name = "SetFin_" .. set
	local old = assets:FindFirstChild(name)
	if old then old:Destroy() end
	local SH = game.ReplicatedStorage.OrbitShared:Clone()
	SH.Parent = game.ServerStorage
	local PSm = require(SH.PartsSets)
	local F = PSm.FIN[set]
	SH:Destroy()
	local V = Vector3.new
	local wedges = {}
	local first
	if F.taper then
		-- 渐薄翼：上下两层斜面薄片（PS.finSurf 的三角形，下层 z 取反）+ 根部 / 翼尖封口，合成菱形截面的实心翼。
		-- 先放一块轴向对齐的小方块当第一个件：合成件的本地轴跟它走（本地 X = 翼厚方向，±X 面 = 翼面，同旧模板）
		local tris, caps = PSm.finSurf(F)
		local c = (V(F.outer[2][1], F.outer[2][2], 0) + V(F.inner[2][1], F.inner[2][2], 0)) / 2
		first = Instance.new("Part")
		first.Anchored = true
		first.Size = V(0.04, 0.3, 0.3)
		first.CFrame = CFrame.fromMatrix(c, V(0, 0, 1), V(0, 1, 0))
		first.Parent = workspace
		local function flip(v) return V(v.X, v.Y, -v.Z) end
		for _, list in ipairs({ tris, caps }) do
			for _, t in ipairs(list) do
				tri(t[1], t[2], t[3], 0.04, wedges)
				tri(flip(t[1]), flip(t[2]), flip(t[3]), 0.04, wedges)
			end
		end
	else
		for j = 1, #F.outer - 1 do
			local o0, o1 = V(F.outer[j][1], F.outer[j][2], 0), V(F.outer[j + 1][1], F.outer[j + 1][2], 0)
			local i0, i1 = V(F.inner[j][1], F.inner[j][2], 0), V(F.inner[j + 1][1], F.inner[j + 1][2], 0)
			tri(o0, o1, i1, F.thick, wedges)
			tri(o0, i1, i0, F.thick, wedges)
		end
		first = table.remove(wedges, 1)
	end
	local ok, res = pcall(function()
		return GS:UnionAsync(first, wedges, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false })
	end)
	first:Destroy()
	for _, w in ipairs(wedges) do w:Destroy() end
	assert(ok and res and res[1], "fin CSG failed: " .. tostring(res))
	local p = res[1]
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	pcall(function() p.SmoothingAngle = 0 end)
	pcall(function() p.UsePartColor = true end)
	p:SetAttribute("Origin", p.CFrame) -- 建在翼面坐标系原点上，所以世界 CFrame 就是偏移
	p.Parent = assets
	return p
end

local a = build(0.46, "SetFrustum46")
local b = build(0.72, "SetFrustum72")
local fm = fin("mars")
local fj = fin("jupiter")
-- 第二期（A-G4）
local out = { a.Size, b.Size, fm.Size, fj.Size }
for _, p in ipairs({
	build(0.85, "SetFrustum85"), build(0.405, "SetHex40", 6), build(1, "SetHex100", 6), crystalT("SetCrystal"),
	ringT(0.9, "SetRing90"), ringT(0.96, "SetRing96"), ringT(0.7, "SetRing70"), fin("neptune"), fin("kun"),
}) do
	table.insert(out, p.Name .. " " .. tostring(p.Size))
end
return out
