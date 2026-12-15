--[[
	WorkshopView · 家园面板和 HUD 接线（StarterPlayer.StarterPlayerScripts.WorkshopView，逻辑会话）
	12-01：外观改用 UIStyle.R（A-F1 定稿：夜空面板 + 粗黑描边 + 胶囊按钮），文字改英文（logic.Text）。
	面板：组装舱 / 背包（U11）、Roll 升级 + 部件（U1 / U2 / U3）、支架（U12）、开蛋（U5）、机器人（U7）、回收站（U4）、商店（U9 / U10）、测试。
	HUD：左侧入口栏（U14）、增益图标（U18）、引导 / 提示气泡 + 箭头（U20）、下一站进度。
]]
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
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
local Gate=require(shared.OrbitGate)
local RK=require(shared.RocketKit)
-- D stage (12-12): fusion furnace show and the FUSED popup (art FuseFX / SetUI / BuildLib); a missing module is skipped
local function optional(name) local m=shared:FindFirstChild(name) if not m then return nil end local ok,r=pcall(require,m) return ok and r or nil end
local FuseFX,SetUI,BL=optional("FuseFX"),optional("SetUI"),optional("BuildLib")
local IR=optional("IndexRocket") -- D4: set cards in the CHOOSE A SET popup
local Index=require(shared.logic.Index)
local Catch=require(shared.CatchShow)
local Notice=require(script.Parent:WaitForChild("Notice")) -- 12-07: top notices (capsule + gold banner)
local GuideArrows=require(shared.GuideArrows) -- W2 (12-07, art feat/tutorial-arrows): V arrows on the ground from the player to the target
-- U3 odds board (art module, five tiers); the sign keeps its old text until it exists
local OddsBoard=shared:FindFirstChild("OddsBoard") and require(shared.OddsBoard)
-- S2 Roll upgrade board beside the Roll button (art module; the board shows its defaults until it exists)
local RollBoard=shared:FindFirstChild("RollBoard") and require(shared.RollBoard)
local PlanetFX=shared:FindFirstChild("PlanetFX") and require(shared.PlanetFX)
-- Art F1: unlock show for Mars / Saturn / Uranus / Neptune (Jupiter keeps JupiterReveal)
local PR=shared:FindFirstChild("PlanetReveal") and require(shared.PlanetReveal)
-- F12 catcher upgrade effect (art, 12-02): play(area, level) waits for CatchArms.Level, ~2 s, cleans itself up
local CatchUpgrade=shared:FindFirstChild("CatchUpgrade") and require(shared.CatchUpgrade)
-- F5 egg-opening show (art, 12-02): play({stand, egg, robots, onReveal}) blocks ~4.4 s (1) / 5.3 s (3) and takes the camera
local EggShow=shared:FindFirstChild("EggShow") and require(shared.EggShow)
-- 12-03: art F8 sell show (optional)
local SellShow=shared:FindFirstChild("SellShow") and require(shared.SellShow)

local View={}
-- 12-13 one item per pad: "SHINY MARS NOSE" (set piece names on the pads, prompts and tells)
local function setPieceName(set,slot,shiny)
	return ("%s%s %s"):format(({"","SHINY ","SUPER SHINY "})[(shiny or 0)+1] or "",string.upper(T.planet(set)),T.SLOT[slot] or string.upper(slot))
end
View.__index=View
local style=require(shared.UIStyle)
local R=style.R
local sound=require(shared.SoundBank)
-- Part icons: R.ICONS.nose / tank / engine / fins once the art uploads them, the rocket until then
local SLOT_ICON={}
for _,slot in {"nose","tank","engine","fins"} do SLOT_ICON[slot]=if R.ICONS and R.ICONS[slot] then slot else "rocket" end
-- Full panels start under the coin counter and the boost icons (U13 / U18) so they never overlap
local PANEL_TOP=152
local ROLL_CLOSE=4 -- 12-08: at the pads, the ROLL prompt only shows this close to the button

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
-- 12-04 (spec 3.3): on touch screens a button gets an invisible TouchPad so its tap area is at least 44 × 44 screen px (the
-- panel's PhoneScale shrinks small buttons below that); the pad runs the same fn and hides when the button is big enough
local UIS=game:GetService("UserInputService")
local TOUCH=44
local function scaleOf(inst)
	local s=1
	while inst do
		local u=inst:FindFirstChildWhichIsA("UIScale")
		if u then s*=u.Scale end
		inst=inst.Parent
	end
	return s
end
local function addPad(b,fn)
	local pad=new("TextButton",{Name="TouchPad",Text="",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		ZIndex=b.ZIndex+10},b)
	local function fit()
		local s,a=scaleOf(b),b.AbsoluteSize
		local dx,dy=math.max(0,TOUCH-a.X),math.max(0,TOUCH-a.Y)
		pad.Visible=a.X>0 and (dx>0 or dy>0)
		pad.Size=UDim2.new(1,math.ceil(dx/s),1,math.ceil(dy/s))
	end
	fit()
	b:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	pad.Activated:Connect(fn)
	-- the pad takes the touch, so it plays the button's own press feedback (UIStyle R.button: its UIScale to 0.94, Back out to 1)
	local press=b:FindFirstChildOfClass("UIScale")
	if press then
		local function touch(i) return i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 end
		pad.InputBegan:Connect(function(i) if touch(i) then Tween:Create(press,TweenInfo.new(.08,Enum.EasingStyle.Quad),{Scale=.94}):Play() end end)
		pad.InputEnded:Connect(function(i) if touch(i) then Tween:Create(press,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play() end end)
	end
end
local function tap(b,fn)
	b.Activated:Connect(fn)
	if UIS.TouchEnabled then addPad(b,fn) return end
	-- a laptop that is touched later (LastInputTypeChanged) or a device that turns touch on later (TouchEnabled, the
	-- Studio device emulator only fires this one): the pad is added then, buttons built once (panel close X) included
	local cs,done={},false
	local function stop() for _,c in cs do c:Disconnect() end end
	local function arm()
		if done then return end
		done=true
		stop()
		if b.Parent then addPad(b,fn) end
	end
	cs[1]=UIS.LastInputTypeChanged:Connect(function(t) if t==Enum.UserInputType.Touch then arm() end end)
	cs[2]=UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(function() if UIS.TouchEnabled then arm() end end)
	b.Destroying:Connect(stop)
end
-- A Roblox-style pill button; fn runs only while enabled
local function button(parent,text,tone,fn,opts)
	opts=opts or {}
	local b=new("TextButton",{Text=text,Size=opts.size or UDim2.fromOffset(150,44),ZIndex=(if parent:IsA("GuiObject") then parent.ZIndex else 1)+1},parent)
	if opts.props then for k,v in opts.props do b[k]=v end end
	local ctl=R.button(b,opts.enabled==false and "slate" or tone,{icon=opts.icon,maxText=opts.maxText or 24})
	if fn and opts.enabled~=false then tap(b,fn) end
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
	self.tab="all" -- BUILD ROCKET tab (ALL / NOSE / TANK / ENGINE / FINS)
	self.rollArea=self.home:WaitForChild("RollArea")
	self.rollPart=self.rollArea:WaitForChild("RollButton"):WaitForChild("Button")
	self.upPart=self.area:WaitForChild("FrameBoard"):WaitForChild("UpgradeButton")
	self.rollPrompt=self.prompt(self.rollPart,"FREE ROLL")
	self.rollPrompt.MaxActivationDistance=13
	-- 12-03: both upgrade boards are bought by clicking the price capsule (art hit parts with a ClickDetector; maxed = distance 0).
	-- Roll board: LuckButton / RollsButton (past level 3 the pads capsule is the Robux pad pass); Catcher board: UpgradeButton.
	-- Can't afford → the matching page opens (red NEED x + GET COINS), same as the old prompts' page.
	local rollBoard=self.rollArea:WaitForChild("RollBoard",10)
	self.boardPart=rollBoard and rollBoard:WaitForChild("Board",10)
	local function click(part,fn)
		local cd=part and part:WaitForChild("ClickDetector",10)
		if cd then cd.MouseClick:Connect(function(who) if who==Players.LocalPlayer then fn() end end) end
	end
	click(self.upPart,function() self:boardBuy("upgrade") end)
	if rollBoard then
		click(rollBoard:WaitForChild("LuckButton",10),function() self:boardBuy("upgradeLuck") end)
		click(rollBoard:WaitForChild("RollsButton",10),function() self:boardBuy("upgradeRolls") end)
	end
	-- L7 (12-04): other homes' boards (other players, empty and NPC homes) only answer their owner, so no hand cursor
	-- on them here. Local only; the server's distance changes for that home are pushed back to 0.
	local function mute(cd)
		if not cd:IsA("ClickDetector") or cd:IsDescendantOf(self.home) then return end
		cd.MaxActivationDistance=0
		cd:GetPropertyChangedSignal("MaxActivationDistance"):Connect(function()
			if cd.MaxActivationDistance~=0 then cd.MaxActivationDistance=0 end
		end)
	end
	for _,d in self.home.Parent:GetDescendants() do mute(d) end
	self.home.Parent.DescendantAdded:Connect(mute)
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
	self.sellPrompt=shop("sell","SELL","sell") -- 12-08 (user): the recycle shop is the SELL shop
	-- 12-03: art F11 PotionAura shows the potion timer under the coin counter, so the U18 potion icon stays hidden then
	self.potionAura=script.Parent:FindFirstChild("PotionAura")~=nil
	self.eggPrompt,self.eggPart=shop("eggs","HATCH","egg")
	self.giftPrompt=shop("gift","SHOP","shop")
	-- D stage: the fusion furnace (art B26: Home_k.FuseStation, not in ShopSlots). Its prompt is short (9) because the BUILD
	-- ROCKET turntable 20.2 studs away reaches 22 and would take the E otherwise (总控 12-12)
	task.spawn(function()
		local station=self.home:WaitForChild("FuseStation",30)
		local at=station and station:WaitForChild("Base",10) and station:FindFirstChild("ShopPrompt",true)
		if not at then return end
		self.fuseStation=station
		self.fusePrompt=self.prompt(at,"FUSE")
		self.fusePrompt.MaxActivationDistance=9
		self.fusePrompt.Triggered:Connect(function() self:open("fuse") end)
		-- the furnace may already be there while new() is still building the HUD: refresh only once the first snapshot is in
		if self.data and self.tiles then
			self:fuseProduct()
			self:controls()
		end
	end)
	self.oddsSign=self.rollArea:FindFirstChild("OddsSign")
	self.rollPrompt.Triggered:Connect(function() self:command("roll") end)
	-- U14 entry bar (left middle)
	self.tiles={}
	local index=require(script.Parent:WaitForChild("IndexView"))
	self.indexView=index.new(self)
	-- 12-08 star map: the STAR MAP card (top left, under the Roblox buttons) replaces the NEXT: planet line
	self.starMap=require(script.Parent:WaitForChild("StarMap")).new(self)
	for i,t in {{"INDEX","blue","book",function() self:close() self.starMap:close() self.indexView:toggle() end},{"ROBOTS","orange","bot",function() self:open("robots") end},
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
	-- 12-13 (producer, HUD layout v0.3 A, art U-H1): short screens (height < 520, phones in landscape) put the tiles at the
	-- top left, 40 px every 46 px from y 14 (A06 bottom edge y 192), 6 from the left; the label (12 px) and the red dot
	-- scale with the tile. Boosts go under NEIGHBORS: 34 px icons from y 100 on short screens, y 116 on desktop (NEIGHBORS
	-- moved under the coins). Desktop tiles unchanged.
	local function placeHud()
		local short=self.gui.AbsoluteSize.Y<520
		for i,name in {"INDEX","ROBOTS","PARTS","SHOP"} do
			local b=self.tiles[name]
			if short then
				b.AnchorPoint,b.Position,b.Size=Vector2.zero,UDim2.fromOffset(6,14+(i-1)*46),UDim2.fromOffset(40,40)
			else
				b.AnchorPoint,b.Position,b.Size=Vector2.new(0,.5),UDim2.new(0,14,.36,(i-1)*100),UDim2.fromOffset(74,74)
			end
		end
		local icon=if short then 34 else 44
		self.boosts.Position=UDim2.new(1,-14,0,if short then 100 else 116)
		self.boosts.Size=UDim2.fromOffset(200,if short then icon else 48)
		for _,b in self.boostIcons do b.frame.Size=UDim2.fromOffset(icon,icon) end
	end
	self.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeHud)
	placeHud()
	-- Panel (one frame, the content is rebuilt per mode)
	self.panel=new("Frame",{Name="WorkshopPanel",Visible=false,ZIndex=5},self.gui)
	local p=R.panel(self.panel,"",{})
	self.panelTitle=p.title
	self.panelSub=label(self.panel,"",15,style.muted,{Name="Subtitle",Size=UDim2.new(.6,0,0,18),TextWrapped=false,ZIndex=7})
	self.body=new("Frame",{Name="Body",Position=UDim2.fromOffset(16,62),Size=UDim2.new(1,-32,1,-78),BackgroundTransparency=1,Visible=false,ZIndex=6},self.panel)
	tap(p.close,function() self:close() self.tell(self:hint()) end)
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
	Run.RenderStepped:Connect(function(dt)
		if os.clock()>=nextCheck then
			nextCheck=os.clock()+.12
			self:controls()
		end
		if self.arrow.Enabled then
			-- 12-08 (user): one fixed placement at any distance, the one the E prompt needs: anchored on the target itself (the
			-- prompt's anchor) and one full bubble height above it in screen space, so the ▼ tip ends ~40 px over the prompt's top
			-- edge whether the player is far or next to it (no more low-when-far / lift-when-near). Small bob only.
			self.arrow.StudsOffsetWorldSpace=Vector3.zero
			self.arrow.SizeOffset=Vector2.new(0,1+.06*math.sin(os.clock()*4))
		end
	end)
	self.coins.Changed:Connect(function()
		if self.data then self:offers() end -- world price cards turn red / back when the balance changes
		if self.mode then self:render() end
	end)
	-- a guide sentence written to the status line while the bubble is up is cleared at once (see quietStatus)
	local status=self.gui:FindFirstChild("Status",true)
	if status then status:GetPropertyChangedSignal("Text"):Connect(function() self:quietStatus() end) end
	if SetUI then self:setChipBuild() end
	self:controls()
	return self
end
-- 12-07 (user): while the guide bubble is up it is the only place the guide is written; the status line at the top drops guide
-- sentences (it keeps event lines such as BOUGHT / NEED x COINS). GUIDE_LINE = every guide / hint sentence the status line can get.
local GUIDE_LINE={}
for _,list in {T.GUIDE,T.HINT} do for _,line in list do GUIDE_LINE[line]=true end end
for _,line in {"Large Fuel Tank is in · BUILD ROCKET, then go to the LAUNCH PAD","FREE GIFT · Large Fuel Tank is in your bag, put it in at BUILD ROCKET",
	"Go to BUILD ROCKET and press E to build","Go back to the LAUNCH PAD",
	"Go back to the LAUNCH PAD and press E"} do GUIDE_LINE[line]=true end
function View:quietStatus()
	local status=self.gui:FindFirstChild("Status",true)
	if not (status and self.arrow.Enabled) then return end
	local text=status.Text
	if GUIDE_LINE[text] then status.Text="" return end
	-- 12-08 (user): a line ending in a guide sentence ("COINS ADDED · <guide>") keeps only its own part
	for line in GUIDE_LINE do
		local tail=" · "..line
		if #text>#tail and text:sub(-#tail)==tail then status.Text=text:sub(1,-#tail-1) return end
	end
end
function View:hint()
	if self.data and self.data.guide=="tank" and self.data.staged.tank==2 then return "Large Fuel Tank is in · BUILD ROCKET, then go to the LAUNCH PAD" end
	return self.data and T.GUIDE[self.data.guide] or "Loading..."
end
function View:controls()
	local w=self.data
	local idle=w and self.idle() and not self.busy and not self.mode and not self.animating
	local free=idle and self.flights.Value>0
	for _,t in self.tiles do t.Visible=free==true end
	if not free and self.indexView.open and not self.busy then self.indexView:close() end
	if not free and self.starMap.open and not self.busy then self.starMap:close() end
	-- 12-04: the status line shows through the see-through panels, so it hides while a panel or the index is open
	local status=self.gui:FindFirstChild("Status",true)
	if status then status.Visible=not self.mode and not self.indexView.open and not self.starMap.open end
	-- 12-04 (L2 phone fit): the touch thumbstick and jump button sit over the panels' bottom-right buttons, so they hide while a panel is open
	game:GetService("UserInputService").ModalEnabled=self.mode~=nil or self.indexView.open==true or self.starMap.open==true
	self.starMap:controls(free)
	if self.testButton then self.testButton.Visible=idle==true and not self.gui.Action.Visible end
	-- U18: the potion shows its minutes left; passes show while owned
	local potion=self.ctx and self.ctx.potionUntil and self.ctx.potionUntil-os.time()
	self.boostIcons.potion.frame.Visible=potion~=nil and potion>0 and not self.potionAura
	if potion and potion>0 then self.boostIcons.potion.text.Text=("%d:%02d"):format(potion//60,potion%60) end
	self.boostIcons.money2.frame.Visible=self.passes~=nil and self.passes.money2==true
	self.boostIcons.luck2.frame.Visible=self.passes~=nil and self.passes.luck2==true
	self.assemblePrompt.ActionText="BUILD ROCKET"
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
	-- 12-08 (user): E at the front pad row kept rolling instead of buying (the ROLL button is 11 studs in front of row 1 and its
	-- prompt reaches 13; once a pad is bought its prompt goes and the next E rolled). Standing at the pads (within a pad prompt's
	-- reach of any pad, bought or not) the ROLL prompt only shows right at the button (ROLL_CLOSE studs).
	local atPads=false
	for p,at in self.padPrompts do
		local cap=p.Parent
		if root and cap and (root.Position-cap.Position).Magnitude<=p.MaxActivationDistance then atPads=true end
	end
	local rollNear=root and (root.Position-self.rollPart.Position).Magnitude<=ROLL_CLOSE
	consider(self.rollPrompt,free and (not atPads or rollNear))
	-- D4: the set chip shows in the Roll area (at the pads, or within the FREE ROLL prompt's reach) once a planet set is open.
	-- Not tied to busy (it would slide out and back on every roll); leaving the Roll area also closes the popup.
	if self.chip then
		local inRoll=root~=nil and (atPads or (root.Position-self.rollPart.Position).Magnitude<=self.rollPrompt.MaxActivationDistance)
		local calm=w~=nil and self.idle() and not self.mode and self.flights.Value>0 and not self.indexView.open and not self.starMap.open
		self:setChipShow(calm==true and (self.chipOpen or 0)>0 and inRoll)
		if self.setPopup.frame.Visible and not inRoll then self.setPopup:show(false) end
	end
	consider(self.sellPrompt,free)
	consider(self.eggPrompt,free)
	consider(self.giftPrompt,free)
	if self.fusePrompt then consider(self.fusePrompt,free) end
	for p,at in self.padPrompts do
		-- 12-13 one item per pad: the pad sells its part, or the set piece that took the part's place
		local kind,what,sh
		if w and w.offers[at.slot] then kind,what,sh=Workshop.padItem(w,at.slot,at.k) end
		local offer=free and kind~=nil and (kind=="set" or what>1) and not w.sold[at.slot][at.k]
		consider(p,offer)
		if offer then
			-- planet sets stage B: shiny offers say so and cost more (same text as the pad card)
			if kind=="set" then p.ActionText=("%s · %s"):format(setPieceName(what,at.slot,sh),T.n(Workshop.skinPrice(what,sh)))
			else p.ActionText=("%s%s · %s"):format(({"","SHINY ","SUPER SHINY "})[sh+1] or "",T.part(at.slot,what),T.n(Workshop.partPrice(at.slot,what,sh))) end
		end
	end
	for _,p in {self.assemblePrompt,self.padPrompt,self.rollPrompt,self.sellPrompt,self.eggPrompt,self.giftPrompt,self.fusePrompt} do p.Enabled=p==nearest end
	for p in self.padPrompts do p.Enabled=p==nearest end
	local target,text
	if idle then
		if w.guide=="assembly" or w.guide=="tank" then target=self.bay.Turntable
		elseif w.guide=="launch" or w.guide=="second" then target=self.pad
		elseif w.guide=="roll" then target=self.rollPart
		elseif w.guide=="egg" then target=self.eggPart end
		text=target and T.GUIDE[w.guide]
	end
	local hint=free and not target and Workshop.hint({workshop=w,coins=self.coins.Value,maxDest=self.maxDest})
	self.hintKey=hint and hint.key
	self.hintClose.Visible=hint~=nil and hint~=false
	if hint then
		text=T.HINT[hint.key]
		target=if hint.target=="upgrade" then self.upPart else self.boardPart or self.rollPart
	end
	if text then self.arrowText.Text=text end
	self.arrow.Adornee=target
	self.arrow.Enabled=target~=nil
	self:quietStatus()
	-- W2: the same target gets the arrow trail (guide steps assembly / tank / launch / second / egg / roll and the T13 coin hints);
	-- nil while a panel is open, in flight or during a show (not idle), and once the guide is done with no hint left
	-- the shop stands (egg / sell) are Attachments (ShopPrompt): GuideArrows takes a BasePart / Model / Vector3, so pass its world position
	GuideArrows.setTarget(if target and target:IsA("Attachment") then target.WorldPosition else target)
end
-- 12-03: click on an upgrade board's price capsule (upgrade / upgradeLuck / upgradeRolls)
function View:boardBuy(op)
	local w=self.data
	if not w or self.busy or self.mode or self.animating or not self.idle() or self.flights.Value<=0 then return end
	local cost
	if op=="upgrade" then
		if not E.BRACKET[w.level+1] then return end
		cost=E.BRACKET[w.level].cost
	elseif op=="upgradeLuck" then
		if not E.LUCK[w.luckLv+1] then return end
		local lock=Workshop.tierLocks(self.maxDest,self.maxDest)[3]
		if lock then self.tell(T.LUCK_LOCKED:format(lock),"event") return end
		cost=E.LUCK[w.luckLv].cost
	else
		if not E.ROLLS[w.rollsLv+1] then
			if not (self.passes and self.passes.extraPad) then self.robux("pass","extraPad") end
			return
		end
		cost=E.ROLLS[w.rollsLv].cost
	end
	if cost and self.coins.Value<cost then
		self.tell(("NEED %s MORE COINS"):format(T.n(cost-self.coins.Value)),"event")
		self:open(if op=="upgrade" then "upgrade" else "roll")
		return
	end
	self:command(op)
end
-- 12-03: the HUD coin counter keeps the old number from the sell command until the F8 show has flown the coins in
function View:holdCoins(on)
	if self.balance then self.balance:SetAttribute("CoinHold",if on then true else nil) end
	if not on then self:slide(false) end -- L3: the recycle panel comes back when the coins have landed (or on error / timeout)
	if on then
		self.holdSerial=(self.holdSerial or 0)+1
		local serial=self.holdSerial
		task.delay(8,function() if self.holdSerial==serial then self:holdCoins(false) end end) -- safety
	end
end
-- F8 (art SellShow): parts sold = bag drop between the two snapshots, coloured by tier; coins = their sell price
function View:sellShow(prev,w,op)
	local items,coins={},0
	for key,n in prev and prev.bag or {} do
		local part,t=string.match(key,"^(%a+)_(%d)$")
		t=tonumber(t)
		local gone=n-(w.bag[key] or 0)
		if part and t and gone>0 then
			table.insert(items,{color=R.TIER[t] and R.TIER[t][1] or R.GOLD,count=gone})
			coins+=gone*Workshop.sellPrice(part,t)
		end
	end
	local shop=self.sellPrompt and self.sellPrompt.Parent
	while shop and shop.Parent~=self.home.ShopSlots do shop=shop.Parent end
	if not (SellShow and shop and #items>0) then
		sound.play("buy")
		if coins>0 then self.tell(("+%s COINS"):format(T.n(coins)),"event") end
		self:holdCoins(false)
		return
	end
	task.spawn(function()
		local ok,err=pcall(SellShow.play,{shop=shop,items=items,coins=coins,counter=self.balance,all=op=="sellDuplicates",gui=self.gui})
		-- the show floats its own green +N by the counter (art A3); the status line only reports it when the show failed
		if not ok then warn("SellShow",err) self.tell(("+%s COINS"):format(T.n(coins)),"event") end
		self:holdCoins(false)
	end)
end
-- L3 (12-04): the recycle panel slides off to the left while the F8 sell show plays at the shop and comes back with the updated
-- list when the show ends (its length is the art's SellShow); no clicks while it moves or is away
function View:offscreen()
	local home=self.panelHome or self.panel.Position
	return UDim2.new(-1,-40,home.Y.Scale,home.Y.Offset) -- a screen width to the left: off screen for any anchor
end
function View:slide(out)
	if (self.slidOut or false)==out then return end
	self.slidOut=out
	self.panel.Interactable=false
	local tw=Tween:Create(self.panel,TweenInfo.new(.25,Enum.EasingStyle.Quad,if out then Enum.EasingDirection.In else Enum.EasingDirection.Out),
		{Position=if out then self:offscreen() else self.panelHome or self.panel.Position})
	tw:Play()
	if not out then tw.Completed:Once(function() if not self.slidOut then self.panel.Interactable=true end end) end
end
-- 12-04 (art A1): the server rebuilds the catcher at Pose 0 when its level changes; once the new model has replicated, close it
-- onto the rocket on the pad (CatchShow.fitClose: narrow rockets close past 0 so the claws touch)
function View:fitArms(level)
	local model=math.min(level,#Arms.LEVELS)
	task.spawn(function()
		for _=1,30 do
			local arms=self.area:FindFirstChild("CatchArms")
			local rocket=self.area:FindFirstChild("PadRocket")
			if arms and rocket and arms:GetAttribute("Level")==model then
				task.wait(.1) -- parts finish replicating
				Arms.setPose(arms,Catch.fitClose(arms,rocket))
				return
			end
			task.wait(.1)
		end
	end)
end
-- 12-09 (user): after AssemblyShow the new rocket stands on the pad with its solar wings open and the catcher stopped against
-- them (claws held wide apart). Fold the wings (CatchShow.FOLD, like a catch) and close the arms onto the body (0.3 s).
-- Yields about half a second; nothing happens for a rocket without wings or with them already folded.
function View:foldOnPad()
	local rocket=self.area:FindFirstChild("PadRocket")
	local arms=self.area:FindFirstChild("CatchArms")
	if not (rocket and arms and RK.setWings and RK.hasWings(rocket)) or RK.wingsFolded(rocket) then return end
	RK.setWings(rocket,true,Catch.FOLD)
	task.wait(Catch.FOLD+.05)
	local from=arms:GetAttribute("Pose") or 0
	local to=Catch.fitClose(arms,rocket)
	local t0=os.clock()
	while rocket.Parent and arms.Parent do
		local u=math.min(1,(os.clock()-t0)/.3)
		Arms.setPose(arms,from+(to-from)*u*u*(3-2*u))
		if u>=1 then break end
		Run.RenderStepped:Wait()
	end
end
--[[ D stage (12-12): fusion. Keys are Workshop fuse keys / results: "tank_4" / "tank_4_1" (part), "nose_mars_0" (set piece) ]]
local function pieceOf(key)
	local slot,mid,lv=string.match(key or "","^(%a+)_(%w+)_(%d)$")
	if not slot then slot,mid=string.match(key or "","^(%a+)_(%d)$") lv="0" end
	if not slot then return nil end
	local tier=tonumber(mid)
	return slot,tier,if tier then nil else mid,tonumber(lv)
end
local function pieceName(key)
	local slot,tier,set=pieceOf(key)
	if not slot then return "" end
	return string.upper(if tier then T.part(slot,tier) else T.planet(set).." "..T.SLOT[slot])
end
View.fusePieceName=pieceName
-- A loose model of the piece (RocketKit.part; set pieces over the bay's part of that slot). shiny = apply its shiny level
function View:pieceModel(key,shiny)
	local slot,tier,set,lv=pieceOf(key)
	if not slot then return nil end
	local ok,m=pcall(RK.part,slot,tier or math.max(2,self.data and self.data.staged[slot] or 3),self.color,set)
	if not ok or not m then return nil end
	if shiny and lv>0 and BL and BL.applyShiny then pcall(BL.applyShiny,m,lv) end
	return m
end
-- The gold piece floating in the furnace = what the first FUSE row would make (FuseFX.setProduct, key = no flicker)
function View:fuseProduct()
	if not (FuseFX and self.fuseStation and self.data) then return end
	local r=Workshop.fusable(self.data,0)[1]
	local src=r and Workshop.fuseSource(r.key)
	local key=if src then src.out else "none"
	if key==self.fuseKey then return end
	self.fuseKey=key
	pcall(FuseFX.setProduct,self.fuseStation,src and self:pieceModel(src.out,false),{key=key,shiny=src and src.shiny+1 or 0})
end
-- A fuse went through (w.fused = the new piece): furnace show (1.2 s), then the FUSED popup with OK / EQUIP
function View:fuseShow(w)
	local out=w.fused
	local slot,tier,set,lv=pieceOf(out)
	if not slot then return end
	local srcKey=if lv==1 then (if tier then slot.."_"..tier else slot.."_"..set.."_0") else (if tier then slot.."_"..tier.."_1" else slot.."_"..set.."_1")
	local one=self:pieceModel(srcKey,true)
	local inputs={}
	if one then for i=1,E.SHINY.merge do inputs[i]=one end end
	if FuseFX and self.fuseStation then
		self.fuseKey=out -- the show leaves the result floating; the next row (if any) comes after it (FuseFX queues setProduct)
		local ok=pcall(FuseFX.play,self.fuseStation,{inputs=inputs,result=self:pieceModel(out,true),shiny=lv,guiParent=self.gui.Parent})
		if not ok then self.fuseKey=nil end
	else
		sound.chord("claim")
	end
	task.delay(3,function() if one then one:Destroy() end end) -- FuseFX only clones the inputs
	task.delay(if FuseFX then 1.25 else 0,function() self:fusePopup(out) end)
end
function View:fusePopup(out)
	if not SetUI then self.tell(pieceName(out).." FUSED!","event") return end
	if not self.fuseResult then
		-- the popup is laid out at 420 × 400 (1920 × 1080); a holder with a UIScale shrinks it on short screens
		local holder=new("Frame",{Name="FuseResultHolder",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
			Size=UDim2.fromOffset(420,400),ZIndex=40},self.gui)
		self.fuseScale=new("UIScale",{},holder)
		local ctl=SetUI.fuseResult(holder)
		ctl.frame.Position=UDim2.fromScale(.5,.5)
		ctl.onOk=function() ctl:hide() end
		ctl.onEquip=function()
			ctl:hide()
			if self.data and self.data.fused then self:command("equipFused",self.data.fused) end
		end
		self.fuseResult=ctl
	end
	self.fuseScale.Scale=math.min(1,(self.gui.AbsoluteSize.Y-24)/400)
	local equip=self.fuseResult.frame:FindFirstChild("Equip",true)
	if equip then equip.Visible=E.FUSE_EQUIP==true end -- 制作人选 b：E.FUSE_EQUIP = false 就只剩 OK
	local slot,_,_,lv=pieceOf(out)
	self.fuseResult:show({slot=slot,name=(if lv==2 then "SUPER SHINY " else "SHINY ")..pieceName(out),variant=if lv==2 then "super" else "shiny"})
end
-- D4 (12-13, U-G2): set chip + CHOOSE A SET popup (art SetUI.chip / setPopup, laid out at 1920 × 1080). Each sits in a
-- full-screen layer whose UIScale shrinks it on small screens (layer size 1/s, so it still covers the screen).
local function scaledLayer(gui,name,z,base)
	local f=new("Frame",{Name=name,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),ZIndex=z},gui)
	local sc=new("UIScale",{},f)
	local function fit()
		local s=math.clamp(math.min(gui.AbsoluteSize.X/base.X,gui.AbsoluteSize.Y/base.Y),.4,1)
		sc.Scale=s
		f.Size=UDim2.fromScale(1/s,1/s)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return f
end
-- still rocket of a whole planet set (body tier = the set's grade, 2–5), like the index cards
local function setEq(set)
	local k=math.clamp(tonumber(E.SETS[set].grade) or 5,2,5)
	return {nose=k,tank=k,engine=k,fins=k,skin={nose=set,tank=set,engine=set,fins=set}}
end
-- 12-13 (producer: "chasing 按钮需要居中", HUD layout v0.3 A): on short screens (height < 520) the chip leaves the scaled
-- layer: centred, CHIP_BOTTOM px above the bottom, a fixed CHIP_SHORT (320 × 44 since 12-15). The fixed-pixel chip itself is the art's
-- (SetUI.chip): the layer carries the size in its "ChipFixed" attribute (Vector2; nil on desktop), and once SetUI says it
-- builds that (SetUI.CHIP_FIXED = true) the layer stops scaling. Until then the 440 × 76 chip is scaled down to CHIP_SHORT wide.
-- self.chipRest = the chip's resting Y offset in the layer (bottom-anchored), used by setChipShow.
local CHIP_SHORT,CHIP_BOTTOM=Vector2.new(320,44),8 -- 12-15 (producer, U-G5d B): 240 → 320 wide, slots bigger
function View:chipLayerFit()
	local f=self.chipLayer
	local sc=f:FindFirstChildOfClass("UIScale")
	local size=self.gui.AbsoluteSize
	local s
	if size.Y<520 then
		s=if SetUI.CHIP_FIXED==true then 1 else CHIP_SHORT.X/440
		f:SetAttribute("ChipFixed",CHIP_SHORT)
		self.chipRest=-CHIP_BOTTOM/s
	else
		s=math.clamp(math.min(size.X/1400,size.Y/800),.4,1)
		f:SetAttribute("ChipFixed",nil)
		self.chipRest=-74
	end
	sc.Scale=s
	f.Size=UDim2.fromScale(1/s,1/s)
	if self.chip and self.chipShown then self.chip.frame.Position=UDim2.new(.5,0,1,self.chipRest) end
end
function View:setChipBuild()
	self.chipLayer=new("Frame",{Name="SetChipLayer",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),ZIndex=4},self.gui)
	new("UIScale",{},self.chipLayer)
	self:chipLayerFit() -- before SetUI.chip, so the art's chip can read ChipFixed when it builds
	self.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:chipLayerFit() end)
	self.chip=SetUI.chip(self.chipLayer)
	self.chip.frame.Visible=false
	self.chipShown=false
	self.chip.onClick=function() -- with a bubble up, a tap on the chip body only closes it
		if self.slotAsk then self:slotAskCancel() return end
		-- 12-15 (producer): rapid taps after a chip buy land on the chip body once the slot turns owned; while the request
		-- is out and for 0.5 s after it succeeds they open nothing (no CHOOSE A SET)
		if self.slotBuy or os.clock()<(self.chipQuietUntil or 0) then return end
		self:setPopupOpen()
	end
	-- 12-14 (producer, overrides U-G5): buying from the chip, with a confirm step. The art's chip fires onSlot(slot) when a
	-- lit slot is tapped and onConfirm(slot) when its confirm bubble is tapped; see View:tapSlot
	self.chip.onSlot=function(slot) self:tapSlot(slot) end
	self.chip.onConfirm=function(slot) if self.slotAsk and self.slotAsk.slot==slot then self:confirmSlot() end end
	-- a tap anywhere outside the chip layer (and outside the art's bubble, ctl.bubble, if it lives elsewhere) cancels
	UIS.InputBegan:Connect(function(input)
		if not self.slotAsk then return end
		local t=input.UserInputType
		if t~=Enum.UserInputType.MouseButton1 and t~=Enum.UserInputType.Touch then return end
		local pg=self.gui.Parent
		local bubble=self.chip.bubble
		local inside=false
		if pg and pg:IsA("PlayerGui") then
			for _,o in pg:GetGuiObjectsAtPosition(input.Position.X,input.Position.Y) do
				if o:IsDescendantOf(self.chipLayer) or (typeof(bubble)=="Instance" and (o==bubble or o:IsDescendantOf(bubble))) then inside=true break end
			end
		end
		if not inside then self:slotAskCancel() end
	end)
	-- 12-14 (producer, U-G5 D): tapping a slot gives no guide at the pads (no arrow, no pad flash); any small feedback on
	-- the slot itself is the art's chip
	self.setPopup=SetUI.setPopup(scaledLayer(self.gui,"SetPopupLayer",60,Vector2.new(1140,720)))
	self.setPopup:show(false)
	self.setPopup.onClose=function() self.setPopup:show(false) end
	self.setPopup.onPick=function(key)
		-- "" = chase nothing; picking the set already chased just closes
		if key~=self.data.chase then self:command("chaseSet",key or "") end
		task.delay(.3,function() self.setPopup:show(false) end)
	end
end
-- Chip data: state none (no set chased, red dot) / new (more sets open than seen in the popup) / done (4/4) / chasing;
-- owned = a piece of the chased set held anywhere (bag, bay, pad, any shiny level). Also returns the open set count.
function View:setChipData(w)
	local open=Workshop.setsOpen({maxDest=self.maxDest or 0})
	local owned,n={},0
	if w.chase then
		local _,skin=Index.held(w)
		for _,slot in E.SLOTS do
			owned[slot]=Index.ownsPiece(w,slot,w.chase,skin)
			if owned[slot] then n+=1 end
		end
	end
	local st=if not w.chase then "none" elseif open>(w.setsSeen or 0) then "new" elseif n>=4 then "done" else "chasing"
	-- 12-14 (sets plan 5.2 #7): slots[slot] = {state = "owned" | "pad" (on a pad after the last roll, not owned, not bought
	-- yet: pulse + price / BUY tag) | "none", price, shiny, k}. owned stays as it was (the art's chip may read either).
	-- "owned" comes from Index.held only (bag, bay look, pad rocket look), never from the pads or the last roll, so it stays
	-- lit through any number of rolls while the same set is chased; selling the last copy that is not worn turns it off
	local pads=Workshop.chasePads(w)
	local slots={}
	for _,slot in E.SLOTS do
		local p=pads[slot]
		slots[slot]=if owned[slot] then {state="owned"} elseif p then {state="pad",price=p.price,shiny=p.shiny,k=p.k} else {state="none"}
	end
	return {state=st,name=w.chase and T.planet(w.chase) or nil,tier=w.chase and E.SETS[w.chase].grade or nil,owned=owned,slots=slots},open
end
function View:setChipUpdate()
	if not self.chip or not self.data then return end
	local d,open=self:setChipData(self.data)
	local prev=self.chipOwned or {}
	self.chip:set(d)
	-- 12-14 (sets plan 5.2 #4): a roll that landed a piece of the chased set → the chip bumps (art: chip:bump(slots), slots =
	-- the slots now on a pad); set by the roll branch, sent here after chip:set so the chip already shows the new states
	if self.chipBump then
		if self.chip.bump then self.chip:bump(self.chipBump) end
		self.chipBump=nil
	end
	-- a slot of the same chased set that lights up now pops
	if self.chipSet~=nil and self.chipSet==self.data.chase then
		for _,slot in E.SLOTS do if d.owned[slot] and not prev[slot] then self.chip:pop(slot) end end
	end
	self.chipSet,self.chipOwned,self.chipOpen=self.data.chase,d.owned,open
	if self.setPopup.frame.Visible then self:setPopupFill() end
end
-- Slides up into place in the Roll area, down and out when leaving it
function View:setChipShow(on)
	if on==self.chipShown then return end
	self.chipShown=on
	if not on then self:slotAskCancel() end
	local f=self.chip.frame
	if on then
		f.Position=UDim2.new(.5,0,1,60)
		f.Visible=true
	end
	local t=Tween:Create(f,if on then TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out) else TweenInfo.new(.25,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
		{Position=UDim2.new(.5,0,1,if on then self.chipRest or -74 else 100)})
	t.Completed:Connect(function(state) if state==Enum.PlaybackState.Completed and not self.chipShown then f.Visible=false end end)
	t:Play()
end
-- Popup cards: every open planet set, then the next one locked ("REACH X"); NONE is added by SetUI
function View:setPopupFill()
	local w=self.data
	local _,skin=Index.held(w)
	local items={}
	for _,set in E.SET_ORDER do
		local s=E.SETS[set]
		local open=Workshop.chaseOpen({maxDest=self.maxDest or 0},set)
		local owned={}
		for _,slot in E.SLOTS do owned[slot]=skin[slot.."_"..set]~=nil end
		table.insert(items,{key=set,name=T.planet(set),tier=s.grade,owned=owned,locked=not open,
			lockText=if open then nil else "REACH "..T.where(s.planet,self.maxDest or 0)})
		if not open then break end
	end
	self.setPopup:set(items,w.chase)
	if not IR then return end
	for _,it in items do
		local c=self.setPopup.cards[it.key]
		if c and not it.locked then
			local ok,vp=pcall(IR.new,c.view,setEq(it.key),{state="lit",color=self.color})
			if ok and vp then
				local ar=vp:FindFirstChildOfClass("UIAspectRatioConstraint")
				if ar then ar:Destroy() end
				vp.Size,vp.ZIndex=UDim2.fromScale(1,1),c.view.ZIndex
			end
		end
	end
end
function View:setPopupOpen()
	if not self.data then return end
	self:setPopupFill()
	self.setPopup:show(true)
	-- NEW goes once the player has seen the open sets here
	if Workshop.setsOpen({maxDest=self.maxDest or 0})>(self.data.setsSeen or 0) then self:command("seeSets") end
end
function View:command(op,slot,tier)
	if self.busy or self.animating or self.slidOut or not self.data or not self.idle() then return end
	if op=="buy" then self.lastBuy=tier end
	-- 12-08 (user): the SELL page stays open while the F8 sell show plays (no more sliding away)
	if op=="sell" or op=="sellDuplicates" then self:holdCoins(true) end
	self.busy=true
	self:controls()
	self.send(self.data.revision,op,slot,tier)
end
-- 12-14 (producer): buying from the chip takes two taps. First tap on a lit slot (piece on a pad, not owned) → the art shows
-- a "BUY 1,500" bubble over it (chip:confirmShow(slot, price); the chip shows no prices otherwise). Second tap on the bubble
-- (onConfirm) or the same slot → chip:confirmOk(slot) and the request goes. 3 s without it, a tap elsewhere, the chip
-- hiding or the piece leaving the pad → chip:confirmCancel(slot). Another lit slot moves the bubble there. Client only.
local CONFIRM_TIME=3
function View:slotAskCancel()
	local a=self.slotAsk
	if not a then return end
	self.slotAsk=nil
	if self.chip and self.chip.confirmCancel then self.chip:confirmCancel(a.slot) end
end
function View:tapSlot(slot)
	local w=self.data
	local p=w and w.chase and Workshop.chasePads(w)[slot]
	if not p or Index.ownsPiece(w,slot,w.chase) or self.busy then self:slotAskCancel() return end
	if self.slotAsk and self.slotAsk.slot==slot then self:confirmSlot() return end
	self:slotAskCancel()
	local token={}
	self.slotAsk={slot=slot,price=p.price,token=token}
	if self.chip.confirmShow then self.chip:confirmShow(slot,p.price) end
	task.delay(CONFIRM_TIME,function() if self.slotAsk and self.slotAsk.token==token then self:slotAskCancel() end end)
end
function View:confirmSlot()
	local a=self.slotAsk
	if not a then return end
	self.slotAsk=nil
	if self:buySlot(a.slot) then
		if self.chip.confirmOk then self.chip:confirmOk(a.slot) end
	elseif self.chip.confirmCancel then self.chip:confirmCancel(a.slot) end -- not sent (a show / panel in the way)
end
-- confirmed (see above): a lit slot on the set chip (that piece of the chased set is on a
-- pad, not owned) buys it, the same as E at its pad. The server picks the pad (Workshop buySlot: cheapest, front-most on a
-- tie = the chip's slot price). command() keeps one request in flight (self.busy); on top of that one tap per 0.5 s.
-- Art hooks on the chip, all optional: chip:busy(slot, on) while the request is out, chip:bought(slot) on success (icon
-- flies to BAG), chip:failed(slot) on a refusal (the reason goes on the notice line as for every refused command)
function View:buySlot(slot)
	local w=self.data
	if not (w and w.chase) or self.busy or self.animating or os.clock()<(self.slotBuyAt or 0) then return false end
	local p=Workshop.chasePads(w)[slot]
	if not p or Index.ownsPiece(w,slot,w.chase) then return false end
	self.slotBuyAt=os.clock()+.5
	self.lastBuy,self.slotBuy=p.k,slot
	if self.chip.busy then self.chip:busy(slot,true) end
	self:command("buySlot",slot,w.chase)
	if not self.busy then -- command() refused to send (panel / show in the way)
		self.slotBuy=nil
		if self.chip.busy then self.chip:busy(slot,false) end
		return false
	end
	return true
end
function View:close()
	View.pages.hideTip(self) -- Pages is required further down; View.pages is set at load
	if self.bayCamera then
		workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
		self.bayCamera=nil
	end
	self.mode=nil
	self.panel.Visible=false
	self.slidOut=false
	self.panel.Interactable=true
	self:controls()
end
function View:open(mode)
	if not self.data or not self.idle() or self.animating then return end
	self.indexView:close()
	self.starMap:close()
	if mode=="robux" then mode="shop" self.shopTab="coins" end
	self.mode=mode
	if mode=="bay" then
		self.tab="all"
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
local Pages=require(script.Parent:WaitForChild("Pages"))({new=new,corner=corner,outline=outline,label=label,button=button,tap=tap,R=R,style=style,T=T,E=E,
	Workshop=Workshop,Robots=Robots,Rules=Rules,SLOTS=Parts.SLOTS,SLOT_ICON=SLOT_ICON,percent=percent})
View.pages=Pages
local PAGE={roll="roll",sell="sell",egg="egg",robots="robots",robux="shop",shop="shop",bay="bay",bag="bay",upgrade="upgrade",fuse="fuse"}
-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）：下面 bayShares 和 render 里的 portrait 分支
-- Panel size per page (desktop; portrait is always 96% × 86%)
-- {width share, height share, max height px}: the catcher board shrinks to its content
-- L2 (12-04): HATCH / ROBOTS / SELL (and the index) share one size, Pages.SPLIT_SIZE
-- 12-07 W1: BUILD ROCKET (bay / bag) is sized by bayShares: centred, about 4:3, the HUD on both sides stays in view
local PAGE_SIZE={roll={.42,.56,390},sell=Pages.SPLIT_SIZE,egg=Pages.SPLIT_SIZE,robots=Pages.SPLIT_SIZE,shop={.72,.76},upgrade={.26,.56,390},fuse={.6,.8,843}}
-- width = clamp(screen × 0.58, 760, 1200), height = min(width / 1.32, screen × 0.8); phones (short screens) nearly fill the screen
local function bayShares(screen,portrait)
	local compact=portrait or screen.Y<520
	local w=if compact then screen.X-12 else math.clamp(screen.X*.58,760,1200)
	local h=if compact then screen.Y-8 else math.min(w/1.32,screen.Y*.8)
	return math.min(1,w/screen.X),h/screen.Y,math.max(8,(screen.Y-h)/2)
end

function View:render()
	local mode,w=self.mode,self.data
	if not mode or not w then return end
	-- 竖屏不支持，待清理（12-11 制作人定：手机只支持横屏）。12-12 起按方向判断（宽 < 高才算竖屏），原来按宽 < 700 会让横屏小手机（如 iPhone 7 横屏 667 宽）走竖排；横屏矮屏的 compact 按高度判断，不受影响
	local vp=workspace.CurrentCamera.ViewportSize
	local portrait=vp.X<vp.Y
	self.panel.Size=if portrait then UDim2.fromScale(.96,.62) else UDim2.fromScale(.5,.74)
	self.panel.Position=if portrait then UDim2.fromScale(.02,.36) else UDim2.fromScale(.47,.16)
	if self.panel:FindFirstChild("PhoneScale") then self.panel.PhoneScale.Scale=1 end -- set again by Pages.place for full pages
	for _,child in self.scroll:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	local b=setmetatable({view=self,order=0},Build)
	-- 12-07 W1: P.bay puts a rocket icon left of the title; every render starts from the plain title
	Pages.hideTip(self)
	if self.bayArrow then self.bayArrow:Destroy() self.bayArrow=nil end
	local titleIcon=self.panel:FindFirstChild("TitleIcon")
	if titleIcon then titleIcon:Destroy() end
	self.panelTitle.Position=UDim2.fromOffset(22,10)
	local titles={test="TEST",unlock="NEW PLANET!",upgrade="CATCHER",roll="ROLL UPGRADES",egg="HATCH",robots="ROBOTS",sell="SELL",robux="SHOP",shop="SHOP",bay="BUILD ROCKET",bag="PARTS",fuse="FUSE"}
	local subs={roll="Luck = better parts · PADS = parts per roll",egg="Switch unlocked eggs with < > · buy with coins",sell="One of each part is always kept",
		robots="Equipped robots add coins and luck",shop="Robux packs and passes",upgrade="Bigger catch bonus and PERFECT window",bay="",
		fuse="5 of the same part → 1 shiny level up · parts on your rocket are kept"}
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
		-- 12-04 (L2 phone fit): Pages.place moves short screens (phones in landscape) to the top edge and scales the panel down
		if page=="bay" then
			local width,share,top=bayShares(self.gui.AbsoluteSize,portrait)
			Pages.place(self.panel,self.gui,{top=top,width=width,share=share})
		else
			local size=PAGE_SIZE[page]
			local width,maxH=if portrait then .96 else size[1],size[3]
			if page=="sell" then width,maxH=Pages.sellSize(w,self.gui.AbsoluteSize,portrait) end -- 12-08: a small page, as tall as its cards
			if page=="fuse" then width=Pages.fuseSize(self.gui.AbsoluteSize) end -- D stage: 1114 px wide like the U-G4 layout
			Pages.place(self.panel,self.gui,{top=PANEL_TOP,width=width,share=if portrait then .86 else size[2],maxH=maxH}) -- 12-08 U4: SELL is centred like the other pages
		end
		self.panelHome=self.panel.Position
		if self.slidOut then self.panel.Position=self:offscreen() end -- L3: re-rendered while away for the sell show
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
		-- 12-09 (user): jump past the new-player guide (server: Workshop.applyTest "testSkipGuide", Studio only)
		b:bar({{text=if w.guide=="free" then "TUTORIAL DONE" else "SKIP TUTORIAL",tone="emerald",fn=function() self:command("testSkipGuide") end,enabled=w.guide~="free" and not self.busy}})
		-- 12-10 planet sets stage A (temporary, Studio only, until the BUILD ROCKET look UI is designed): GIVE = the 4 pieces of a set
		-- (shiny level of the WEAR row), WEAR = put all 4 on (missing pieces are given) and assemble; TAKE OFF = every look back to the bag
		b:note("PLANET SETS (TEST) · WEAR assembles the rocket")
		local worn=w.look and w.look.nose
		for _,set in {"mars","jupiter","saturn","uranus","neptune","kun"} do
			local function wear(lv) return {text=({"WEAR","SHINY","SUPER"})[lv+1],tone=if worn==set.."_"..lv then "emerald" else "blue",
				fn=function() self:command("testWearSet",set,lv) end,enabled=not self.busy and w.guide=="free",width=86} end
			local n=0
			for key,c in w.skins or {} do if string.find(key,"_"..set.."_",1,true) then n+=c end end
			b:row({icon="rocket",title=string.upper(set),sub=("%d in the bag"):format(n),
				buttons={{text="GIVE",tone="gold",fn=function() self:command("testGrantSet",set,0) end,enabled=not self.busy,width=76},wear(0),wear(1),wear(2)}})
		end
		-- D4 (12-13): the set chip at the Roll replaced the test chase buttons; these reach a planet on a test save
		-- (testDest) so the chip and the CHOOSE A SET popup can be tried, then force the next roll's extras
		b:note(("ROLL DROPS (TEST) · chasing %s · REACH:"):format(if w.chase then string.upper(w.chase) else "NOTHING"))
		local reach={}
		for _,set in E.SET_ORDER do
			local at=E.PLANET_INDEX[E.SETS[set].planet]
			table.insert(reach,{text=string.upper(string.sub(set,1,3)),tone=if (self.maxDest or 0)>=at then "emerald" else "blue",
				fn=function() self:command("testDest",nil,at) end,enabled=not self.busy and (self.maxDest or 0)~=at,width=62})
		end
		b:bar(reach)
		local force=w.testForce or {}
		b:bar({{text=if force.skin then "SET DROP ARMED" else "NEXT ROLL: SET ON EVERY PAD",tone="gold",fn=function() self:command("testForceSkin") end,enabled=not self.busy and w.chase~=nil and not force.skin},
			{text=if force.shiny then ("SHINY %d ARMED"):format(force.shiny) else "NEXT: SHINY",tone="blue",fn=function() self:command("testForceShiny",nil,1) end,enabled=not self.busy},
			{text="NEXT: SUPER",tone="pink",fn=function() self:command("testForceShiny",nil,2) end,enabled=not self.busy}})
		-- 12-14 (producer): see the legendary / mythic reveal without waiting for the odds (Studio TEST panel only)
		b:bar({{text=if force.tier then ("TIER %d ARMED"):format(force.tier) else "NEXT: LEGEND PARTS",tone="gold",fn=function() self:command("testForceTier",nil,5) end,enabled=not self.busy and not force.tier},
			{text="NEXT: MYTHIC SET",tone="pink",fn=function() self:command("testForceSet","neptune") end,enabled=not self.busy}})
		b:bar({{text="TAKE OFF ALL LOOKS",tone="pink",fn=function() self:command("testWearSet","",0) end,enabled=not self.busy and w.guide=="free" and next(w.look or {})~=nil}})
	elseif mode=="unlock" then
		local jupiter=E.PLANETS[E.PLANET_INDEX.jupiter]
		b:row({icon="planet",title="JUPITER UNLOCKED!",color=R.GOLD,sub=("Fly past the Moon and Mars · %d coins per lap · more Δv = more laps (2-3)"):format(jupiter.base),height=74})
		b:bar({{text="BACK TO BUILD ROCKET",tone="blue",fn=function() self:open("bay") end}})
	end
	self.panel.Visible=true
end
function View:staging()
	local w=self.data
	local count=0
	-- planet sets: the docks and the hologram wear the bay look (art AssemblyBay 12-10: setDock skin / shiny, setHolo eq.skin / eq.shiny)
	local eq=Workshop.rocketEq(w.staged,w.look,w.stagedShiny)
	for i,slot in Parts.SLOTS do
		if w.staged[slot] then count+=1 end
		AB.setDock(self.bay,i,w.staged[slot],self.color,eq.skin and eq.skin[slot],eq.shiny and eq.shiny[slot] or 0)
	end
	AB.setHolo(self.bay,eq,self.color)
	local _,reason=Workshop.preview(w.staged)
	AB.setStatus(self.bay,reason and "staging" or "ready",count)
end
-- 12-13 one item per pad: put the set piece on a set pad. With the art's PartPad st.skin (PartPad.SKIN) the pad builds it
-- (st.skin = set, st.shiny, beam tier for the card colour); until then the _TempSkinOffer sign. RollReveal calls this
-- through opts.onExtra when the pad lands (after it turned the pad idle), and View:offers for the resting state.
function View:setPiecePad(pad,slot,k)
	local w=self.data
	local kind,set,shiny=Workshop.padItem(w,slot,k)
	if kind~="set" then return end
	if Parts.SKIN==true then
		-- 12-14 (sets plan 5.2 #1): a bought pad goes back to idle (no SOLD card, the price card folds away)
		if w.sold[slot][k] then Parts.setState(pad,{mode="idle"},{homeColor=self.color})
		else
			-- 12-14 (art: price card NEW tag, U-G5 A): new = the player does not own this piece yet, same rule as the chip's
			-- "owned" slot (Index.ownsPiece); own home only (HarborView's neighbour pads never send it)
			Parts.setState(pad,{mode="offer",tier=Workshop.beamTier(w,slot,k),skin=set,shiny=shiny,
				price=Workshop.skinPrice(set,shiny),name=setPieceName(set,slot,shiny),new=not Index.ownsPiece(w,slot,set)},{homeColor=self.color})
		end
	end
	self:tempSkinOffer(pad,slot,k)
end
-- TEMPORARY (planet sets, until the art's PartPad st.skin): the set piece on a set pad shows as a sign on the pad
-- itself, where the part card would be (12-13: one item per pad, the pad's own BUY prompt buys it). Named
-- _TempSkinOffer so it is easy to find and delete later.
function View:tempSkinOffer(pad,slot,k)
	local w=self.data
	local old=pad:FindFirstChild("_TempSkinOffer")
	local look=((w.skinOffers or {})[slot] or {})[k]
	local set,shiny=Workshop.parseLook(look)
	local sold=(w.sold[slot] or {})[k]
	if not set or (w.offers[slot] or {})[k]~=0 or sold or Parts.SKIN==true then
		if old then old:Destroy() end
		return
	end
	if old and old:GetAttribute("Look")==look then return end
	if old then old:Destroy() end
	local cap=pad:FindFirstChild("Cap") or pad:FindFirstChildWhichIsA("BasePart",true)
	if not cap then return end
	local f=Instance.new("Folder")
	f.Name="_TempSkinOffer"
	f:SetAttribute("Look",look)
	local grade=E.SETS[set].grade
	local color=if shiny==2 then R.GOLD else (R.TIER[math.min(grade,5)] and R.TIER[math.min(grade,5)][1] or R.GOLD)
	local bb=Instance.new("BillboardGui")
	bb.Size=UDim2.fromScale(7.6,1.5)
	-- the pad's Cap is a sideways cylinder and the offset follows the adornee's axes: turn world up into its space
	bb.StudsOffsetWorldSpace=cap.CFrame:VectorToObjectSpace(Vector3.new(0,4.2,0))
	bb.AlwaysOnTop=false
	bb.MaxDistance=90
	bb.Adornee=cap
	bb.Parent=f
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundColor3=Color3.fromRGB(16,20,44)
	label.BackgroundTransparency=0.15
	label.TextColor3=Color3.new(1,1,1)
	label.Font=Enum.Font.FredokaOne
	label.TextScaled=true
	label.Text=("%s · %s"):format(setPieceName(set,slot,shiny),T.n(Workshop.skinPrice(set,shiny)))
	label.Parent=bb
	Instance.new("UICorner",label).CornerRadius=UDim.new(0.3,0)
	local stroke=Instance.new("UIStroke",label)
	stroke.Color=color
	stroke.Thickness=3
	stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	f.Parent=pad
end
-- Every built pad shows its offer (pads beyond the current offers stay idle until the next roll)
-- The beams of the last roll reveal (fading after settleAt): run them to the end and clean up
function View:finishRoll()
	local show=self.rollShow
	if not show then return end
	self.rollShow=nil
	show:runTo(show.duration)
	show:cleanup()
end
function View:offers()
	local w=self.data
	for i,slot in Parts.SLOTS do
		for k=1,4 do
			local pad=self.rollArea:FindFirstChild(if k==1 then "PartPad_"..i else "PartPad_"..i.."_"..k)
			if pad then
				local tier=w.offers[slot] and w.offers[slot][k]
				-- 12-13 one item per pad: a set pad (tier 0) shows its set piece. With the art's PartPad st.skin (PartPad.SKIN)
				-- the pad builds it (st.skin = set, st.shiny, beam tier for the card colour); until then no part card and the
				-- _TempSkinOffer sign stands there instead
				if Workshop.padItem(w,slot,k)=="set" then
					if Parts.SKIN==true then self:setPiecePad(pad,slot,k) continue end
					tier=nil
				end
				-- 12-07 W1: the first roll's Large Fuel Tank is a gift (FREE GIFT card, no buy prompt: sold already closes it)
				-- 12-14 (sets plan 5.2 #1): a bought pad goes back to idle, no SOLD card (RollReveal's buy show sets "sold" for a
				-- moment; the offers() call right after it puts the pad to idle)
				if tier and w.sold[slot][k] and not Workshop.isGift(w,slot,k) then tier=nil end
				local mode=if tier and Workshop.isGift(w,slot,k) then "gift" elseif tier then "offer" else "idle"
				-- 12-01: the card only shows the price (no NEED x / GET COINS)
				-- planet sets stage B: shiny parts cost more (Workshop.partPrice); st.shiny is for the art's PartPad (ignored until then)
				local shiny=tier and mode=="offer" and ((w.offerShiny or {})[slot] or {})[k] or 0
				local price=tier and Workshop.partPrice(slot,tier,shiny)
				local name=tier and T.part(slot,tier)
				if name and shiny>0 then name=(if shiny==2 then "SUPER SHINY " else "SHINY ")..name end
				Parts.setState(pad,{mode=mode,tier=tier,price=price,name=name,shiny=shiny},{homeColor=self.color})
				self:tempSkinOffer(pad,slot,k)
			end
		end
	end
	-- The odds sign shows the odds for the current total luck (paid random items must publish their odds)
	-- 12-05: tiers not open yet show a lock and the planet that opens them (REACH MARS / REACH ???) instead of 0.0%
	if OddsBoard and self.oddsSign and self.ctx then
		OddsBoard.set(self.oddsSign,self.ctx.odds,self.ctx.luck,Workshop.tierLocks(self.maxDest,self.maxDest))
	end
	-- S2 board: luck level and pads per part; past level 3 the next pad is the Robux pass (3 → 4)
	local board=RollBoard and self.rollArea:FindFirstChild("RollBoard")
	if board then
		local luck,nextLuck=E.LUCK[w.luckLv],E.LUCK[w.luckLv+1]
		local rolls,nextRolls=E.ROLLS[w.rollsLv],E.ROLLS[w.rollsLv+1]
		local extra=self.passes and self.passes.extraPad
		local pads=rolls.pads+(if extra then 1 else 0)
		local robux=nextRolls==nil and not extra
		-- 12-01: prices only (no NEED x / GET COINS); 12-03: the upgrades are bought by clicking the price capsules
		-- 12-05: before Mars the LUCK capsule reads REACH MARS (luckLock, art's grey MAX look)
		RollBoard.set(board,{luck=luck.mult,luckNext=nextLuck and nextLuck.mult,luckPrice=luck.cost,luckLevel=w.luckLv,
			luckLock=Workshop.tierLocks(self.maxDest,self.maxDest)[3],
			rolls=pads,rollsNext=if nextRolls then nextRolls.pads+(if extra then 1 else 0) elseif robux then pads+1 else nil,
			rollsPrice=if nextRolls then rolls.cost elseif robux then E.PASS_ROBUX.extraPad else nil,rollsRobux=robux})
	end
end
function View:padsUnlocked(pads)
	-- Art F3 plays the floor-slide / pad-rise show inside PartPad.setRows
	if Parts.setRows then Parts.setRows(self.rollArea,pads,true) end
	sound.chord("unlock")
	if sound.has and sound.has("padRise") then sound.play("padRise") end -- art A7: the pads rising
	self.tell(("ROLLS UPGRADED · %d PADS PER SLOT FROM THE NEXT ROLL"):format(pads),"event")
end
function View:update(w,op,slot,reason,streak,best,maxDest,ctx,bots,index,passes)
	local prev=self.data
	self.passes=passes or self.passes
	local prevBots=self.bots
	self.bots=bots or self.bots
	local litBefore=self.indexView.data and table.clone(self.indexView.data.index.robots) or {}
	self.indexView:update(index,maxDest,w)
	self.data=w
	self.maxDest=maxDest or 0
	self.ctx=ctx or Workshop.context({workshop=w})
	self.busy=false
	self.starMap:update(self.ctx.starLog) -- 12-08: the star map card replaces the NEXT: planet line
	self.streakText.Text=("PERFECT STREAK %d · BEST %d"):format(streak,best)
	-- 12-14 chip buy confirm: the bubble goes if its piece left the pad / got owned / the set changed; a new price re-shows it
	if self.slotAsk and self.chip then
		local a=self.slotAsk
		local p=w.chase and Workshop.chasePads(w)[a.slot]
		if op=="roll" or not p or Index.ownsPiece(w,a.slot,w.chase) then self:slotAskCancel()
		elseif p.price~=a.price then
			a.price=p.price
			if self.chip.confirmShow then self.chip:confirmShow(a.slot,p.price) end
		end
	end
	-- 12-14 chip slot buy: the request is back, the slot can be tapped again
	local slotBuy=self.slotBuy
	self.slotBuy=nil
	if slotBuy and self.chip and self.chip.busy then self.chip:busy(slotBuy,false) end
	if op=="error" then
		if slotBuy and self.chip and self.chip.failed then self.chip:failed(slotBuy) end
		self:holdCoins(false) self.tell(reason,"event") self:render() self:controls() return
	end
	if op=="init" then
		-- Art S1: raise the pad rows the player has (PartPad.setRows exists once the stepped part area is in)
		if Parts.setRows then Parts.setRows(self.rollArea,self.ctx.pads) end
		self:staging()
		self:offers()
		JR.setUnlocked(w.jupiter and 1 or 0)
		if w.pad then
			local old=self.area:WaitForChild("PadRocket")
			local rebuilt=RK.build(Workshop.rocketEq(w.pad,w.padLook,w.padShiny),self.color,old:GetPivot(),self.area) -- planet sets: pad look
			old:Destroy()
			rebuilt.Name="PadRocket"
			-- 12-04 (art): a rocket on the pad sits with its T4 solar wings folded; 12-09 (user): fresh from the bay too (open wings
			-- held the catcher's claws apart), so no more maxDest>0 check. LaunchShow opens them again once the arms swing out.
			if RK.setWings and RK.hasWings(rebuilt) then RK.setWings(rebuilt,true) end
			local arms=self.area:WaitForChild("CatchArms")
			Arms.setPose(arms,Catch.fitClose(arms,rebuilt))
		else
			-- 12-08 (user): a new save has no rocket yet, so the world's placeholder rocket on the pad is hidden here (local only).
			-- It stays in place because AssemblyShow takes its pivot as the landing spot and removes it when the first rocket is built.
			local old=self.area:WaitForChild("PadRocket")
			local function hide(d)
				if d:IsA("BasePart") then d.Transparency=1 d.CanQuery=false
				elseif d:IsA("Decal") or d:IsA("Texture") then d.Transparency=1
				elseif d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("LayerCollector") then d.Enabled=false end
			end
			for _,d in old:GetDescendants() do hide(d) end
			old.DescendantAdded:Connect(hide) -- parts that stream in later
		end
		self.tell(self:hint())
	elseif op=="roll" then
		self.animating=true
		self:controls()
		self:finishRoll() -- the last roll's beams may still be fading: finish and clean them first so nothing is left
		sound.play("roll",self.rollPart)
		-- 12-05 (art, random hologram reveal): every row turns at once (w.offers, back rows too), in real time. Buying
		-- opens at show.settleAt (all pads settled, price cards out); the beams fade on in the background to show.duration.
		-- planet sets: RollReveal applies the shiny look itself. Last roll's temporary set signs (_TempSkinOffer, until the
		-- art's PartPad st.skin) come down first so a stale one doesn't stand over a pad while it turns.
		-- 12-13 one item per pad (sets plan 5.1 #9): results = beam tier, extras = {set, grade, shiny, replace = true} on a set
		-- pad (Workshop.revealData); the set piece lands with the parts and RollReveal calls onExtra to put it on the pad.
		-- Until the art's RollReveal says it handles that (RR.ONE_PER_PAD), set pads sit the reveal out and their sign goes
		-- up at settleAt with the other cards.
		local results,partShiny,extras=Workshop.revealData(w,RR.ONE_PER_PAD==true)
		for _,d in self.rollArea:GetDescendants() do if d.Name=="_TempSkinOffer" then d:Destroy() end end
		local show=RR.prepare(self.rollArea,results,{homeColor=self.color,partShiny=partShiny,extras=extras,
			onExtra=function(pad,slot,k) self:setPiecePad(pad,slot,k) end})
		self.rollShow=show
		local start=os.clock()
		repeat
			show:runTo(math.min(os.clock()-start,show.duration))
			Run.RenderStepped:Wait()
		until os.clock()-start>=show.settleAt
		show:runTo(math.min(os.clock()-start,show.duration))
		sound.chord("reveal")
		self:offers() -- 12-05: PartPad.setState is idempotent (art), so pads RollReveal already settled keep their part and bump
		self:staging()
		self.animating=false
		task.spawn(function()
			while self.rollShow==show and os.clock()-start<show.duration do
				show:runTo(os.clock()-start)
				Run.RenderStepped:Wait()
			end
			if self.rollShow==show then self:finishRoll() end
		end)
		-- 12-01: no result panel, the parts wait on their pads; the first legendary of each slot gets a callout
		local legend
		for _,s in Parts.SLOTS do
			if w.legend and w.legend[s] and not (prev and prev.legend and prev.legend[s]) then legend=s end
		end
		-- 12-14 (sets plan 5.2 #4): a piece of the chased set landed → "MARS SET PIECE!" for 1.5 s and the chip bumps
		local chased={}
		for slot in Workshop.chasePads(w) do table.insert(chased,slot) end
		if #chased>0 then self.chipBump=chased end
		-- 12-14 (producer, art U-G5b): with the art's set banner on (SetUI.BANNER, shown by chip:bump) the banner is the
		-- callout, so no "MARS SET PIECE!" line. A new legendary in the same roll still gets its line; on short screens the
		-- line and the banner share y 72, so it waits until the banner folds (SetUI.BANNER_HOLD + 0.4 s, about 3.4 s)
		local banner=#chased>0 and SetUI~=nil and SetUI.BANNER==true
		if legend then
			sound.chord("unlock")
			local text="LEGENDARY PART APPEARED! · "..T.part(legend,5)
			if banner and self.gui.AbsoluteSize.Y<520 then
				task.delay((tonumber(SetUI.BANNER_HOLD) or 3)+0.4,function() self.tell(text,"event") end)
			else
				self.tell(text,"event")
			end
		elseif banner then
			-- the banner says it (title, pieces, prices, NEW)
		elseif #chased>0 then
			self.tell(("%s SET PIECE!"):format(string.upper(T.planet(w.chase))),"event",1.5)
		else
			self.tell(w.rolls==1 and "FREE GIFT · Large Fuel Tank is in your bag, put it in at BUILD ROCKET" or "PARTS REVEALED · walk up to a part and press E to buy","event")
		end
	elseif op=="buy" or op=="buySlot" then
		-- buySlot (12-14, from the set chip): same as E at the pad the server picked (self.lastBuy = the chip's pad)
		if op=="buySlot" and slotBuy and self.chip and self.chip.bought then self.chip:bought(slotBuy) end
		if op=="buySlot" then self.chipQuietUntil=os.clock()+.5 end -- 12-15: chip body taps ignored for 0.5 s (see chip.onClick)
		sound.play("buy")
		self.animating=true
		self:controls()
		local i,k=table.find(Parts.SLOTS,slot),self.lastBuy or 1
		local pad=self.rollArea:FindFirstChild(if k==1 then "PartPad_"..i else "PartPad_"..i.."_"..k)
		local root=Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		-- 12-13: a set pad has no part model to fly (until the art's PartPad st.skin); its sign just goes
		if root and pad and Workshop.padItem(w,slot,k)~="set" then RR.buy(pad,root,{homeColor=self.color}) end
		self:offers()
		self.animating=false
		local kind,what,sh=Workshop.padItem(w,slot,k)
		self.tell("BOUGHT · "..(if kind=="set" then setPieceName(what,slot,sh) else T.part(slot,what)).." is in your bag","event")
	elseif op=="testKit" or op=="testWearSet" then
		self:close()
		self:staging()
		if w.jupiter and prev and not prev.jupiter then self.pendingJupiter=true end
		JR.setUnlocked(if w.jupiter and not self.pendingJupiter then 1 else 0)
		self:newReach(w,prev)
	elseif op=="testLevel" then
		self.tell(("TEST CATCHER L%d · %s"):format(w.level,T.CATCHER[w.level]),"event")
		if CatchUpgrade then CatchUpgrade.play(self.area,w.level) end
		self:fitArms(w.level)
	elseif op=="testLuck" or op=="upgradeLuck" then
		if op=="upgradeLuck" then sound.chord("unlock") end
		self:offers()
		self.tell(("TOTAL LUCK %gx · chances updated"):format(self.ctx.luck),"event")
	elseif op=="fuse" then
		self:fuseShow(w)
	elseif op=="equipFused" then
		sound.play("buy")
		self:staging()
		self.tell("EQUIPPED · CHECK IT IN BUILD ROCKET","event")
	elseif op=="sell" or op=="sellDuplicates" then
		self.tell(op=="sell" and "SOLD" or "DUPES SOLD","event")
		self:sellShow(prev,w,op)
	elseif op=="hatch" then
		-- F5 egg-opening show at the egg stand (art EggShow), then the U6 result overlay; new kinds get a red dot on ROBOTS
		local old={}
		for _,r in prevBots and prevBots.robots or {} do old[r.uid]=true end
		local got={}
		for _,r in self.bots.robots do if not old[r.uid] then table.insert(got,r) end end
		self.newRobots=self.newRobots or {}
		for _,r in got do if not litBefore[r.id] then self.newRobots[r.id]=true end end
		-- the stand = the ShopSlots model the egg prompt hangs on (ShopKind "eggs")
		local stand=self.eggPart
		while stand and stand.Parent~=self.home.ShopSlots do stand=stand.Parent end
		if #got>0 and EggShow and stand and slot then
			self:close()
			self.animating=true
			self:controls()
			task.spawn(function()
				local ids={}
				for _,r in got do table.insert(ids,r.id) end
				local ok,err=pcall(EggShow.play,{stand=stand,egg=slot,robots=ids})
				if not ok then warn("EggShow",err) end
				self.animating=false
				Pages.hatch(self,got,litBefore)
			end)
		elseif #got>0 then
			sound.chord("unlock")
			Pages.hatch(self,got,litBefore)
		end
	elseif op=="claimIndex" then
		if not self.indexView:claimed() then sound.chord("unlock") end
		local bonus=index and index.bonus
		self.tell(bonus and ("INDEX BONUS +%s COINS%s"):format(percent(bonus.coin),bonus.luck>0 and (" · +%gx LUCK"):format(bonus.luck) or "") or "CLAIMED","event")
	elseif op=="equip" or op=="unequip" or op=="equipBest" then
		sound.play("buy")
	elseif op=="skipEgg" then
		self:close()
		self.tell(self:hint())
	elseif op=="testCoins" then
		self.tell("TEST COINS ADDED","event")
	elseif op=="testSkipGuide" then
		self:close()
		self.tell("TEST · TUTORIAL SKIPPED","event")
	elseif op=="testGrantSet" then
		self.tell("TEST · SET PIECES ADDED","event")
	elseif op=="testDest" then
		self.tell(("TEST · REACHED %s"):format(T.planet(E.PLANETS[self.maxDest].key)),"event")
	elseif op=="testChase" or op=="chaseSet" then
		self.tell(if self.data.chase then ("CHASING %s"):format(string.upper(self.data.chase)) else "NOT CHASING A SET","event")
	elseif op=="testForceSkin" or op=="testForceShiny" or op=="testForceTier" or op=="testForceSet" then
		self.tell("TEST · NEXT ROLL ARMED","event")
	elseif op=="look" then
		sound.play("buy")
		self:staging()
	elseif op=="grant" then
		-- art A7: the Robux purchase cue (the old claim chord until the bank has it)
		if sound.has and sound.has("robuxOk") then sound.play("robuxOk") else sound.chord("claim") end
		self.tell("THANK YOU! PURCHASE ADDED","event")
	elseif op=="passes" then
		self.tell("PASSES UPDATED","event")
	elseif op=="testEvent" then
		self.tell("TEST · KUN ARRIVES IN 5s · LAUNCH NOW!","event")
	elseif op=="dismissHint" then
		self.tell(self:hint())
	elseif op=="assemble" then
		self:close()
		self:newReach(w,prev)
	elseif op=="stage" then
		self.tell(self:hint())
		self:staging()
		-- 12-08 (user): staging a Jupiter rocket no longer plays anything here; the banner and JupiterReveal wait until
		-- that rocket is assembled and on the pad (self:newReach queues it, self:revealPlanet plays it)
		if w.jupiter and prev and not prev.jupiter then self.pendingJupiter=true end
	elseif op=="upgrade" then
		sound.chord("unlock")
		if CatchUpgrade then CatchUpgrade.play(self.area,w.level) end
		self:fitArms(w.level)
		self.tell(("CATCHER UPGRADED TO L%d"):format(w.level),"event")
	end
	self:dots()
	self:planets()
	self:fuseProduct()
	self:setChipUpdate()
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
-- Locked planets (art S4): Mars, Saturn, Uranus and Neptune drop their lock look once the farthest planet reached gets there
-- (same parts JupiterReveal hides for Jupiter: shields, lock icon, lock label, lock glow; the orbit gate goes to normal).
-- Jupiter itself stays with JupiterReveal (unlocked when a staged rocket can reach it). Client only, never re-locks.
-- 12-01: a planet also opens as soon as an assembled rocket can reach it (workshop.reach).
function View:planets()
	local planets=workspace:FindFirstChild("OrbitWorld") and workspace.OrbitWorld:FindFirstChild("Planets")
	if not planets then return end
	self.openPlanets=self.openPlanets or {}
	for i,pl in E.PLANETS do
		local m=pl.key~="moon" and pl.key~="jupiter" and math.max(self.maxDest or 0,self.data and self.data.reach or 0)>=i and not self.openPlanets[pl.key]
			and planets:FindFirstChild(pl.key:sub(1,1):upper()..pl.key:sub(2))
		if m and PR then
			-- Art F1: unlocked look without the show (save loaded, or a planet skipped on the way): body back to full
			-- colour, orbit dashes white, shield / lock / label / glow off, gate normal, PlanetFX at full strength
			self.openPlanets[pl.key]=true
			PR.setUnlocked(pl.key,1)
		elseif m then
			self.openPlanets[pl.key]=true
			for _,n in {"Shield","ShieldGlow","ShieldHex","LockIcon"} do
				local part=m:FindFirstChild(n)
				if part and part:IsA("BasePart") then part.LocalTransparencyModifier=1 end
			end
			for _,path in {{"LabelAnchor","LockLabel"},{"GlowAnchor","LockGlow"}} do
				local anchor=m:FindFirstChild(path[1])
				local gui=anchor and anchor:FindFirstChild(path[2])
				if gui then gui.Enabled=false end
			end
			local gate=m:FindFirstChild("OrbitGate")
			if gate then Gate.setState(gate,"normal") end
			-- Art S4 / M5: the planet's feature effects come back to full strength
			if PlanetFX then PlanetFX.setLocked(m,false) end
		end
	end
end
-- Assembled rocket (assemble, or the Studio test kit) reaches a new planet for the first time
function View:newReach(w,prev)
	-- 12-01: a rocket that can reach a new planet opens that planet (shield and lock drop in self:planets());
	-- Jupiter keeps its own reveal (JupiterReveal when it is staged)
	local reach=w.reach or 0
	local queued=false
	-- 12-08: Jupiter (unlocked when its parts were staged) plays once a rocket that reaches it is assembled
	if self.pendingJupiter and reach>=E.PLANET_INDEX.jupiter then
		self.pendingJupiter=nil
		self.jupiterReveal=true
		queued=true
	end
	local planet=E.PLANETS[reach]
	if planet and reach>=2 and planet.key~="jupiter" and reach>math.max(prev and prev.reach or 0,self.maxDest) then
		-- 12-08 (user): the IN RANGE banner waits until the rocket is on the pad (after AssemblyShow and the F1 show),
		-- so it is queued here and shown at the end of self:revealPlanet()
		self.pendingBanner=planet.key
		-- Art F1: the farthest new planet plays its unlock show once the assembly show is over (FirstFlight calls
		-- self:revealPlanet() after AssemblyShow); any planet skipped on the way just opens in self:planets()
		if PR and not (self.openPlanets and self.openPlanets[planet.key]) then
			self.openPlanets=self.openPlanets or {}
			self.openPlanets[planet.key]=true
			self.pendingReveal=planet.key
		end
		queued=true
	end
	-- the assemble event usually comes right with this snapshot; if no assembly show starts, go on now
	if queued then task.delay(0.5,function() if not self.assembling then self:revealPlanet() end end) end
end
-- Art F1: play the unlock show queued by an assemble snapshot (camera on the planet, ~6 s)
-- 12-08: then the queued IN RANGE banner (the rocket is on the pad by now)
function View:revealPlanet()
	if self.jupiterReveal then
		-- 12-08: Jupiter first (nearest); no JUPITER UNLOCKED page any more, the rocket is already on the pad
		-- 12-14 (producer): show first, banner after, like the other planets (rocket on the pad → unlock show → IN RANGE)
		self.jupiterReveal=nil
		self.animating=true
		self:controls()
		sound.chord("unlock")
		JR.play({camera=true})
		self.animating=false
		self:controls()
		Notice.get(self.gui):big("range_jupiter","JUPITER IN RANGE!","LAUNCH to fly there",{icon="planet",hold=3.5})
	end
	local key=self.pendingReveal
	self.pendingReveal=nil
	if key and PR then
		self.animating=true
		self:controls()
		sound.chord("unlock")
		PR.play(key,{camera=true})
		self.animating=false
		self:controls()
	end
	local banner=self.pendingBanner
	self.pendingBanner=nil
	if banner then
		if not (key and PR) then sound.chord("unlock") end
		Notice.get(self.gui):big("range_"..banner,("%s IN RANGE!"):format(T.planet(banner)),"LAUNCH to fly there",{icon="planet",hold=3.5})
	end
end
-- U19: a new planet was reached (FirstFlight calls this after the receipt is claimed)
function View:unlock(key)
	local index=E.PLANET_INDEX[key]
	if not index then return end
	sound.chord("unlock")
	Pages.unlock(self.gui,key,Pages.unlockText(index))
end
-- 12-03 (art planet reveal): the first landing that reaches Mars (MaxDest 2) makes Jupiter and every planet after it appear;
-- FirstFlight calls this once, after the U19 banner (2.5 s) is gone. Only that landing has "mars" in firsts, so it never repeats.
function View:galaxy()
	sound.chord("unlock")
	Pages.announce(self.gui,T.GALAXY[1],T.GALAXY[2])
end
return View
