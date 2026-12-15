local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")

local player=Players.LocalPlayer
local sh=game.ReplicatedStorage:WaitForChild("OrbitShared")
local Rules=require(sh.logic.Rules)
local E=require(sh.logic.Economy)
local net=require(sh.logic.Network).event(false)
local AB,AS=require(sh.AssemblyBay),require(sh.AssemblyShow)
local LS,FS=require(sh.LaunchShow),require(sh.FlightShow)
local SD,O,G=require(sh.Stardust),require(sh.Orbits),require(sh.OrbitGate)
local Route=require(script.Parent:WaitForChild("RouteShow"))
local index=player:GetAttribute("FlightHome")
while index==nil do player:GetAttributeChangedSignal("FlightHome"):Wait() index=player:GetAttribute("FlightHome") end
local B=require(sh.BuildLib)
local color=B.homeColor(index)
local frame=B.homeFrame(index)
local Style=require(sh.UIStyle)
local T=require(sh.logic:WaitForChild("Text"))
local Robots=require(sh.logic.Robots) -- 12-04: crash receipt rows (coin bonus of each repairing robot)
local Sound=require(sh.SoundBank)
local crash=require(sh.CrashShow)
local gui=Instance.new("ScreenGui")
gui.Name="FirstFlightHUD"
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")
local function widget(class,name,pos,size)
	local v=Instance.new(class)
	v.Name=name
	v.AnchorPoint=Vector2.new(.5,.5)
	v.Position=pos
	v.Size=size
	v.BackgroundColor3=Color3.fromRGB(27,36,58)
	v.BackgroundTransparency=.12
	v.TextColor3=Color3.fromRGB(255,249,229)
	v.Font=Enum.Font.GothamBold
	v.TextScaled=true
	v.TextWrapped=true
	v.Parent=gui
	Style.apply(v)
	local limit=Instance.new("UITextSizeConstraint",v)
	limit.MaxTextSize=22
	return v
end
-- Status line (12-07 user: moved to the top centre as a night-glass capsule, Notice; important notices are Notice:big banners)
local info=Instance.new("TextLabel")
info.Name="Status" info.Parent=gui
info.Text="LOADING..."
local notice=require(script.Parent:WaitForChild("Notice")).get(gui)
notice:attach(info)
-- U13 coin counter (top right) with the green + that opens the shop
local balance=Instance.new("Frame")
balance.Name="Coins" balance.AnchorPoint=Vector2.new(1,0) balance.Position=UDim2.new(1,-14,0,12) balance.Size=UDim2.fromOffset(250,54) balance.Parent=gui
local counter=Style.R.counter(balance)
-- 12-13 (producer, HUD layout v0.3 A, art U-H1): short screens (height < 520, phones in landscape) get a 190 × 44 coin bar
local function placeCoins() balance.Size=if gui.AbsoluteSize.Y<520 then UDim2.fromOffset(190,44) else UDim2.fromOffset(250,54) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeCoins)
placeCoins()
local button=widget("TextButton","Action",UDim2.fromScale(.5,.86),UDim2.fromScale(.46,.09))
local act=Style.button(button,"ember") -- gradient pill with glow, sweep, ripple and pulse ring
button.Visible=false
local cancel=widget("TextButton","ReturnToHome",UDim2.fromScale(.5,.95),UDim2.fromScale(.26,.055))
cancel.Text="BACK"
cancel.Visible=false
-- 12-13 (HUD layout v0.3 A): BACK at least 200 × 40 on short screens (it was 183 × 15 on the A06). Under HOLD TO LAUNCH
-- there is no room, so it goes to the top left (the tiles and the STAR MAP card are hidden while launching).
local function placeCancel()
	if gui.AbsoluteSize.Y<520 then
		cancel.AnchorPoint,cancel.Position,cancel.Size=Vector2.zero,UDim2.fromOffset(6,14),UDim2.fromOffset(200,40)
	else
		cancel.AnchorPoint,cancel.Position,cancel.Size=Vector2.new(.5,.5),UDim2.fromScale(.5,.95),UDim2.fromScale(.26,.055)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeCancel)
placeCancel()
local gauge=require(script.Parent.IgnitionGauge).new(gui)
-- U16 receipt: a Roblox-style panel, headline in the title, the rows below (revealed one by one)
local receipt=Instance.new("Frame")
receipt.Name="Receipt" receipt.AnchorPoint=Vector2.new(.5,.5) receipt.Position=UDim2.fromScale(.5,.47) receipt.Size=UDim2.fromScale(.6,.5)
receipt.Visible=false receipt.Parent=gui
local receiptPanel=Style.R.panel(receipt,"",{close=false})
receiptPanel.title.TextXAlignment=Enum.TextXAlignment.Center
receiptPanel.title.Size=UDim2.new(1,-44,0,40)
local world=workspace:WaitForChild("OrbitWorld")
local home=world:WaitForChild("Homes"):WaitForChild("Home_"..index)
local area=home:WaitForChild("LaunchArea")
local bay=home:WaitForChild("AssemblyBay")
local pad=area:WaitForChild("LaunchPad"):WaitForChild("FlameHole")
task.spawn(require(script.Parent.HarborView).start,world.Homes,index,gui)
local camera=workspace.CurrentCamera
local flightCamera=require(script.Parent.FlightCamera).new(camera,frame,pad)
local pop=widget("TextLabel","FlightCallout",UDim2.fromScale(.5,.34),UDim2.fromScale(.55,.09))
pop.Visible=false
-- Callout: big outlined text that pops in (no panel)
pop.BackgroundTransparency=1 pop.FontFace=Style.heavy
for _,c in pop:GetChildren() do if c:IsA("UIStroke") then c:Destroy() end end
local popStroke=Instance.new("UIStroke",pop) popStroke.Color=Color3.fromRGB(13,16,41) popStroke.Thickness=3
local popScale=Instance.new("UIScale",pop)
pop:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=46
local serial=0
local function callout(title,color)
	serial+=1 local token=serial
	pop.Text=title pop.TextColor3=color or Style.ink pop.Visible=true
	popScale.Scale=Style.reduced() and 1 or 1.45
	game:GetService("TweenService"):Create(popScale,TweenInfo.new(.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
	task.delay(1,function() if token==serial then pop.Visible=false end end)
end
local JUDGE_COLOR={PERFECT=Style.TONES.gold[1],GREAT=Style.TONES.boost[1],OK=Style.ink}
local border=Instance.new("Frame",gui)
border.Size=UDim2.new(1,-6,1,-6) border.Position=UDim2.fromOffset(3,3) border.BackgroundTransparency=1
local rim=Instance.new("UIStroke",border)
rim.Thickness=4 rim.Color=Color3.fromRGB(255,142,226) border.Visible=false
-- Orbit Fever screen + world show (replaces the old pink border)
local fever=require(script.Parent.FeverFX).new(player.PlayerGui)
local beats={}
local gradeUntil=0
local presentedStamp
local chargeAudio
local receiptId=0
local claimReceipt -- set once down() exists: the receipt's own CLAIM / OK button claims like the action button
local function prompt(part,title)
	local p=Instance.new("ProximityPrompt")
	p.ActionText=title
	p.ObjectText="" -- 12-07 W1: the action says it all (BUILD ROCKET / GET READY)
	p.MaxActivationDistance=22
	p.RequiresLineOfSight=false
	p.Parent=part
	return p
end
local assemblePrompt=prompt(bay:WaitForChild("Turntable"),"BUILD ROCKET")
local padPrompt=prompt(pad,"GET READY")
padPrompt.Enabled=false
local coins=player:WaitForChild("leaderstats"):WaitForChild("Coins")
local balanceScale=Instance.new("UIScale",balance)
-- 12-03: art F8 / F9 / F11 find the HUD coin counter by this attribute; CoinHold = true keeps the old number while the sell show runs
balance:SetAttribute("HudCoinCounter",true)
local function refresh()
	if balance:GetAttribute("CoinHold") then return end
	counter:set(coins.Value)
	balanceScale.Scale=1.18
	game:GetService("TweenService"):Create(balanceScale,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
end
refresh()
coins.Changed:Connect(refresh)
balance:GetAttributeChangedSignal("CoinHold"):Connect(refresh)
local phase="bay"
local function action(label,tone,opts)
	act:set(label or "",tone or "ember",opts)
	button.Visible=label~=nil
end
-- kind = "event": back to the last standing line after 4 s (Notice)
local function tell(text,kind,hold) notice:tell(text,kind,hold) end
tell("Go to BUILD ROCKET and press E to build")
local work=require(script.Parent:WaitForChild("WorkshopView")).new({
	gui=gui,home=home,bay=bay,area=area,pad=pad,color=color,frame=frame,coins=coins,balance=balance,
	flights=player.leaderstats.Flights,assemblePrompt=assemblePrompt,padPrompt=padPrompt,
	prompt=prompt,tell=tell,idle=function() return phase=="bay" or phase=="pad" or phase=="confirm" end,
	send=function(revision,op,slot,tier) net:FireServer("work",workspace:GetServerTimeNow(),revision,op,slot,tier) end,
	-- T9: Robux requests (the server prompts the purchase, or simulates it in Studio while the IDs are placeholders)
	robux=function(action,arg) net:FireServer("robux",workspace:GetServerTimeNow(),action,arg) end,
})
assemblePrompt.Triggered:Connect(function()
	if not work.data then return end
	if work.data.guide=="assembly" then
		-- 12-08 (user): E builds the first rocket straight away (no BUILD ROCKET button at the bottom any more);
		-- phase "confirm" stays until the server answers, so a retry still sends the player back to the bay
		phase="confirm" tell("BASIC ROCKET · Δv 285 · 1 LAP AROUND THE MOON")
		work:command("assemble")
	else work:open("bay") end
end)
padPrompt.Triggered:Connect(function()
	if phase=="pad" then
		phase="ready"
		work:controls()
		cancel.Visible=true
		action("HOLD TO LAUNCH")
		gauge:update(0,0,act,false)
		local different=false
		for slot,tier in work.data.staged do
			if work.data.pad[slot]~=tier then different=true end
		end
		local tip="Let go in GREEN for +25% · keep holding for a SUPER LAUNCH"
		if player.leaderstats.Flights.Value>0 and not work.data.superSeen then
			tip="NEW · SUPER LAUNCH! Hold past green, let go at the 3rd rainbow mark for +60%"
		end
		tell(different and "New parts in BUILD ROCKET · build first, or launch now" or tip)
	end
end)
cancel.Activated:Connect(function()
	if phase~="ready" then return end
	phase="pad"
	cancel.Visible=false
	gauge:hide(act)
	action(nil)
	work:controls()
	tell(work:hint())
end)
local launch,flight,clock,plan,id,chargeStart,holding
local slingPress -- 12-13 A slingshot (E.SLING_ON): {input, stamp} while BOOST is held on a flyby gate
local lapIndex,landing,streak,received,visualDone,lateCatch,catchSent
local shards={}
local now=function() return workspace:GetServerTimeNow() end
local function fire(kind,i,j) net:FireServer(kind,now(),id,i,j) end
-- T11 star-whale cruise: banner, whale stand-in and orbs on the planet being circled
local kun=require(script.Parent:WaitForChild("KunHud")).new(gui,{callout=callout,flight=function()
	if phase~="flight" or not plan or not lapIndex then return nil end
	local lap=plan.laps[lapIndex]
	return {body=lap.body,kind=lap.kind,rocket=flight and flight.rocket}
end})
local function restore()
	flightCamera:reset()
	camera.CameraType=Enum.CameraType.Custom
	local char=player.Character
	if char then camera.CameraSubject=char:FindFirstChildOfClass("Humanoid") end
end
local RECEIPT_TIMEOUT=20
local CATCH_CONFIRM=.6 -- 12-08: longest wait at touchdown for a catch press the server has not answered yet
-- Repair crew before the receipt arrives (Robots.repairer on the client's robot view)
local function localRepair()
	local bots=work and work.bots
	if not bots then return {} end
	local byUid={}
	for _,r in bots.robots do byUid[r.uid]=r end
	local list={}
	for i,uid in bots.equipped do
		local r=byUid[uid]
		local info=r and Robots.info(r.id)
		if info then table.insert(list,{id=r.id,rarity=info.rarity,coin=info.coin,i=i}) end
	end
	table.sort(list,function(a,b)
		if a.rarity~=b.rarity then return a.rarity>b.rarity end
		if a.coin~=b.coin then return a.coin>b.coin end
		return a.i<b.i
	end)
	local ids={}
	for _,x in list do table.insert(ids,x.id) end
	return ids
end
local function finish()
	if not visualDone then return end
	if not received then
		-- No answer from the server in time: finish the landing anyway so the player is not stuck
		tell("SETTLING... your coins follow your saved progress")
		action(nil)
		phase="pad"
		padPrompt.Enabled=true
		work:controls()
		return
	end
	local r0=received
	local result,total,saved=r0.result,r0.total,r0.saved~=false
	-- U16 (A-F1-4): title (planet ✓ / first time / best flight), one row per kind of coins, BOOSTS chips, the gold TOTAL box.
	-- Crash (11-30): wrench + CRASHED and only the SAFETY COINS box (floor coins × the permanent multipliers).
	local labels={perfect="PERFECT CATCH",great="GREAT CATCH",early="EARLY CATCH",crash="WRECK"}
	local first=r0.firsts and r0.firsts[#r0.firsts]
	local haul=r0.kun
	local model={rows={},boosts={},total=total+(haul and haul.coins or 0),totalLabel="TOTAL",crash=r0.floor==true}
	model.title=not saved and "SAVE FAILED" or first and ("FIRST TIME AT %s!"):format(Route.name(first)) or r0.record and "NEW BEST FLIGHT!" or ("%s ✓"):format(Route.name(r0.dest))
	if r0.floor then
		model.title="CRASHED"
		model.totalLabel="SAFETY COINS"
		model.note="Ignition, gates, stardust, fever and the catch bonus don't count"
		-- 12-04: one row per repairing robot with its coin bonus (the total is unchanged: ROBOTS +x% is their sum)
		local repair=r0.repair
		if typeof(repair)=="string" then repair={repair} end
		for _,id in repair or {} do
			table.insert(model.rows,{T.robot(id),T.REPAIR_ROW:format(math.round(100*Robots.info(id).coin))})
		end
		if repair and #repair>0 then model.note=T.REPAIR_NOTE end
	else
		local flyby,entry,laps,nf,ne,nl=0,0,0,0,0,0
		for _,r in r0.rows do
			if r.kind=="flyby" then flyby+=r.coins nf+=1 elseif r.kind=="entry" then entry+=r.coins ne+=1 else laps+=r.coins nl+=1 end
		end
		if nf>0 then table.insert(model.rows,{("FLYBY x%d"):format(nf),"+"..T.n(flyby)}) end
		if ne>0 then table.insert(model.rows,{("%s ORBIT ENTRY"):format(Route.name(r0.dest)),"+"..T.n(entry)}) end
		if nl>0 then table.insert(model.rows,{("%d %s AROUND %s"):format(nl,nl==1 and "LAP" or "LAPS",Route.name(r0.dest)),"+"..T.n(laps)}) end
		if r0.dust>0 then table.insert(model.rows,{"STARDUST","+"..T.n(r0.dust)}) end
		table.insert(model.rows,{labels[result]..(if (r0.catchBoost or 0)>0 then (" +%d%%"):format(math.round(100*r0.catchBoost)) else ""),"+"..T.n(r0.bonus)})
	end
	if haul then
		local extra={}
		if haul.potions>0 then table.insert(extra,("POTION x%d"):format(haul.potions)) end
		if haul.scales>0 then table.insert(extra,("SCALE +%d"):format(haul.scales)) end
		if haul.robots>0 then table.insert(extra,"BABY KUN!") end
		table.insert(model.rows,{("STAR ORBS x%d%s"):format(haul.orbs,#extra>0 and ("  "..table.concat(extra,"  ")) or ""),"+"..T.n(haul.coins)})
	end
	if r0.robot>0 then table.insert(model.boosts,("ROBOTS +%d%%"):format(math.round(100*r0.robot))) end
	if r0.index>0 then table.insert(model.boosts,("INDEX +%d%%"):format(math.round(100*r0.index))) end
	-- C stage: rocket bonus (2-piece set, shiny pieces); the Neptune set's catch boost is in the catch row
	if (r0.set or 0)>0 then table.insert(model.boosts,("%s SET +%d%%"):format(T.planet(r0.setKey),math.round(100*r0.set))) end
	if (r0.shiny or 0)>0 then table.insert(model.boosts,("SHINY +%d%%"):format(math.round(100*r0.shiny))) end
	if r0.money~=1 then table.insert(model.boosts,("MONEY x%g"):format(r0.money)) end
	if not r0.floor then
		if result=="perfect" and streak>=1 then model.note=("PERFECT STREAK %d · CATCH x%g"):format(streak+1,1+.25*math.min(streak,4))
		elseif streak>0 then model.note=("STREAK ENDED · LAST %d"):format(streak) end
	end
	if not saved then model.note="Lost the save connection · this flight was not saved" end
	receiptId+=1 local ticket=receiptId
	receiptPanel.title.Text=if r0.floor and saved then "" else model.title
	receiptPanel.title.TextColor3=if not saved then Color3.fromHex("FF5A6E") else Style.R.GREEN
	model.button=if r0.floor then {"OK","blue"} else {"CLAIM","gold"}
	model.onButton=function() if claimReceipt then claimReceipt() end end
	local reveal=work.pages.receipt(receipt,model)
	task.spawn(function()
		for i,row in reveal do
			if not Style.reduced() then task.wait(.12) end
			if ticket~=receiptId then return end
			row.Visible=true
			Sound.play("row",nil,1+.05*i)
		end
	end)
	receipt.Visible=true
	tell(not saved and "Lost the save connection · this flight was not saved, please rejoin" or ("COINS ADDED · %s"):format(work:hint()))
	-- The receipt has its own CLAIM / OK button (A-F1-4); Space / tap still claim through down()
	action(nil)
	phase="receipt"
end
-- The gate of a gate entry in plan.laps (a planet without geometry yet has none; its laps use the stand-in's gate)
local function showGate(body,kind)
	local key=Route.body(body,kind)
	local planet=key and world.Planets:FindFirstChild(Route.model(key))
	return planet and planet:FindFirstChild("OrbitGate")
end
local function lapGate(i) local lap=plan.laps[i] return showGate(lap.body,lap.kind) end
-- C stage: stardust the server confirmed per lap this flight (cleared at launch; collected shards are destroyed .9 s after
-- their time, so they can't be counted from the shards table)
local shardGot={}
-- C stage: stardust positions of a lap. Two shards (the default) use Orbits.shardPoints unchanged; the 4-piece Jupiter set
-- puts 3 on the lap (plan lap.shards times), placed the same way around the orbit (in / out of the ring, alternating)
local function shardPoints(body,lap)
	if not lap.shards or #lap.shards<=2 then return O.shardPoints(body) end
	local out={}
	local span=lap.gate-lap.start
	for j,t in lap.shards do
		local p=O.pt(body,body.a0+math.pi*2*((t-lap.start)/span))
		local sgn=if j%2==1 then 1 else -1
		out[j]=p+(p-body.c).Unit*(sgn*body.orbit*.13)+Vector3.new(0,-sgn*body.orbit*.07,0)
	end
	return out
end
local function clearShards()
	for _,s in shards do s:Destroy() end
	table.clear(shards)
end
local function startLap(i)
	clearShards()
	lapIndex=i
	local lap=plan.laps[i]
	action("BOOST","boost")
	if lap.kind=="flyby" and E.SLING_ON then
		-- 12-13 A slingshot: hold BOOST, let go on the gate; the first one ever has a wider window (plan.slingFirst)
		tell(("%sSLINGSHOT %s · GATE %d/%d · HOLD, let go when the rings line up"):format(plan.slingFirst and "NEW!  " or "",Route.name(lap.body),i,plan.flybys))
	elseif lap.kind=="flyby" then
		tell(("FLY PAST %s · GATE %d/%d · BOOST when the rings line up"):format(Route.name(lap.body),i,plan.flybys))
	elseif lap.kind=="entry" then
		-- 12-02: the gate the rocket flies through into the destination's orbit is judged too
		tell(("ENTERING %s ORBIT · BOOST when the rings line up"):format(Route.name(lap.body)))
	else
		local body=Route.geometry(lap.body,lap.kind)
		for j,pos in shardPoints(body,lap) do shards[j]=SD.build(CFrame.new(pos),O.shardSize(body),workspace) end
		tell(("%s · LAP %d/%d · BOOST when the rings line up, tap the stardust"):format(Route.name(lap.body),lap.lap,plan.lapCount))
	end
	local gate=lapGate(i)
	if gate then G.setState(gate,flight.fever and "fever" or "normal") end
end
local function down(input,pos)
	if phase=="confirm" then
		work:command("assemble")
	elseif phase=="ready" then
		cancel.Visible=false
		if (player.Character:GetPivot().Position-pad.Position).Magnitude>25 then
			phase="pad" gauge:hide(act) action(nil) work:controls() tell("Go back to the LAUNCH PAD") return
		end
		phase="charge"
		holding=input
		chargeStart=now()
		launch=LS.prepare(area)
		chargeAudio=Sound.play("charge",pad,1,true)
		fire("charge")
		gauge:update(0,0,act,true)
		padPrompt.Enabled=false
	elseif phase=="flight" and flight then
		if pos and kun:click(pos,input.UserInputType==Enum.UserInputType.Touch,function(event,orb) net:FireServer("kunClaim",now(),event,orb) end) then return end
		local t=Rules.position(clock,now())
		if t>=plan.landStart then
			if not landing and t<=plan.duration then fire("catch") catchSent=true end
		elseif lapIndex then
			if pos then
				for j,shard in shards do
					local point,visible=camera:WorldToViewportPoint(shardPoints(Route.geometry(plan.laps[lapIndex].body,"lap"),plan.laps[lapIndex])[j])
					local radius=input.UserInputType==Enum.UserInputType.Touch and 84 or 66
					if not shard:GetAttribute("Collected") and visible and (pos-Vector2.new(point.X,point.Y)).Magnitude<=radius and math.abs(t-plan.laps[lapIndex].shards[j])<=.9 then
						fire("shard",lapIndex,j) return
					end
				end
			end
			-- Judge the frame that was actually visible when the player pressed BOOST.
			local stamp=math.max(now()-.10,presentedStamp or now())
			local target=lapIndex
			if target>1 and not beats["hit"..(target-1)] and math.abs(Rules.position(clock,stamp)-plan.laps[target-1].gate)<.53 then target-=1 end
			-- 12-13 A slingshot: a flyby gate is judged when BOOST is let go (slingRelease), not on the press
			if E.SLING_ON and plan.laps[target].kind=="flyby" then
				if not slingPress then slingPress={input=input,stamp=stamp,target=target} end
				return
			end
			net:FireServer("boost",stamp,id,target)
		end
	elseif phase=="receipt" then
		receiptId+=1 Sound.chord("claim")
		if not Style.reduced() then
			local token=widget("TextLabel","CoinAward",UDim2.fromScale(.5,.48),UDim2.fromOffset(85,32))
			token.Text="+"..(received.total+(received.kun and received.kun.coins or 0))
			game:GetService("TweenService"):Create(token,TweenInfo.new(.45),{Position=balance.Position,BackgroundTransparency=1}):Play()
			game:GetService("Debris"):AddItem(token,.46)
		end
		receipt.Visible=false
		phase="pad"
		action(nil)
		padPrompt.Enabled=true
		tell(work:hint())
		work:controls()
		-- U19: a planet reached for the first time (the farthest one of this flight)
		local firsts=received and received.firsts
		if firsts and #firsts>0 and received.saved~=false then
			work:unlock(firsts[#firsts])
			-- 12-03: first time Mars is reached → the whole galaxy appears (art FarSky); notice after the U19 banner
			if table.find(firsts,"mars") then task.delay(2.8,function() work:galaxy() end) end
		end
	end
end
claimReceipt=function() if phase=="receipt" then down() end end
local function pointer(i) return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch end
button.InputBegan:Connect(function(i) if pointer(i) then down(i) end end)
Input.InputBegan:Connect(function(i,processed)
	if processed then return end
	if i.KeyCode==Enum.KeyCode.Space then down(i)
	elseif phase=="flight" and pointer(i) then down(i,Vector2.new(i.Position.X,i.Position.Y)) end
end)
local function release()
	if phase=="charge" and holding then holding=nil fire("release") end
end
-- 12-13 A slingshot: let go of BOOST → judge the flyby gate with how long it was held (server: Rules.sling)
local function slingRelease()
	local p=slingPress
	slingPress=nil
	-- the gate it was pressed for (held past its window, the server has already made it a MISS and ignores this)
	if not p or phase~="flight" or not plan or beats["hit"..p.target] then return end
	local stamp=math.max(now()-.10,presentedStamp or now())
	net:FireServer("boost",stamp,id,p.target,math.max(0,stamp-p.stamp))
end
local function mouse(i) return i and i.UserInputType==Enum.UserInputType.MouseButton1 end
Input.InputEnded:Connect(function(i)
	if i==holding or (holding and mouse(i)) then release() end
	if slingPress and (i==slingPress.input or (mouse(i) and mouse(slingPress.input))) then slingRelease() end
end)
net.OnClientEvent:Connect(function(kind,a,b,c,d,e,f,g,h,i,j,k)
	if kind=="workshop" then
		if b=="init" then phase=a.pad and "pad" or "bay" end
		work:update(a,b,c,d,e,f,g,h,i,j,k)
	elseif string.sub(kind,1,3)=="kun" then
		kun:event(kind,a,b,c,d)
	elseif kind=="superShiny" then
		-- planet sets stage B: someone rolled a super shiny (server-wide, same gold banner as ALL PLANETS DISCOVERED)
		-- D stage: b = "fuse" when it came out of the fusion furnace
		local fused=b=="fuse"
		notice:big("galaxy",((if fused then "%s FUSED A SUPER SHINY!" else "%s ROLLED A SUPER SHINY!")):format(string.upper(tostring(a))),
			if fused then "Fuse 5 of the same part at the furnace" else "Roll the part pads for your own shiny parts",{icon="planet",hold=4.5})
	elseif kind=="padsUnlocked" then
		work:padsUnlocked(a)
	elseif kind=="retry" then
		if a=="charge" and phase=="charge" then
			holding=nil
			if chargeAudio then chargeAudio:Destroy() chargeAudio=nil end
			gauge:hide(act)
			launch:reset()
			launch:destroy()
			restore()
			phase="pad"
			padPrompt.Enabled=true
			action(nil)
			tell("Go back to the LAUNCH PAD and press E")
			work:controls()
		elseif a=="assemble" and phase=="confirm" then
			phase="bay"
			action(nil)
			tell("Go to BUILD ROCKET and press E to build")
		end
	elseif kind=="assemble" then
		phase="assembly"
		action(nil)
		assemblePrompt.Enabled=false
		tell("ASSEMBLING · your rocket is on its way to the pad")
		work:controls()
		Sound.play("assemble",bay.Turntable)
		for _,delay in {1.3,2.5,4.1} do task.delay(delay,Sound.play,"weld",bay.Turntable) end
		work.assembling=true
		AS.play(bay,a,color)
		work:foldOnPad() -- 12-09 (user): solar wings fold so the catcher closes on the rocket
		work.assembling=false
		work:revealPlanet() -- Art F1: a planet the new rocket can reach for the first time (queued by WorkshopView)
		phase="pad"
		padPrompt.Enabled=true
		work:controls()
		tell("ROCKET READY · go to the LAUNCH PAD and press E")
	elseif kind=="launch" then
		id,plan,clock,streak=a,c,d,e
		holding,slingPress=nil,nil
		gauge:hide(act)
		phase="launch"
		landing,lapIndex,received,visualDone,lateCatch,catchSent=nil,nil,nil,false,false,false
		if chargeAudio then chargeAudio:Destroy() chargeAudio=nil end
		Sound.play(b=="super" and "super" or "launch",pad)
		table.clear(beats) table.clear(shardGot)
		launch=launch or LS.prepare(area)
		camera.CameraType=Enum.CameraType.Scriptable
		launch:startLaunch(b)
		-- C stage: the set / shiny bonus this flight carries (server plan), as text in the status bar
		local setText=T.setLine(plan.set,plan.setPieces or 0,plan.setFour,plan.setBonus,plan.shinyBonus)
		tell("IGNITION  "..string.upper(b)..(if setText then "  ·  "..setText else ""))
		action(nil)
	elseif kind=="gate" then
		clock=e
		-- 12-13 A slingshot: h = Rules.applySling info from the server; the same shift on this plan keeps the HUD's gate and catch
		-- times in step, and the show plays the shortened hop faster (Rules.showTime). Art hook: flight:sling(info) for the WARP
		-- (info.newLen = this hop's length after the cut, info.belt = asteroid hop, info.delta = 0 when nothing was cut)
		if h and plan then
			Rules.commitSling(plan,h)
			if flight and flight.sling then flight:sling(h) end
		end
		-- 12-02 (user: pure-show boost): a PERFECT flyby gate makes the own rocket surge (FlightShow:boost ignores repeats and lap gates)
		if a=="PERFECT" and g and plan and plan.laps[g] and plan.laps[g].kind=="flyby" and flight and flight.boost then flight:boost(g) end
		-- the orbit entry gate (12-02) has its own boost show (art F2: boostEntry, once per flight)
		if a=="PERFECT" and g and plan and plan.laps[g] and plan.laps[g].kind=="entry" and flight and flight.boostEntry then flight:boostEntry() end
		local changed=flight and flight.fever~=d
		if changed then
			flight:setFever(d,Route.feverBody(f)) Sound.fever(d)
			if d then fever.need=plan.feverNeed fever:start(flight.rocket:GetPivot().Position,Route.body(f,g and plan.laps[g].kind) or Route.body(plan.dest))
			else
				-- Fever also ends after the last gate even on a PERFECT (paid ×2): show that hit before closing
				if a=="PERFECT" then
					local body=g and Route.geometry(f,plan.laps[g].kind)
					if body then fever:perfect(O.gateCF(body).Position,body.gateR,{chain=c,coins=b,flight=flight,gate=lapGate(g)}) end
				end
				fever:stop(true,g~=nil and g==#plan.laps)
			end
		elseif d and a=="PERFECT" then
			local body=g and Route.geometry(f,plan.laps[g].kind)
			-- 12-08 (art, stronger fever PERFECT): chain / coins for the big FEVER ×N and the coin trail, flight for the hit-stop and dash, gate to burst
			if body then fever:perfect(O.gateCF(body).Position,body.gateR,{chain=c,coins=b,flight=flight,gate=lapGate(g)}) end
		end
		-- the fever PERFECT shows FeverFX's big FEVER ×N + coin trail instead of the PERFECT +N callout (also the last gate's PERFECT
		-- that ends the fever, which plays the same hit); entering fever keeps its own title
		local feverHit=a=="PERFECT" and ((d and not changed) or (changed and not d))
		if not (changed and d) and not feverHit then callout(("%s   +%d"):format(a,b),JUDGE_COLOR[a]) end
		-- Hold the grade on the button briefly before the lap loop takes it back
		if lapIndex then beats["hit"..(g or lapIndex)]=true gradeUntil=os.clock()+.6 act:set(a,a=="PERFECT" and "gold" or a=="GREAT" and "boost" or "slate") act:burst() end
		if a=="PERFECT" then Sound.play("perfect",nil,1+.06*c) end
		-- 12-08: fever needs Rules.FEVER_NEED (3) PERFECTs in a row; after the last gate fever ends with the chain still full (no "FEVER 8/3")
		-- C stage: plan.feverNeed (2 with the 4-piece Uranus set); flyby gates paid x2 by the Mars set say so
		local need=plan.feverNeed or Rules.FEVER_NEED
		local x2=plan.flybyMult and g and plan.laps[g] and plan.laps[g].kind=="flyby" and ("x%g MARS SET   "):format(plan.flybyMult) or ""
		tell(("%s   +%d   %s%s"):format(a,b,x2,d and "ORBIT FEVER!" or c<need and ("FEVER %d/%d"):format(c,need) or ""))
	elseif kind=="caught" then
		landing=a
		Sound.play("lock",pad)
		if a=="perfect" then Sound.chord("perfect") elseif streak>0 then Sound.play("streakEnd") end
		clock=c
		if flight then
			flight.catchShow.result=a
			flight.catchShow.inputLead=b
			flight.catchShow.streak=streak+1
			-- L4 (12-04): a last-frame catch can be confirmed after the touchdown frame already ran as a miss
			lateCatch=phase=="landing"
		end
		action(nil)
		tell("CATCHER ON")
	elseif kind=="shard" then
		Sound.play("shard",nil,1+.1*b)
		if a==lapIndex and shards[b] then
			SD.collect(shards[b]) local g=lapGate(a) if g then G.setState(g,"boost") end
			-- C stage: 3 stardust per lap with the 4-piece Jupiter set
			local lap=plan.laps[a]
			shardGot[a]=(shardGot[a] or 0)+1
			if lap and lap.shards and #lap.shards>2 then tell(("STARDUST %d/%d"):format(shardGot[a],#lap.shards),"event") end
		end
	elseif kind=="receipt" then
		received=a
		finish()
	end
end)
counter.plus.Activated:Connect(function() work:open("robux") end)
task.spawn(function()
	repeat
		net:FireServer("sync",workspace:GetServerTimeNow())
		task.wait(1)
	until work.data
end)
-- 12-14 (user): Space is the ignition / BOOST / slingshot HOLD / catch key, so the character must not jump on it from
-- GET READY (the ignition press) to the catch
local NOJUMP={ready=true,charge=true,launch=true,flight=true,landing=true}
local jumpOff
local function jumpGuard()
	local off=NOJUMP[phase]==true
	local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or off==jumpOff then return end
	jumpOff=off
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,not off)
end
player.CharacterAdded:Connect(function() jumpOff=nil end)
Run.RenderStepped:Connect(function(dt)
	jumpGuard()
	if phase=="charge" then
		local t=now()-chargeStart
		local v,stage=Rules.gauge(t)
		launch:charge(v,stage)
		if chargeAudio then chargeAudio.PlaybackSpeed=.7+.45*(stage+v) end
		gauge:update(v,stage,act,holding~=nil)
		camera.CameraType=Enum.CameraType.Scriptable
		flightCamera:ignite(t,launch.rocket:GetAttribute("Height") or 12,dt)
		if t>=3.4 then release() end
	elseif phase=="launch" or phase=="flight" then
		presentedStamp=now()
		local t=Rules.position(clock,presentedStamp)
		local intro=1/plan.speed
		if phase=="launch" then
			launch:runTo(math.min(t/intro,1)*launch.duration)
			if t<intro then return end
			launch:destroy()
			-- Art F2 (12-02): FlightShow lays the route out from the gate sequence itself; FS time = server time - intro
			flight=FS.prepare(launch.rocket,launch.home,nil,{plan=Route.showPlan(plan),t0=intro,launchArea=area,scale0=launch.scale0,catchClosed=launch.catchPose0,speed=plan.speed,live=true,landing="crash"})
			local descentSpeed=(flight.hover.Y-launch.home.Y)/2.6
			flight.catchShow.green,flight.catchShow.yellow=require(sh.CatchZone).heightsFor(plan.catchWindow,descentSpeed)
			phase="flight"
		end
		flight:runTo(math.clamp(Rules.showTime(plan,t)-intro,0,flight.duration))
		fever:track(flight.rocket:GetPivot().Position)
		flightCamera:flight(flight,dt)
		-- Latest lap whose window contains t; but keep the previous lap on screen until its PERFECT window has
		-- passed (its gate is at the lap end, where the next lap starts), so the aligned cue covers the whole window.
		local active
		for i=#plan.laps,1,-1 do
			local lap=plan.laps[i]
			if t>=lap.start and t<=lap.gate+.54 then active=i break end
		end
		if active and active>1 and not beats["hit"..(active-1)]
			and t<=plan.laps[active-1].gate+plan.window+(flight.fever and .05 or 0)+.04 then active-=1 end
		for _,i in {active} do
			local lap=plan.laps[i]
			do
				if lapIndex~=i then startLap(i) end
				local g=lapGate(i)
				local left=lap.gate-t
				local beat=if left<=0 then 3 elseif left<=.3 then 2 elseif left<=.6 then 1 else 0
				if beat>(beats[i] or 0) then beats[i]=beat Sound.play(beat==3 and "beat" or "count",nil,1+.04*i+.08*beat) end
				if border.Visible and not Style.reduced() then rim.Color=Color3.fromHSV((t*.5)%1,.65,1) end
				local aligned=Rules.gate(-left,plan.window,flight.fever)=="PERFECT"
				if g then
					G.setShrink(g,left<=1.2 and 1+math.clamp(left/1.2,0,1)*1.4 or nil)
					G.setActive(g,aligned)
				end
				if not beats["hit"..i] and os.clock()>=gradeUntil then
					local pct=math.floor(100*math.clamp((t-lap.start)/(lap.gate-lap.start),0,1))
					if E.SLING_ON and lap.kind=="flyby" then
						-- 12-13 A slingshot (placeholder text until the art's timing line): HOLD, then LET GO on the gate
						act:set(aligned and (slingPress and "LET GO!" or "HOLD!") or ((slingPress and "HOLDING  ·  %d%%" or "HOLD  ·  %d%%"):format(pct)),aligned and "hot" or "boost",{pulse=aligned})
					else
						act:set(aligned and "BOOST NOW!" or ("BOOST  ·  %d%%"):format(pct),aligned and "hot" or "boost",{pulse=aligned})
					end
				end
				for j,obj in shards do if t>lap.shards[j]+.9 then obj:Destroy() shards[j]=nil end end
				break
			end
		end
		if not active and lapIndex then
			local g=lapGate(lapIndex)
			if g then G.setShrink(g,nil) G.setActive(g,false) G.setState(g,"normal") end
			local transfer=plan.laps[lapIndex].kind=="flyby"
			clearShards() lapIndex=nil action(nil)
			if transfer then tell(("TO %s!"):format(Route.name(plan.dest))) end
		end
		-- A5 level 2 teaser (plan.teaser, first Neptune flight): FlightShow / Level2Teaser / FlightCamera play it from the
		-- plan (caption at 74 % height); the HUD keeps out of the way: no action button (no gate left), no status text
		if plan.teaser and t>=plan.teaser.start and t<plan.teaser.finish and info.Text~="" then tell("") end
		if t>=plan.landStart and not landing then
			local left=plan.duration-t
			tell(left<=plan.catchWindow and "GREEN · CATCH NOW!" or left<=plan.catchWindow+.4 and "YELLOW · LANDING SOON" or "COMING HOME · wait for the green zone")
			action(left<=plan.catchWindow and "CATCH NOW!" or "CATCH",left<=plan.catchWindow and "emerald" or "catch",{pulse=left<=plan.catchWindow})
		end
		if t>=plan.duration then
			phase="landing"
			Sound.fever(false) border.Visible=false fever:stop(false)
			action(nil)
			task.spawn(function()
				-- 12-08 (user): a missed catch crashes on touchdown, without waiting for the receipt (settlement + save).
				-- Only a catch press still on its way gets a short wait (a last-frame catch can be confirmed after touchdown);
				-- a confirmed catch still waits for the receipt as before.
				local waited=os.clock()
				if not landing and catchSent then
					while not landing and not received and os.clock()-waited<CATCH_CONFIRM do task.wait() end
				end
				if landing then
					while not received and os.clock()-waited<RECEIPT_TIMEOUT do task.wait() end
				end
				local result=received and received.result or landing or "crash"
				-- Crash repair: 12-04 every equipped robot flies in (art F6: opts.robots, lead = opts.robot = robots[1]); without
				-- a robot (only the first flight) opts.rebuild asks CrashShow to send the rocket back to the bay to be reassembled
				if result=="crash" then
					-- before the receipt: the same list the server sends (equipped robots, rarity then coin bonus first)
					local robots=received and received.repair or localRepair()
					if typeof(robots)=="string" then robots={robots} end
					Sound.play("crash",pad)
					callout(if #robots>1 then "CRASHED · ROBOTS TO THE RESCUE" elseif #robots==1 then "CRASHED · ROBOT TO THE RESCUE" else "CRASHED · BACK TO BUILD ROCKET",Color3.fromRGB(255,160,90))
					crash.play(area,flight.rocket,{robots=robots,robot=robots[1],rebuild=#robots==0})
				else
					-- L4 (12-04): close the catcher arms if the confirmation came after touchdown, then let the close
					-- (0.12 s) and the early-catch bounce (0.42 + 0.15 s) finish before cleanup moves the rocket
					if lateCatch and flight.catchShow then flight.catchShow:touchdown() end
					task.wait(result=="early" and .65 or .35)
				end
				flight:cleanup()
				flight=nil
				launch=nil
				restore()
				visualDone=true
				finish()
			end)
		end
	end
end)

