--[[
	KunShow · 星鲲巡游客户端（StarterPlayerScripts.KunShow，T11，逻辑会话的占位版）
	FirstFlight 把 kunWarn / kunStart / kunTaken / kunEnd / kunReward 转给 :event，把飞行中的点击转给 :click。
	占位表现（美术 F：巨鲲模型 / 游动动画、光球、预告 UI 之后替换）：
	  横幅倒计时；一串发光球体沿贝塞尔路线从月球上空游到木星上空；光球 = 霓虹球，只在玩家正在绕的那颗星的轨道上显示。
	ctx.flight() 返回 {body = 当前门所在星 key, kind = "lap" / "flyby"} 或 nil（不在飞行）。
]]
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local Tween = game:GetService("TweenService")
local SH = game.ReplicatedStorage:WaitForChild("OrbitShared")
local E = require(SH.logic.Economy)
local Kun = require(SH.logic:WaitForChild("Kun"))
local O = require(SH.Orbits)
local Style = require(SH.UIStyle)
local Sound = require(SH.SoundBank)
local Route = require(script.Parent:WaitForChild("RouteShow"))
local K = E.KUN

local Show = {}
Show.__index = Show
local ORB_COLOR = Color3.fromRGB(255, 214, 110)
local WHALE_COLOR = Color3.fromRGB(150, 200, 255)

local function ball(size, color, parent)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * size
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Parent = parent
	return p
end

local function bez(p0, p1, p2, p3, t)
	local u = 1 - t
	return p0 * u * u * u + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t * t * t
end

-- The whale's swim: from beyond the moon, over the moon and Jupiter orbits, out into the far sky
local function path(t)
	local moon, jupiter = O.bodies.moon, O.bodies.jupiter
	return bez(moon.c + Vector3.new(-420, 160, 260), moon.c + Vector3.new(0, 110, 0), jupiter.c + Vector3.new(0, 190, 0), jupiter.c + Vector3.new(460, 220, -320), t)
end

function Show.new(gui, ctx)
	local self = setmetatable({ ctx = ctx, events = {} }, Show)
	local banner = Instance.new("TextLabel")
	banner.Name = "KunBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.115)
	banner.Size = UDim2.fromScale(0.6, 0.05)
	banner.TextScaled = true
	banner.Visible = false
	banner.Parent = gui
	Style.apply(banner, "boost")
	self.banner = banner
	self.folder = Instance.new("Folder")
	self.folder.Name = "_KunShow"
	self.folder.Parent = workspace
	Run.RenderStepped:Connect(function() self:step() end)
	return self
end

function Show:say(text, seconds)
	self.banner.Text = text
	self.banner.Visible = true
	self.sayUntil = if seconds then os.clock() + seconds else nil
end

-- World position of an orb on its planet's orbit (stand-in geometry for planets without their own yet)
function Show:orbPosition(orb, kind)
	local g = Route.geometry(orb.body, kind)
	if not g then return nil end
	local p = O.pt(g, g.a0 + math.pi * 2 * orb.a)
	local rad = (p - g.c).Unit
	return p + rad * (orb.r * g.orbit) + Vector3.yAxis * (orb.h * g.orbit), g
end

function Show:event(kind, a, b, c)
	local now = workspace:GetServerTimeNow()
	if kind == "kunWarn" then
		self.events[a] = self.events[a] or { id = a, startAt = b, personal = c, parts = {}, taken = {}, pending = {} }
		Sound.play("unlock", nil, 0.6)
	elseif kind == "kunStart" then
		local ev = self.events[a] or { id = a, personal = false, parts = {}, taken = {}, pending = {} }
		self.events[a] = ev
		ev.startAt, ev.orbs = c, Kun.orbs(b)
		if not ev.whale then
			ev.whale = {}
			for i = 1, 14 do
				local seg = ball(26 - i * 1.3, WHALE_COLOR, self.folder)
				seg.Transparency = 0.35 + i * 0.03
				seg.Name = "KunWhale"
				table.insert(ev.whale, seg)
			end
			Sound.chord("unlock")
		end
	elseif kind == "kunTaken" then
		local ev = self.events[a]
		if not ev then return end
		ev.taken[b] = c
		local part = ev.parts[b]
		if part then
			ev.parts[b] = nil
			Tween:Create(part, TweenInfo.new(0.25), { Size = Vector3.one * 0.1, Transparency = 1 }):Play()
			game:GetService("Debris"):AddItem(part, 0.3)
		end
	elseif kind == "kunEnd" then
		local ev = self.events[a]
		if ev then self:clear(ev) end
		self.events[a] = nil
		if b and c > 0 then self:say(("星鲲游走了 · %s 抢到最多：%d 颗光球"):format(b, c), 5) else self:say("星鲲游走了", 3) end
	elseif kind == "kunReward" then
		local extra = {}
		if a.potion then table.insert(extra, "幸运药水 ×1.5 · 5 分钟") end
		if a.scale then table.insert(extra, ("鲲鳞 +1（本趟 %d 片）"):format(b.scales)) end
		self.ctx.callout(("星鲲光球  +%d%s"):format(a.coins, #extra > 0 and ("  ·  " .. table.concat(extra, "  ·  ")) or ""), ORB_COLOR)
		Sound.play("shard", nil, 1.3)
	end
end

function Show:clear(ev)
	for _, p in ev.parts do p:Destroy() end
	for _, p in ev.whale or {} do p:Destroy() end
	ev.parts, ev.whale = {}, nil
end

function Show:step()
	local now = workspace:GetServerTimeNow()
	local flight = self.ctx.flight()
	local text
	for _, ev in self.events do
		if now < ev.startAt then
			text = (if ev.personal then "一头星鲲朝你游来！%d 秒后到 · 飞行中点击光球" else "星鲲将在 %d 秒后游过木星轨道！快发射！"):format(math.ceil(ev.startAt - now))
		elseif ev.orbs then
			local s = now - ev.startAt
			text = if flight then "星鲲巡游中 · 点击轨道上的金色光球！" else "星鲲巡游中 · 发射火箭才能抢光球"
			-- Whale stand-in: the segments trail along the path
			if ev.whale then
				for i, seg in ev.whale do
					local t = math.clamp((s - i * 0.18) / K.duration, 0, 1)
					seg.Position = path(t) + Vector3.new(0, math.sin(s * 3 - i * 0.6) * 6, 0)
				end
			end
			-- Orbs of the planet the player is circling now
			for _, orb in ev.orbs do
				local out = s >= orb.t and s <= orb.t + K.orbLife and not ev.taken[orb.id]
				local here = flight and flight.body == orb.body and Route.geometry(orb.body, flight.kind) ~= nil
				local part = ev.parts[orb.id]
				if out and here then
					if not part then
						local pos, g = self:orbPosition(orb, flight.kind)
						part = ball(O.shardSize(g) * 1.6, ORB_COLOR, self.folder)
						part.Name = "KunOrb"
						part.Position = pos
						local light = Instance.new("PointLight", part)
						light.Color, light.Range, light.Brightness = ORB_COLOR, 14, 2
						ev.parts[orb.id] = part
					end
					local left = orb.t + K.orbLife - s
					part.Transparency = if left < 1 then 1 - left else 0
				elseif part and not ev.taken[orb.id] then
					part:Destroy()
					ev.parts[orb.id] = nil
				end
			end
		end
	end
	if text then
		self.banner.Text = text
		self.banner.Visible = true
	elseif not (self.sayUntil and os.clock() < self.sayUntil) then
		self.banner.Visible = false
	end
end

-- Flight press: the nearest orb on screen under the pointer is claimed (same screen radius as the stardust shards)
function Show:click(pos, touch, fire)
	local camera = workspace.CurrentCamera
	local radius = if touch then 84 else 66
	for _, ev in self.events do
		for id, part in ev.parts do
			-- one request per orb; a refused one (not flying any more, taken meanwhile) can be tried again after a second
			if not ev.pending[id] or os.clock() - ev.pending[id] > 1 then
				local point, visible = camera:WorldToViewportPoint(part.Position)
				if visible and (pos - Vector2.new(point.X, point.Y)).Magnitude <= radius then
					ev.pending[id] = os.clock()
					fire(ev.id, id)
					return true
				end
			end
		end
	end
	return false
end

return Show
