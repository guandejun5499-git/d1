--[[
	GuideArrows · 新手引导悬浮箭头（ReplicatedStorage.OrbitShared.GuideArrows）—— W2（12-07 用户定：V 形、白 + 青描边）
	客户端模块：从玩家脚下到引导目标，一串半透明白色 V 形箭头（青色描边，BillboardGui 贴图，竖直正对相机）悬浮在玩家腰部高度
	（离地 HOVER 格）朝目标流动，尖角每帧转向屏幕上的前进方向；目标点地面一圈青白虚线圈。只本地可见。
	GA.setTarget(target, opts)：target = BasePart / Model / Vector3 / nil；同一目标不重复处理，nil 收起
	GA.show(target, opts) / GA.hide()；opts.arrive（到达半径，默认 7）、opts.ring（目标圈半径，默认按目标大小）
	GA.preview(from, target, parent, opts)：编辑器白模用——静态摆一串箭头 + 目标圈到 parent，返回 Folder；opts.live = true 时转相机箭头跟着转
	方案：docs/M2_新手引导箭头方案.md
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local CollectionService = game:GetService("CollectionService")

local GA = {}

-- 12-07 总控白模验收：整体放大 1.4 倍（宽约 2.8）、夹角 70°、间距 3.2
GA.SPACING, GA.SPEED, GA.MAX, GA.MIN_GAP = 2.4, 3, 36, 1.6 -- 12-07 换细宽箭头后间距 3.2 → 2.4
GA.ARRIVE, GA.RING, GA.STOP_R = 7, 3, 3
GA.THICK = 0.1 -- 目标圈厚度
GA.AGENT_R = 1.5
-- 12-07 用户定：箭头悬浮在玩家中间高度（R15 站立时 HumanoidRootPart 中心离地约 3）、半透明、竖直朝相机（billboard）；目标圈仍贴地
GA.HOVER = 2.8
-- 箭头贴图 v2（12-07 用户给参考图）：细、扁的宽角 ^ 形（夹角 124°）白 + 青描边 + 青色柔光，透明底，tools/make_guide_arrow.py 生成；
-- SIZE_W × SIZE_H = 贴图覆盖的格数（512 × 256）。v1（70° 粗 V）是 rbxassetid://100561360379249 / art/ui/guide_arrow.png
GA.IMAGE, GA.SIZE_W, GA.SIZE_H, GA.T_ARROW = "rbxassetid://92706868665167", 3.711, 1.855, 0.35 -- art/ui/guide_arrow_v2.png
GA.RING_Y = 0.1
GA.WHITE, GA.EDGE = Color3.fromHex("F4F8FF"), Color3.fromHex("4FE3F0")
GA.T_WHITE, GA.T_EDGE, GA.T_ARRIVED = 0.35, 0.45, 0.7
GA.FADE_NEAR0, GA.FADE_NEAR1, GA.FADE_END = 1, 4.5, 1.5
GA.REPATH, GA.MOVE_EPS, GA.SAMPLE, GA.MAX_SAMPLES = 0.4, 1.5, 0.5, 400
GA.RING_SEG, GA.RING_SPIN, GA.RING_PULSE, GA.RING_W = 12, math.rad(30), 1.5, 0.5
GA.FADE_RATE = 4 -- 显示 / 到达淡入淡出：1 / 0.25 s

local UP = Vector3.yAxis
local smoothPath

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function newPart(name, size, color, parent, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = size
	p.Transparency = 1
	p.Parent = parent
	return p
end

-- 透明度只在变化时写：a = 0（全隐）… 1（正常）。箭头是一张贴图（rec.img），目标圈是一组零件（rec.parts）
local function setVis(rec, a)
	if a < 0.01 then a = 0 elseif a > 0.99 then a = 1 end
	if a == rec.a or (a ~= 0 and a ~= 1 and math.abs(a - rec.a) < 0.02) then return end
	rec.a = a
	if rec.img then
		rec.img.ImageTransparency = 1 - (1 - GA.T_ARROW) * a
		rec.gui.Enabled = a > 0
		return
	end
	for i, part in rec.parts do
		part.Transparency = 1 - (1 - rec.base[i]) * a
	end
end

local Guide = {}
Guide.__index = Guide

function Guide.new(name)
	local self = setmetatable({}, Guide)
	local folder = Instance.new("Folder")
	folder.Name = name or "_GuideArrows"
	folder.Archivable = false
	self.folder = folder
	self.arrows = {}
	local anchor = newPart("ArrowAnchor", Vector3.new(0.2, 0.2, 0.2), GA.WHITE, folder)
	anchor.CFrame = CFrame.identity
	for i = 1, GA.MAX do
		-- billboard：挂点放在原点的锚件下，Attachment.Position 就是世界坐标；贴图始终正对相机，尖角方向每帧按屏幕上的前进方向转
		local att = Instance.new("Attachment")
		att.Name = ("Arrow%02d"):format(i)
		att.Parent = anchor
		local gui = Instance.new("BillboardGui")
		gui.Name = "Gui"
		gui.Adornee = att
		gui.Size = UDim2.fromScale(GA.SIZE_W, GA.SIZE_H)
		gui.LightInfluence = 0
		gui.AlwaysOnTop = false
		gui.ResetOnSpawn = false
		gui.MaxDistance = 300
		gui.Enabled = false
		local img = Instance.new("ImageLabel")
		img.Name = "Arrow"
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = GA.IMAGE
		img.ImageTransparency = 1
		img.Parent = gui
		gui.Parent = att
		self.arrows[i] = { att = att, gui = gui, img = img, a = 0 }
	end
	self.ring = { parts = {}, base = {}, a = 0 }
	for i = 1, GA.RING_SEG do
		local white = i % 2 == 1
		self.ring.parts[i] = newPart(("Ring%02d"):format(i), Vector3.new(GA.RING_W, GA.THICK, 1), white and GA.WHITE or GA.EDGE, folder)
		self.ring.base[i] = white and GA.T_WHITE or GA.T_EDGE
	end
	self.ringR = nil
	self.mvP, self.mvC = {}, {}
	self.params = RaycastParams.new()
	self.params.FilterType = Enum.RaycastFilterType.Exclude
	self.params.RespectCanCollide = true
	self.gen = 0
	return self
end

function Guide:filter(char)
	local list = { self.folder }
	if char then list[#list + 1] = char end
	local fx = workspace:FindFirstChild("_ShowFX")
	if fx then list[#list + 1] = fx end
	for _, v in CollectionService:GetTagged("Visitor") do list[#list + 1] = v end
	self.params.FilterDescendantsInstances = list
end

-- 向下找地面：从 p 上方 up 格往下打 up + down 格；打不到返回 nil
function Guide:ground(p, up, down)
	local hit = workspace:Raycast(p + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), self.params)
	if not hit then return nil end
	local n = hit.Normal
	if n.Y < 0.6 then n = UP end -- 打到台阶立面 / 墙边：当平地
	return hit.Position, n
end

-- 目标中心和目标圈半径
function Guide:goal()
	local t, opts = self.target, self.opts
	local pos, size
	if typeof(t) == "Vector3" then
		pos = t
	elseif typeof(t) == "Instance" then
		if t:IsA("BasePart") then
			pos, size = t.Position, t.Size
		elseif t:IsA("Model") then
			local cf, s = t:GetBoundingBox()
			pos, size = cf.Position, s
		end
	end
	if not pos then return nil end
	local R = opts.ring or (size and math.clamp(math.max(size.X, size.Z) / 2 + 1, 2.5, 6)) or GA.RING
	return pos, R
end

-- 拐角倒圆（Chaikin 两遍，首尾不动）：箭头按弧长排，拐角处不会挤在一起
function smoothPath(pts)
	for _ = 1, 2 do
		if #pts < 3 then return pts end
		local out = { pts[1] }
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			if i > 1 then out[#out + 1] = a:Lerp(b, 0.25) end
			if i < #pts - 1 then out[#out + 1] = a:Lerp(b, 0.75) end
		end
		out[#out + 1] = pts[#pts]
		pts = out
	end
	return pts
end

-- 算一条路线（会 yield）：返回 点列, 目标中心, 圈半径, 圈高度
function Guide:route(from, char)
	local g, R = self:goal()
	if not g then return nil end
	self:filter(char)
	local dir = flat(from - g)
	dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.xAxis
	local top = math.max(g.Y, from.Y)
	local function edgeAt(r)
		local e = Vector3.new(g.X, top, g.Z) + dir * r
		local p = self:ground(e, 4, 40)
		return p or Vector3.new(e.X, from.Y, e.Z)
	end
	local edge = edgeAt(R)
	local ringY = edge.Y
	local function compute(goalPt)
		local path = PathfindingService:CreatePath({ AgentRadius = GA.AGENT_R, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4 })
		local ok = pcall(function() path:ComputeAsync(from, goalPt) end)
		if not ok or path.Status ~= Enum.PathStatus.Success then return nil end
		local pts = {}
		for i, wp in path:GetWaypoints() do pts[i] = wp.Position end
		if #pts < 2 then return nil end
		pts[1] = from
		return pts
	end
	local pts = compute(edge)
	local stop = edge -- 能走到的终点（到达判定用）
	if not pts and flat(edge - from).Magnitude > 6 then
		-- 终点在障碍里（比如组装舱关着门）：往玩家方向挪 4 格再试，走到那里后直线接到目标圈，箭头和圈不留空当
		local near = edgeAt(R + 4)
		pts = compute(near)
		if pts then
			stop = pts[#pts]
			pts[#pts + 1] = edge
		end
	end
	pts = pts or { from, edge } -- 还不行就走直线
	return smoothPath(pts), g, R, ringY, stop
end

-- 沿路线每 SAMPLE 格采一次地面
function Guide:setPath(pts, g, R, ringY, stop)
	local S, d = {}, 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = flat(b - a).Magnitude
		local n = math.max(1, math.ceil(len / GA.SAMPLE))
		for j = (i == 1 and 0 or 1), n do
			if #S >= GA.MAX_SAMPLES then break end
			local u = j / n
			local p = a:Lerp(b, u)
			local gp, gn = self:ground(p, 4, 8)
			S[#S + 1] = { d = d + len * u, p = gp or p, n = gn or UP }
		end
		d += len
		if #S >= GA.MAX_SAMPLES then break end
	end
	if #S < 2 then
		self.S = nil
		return
	end
	self.S, self.L = S, S[#S].d
	self.g, self.ringY, self.stop = g, ringY, stop or pts[#pts]
	if R ~= self.ringR then
		self.ringR = R
		local len = 2 * math.pi * R / GA.RING_SEG * 0.6
		for _, part in self.ring.parts do part.Size = Vector3.new(GA.RING_W, GA.THICK, len) end
	end
end

-- 路线上第 d 格处的地面点和法线（采样点之间插值；悬浮箭头过台阶时高度顺着插值，不跳）
function Guide:at(d)
	local S = self.S
	d = math.clamp(d, 0, self.L)
	local lo, hi = 1, #S
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if S[mid].d <= d then lo = mid else hi = mid end
	end
	local A, B = S[lo], S[hi]
	local span = B.d - A.d
	local u = span > 1e-4 and (d - A.d) / span or 0
	local p = A.p:Lerp(B.p, u)
	local n = A.n:Lerp(B.n, u)
	n = n.Magnitude > 1e-3 and n.Unit or UP
	return p, n
end

-- 玩家脚下投影到路线上的位置（格）
function Guide:project(feet)
	local S = self.S
	local f = flat(feet)
	local best, bi = math.huge, 1
	for i, s in S do
		local dd = (flat(s.p) - f).Magnitude
		if dd < best then best, bi = dd, i end
	end
	local function seg(i)
		local A, B = S[i], S[i + 1]
		if not A or not B then return nil end
		local a, b = flat(A.p), flat(B.p)
		local ab = b - a
		local l2 = ab:Dot(ab)
		local u = l2 > 1e-6 and math.clamp((f - a):Dot(ab) / l2, 0, 1) or 0
		return (a + ab * u - f).Magnitude, A.d + (B.d - A.d) * u
	end
	local s0, bd = S[bi].d, math.huge
	for _, i in { bi - 1, bi } do
		local dist, d = seg(i)
		if dist and dist < bd then bd, s0 = dist, d end
	end
	return s0
end

-- 摆一帧：t = 时间（秒），feet = 玩家脚下
function Guide:frame(t, feet)
	local parts, cfs = self.mvP, self.mvC
	table.clear(parts)
	table.clear(cfs)
	local A = self.arrowA * self.inA
	local used = 0
	if self.S then
		local SP, L = GA.SPACING, self.L
		local s0 = self:project(feet)
		local off = SP - (t * GA.SPEED) % SP
		local kmax = math.floor((L - s0 - GA.FADE_NEAR0 - off) / SP)
		local kmin = math.max(0, kmax - GA.MAX + 1)
		local prev
		if A > 0 then
			for k = kmin, kmax do
				used += 1
				local r = off + k * SP
				local d = L - r
				local a = A * smooth((d - s0 - GA.FADE_NEAR0) / (GA.FADE_NEAR1 - GA.FADE_NEAR0)) * smooth(r / GA.FADE_END)
				local p = self:at(d)
				if prev and (p - prev).Magnitude < GA.MIN_GAP then
					a = 0 -- 急弯处和前一只挨得太近：这一只先不画，保证不叠
				else
					prev = p
				end
				local rec = self.arrows[used]
				setVis(rec, a)
				if rec.a > 0 then
					-- 中心离地 HOVER；前进方向取水平（不随坡面），转到屏幕上由 aim() 做
					local fw = flat(self:at(d + 0.4) - self:at(d - 0.4))
					if fw.Magnitude < 1e-3 then fw = flat(self.g - p) end
					if fw.Magnitude < 1e-3 then fw = -Vector3.zAxis end
					rec.pos, rec.fw = p + UP * GA.HOVER, fw.Unit
					rec.att.Position = rec.pos
				end
			end
		end
	end
	for i = used + 1, GA.MAX do setVis(self.arrows[i], 0) end
	self:aim()
	-- 目标圈：到达后变淡到 T_ARRIVED
	if self.g then
		local R = self.ringR * (1 + 0.05 * math.sin(2 * math.pi * t / GA.RING_PULSE))
		local c = Vector3.new(self.g.X, self.ringY + GA.RING_Y, self.g.Z)
		local k = 1 - (1 - (1 - GA.T_ARRIVED) / (1 - GA.T_WHITE)) * (1 - self.arrowA)
		setVis(self.ring, self.inA * k)
		for i, part in self.ring.parts do
			local th = t * GA.RING_SPIN + (i - 1) * 2 * math.pi / GA.RING_SEG
			local p = c + Vector3.new(math.cos(th) * R, 0, math.sin(th) * R)
			parts[#parts + 1] = part
			cfs[#cfs + 1] = CFrame.lookAt(p, p + Vector3.new(-math.sin(th), 0, math.cos(th)))
		end
	else
		setVis(self.ring, 0)
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- 贴图的尖角朝上（屏幕 -Y）：把箭头位置和往前 1 格的点投到屏幕上，按两点连线转图（Rotation 顺时针为正）
function Guide:aim()
	local cam = workspace.CurrentCamera
	if not cam then return end
	for _, rec in self.arrows do
		if rec.a > 0 and rec.pos then
			local a, onA = cam:WorldToViewportPoint(rec.pos)
			local b = cam:WorldToViewportPoint(rec.pos + rec.fw)
			if onA or a.Z > 0 then
				local dx, dy = b.X - a.X, b.Y - a.Y
				if b.Z <= 0 then dx, dy = -dx, -dy end -- 前方点到了相机背后：投影反向
				if dx * dx + dy * dy > 1e-4 then
					rec.img.Rotation = math.deg(math.atan2(dx, -dy))
				end
			end
		end
	end
end

function Guide:reset(target, opts)
	self.target, self.opts = target, opts or {}
	self.gen += 1
	self.S, self.g = nil, nil
	self.lastFrom, self.lastRoute = nil, -math.huge
	self.arrowA, self.inA = 0, 0
end

-- 每帧（运行时）
function Guide:step(dt)
	local t = self.target
	if typeof(t) == "Instance" and not t:IsDescendantOf(game) then
		GA.hide()
		return
	end
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		self.folder.Parent = nil
		return
	end
	self.folder.Parent = workspace
	local feet = root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)
	local now = os.clock()
	if not self.busy and now - self.lastRoute >= GA.REPATH
		and (not self.lastFrom or (feet - self.lastFrom).Magnitude > GA.MOVE_EPS) then
		self.busy, self.lastRoute, self.lastFrom = true, now, feet
		local gen = self.gen
		task.spawn(function()
			local ok, pts, g, R, ringY, stop = pcall(self.route, self, feet, char)
			self.busy = false
			if gen ~= self.gen then return end
			if ok and pts then self:setPath(pts, g, R, ringY, stop) end
		end)
	end
	local arrived = false
	if self.g then
		local arrive = self.opts.arrive or GA.ARRIVE
		arrived = flat(feet - self.g).Magnitude < arrive or flat(feet - self.stop).Magnitude < GA.STOP_R
	end
	local rate = GA.FADE_RATE * dt
	self.inA = math.min(1, self.inA + rate)
	self.arrowA = arrived and math.max(0, self.arrowA - rate) or math.min(1, self.arrowA + rate)
	self:frame(now, feet)
end

-- 单例（运行时，一局只建一次对象池）
local guide, conn

function GA.show(target, opts)
	if target == nil then
		GA.hide()
		return
	end
	guide = guide or Guide.new()
	guide:reset(target, opts)
	if not conn then
		conn = RunService.RenderStepped:Connect(function(dt) guide:step(dt) end)
	end
end

function GA.setTarget(target, opts)
	if guide and conn and guide.target == target then return end
	if target == nil then
		if conn then GA.hide() end
		return
	end
	GA.show(target, opts)
end

function GA.hide()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if guide then
		guide.target = nil
		guide.gen += 1
		guide.folder.Parent = nil
	end
end

-- 编辑器白模：from（Vector3，玩家脚下）→ target，静态摆一串到 parent；返回 Folder（调用方负责删）
function GA.preview(from, target, parent, opts)
	local g = Guide.new(opts and opts.name or "GuidePreview")
	g:reset(target, opts)
	g.folder.Parent = parent
	local pts, goal, R, ringY, stop = g:route(from, nil)
	if pts then g:setPath(pts, goal, R, ringY, stop) end
	g.arrowA, g.inA = 1, 1
	g:frame((opts and opts.t) or 0, from)
	if opts and opts.live then
		-- 验收用：编辑器里转相机时箭头方向跟着转（文件夹删掉后自动断开）
		local c
		c = RunService.RenderStepped:Connect(function()
			if not g.folder.Parent then c:Disconnect() return end
			g:aim()
		end)
	end
	return g.folder, pts and #pts or 0
end

GA.Guide = Guide
return GA
