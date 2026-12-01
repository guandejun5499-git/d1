local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.OrbitShared
local Parts=require(shared.PartPad)
local Arms=require(shared.CatchArms)
local Rules=require(shared.logic.Rules)
local Workshop=require(shared.logic.Workshop)
local E=require(shared.logic.Economy)
local Robots=require(shared.logic.Robots)
local AB=require(shared.AssemblyBay)
local RR=require(shared.RollReveal)
local JR=require(shared.JupiterReveal)
local RK=require(shared.RocketKit)
local Catch=require(shared.CatchShow)

local View={}
View.__index=View
local style=require(shared.UIStyle)
local sound=require(shared.SoundBank)
local navy=style.panel
local blue=Color3.fromRGB(39,72,100)
local accent=style.accent
local muted=Color3.fromRGB(57,63,76)
local guidance={
	assembly="① 前往组装舱 · 用四件基础部件组装首飞火箭",
	launch="② 到发射台点火 · 绿区松手",
	egg="首航完成 · 去左侧蛋台花 200 金币抽第一个维修机器人",
	roll="前往 Roll 台免费抽取四件部件",
	tank="大燃料舱已在背包 · 回组装舱装入燃料舱槽，再点组装",
	second="去发射台试飞新组合 · 大燃料舱可绕月两圈",
	free="自由飞行 · Roll 新部件，或到橙色升级牌提升回收支架",
}
local function box(parent,class,name)
	local obj=Instance.new(class)
	obj.Name=name
	obj.BorderSizePixel=0
	obj.BackgroundColor3=navy
	obj.Parent=parent
	Instance.new("UICorner",obj).CornerRadius=UDim.new(0,8)
	return obj
end
local function textBox(parent,title,fn,enabled)
	local obj=box(parent,fn and "TextButton" or "TextLabel",title)
	-- Glass rows: info rows are plain panels, clickable rows get the slate tone, disabled rows are dimmed
	style.apply(obj,fn and enabled~=false and "slate" or nil)
	if enabled==false then obj.TextColor3=style.muted obj.BackgroundTransparency=.45 end
	obj.TextWrapped=true
	obj.TextSize=15
	obj.Text=title
	obj.AutomaticSize=Enum.AutomaticSize.Y
	obj.Size=UDim2.new(1,-6,0,34)
	if fn then
		obj.AutoButtonColor=enabled~=false
		if enabled~=false then obj.Activated:Connect(fn) end
	end
	return obj
end
local function billboard(part,name)
	local b=Instance.new("BillboardGui")
	b.Name=name
	b.Adornee=part
	b.Size=UDim2.fromOffset(170,42)
	b.StudsOffsetWorldSpace=Vector3.new(0,5,0)
	b.AlwaysOnTop=true
	b.MaxDistance=120
	b.Parent=part
	local t=Instance.new("TextLabel",b)
	t.BackgroundTransparency=1
	t.Size=UDim2.fromScale(1,1)
	t.TextScaled=true
	t.TextStrokeTransparency=.12
	t.Font=Enum.Font.GothamBold
	t.TextColor3=Color3.fromRGB(255,213,69)
	return b,t
end
function View.new(ctx)
	local self=setmetatable(ctx,View)
	self.tab="tank"
	self.rollArea=self.home:WaitForChild("RollArea")
	self.rollPart=self.rollArea:WaitForChild("RollButton"):WaitForChild("Button")
	self.upPart=self.area:WaitForChild("FrameBoard"):WaitForChild("UpgradeButton")
	self.rollPrompt=self.prompt(self.rollPart,"免费 Roll")
	self.upPrompt=self.prompt(self.upPart,"升级回收支架")
	self.rollPrompt.MaxActivationDistance=13
	self.upPrompt.MaxActivationDistance=8
	-- One buy prompt per part pad: row 1 is PartPad_<i>, back rows (art S1) are PartPad_<i>_<k> when they exist
	self.padPrompts={}
	for i,slot in Parts.SLOTS do
		for k=1,4 do
			local pad=if k==1 then self.rollArea:WaitForChild("PartPad_"..i) else self.rollArea:FindFirstChild("PartPad_"..i.."_"..k)
			local cap=pad and (if k==1 then pad:WaitForChild("Cap") else pad:FindFirstChild("Cap"))
			if cap then
				local buy=self.prompt(cap,"购买"..E.SLOT_NAMES[slot])
				buy.MaxActivationDistance=6
				buy.Triggered:Connect(function() self:command("buy",slot,k) end)
				self.padPrompts[buy]={slot=slot,k=k,pad=pad}
			end
		end
	end
	-- Recycling shop (shop slot 1, T6): the art's ShopPrompt part when it exists, the shutter until then
	local shop=self.home:WaitForChild("ShopSlots"):WaitForChild("Shop_1")
	self.sellPrompt=self.prompt(shop:FindFirstChild("ShopPrompt") or shop:WaitForChild("Shutter"),"回收站 · 出售部件")
	self.sellPrompt.MaxActivationDistance=10
	self.sellPrompt.Triggered:Connect(function() self:open("sell") end)
	-- Egg stand (shop slot 2, T7): the art's ShopPrompt part when it exists, the shutter until then
	local eggShop=self.home.ShopSlots:WaitForChild("Shop_2")
	self.eggPart=eggShop:FindFirstChild("ShopPrompt") or eggShop:WaitForChild("Shutter")
	self.eggPrompt=self.prompt(self.eggPart,"蛋台 · 抽维修机器人")
	self.eggPrompt.MaxActivationDistance=10
	self.eggPrompt.Triggered:Connect(function() self:open("egg") end)
	-- Gift stand (shop slot 3, T9): the Robux page; the art's ShopPrompt part when it exists, the shutter until then
	local giftShop=self.home.ShopSlots:WaitForChild("Shop_3")
	self.giftPrompt=self.prompt(giftShop:FindFirstChild("ShopPrompt") or giftShop:WaitForChild("Shutter"),"礼包台 · Robux")
	self.giftPrompt.MaxActivationDistance=10
	self.giftPrompt.Triggered:Connect(function() self:open("robux") end)
	self.oddsSign=self.rollArea:FindFirstChild("OddsSign")
	self.rollPrompt.Triggered:Connect(function() self:command("roll") end)
	self.upPrompt.Triggered:Connect(function() self:open("upgrade") end)
	self.progress=textBox(self.gui,"木星航线",nil)
	self.progress.Position=UDim2.fromScale(.015,.16)
	self.progress.Size=UDim2.new(.24,0,0,26)
	self.progress.AutomaticSize=Enum.AutomaticSize.None
	self.progress.TextScaled=true
	self.bagButton=textBox(self.gui,"背包",function() self:open("bag") end)
	self.bagButton.AutomaticSize=Enum.AutomaticSize.None
	self.bagButton.Position=UDim2.fromScale(.015,.09)
	self.bagButton.Size=UDim2.fromOffset(66,32)
	self.robotButton=textBox(self.gui,"机器人",function() self:open("robots") end)
	self.robotButton.AutomaticSize=Enum.AutomaticSize.None
	self.robotButton.Position=UDim2.new(.015,72,.09,0)
	self.robotButton.Size=UDim2.fromOffset(76,32)
	-- Index (T8): its own panel; claiming a node goes through self:command
	self.indexView=require(script.Parent:WaitForChild("IndexView")).new(self)
	self.indexButton=textBox(self.gui,"图鉴",function() self:close() self.indexView:toggle() end)
	self.indexButton.AutomaticSize=Enum.AutomaticSize.None
	self.indexButton.Position=UDim2.new(.015,154,.09,0)
	self.indexButton.Size=UDim2.fromOffset(66,32)
	-- T13: one-time hint after the guide (the arrow points at its target); clicking dismisses it for good
	self.hintButton=textBox(self.gui,"",function() if self.hintKey then self:command("dismissHint",self.hintKey) end end)
	self.hintButton.Name="HintTip"
	self.hintButton.AutomaticSize=Enum.AutomaticSize.None
	self.hintButton.Position=UDim2.fromScale(.015,.205)
	self.hintButton.Size=UDim2.new(.3,0,0,34)
	self.hintButton.Visible=false
	if Run:IsStudio() then
		self.testButton=textBox(self.gui,"测试配置",function() self:open("test") end)
		self.testButton.Name="TestConfig"
		self.testButton.AnchorPoint=Vector2.new(1,0)
		self.testButton.Position=UDim2.fromScale(.985,.09)
		self.testButton.AutomaticSize=Enum.AutomaticSize.None
		self.testButton.Size=UDim2.fromOffset(96,34)
	end
	self.panel=box(self.gui,"Frame","WorkshopPanel")
	style.apply(self.panel)
	self.panel.BackgroundTransparency=.08
	local scroll=Instance.new("ScrollingFrame",self.panel)
	scroll.Name="Contents"
	scroll.Size=UDim2.new(1,-16,1,-16)
	scroll.Position=UDim2.fromOffset(8,8)
	scroll.ScrollBarThickness=4
	scroll.BackgroundTransparency=1
	scroll.BorderSizePixel=0
	scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
	scroll.CanvasSize=UDim2.new()
	self.scroll=scroll
	local layout=Instance.new("UIListLayout",scroll)
	layout.Padding=UDim.new(0,5)
	layout.SortOrder=Enum.SortOrder.LayoutOrder
	self.panel.Visible=false
	self.arrow,self.arrowText=billboard(self.bay.Turntable,"GuideArrow")
	self.arrowText.Text="▼"
	self.arrow.Enabled=false
	self.streakSign,self.streakText=billboard(self.upPart,"CatchRecord")
	self.streakSign.StudsOffsetWorldSpace=Vector3.new(0,3,0)
	self.streakSign.Size=UDim2.fromOffset(150,27)
	self.streakSign.MaxDistance=40
	local nextCheck=0
	Run.RenderStepped:Connect(function()
		if os.clock()>=nextCheck then
			nextCheck=os.clock()+.12
			self:controls()
		end
		if self.arrow.Enabled then self.arrow.StudsOffsetWorldSpace=Vector3.new(0,6+.5*math.sin(os.clock()*4),0) end
	end)
	self.coins.Changed:Connect(function() if self.mode then self:render() end end)
	self:controls()
	return self
end
function View:hint()
	if self.data and self.data.guide=="tank" and self.data.staged.tank==2 then return "大燃料舱已装入 · 点组装，再去发射台" end
	return self.data and guidance[self.data.guide] or "正在载入进度…"
end
function View:controls()
	local w=self.data
	local idle=w and self.idle() and not self.busy and not self.mode and not self.animating
	local free=idle and self.flights.Value>0
	self.bagButton.Visible=free==true
	self.robotButton.Visible=free==true
	self.indexButton.Visible=free==true
	if not free and self.indexView.open and not self.busy then self.indexView:close() end
	self.progress.Visible=free==true
	if self.testButton then self.testButton.Visible=idle==true and not self.gui.Action.Visible end
	self.assemblePrompt.ActionText=w and w.pad and "打开组装舱" or "组装基础火箭"
	local nearest,best=nil,math.huge
	local character=Players.LocalPlayer.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	local function consider(prompt,available)
		if not available or not root then return end
		local distance=(root.Position-prompt.Parent.Position).Magnitude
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
		if offer then p.ActionText=("%s · %d 金币"):format(E.PART_NAMES[at.slot][tier],E.PRICE[at.slot][tier]) end
	end
	for _,p in {self.assemblePrompt,self.padPrompt,self.rollPrompt,self.upPrompt,self.sellPrompt,self.eggPrompt,self.giftPrompt} do p.Enabled=p==nearest end
	for p in self.padPrompts do p.Enabled=p==nearest end
	local target
	if idle then
		if w.guide=="assembly" or w.guide=="tank" then target=self.bay.Turntable
		elseif w.guide=="launch" or w.guide=="second" then target=self.pad
		elseif w.guide=="roll" then target=self.rollPart
		elseif w.guide=="egg" then target=self.eggPart end
	end
	local hint=free and Workshop.hint({workshop=w,coins=self.coins.Value})
	self.hintKey=hint and hint.key
	self.hintButton.Visible=hint~=nil and hint~=false
	if hint then
		self.hintButton.Text=hint.text.."  ×"
		target=target or (if hint.target=="upgrade" then self.upPart else self.rollPart)
	end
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
	self:controls()
end
local function planetName(key) return E.PLANETS[E.PLANET_INDEX[key]].name end
local function route(p)
	if p.route~="orbit" then return "无法入轨" end
	local result={}
	for _,leg in p.legs do table.insert(result,leg.flyby and planetName(leg.body) or (planetName(leg.body).." ×"..leg.orbits)) end
	return table.concat(result," → ")
end
local function oddsText(odds)
	local parts={}
	for i,p in odds do
		local pct=p*100
		table.insert(parts,("%s %s%%"):format(E.TIER_NAMES[i],if pct>=10 then ("%d"):format(math.round(pct)) else ("%.1f"):format(pct)))
	end
	return table.concat(parts," · ")
end
-- A Robux pass row (T9): owned ✓, or a button that asks the server (real prompt, or the Studio testGrant)
local function passRow(self,row,key)
	local has=self.passes and self.passes[key]
	local item=row(("Robux · %s通行证 · %s%s"):format(E.PASS_NAMES[key],E.PASS_TEXT[key],has and " · 已拥有 ✓" or (" · %d R$"):format(E.PASS_ROBUX[key])),
		function() self.robux("pass",key) end,not has or Run:IsStudio())
	style.apply(item,has and "emerald" or "amber")
	return item
end
-- Roll upgrade rows (T4): luck and pads, shown under the roll results (the art's S2 holo board mirrors them later)
local function upgradeRows(self,row,w)
	local luck,rolls=E.LUCK[w.luckLv],E.ROLLS[w.rollsLv]
	local nextLuck,nextRolls=E.LUCK[w.luckLv+1],E.ROLLS[w.rollsLv+1]
	row(("幸运 %gx → %s"):format(luck.mult,nextLuck and ("%gx"):format(nextLuck.mult) or "已满级"),function() self:command("upgradeLuck") end,
		luck.cost~=nil and luck.cost<=self.coins.Value)
	if luck.cost then row(("升级幸运 · %d 金币%s"):format(luck.cost,luck.cost>self.coins.Value and (" · 还差 %d"):format(luck.cost-self.coins.Value) or "")) end
	row(("点位 %d → %s"):format(rolls.pads,nextRolls and tostring(nextRolls.pads) or "已满级（Robux 可再 +1）"),function() self:command("upgradeRolls") end,
		rolls.cost~=nil and rolls.cost<=self.coins.Value)
	if rolls.cost then row(("升级点位 · %d 金币%s"):format(rolls.cost,rolls.cost>self.coins.Value and (" · 还差 %d"):format(rolls.cost-self.coins.Value) or "")) end
	passRow(self,row,"luck2")
	passRow(self,row,"extraPad")
end
local function difference(w,slot,tier)
	local eq=table.clone(Rules.basic)
	for s,value in w.staged do eq[s]=value end
	local base=Rules.performance(eq)
	eq[slot]=tier
	local nextPlan=Rules.performance(eq)
	if nextPlan.route=="ground" then return ("无法起飞 · 推重比 %.2f"):format(nextPlan.twr) end
	return ("Δv %+d · 金币/趟 %+d"):format(math.round((nextPlan.dv or 0)-(base.dv or 0)),(nextPlan.coins or 0)-(base.coins or 0))
end
function View:render()
	local mode,w=self.mode,self.data
	if not mode or not w then return end
	local portrait=workspace.CurrentCamera.ViewportSize.X<650
	self.panel.Size=if portrait then UDim2.fromScale(.96,.56) else UDim2.fromScale(.43,.70)
	self.panel.Position=if portrait then UDim2.fromScale(.02,.42) else UDim2.fromScale(.55,.20)
	for _,child in self.scroll:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	local order=0
	local function row(label,fn,enabled)
		local item=textBox(self.scroll,label,fn,enabled)
		order+=1
		item.LayoutOrder=order
		return item
	end
	local dismiss=function() self:close() self.tell(self:hint()) end
	row(mode=="unlock" and "返回组装舱" or "关闭 ×",mode=="unlock" and function() self:open("bay") end or dismiss)
	if mode=="test" then
		row(("测试配置   ·   %d 金币   ·   支架 L%d   ·   最远 %s"):format(self.coins.Value,w.level,self.maxDest>0 and E.PLANETS[self.maxDest].name or "—"))
		local function choices(labels,callback,current)
			local bar=Instance.new("Frame")
			order+=1
			bar.LayoutOrder=order
			bar.BackgroundTransparency=1
			bar.Size=UDim2.new(1,-6,0,40)
			bar.Parent=self.scroll
			for i,label in labels do
				local item=textBox(bar,label,function() callback(i) end,i~=current and not self.busy)
				item.AutomaticSize=Enum.AutomaticSize.None
				item.Position=UDim2.fromScale((i-1)/#labels,0)
				item.Size=UDim2.new(1/#labels,-3,1,0)
				if i==current then style.apply(item,"boost") end
			end
		end
		row("试飞配装 · 选择后自动组装并运上发射台")
		for _,pl in E.PLANETS do
			local kit=Workshop.testKits[pl.key]
			local perf=Rules.performance(kit)
			row(("%s  ·  Δv %d  ·  %s  ·  %.1f 秒"):format(pl.name,math.round(perf.dv),route(perf),perf.duration),
				function() self:command("testKit",pl.key) end,not self.busy)
		end
		row("回收支架 · "..E.BRACKET[w.level].name)
		local levels={}
		for i in E.BRACKET do levels[i]="L"..i end
		choices(levels,function(i) self:command("testLevel",nil,i) end,w.level)
		row(("幸运 · %gx"):format(E.LUCK[w.luckLv].mult))
		local luckLabels={}
		for i,lv in E.LUCK do luckLabels[i]=("%gx"):format(lv.mult) end
		choices(luckLabels,function(i) self:command("testLuck",nil,i) end,w.luckLv)
		row("点位 · 每个部位的部件台数")
		local rollLabels={}
		for i,lv in E.ROLLS do rollLabels[i]=tostring(lv.pads) end
		choices(rollLabels,function(i) self:command("testRolls",nil,i) end,w.rollsLv)
		row("星鲲巡游 · 全服事件",function() self:command("testEvent") end,not self.busy)
		row("Robux 测试购买（商品 ID 未填时直接模拟成功，通行证再点取消）",function() self:open("robux") end)
		row("领取测试金币")
		local labels={}
		for i,amount in Workshop.testCoins do labels[i]="+"..amount end
		choices(labels,function(i) self:command("testCoins",nil,Workshop.testCoins[i]) end)
	elseif mode=="unlock" then
		local jupiter=E.PLANETS[E.PLANET_INDEX.jupiter]
		row("新星球已解锁 · 木星")
		row(("掠过月球、火星，直飞木星\n每圈基础收益 %d 金币\n继续提高 Δv 可增加木星圈数（2–3 圈）"):format(jupiter.base))
	elseif mode=="upgrade" then
		local lv=E.BRACKET[w.level]
		row(("L%d %s · 回收 %d + 分成 %d%% · 完美窗口 %.2f 秒"):format(w.level,lv.name,lv.bonus,math.round(lv.share*100),lv.win))
		if lv.cost then
			local nextLv=E.BRACKET[w.level+1]
			row(("下一级 · %s · 回收 %d + 分成 %d%% · 完美窗口 %.2f 秒"):format(nextLv.name,nextLv.bonus,math.round(nextLv.share*100),nextLv.win))
			local gap=lv.cost-self.coins.Value
			row(gap>0 and ("还差 %d 金币"):format(gap) or ("升级 · %d 金币"):format(lv.cost),function() self:command("upgrade") end,gap<=0)
		else row("支架已满级") end
	elseif mode=="roll" then
		local ctx=self.ctx
		local short=false
		row(("免费 Roll · 幸运 %gx · 每个部位 %d 座台\n%s"):format(ctx.luck,ctx.pads,oddsText(ctx.odds)))
		for _,slot in Parts.SLOTS do
			for k,tier in w.offers[slot] or {} do
				local price=E.PRICE[slot][tier]
				local owned=w.bag[slot.."_"..tier] or 0
				local sold=w.sold[slot][k]
				-- Lure: high tiers are offered even when the player can't afford them yet (coin packs arrive in T9)
				if not sold and tier>1 and price>self.coins.Value then short=true end
				local status=if sold then "已入包" elseif tier==1 then "不限量" elseif price>self.coins.Value then ("还差 %d 金币 · 获取金币"):format(price-self.coins.Value) else ("购买 %d 金币"):format(price)
				row(("%s%s · %s · %s · 已有 %s\n%s"):format(#w.offers[slot]>1 and ("台 %d · "):format(k) or "",E.TIER_NAMES[tier],E.PART_NAMES[slot][tier],status,tier==1 and "∞" or owned,difference(w,slot,tier)),
					function() self:command("buy",slot,k) end,not sold and tier>1 and price<=self.coins.Value)
			end
		end
		if short then
			local get=row("金币不够？获取金币（Robux）",function() self:open("robux") end)
			style.apply(get,"amber")
		end
		row("再 Roll 一次",function() self:command("roll") end)
		upgradeRows(self,row,w)
	elseif mode=="egg" or mode=="robots" then
		local bots=self.bots or {robots={},equipped={},slots=1,bonus={coin=0,luck=0}}
		if w.guide=="egg" then row("跳过引导 · 以后再抽",function() self:command("skipEgg") end) end
		row(("维修机器人 · 已装备 %d / %d · 金币 +%d%% · 幸运 +%gx\n坠毁时由装备中稀有度最高的机器人来修火箭"):format(#bots.equipped,bots.slots,math.round(bots.bonus.coin*100),bots.bonus.luck))
		if mode=="egg" then
			for _,egg in E.EGGS do
				local odds={}
				for rarity,o in egg.odds do table.insert(odds,("%s %g%% 金币+%d%%%s"):format(E.RARITY_NAMES[rarity],o.p*100,math.round(o.coin*100),o.luck>0 and (" 幸运+%gx"):format(o.luck) or "")) end
				local open=(self.maxDest or 0)>=egg.unlock
				row(("%s · %s\n%s"):format(egg.name,open and ("%d 金币 / 个"):format(egg.price) or ("飞到%s解锁"):format(E.PLANETS[egg.unlock].name),table.concat(odds,"   ")))
				if open then
					local bar=Instance.new("Frame")
					order+=1
					bar.LayoutOrder=order
					bar.BackgroundTransparency=1
					bar.Size=UDim2.new(1,-6,0,40)
					bar.Parent=self.scroll
					for i,n in E.HATCH_COUNTS do
						local price=egg.price*n
						local gap=price-self.coins.Value
						local item=textBox(bar,gap>0 and ("抽 %d · 还差 %d"):format(n,gap) or ("抽 %d · %d 金币"):format(n,price),function() self:command("hatch",egg.key,n) end,gap<=0 and not self.busy)
						item.AutomaticSize=Enum.AutomaticSize.None
						item.Position=UDim2.fromScale((i-1)/#E.HATCH_COUNTS,0)
						item.Size=UDim2.new(1/#E.HATCH_COUNTS,-3,1,0)
						if gap<=0 then style.apply(item,"gold") end
					end
				end
			end
		end
		-- Equipped first, then by rarity and coin bonus
		local list=table.clone(bots.robots)
		local on={}
		for _,uid in bots.equipped do on[uid]=true end
		table.sort(list,function(a,b)
			local ia,ib=Robots.info(a.id),Robots.info(b.id)
			if (on[a.uid]==true)~=(on[b.uid]==true) then return on[a.uid]==true end
			if ia.rarity~=ib.rarity then return ia.rarity>ib.rarity end
			if ia.coin~=ib.coin then return ia.coin>ib.coin end
			return tonumber(a.uid)<tonumber(b.uid)
		end)
		if #list==0 then row("还没有机器人 · 在蛋台抽取") end
		for _,r in list do
			local info=Robots.info(r.id)
			local label=("%s · 金币 +%d%%%s · %s"):format(info.name,math.round(info.coin*100),info.luck>0 and (" · 幸运 +%gx"):format(info.luck) or "",on[r.uid] and "已装备 · 点击卸下" or "点击装备")
			local item=row(label,function() self:command(on[r.uid] and "unequip" or "equip",r.uid) end,on[r.uid] or #bots.equipped<bots.slots)
			if on[r.uid] then style.apply(item,"boost") end
		end
		passRow(self,row,"robotSlot")
	elseif mode=="robux" then
		-- T9 Robux page: the four passes, then the coin packs of the farthest planet reached
		row("Robux 礼包台 · 通行证永久生效，金币包按已到达的最远星球发放")
		for _,key in E.PASS_ORDER do passRow(self,row,key) end
		local tier=E.COIN_PACKS[math.max(1,self.maxDest or 0)]
		for size,amount in tier do
			local item=row(("%s · +%d 金币 · %d R$"):format(E.COIN_PACK_NAMES[size],amount,E.COIN_PACK_ROBUX[size]),function() self.robux("coins",size) end)
			style.apply(item,"gold")
		end
	elseif mode=="sell" then
		row(("回收站 · 按原价 %d%% 回收 · 基础件、待组装和发射台上的件不可卖"):format(math.round(E.SELL_RATE*100)))
		local dupes=Workshop.duplicates(w)
		local total=0
		for _,item in dupes do total+=item.coins end
		local all=row(#dupes>0 and ("一键出售重复件 · 每种留 1 件 · +%d 金币"):format(total) or "没有重复的部件",function() self:command("sellDuplicates") end,#dupes>0)
		if #dupes>0 then style.apply(all,"gold") end
		for _,slot in Parts.SLOTS do
			for tier=2,E.TIERS do
				local owned=w.bag[slot.."_"..tier] or 0
				local free=Workshop.sellable(w,slot,tier)
				local inUse=if w.staged[slot]==tier or (w.pad and w.pad[slot]==tier) then " · 使用中" else ""
				if owned>0 or w.staged[slot]==tier then
					row(("%s %s · 背包 %d%s\n出售 1 件 +%d 金币"):format(E.TIER_NAMES[tier],E.PART_NAMES[slot][tier],owned,inUse,Workshop.sellPrice(slot,tier)),
						function() self:command("sell",slot.."_"..tier,1) end,free>0)
				end
			end
		end
	else
		local editable=mode=="bay"
		local p,reason=Workshop.preview(w.staged)
		row(editable and "组装舱 · 待组装" or "背包 · 前往组装舱可装配 · 回收站可出售")
		if editable then
			row(p and (("推重比 %.2f · 干重 %.1f / 湿重 %.1f t · Δv %d\n%s"):format(p.twr,p.dry,p.wet,math.round(p.dv or 0),reason or (route(p)..(" · %d 金币 / %.1f 秒"):format(p.coins,p.duration)))) or reason)
			if p and p.ideal then row(("理想 Δv %d  − 重力 %d  − 阻力 %d  − 姿态 %d"):format(math.round(p.ideal),math.round(p.gravity),math.round(p.drag),math.round(p.stability))) end
		end
		for _,slot in Parts.SLOTS do
			local selected=w.staged[slot]
			row((slot==self.tab and "▾ " or "▸ ")..E.SLOT_NAMES[slot].."  ·  "..(selected and E.PART_NAMES[slot][selected] or "空槽"),function() self.tab=slot self:render() end)
			if slot==self.tab then
				for tier=1,E.TIERS do
					local count=w.bag[slot.."_"..tier] or 0
					row(("%s · %s  |  %s"):format(E.PART_NAMES[slot][tier],tier==1 and "∞" or ("×"..count),difference(w,slot,tier)),function() self:command("stage",slot,tier) end,editable and self.flights.Value>0 and selected~=tier and (tier==1 or count>0))
				end
				if editable and selected and self.flights.Value>0 then row("移出"..E.SLOT_NAMES[slot],function() self:command("stage",slot,0) end) end
			end
		end
		if editable then
			local go=row(reason or "组装并运上发射台",function() self:command("assemble") end,reason==nil)
			if not reason then style.apply(go,"ember") go.FontFace=style.heavy end
		end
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
				Parts.setState(pad,{mode=mode,tier=tier,price=tier and E.PRICE[slot][tier],name=tier and E.PART_NAMES[slot][tier]},{homeColor=self.color})
			end
		end
	end
	-- The odds sign shows the odds for the current total luck (paid random items must publish their odds)
	local label=self.oddsSign and self.oddsSign:FindFirstChild("TextLabel",true)
	if label and self.ctx then
		for _,t in self.oddsSign:GetDescendants() do
			if t:IsA("TextLabel") and t.Text:find("%%") then t.Text=oddsText(self.ctx.odds) end
		end
	end
end
function View:padsUnlocked(pads)
	-- Art F3 plays the floor-slide / pad-rise show here; until then a callout and the unlock chord
	sound.chord("unlock")
	self.tell(("点位升级 · 每个部位 %d 座部件台，下次 Roll 生效"):format(pads))
end
function View:update(w,op,slot,reason,streak,best,maxDest,ctx,bots,index,passes)
	local prev=self.data
	self.passes=passes or self.passes
	local prevBots=self.bots
	self.bots=bots or self.bots
	self.indexView:update(index,maxDest)
	self.data=w
	self.maxDest=maxDest or 0
	self.ctx=ctx or Workshop.context({workshop=w})
	self.busy=false
	local p=Workshop.preview(w.staged) or Rules.performance(w.pad or Rules.basic)
	-- Next planet beyond the farthest one reached, and how far the staged rocket gets towards it
	local target=E.PLANETS[math.max(self.maxDest,p.destIndex or 0)+1]
	self.progress.Text=if target then ("下一站 %s  Δv %d / %d"):format(target.name,math.round(p.dv or 0),target.dv) else "六颗星  ✓ 全部到达"
	self.streakText.Text=("连续完美 %d · 最佳 %d"):format(streak,best)
	if op=="error" then self.tell(reason) self:render() self:controls() return end
	if op=="init" then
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
		self.tell(w.rolls==1 and "首抽赠送 · 大燃料舱已入包，回组装舱替换基础燃料舱" or "部件已揭晓")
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
		self.tell("已购买 · "..E.PART_NAMES[slot][w.offers[slot][k]].."已入背包")
	elseif op=="testKit" then
		self:close()
		self:staging()
		JR.setUnlocked(w.jupiter and 1 or 0)
	elseif op=="testLevel" then
		self.tell(("测试支架已切换到 L%d · %s"):format(w.level,E.BRACKET[w.level].name))
	elseif op=="testLuck" or op=="upgradeLuck" then
		if op=="upgradeLuck" then sound.chord("unlock") end
		self:offers()
		self.tell(("总幸运 %gx · 概率牌已更新"):format(self.ctx.luck))
	elseif op=="sell" or op=="sellDuplicates" then
		sound.play("buy")
		self.tell(op=="sell" and "已出售 · 金币已到账" or "重复件已全部出售")
	elseif op=="hatch" then
		-- Art F5 (egg-opening show) plugs in here; until then the unlock chord and the names of the new robots
		sound.chord("unlock")
		local old={}
		for _,r in prevBots and prevBots.robots or {} do old[r.uid]=true end
		local names={}
		for _,r in self.bots.robots do if not old[r.uid] then table.insert(names,Robots.info(r.id).name) end end
		self.tell("抽到 · "..table.concat(names,"、"))
		if self.mode=="egg" then self.mode="robots" end
	elseif op=="claimIndex" then
		sound.chord("unlock")
		local b=index and index.bonus
		self.tell(b and ("图鉴加成 · 金币 +%d%%%s"):format(math.round(b.coin*100),b.luck>0 and (" · 幸运 +%gx"):format(b.luck) or "") or "已领取")
	elseif op=="equip" or op=="unequip" then
		sound.play("buy")
	elseif op=="skipEgg" then
		self:close()
		self.tell(self:hint())
	elseif op=="testCoins" then
		self.tell("测试金币已到账")
	elseif op=="grant" then
		sound.chord("claim")
		self.tell("购买成功 · 已到账")
	elseif op=="passes" then
		self.tell("通行证已更新")
	elseif op=="testEvent" then
		self.tell("测试 · 星鲲 5 秒后出现，先发射火箭")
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
			self.tell("木星进入射程！")
			task.wait(1)
			sound.chord("unlock")
			JR.play({camera=true})
			self.animating=false
			self:open("unlock")
		end
	elseif op=="upgrade" then sound.chord("unlock") self.tell(("支架已升级至 L%d"):format(w.level))
	end
	self:render()
	self:controls()
end
return View
