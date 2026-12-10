local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Rules=require(RS.OrbitShared.logic.Rules)
local net=require(RS.OrbitShared.logic.Network).event(true)
local Profiles=require(script.Parent.Profiles)
local Workshop=require(RS.OrbitShared.logic.Workshop)
local E=require(RS.OrbitShared.logic.Economy)
local Robots=require(RS.OrbitShared.logic.Robots)
local Index=require(RS.OrbitShared.logic.Index)
local StarLog=require(RS.OrbitShared.logic.StarLog)
local Kun=require(RS.OrbitShared.logic.Kun)
local Monetization=require(script.Parent.Monetization)
local KunEvent=require(script.Parent.KunEvent)
local Arms=require(RS.OrbitShared.CatchArms)
local Build=require(RS.OrbitShared.BuildLib)
local rollRng=Random.new()
local MAX_SETTLE_TRIES=5
local studio=game:GetService("RunService"):IsStudio()
return function(home,index)
	local plan
	local pad=home.LaunchArea.LaunchPad.FlameHole
	local bay=home.AssemblyBay.Turntable
	local rollArea=home:WaitForChild("RollArea")
	local rollButton=rollArea.RollButton.Button
	local board=home.LaunchArea.FrameBoard
	local boardButton=board.UpgradeButton
	-- Shops (art S3): each shop model says what it is (ShopKind = eggs / gift / sell) and carries a ShopPrompt attachment
	-- on its base; that attachment is the station for the distance check (T6 recycle, T7 egg stand)
	local shops=home:WaitForChild("ShopSlots")
	local function shopStation(kind)
		for _,s in shops:GetChildren() do
			if s:GetAttribute("ShopKind")==kind then return s:FindFirstChild("ShopPrompt",true) end
		end
	end
	local sellStation,eggStation=shopStation("sell"),shopStation("eggs")
	local padFrame=Build.homeFrame(index)*CFrame.new(0,0,-26)
	local owner,state
	local leaving=false
	local public={}
	local function publish()
		if leaving then return end
		home:SetAttribute("Activity",Http:JSONEncode(public))
	end
	local now=function() return workspace:GetServerTimeNow() end
	local function send(kind,...)
		if not leaving and owner and owner.Parent then net:FireClient(owner,kind,...) end
	end
	local function near(player,part,radius)
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local at=if part:IsA("Attachment") then part.WorldPosition else part.Position
		return root and (root.Position-at).Magnitude<=(radius or 26)
	end
	-- Bracket numbers come from Economy; CatchArms is only the model (art M6: L1–L6). The upgrade board shows the
	-- Economy numbers through updateBoard's info (12-02).
	local function showArms(level)
		local model=math.min(level,#Arms.LEVELS)
		local old=home.LaunchArea:FindFirstChild("CatchArms")
		if not old or old:GetAttribute("Level")~=model then
			if old then old:Destroy() end
			Arms.build(padFrame,model,home.LaunchArea)
		end
		Arms.updateBoard(board,model,Workshop.catcherInfo(level))
	end

	-- Robux passes of the owner (T9 Monetization: owned passes, plus Economy.TEST_PASSES / testGrant in Studio)
	local function passes()
		return if owner then Monetization.passes(owner) else {}
	end
	-- Roll context inputs (T4). Robots (T7, the kun treasure of T11 included) and the index 100% nodes (T8) add luck;
	-- the star-whale luck potion (T11) lasts until data.luckPotionUntil.
	local function rollExtra(data)
		local test=passes()
		return {robotLuck=Robots.bonus(data,test).luck,indexLuck=Index.bonus(data).luck,kunLuck=0,luck2=test.luck2==true,extraPad=test.extraPad==true,
			potion=(data.luckPotionUntil or 0)>os.time()}
	end
	-- Part pad k of a slot: row 1 is PartPad_<i>, the back rows (art S1) are PartPad_<i>_<k>
	local function partPad(i,k)
		return rollArea:FindFirstChild(if k==1 then "PartPad_"..i else "PartPad_"..i.."_"..k)
	end

	-- 12-03: the upgrade boards are bought by clicking the price capsule (ClickDetector, 40 studs): accept up to 44 from the board
	local rollBoard=rollArea:FindFirstChild("RollBoard")
	local rollBoardPart=rollBoard and rollBoard:FindFirstChild("Board")
	local function clickers(data)
		if not rollBoard then return end
		local w=data.workshop
		local extra=passes().extraPad==true
		-- 12-05: the LUCK capsule also stays shut until elite opens (Workshop.tierLocks[3], Mars)
		for name,open in {LuckButton=E.LUCK[w.luckLv+1]~=nil and not Workshop.tierLocks(data.maxDest)[3],RollsButton=E.ROLLS[w.rollsLv+1]~=nil or not extra} do
			local cd=rollBoard:FindFirstChild(name) and rollBoard[name]:FindFirstChildOfClass("ClickDetector")
			if cd then cd.MaxActivationDistance=if open then 40 else 0 end
		end
	end
	local function snapshot(s,op,slot,reason)
		-- ctx also carries the luck potion end time (os.time) for the HUD timer (U18)
		local ctx=Workshop.context(s.data,rollExtra(s.data))
		ctx.potionUntil=s.data.luckPotionUntil
		-- 12-08 star map: flight log, per-planet records, red dot / new planet (docs/D1_星图方案.md)
		ctx.starLog=StarLog.view(s.data)
		clickers(s.data)
		-- 12-03: art F11 PotionAura reads LuckPotionUntil (server time; data.luckPotionUntil is os.time, same epoch)
		if owner and owner.Parent then owner:SetAttribute("LuckPotionUntil",s.data.luckPotionUntil or 0) end
		send("workshop",s.data.workshop,op,slot,reason,s.data.perfectStreak,s.data.bestStreak,s.data.maxDest,
			ctx,Robots.view(s.data,passes()),Index.view(s.data),passes())
	end
	-- Equipped robot IDs for the follow models every client builds (RobotFollow): "moon_3,jupiter_1"
	local function showRobots(player,data)
		local ids={}
		for _,r in Robots.active(data,passes()) do table.insert(ids,r.id) end
		player:SetAttribute("Robots",table.concat(ids,","))
	end

	local function transact(player,s,revision,op,slot,tier)
		if s.writing or s.granting or (s.phase~="bay" and s.phase~="pad" and s.phase~="done") then
			snapshot(s,"error",nil,"BUSY")
			return
		end
		if revision~=s.data.workshop.revision then snapshot(s,"error",nil,"UPDATED · TRY AGAIN") return end
		if typeof(op)~="string" or (slot~=nil and typeof(slot)~="string") or (tier~=nil and typeof(tier)~="number") then return end
		if op=="testEvent" then
			-- T10 / T11: start a server-wide star-whale cruise in 5 s (Studio only)
			if not studio then snapshot(s,"error",nil,"STUDIO ONLY") return end
			KunEvent.test()
			snapshot(s,"testEvent")
			return
		end
		local station
		local testing=op=="testKit" or op=="testLevel" or op=="testCoins" or op=="testLuck" or op=="testRolls" or op=="testSkipGuide"
		if testing then
			if not studio then snapshot(s,"error",nil,"STUDIO ONLY") return end
		elseif op=="roll" or op=="upgradeLuck" or op=="upgradeRolls" then station=rollButton
		elseif op=="buy" then
			-- Near that pad, or near the Roll button (same as Loop 1); pads the art has not built yet use the button
			local index=table.find(E.SLOTS,slot)
			if not index or typeof(tier)~="number" then return end
			local padModel=tier%1==0 and tier>=1 and tier<=4 and partPad(index,tier)
			station=if padModel and padModel:FindFirstChild("Cap") then padModel.Cap else rollButton
			if near(player,rollButton) then station=rollButton end
		elseif op=="upgrade" then station=boardButton
			if near(player,boardButton,44) then station=nil end
		elseif op=="stage" or op=="assemble" then station=bay
		elseif op=="sell" or op=="sellDuplicates" then station=sellStation
		elseif op=="hatch" then station=eggStation
		elseif Robots.OPS[op] or Index.OPS[op] or StarLog.OPS[op] or op=="dismissHint" then station=nil
		else return end
		if (op=="upgradeLuck" or op=="upgradeRolls") and rollBoardPart and near(player,rollBoardPart,44) then station=nil end
		if station and not near(player,station) then snapshot(s,"error",nil,"GET CLOSER") return end
		if (op=="roll" or op=="buy") and now()<(s.rollReady or 0) then snapshot(s,"error",nil,"REVEALING") return end
		-- One result per revision, including across UpdateAsync retries and ambiguous write acknowledgements.
		local seed=rollRng:NextInteger(1,2147483646)
		local token=Http:GenerateGUID(false)
		local reason
		s.writing=true
		local ok,data=pcall(Profiles.change,player,function(d)
			if d.workshop.lastCommand==token then reason=nil return end
			if d.workshop.revision~=revision then reason="UPDATED" return end
			if testing then reason=Workshop.applyTest(d,op,slot,tier)
			elseif Robots.OPS[op] then reason=Robots.apply(d,op,slot,tier,Random.new(seed),passes())
			elseif Index.OPS[op] then reason=Index.apply(d,op,slot)
			elseif StarLog.OPS[op] then reason=StarLog.apply(d,op)
			else reason=Workshop.apply(d,op,slot,tier,Random.new(seed),Workshop.context(d,rollExtra(d))) end
			if not reason then d.workshop.lastCommand=token Index.noteParts(d) StarLog.noteRocket(d) end
		end)
		s.writing=false
		if not ok or not data then
			if player.Parent then player:Kick("Lost the save connection. Rejoin to get your saved progress back.") end
			return
		end
		s.data=data
		if leaving or not player.Parent then return end
		if reason then snapshot(s,"error",slot,reason) return end
		local assembling=op=="assemble" or op=="testKit"
		if assembling then
			s.phase="assembly"
			s.ready=now()+8.4
		elseif op=="roll" then s.rollReady=now()+1.4 -- 12-05: just under the shortest RollReveal settleAt (1.5 s); the client opens buying at settleAt
		elseif op=="upgrade" or op=="testLevel" then showArms(data.workshop.level) end
		if Robots.OPS[op] then showRobots(player,data) end
		player.leaderstats.Coins.Value=data.coins
		player.leaderstats.Flights.Value=data.flights -- testSkipGuide can count the first flight
		public.coins,public.level=data.coins,data.workshop.level
		public.pad,public.staged,public.offers,public.sold=data.workshop.pad,data.workshop.staged,data.workshop.offers,data.workshop.sold
		public.event,public.eventAt=assembling and "assemble" or op,now()
		publish()
		snapshot(s,op,slot)
		if assembling then send("assemble",data.workshop.pad) end
		-- New pad row: the client plays the floor-slide and pad-rise show (art F3), the row joins the next roll
		if op=="upgradeRolls" or op=="testRolls" then send("padsUnlocked",Workshop.context(data,rollExtra(data)).pads) end
	end

	local function join(player)
		if owner then return end
		public={name=player.DisplayName,coins=0,level=1}
		publish()
		owner=player
		local function spawnAtHome(character)
			character:WaitForChild("HumanoidRootPart")
			local pos=home.SpawnMarker.Dot.Position+Vector3.yAxis*4
			character:PivotTo(CFrame.lookAt(pos,Vector3.new(pad.Position.X,pos.Y,pad.Position.Z)))
		end
		player.CharacterAdded:Connect(spawnAtHome)
		if player.Character then task.spawn(spawnAtHome,player.Character) end
		local ok,data=pcall(Profiles.open,player)
		if owner~=player then
			if ok and data then Profiles.change(player,nil,true) end
			return
		end
		if not ok or not data then player:Kick("Could not load your save. Please try again later.") return end
		local stats=Instance.new("Folder")
		stats.Name="leaderstats"
		for key,value in {Coins=data.coins,Flights=data.flights} do
			local n=Instance.new("IntValue")
			n.Name=key
			n.Value=value
			n.Parent=stats
		end
		stats.Parent=player
		showArms(data.workshop.level)
		showRobots(player,data)
		state={phase=data.workshop.pad and "pad" or "bay",data=data,lastInput=0}
		public.coins,public.level=data.coins,data.workshop.level
		public.pad,public.staged,public.offers,public.sold=data.workshop.pad,data.workshop.staged,data.workshop.offers,data.workshop.sold
		publish()
		player:SetAttribute("FlightHome",index)
		-- 12-03: farthest planet reached (E.PLANETS index, 0 = never flown) for the art's far-planet hiding; also set on landing
		player:SetAttribute("MaxDest",data.maxDest or 0)
		Monetization.join(player)
	end
	local function launch(s,stamp)
		plan=Rules.performance(s.data.workshop.pad)
		-- A5: the first Neptune flight (seenLevel2 not saved yet) holds 6 s on Neptune for the level 2 teaser; the client
		-- show plays it from plan.teaser (no event). seenLevel2 is saved with the settle, which also runs on a crash or a
		-- mid-flight leave, so it never replays
		if plan.destIndex==#E.PLANETS and not s.data.seenLevel2 then Rules.teaser(plan) end
		local bracket=E.BRACKET[s.data.workshop.level]
		plan.catchWindow,plan.catchBonus,plan.catchShare=bracket.win,bracket.bonus,bracket.share
		s.judge,s.factor=Rules.ignition(stamp-s.charge)
		s.id=Http:GenerateGUID(false)
		s.clock={wall=now()+.1,t=0,rate=1,slow=plan.duration-plan.catchWindow-.6}
		s.phase="flight"
		s.rows,s.shards,s.dust,s.chain,s.fever={}, {},0,0,false
		s.catch,s.catchFactor,s.lastStamp=nil,nil,0
		s.kun=Kun.haul()
		public.flight={id=s.id,plan=plan,clock=s.clock,fever=false}
		publish()
		send("launch",s.id,s.judge,plan,s.clock,s.data.perfectStreak)
	end
	-- Every gate in plan.laps (flyby and lap) goes through here, so the streak and fever run across planets.
	local function gate(s,i,judge,factor)
		local lap=plan.laps[i]
		local count=0
		for j=1,2 do if s.shards[i*2+j] then count+=1 end end
		local coins,order,shard=Rules.gateCoins(plan,lap,s.factor,factor,count,s.fever)
		s.rows[i]={kind=lap.kind,lap=lap.lap,grade=judge,coins=coins,floor=Rules.gateFloor(plan,lap),body=lap.body,chain=order,ignition=s.factor,gate=factor,shards=shard,fever=s.fever}
		local chain,fever=Rules.chain(s.chain,judge)
		s.chain=chain
		-- Fever only lives inside the orbits: after the last gate the return and landing run at normal speed
		-- and the client turns the rainbow orbit and trail off (same as the accepted P1 FlightShow).
		if i==#plan.laps then fever=false end
		if fever~=s.fever then
			local wall=now()
			s.clock={wall=wall,t=Rules.position(s.clock,wall),rate=fever and 1.2 or 1,slow=plan.duration-plan.catchWindow-.6}
			s.fever=fever
		end
		public.flight.clock,public.flight.fever,public.flight.body=s.clock,s.fever,lap.body
		publish()
		send("gate",judge,coins,s.chain,s.fever,s.clock,lap.body,i)
	end
	-- Coin multipliers (T3 hooks): robots (T7) and index bar (T8) add to coin, the Robux money pass (T9) doubles.
	local function multipliers(data)
		local robot,index=Robots.bonus(data,passes()).coin,Index.bonus(data).coin
		local money=if passes().money2 then E.PASS_MONEY else 1
		return {coin=1+robot+index,money=money,robot=robot,index=index}
	end
	-- Rocket models for the index (T8): only when the destination was reached (laps flown at the destination)
	local function rocketModels(eq,rows)
		local laps=0
		for _,r in rows do if r.kind=="lap" then laps+=1 end end
		return Index.rocketModels(plan,eq,laps)
	end
	local function settle(s,player)
		s.phase="saving"
		local result=s.catch or "crash"
		local streak=if result=="perfect" then s.data.perfectStreak+1 else 0
		-- Only gates actually flown count (a player who leaves mid-flight is settled as a crash: the floor of those gates)
		-- Crash (11-30): floor coins only; 12-04: every equipped robot flies in to repair, highest rarity first ({} = rebuild in the bay)
		local repair=if result=="crash" then Robots.repairer(s.data,passes()) else nil
		local mult=multipliers(s.data)
		local bill=Rules.settle(s.rows,s.dust,E.BRACKET[s.data.workshop.level],result,s.catchFactor,streak,mult)
		local total=bill.total
		local reached=0
		for i,r in s.rows do
			if r.kind=="lap" then reached=math.max(reached,plan.destIndex) else reached=math.max(reached,E.PLANET_INDEX[plan.laps[i].body]) end
		end
		local models=rocketModels(s.data.workshop.pad,s.rows)
		local record=total>s.data.bestFlight
		local firsts,teaser={},false
		local kunRobots=0
		local ok,data
		for attempt=1,MAX_SETTLE_TRIES do
			ok,data=pcall(Profiles.change,player,function(d)
				if d.lastFlight==s.id then return end
				d.lastFlight=s.id
				d.coins+=total
				-- Star-whale orbs of this flight (T11): coins, potion and scales, kept on a crash too
				kunRobots=Kun.grant(d,s.kun,os.time(),passes())
				d.flights+=1
				-- 12-08 star map: log this flight and judge the records (before maxDest / bestFlight move)
				local laps,perfects=0,0
				for _,r in s.rows do
					if r.kind=="lap" then laps+=1 end
					if r.grade=="PERFECT" then perfects+=1 end
				end
				StarLog.record(d,{dest=if laps>0 then plan.dest else nil,laps=laps,dv=StarLog.padDv(d),coins=total,perfects=perfects,
					gates=#plan.laps,crashed=result=="crash",reached=reached,maxBefore=d.maxDest,bestBefore=d.bestFlight,t=os.time()})
				Workshop.landed(d.workshop)
				firsts,teaser={},false
				-- First arrival: every planet up to the farthest one reached lights its index entry
				for k=d.maxDest+1,reached do
					table.insert(firsts,E.PLANETS[k].key)
					d.index.planets[E.PLANETS[k].key]=true
				end
				d.maxDest=math.max(d.maxDest,reached)
				for _,key in models do d.index.rockets[key]=true end
				if plan.teaser and not d.seenLevel2 then d.seenLevel2=true teaser=true end
				if s.judge=="super" then d.workshop.superSeen=true end
				d.perfectStreak=streak
				d.bestStreak=math.max(d.bestStreak,streak)
				d.bestFlight=math.max(d.bestFlight,total)
			end)
			if ok then break end
			if attempt<MAX_SETTLE_TRIES then task.wait(2) end
		end
		local saved=ok and data~=nil
		if saved then
			s.data=data
			if player.Parent then
				player.leaderstats.Coins.Value=data.coins
				player.leaderstats.Flights.Value=data.flights
				player:SetAttribute("MaxDest",data.maxDest or 0)
				public.coins=data.coins
				if kunRobots>0 then showRobots(player,data) end
				snapshot(s,"landed")
			end
		else
			firsts,teaser={},false
		end
		public.flight=nil
		public.event,public.eventAt=result,now()
		publish()
		-- Always answer so the client can finish the landing (saved=false is reported, then the player is sent
		-- back to rejoin, same handling as other lost-session paths).
		if player.Parent then
			send("receipt",{rows=s.rows,dust=s.dust,bonus=bill.bonus,flyby=bill.flyby,laps=bill.laps,subtotal=bill.subtotal,
				coinMult=bill.coinMult,money=bill.money,robot=mult.robot,index=mult.index,total=total,result=result,floor=bill.floor,repair=repair,
				firsts=firsts,record=saved and record,saved=saved,dest=plan.dest,
				kun=s.kun.orbs>0 and {orbs=s.kun.orbs,coins=s.kun.coins,potions=s.kun.potions,scales=s.kun.scales,robots=saved and kunRobots or 0,
					scalesNow=saved and data.kunScales or nil} or nil})
			if not saved then
				task.delay(4,function()
					if player.Parent then player:Kick("Lost the save connection. This flight was not saved, please rejoin.") end
				end)
			end
		end
		s.phase="done"
	end
	local function input(player,kind,stamp,id,i,j,tier)
		local s=state
		if player~=owner or not s then return end
		local wall=now()
		if typeof(stamp)~="number" then return end
		-- Workshop commands and sync are not timing-judged, so a slow connection must not drop them.
		-- Every work request gets an answer (snapshot or error), so the client never stays busy.
		if kind=="sync" then
			if wall-(s.lastSync or 0)>.25 then s.lastSync=wall snapshot(s,"init") end
			return
		end
		if kind=="work" then
			if wall-(s.lastWork or 0)<.06 then snapshot(s,"error",nil,"TOO FAST") return end
			s.lastWork=wall
			transact(player,s,id,i,j,tier)
			return
		end
		-- Timing inputs (charge / release / boost / shard / catch) are judged on their stamp, so it must be recent
		if not (stamp>=wall-.45 and stamp<=wall+.08) then return end
		if s.writing then
			if kind=="charge" then send("retry","charge") end
			return
		end
		if kind=="release" and s.phase=="charge" and stamp>=s.charge then launch(s,stamp) return end
		if wall-s.lastInput<.035 then return end
		s.lastInput=wall
		if kind=="charge" and (s.phase=="pad" or s.phase=="done") and near(player,pad) then
			s.phase="charge"
			s.charge=stamp
			send("charge")
		elseif kind=="charge" or kind=="assemble" then
			send("retry",kind)
		elseif s.phase=="flight" and id==s.id and stamp>=s.lastStamp then
			local t=Rules.position(s.clock,stamp)
			s.lastStamp=stamp
			if kind=="catch" and not s.catch and t>=plan.landStart and t<=plan.duration then
				local left=plan.duration-t
				s.catch,s.catchFactor=Rules.catch(left,plan.catchWindow)
				if left>plan.catchWindow+.4 then s.clock={wall=stamp,t=t,rate=1} end
				public.flight.catch,public.flight.lead,public.flight.clock=s.catch,left,s.clock
				publish()
				send("caught",s.catch,left,s.clock)
			elseif typeof(i)=="number" and plan.laps[i] and not s.rows[i] then
				local lap=plan.laps[i]
				if kind=="boost" then
					local grade,k=Rules.gate(t-lap.gate,plan.window,s.fever)
					if grade~="MISS" then
						-- Gates settle in order: flyby gates can be closer together than tick()'s MISS timeout, so an
						-- earlier gate the player skipped is a MISS before this one is judged (streak and fever stay in order)
						local flushed=false
						for k0=1,i-1 do if not s.rows[k0] then gate(s,k0,"MISS",1) flushed=true end end
						if flushed then grade,k=Rules.gate(t-lap.gate,plan.window,s.fever) end
						if grade~="MISS" then gate(s,i,grade,k) end
					elseif Rules.tooEarly(t-lap.gate) then
						-- 12-02 anti-mash: pressed just before the window, this gate (and any earlier one left open) is a MISS
						for k0=1,i-1 do if not s.rows[k0] then gate(s,k0,"MISS",1) end end
						gate(s,i,"MISS",1)
					end
				elseif kind=="shard" and lap.kind=="lap" and (j==1 or j==2) and math.abs(t-lap.shards[j])<=.9 and not s.shards[i*2+j] then
					s.shards[i*2+j]=true
					s.dust+=Rules.shardCoins(plan,lap)
					send("shard",i,j)
				end
			end
		end
	end
	local function tick()
		local s=state
		if not s then return end
		local wall=now()
		if s.phase=="assembly" and wall>=s.ready then s.phase="pad"
		elseif s.phase=="charge" and wall>=s.charge+3.85 then launch(s,s.charge+3.4)
		elseif s.phase=="flight" then
			local t=Rules.position(s.clock,wall)
			for i,lap in plan.laps do
				if not s.rows[i] and t>lap.gate+.54+.45*s.clock.rate then gate(s,i,"MISS",1) end
			end
			if t>=plan.duration+.45 then settle(s,owner) end
		end
	end
	local function leave(player)
		if player~=owner or leaving then return end
		leaving=true
		local s=state
		-- Leaving mid-flight keeps what was earned: gates and shards so far, no catch (counts as a crash)
		if s and s.phase=="flight" then settle(s,player) end
		while s and (s.phase=="saving" or s.writing) do task.wait(.1) end
		if s then pcall(Profiles.change,player,nil,true) end
		owner,state=nil,nil
		leaving=false
	end

	-- Robux grant (T9, ProcessReceipt or the Studio testGrant): one save write with receipt idempotency. true only when
	-- the change is in the save (including a receipt that was already granted).
	local function grant(player,receipt,change)
		local s=state
		if player~=owner or not s or leaving then return false end
		local t0=os.clock()
		while (s.writing or s.granting) and os.clock()-t0<10 do task.wait(.1) end
		if s.writing or s.granting or player~=owner then return false end
		s.granting=true
		local ok,data=pcall(Profiles.change,player,function(d)
			d.purchases=d.purchases or {}
			if d.purchases[receipt] then return end
			d.purchases[receipt]=os.time()
			change(d)
			d.workshop.revision+=1
		end)
		s.granting=false
		if not ok or not data then return false end
		if s.phase~="saving" then s.data=data end
		if player.Parent and not leaving then
			player.leaderstats.Coins.Value=data.coins
			public.coins=data.coins
			publish()
			showRobots(player,data)
			snapshot(s,"grant")
		end
		return true
	end
	-- Star-whale orb (T11, KunEvent has checked the event side): the player is flying and the orb's planet is on the route
	local function kunClaim(player,body,rng)
		local s=state
		if player~=owner or not s or s.phase~="flight" then return nil end
		local onRoute=false
		for _,lap in plan.laps do if lap.body==body then onRoute=true end end
		if not onRoute then return nil end
		local reward=Kun.roll(plan.destIndex,Robots.bonus(s.data,passes()).coin,rng)
		Kun.add(s.kun,reward)
		send("kunReward",reward,s.kun)
		return reward
	end

	return {
		join=join, input=input, leave=leave, tick=tick, grant=grant, kunClaim=kunClaim,
		flying=function(player) return player==owner and state~=nil and state.phase=="flight" end,
		data=function(player) return if player==owner and state then state.data else nil end,
		-- Passes changed (T9) or a request was refused: new snapshot, robots re-shown (the pass changes the slots)
		refresh=function(player,reason)
			if player~=owner or not state or leaving then return end
			snapshot(state,if reason then "error" else "passes",nil,reason)
			showRobots(player,state.data)
		end,
		renew=function(player)
			if owner==player and state and not leaving then
				local ok,data=pcall(Profiles.change,player)
				if (not ok or not data) and player.Parent then player:Kick("Lost the save connection. Please rejoin.") end
			end
		end,
	}
end

