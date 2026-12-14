-- FuseStation · 熔合炉闲置光点开关（StarterPlayer.StarterPlayerScripts）—— 美术 12-12
-- 找带 FuseStation 标签的熔合炉，镜头 120 格内、且不是邻居简化版（LOD = Lite）时开 FuseFX.idle，出了范围就停。
-- 光柱呼吸、粉环转、金件转 + 浮由 RocketFX 的标签负责；金件换成什么由逻辑调 FuseFX.setProduct，这里不读存档。

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FuseFX = require(ReplicatedStorage:WaitForChild("OrbitShared"):WaitForChild("FuseFX"))
local NEAR = 120

local stations = {}
local function add(inst)
	if inst:IsA("Model") then stations[inst] = true end
end
for _, inst in ipairs(CollectionService:GetTagged("FuseStation")) do add(inst) end
CollectionService:GetInstanceAddedSignal("FuseStation"):Connect(add)
CollectionService:GetInstanceRemovedSignal("FuseStation"):Connect(function(inst)
	stations[inst] = nil
	FuseFX.stopIdle(inst)
end)

while true do
	local cam = workspace.CurrentCamera
	local p = cam and cam.CFrame.Position
	for s in pairs(stations) do
		if s.Parent and p and s:GetAttribute("LOD") ~= "Lite" and (s:GetPivot().Position - p).Magnitude < NEAR then
			FuseFX.idle(s)
		else
			FuseFX.stopIdle(s)
		end
	end
	task.wait(0.5)
end
