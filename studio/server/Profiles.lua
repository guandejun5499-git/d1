local DSS=game:GetService("DataStoreService")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local store=DSS:GetDataStore(Run:IsStudio() and "OrbitFirstFlight_Studio_v2" or "OrbitPlayers_v2")
local session=Http:GenerateGUID(false)
local Workshop=require(game.ReplicatedStorage.OrbitShared.logic.Workshop)
local Robots=require(game.ReplicatedStorage.OrbitShared.logic.Robots)
local Index=require(game.ReplicatedStorage.OrbitShared.logic.Index)
local StarLog=require(game.ReplicatedStorage.OrbitShared.logic.StarLog)
local Profiles={}
local memory={}
local function update(player,transform,opening)
	local key=tostring(player.UserId)
	for attempt=1,4 do
		if player:GetAttribute("SessionOnly") then
			local data=transform(memory[key])
			if data then memory[key]=data end
			return data
		end
		local ok,result=pcall(store.UpdateAsync,store,key,transform)
		if ok then return result end
		if opening and Run:IsStudio() and (string.find(tostring(result),"API access is not enabled",1,true) or string.find(tostring(result),"StudioAccessToApisNotAllowed") or string.find(tostring(result),"API Services rejected") or string.find(tostring(result),"Studio access to APIs is not allowed")) then
			warn("Studio API disabled: session-only first flight")
			player:SetAttribute("SessionOnly",true)
			local nextData=transform(memory[key])
			if nextData then memory[key]=nextData end
			return nextData
		end
		warn("First flight save retry",attempt,result)
		task.wait(attempt)
	end
	error("save service unavailable")
end
function Profiles.open(player)
	return update(player,function(data)
		-- Save v2 (M2): new keys, no migration from v1 (the game has not shipped, so there is no real player data)
		data=data or {version=2,coins=0,flights=0,bestFlight=0,perfectStreak=0,bestStreak=0,maxDest=0}
		data.version=2
		data.maxDest=data.maxDest or 0
		Index.initialize(data)
		if data.owner and data.owner~=session and (data.expires or 0)>os.time() then return nil end
		Workshop.initialize(data)
		data.version=4 -- 12-10 planet sets: v3 workshop.skins / look / padLook, v4 shinyBag / stagedShiny (Workshop.initialize adds them, idempotent)
		Index.noteParts(data)
		Index.noteSets(data) -- D stage: set rocket cards (12-12)
		Robots.initialize(data)
		StarLog.initialize(data) -- 12-08 star map (old saves: no log, planets up to maxDest marked legacy)
		data.owner=session
		data.expires=os.time()+180
		return data
	end,true)
end
function Profiles.change(player,fn,release)
	return update(player,function(data)
		if not data or data.owner~=session then return nil end
		if fn then fn(data) end
		data.owner=if release then nil else session
		data.expires=os.time()+180
		return data
	end)
end
return Profiles