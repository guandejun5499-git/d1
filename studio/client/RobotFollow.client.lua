-- RobotFollow (M2 T7): every client builds the equipped robots of every player from the player attribute
-- "Robots" ("moon_3,jupiter_1", written by HomeSession) and flies them behind that player's character.
-- Models: the art's RobotKit.build(id) when it exists (约定 6), a placeholder block in the rarity colour until then.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local SH=game.ReplicatedStorage:WaitForChild("OrbitShared")
local Robots=require(SH:WaitForChild("logic"):WaitForChild("Robots"))

local RARITY={Color3.fromRGB(196,204,218),Color3.fromRGB(80,170,255),Color3.fromRGB(190,110,255),Color3.fromRGB(255,196,70)}
-- Formation in the character's space: the first robot right-behind, the others fill in around it
local SLOTS={Vector3.new(3.2,2.6,3),Vector3.new(-3.2,2.6,3),Vector3.new(0,3.6,4.6),Vector3.new(5.2,3.4,5.4)}
local folder=Instance.new("Folder")
folder.Name="_RobotFollow"
folder.Parent=workspace
local crews={}

local function part(props,parent)
	local p=Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	for k,v in props do p[k]=v end
	p.Parent=parent
	return p
end
local function placeholder(id)
	local info=Robots.info(id)
	local color=RARITY[info and info.rarity or 1]
	local m=Instance.new("Model")
	local body=part({Name="Body",Size=Vector3.new(1.5,1.3,1.4),Color=color,Material=Enum.Material.SmoothPlastic},m)
	part({Name="Visor",Size=Vector3.new(1.1,.42,.1),CFrame=body.CFrame*CFrame.new(0,.15,-.72),Color=Color3.fromRGB(20,28,48),Material=Enum.Material.Glass},m)
	for _,x in {-.25,.25} do
		part({Name="Eye",Shape=Enum.PartType.Ball,Size=Vector3.new(.22,.22,.22),CFrame=body.CFrame*CFrame.new(x,.15,-.78),Color=Color3.fromRGB(120,240,255),Material=Enum.Material.Neon},m)
	end
	part({Name="Antenna",Size=Vector3.new(.1,.6,.1),CFrame=body.CFrame*CFrame.new(0,.95,0),Color=Color3.fromRGB(70,76,92)},m)
	part({Name="Tip",Shape=Enum.PartType.Ball,Size=Vector3.new(.3,.3,.3),CFrame=body.CFrame*CFrame.new(0,1.3,0),Color=color,Material=Enum.Material.Neon},m)
	part({Name="Thruster",Shape=Enum.PartType.Cylinder,Size=Vector3.new(.3,.9,.9),CFrame=body.CFrame*CFrame.new(0,-.8,0)*CFrame.Angles(0,0,math.pi/2),Color=color,Material=Enum.Material.Neon,Transparency=.3},m)
	m.PrimaryPart=body
	return m
end
local function build(id)
	local kit=SH:FindFirstChild("RobotKit")
	if kit then
		local ok,model=pcall(function() return require(kit).build(id) end)
		if ok and typeof(model)=="Instance" and model:IsA("Model") then
			for _,d in model:GetDescendants() do
				if d:IsA("BasePart") then d.Anchored,d.CanCollide,d.CanQuery,d.CanTouch=true,false,false,false end
			end
			return model
		end
	end
	return placeholder(id)
end

local function clear(crew)
	for _,bot in crew.bots do bot.model:Destroy() end
	crew.bots={}
end
local function refresh(player)
	local crew=crews[player]
	if not crew then return end
	local ids=player:GetAttribute("Robots") or ""
	if ids==crew.ids then return end
	crew.ids=ids
	clear(crew)
	for id in string.gmatch(ids,"[^,]+") do
		if #crew.bots>=#SLOTS then break end
		local model=build(id)
		model.Name=("Robot_%s_%d"):format(player.Name,#crew.bots+1)
		model.Parent=folder
		table.insert(crew.bots,{model=model,phase=math.random()*6,cf=nil})
	end
end
local function track(player)
	if crews[player] then return end
	crews[player]={ids=nil,bots={}}
	player:GetAttributeChangedSignal("Robots"):Connect(function() refresh(player) end)
	refresh(player)
end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(player)
	local crew=crews[player]
	if crew then clear(crew) crews[player]=nil end
end)
for _,p in Players:GetPlayers() do track(p) end

Run.RenderStepped:Connect(function(dt)
	local now=os.clock()
	local k=1-math.exp(-dt*6)
	for player,crew in crews do
		local character=player.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		for i,bot in crew.bots do
			if not root then
				bot.model.Parent=nil
				bot.cf=nil
			else
				bot.model.Parent=folder
				local offset=SLOTS[i]+Vector3.new(0,.35*math.sin(now*2.2+bot.phase),0)
				local at=root.CFrame:PointToWorldSpace(offset)
				local look=root.CFrame.LookVector
				local target=CFrame.lookAt(at,at+look)
				bot.cf=if bot.cf and (bot.cf.Position-at).Magnitude<60 then bot.cf:Lerp(target,k) else target
				bot.model:PivotTo(bot.cf)
			end
		end
	end
end)
