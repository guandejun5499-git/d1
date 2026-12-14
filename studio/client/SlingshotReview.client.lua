-- 12-13 美术：A 引力弹弓白模验收台的客户端演示（台子在 OrbitWorld._SlingshotReview，SlingshotDemo.build 建）。
-- 没有台子就什么都不做；验收结束连同台子一起删。
local stand = workspace:WaitForChild("OrbitWorld"):WaitForChild("_SlingshotReview", 30)
if stand then
	require(game:GetService("ReplicatedStorage"):WaitForChild("OrbitShared"):WaitForChild("SlingshotDemo")).run(stand)
end
