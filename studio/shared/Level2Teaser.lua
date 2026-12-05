--[[
	Level2Teaser · F10 关卡 2 预告（美术，12-04）→ ReplicatedStorage.OrbitShared.Level2Teaser
	客户端表现，不改数据。第一次到海王星的那一趟：最后一圈结束后插 6 s（逻辑：plan.teaser = { body, start, finish }，
	landStart / duration 顺延，存档 seenL2Teaser）。FlightShow 自动接：这段 segment.type = "teaser"，火箭沿最后一圈的轨道
	继续绕；本模块负责虫洞 A → B 强度、第二星系闪现、白闪、字幕、音效，并每帧把镜头写进 show.teaserCam = { eye, look, fov }，
	FlightCamera 读它（mode "teaser"），不另外抢镜头。邻居的飞行（worldFever = false）不播。
	  T.new(show, seg) → teaser；teaser:at(t)（t = 这段里的秒数）；teaser:close()（淡出字幕后清理）；teaser:cleanup()（立刻清）
	  T.play(opts)  单独演示（验收台 / Edit 预览），阻塞约 6.6 s，自己驱动镜头，结束交还：
	    opts.rocket（可省，默认海王星入轨点）、opts.camera（默认 CurrentCamera）、opts.gui（2D 放哪，默认 PlayerGui / StarterGui）
	时间轴（按 6 s 写，段长不是 6 时按比例缩放）：
	  0.0–1.2  镜头从追尾转到火箭肩后、朝太阳系边缘的虫洞（FlightCamera 交叉淡入 1.2 s）；1.2 s「unlock」降调
	  1.2–3.5  长焦推近（FOV 60 → 让虫洞约占半屏），虫洞升到 B 版：旋臂转速 0.25 → 1.6、底盘变亮、外圈粉色柔光呼吸
	  3.5–4.8  虫洞中心闪出第二星系：品红 / 青双色星云 + 一颗陌生星球的剪影（深色球 + 冷色细轮廓光）；白闪 2 次；「flyby」呼啸
	  4.6–6.0  字幕「A NEW GALAXY IS COMING SOON」淡入；4.8 起 FOV 拉回、视线回到火箭，接返航镜头；虫洞回 A 版
	  6.0–6.6  字幕淡出（返航段里）
	占位：只用 Neon 圆片 / 球和 SoundBank 现有 cue，无上传需求。预告期间虫洞锁定牌暂时隐藏。
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = script.Parent
local O = require(Shared.Orbits)
local Sound = require(Shared.SoundBank)
local Style = require(Shared.UIStyle)
local R = Style.R

local V = Vector3.new
local hex = Color3.fromHex

local T = {}
T.DUR = 6
T.TEXT = "A NEW GALAXY IS COMING SOON"
T.FLASHES = { 3.62, 4.2 } -- 白闪时刻（6 s 时间轴）
T.FADE = 0.6 -- 段结束后字幕淡出
T.SPIN_A, T.SPIN_B = 0.25, 1.6 -- 虫洞旋臂转速（常驻 A 版 / 预告 B 版）

local MAGENTA, CYAN, PINK, ICE = hex("FF4FD8"), hex("4FE6FF"), hex("FF8AD8"), hex("BFF4FF")

local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end

local function fxFolder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name, f.Archivable, f.Parent = "_ShowFX", false, workspace
	end
	return f
end

local function wormholeModel()
	local ow = workspace:FindFirstChild("OrbitWorld")
	local pf = ow and ow:FindFirstChild("Planets")
	return pf and pf:FindFirstChild("WormholeGate")
end

local function guiRoot(opts)
	if opts.gui then return opts.gui end
	local lp = Players.LocalPlayer
	-- Team Create 的 Edit 里 LocalPlayer 也不为空，但没有 PlayerGui：只在运行时等它
	if lp and RunService:IsRunning() then return lp:WaitForChild("PlayerGui") end
	return game:GetService("StarterGui")
end

local function anchor(name, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, V(0.2, 0.2, 0.2), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- 柔光盘：几层同心的半透明 Neon 圆片（正对镜头），由外到内越来越实，远看是一团柔光
-- （引擎柔光贴图放在 Billboard 上太淡，长焦远景几乎看不见，12-04 Edit 里实测）
local function glowDisc(parent, name, color, radius, layers)
	local d = { parts = {}, radius = radius }
	for i, L in ipairs(layers) do -- L = { 半径比例, 最实时的透明度 }
		local p = anchor(name .. i, parent)
		p.Shape = Enum.PartType.Cylinder
		p.Material, p.Color = Enum.Material.Neon, color
		p.Size = V(0.4, 2 * radius * L[1], 2 * radius * L[1])
		d.parts[i] = { part = p, k = L[1], t = L[2] }
	end
	return d
end

-- a：0 = 看不见，1 = 最亮；scale 缩放半径
local function placeDisc(d, pos, toCam, up, a, scale)
	local u = up - toCam * up:Dot(toCam)
	u = u.Magnitude > 1e-3 and u.Unit or Vector3.yAxis
	local cf = CFrame.fromMatrix(pos, toCam, u)
	for i, e in ipairs(d.parts) do
		e.part.CFrame = cf * CFrame.new(i * 0.3, 0, 0) -- 内层略靠前，避免重叠闪烁
		e.part.Transparency = 1 - (1 - e.t) * a
		if scale then
			local w = 2 * d.radius * e.k * scale
			e.part.Size = V(0.4, w, w)
		end
	end
end

function T.new(show, seg, opts)
	opts = opts or {}
	local S = setmetatable({ show = show, seg = seg, opts = opts, fired = {} }, { __index = T })
	S.dur = (seg and seg.dur) or opts.dur or T.DUR
	S.live = RunService:IsRunning() or opts.live
	S.W, S.Wr = O.wormhole.c, O.wormhole.r
	S.root = Instance.new("Folder")
	S.root.Name = "L2Teaser"
	S.root.Parent = fxFolder()

	-- 虫洞 B 版：只改转速和底盘透明度（记下原值，收尾还原），其余是额外加的柔光
	S.wm = wormholeModel()
	S.restore = {}
	if S.wm then
		local vortex = S.wm:FindFirstChild("Vortex")
		if vortex then
			S.vortex = vortex
			S.restore.spin = vortex:GetAttribute("SpinSpeed") or T.SPIN_A
		end
		local disk = S.wm:FindFirstChild("Disk")
		if disk and disk:IsA("BasePart") then
			S.disk = disk
			S.restore.disk = disk.Transparency
		end
	end
	-- 虫洞外圈光晕（放在门面后面，被底盘挡住中间，只露出外圈一圈粉紫光）
	S.halo = glowDisc(S.root, "Halo", PINK, S.Wr * 1.4, { { 1, 0.95 }, { 0.86, 0.92 }, { 0.74, 0.88 } })

	-- 第二星系：双色星云 + 陌生星球剪影（深色球挡住冷色光盘的中间 → 一圈细轮廓光）；都在门面前方，正对镜头
	-- （12-04 Edit：星芒贴图在亮底上露出方形暗边，去掉；光盘分四层、越外越透，边缘才不硬）
	local SOFT = { { 1, 0.95 }, { 0.8, 0.92 }, { 0.6, 0.88 }, { 0.4, 0.84 } }
	S.nebA = glowDisc(S.root, "NebulaA", MAGENTA, S.Wr * 0.95, SOFT)
	S.nebB = glowDisc(S.root, "NebulaB", CYAN, S.Wr * 0.8, SOFT)
	S.rim = glowDisc(S.root, "PlanetRim", ICE, S.Wr * 0.29, { { 1, 0.85 }, { 0.93, 0.6 } })
	local ball = anchor("Planet", S.root)
	ball.Shape = Enum.PartType.Ball
	ball.Size = V(1, 1, 1) * S.Wr * 0.5
	ball.Color, ball.Material = hex("0A0D22"), Enum.Material.SmoothPlastic
	S.ball = ball
	-- 虫洞自带的锁定牌（WORMHOLE · LOCKED / COMING SOON）预告期间先藏起来，免得和字幕重复；收尾还原
	S.labels = {}
	if S.wm then
		for _, d in ipairs(S.wm:GetDescendants()) do
			if d:IsA("BillboardGui") and d.Enabled then
				d.Enabled = false
				table.insert(S.labels, d)
			end
		end
	end

	-- 2D：白闪 + 字幕
	S.sg = Instance.new("ScreenGui")
	S.sg.Name, S.sg.IgnoreGuiInset, S.sg.DisplayOrder, S.sg.ResetOnSpawn = "_L2TeaserUI", true, 60, false
	S.sg.Archivable = false
	S.sg.Parent = guiRoot(opts)
	S.flash = Instance.new("Frame")
	S.flash.Name, S.flash.Size, S.flash.BackgroundColor3, S.flash.BackgroundTransparency, S.flash.BorderSizePixel = "Flash", UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 1, 0
	S.flash.Parent = S.sg
	S.cap = Instance.new("Frame")
	S.cap.Name, S.cap.BackgroundTransparency, S.cap.AnchorPoint = "Caption", 1, Vector2.new(0.5, 0.5)
	S.cap.Position, S.cap.Size, S.cap.Visible = UDim2.fromScale(0.5, 0.74), UDim2.fromOffset(760, 70), false
	S.cap.Parent = S.sg
	S.capScale = Instance.new("UIScale")
	S.capScale.Parent = S.cap
	-- 夜空玻璃衬底：深蓝半透明胶囊 + 青色细边（文字的描边由 R.text 给，彩虹 / 渐变不加在同一个 TextLabel 上）
	S.capBack = Instance.new("Frame")
	S.capBack.Name, S.capBack.AnchorPoint, S.capBack.Position, S.capBack.Size = "Back", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 0, 1, 0)
	S.capBack.BackgroundColor3, S.capBack.BackgroundTransparency, S.capBack.BorderSizePixel = R.PANEL, 1, 0
	S.capBack.Parent = S.cap
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = S.capBack
	S.capEdge = Instance.new("UIStroke")
	S.capEdge.Color, S.capEdge.Thickness, S.capEdge.Transparency = CYAN, 2, 1
	S.capEdge.Parent = S.capBack
	S.capText = Instance.new("TextLabel")
	S.capText.Name, S.capText.Text, S.capText.Size, S.capText.TextTransparency = "Text", T.TEXT, UDim2.fromScale(1, 1), 1
	S.capText.Parent = S.cap
	R.text(S.capText, 40, Color3.new(1, 1, 1), 3.5)
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 40
	fit.Parent = S.capText
	S.capText.TextScaled = true
	S.capStroke = S.capText:FindFirstChild("RStroke")
	return S
end

local function once(S, key, fn)
	if S.fired[key] then return end
	S.fired[key] = true
	if S.live then fn() end
end

-- 字幕透明度（0 = 完全显示）
local function caption(S, a)
	S.capA = a
	S.cap.Visible = a < 1
	S.capText.TextTransparency = a
	if S.capStroke then S.capStroke.Transparency = a end
	S.capBack.BackgroundTransparency = 0.35 + 0.65 * a
	S.capEdge.Transparency = 0.3 + 0.7 * a
end

function T.at(S, t)
	S.t = t
	local x = t * T.DUR / S.dur -- 归一到 6 s 时间轴
	local W = S.W
	local r = S.show.position or W
	-- ① 镜头：火箭肩后，朝虫洞；1.2–3.5 长焦推近，4.8–6 拉回、视线回到火箭
	local dW = W - r
	dW = dW.Magnitude > 1 and dW.Unit or Vector3.zAxis
	local up = Vector3.yAxis - dW * dW.Y
	up = up.Magnitude > 1e-3 and up.Unit or Vector3.xAxis
	local side = dW:Cross(up).Unit
	local s = O.S
	local eye = r - dW * (42 * s) + up * (11 * s) + side * (9 * s)
	local zoomU, backU = smooth((x - 1.2) / 2.3), smooth((x - 4.8) / 1.2)
	-- 火箭在星球背面时，星球会挡住虫洞：把机位沿垂直视线的方向推出星球轮廓（连续变化，不跳）；
	-- 推近时再多让出长焦画面的半宽（约 0.17 × 到星球的距离），星球不进长焦画面
	local body = O.bodies[(S.seg and S.seg.body) or "neptune"]
	if body then
		local rel = eye - body.c
		local perp = rel - dW * rel:Dot(dW)
		local clear = body.r * 1.12 + math.max(0, -rel:Dot(dW)) * 0.17 * zoomU * (1 - backU)
		if rel:Dot(dW) < 0 and perp.Magnitude < clear then
			local pdir = perp.Magnitude > 1e-3 and perp.Unit or up
			eye += pdir * (clear - perp.Magnitude)
		elseif rel:Dot(dW) >= 0 and rel.Magnitude < clear then
			eye += rel.Unit * (clear - rel.Magnitude)
		end
	end
	local D = (W - eye).Magnitude
	local fovZ = math.clamp(math.deg(2 * math.atan(S.Wr * 1.3 / math.max(D, 1))), 5, 60)
	local fov = 60 + (fovZ - 60) * zoomU * (1 - backU)
	local vel = S.show.velocity
	local ahead = (vel and vel.Magnitude > 1) and vel.Unit or dW
	local look = W:Lerp(r + ahead * (40 * s), backU)
	S.show.teaserCam = { eye = eye, look = look, fov = fov }

	-- ② 虫洞 B 版
	local b = smooth((x - 1.2) / 1.0) * (1 - smooth((x - 5.0) / 1.0))
	if S.vortex then S.vortex:SetAttribute("SpinSpeed", T.SPIN_A + (T.SPIN_B - T.SPIN_A) * b) end
	if S.disk then S.disk.Transparency = S.restore.disk + (0.08 - S.restore.disk) * b end
	local toCam = (eye - W).Unit
	local pulse = 0.5 + 0.5 * math.sin(x * 5)
	placeDisc(S.halo, W - toCam * (S.Wr * 0.4), toCam, up, (0.75 + 0.25 * pulse) * b, 1 + 0.06 * pulse)

	-- ③ 第二星系闪现（3.5–4.8）：门面前方（离门心 0.9 个半径，斜看的门面也不会穿过去）
	local g = smooth((x - 3.5) / 0.35) * (1 - smooth((x - 4.6) / 0.45))
	local c = W + toCam * (S.Wr * 0.9)
	local grow = 0.8 + 0.2 * smooth((x - 3.5) / 1.2)
	placeDisc(S.nebA, c + side * (S.Wr * 0.2) + up * (S.Wr * 0.12), toCam, up, g, grow)
	placeDisc(S.nebB, c - side * (S.Wr * 0.22) - up * (S.Wr * 0.1) + toCam * 2, toCam, up, g, grow)
	S.ball.Position = c + toCam * (S.Wr * 0.3) + side * (S.Wr * 0.06)
	S.ball.Transparency = 1 - g
	placeDisc(S.rim, S.ball.Position - toCam * (S.Wr * 0.02), toCam, up, g)

	-- ④ 白闪 ×2
	local fl = 0
	for _, f in ipairs(T.FLASHES) do
		local d = x - f
		if d >= -0.04 and d < 0.3 then
			fl = math.max(fl, d < 0 and (1 + d / 0.04) or (1 - d / 0.3) ^ 2)
		end
	end
	S.flash.BackgroundTransparency = 1 - 0.7 * fl

	-- ⑤ 字幕：4.6 淡入（略放大），段后 FADE 秒淡出
	local inA = smooth((x - 4.6) / 0.35)
	local outA = smooth((t - S.dur) / T.FADE)
	caption(S, 1 - inA * (1 - outA))
	S.capScale.Scale = 0.9 + 0.1 * smooth((x - 4.6) / 0.5)

	-- ⑥ 音效（只在运行时响）
	if x >= 1.2 then once(S, "unlock", function() Sound.play("unlock", nil, 0.55) end) end
	if x >= 3.5 then once(S, "whoosh", function() Sound.play("flyby", nil, 0.7) end) end
	for i, f in ipairs(T.FLASHES) do
		if x >= f then once(S, "flash" .. i, function() Sound.play("lock", nil, 0.55 + 0.1 * i) end) end
	end
	if x >= 4.6 then once(S, "caption", function() Sound.play("reveal", nil, 0.8) end) end
end

-- 段结束：镜头已交还（show.teaserCam 清掉），字幕再留 FADE 秒淡出后清理
function T.close(S)
	if S.closed then return end
	S.closed = true
	S.show.teaserCam = nil
	T.restoreWormhole(S)
	local t0, a0 = os.clock(), S.capA or 1
	task.spawn(function()
		while S.root and S.root.Parent do
			local k = os.clock() - t0
			caption(S, a0 + (1 - a0) * smooth(k / T.FADE))
			for _, d in ipairs({ S.halo, S.nebA, S.nebB, S.rim }) do
				for _, e in ipairs(d.parts) do e.part.Transparency = math.min(1, e.part.Transparency + 0.08) end
			end
			S.ball.Transparency = math.min(1, S.ball.Transparency + 0.08)
			S.flash.BackgroundTransparency = 1
			if k >= T.FADE then break end
			task.wait()
		end
		T.cleanup(S)
	end)
end

function T.restoreWormhole(S)
	if S.vortex and S.vortex.Parent then S.vortex:SetAttribute("SpinSpeed", S.restore.spin) end
	if S.disk and S.disk.Parent then S.disk.Transparency = S.restore.disk end
	for _, l in ipairs(S.labels or {}) do
		if l.Parent then l.Enabled = true end
	end
	S.labels = {}
end

function T.cleanup(S)
	S.closed = true
	if S.show then S.show.teaserCam = nil end
	T.restoreWormhole(S)
	if S.root then S.root:Destroy() S.root = nil end
	if S.sg then S.sg:Destroy() S.sg = nil end
end

-- 单独演示：自己驱动镜头（Scriptable），结束交还原来的镜头
function T.play(opts)
	opts = opts or {}
	local cam = opts.camera or workspace.CurrentCamera
	local nep = O.bodies.neptune
	local p0 = opts.rocket and opts.rocket:GetPivot().Position or O.pt(nep, nep.a0)
	local fake = { position = p0 }
	local S = T.new(fake, nil, opts)
	local saved = { type = cam.CameraType, cf = cam.CFrame, fov = cam.FieldOfView }
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		if opts.rocket then fake.position = opts.rocket:GetPivot().Position end
		S:at(math.min(t, S.dur + T.FADE))
		local c = fake.teaserCam
		if c then
			local w = smooth(t / 1.2)
			cam.CFrame = saved.cf:Lerp(CFrame.lookAt(c.eye, c.look), w)
			cam.FieldOfView = saved.fov + (c.fov - saved.fov) * w
		end
		if t >= S.dur + T.FADE then break end
		if RunService:IsRunning() then RunService.RenderStepped:Wait() else task.wait() end
	end
	T.cleanup(S)
	cam.CameraType, cam.CFrame, cam.FieldOfView = saved.type, saved.cf, saved.fov
end

return T
