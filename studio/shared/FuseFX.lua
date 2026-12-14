--[[
	FuseFX · 熔合炉动效（ReplicatedStorage.OrbitShared.FuseFX）—— 美术 12-12，A-G7b 成品方案（总控 12-12 审过）
	只在客户端用。熔合炉模型由 world/26_fuse_station.lua 建（Homes.Home_k.FuseStation，标签 FuseStation），挂点都是 Base 上的 Attachment。

	FuseFX.idle(station) → stop()      闲置光点：4 根导管每 1.6 s 各飞 1 颗（错开 0.4 s），0.6 s 走完。
	                                    光柱呼吸、粉环转、天线闪、金件转 + 浮由 RocketFX 的 PulseFX / SpinFX 标签负责，不在这里。
	                                    由 FuseStation.client 按距离开关（120 格内、非邻居简化版），逻辑不用管。
	FuseFX.stopIdle(station)
	FuseFX.setProduct(station, model | nil, opts?)
	                                    舱里悬浮的「当前能合出的那件」。**只由逻辑调**：WorkshopView 在存档快照变化时，
	                                    按 Workshop.fusable 的第一行调；没有可合的就传 nil（藏起来，只剩光柱）。
	                                    model 交给 FuseFX（会被缩放、改名 FuseProduct、放进 station），之后别再动它。
	                                    opts.key = 这一行的标识（如 "nose:3:1"）：和当前一样就不换（传进来的 model 直接销毁），快照频繁刷新也不闪。
	                                    opts.shiny = 0 / 1 / 2：顺手调 BuildLib.applyShiny（model 已经是闪光件就不用传）。
	                                    演出进行中调用会先记下，演出结束再换。
	FuseFX.play(station, opts)          合成演出 1.2 s：
	                                      0.00–0.15 投料座冒出 5 个小件（opts.inputs 的克隆，缩到 0.88 格；没给就用粉色光团）
	                                      0.15–0.60 小件缩没，化成光点沿导管飞进舱底（正前那座直线飞）；旧金件缩掉
	                                      0.60–0.80 舱内白闪、两道粉环收紧、光柱变亮、天线球白闪
	                                      0.80–1.20 新件（opts.result）从舱底升起，快转减速停到悬浮位
	                                                opts.shiny = 1 金色爆点；2 彩虹爆点 + 全屏「SUPER SHINY!」（RollReveal.superShinyFX）
	                                    opts.inputs = 1–5 个 Model（只克隆、不改原件，原件归调用方）；opts.result = Model（交给 FuseFX，演完就是新的 FuseProduct）；
	                                    opts.onDone(finished) —— finished = false 表示被下一次 play 打断。opts.guiParent = 全屏闪的父级（缺省 PlayerGui）。
	                                    **锁**：同一时刻全局只有一份演出（含粒子）；演出中再调 play 会立刻收掉上一份（结果件直接落到悬浮位），再从头播。
	FuseFX.cancel()                     收掉正在播的演出。
	FuseFX.DURATION = 1.2
]]

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local B = require(script.Parent.BuildLib)
local okBank, Bank = pcall(require, script.Parent.SoundBank)

local FX = {}
FX.DURATION = 1.2
FX.PRODUCT_SIZE = 1.55 * 1.6 -- 金件最长边（和建造时的占位一样）
FX.MINI_SIZE = 0.55 * 1.6 -- 投料座小件最长边
FX.DOT_PERIOD, FX.DOT_TRAVEL, FX.DOT_STAGGER = 1.6, 0.6, 0.4

local V = Vector3.new
local PINK = B.hex("FF5EC8")
local DOT = B.hex("FF9AD6") -- 光点用浅粉，不用近白（Bloom 下近白会糊）
local GOLD = B.hex("FFD84A")
local WHITE = Color3.new(1, 1, 1)
local RAINBOW = { B.hex("FF4D6D"), B.hex("FFE14D"), B.hex("3EC5FF"), B.hex("C46BFF") }
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"

local STEP = RunService.RenderStepped
if not pcall(function() RunService.RenderStepped:Connect(function() end):Disconnect() end) then STEP = RunService.Heartbeat end

local states = setmetatable({}, { __mode = "k" })
local function stateOf(station)
	local st = states[station]
	if not st then
		st = {}
		states[station] = st
	end
	return st
end

local function root()
	local f = workspace:FindFirstChild("_FuseFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_FuseFX"
		f.Archivable = false
		f.Parent = workspace
	end
	return f
end

local function att(station, name)
	local base = station:FindFirstChild("Base")
	local a = base and base:FindFirstChild(name)
	return a and a.WorldPosition
end

local function bez(a, c, b, t)
	return a * (1 - t) ^ 2 + c * 2 * (1 - t) * t + b * t * t
end

local function sound(name, at)
	if okBank and Bank.has(name) then Bank.play(name, at) end
end

local function ball(parent, d, color, t)
	local p = Instance.new("Part")
	p.Name = "FuseDot"
	p.Shape = Enum.PartType.Ball
	p.Size = V(d, d, d)
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = t or 0.15
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Archivable = false
	p.Parent = parent
	return p
end

-- 模型：缩到最长边 = size，轴心挪到包围盒中心，摆到 cf；全部锚定、不碰撞
local function fit(model, size, cf)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		elseif d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	local _, sz = model:GetBoundingBox()
	local m = math.max(sz.X, sz.Y, sz.Z)
	if m > 0 then model:ScaleTo(model:GetScale() * size / m) end
	local bb = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(bb.Position) * model:GetPivot().Rotation
	model:PivotTo(cf)
	return model
end

local function isLite(station) return station:GetAttribute("LOD") == "Lite" end

-- 金件转 + 浮：交给 RocketFX（SpinFX + SpinFollowParent + BobAmp），6 s 一圈，±0.4 格，2.4 s 一个来回
local function tagProduct(station, model, on)
	if not model then return end
	if on and not isLite(station) then
		model:SetAttribute("SpinSpeed", math.pi * 2 / 6)
		model:SetAttribute("SpinFollowParent", true)
		model:SetAttribute("BobAmp", 0.4)
		model:SetAttribute("BobSpeed", math.pi * 2 / 2.4)
		CollectionService:AddTag(model, "SpinFX")
	else
		CollectionService:RemoveTag(model, "SpinFX")
	end
end

local function anchorCF(station)
	local p = att(station, "ProductAnchor") or station:GetPivot().Position
	return CFrame.new(p) * station:GetPivot().Rotation
end

local function placeProduct(station, model, opts)
	opts = opts or {}
	local old = station:FindFirstChild("FuseProduct")
	if old and old ~= model then old:Destroy() end
	if not model then return nil end
	fit(model, FX.PRODUCT_SIZE, anchorCF(station))
	if opts.shiny and opts.shiny > 0 then B.applyShiny(model, opts.shiny) end
	model.Name = "FuseProduct"
	model:SetAttribute("Placeholder", nil)
	model.Parent = station
	tagProduct(station, model, true)
	return model
end

function FX.setProduct(station, model, opts)
	opts = opts or {}
	local st = stateOf(station)
	if st.playing then
		if st.pending and st.pending.model and st.pending.model ~= model then st.pending.model:Destroy() end
		st.pending = { model = model, opts = opts }
		return
	end
	if opts.key ~= nil and opts.key == st.key and station:FindFirstChild("FuseProduct") then
		if model then model:Destroy() end
		return
	end
	st.key = opts.key
	placeProduct(station, model, opts)
end

------------------------------------------------------------------ 闲置光点
function FX.idle(station)
	local st = stateOf(station)
	if st.idle then return st.idle end
	local paths = {}
	for i = 1, 4 do
		local a, c, b = att(station, "Path_" .. i .. "_A"), att(station, "Path_" .. i .. "_C"), att(station, "Path_" .. i .. "_B")
		if a and c and b then table.insert(paths, { a, c, b }) end
	end
	local f = Instance.new("Folder")
	f.Name = "Idle_" .. tostring(station:GetAttribute("HomeIndex") or "?")
	f.Archivable = false
	f.Parent = root()
	local dots = {}
	for i = 1, #paths do dots[i] = ball(f, 0.38, DOT, 1) end
	local t0 = os.clock()
	local conn = STEP:Connect(function()
		local t = os.clock() - t0
		for i, d in ipairs(dots) do
			local u = ((t + (i - 1) * FX.DOT_STAGGER) % FX.DOT_PERIOD) / FX.DOT_TRAVEL
			if u < 1 and not st.playing then
				local p = paths[i]
				d.CFrame = CFrame.new(bez(p[1], p[2], p[3], u))
				d.Transparency = 0.15 + 0.85 * math.max(0, (u - 0.8) / 0.2) ^ 2 -- 快到舱底时淡出
			elseif d.Transparency < 1 then
				d.Transparency = 1
			end
		end
	end)
	st.idle = function()
		conn:Disconnect()
		f:Destroy()
		st.idle = nil
	end
	return st.idle
end

function FX.stopIdle(station)
	local st = states[station]
	if st and st.idle then st.idle() end
end

------------------------------------------------------------------ 合成演出
local current -- 正在播的那一份：{ finish = fn }
local tail -- 上一份收尾时留着放完的粒子（下一份开始时直接清掉，保证不叠加）

local function burst(parent, pos, colors, n)
	local holder = Instance.new("Part")
	holder.Name = "FuseBurst"
	holder.Transparency = 1
	holder.Size = V(0.2, 0.2, 0.2)
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.CFrame = CFrame.new(pos)
	holder.Parent = parent
	local keys = {}
	for i, c in ipairs(colors) do keys[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #colors - 1), c) end
	if #keys == 1 then keys[2] = ColorSequenceKeypoint.new(1, colors[1]) end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARK_TEX
	pe.Color = ColorSequence.new(keys)
	pe.LightEmission = 0.6
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Speed = NumberRange.new(5, 11)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 4
	pe.Rate = 0
	pe.Parent = holder
	pe:Emit(n)
	return holder
end

function FX.cancel()
	if current then current.finish(false) end
end

function FX.play(station, opts)
	opts = opts or {}
	if current then current.finish(false) end -- 打断上一份，从头播
	if tail then tail:Destroy() tail = nil end
	local st = stateOf(station)
	st.playing = true
	local f = Instance.new("Folder")
	f.Name = "Play"
	f.Archivable = false
	f.Parent = root()

	local rot = station:GetPivot().Rotation
	local column, tip = station:FindFirstChild("Column"), station:FindFirstChild("AntennaTip")
	local light = station:FindFirstChild("ChamberLight", true)
	local rings = { station:FindFirstChild("GlassRing_1"), station:FindFirstChild("GlassRing_2") }
	local cBase, cMid = att(station, "ChamberBase"), att(station, "ChamberMid")
	local aCF = anchorCF(station)
	local saved = {
		colT = column and column.Transparency, tipC = tip and tip.Color, light = light and light.Brightness,
		ring = { rings[1] and rings[1]:GetScale(), rings[2] and rings[2]:GetScale() },
	}
	if column then column:SetAttribute("FXHidden", true) end -- RocketFX 暂停呼吸，演出接管
	if tip then tip:SetAttribute("FXHidden", true) end

	-- 投料座小件 + 光点路径
	local minis, routes = {}, {}
	local inputs = opts.inputs or {}
	for i = 0, 4 do
		local top = att(station, "FeederTop_" .. i)
		if top then
			local src = #inputs > 0 and inputs[i % #inputs + 1] or nil
			local m = src and src.Archivable and src:Clone() or nil
			if m then
				fit(m, FX.MINI_SIZE, CFrame.new(top) * rot)
				m.Parent = f
				table.insert(minis, { m = m, s = m:GetScale() })
				m:ScaleTo(minis[#minis].s * 0.01)
			else
				local b = ball(f, 0.6, PINK, 0.1)
				b.CFrame = CFrame.new(top)
				table.insert(minis, { b = b })
				b.Size = V(0.01, 0.01, 0.01)
			end
			local a, c, b = att(station, "Path_" .. i .. "_A"), att(station, "Path_" .. i .. "_C"), att(station, "Path_" .. i .. "_B")
			if a then
				routes[#routes + 1] = { top, c, b }
			elseif cBase then -- 正前那座没有导管：直接飞进舱底
				routes[#routes + 1] = { top, (top + cBase) / 2 + V(0, 0.8, 0), cBase }
			end
		end
	end
	local trail = {}
	for r = 1, #routes do
		trail[r] = { ball(f, 0.5, DOT, 1), ball(f, 0.38, DOT, 1), ball(f, 0.28, DOT, 1) }
	end

	local oldProduct = station:FindFirstChild("FuseProduct")
	local oldScale = oldProduct and oldProduct:GetScale()
	tagProduct(station, oldProduct, false)
	local result = opts.result
	local resultScale
	if result then
		fit(result, FX.PRODUCT_SIZE, CFrame.new(cBase or aCF.Position) * rot)
		result.Name = "FuseProductNew"
		result.Parent = station
		resultScale = result:GetScale()
		result:ScaleTo(resultScale * 0.01)
	end
	local flash = ball(f, 1, WHITE, 1)
	flash.CFrame = CFrame.new(cMid or aCF.Position)
	local shiny = opts.shiny or 0
	local gui
	local fired = {}
	local function once(key, fn)
		if not fired[key] then
			fired[key] = true
			fn()
		end
	end

	local conn
	local me = {}
	local function finish(done)
		if current ~= me then return end
		current = nil
		if conn then conn:Disconnect() end
		-- 还原舱体
		if column then
			column:SetAttribute("FXHidden", nil)
			if saved.colT then column.Transparency = saved.colT end
		end
		if tip then
			tip:SetAttribute("FXHidden", nil)
			tip.Color = saved.tipC
		end
		if light then light.Brightness = saved.light end
		for i, r in ipairs(rings) do
			if r and saved.ring[i] then r:ScaleTo(saved.ring[i]) end
		end
		-- 金件落位：有结果 → 结果就是新金件；没有 → 旧的恢复
		if result and result.Parent then
			if oldProduct then oldProduct:Destroy() end
			result:ScaleTo(resultScale)
			result:PivotTo(aCF)
			result.Name = "FuseProduct"
			tagProduct(station, result, true)
		elseif oldProduct and oldProduct.Parent then
			oldProduct:ScaleTo(oldScale)
			oldProduct:PivotTo(aCF)
			tagProduct(station, oldProduct, true)
		end
		st.playing = false
		if st.pending then
			local p = st.pending
			st.pending = nil
			FX.setProduct(station, p.model, p.opts)
		end
		if done then
			tail = f -- 爆点粒子再放 0.8 s；下一份开始时会直接清掉
			task.delay(0.8, function()
				if tail == f then tail = nil end
				f:Destroy()
			end)
		else
			f:Destroy()
			if gui then gui:Destroy() end
		end
		if opts.onDone then task.spawn(opts.onDone, done) end
	end
	me.finish = finish
	current = me

	local t0 = os.clock()
	sound("roll", column)
	conn = STEP:Connect(function()
		local t = os.clock() - t0
		-- ① 投料座小件：0–0.15 弹出，0.15–0.25 缩没
		local k
		if t < 0.15 then
			local u = t / 0.15
			k = u < 0.7 and 1.15 * u / 0.7 or 1.15 - 0.15 * (u - 0.7) / 0.3
		else
			k = math.max(0, 1 - (t - 0.15) / 0.1)
		end
		for _, mi in ipairs(minis) do
			if mi.m then
				if mi.m.Parent then
					if k <= 0 then mi.m.Parent = nil else mi.m:ScaleTo(mi.s * math.max(k, 0.01)) end
				end
			elseif mi.b then
				local d = 0.6 * math.max(k, 0.01)
				mi.b.Size = V(d, d, d)
				mi.b.Transparency = k <= 0 and 1 or 0.1
			end
		end
		-- ② 光点沿导管飞（每路 3 颗拖尾）
		if t >= 0.15 then
			once("fly", function() sound("whoosh", column) end)
			local u = (t - 0.15) / 0.45
			for r, route in ipairs(routes) do
				for j, d in ipairs(trail[r]) do
					local uj = u - (j - 1) * 0.12
					if uj >= 0 and uj <= 1 then
						local e = uj * uj * (3 - 2 * uj)
						d.CFrame = CFrame.new(bez(route[1], route[2], route[3], e))
						d.Transparency = 0.1 + 0.25 * (j - 1)
					elseif d.Transparency < 1 then
						d.Transparency = 1
					end
				end
			end
		end
		-- 旧金件 0.15–0.45 缩掉
		if oldProduct and oldProduct.Parent and t >= 0.15 then
			local u = math.clamp((t - 0.15) / 0.3, 0, 1)
			oldProduct:ScaleTo(oldScale * math.max(0.01, 1 - u))
		end
		-- ③ 成形：白闪 + 粉环收紧 + 光柱变亮 + 天线白闪
		if t >= 0.6 then
			once("form", function()
				sound("reveal", column)
				if tip then tip.Color = WHITE end
			end)
			local u = math.clamp((t - 0.6) / 0.25, 0, 1)
			local d = 1 + 2.4 * u
			flash.Size = V(d, d, d)
			flash.Transparency = 0.25 + 0.75 * u
			local ru = math.clamp((t - 0.6) / 0.35, 0, 1)
			local rk = 1 - 0.35 * math.sin(math.pi * ru)
			for i, r in ipairs(rings) do
				if r and saved.ring[i] then r:ScaleTo(saved.ring[i] * rk) end
			end
			if column then column.Transparency = 0.1 + ((saved.colT or 0.55) - 0.1) * math.clamp((t - 0.6) / 0.6, 0, 1) end
			if light then light.Brightness = 3 - (3 - saved.light) * math.clamp((t - 0.6) / 0.4, 0, 1) end
			if t >= 0.8 and tip then tip.Color = saved.tipC end
		end
		-- ④ 新件升起：快转 → 减速停住；闪光爆点
		if t >= 0.8 then
			once("rise", function()
				if shiny >= 2 then
					burst(f, aCF.Position, RAINBOW, 60)
					sound("legendary", column)
					local ok, RR = pcall(require, script.Parent.RollReveal)
					if ok and RR.superShinyFX then gui = RR.superShinyFX({ parent = opts.guiParent }) end
				elseif shiny == 1 then
					burst(f, aCF.Position, { WHITE, GOLD }, 40)
					sound("legendary", column)
				else
					sound("claim", column)
				end
			end)
			if result and result.Parent then
				local u = math.clamp((t - 0.8) / 0.4, 0, 1)
				local e = 1 - (1 - u) ^ 3
				local from = cBase or aCF.Position
				result:ScaleTo(resultScale * math.max(0.01, math.min(1, 0.3 + 1.4 * u)))
				result:PivotTo(CFrame.new(from:Lerp(aCF.Position, e)) * rot * CFrame.Angles(0, 4 * math.pi * e, 0))
			end
		end
		if t >= FX.DURATION then finish(true) end
	end)
	return me
end

return FX
