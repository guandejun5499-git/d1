--[[
	KunEvent · 星鲲巡游调度与抢夺判定（ServerScriptService.KunEvent，T11）
	全服：开服后第 9 分钟（K.first）第一次，之后每 4 分钟（K.every）一次（12-04 L7）；提前 20 s 发 kunWarn(id, startAt, personal, seed)（seed 给美术 KunShow 的异兆 / 影过，12-04），到点发 kunStart(id, seed, startAt)，结束发 kunEnd(id, 最多的玩家名, 颗数)。
	新玩家保底：进服 8 分钟后还没抢到过光球，下一次飞行时给他单独来一次（只发给他）；到 10 分钟还没飞就直接预告。
	抢光球：客户端发 kunClaim(stamp, id, orbId)。服务器检查事件和光球存在、光球此刻亮着、时间戳合理、没被抢走，
	再问玩家的家园会话（正在飞、光球所在的星在这趟航线上），通过后广播 kunTaken(id, orbId, userId)。先到先得。
]]
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.OrbitShared.logic.Economy)
local Kun = require(RS.OrbitShared.logic.Kun)
local net = require(RS.OrbitShared.logic.Network).event(true)
local K = E.KUN
local now = function() return workspace:GetServerTimeNow() end

local Event = {}
local events = {} -- id → {id, seed, startAt, orbs, taken, counts, owner, started}
local serial = 0
local joined = {} -- player → {at, caught, personal}
local nextGlobal
local sessionOf
local rng = Random.new()

local function send(ev, ...)
	if ev.owner then
		if ev.owner.Parent then net:FireClient(ev.owner, ...) end
	else
		net:FireAllClients(...)
	end
end

-- Start an event `lead` seconds from now; owner = nil for the whole server, a player for the personal version
local function create(owner, lead)
	serial += 1
	local seed = rng:NextInteger(1, 2 ^ 30)
	local ev = { id = serial, seed = seed, startAt = now() + lead, orbs = Kun.orbs(seed), taken = {}, counts = {}, owner = owner }
	events[ev.id] = ev
	send(ev, "kunWarn", ev.id, ev.startAt, owner ~= nil, ev.seed)
	return ev
end

local function busy(t)
	for _, ev in events do
		if not ev.owner then return true end
	end
	return nextGlobal ~= nil and nextGlobal - t < K.warn + Kun.length() + 5
end

local function step()
	local t = now()
	-- 12-14 (producer): master switch E.KUN.enabled (off for now) stops the timed server cruise and the personal one for
	-- new players; a cruise already announced still runs to its end, and the Studio test button (Event.test) still works
	if not K.enabled then
		nextGlobal = nil
		for _, j in joined do j.personal = true end
	else
		nextGlobal = nextGlobal or t + K.first
		if t >= nextGlobal - K.warn then
			create(nil, nextGlobal - t)
			nextGlobal += K.every
		end
	end
	for id, ev in events do
		if not ev.started and t >= ev.startAt then
			ev.started = true
			send(ev, "kunStart", ev.id, ev.seed, ev.startAt)
		elseif t >= ev.startAt + Kun.length() + 0.5 then
			events[id] = nil
			local top, best = nil, 0
			for player, n in ev.counts do
				if n > best and player.Parent then top, best = player, n end
			end
			send(ev, "kunEnd", ev.id, top and top.DisplayName, best)
		end
	end
	for player, j in joined do
		if not j.caught and not j.personal and player.Parent and t - j.at >= K.personalFrom and not busy(t) then
			local api = sessionOf and sessionOf(player)
			local flying = api and api.flying(player)
			if flying then
				j.personal = true
				create(player, 1.5)
			elseif t - j.at >= K.personalBy then
				j.personal = true
				create(player, K.warn)
			end
		end
	end
end

function Event.claim(player, stamp, id, orbId)
	local ev = events[id]
	if typeof(stamp) ~= "number" or typeof(orbId) ~= "number" or not ev or (ev.owner and ev.owner ~= player) then return end
	local orb = ev.orbs[orbId]
	if not orb or ev.taken[orbId] then return end
	local wall = now()
	if not (stamp >= wall - 0.6 and stamp <= wall + 0.1) or not Kun.open(orb, ev.startAt, stamp) then return end
	local api = sessionOf and sessionOf(player)
	if not api or not api.kunClaim(player, orb.body, rng) then return end
	ev.taken[orbId] = player
	ev.counts[player] = (ev.counts[player] or 0) + 1
	if joined[player] then joined[player].caught = true end
	send(ev, "kunTaken", ev.id, orbId, player.UserId)
end

-- Studio test (T10 testEvent): a server-wide event in 5 s
function Event.test()
	create(nil, 5)
end

function Event.start(lookup)
	sessionOf = lookup
	local function add(player)
		joined[player] = { at = now(), caught = false, personal = false }
		-- A late joiner sees the server event already running
		for _, ev in events do
			if not ev.owner and ev.started then net:FireClient(player, "kunStart", ev.id, ev.seed, ev.startAt) end
		end
	end
	Players.PlayerAdded:Connect(add)
	for _, p in Players:GetPlayers() do add(p) end
	Players.PlayerRemoving:Connect(function(player)
		joined[player] = nil
		for id, ev in events do
			if ev.owner == player then events[id] = nil end
			ev.counts[player] = nil
		end
	end)
	local last = 0
	Run.Heartbeat:Connect(function()
		if os.clock() - last < 0.2 then return end
		last = os.clock()
		step()
	end)
end

return Event
