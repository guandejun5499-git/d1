local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")

local player=Players.LocalPlayer
local sh=game.ReplicatedStorage:WaitForChild("OrbitShared")
local Rules=require(sh.logic.Rules)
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
local info=widget("TextLabel","Status",UDim2.fromScale(.5,.22),UDim2.fromScale(.88,.065))
info.Text="正在载入首飞…"
local balance=widget("TextLabel","Coins",UDim2.fromScale(.13,.045),UDim2.fromScale(.23,.06))
local button=widget("TextButton","Action",UDim2.fromScale(.5,.86),UDim2.fromScale(.46,.09))
local act=Style.button(button,"ember") -- gradient pill with glow, sweep, ripple and pulse ring
button.Visible=false
local cancel=widget("TextButton","ReturnToHome",UDim2.fromScale(.5,.95),UDim2.fromScale(.26,.055))
cancel.Text="返回家园"
cancel.Visible=false
local gauge=require(script.Parent.IgnitionGauge).new(gui)
local receipt=widget("TextLabel","Receipt",UDim2.fromScale(.5,.48),UDim2.fromScale(.82,.40))
receipt.Visible=false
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
local function prompt(part,title)
	local p=Instance.new("ProximityPrompt")
	p.ActionText=title
	p.ObjectText="轨道工坊"
	p.MaxActivationDistance=22
	p.RequiresLineOfSight=false
	p.Parent=part
	return p
end
local assemblePrompt=prompt(bay:WaitForChild("Turntable"),"组装基础火箭")
local padPrompt=prompt(pad,"准备点火")
padPrompt.Enabled=false
local coins=player:WaitForChild("leaderstats"):WaitForChild("Coins")
balance.TextColor3=Style.TONES.gold[1]
local balanceScale=Instance.new("UIScale",balance)
local function refresh()
	balance.Text="金币  "..coins.Value
	balanceScale.Scale=1.18
	game:GetService("TweenService"):Create(balanceScale,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
end
refresh()
coins.Changed:Connect(refresh)
local phase="bay"
local function action(label,tone,opts)
	act:set(label or "",tone or "ember",opts)
	button.Visible=label~=nil
end
local function tell(text) info.Text=text end
tell("前往右侧组装舱，按 E 检查四件基础部件")
local work=require(script.Parent:WaitForChild("WorkshopView")).new({
	gui=gui,home=home,bay=bay,area=area,pad=pad,color=color,frame=frame,coins=coins,
	flights=player.leaderstats.Flights,assemblePrompt=assemblePrompt,padPrompt=padPrompt,
	prompt=prompt,tell=tell,idle=function() return phase=="bay" or phase=="pad" or phase=="confirm" end,
	send=function(revision,op,slot,tier) net:FireServer("work",workspace:GetServerTimeNow(),revision,op,slot,tier) end,
	-- T9: Robux requests (the server prompts the purchase, or simulates it in Studio while the IDs are placeholders)
	robux=function(action,arg) net:FireServer("robux",workspace:GetServerTimeNow(),action,arg) end,
})
assemblePrompt.Triggered:Connect(function()
	if not work.data then return end
	if work.data.guide=="assembly" then
		phase="confirm" tell("基础火箭  ·  Δv 285  ·  月球一圈") action("组装")
	else work:open("bay") end
end)
padPrompt.Triggered:Connect(function()
	if phase=="pad" then
		phase="ready"
		work:controls()
		cancel.Visible=true
		action("按住点火")
		gauge:update(0,0,act,false)
		local different=false
		for slot,tier in work.data.staged do
			if work.data.pad[slot]~=tier then different=true end
		end
		local tip="绿区 +25%  /  继续按住可冲超级发射"
		if player.leaderstats.Flights.Value>0 and not work.data.superSeen then
			tip="NEW · 超级发射！越过绿区继续按住，在第三段彩虹标记松手，绕行 +60%"
		end
		tell(different and "组装舱里有新组合 · 可先组装，或直接点火" or tip)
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
local launch,flight,clock,plan,id,chargeStart,holding,showMap
local lapIndex,landing,streak,received,visualDone
local shards={}
local now=function() return workspace:GetServerTimeNow() end
local function fire(kind,i,j) net:FireServer(kind,now(),id,i,j) end
-- T11 star-whale cruise: banner, whale stand-in and orbs on the planet being circled
local kun=require(script.Parent:WaitForChild("KunShow")).new(gui,{callout=callout,flight=function()
	if phase~="flight" or not plan or not lapIndex then return nil end
	local lap=plan.laps[lapIndex]
	return {body=lap.body,kind=lap.kind}
end})
-- T12 placeholder: a glowing ring at the edge of the solar system (art F10: wormhole and the teaser camera)
local function teaser()
	callout("海王星之外 · 新的星域即将开启",Color3.fromRGB(180,150,255))
	local O=require(sh.Orbits)
	local ring=Instance.new("Part")
	ring.Name="_Level2Wormhole"
	ring.Shape=Enum.PartType.Cylinder
	ring.Size=Vector3.new(6,180,180)
	ring.Anchored,ring.CanCollide,ring.CanQuery,ring.CanTouch=true,false,false,false
	ring.Material=Enum.Material.Neon
	ring.Color=Color3.fromRGB(170,120,255)
	ring.Transparency=.25
	local at=O.bodies.jupiter.c+Vector3.new(700,260,-600)
	ring.CFrame=CFrame.lookAt(at,camera.CFrame.Position)*CFrame.Angles(0,math.pi/2,0)
	ring.Parent=workspace
	game:GetService("Debris"):AddItem(ring,10)
end
local function restore()
	flightCamera:reset()
	camera.CameraType=Enum.CameraType.Custom
	local char=player.Character
	if char then camera.CameraSubject=char:FindFirstChildOfClass("Humanoid") end
end
local RECEIPT_TIMEOUT=20
local function finish()
	if not visualDone then return end
	if not received then
		-- No answer from the server in time: finish the landing anyway so the player is not stuck
		tell("结算未完成 · 金币以服务器存档为准，稍后会自动同步")
		action(nil)
		phase="pad"
		padPrompt.Enabled=true
		work:controls()
		return
	end
	local r0=received
	local result,total,saved=r0.result,r0.total,r0.saved~=false
	local labels={perfect="完美接住",great="良好接住",early="提前接住",crash="残骸回收"}
	local first=r0.firsts and r0.firsts[#r0.firsts]
	local lines={not saved and "保存失败 · 本趟收益未入账，即将断开重连" or first and ("首次飞到%s！"):format(Route.name(first)) or r0.record and "新的最佳飞行！" or "飞行回收"}
	-- Crash (11-30): the receipt only lists the floor coins (the preview's base coins) and the permanent multipliers
	if r0.floor then
		lines={not saved and lines[1] or "坠毁 · 保底金币"}
		if saved and first then table.insert(lines,("首次飞到%s！"):format(Route.name(first))) end
		table.insert(lines,("保底金币 +%d  ·  点火、过门、星尘和回收奖金不计"):format(r0.subtotal))
	end
	local flybys={}
	for i,r in (if r0.floor then {} else r0.rows) do
		if r.kind=="flyby" then
			table.insert(flybys,("%s %s +%d%s"):format(Route.name(r.body),r.grade,r.coins,r.fever and " ×2" or ""))
		else
			table.insert(lines,("%s 第 %d 圈  ·  %s  +%d\n连圈 ×%g   点火 ×%g   门 ×%g   星尘 ×%g%s"):format(
				Route.name(r.body),r.lap or i,r.grade,r.coins,r.chain,r.ignition,r.gate,r.shards,r.fever and "   狂热 ×2" or ""))
		end
	end
	if #flybys>0 then table.insert(lines,2,"掠过门  ·  "..table.concat(flybys,"   ")) end
	local haul=r0.kun
	if haul then
		local extra={}
		if haul.potions>0 then table.insert(extra,("幸运药水 ×%d"):format(haul.potions)) end
		if haul.scales>0 then table.insert(extra,("鲲鳞 +%d%s"):format(haul.scales,haul.scalesNow and ("（%d/%d）"):format(haul.scalesNow,10) or "")) end
		if haul.robots>0 then table.insert(extra,"集齐鲲鳞 · 获得鲲宝！") end
		table.insert(lines,("星鲲光球 ×%d  +%d%s"):format(haul.orbs,haul.coins,#extra>0 and ("   "..table.concat(extra,"   ")) or ""))
	end
	if not r0.floor then table.insert(lines,("星尘 +%d    %s +%d"):format(r0.dust,labels[result],r0.bonus)) end
	if r0.coinMult~=1 or r0.money~=1 then
		table.insert(lines,("加成  ·  机器人 +%d%%   图鉴 +%d%%   Robux ×%g"):format(math.round(100*r0.robot),math.round(100*r0.index),r0.money))
	end
	table.insert(lines,("合计  +%d 金币"):format(total+(haul and haul.coins or 0)))
	if result=="perfect" and streak>=1 then
		table.insert(lines,("连续完美 %d 次 · 连击奖励 ×%g"):format(streak+1,1+.25*math.min(streak,4)))
	elseif streak>0 then
		table.insert(lines,("连续完美中断 · 上次 %d 次"):format(streak))
	end
	receiptId+=1 local ticket=receiptId
	receipt.Text=lines[1]
	task.spawn(function()
		for i=2,#lines do
			if not Style.reduced() then task.wait(.10) end
			if ticket~=receiptId then return end
			receipt.Text=table.concat(lines,"\n",1,i)
			Sound.play("row",nil,1+.05*i)
		end
	end)
	receipt.Visible=true
	tell(not saved and "存档连接中断 · 本趟收益未保存，即将断开，请重新加入" or ("奖励已到账 · %s"):format(work:hint()))
	action("领取","gold",{pulse=true}) act:burst()
	phase="receipt"
end
-- The gate of a gate entry in plan.laps (a planet without geometry yet has none; its laps use the stand-in's gate)
local function showGate(body,kind)
	local key=Route.body(body,kind)
	local planet=key and world.Planets:FindFirstChild(Route.model(key))
	return planet and planet:FindFirstChild("OrbitGate")
end
local function lapGate(i) local lap=plan.laps[i] return showGate(lap.body,lap.kind) end
local function clearShards()
	for _,s in shards do s:Destroy() end
	table.clear(shards)
end
local function startLap(i)
	clearShards()
	lapIndex=i
	local lap=plan.laps[i]
	action("BOOST","boost")
	if lap.kind=="flyby" then
		tell(("掠过%s · 第 %d/%d 道掠过门 · 门圈重合时 BOOST"):format(Route.name(lap.body),i,plan.flybys))
	else
		local body=Route.geometry(lap.body,lap.kind)
		for j,pos in O.shardPoints(body) do shards[j]=SD.build(CFrame.new(pos),O.shardSize(body),workspace) end
		tell(("%s · 第 %d/%d 圈 · 门圈重合时 BOOST，沿途点击星尘"):format(Route.name(lap.body),lap.lap,plan.lapCount))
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
			phase="pad" gauge:hide(act) action(nil) work:controls() tell("请回到发射台旁") return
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
			if not landing and t<=plan.duration then fire("catch") end
		elseif lapIndex then
			if pos then
				for j,shard in shards do
					local point,visible=camera:WorldToViewportPoint(O.shardPoints(Route.geometry(plan.laps[lapIndex].body,"lap"))[j])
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
	end
end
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
Input.InputEnded:Connect(function(i) if i==holding or (holding and i.UserInputType==Enum.UserInputType.MouseButton1) then release() end end)
net.OnClientEvent:Connect(function(kind,a,b,c,d,e,f,g,h,i,j,k)
	if kind=="workshop" then
		if b=="init" then phase=a.pad and "pad" or "bay" end
		work:update(a,b,c,d,e,f,g,h,i,j,k)
	elseif string.sub(kind,1,3)=="kun" then
		kun:event(kind,a,b,c)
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
			tell("请回到发射台旁，按 E 准备点火")
			work:controls()
		elseif a=="assemble" and phase=="confirm" then
			phase="bay"
			action(nil)
			tell("请靠近组装舱，按 E 组装")
		end
	elseif kind=="assemble" then
		phase="assembly"
		action(nil)
		assemblePrompt.Enabled=false
		tell("组装中 · 等待火箭运上发射台")
		work:controls()
		Sound.play("assemble",bay.Turntable)
		for _,delay in {1.3,2.5,4.1} do task.delay(delay,Sound.play,"weld",bay.Turntable) end
		AS.play(bay,a,color)
		phase="pad"
		padPrompt.Enabled=true
		work:controls()
		tell("火箭已就位 · 前往发射台，按 E 准备点火")
	elseif kind=="launch" then
		id,plan,clock,streak=a,c,d,e
		holding=nil
		gauge:hide(act)
		phase="launch"
		landing,lapIndex,received,visualDone=nil,nil,nil,false
		if chargeAudio then chargeAudio:Destroy() chargeAudio=nil end
		Sound.play(b=="super" and "super" or "launch",pad)
		table.clear(beats)
		launch=launch or LS.prepare(area)
		camera.CameraType=Enum.CameraType.Scriptable
		launch:startLaunch(b)
		tell("点火  "..string.upper(b))
		action(nil)
	elseif kind=="gate" then
		clock=e
		local changed=flight and flight.fever~=d
		if changed then
			flight:setFever(d,Route.feverBody(f)) Sound.fever(d)
			if d then fever:start(flight.rocket:GetPivot().Position,Route.body(f,g and plan.laps[g].kind) or Route.body(plan.dest))
			else
				-- Fever also ends after the last gate even on a PERFECT (paid ×2): show that hit before closing
				if a=="PERFECT" then
					local body=g and Route.geometry(f,plan.laps[g].kind)
					if body then fever:perfect(O.gateCF(body).Position,body.gateR) end
				end
				fever:stop(true,g~=nil and g==#plan.laps)
			end
		elseif d and a=="PERFECT" then
			local body=g and Route.geometry(f,plan.laps[g].kind)
			if body then fever:perfect(O.gateCF(body).Position,body.gateR) end
		end
		if not (changed and d) then callout(("%s   +%d"):format(a,b),JUDGE_COLOR[a]) end
		-- Hold the grade on the button briefly before the lap loop takes it back
		if lapIndex then beats["hit"..(g or lapIndex)]=true gradeUntil=os.clock()+.6 act:set(a,a=="PERFECT" and "gold" or a=="GREAT" and "boost" or "slate") act:burst() end
		if a=="PERFECT" then Sound.play("perfect",nil,1+.06*c) end
		tell(("%s   +%d   %s"):format(a,b,d and "ORBIT FEVER!" or ("FEVER "..c.."/2")))
	elseif kind=="caught" then
		landing=a
		Sound.play("lock",pad)
		if a=="perfect" then Sound.chord("perfect") elseif streak>0 then Sound.play("streakEnd") end
		clock=c
		if flight then
			flight.catchShow.result=a
			flight.catchShow.inputLead=b
			flight.catchShow.streak=streak+1
		end
		action(nil)
		tell("回收支架已启动")
	elseif kind=="shard" then
		Sound.play("shard",nil,1+.1*b)
		if a==lapIndex and shards[b] then SD.collect(shards[b]) local g=lapGate(a) if g then G.setState(g,"boost") end end
	elseif kind=="receipt" then
		received=a
		finish()
	elseif kind=="level2Teaser" then
		-- T12: sent after the last gate of the first Neptune flight, before the return
		teaser()
	end
end)
task.spawn(function()
	repeat
		net:FireServer("sync",workspace:GetServerTimeNow())
		task.wait(1)
	until work.data
end)
Run.RenderStepped:Connect(function(dt)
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
			local legs,timeline
			legs,timeline,showMap=Route.build(plan)
			flight=FS.prepare(launch.rocket,launch.home,legs,{launchArea=area,scale0=launch.scale0,catchClosed=launch.catchPose0,speed=plan.speed,ascentDuration=2.6/plan.speed,live=true,timeline=timeline,landing="crash"})
			local descentSpeed=(flight.hover.Y-launch.home.Y)/2.6
			flight.catchShow.green,flight.catchShow.yellow=require(sh.CatchZone).heightsFor(plan.catchWindow,descentSpeed)
			phase="flight"
		end
		flight:runTo(math.clamp(showMap(t)-intro,0,flight.duration))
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
					act:set(aligned and "现在 BOOST！" or ("BOOST  ·  %d%%"):format(math.floor(100*math.clamp((t-lap.start)/(lap.gate-lap.start),0,1))),aligned and "hot" or "boost",{pulse=aligned})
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
			if transfer then tell(("飞向%s！"):format(Route.name(plan.dest))) end
		end
		if t>=plan.landStart and not landing then
			local left=plan.duration-t
			tell(left<=plan.catchWindow and "绿区 · 现在接住！" or left<=plan.catchWindow+.4 and "黄区 · 即将着陆" or "返航 · 等火箭进入绿区")
			action(left<=plan.catchWindow and "现在 CATCH！" or "CATCH",left<=plan.catchWindow and "emerald" or "catch",{pulse=left<=plan.catchWindow})
		end
		if t>=plan.duration then
			phase="landing"
			Sound.fever(false) border.Visible=false fever:stop(false)
			action(nil)
			task.spawn(function()
				-- Allow the server to confirm a last-frame catch before choosing crash FX (bounded wait).
				local waited=os.clock()
				while not received and os.clock()-waited<RECEIPT_TIMEOUT do task.wait() end
				local result=received and received.result or landing or "crash"
				-- Crash repair (11-30): the highest-rarity equipped robot flies in (art F6 reads opts.robot); without a robot
				-- (only the first flight) opts.rebuild asks CrashShow to send the rocket back to the bay to be reassembled
				if result=="crash" then
					local robot=received and received.repair
					Sound.play("crash",pad)
					callout(robot and "华丽坠毁 · 机器人来修" or "华丽坠毁 · 回组装舱重组",Color3.fromRGB(255,160,90))
					crash.play(area,flight.rocket,{robot=robot,rebuild=robot==nil})
				else task.wait(.3) end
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

