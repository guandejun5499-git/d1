--[[
	CatchUpgrade · 回收支架升级特效（F12，美术，12-02）→ ReplicatedStorage.OrbitShared.CatchUpgrade
	客户端调用：服务器把发射台上的 CatchArms 换成新等级后，在新支架上放一段约 2 s 的升级特效。
	  CU.play(area, level)   area = 发射台所在的 LaunchArea（含 CatchArms）；level = 新等级。
	                         等到 area.CatchArms 的 Level 属性 = level 再播（最多等 3 s，复制延迟兜底）；不阻塞。
	  CU.playOn(arms)        直接对一个 CatchArms 模型播（验收 / 测试用）。
	顺序：台面冲击环 + 闪光 → 每根支架一道能量环从脚扫到顶 + 竖向光柱 → 顶端爆开 → 台面第二道环。
	配色：L1–L4 用各自 LEVELS.color；L5 极光（青 → 绿 → 紫、柔光团上飘、顶端绿色光环）；
	      L6 星环（金 + 奶白 + 彩虹，星芒爆开、彩虹纸屑、台面金环 + 彩虹环两道）。
	只生成临时装饰件（_ShowFX 文件夹 / Terrain 挂点），播完自动清理；不碰撞、不挡射线。
]]
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = script.Parent
local CA = require(Shared.CatchArms)
local FX = require(Shared.ShowFX)

local V = Vector3.new
local hex = Color3.fromHex
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local SOFT = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
local STAR = "rbxasset://textures/glow.png"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local RAINBOW = { hex("FF5E7A"), hex("FF9A2E"), hex("FFD050"), hex("7CF29A"), hex("4FB8FF"), hex("6C7BFF"), hex("B46BFF") }

local CU = {}

-- 每级配色：main 主色（光柱、扫描环）、hi 高光、tip 顶端爆点颜色组、ring 台面环颜色组、theme
local function palette(level)
	if level == 5 then
		return { main = hex("4FE3D0"), hi = hex("D9FFF8"), tip = { hex("6CFFB0"), hex("A46BFF") }, ring = { hex("4FE3D0"), hex("A46BFF") }, theme = "aurora" }
	elseif level >= 6 then
		return { main = hex("FFD050"), hi = hex("FFF4C2"), tip = { hex("FFD050"), hex("FFF4C2") }, ring = { hex("FFD050"), RAINBOW[5] }, theme = "halo" }
	end
	local lv = CA.LEVELS[math.clamp(level, 1, #CA.LEVELS)]
	local c = lv.color
	return { main = c, hi = c:Lerp(Color3.new(1, 1, 1), 0.6), tip = { c, Color3.new(1, 1, 1) }, ring = { c, c:Lerp(Color3.new(1, 1, 1), 0.5) } }
end

local function fxFolder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_ShowFX"
		f.Archivable = false
		f.Parent = workspace
	end
	return f
end

local function anchorPart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Parent = fxFolder()
	return p
end

-- 逐帧驱动：f(u) u ∈ [0, 1]；编辑模式下也能跑（预览用）
local function animate(dur, f, done)
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local u = math.clamp((os.clock() - t0) / dur, 0, 1)
			f(u)
			if u >= 1 then break end
			task.wait()
		end
		if done then done() end
	end)
end

local function burst(pos, tex, colors, n, speed, size, life, opts)
	opts = opts or {}
	local a = Instance.new("Attachment")
	a.Name = "UpgradeBurst"
	a.Parent = workspace.Terrain
	a.WorldPosition = pos
	Debris:AddItem(a, life + 0.5)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = tex
	pe.LightEmission, pe.LightInfluence = 1, 0
	local kp = {}
	for i, c in ipairs(colors) do kp[#kp + 1] = CSK((i - 1) / math.max(1, #colors - 1), c) end
	if #kp == 1 then kp[2] = CSK(1, colors[1]) end
	pe.Color = ColorSequence.new(kp)
	pe.Size = NumberSequence.new({ NSK(0, size * (opts.s0 or 0.4)), NSK(0.3, size), NSK(1, 0) })
	pe.Transparency = NumberSequence.new({ NSK(0, opts.t0 or 0.05), NSK(1, 1) })
	pe.Lifetime = NumberRange.new(life * 0.6, life)
	pe.Speed = NumberRange.new(speed * 0.4, speed)
	pe.SpreadAngle = Vector2.new(opts.spread or 180, opts.spread or 180)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Drag = opts.drag or 2
	pe.Acceleration = opts.acc or V(0, 0, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-120, 120)
	pe.Rate = 0
	pe.Parent = a
	pe:Emit(n)
end

-- 一根支架：H = 当前铰点（Y 轴沿支架），h = 臂高
local function armFX(H, h, pal, level, delay)
	task.delay(delay, function()
		-- 1) 竖向光柱：Beam 从脚下到顶上 2 格，下实上虚、渐显渐隐（半透明，不挡支架）
		local host = anchorPart("UpgradeColumn", V(0.2, 0.2, 0.2), H)
		host.Transparency = 1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a1.Position = V(0, h + 2, 0)
		a0.Parent, a1.Parent = host, host
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a0, a1
		bm.Color = ColorSequence.new(pal.main, pal.hi)
		bm.LightEmission, bm.LightInfluence = 1, 0
		bm.FaceCamera = true
		bm.Width0, bm.Width1 = 2.6, 1.6
		bm.Transparency = NumberSequence.new(1)
		bm.Parent = host
		animate(1.5, function(u)
			local k = u < 0.2 and u / 0.2 or 1 - (u - 0.2) / 0.8
			bm.Transparency = NumberSequence.new({ NSK(0, 1 - 0.6 * k), NSK(0.75, 1 - 0.35 * k), NSK(1, 1) })
			bm.Width0, bm.Width1 = 2.6 + 0.8 * u, 1.6 + 0.8 * u
		end, function() host:Destroy() end)
		-- 2) 能量环：从脚扫到顶（越往上越细），后面拖两道淡环
		for j = 0, 2 do
			task.delay(j * 0.08, function()
				local ring = anchorPart("UpgradeScan", V(0.14, 2.6, 2.6), H * CFrame.Angles(0, 0, math.pi / 2))
				ring.Shape = Enum.PartType.Cylinder
				ring.Color = j == 0 and pal.hi or pal.main
				animate(0.85, function(u)
					local e = 1 - (1 - u) ^ 2
					local d = 2.8 - 1.1 * e
					ring.Size = V(0.14, d, d)
					ring.CFrame = H * CFrame.new(0, 0.2 + (h - 0.2) * e, 0) * CFrame.Angles(0, 0, math.pi / 2)
					ring.Transparency = 0.1 + 0.25 * j + 0.5 * u * u
				end, function() ring:Destroy() end)
			end)
		end
		-- 3) 顶端爆开
		task.delay(0.85, function()
			local top = (H * CFrame.new(0, h + 0.6, 0)).Position
			FX.flash(top, pal.main, 16, 3, 0.5)
			FX.ring(CFrame.new(top), 0.4, pal.theme and 3.6 or 2.6, pal.tip[1], 0.6, { width = 0.25 })
			if pal.theme == "aurora" then
				burst(top, SOFT, { hex("4FE3D0"), hex("6CFFB0"), hex("A46BFF") }, 14, 3.5, 1.4, 1.8, { acc = V(0, 2.5, 0), t0 = 0.35, spread = 70 })
				burst(top, SPARK, { pal.hi, pal.main }, 24, 9, 0.4, 0.8)
			elseif pal.theme == "halo" then
				burst(top, STAR, { pal.hi, pal.main }, 10, 6, 1.6, 1.0, { s0 = 0 })
				burst(top, SPARK, RAINBOW, 30, 10, 0.4, 0.9)
			else
				FX.sparks(top, 18, 0.8, pal.tip)
			end
		end)
	end)
end

function CU.playOn(arms)
	if not arms then return end
	local level = arms:GetAttribute("Level") or 1
	local lv = CA.LEVELS[math.clamp(level, 1, #CA.LEVELS)]
	local pal = palette(level)
	local hinges = {}
	for _, a in ipairs(arms:GetChildren()) do
		if a:IsA("Model") and a:GetAttribute("ClosedPivot") then table.insert(hinges, a:GetPivot()) end
	end
	if #hinges == 0 then return end
	-- 台心：两铰点中点、降到台面（铰点在地脚顶，台面再低 foot）
	local mid = V(0, 0, 0)
	for _, H in ipairs(hinges) do mid += H.Position end
	mid = mid / #hinges - V(0, lv.foot or 0.6, 0) + V(0, 0.1, 0)
	local padCF = CFrame.new(mid)
	-- 台面第一道冲击环 + 闪光
	FX.ring(padCF, 2, 9.5, pal.ring[1], 0.8, { width = 0.5, grow = 1.5 })
	FX.flash(mid + V(0, 3, 0), pal.main, 24, 2.5, 0.7)
	if RunService:IsRunning() then FX.shake(mid, level >= 5 and 0.35 or 0.2, 0.25) end
	for i, H in ipairs(hinges) do armFX(H, lv.h, pal, level, 0.1 + (i - 1) * 0.06) end
	-- 台面第二道环（L6 金 + 彩虹两道，L5 青紫）；L6 彩虹纸屑
	task.delay(1.0, function()
		FX.ring(padCF, 3, 9, pal.ring[2], 0.9, { width = 0.35 })
		if pal.theme == "halo" then
			FX.ring(padCF * CFrame.new(0, 0.05, 0), 2.5, 8.2, pal.ring[1], 1.0, { width = 0.3 })
			FX.confetti(mid + V(0, 4, 0), 40, 0.9, RAINBOW)
		elseif pal.theme == "aurora" then
			burst(mid + V(0, 0.5, 0), SOFT, { hex("4FE3D0"), hex("A46BFF") }, 16, 6, 2.2, 1.6, { spread = 85, acc = V(0, 1.5, 0), t0 = 0.45 })
		end
	end)
end

function CU.play(area, level)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 3 do
			local arms = area and area:FindFirstChild("CatchArms")
			if arms and arms:GetAttribute("Level") == level then
				task.wait(0.05) -- 等模型零件复制完整
				CU.playOn(arms)
				return
			end
			task.wait(0.05)
		end
	end)
end

return CU
