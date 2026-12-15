local RS=game.ReplicatedStorage.OrbitShared
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Build=require(RS.BuildLib)
local Kit=require(RS.RocketKit)
local Arms=require(RS.CatchArms)
local Catch=require(RS.CatchShow)
local Rules=require(RS.logic.Rules)
local Workshop=require(RS.logic.Workshop)
local Flight=require(RS.FlightShow)
local Assembly=require(RS.AssemblyShow)
local Bay=require(RS.AssemblyBay)
local Roll=require(RS.RollReveal)
local Parts=require(RS.PartPad)
local E=require(RS.logic.Economy)
local Route=require(script.Parent:WaitForChild("RouteShow"))
local Crash=require(RS.CrashShow)
local visitors=require(RS.VisitorShow)
local style=require(RS.UIStyle)
local Sound=require(RS.SoundBank)
local Harbor={}
local drop={Seam=true,PanelSeam=true,Hazard=true,Rivet=true,ShutterLine=true,Pipe=true,Chevron=true,Hose=true,Roller=true,Tooth=true}
local function finishAssembly(v)
	local rocket=v.assembly:finish()
	if v.rocket and v.rocket.Parent then v.rocket:Destroy() end
	rocket.Name="PadRocket"
	rocket.Parent=v.area
	v.rocket=rocket
	v.assembly=nil
end
local function clearFlight(v)
	if v.flight and v.rocket.Parent then v.flight:cleanup() end
	v.flight=nil
	v.flightId=nil
end
-- Neighbour pads (T4): offers[slot] / sold[slot] are arrays, one entry per pad (PartPad_<i>, back rows PartPad_<i>_<k>)
-- 12-13 (sets plan 5.1 #11, art note 美术_邻居揭晓表现方案): the neighbour's roll with its shiny parts and set pieces,
-- from the server-written Activity (offers / offerShiny / skinOffers per pad, every row; offers = 0 on a set pad).
-- Same reveal data as the owner's (Workshop.revealData); RollReveal's lite version leaves out the full-screen flash.
-- NEIGHBOUR_BACK_ROWS: play the back rows of a neighbour's roll too (art recommends yes; producer to decide). The data
-- has every row either way, and the pads always show the final result.
local NEIGHBOUR_BACK_ROWS=true
-- 12-14 (sets plan 5.2 #2, producer: all three neighbour-reveal switches on, cut back only if it costs too much). Safety rules:
-- at most REVEAL_MAX neighbour homes play a reveal at the same time (the rest put the result straight on their pads), and a
-- low-quality device plays the front row only and no mythic beam (opts.noMythicBeam, the art's RollReveal; the super shiny
-- bubble stays). Low quality = the saved graphics level 1–3, or on Automatic a frame rate that averages under LOW_FPS.
local REVEAL_MAX,LOW_FPS=2,40
local revealing={} -- [seat] = true while its reveal plays
local UGS=UserSettings():GetService("UserGameSettings")
local fps=60
Run.RenderStepped:Connect(function(dt) fps=fps*.97+.03/math.max(dt,1/240) end)
local function lowQuality()
	local q=UGS.SavedQualityLevel.Value -- 0 = Automatic, 1–10
	if q>=1 then return q<=3 end
	return fps<LOW_FPS
end
local function revealCount() local n=0 for _ in revealing do n+=1 end return n end
local function stopReveal(v)
	if v.reveal then v.reveal:cleanup() end
	v.reveal=nil
	revealing[v]=nil
end
local function neighbourWorkshop(data)
	return {offers=data.offers or {},sold=data.sold or {},offerShiny=data.offerShiny,skinOffers=data.skinOffers,rolls=2} -- rolls 2: no gift pad
end
local function neighbourRoll(data,low)
	return Workshop.revealData(neighbourWorkshop(data),Roll.ONE_PER_PAD==true,if NEIGHBOUR_BACK_ROWS and not low then nil else 1)
end
-- 12-13: a neighbour's set pad shows its set piece once the art's PartPad has st.skin (PartPad.SKIN); until then idle
-- (the _TempSkinOffer sign is only on the player's own pads). Used for the resting pads and as the reveal's onExtra.
local function neighbourSetPad(v,pad,w,slot,k)
	local kind,what,sh=Workshop.padItem(w,slot,k)
	if kind~="set" or Parts.SKIN~=true or not E.SETS[what] then return false end
	-- 12-14 (sets plan 5.2 #1): a bought pad goes back to idle, no SOLD card (the same on the owner's and the neighbours' pads)
	if w.sold[slot] and w.sold[slot][k] then Parts.setState(pad,{mode="idle"},{homeColor=v.color,lite=true}) return true end
	Parts.setState(pad,{mode="offer",tier=Workshop.beamTier(w,slot,k),skin=what,
		shiny=sh,price=Workshop.skinPrice(what,sh)},{homeColor=v.color,lite=true})
	return true
end
local function showPads(v,roll,data,fromRow)
	-- Art S1: a neighbour's raised rows = its pads per part (the length of its last roll)
	if Parts.setRows then
		local pads=1
		for _,slot in Parts.SLOTS do pads=math.max(pads,data.offers and data.offers[slot] and #data.offers[slot] or 1) end
		Parts.setRows(roll,pads)
	end
	for i,slot in Parts.SLOTS do
		for k=fromRow or 1,4 do
			local pad=roll:FindFirstChild(if k==1 then "PartPad_"..i else "PartPad_"..i.."_"..k)
			if pad then
				-- 12-13: the pad keeps the right look for a neighbour who walks up later: shiny parts, and set pieces (st.skin)
				-- once the art's PartPad has it (PartPad.SKIN); until then a set pad stays idle
				local w=neighbourWorkshop(data)
				local kind,what,sh=Workshop.padItem(w,slot,k)
				local sold=kind and w.sold[slot] and w.sold[slot][k]
				if not neighbourSetPad(v,pad,w,slot,k) then
					local tier=if kind=="part" then what else nil
					if sold then tier=nil end -- 12-14 (sets plan 5.2 #1): bought → idle, no SOLD card
					Parts.setState(pad,{mode=if tier then "offer" else "idle",tier=tier,shiny=tier and sh or 0,
						price=tier and Workshop.partPrice(slot,tier,sh),name=tier and E.PART_NAMES[slot][tier]},{homeColor=v.color,lite=true})
				end
			end
		end
	end
end
local function draw(v,data,now,near)
	local home=v.home
	local area=home:FindFirstChild("LaunchArea")
	local bay=home:FindFirstChild("AssemblyBay")
	local roll=home:FindFirstChild("RollArea")
	if not (area and bay and roll) then v.area=nil return end
	if v.area~=area or v.bay~=bay or v.roll~=roll then
		local rocket=area:FindFirstChild("PadRocket")
		if not rocket then return end
		v.area,v.bay,v.roll=area,bay,roll
		v.rocket=rocket
		v.cf=Build.homeFrame(v.index)*CFrame.new(0,1.5,-26)
		revealing[v]=nil
		v.prev,v.flight,v.flightId,v.assembly,v.reveal=nil,nil,nil,nil,nil
		for _,m in {area,bay,roll,home:FindFirstChild("ShopSlots")} do if m then Build.lite(m,drop) end end
	end
	local prev=v.prev
	if prev~=data then
		local sameEvent=prev and prev.name==data.name and prev.eventAt==data.eventAt
		local recent=near and data.eventAt and now-data.eventAt<1
		if v.flight and (not data.flight or v.flightId~=data.flight.id) then clearFlight(v) end
		if not sameEvent then
			if v.assembly then finishAssembly(v) end
			stopReveal(v)
			-- planet sets: the neighbour's pad look (set and shiny per slot only) goes into eq.skin / eq.shiny
			local eq=if data.pad then Workshop.rocketEq(data.pad,data.padLook,data.padShiny) else Rules.basic
			local function lookOf(d)
				local l,s=d and d.padLook or {},d and d.padShiny or {}
				return ("%s|%s|%s|%s|%s|%s|%s|%s"):format(tostring(l.nose),tostring(l.tank),tostring(l.engine),tostring(l.fins),
					tostring(s.nose),tostring(s.tank),tostring(s.engine),tostring(s.fins))
			end
			if recent and data.event=="assemble" then
				v.assembly=Assembly.prepare(bay,eq,v.color,{padRocket=v.rocket,padParent=area})
				Sound.play("assemble",bay.Turntable)
			elseif not prev or prev.name~=data.name or not prev.pad or not data.pad or
				eq.nose~=prev.pad.nose or eq.tank~=prev.pad.tank or eq.engine~=prev.pad.engine or eq.fins~=prev.pad.fins or lookOf(prev)~=lookOf(data) then
				v.rocket:Destroy()
				v.rocket=Kit.build(eq,v.color,v.cf,area)
				v.rocket.Name="PadRocket"
				if not data.pad then
					-- 12-08 (user): a neighbour who has not built a rocket yet has an empty pad. The basic rocket stays as a hidden
					-- placeholder: AssemblyShow lands the first rocket at its pivot and removes it.
					for _,d in v.rocket:GetDescendants() do
						if d:IsA("BasePart") then d.Transparency=1 d.CanQuery=false
						elseif d:IsA("Decal") or d:IsA("Texture") then d.Transparency=1
						elseif d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("LayerCollector") then d.Enabled=false end
					end
				else
					-- 12-04 (art): a neighbour's rocket on the pad has its T4 solar wings folded and the catcher closed onto it
					if Kit.setWings and Kit.hasWings(v.rocket) then Kit.setWings(v.rocket,true) end
					local arms=area:FindFirstChild("CatchArms")
					if arms then Arms.setPose(arms,Catch.fitClose(arms,v.rocket)) end
				end
			end
			if recent and data.event=="roll" and revealCount()<REVEAL_MAX then
				local low=lowQuality()
				local pads=1
				for _,slot in Parts.SLOTS do pads=math.max(pads,data.offers and data.offers[slot] and #data.offers[slot] or 1) end
				if Parts.setRows then Parts.setRows(roll,pads) end
				local results,partShiny,extras=neighbourRoll(data,low)
				local w=neighbourWorkshop(data)
				v.reveal=Roll.prepare(roll,results,{homeColor=v.color,lite=true,neighbour=true,partShiny=partShiny,extras=extras,
					noMythicBeam=low,onExtra=function(pad,slot,k) neighbourSetPad(v,pad,w,slot,k) end})
				revealing[v]=true
				-- low quality plays the front row only: the back rows show their result straight away
				if low then showPads(v,roll,data,2) end
			else
				showPads(v,roll,data)
			end
			local staged=data.staged or {}
			local filled=0
			local bayEq=Workshop.rocketEq(staged,data.look,data.stagedShiny) -- planet sets: the neighbour's bay look (set and shiny only)
			for i,slot in Parts.SLOTS do
				if staged[slot] then filled+=1 end
				Bay.setDock(bay,i,staged[slot],v.color,bayEq.skin and bayEq.skin[slot],bayEq.shiny and bayEq.shiny[slot] or 0)
			end
			Bay.setStatus(bay,v.assembly and "assembling" or filled==4 and "ready" or "staging",filled)
			if recent and data.event=="crash" then
				local wreck=v.rocket:Clone()
				wreck.Parent=area
				local original=v.rocket
				original.Parent=nil
				Sound.play("crash",area.LaunchPad.FlameHole)
				task.spawn(function()
					pcall(Crash.play,area,wreck)
					wreck:Destroy()
					if v.rocket==original and area.Parent then original.Parent=area else original:Destroy() end
				end)
			end
		end
		v.prev=data
	end
	if v.assembly then
		local elapsed=now-data.eventAt
		if elapsed>=Assembly.TOTAL or data.flight then finishAssembly(v) else v.assembly:at(math.max(0,elapsed)) end
	end
	if v.reveal then
		local fraction=math.clamp((now-data.eventAt)/1.2,0,1)
		v.reveal:runTo(v.reveal.duration*fraction)
		if fraction==1 then
			stopReveal(v)
			showPads(v,roll,data)
		end
	end
	local f=data.flight
	if not f then return end
	if not v.flight then
		v.rocket.Parent=area
		-- Art F2 (12-02): the neighbour's rocket flies the same gate sequence from its pad (FS time = server time)
		-- 12-13 A slingshot: the show is laid out on the original hops (Rules.unsling when joining after a cut) and
		-- runs on Rules.showTime, so a shortened hop plays faster
		v.flight=Flight.prepare(v.rocket,v.cf,nil,{plan=Route.showPlan(Rules.unsling(f.plan)),t0=0,speed=f.plan.speed,fromPad=true,worldFever=false,live=true,launchArea=area,landing="crash"})
		v.flightId=f.id
		if near and now-f.clock.wall<1 then visitors.cheer(v.cf.Position,1.2) Sound.play("launch",area.LaunchPad.FlameHole) end
	end
	local show=v.flight
	if show.fever~=f.fever then show:setFever(f.fever,Route.feverBody(f.body or "moon")) end
	if f.catch and show.catchShow then show.catchShow.result=f.catch show.catchShow.inputLead=f.lead end
	local t=math.max(Rules.position(f.clock,now),0)
	show:runTo(math.clamp(Rules.showTime(f.plan,t),0,show.duration))
	-- Pilot tag counts destination laps only (flyby gates are not laps)
	local lap,laps=0,0
	for _,segment in f.plan.laps do
		if segment.kind=="lap" then laps+=1 if t>=segment.start then lap+=1 end end
	end
	if not v.tag or v.tag.Parent~=v.rocket then
		v.tag=Instance.new("BillboardGui")
		v.tag.Name="Pilot"
		v.tag.Adornee=v.rocket:FindFirstChildWhichIsA("BasePart",true)
		v.tag.Size=UDim2.fromOffset(140,28)
		v.tag.StudsOffsetWorldSpace=Vector3.new(0,10,0)
		v.tag.Parent=v.rocket
		local label=Instance.new("TextLabel",v.tag)
		label.Size=UDim2.fromScale(1,1)
		label.BackgroundTransparency=1 label.Font=style.font label.TextStrokeTransparency=.2 label.TextColor3=v.color
	end
	v.tag.TextLabel.Text=data.name.."  "..lap.."/"..laps
end
function Harbor.start(folder,own,gui)
	local roster=Instance.new("TextButton",gui)
	roster.Name="HarborRoster"
	roster.Text="NEIGHBORS ▾"
	style.apply(roster)
	local panel=Instance.new("TextLabel",gui)
	panel.Size=UDim2.fromOffset(186,150)
	panel.TextSize=15 panel.Visible=false style.apply(panel)
	-- 12-13 (producer, HUD layout v0.3 A, art U-H1): NEIGHBORS sits under the coin bar, right-aligned with it (it used to
	-- overlap the coins' right end): desktop 120 × 34 at y 74 (the boosts moved to y 116), short screens (height < 520)
	-- 124 × 32 at y 62 under the 190 × 44 coin bar. Text 14 px. The list opens under the button.
	local function place()
		local short=gui.AbsoluteSize.Y<520
		roster.AnchorPoint=Vector2.new(1,0)
		roster.Position=UDim2.new(1,-14,0,if short then 62 else 74)
		roster.Size=if short then UDim2.fromOffset(124,32) else UDim2.fromOffset(120,34)
		roster.TextScaled=false
		roster.TextSize=14
		panel.AnchorPoint=Vector2.new(1,0)
		panel.Position=UDim2.new(1,-14,0,if short then 98 else 112)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
	roster.Activated:Connect(function() panel.Visible=not panel.Visible end)
	local seats={}
	for i=0,5 do
		local home=folder:WaitForChild("Home_"..i)
		local v={home=home,index=i,color=Build.homeColor(i),next=0}
		seats[i]=v
		local function sync()
			local json=home:GetAttribute("Activity")
			v.data=json and Http:JSONDecode(json)
			local lines={}
			for k=0,5 do local seat=seats[k] local d=seat and seat.data
				if d then table.insert(lines,("%s%s   %d COINS"):format(k==own and "★ " or "",d.name,d.coins)) end
			end
			panel.Text=table.concat(lines,"\n")
		end
		home:GetAttributeChangedSignal("Activity"):Connect(sync)
		sync()
		if i~=own then
			task.spawn(function()
				while gui.Parent do
					local camera=workspace.CurrentCamera
					local near=camera and (camera.CFrame.Position-Build.homeFrame(i).Position).Magnitude<185
					if v.data then draw(v,v.data,workspace:GetServerTimeNow(),near) end
					if v.tag then v.tag.Enabled=v.flight~=nil end
					task.wait(near and 1/30 or .12)
				end
			end)
		end
	end
end
return Harbor
