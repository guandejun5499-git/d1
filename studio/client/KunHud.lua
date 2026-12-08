--[[
	KunHud · 星鲲巡游客户端（StarterPlayerScripts.KunHud，T11，逻辑会话的占位版；12-01 由 KunShow 改名，KunShow 这个名字留给美术的演出模块）
	FirstFlight 把 kunWarn / kunStart / kunTaken / kunEnd / kunReward 转给 :event，把飞行中的点击转给 :click。
	12-04 A4：巨鲲、天空、全场特效交给美术 F7 演出 OrbitShared.KunShow（方案 B6）：kunWarn（带 seed）就 KunShow.new(seed, {personal})，
	  每帧 warn(t − startAt)（−20 → 0）/ run（0 → 20），抢到光球 take(orbId, mine, 光球位置, 火箭)，kunEnd（startAt + 20.5）cleanup。
	  KunHud 保留：U17 横幅（12-07 改用 Notice 顶部金边横幅 + 金色倒计时）、光球（M8 PickupKit，只在玩家正在绕的那颗星的轨道上显示）、点击、奖励飘字。
	  KunShow 不在时退回占位：M7 KunPeng 沿贝塞尔路线从月球上空游到木星上空（再没有就是一串发光球）。
	ctx.flight() 返回 {body = 当前门所在星 key, kind = "lap" / "flyby", rocket = 飞行中的火箭 Model} 或 nil（不在飞行）。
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
local Notice = require(script.Parent:WaitForChild("Notice"))
local K = E.KUN
-- 12-03: the M7 whale is KunPeng (accepted; the old KunKit was deleted). Neon balls while it is missing
local KunKit = SH:FindFirstChild("KunPeng") and require(SH.KunPeng)
-- 12-03: the star orbs are the art's M8 PickupKit "orb" (gold coin + glow); neon balls while it is missing
local PickupKit = SH:FindFirstChild("PickupKit") and require(SH.PickupKit)
-- 12-04 A4: the art's F7 show (whale, sky, vortices, scale snow); the stand-in whale below only runs without it
local KunShow = SH:FindFirstChild("KunShow") and require(SH.KunShow)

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
-- Path length (studs), so a body distance d maps to a path parameter; before the start / after the end the body
-- runs on along the end tangents (the whale swims in from off-screen and out again)
local pathLength
local function along(u)
	if not pathLength then
		pathLength = 0
		for i = 1, 60 do pathLength += (path(i / 60) - path((i - 1) / 60)).Magnitude end
	end
	if u < 0 then return path(0) + (path(0.01) - path(0)).Unit * (u * pathLength) end
	if u > 1 then return path(1) + (path(1) - path(0.99)).Unit * ((u - 1) * pathLength) end
	return path(u)
end
-- KunKit sample: the CFrame d studs behind the head (−Z towards the head), with a slow swimming wave
local function kunSample(head, s)
	return function(d)
		local u = head - d / pathLength
		local wave = Vector3.new(0, math.sin(s * 0.8 - d / 90) * 6 * (0.2 + d / 300), 0)
		local here, ahead = along(u) + wave, along(u + 3 / pathLength)
		return CFrame.lookAt(here, ahead + wave)
	end
end

function Show.new(gui, ctx)
	local self = setmetatable({ ctx = ctx, events = {} }, Show)
	-- U17 banner → 12-07 (user): the shared top gold banner (Notice:big) with the gold countdown pill; drops in when the line changes
	self.notice = Notice.get(gui)
	self.folder = Instance.new("Folder")
	self.folder.Name = "_KunShow"
	self.folder.Parent = workspace
	Run.RenderStepped:Connect(function() self:step() end)
	return self
end

-- One banner line → big title + small line: split after the first "!" or at " · "
local function split(text)
	local i = string.find(text, "! ", 1, true)
	if i then return string.sub(text, 1, i), string.sub(text, i + 2) end
	local a, b = string.find(text, " · ", 1, true)
	if a then return string.sub(text, 1, a - 1), string.sub(text, b + 1) end
	return text, nil
end
function Show:banner(text, clock)
	local title, sub = split(text)
	self.kunKey = "kun:" .. title -- a new title (coming → here → gone) drops in again; the clock only updates
	self.notice:big(self.kunKey, title, sub, { icon = "star", timer = clock })
end
function Show:say(text, seconds)
	self:banner(text, nil)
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

-- The F7 show of an event (one per event, built at the warning or, for a late joiner, at the start)
function Show:show(ev)
	if ev.show or not KunShow or not ev.seed then return end
	local ok, show = pcall(KunShow.new, ev.seed, { personal = ev.personal })
	if ok and show then ev.show = show else warn("KunShow", show) end
end

function Show:event(kind, a, b, c, d)
	local now = workspace:GetServerTimeNow()
	if kind == "kunWarn" then
		self.events[a] = self.events[a] or { id = a, startAt = b, personal = c, seed = d, parts = {}, taken = {}, pending = {} }
		self:show(self.events[a])
		if not KunShow then Sound.play("unlock", nil, 0.6) end
	elseif kind == "kunStart" then
		local ev = self.events[a] or { id = a, personal = false, parts = {}, taken = {}, pending = {} }
		self.events[a] = ev
		ev.startAt, ev.orbs, ev.seed = c, Kun.orbs(b), b
		self:show(ev)
		if not ev.whale and not ev.show and KunKit then
			-- M7 KunKit model (art, 12-02): posed every frame by KK.pose
			local ok, model = pcall(KunKit.build, { lod = "near" })
			if ok and model then
				model.Parent = self.folder
				ev.kun = model
				ev.whale = { model }
				Sound.chord("unlock")
			end
		end
		if not ev.whale and not ev.show then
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
		if ev.show then
			-- F7: sparks and motes fly from the orb to the own rocket (sound only for an orb that was not on screen)
			local flight = c == Players.LocalPlayer.UserId and self.ctx.flight()
			local pos = part and (if part:IsA("Model") then part:GetPivot().Position else part.Position)
			pcall(ev.show.take, ev.show, b, c == Players.LocalPlayer.UserId, pos, flight and flight.rocket or pos)
		end
		if part then
			ev.parts[b] = nil
			if part:IsA("Model") then
				PickupKit.setTaken(part)
			else
				Tween:Create(part, TweenInfo.new(0.25), { Size = Vector3.one * 0.1, Transparency = 1 }):Play()
			end
			game:GetService("Debris"):AddItem(part, 0.3)
		end
	elseif kind == "kunEnd" then
		local ev = self.events[a]
		if ev then self:clear(ev) end
		self.events[a] = nil
		if b and c > 0 then self:say(("KUN IS GONE · TOP: %s, %d ORBS"):format(b, c), 5) else self:say("KUN IS GONE", 3) end
	elseif kind == "kunReward" then
		local extra = {}
		if a.potion then table.insert(extra, "LUCK POTION x1.5 · 5 MIN") end
		if a.scale then table.insert(extra, ("KUN SCALE +1 (%d this flight)"):format(b.scales)) end
		self.ctx.callout(("STAR ORB  +%d%s"):format(a.coins, #extra > 0 and ("  ·  " .. table.concat(extra, "  ·  ")) or ""), ORB_COLOR)
		Sound.play("shard", nil, 1.3)
	end
end

-- 12-08 (user): on the ground the camera follows the whale while it swims (0 → duration); in flight the flight camera
-- stays. It only takes a Custom camera, and lets go as soon as anything else moves the camera (bay page, launch).
function Show:release(ev, reset)
	local f = self.following
	if not f or (ev and f.ev ~= ev) then return end
	self.following = nil
	local cam = workspace.CurrentCamera
	if reset and cam.CameraType == Enum.CameraType.Scriptable and f.cf and (cam.CFrame.Position - f.cf.Position).Magnitude < 40 then
		cam.CameraType = Enum.CameraType.Custom
	end
end
function Show:follow(ev, s, flight)
	local cam = workspace.CurrentCamera
	local m = ev.show and ev.show.kun
	local on = m ~= nil and m.Parent ~= nil and not flight and s >= 0 and s < K.duration - 0.3
	local f = self.following
	-- (ShowFX.shake nudges the camera by a few studs: only a jump of more than 40 studs means another owner)
	if f and f.ev == ev and f.cf and (cam.CameraType ~= Enum.CameraType.Scriptable or (cam.CFrame.Position - f.cf.Position).Magnitude > 40) then
		self:release(ev, false) -- someone else took the camera
		ev.followDone = true
		return
	end
	if not on then
		self:release(ev, true)
		return
	end
	if not f then
		if ev.followDone or cam.CameraType ~= Enum.CameraType.Custom then return end
		f = { ev = ev }
		self.following = f
		cam.CameraType = Enum.CameraType.Scriptable
	elseif f.ev ~= ev then
		return
	end
	-- head = the body segment with the smallest Offset (KunShow poses the segments along the path)
	if not f.head then
		local best
		for _, seg in m:GetChildren() do
			local off = seg:IsA("Model") and seg:GetAttribute("Offset")
			if off and (not best or off < best) then best, f.head = off, seg end
		end
	end
	local head = (f.head or m):GetPivot().Position
	local step = if f.last then head - f.last else Vector3.zero
	f.last = head
	if step.Magnitude > 1e-3 then f.dir = if f.dir then f.dir:Lerp(step.Unit, 0.08).Unit else step.Unit end
	local d = f.dir or Vector3.zAxis
	local side = d:Cross(Vector3.yAxis)
	side = if side.Magnitude < 1e-3 then Vector3.xAxis else side.Unit
	-- behind and to the side of the head, a bit above: the whole whale (about 870 studs) crosses the frame
	local want = CFrame.lookAt(head - d * 520 + side * 420 + Vector3.yAxis * 260, head + d * 120)
	f.cf = if f.cf then f.cf:Lerp(want, 0.1) else want -- smoothed on our own copy, so a shake offset does not build up
	cam.CFrame = f.cf
end

function Show:clear(ev)
	self:release(ev, true)
	if ev.show then pcall(ev.show.cleanup, ev.show) end
	ev.show = nil
	for _, p in ev.parts do p:Destroy() end
	for _, p in ev.whale or {} do p:Destroy() end
	ev.parts, ev.whale, ev.kun = {}, nil, nil
end

function Show:step()
	local now = workspace:GetServerTimeNow()
	local flight = self.ctx.flight()
	local text, clock
	for _, ev in self.events do
		-- F7 show: warn −20 → 0, run 0 → 20 (the recovery ends before kunEnd at +20.5, which cleans up)
		if ev.show and not ev.showFailed then
			local ok, err = pcall(if now < ev.startAt then ev.show.warn else ev.show.run, ev.show, now - ev.startAt)
			if not ok then
				ev.showFailed = true
				warn("KunShow", err)
				self:release(ev, true)
				pcall(ev.show.cleanup, ev.show)
			else
				self:follow(ev, now - ev.startAt, flight)
			end
		end
		if now < ev.startAt then
			local left = math.ceil(ev.startAt - now)
			text = if ev.personal then "A KUN IS COMING FOR YOU! TAP THE ORBS IN FLIGHT" else "KUN passes JUPITER orbit soon! LAUNCH!"
			clock = ("00:%02d"):format(left)
		elseif ev.orbs then
			local s = now - ev.startAt
			text = if flight then "KUN IS HERE! TAP THE GOLDEN ORBS!" else "KUN IS HERE! LAUNCH TO GRAB ORBS"
			clock = ("00:%02d"):format(math.max(0, math.ceil(K.duration - s)))
			-- Whale stand-in: the segments trail along the path
			if ev.kun then
				along(0)
				KunKit.pose(ev.kun, kunSample(s / K.duration, s), s)
			elseif ev.whale then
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
						local size = O.shardSize(g) * 1.6
						if PickupKit then
							part = PickupKit.build("orb", { scale = size / 6 })
							part.Name = "KunOrb"
							part:PivotTo(CFrame.new(pos))
							part.Parent = self.folder
						else
							part = ball(size, ORB_COLOR, self.folder)
							part.Name = "KunOrb"
							part.Position = pos
							local light = Instance.new("PointLight", part)
							light.Color, light.Range, light.Brightness = ORB_COLOR, 14, 2
						end
						ev.parts[orb.id] = part
						ev.at = ev.at or {}
						ev.at[orb.id] = pos
					end
					local left = orb.t + K.orbLife - s
					if part:IsA("Model") then
						PickupKit.animate(part, CFrame.new(ev.at[orb.id]), s)
					else
						part.Transparency = if left < 1 then 1 - left else 0
					end
				elseif part and not ev.taken[orb.id] then
					part:Destroy()
					ev.parts[orb.id] = nil
				end
			end
		end
	end
	if text then
		self:banner(text, clock)
	elseif not (self.sayUntil and os.clock() < self.sayUntil) and self.kunKey then
		self.notice:release(self.kunKey)
		self.kunKey = nil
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
				local point, visible = camera:WorldToViewportPoint(if part:IsA("Model") then part:GetPivot().Position else part.Position)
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
