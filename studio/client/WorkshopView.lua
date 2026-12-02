--[[
	WorkshopView · 家园面板和 HUD 接线（StarterPlayer.StarterPlayerScripts.WorkshopView，逻辑会话）
	12-01：外观改用 UIStyle.R（A-F1 定稿：夜空面板 + 粗黑描边 + 胶囊按钮），文字改英文（logic.Text）。
	面板：组装舱 / 背包（U11）、Roll 升级 + 部件（U1 / U2 / U3）、支架（U12）、开蛋（U5）、机器人（U7）、回收站（U4）、商店（U9 / U10）、测试。
	HUD：左侧入口栏（U14）、增益图标（U18）、引导 / 提示气泡 + 箭头（U20）、下一站进度。
]]
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.OrbitShared
local Parts=require(shared.PartPad)
local Arms=require(shared.CatchArms)
local Rules=require(shared.logic.Rules)
local Workshop=require(shared.logic.Workshop)
local E=require(shared.logic.Economy)
local T=require(shared.logic:WaitForChild("Text"))
local Robots=require(shared.logic.Robots)
local AB=require(shared.AssemblyBay)
local RR=require(shared.RollReveal)
local JR=require(shared.JupiterReveal)
local RK=require(shared.RocketKit)
local Catch=require(shared.CatchShow)
-- U3 odds board (art module, five tiers); the sign keeps its old text until it exists
local OddsBoard=shared:FindFirstChild("OddsBoard") and require(shared.OddsBoard)
-- S2 Roll upgrade board beside the Roll button (art module; the board shows its defaults until it exists)
local RollBoard=shared:FindFirstChild("RollBoard") and require(shared.RollBoard)

local View={}
View.__index=View
local style=require(shared.UIStyle)
local R=style.R
local sound=require(shared.SoundBank)
-- Part icons: every slot uses the rocket until the art's four part icons arrive (gear / star read as settings / favourite)
local SLOT_ICON={nose="rocket",tank="rocket",engine="rocket",fins="rocket"}
-- Full panels start under the coin counter and the boost icons (U13 / U18) so they never overlap
local PANEL_TOP=152

local function new(class,props,parent)
	local o=Instance.new(class)
	for k,v in props do o[k]=v end
	o.Parent=parent
	return o
end
local function corner(o,r) new("UICorner",{CornerRadius=r or UDim.new(0,12)},o) end
local function outline(o,th) new("UIStroke",{Thickness=th or 2.5,Color=R.OUT,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o) end
local function label(parent,text,size,color,props)
	local l=new("TextLabel",{Text=text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},parent)
	R.text(l,size,color)
	for k,v in props or {} do l[k]=v end
	return l
end
-- A Roblox-style pill button; fn runs only while enabled
local function button(parent,text,tone,fn,opts)
	opts=opts or {}
	local b=new("TextButton",{Text=text,Size=opts.size or UDim2.fromOffset(150,44),ZIndex=(if parent:IsA("GuiObject") then parent.ZIndex else 1)+1},parent)
	if opts.props then for k,v in opts.props do b[k]=v end end
	local ctl=R.button(b,opts.enabled==false and "slate" or tone,{icon=opts.icon,maxText=opts.maxText or 24})
	if fn and opts.enabled~=false then b.Activated:Connect(fn) end
	return b,ctl
end
local function billboard(part,name,size)
	local b=new("BillboardGui",{Name=name,Adornee=part,Size=size or UDim2.fromOffset(170,42),StudsOffsetWorldSpace=Vector3.new(0,5,0),AlwaysOnTop=true,
		MaxDistance=120,ResetOnSpawn=false},Players.LocalPlayer:WaitForChild("PlayerGui"))
	return b
end
local function percent(x) return ("%d%%"):format(math.round(x*100)) end

function View.new(ctx)
	local self=setmetatable(ctx,View)
	self.tab="tank"
	self.rollArea=self.home:WaitForChild("RollArea")
	self.rollPart=self.rollArea:WaitForChild("RollButton"):WaitForChild("Button")
	self.upPart=self.area:WaitForChild("FrameBoard"):WaitForChild("UpgradeButton")
	self.rollPrompt=self.prompt(self.rollPart,"FREE ROLL")
	self.upPrompt=self.prompt(self.upPart,"UPGRADE CATCHER")
	self.rollPrompt.MaxActivationDistance=13
	self.upPrompt.MaxActivationDistance=8
	-- One buy prompt per part pad: row 1 is PartPad_<i>, back rows (art S1) are PartPad_<i>_<k> when they exist
	self.padPrompts={}
	for i,slot in Parts.SLOTS do
		for k=1,4 do
			local pad=if k==1 then self.rollArea:WaitForChild("PartPad_"..i) else self.rollArea:FindFirstChild("PartPad_"..i.."_"..k)
			local cap=pad and (if k==1 then pad:WaitForChild("Cap") else pad:FindFirstChild("Cap"))
			if cap then
				local buy=self.prompt(cap,"BUY "..T.SLOT[slot])
				buy.MaxActivationDistance=6
				buy.Triggered:Connect(function() self:command("buy",slot,k) end)
				self.padPrompts[buy]={slot=slot,k=k,pad=pad}
			end
		end
	end
	-- Shops (left of the home): recycle (T6), egg stand (T7), gift stand (T9)
	local shops=self.home:WaitForChild("ShopSlots")
	-- Art S3: find the shop by its ShopKind attribute and hang the prompt on its ShopPrompt attachment (waits for streaming)
	local function shop(kind,text,mode)
		local part
		for _=1,100 do
			for _,s in shops:GetChildren() do
				if s:GetAttribute("ShopKind")==kind then part=s:FindFirstChild("ShopPrompt",true) end
			end
			if part then break end
			task.wait(.1)
		end
		local p=self.prompt(part,text)
		p.MaxActivationDistance=10
		p.Triggered:Connect(function() self:open(mode) end)
		return p,part
	end
	self.sellPrompt=shop("sell","RECYCLE","sell")
	self.eggPrompt,self.eggPart=shop("eggs","HATCH","egg")
	self.giftPrompt=shop("gift","SHOP","shop")
	self.oddsSign=self.rollArea:FindFirstChild("OddsSign")
	self.rollPrompt.Triggered:Connect(function() self:command("roll") end)
	self.upPrompt.Triggered:Connect(function() self:open("upgrade") end)
	-- Next planet (top left, under the Roblox buttons)
	self.progress=label(self.gui,"",20,R.GOLD,{Name="NextPlanet",Position=UDim2.new(0,14,0,58),Size=UDim2.fromOffset(330,28),TextWrapped=false})
	-- U14 entry bar (left middle)
	self.tiles={}
	local index=require(script.Parent:WaitForChild("IndexView"))
	self.indexView=index.new(self)
	for i,t in {{"INDEX","blue","book",function() self:close() self.indexView:toggle() end},{"ROBOTS","orange","bot",function() self:open("robots") end},
		{"PARTS","yellow","bag",function() self:open("bag") end},{"SHOP","pink","basket",function() self.shopTab="coins" self:open("shop") end}} do
		local b=new("TextButton",{Name="Tile"..t[1],Text="",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,14,.36,(i-1)*100),Size=UDim2.fromOffset(74,74)},self.gui)
		R.tile(b,t[2],t[3],t[1])
		b.Activated:Connect(t[4])
		self.tiles[t[1]]=b
	end
	if Run:IsStudio() then
		-- Studio-only debug button, bottom left (away from the coin counter and the boost row)
		self.testButton=button(self.gui,"TEST","blue",function() self:open("test") end,{size=UDim2.fromOffset(96,40),
			props={Name="TestConfig",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-14)}})
	end
	-- U18 boosts under the coin counter: luck potion (with its timer) and the owned money / luck passes
	self.boosts=new("Frame",{Name="Boosts",BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,74),Size=UDim2.fromOffset(200,48)},self.gui)
	new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},self.boosts)
	self.boostIcons={}
	for i,b in {{"potion","potion"},{"money2","coins"},{"luck2","clover"}} do
		local f=new("Frame",{Name=b[1],LayoutOrder=i,BackgroundColor3=R.PANEL,Size=UDim2.fromOffset(44,44),Visible=false},self.boosts)
		corner(f)
		new("UIStroke",{Thickness=3,Color=if b[1]=="money2" then R.GOLD else R.GREEN,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},f)
		local img=R.icon(f,b[2])
		img.Size=UDim2.fromScale(.8,.8)
		img.AnchorPoint=Vector2.new(.5,.5)
		img.Position=UDim2.fromScale(.5,.5)
		local t=label(f,if b[1]=="potion" then "" else "x2",15,nil,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,1,0),Size=UDim2.fromOffset(60,18),
			TextXAlignment=Enum.TextXAlignment.Center,TextWrapped=false,ZIndex=5})
		self.boostIcons[b[1]]={frame=f,text=t}
	end
	-- Panel (one frame, the content is rebuilt per mode)
	self.panel=new("Frame",{Name="WorkshopPanel",Visible=false,ZIndex=5},self.gui)
	local p=R.panel(self.panel,"",{})
	self.panelTitle=p.title
	self.panelSub=label(self.panel,"",15,style.muted,{Name="Subtitle",Size=UDim2.new(.6,0,0,18),TextWrapped=false,ZIndex=7})
	self.body=new("Frame",{Name="Body",Position=UDim2.fromOffset(16,62),Size=UDim2.new(1,-32,1,-78),BackgroundTransparency=1,Visible=false,ZIndex=6},self.panel)
	p.close.Activated:Connect(function() self:close() self.tell(self:hint()) end)
	local scroll=new("ScrollingFrame",{Name="Contents",Position=UDim2.fromOffset(14,58),Size=UDim2.new(1,-28,1,-70),ScrollBarThickness=6,
		BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=6},self.panel)
	new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},scroll)
	new("UIPadding",{PaddingRight=UDim.new(0,8),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,4)},scroll)
	self.scroll=scroll
	-- U20 guide / hint bubble with the arrow (a BillboardGui in PlayerGui so the X can be clicked)
	self.arrow=billboard(self.bay.Turntable,"GuideArrow",UDim2.fromOffset(300,150))
	self.arrow.Enabled=false
	local bubble=new("Frame",{Name="Bubble",AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,0),Size=UDim2.new(1,0,0,62),BackgroundColor3=Color3.new(1,1,1)},self.arrow)
	corner(bubble,UDim.new(0,14))
	outline(bubble,3.5)
	self.arrowText=new("TextLabel",{Name="Text",BackgroundTransparency=1,Position=UDim2.fromOffset(10,4),Size=UDim2.new(1,-20,1,-8),TextScaled=true,
		FontFace=R.font,TextColor3=R.OUT,Text=""},bubble)
	new("UITextSizeConstraint",{MaxTextSize=22},self.arrowText)
	self.hintClose=new("TextButton",{Name="Close",Text="",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-4,0,4),Size=UDim2.fromOffset(30,30),
		BackgroundColor3=Color3.fromHex("FF3B4E"),Visible=false,ZIndex=3},bubble)
	corner(self.hintClose,UDim.new(1,0))
	outline(self.hintClose,2.5)
	label(self.hintClose,"X",18,nil,{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,ZIndex=4})
	self.hintClose.Activated:Connect(function() if self.hintKey then self:command("dismissHint",self.hintKey) end end)
	local arrowGlyph=label(self.arrow,"▼",64,R.GOLD,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.fromScale(.5,1),Size=UDim2.fromOffset(90,80),
		TextXAlignment=Enum.TextXAlignment.Center,TextWrapped=false})
	arrowGlyph.TextScaled=true
	self.streakSign=billboard(self.upPart,"CatchRecord",UDim2.fromOffset(180,30))
	self.streakSign.StudsOffsetWorldSpace=Vector3.new(0,3,0)
	self.streakSign.MaxDistance=40
	self.streakText=label(self.streakSign,"",18,R.GOLD,{Size=UDim2.fromScale(1,1),TextScaled=true,TextXAlignment=Enum.TextXAlignment.Center})
	local nextCheck=0
	Run.RenderStepped:Connect(function()
		if os.clock()>=nextCheck then
			nextCheck=os.clock()+.12
			self:controls()
		end
		if self.arrow.Enabled then self.arrow.StudsOffsetWorldSpace=Vector3.new(0,7+.5*math.sin(os.clock()*4),0) end
	end)
	self.coins.Changed:Connect(function()
		if self.data then self:offers() end -- world price cards turn red / back when the balance changes
		if self.mode then self:render() end
	end)
	self:controls()
	return self
end
function View:hint()
	if self.data and self.data.guide=="tank" and self.data.staged.tank==2 then return "Large Fuel Tank is in · ASSEMBLE, then go to the LAUNCH PAD" end
	return self.data and T.GUIDE[self.data.guide] or "Loading..."
end
function View:controls()
	local w=self.data
	local idle=w and self.idle() and not self.busy and not self.mode and not self.animating
	local free=idle and self.flights.Value>0
	for _,t in self.tiles do t.Visible=free==true end
	if not free and self.indexView.open and not self.busy then self.indexView:close() end
	self.progress.Visible=free==true
	if self.testButton then self.testButton.Visible=idle==true and not self.gui.Action.Visible end
	-- U18: the potion shows its minutes left; passes show while owned
	local potion=self.ctx and self.ctx.potionUntil and self.ctx.potionUntil-os.time()
	self.boostIcons.potion.frame.Visible=potion~=nil and potion>0
	if potion and potion>0 then self.boostIcons.potion.text.Text=("%d:%02d"):format(potion//60,potion%60) end
	self.boostIcons.money2.frame.Visible=self.passes~=nil and self.passes.money2==true
	self.boostIcons.luck2.frame.Visible=self.passes~=nil and self.passes.luck2==true
	self.assemblePrompt.ActionText=w and w.pad and "OPEN WORKSHOP" or "BUILD ROCKET"
	local nearest,best=nil,math.huge
	local character=Players.LocalPlayer.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	local function consider(prompt,available)
		local at=prompt.Parent
		if not available or not root or not at then return end
		local distance=(root.Position-(if at:IsA("Attachment") then at.WorldPosition else at.Position)).Magnitude
		if distance<=prompt.MaxActivationDistance and distance<best then nearest,best=prompt,distance end
	end
	consider(self.assemblePrompt,idle and (self.flights.Value>0 or w.guide=="assembly"))
	consider(self.padPrompt,idle and w.pad)
	consider(self.rollPrompt,free)
	consider(self.upPrompt,free)
	consider(self.sellPrompt,free)
	consider(self.eggPrompt,free)
	consider(self.giftPrompt,free)
	for p,at in self.padPrompts do
		local tier=w and w.offers[at.slot] and w.offers[at.slot][at.k]
		local offer=free and tier and tier>1 and not w.sold[at.slot][at.k]
		consider(p,offer)
		if offer then p.ActionText=("%s · %s"):format(T.part(at.slot,tier),T.n(E.PRICE[at.slot][tier])) end
	end
	for _,p in {self.assemblePrompt,self.padPrompt,self.rollPrompt,self.upPrompt,self.sellPrompt,self.eggPrompt,self.giftPrompt} do p.Enabled=p==nearest end
	for p in self.padPrompts do p.Enabled=p==nearest end
	local target,text
	if idle then
		if w.guide=="assembly" or w.guide=="tank" then target=self.bay.Turntable
		elseif w.guide=="launch" or w.guide=="second" then target=self.pad
		elseif w.guide=="roll" then target=self.rollPart
		elseif w.guide=="egg" then target=self.eggPart end
		text=target and T.GUIDE[w.guide]
	end
	local hint=free and not target and Workshop.hint({workshop=w,coins=self.coins.Value})
	self.hintKey=hint and hint.key
	self.hintClose.Visible=hint~=nil and hint~=false
	if hint then
		text=T.HINT[hint.key]
		target=if hint.target=="upgrade" then self.upPart else self.rollPart
	end
	if text then self.arrowText.Text=text end
	self.arrow.Adornee=target
	self.arrow.Enabled=target~=nil
end
function View:command(op,slot,tier)
	if self.busy or self.animating or not self.data or not self.idle() then return end
	if op=="buy" then self.lastBuy=tier end
	self.busy=true
	self:controls()
	self.send(self.data.revision,op,slot,tier)
end
function View:close()
	if self.bayCamera then
		workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
		self.bayCamera=nil
	end
	self.mode=nil
	self.panel.Visible=false
	self:controls()
end
function View:open(mode)
	if not self.data or not self.idle() or self.animating then return end
	self.indexView:close()
	if mode=="robux" then mode="shop" self.shopTab="coins" end
	self.mode=mode
	if mode=="bay" then
		self.tab=self.data.guide=="tank" and "tank" or self.tab
		local focus=self.bay.Turntable.Position+Vector3.yAxis*7
		local cam=workspace.CurrentCamera
		cam.CameraType=Enum.CameraType.Scriptable
		cam.CFrame=CFrame.lookAt(focus+self.frame:VectorToWorldSpace(Vector3.new(-34,11,17)),focus+self.frame:VectorToWorldSpace(Vector3.new(0,1,4)))
		self.bayCamera=true
	end
	self:render()
	if mode=="robots" then self.newRobots=nil self:dots() end
	self:controls()
end
local function route(p)
	if p.route~="orbit" then return "CAN'T REACH ORBIT" end
	local result={}
	for _,leg in p.legs do table.insert(result,leg.flyby and T.planet(leg.body) or (T.planet(leg.body).." x"..leg.orbits)) end
	return table.concat(result," > ")
end
local function oddsText(odds)
	local parts={}
	for i,p in odds do
		local pct=p*100
		table.insert(parts,("%s %s%%"):format(T.TIER[i],if pct>=10 then ("%d"):format(math.round(pct)) else ("%.1f"):format(pct)))
	end
	return table.concat(parts,"  ")
end
--[[ Layout helpers of render (all children of the scroll, in order) ]]
local Build={}
Build.__index=Build
function Build:place(o) self.order+=1 o.LayoutOrder=self.order o.Parent=self.view.scroll return o end
-- Small section heading
function Build:note(text,color)
	local l=label(nil,text,18,color or style.muted,{Size=UDim2.new(1,-4,0,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=7})
	return self:place(l)
end
-- A row: {icon, title, sub, color, buttons = {{text, tone, fn, enabled, icon, width}}, tier = 1–5 / rarity (colour chip)}
function Build:row(spec)
	local f=new("Frame",{BackgroundColor3=R.ROW,Size=UDim2.new(1,-4,0,spec.height or 64),ZIndex=7})
	corner(f)
	outline(f)
	local x=14
	if spec.icon or spec.tier then
		local chip=new("Frame",{BackgroundColor3=R.PANEL,AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,10,.5,0),Size=UDim2.fromOffset(46,46),ZIndex=8},f)
		corner(chip,UDim.new(0,10))
		if spec.tier then R.card(chip,spec.tier) end
		if spec.icon then
			local img=R.icon(chip,spec.icon)
			img.AnchorPoint=Vector2.new(.5,.5)
			img.Position=UDim2.fromScale(.5,.5)
			img.Size=UDim2.fromScale(.8,.8)
			img.ZIndex=10
		end
		x=66
	end
	local right=0
	for i=#(spec.buttons or {}),1,-1 do
		local b=spec.buttons[i]
		local width=b.width or 140
		right+=width+8
		button(f,b.text,b.tone or "ember",b.fn,{enabled=b.enabled,icon=b.icon,size=UDim2.fromOffset(width,42),
			props={AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-(right-width)-10,.5,-2),ZIndex=9}})
	end
	label(f,spec.title or "",spec.sub and 21 or 20,spec.color,{Position=UDim2.new(0,x,0,if spec.sub then 7 else 0),Size=UDim2.new(1,-x-right-14,if spec.sub then 0 else 1,if spec.sub then 26 else 0),
		TextScaled=true,ZIndex=9})
	if spec.sub then
		local s=label(f,spec.sub,15,style.muted,{Position=UDim2.new(0,x,0,34),Size=UDim2.new(1,-x-right-14,0,22),TextScaled=true,ZIndex=9})
		new("UITextSizeConstraint",{MaxTextSize=16},s)
	end
	return self:place(f)
end
-- A bar of equal buttons
function Build:bar(list)
	local f=new("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,-4,0,48),ZIndex=7})
	for i,b in list do
		button(f,b.text,b.tone or "blue",b.fn,{enabled=b.enabled,icon=b.icon,size=UDim2.new(1/#list,-8,0,42),props={Position=UDim2.new((i-1)/#list,4,0,2),ZIndex=8}})
	end
	return self:place(f)
end
-- A-F1 pages (U1 / U4–U7 / U9–U12 / U16 / U19), built from the same helpers
local Pages=require(script.Parent:WaitForChild("Pages"))({new=new,corner=corner,outline=outline,label=label,button=button,R=R,style=style,T=T,E=E,
	Workshop=Workshop,Robots=Robots,Rules=Rules,SLOTS=Parts.SLOTS,SLOT_ICON=SLOT_ICON,percent=percent})
View.pages=Pages
local PAGE={roll="roll",sell="sell",egg="egg",robots="robots",robux="shop",shop="shop",bay="bay",bag="bay",upgrade="upgrade"}
-- Panel size per page (desktop; portrait is always 96% × 86%)
-- {width share, height share, max height px}: the workshop and the catcher board shrink to their content
local PAGE_SIZE={roll={.86,.84},sell={.56,.8},egg={.8,.8},robots={.86,.82},shop={.72,.76},bay={.8,.52,390},upgrade={.5,.44,370}}

function View:render()
	local mode,w=self.mode,self.data
	if not mode or not w then return end
	local portrait=workspace.CurrentCamera.ViewportSize.X<700
	self.panel.Size=if portrait then UDim2.fromScale(.96,.62) else UDim2.fromScale(.5,.74)
	self.panel.Position=if portrait then UDim2.fromScale(.02,.36) else UDim2.fromScale(.47,.16)
	for _,child in self.scroll:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	local b=setmetatable({view=self,order=0},Build)
	local titles={test="TEST",unlock="NEW PLANET!",upgrade="CATCHER",roll="ROLL UPGRADES",egg="HATCH",robots="ROBOTS",sell="RECYCLE",robux="SHOP",shop="SHOP",bay="WORKSHOP",bag="PARTS"}
	local subs={roll="More luck = better parts · ROLLS = pads per part",egg="Switch eggs with the arrows · coins only",sell="Sell your dupes, one of each part is kept",
		robots="Equipped robots add coins and luck",shop="Robux packs and passes",upgrade="Catch bonus, share and the PERFECT window",bay="Pick a part for each slot, then ASSEMBLE"}
	self.panelTitle.Text=titles[mode] or ""
	self.panelSub.Text=subs[mode] or subs[PAGE[mode] or ""] or ""
	self.panelSub.Position=UDim2.fromOffset(34+self.panelTitle.TextBounds.X,22)
	for _,child in self.body:GetChildren() do child:Destroy() end
	local chip=self.panel:FindFirstChild("HeaderCoins")
	if chip then chip:Destroy() end
	local page=PAGE[mode]
	self.scroll.Visible=page==nil
	self.body.Visible=page~=nil
	if page then
		local size=PAGE_SIZE[page]
		local screen=self.gui.AbsoluteSize.Y
		local height=math.min((if portrait then .86 else size[2])*screen,screen-PANEL_TOP-16,size[3] or math.huge)
		self.panel.AnchorPoint=Vector2.new(.5,0)
		self.panel.Position=UDim2.new(.5,0,0,PANEL_TOP)
		self.panel.Size=UDim2.new(if portrait then .96 else size[1],0,0,height)
		Pages[page](self,self.body,w,portrait,mode=="bay")
		self.panel.Visible=true
		return
	end
	self.panel.AnchorPoint=Vector2.zero
	if mode=="test" then
		b:note(("%s COINS · CATCHER L%d · FARTHEST %s"):format(T.n(self.coins.Value),w.level,self.maxDest>0 and T.planet(E.PLANETS[self.maxDest].key) or "-"),R.GOLD)
		b:note("TEST KITS · assembled and put on the pad")
		for _,pl in E.PLANETS do
			local kit=Workshop.testKits[pl.key]
			local perf=Rules.performance(kit)
			b:row({icon="planet",title=T.planet(pl.key),sub=("Δv %d · %s · %.1fs"):format(math.round(perf.dv),route(perf),perf.duration),
				buttons={{text="FLY",tone="blue",fn=function() self:command("testKit",pl.key) end,enabled=not self.busy,width=100}}})
		end
		local function choices(title,labels,callback,current)
			b:note(title)
			local list={}
			for i,l in labels do list[i]={text=l,tone=if i==current then "emerald" else "blue",fn=function() callback(i) end,enabled=i~=current and not self.busy} end
			b:bar(list)
		end
		local levels,luck,rolls={}, {}, {}
		for i in E.BRACKET do levels[i]="L"..i end
		for i,lv in E.LUCK do luck[i]=("%gx"):format(lv.mult) end
		for i,lv in E.ROLLS do rolls[i]=tostring(lv.pads) end
		choices("CATCHER",levels,function(i) self:command("testLevel",nil,i) end,w.level)
		choices("LUCK",luck,function(i) self:command("testLuck",nil,i) end,w.luckLv)
		choices("ROLLS",rolls,function(i) self:command("testRolls",nil,i) end,w.rollsLv)
		local coins={}
		for i,amount in Workshop.testCoins do coins[i]={text="+"..style.fmt(amount),tone="gold",fn=function() self:command("testCoins",nil,amount) end} end
		b:note("TEST COINS")
		b:bar(coins)
		b:bar({{text="KUN EVENT",tone="pink",fn=function() self:command("testEvent") end,enabled=not self.busy},{text="SHOP (TEST BUY)",tone="robux",fn=function() self:open("robux") end}})
	elseif mode=="unlock" then
		local jupiter=E.PLANETS[E.PLANET_INDEX.jupiter]
		b:row({icon="planet",title="JUPITER UNLOCKED!",color=R.GOLD,sub=("Fly past the Moon and Mars · %d coins per lap · more Δv = more laps (2-3)"):format(jupiter.base),height=74})
		b:bar({{text="BACK TO WORKSHOP",tone="blue",fn=function() self:open("bay") end}})
	end
	self.panel.Visible=true
end
function View:staging()
	local w=self.data
	local count=0
	for i,slot in Parts.SLOTS do
		if w.staged[slot] then count+=1 end
		AB.setDock(self.bay,i,w.staged[slot],self.color)
	end
	AB.setHolo(self.bay,w.staged,self.color)
	local _,reason=Workshop.preview(w.staged)
	AB.setStatus(self.bay,reason and "staging" or "ready",count)
end
-- Every built pad shows its offer (pads beyond the current offers stay idle until the next roll)
function View:offers()
	local w=self.data
	for i,slot in Parts.SLOTS do
		for k=1,4 do
			local pad=self.rollArea:FindFirstChild(if k==1 then "PartPad_"..i else "PartPad_"..i.."_"..k)
			if pad then
				local tier=w.offers[slot] and w.offers[slot][k]
				local mode=if tier and w.sold[slot][k] then "sold" elseif tier then "offer" else "idle"
				-- need = coins still missing (PartPad shows the card red with NEED + GET COINS, art U2)
				local price=tier and E.PRICE[slot][tier]
				local need=price and tier>1 and price>self.coins.Value and price-self.coins.Value or nil
				Parts.setState(pad,{mode=mode,tier=tier,price=price,name=tier and T.part(slot,tier),need=need},{homeColor=self.color})
			end
		end
	end
	-- The odds sign shows the odds for the current total luck (paid random items must publish their odds)
	if OddsBoard and self.oddsSign and self.ctx then OddsBoard.set(self.oddsSign,self.ctx.odds,self.ctx.luck) end
	-- S2 board: luck level and pads per part; past level 3 the next pad is the Robux pass (3 → 4)
	local board=RollBoard and self.rollArea:FindFirstChild("RollBoard")
	if board then
		local luck,nextLuck=E.LUCK[w.luckLv],E.LUCK[w.luckLv+1]
		local rolls,nextRolls=E.ROLLS[w.rollsLv],E.ROLLS[w.rollsLv+1]
		local extra=self.passes and self.passes.extraPad
		local pads=rolls.pads+(if extra then 1 else 0)
		local robux=nextRolls==nil and not extra
		-- need = coins still missing (red price + NEED · GET COINS on the board, like the world price cards)
		local coins=self.coins.Value
		local function need(cost) return cost and cost>coins and cost-coins or nil end
		RollBoard.set(board,{luck=luck.mult,luckNext=nextLuck and nextLuck.mult,luckPrice=luck.cost,luckNeed=need(luck.cost),luckLevel=w.luckLv,
			rolls=pads,rollsNext=if nextRolls then nextRolls.pads+(if extra then 1 else 0) elseif robux then pads+1 else nil,
			rollsPrice=if nextRolls then rolls.cost elseif robux then E.PASS_ROBUX.extraPad else nil,rollsRobux=robux,
			rollsNeed=if nextRolls then need(rolls.cost) else nil})
	end
end
function View:padsUnlocked(pads)
	-- Art F3 plays the floor-slide / pad-rise show inside PartPad.setRows
	if Parts.setRows then Parts.setRows(self.rollArea,pads,true) end
	sound.chord("unlock")
	self.tell(("ROLLS UPGRADED · %d PADS PER SLOT FROM THE NEXT ROLL"):format(pads))
end
function View:update(w,op,slot,reason,streak,best,maxDest,ctx,bots,index,passes)
	local prev=self.data
	self.passes=passes or self.passes
	local prevBots=self.bots
	self.bots=bots or self.bots
	local litBefore=self.indexView.data and table.clone(self.indexView.data.index.robots) or {}
	self.indexView:update(index,maxDest)
	self.data=w
	self.maxDest=maxDest or 0
	self.ctx=ctx or Workshop.context({workshop=w})
	self.busy=false
	local p=Workshop.preview(w.staged) or Rules.performance(w.pad or Rules.basic)
	-- Next planet beyond the farthest one reached, and how far the staged rocket gets towards it
	local target=E.PLANETS[math.max(self.maxDest,p.destIndex or 0)+1]
	self.progress.Text=if target then ("NEXT: %s  Δv %s / %s"):format(T.planet(target.key),T.n(p.dv or 0),T.n(target.dv)) else "ALL 6 PLANETS ✓"
	self.streakText.Text=("PERFECT STREAK %d · BEST %d"):format(streak,best)
	if op=="error" then self.tell(reason) self:render() self:controls() return end
	if op=="init" then
		-- Art S1: raise the pad rows the player has (PartPad.setRows exists once the stepped part area is in)
		if Parts.setRows then Parts.setRows(self.rollArea,self.ctx.pads) end
		self:staging()
		self:offers()
		JR.setUnlocked(w.jupiter and 1 or 0)
		if w.pad then
			local old=self.area:WaitForChild("PadRocket")
			local rebuilt=RK.build(w.pad,self.color,old:GetPivot(),self.area)
			old:Destroy()
			rebuilt.Name="PadRocket"
			local arms=self.area:WaitForChild("CatchArms")
			Arms.setPose(arms,Catch.fitClose(arms,rebuilt))
		end
		self.tell(self:hint())
	elseif op=="roll" then
		self.animating=true
		self:controls()
		sound.play("roll",self.rollPart)
		-- RollReveal (art) reveals the front row; back rows switch straight to their offers in self:offers()
		local front={}
		-- RollReveal.PILLAR_H only has tiers 1–3 until art F4: epic / legendary reveal as elite, then the pad shows the real tier
		for _,s in Parts.SLOTS do front[s]=w.offers[s] and math.min(w.offers[s][1],3) end
		local show=RR.prepare(self.rollArea,front,{homeColor=self.color})
		local start=os.clock()
		repeat
			show:runTo(math.min(1,(os.clock()-start)/1.2)*show.duration)
			Run.RenderStepped:Wait()
		until os.clock()-start>=1.2
		show:runTo(show.duration)
		show:cleanup()
		sound.chord("reveal")
		self:offers()
		self:staging()
		self.animating=false
		self:open("roll")
		self.tell(w.rolls==1 and "FREE GIFT · Large Fuel Tank is in your bag, put it in at the WORKSHOP" or "PARTS REVEALED")
	elseif op=="buy" then
		sound.play("buy")
		self.animating=true
		self:controls()
		local i,k=table.find(Parts.SLOTS,slot),self.lastBuy or 1
		local pad=self.rollArea:FindFirstChild(if k==1 then "PartPad_"..i else "PartPad_"..i.."_"..k)
		local root=Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root and pad then RR.buy(pad,root,{homeColor=self.color}) end
		self:offers()
		self.animating=false
		self.tell("BOUGHT · "..T.part(slot,w.offers[slot][k]).." is in your bag")
	elseif op=="testKit" then
		self:close()
		self:staging()
		JR.setUnlocked(w.jupiter and 1 or 0)
	elseif op=="testLevel" then
		self.tell(("TEST CATCHER L%d · %s"):format(w.level,T.CATCHER[w.level]))
	elseif op=="testLuck" or op=="upgradeLuck" then
		if op=="upgradeLuck" then sound.chord("unlock") end
		self:offers()
		self.tell(("TOTAL LUCK %gx · chances updated"):format(self.ctx.luck))
	elseif op=="sell" or op=="sellDuplicates" then
		sound.play("buy")
		self.tell(op=="sell" and "SOLD" or "DUPES SOLD")
	elseif op=="hatch" then
		-- U6 result overlay (art F5 egg-opening show plugs in before it); new kinds get a red dot on ROBOTS
		sound.chord("unlock")
		local old={}
		for _,r in prevBots and prevBots.robots or {} do old[r.uid]=true end
		local got={}
		for _,r in self.bots.robots do if not old[r.uid] then table.insert(got,r) end end
		self.newRobots=self.newRobots or {}
		for _,r in got do if not litBefore[r.id] then self.newRobots[r.id]=true end end
		if #got>0 then Pages.hatch(self,got,litBefore) end
	elseif op=="claimIndex" then
		sound.chord("unlock")
		local bonus=index and index.bonus
		self.tell(bonus and ("INDEX BONUS +%s COINS%s"):format(percent(bonus.coin),bonus.luck>0 and (" · +%gx LUCK"):format(bonus.luck) or "") or "CLAIMED")
	elseif op=="equip" or op=="unequip" or op=="equipBest" then
		sound.play("buy")
	elseif op=="skipEgg" then
		self:close()
		self.tell(self:hint())
	elseif op=="testCoins" then
		self.tell("TEST COINS ADDED")
	elseif op=="grant" then
		sound.chord("claim")
		self.tell("THANK YOU! PURCHASE ADDED")
	elseif op=="passes" then
		self.tell("PASSES UPDATED")
	elseif op=="testEvent" then
		self.tell("TEST · KUN ARRIVES IN 5s · LAUNCH NOW!")
	elseif op=="dismissHint" then
		self.tell(self:hint())
	elseif op=="assemble" then
		self:close()
	elseif op=="stage" then
		self.tell(self:hint())
		self:staging()
		if w.jupiter and prev and not prev.jupiter then
			self.animating=true
			self.panel.Visible=false
			self:controls()
			self.tell("JUPITER IN RANGE!")
			task.wait(1)
			sound.chord("unlock")
			JR.play({camera=true})
			self.animating=false
			self:open("unlock")
		end
	elseif op=="upgrade" then sound.chord("unlock") self.tell(("CATCHER UPGRADED TO L%d"):format(w.level))
	end
	self:dots()
	if op~="init" and op~="error" then self:offers() end -- odds sign, price cards and the Roll board follow every snapshot
	self:render()
	self:controls()
end
-- U14 red dots: index entries lit since joining (not seen yet), robot kinds hatched since the bag was last opened
function View:dots()
	local n=self.indexView:unseen()
	R.reddot(self.tiles.INDEX,if n>0 then n else false)
	local k=0
	for _ in self.newRobots or {} do k+=1 end
	R.reddot(self.tiles.ROBOTS,if k>0 then k else false)
end
-- U19: a new planet was reached (FirstFlight calls this after the receipt is claimed)
function View:unlock(key)
	local index=E.PLANET_INDEX[key]
	if not index then return end
	sound.chord("unlock")
	Pages.unlock(self.gui,key,Pages.unlockText(index))
end
return View
