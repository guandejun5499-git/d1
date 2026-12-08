--[[
	FxReviewDemo · F8 / F9 / F11 验收演示（StarterPlayerScripts.FxReviewDemo，美术，12-03；发布前随验收台一起删）
	只在 Workspace 属性 FxReview = true 时工作。三种触发方式都只在本地放演出，不改数据：
	  · 验收台 _FxReview 上的三个按钮（ClickDetector，名字 FxDemo_Sell / FxDemo_Index / FxDemo_Potion）
	  · 键盘 8 / 9 / 0
	F8：在最近的回收站（ShopKind = "sell"）放一次出售（3 颗光点 + 1,240 金币；Shift+8 = 卖出所有重复件）
	F9：屏幕下方弹出一条演示进度条，先 1.5 s「可领取」，再领 25% 节点；Shift+9 = 100% 节点（多飞一枚三叶草）
	F11：本地把自己的 LuckPotionUntil 设成 30 s 后（PotionAura 接手：光环、喝下爆点、计时图标，最后 10 s 闪烁）
	金币计数器：用 HUD 里的 CoinCounter；没有就临时生成一个演示计数器。
]]
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local SH = game.ReplicatedStorage:WaitForChild("OrbitShared")
local Style = require(SH:WaitForChild("UIStyle"))
local R = Style.R

local busy = false
local demoGui

local function enabled() return workspace:GetAttribute("FxReview") == true end

local function gui()
	if demoGui and demoGui.Parent then return demoGui end
	demoGui = Instance.new("ScreenGui")
	demoGui.Name, demoGui.ResetOnSpawn, demoGui.IgnoreGuiInset, demoGui.DisplayOrder = "_FxReviewDemo", false, true, 40
	demoGui.Parent = player:WaitForChild("PlayerGui")
	return demoGui
end

local function counter()
	local pg = player:WaitForChild("PlayerGui")
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("GuiObject") and (d.Name == "CoinCounter" or d:GetAttribute("HudCoinCounter") == true) and d.Visible then return d end
	end
	local f = gui():FindFirstChild("CoinCounter")
	if f then return f end
	f = Instance.new("Frame")
	f.Name, f.Position, f.Size = "CoinCounter", UDim2.fromOffset(16, 70), UDim2.fromOffset(230, 56)
	f.Parent = gui()
	R.counter(f):set(12500)
	return f
end

local function nearestSell()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local best, bd = nil, math.huge
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("ShopKind") == "sell" and d:FindFirstChild("SellMouth", true) then
			local dist = hrp and (d:GetPivot().Position - hrp.Position).Magnitude or 0
			if dist < bd then best, bd = d, dist end
		end
	end
	return best
end

local function sell(all)
	local SellShow = require(SH:WaitForChild("SellShow"))
	local shop = nearestSell()
	if not shop then return end
	SellShow.play({
		shop = shop, counter = counter(), coins = all and 18600 or 1240, all = all,
		items = { { color = Color3.fromHex("2F8CFF"), count = 2 }, { color = Color3.fromHex("FFC53D"), count = 1 }, { color = Color3.fromHex("A45CFF"), count = 1 } },
	})
end

local function index(full)
	local IndexShow = require(SH:WaitForChild("IndexShow"))
	local panel = Instance.new("Frame")
	panel.Name, panel.AnchorPoint, panel.Position, panel.Size = "IndexDemo", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -40), UDim2.fromOffset(620, 110)
	panel.Parent = gui()
	R.panel(panel, nil, { close = false })
	local barF = Instance.new("Frame")
	barF.Position, barF.Size, barF.ZIndex = UDim2.fromOffset(40, 34), UDim2.new(1, -80, 0, 22), 3
	barF.Parent = panel
	local bar = R.progress(barF, { { f = 0.25, text = "+3%" }, { f = 0.5, text = "+6%" }, { f = 0.75, text = "+10%" }, { f = 1, text = "+15%" } })
	local idx = full and 4 or 1
	local states = { "done", "lock", "lock", "lock" }
	if full then states = { "done", "done", "done", "ready" } else states[1] = "ready" end
	bar:set(full and 1 or 0.3, states)
	local luck
	if full then
		luck = Instance.new("Frame")
		luck.Name, luck.Position, luck.Size = "LuckDemo", UDim2.fromOffset(16, 134), UDim2.fromOffset(150, 44)
		luck.Parent = gui()
		R.counter(luck)
		luck.Icon_coins.Image = R.ICONS.clover
		luck.Value.Text = "1.5x"
		luck.Value.TextColor3 = R.GREEN
	end
	local node = bar.nodes[idx].frame
	local stop = IndexShow.ready(node)
	task.wait(1.5)
	stop()
	IndexShow.claim({ node = node, text = full and "+15%" or "+3%", counter = counter(), luck = luck })
	task.wait(1)
	panel:Destroy()
	if luck then luck:Destroy() end
end

local function potion()
	player:SetAttribute("LuckPotionUntil", workspace:GetServerTimeNow() + 30)
end

local function run(fn, ...)
	if busy or not enabled() then return end
	busy = true
	local ok, err = pcall(fn, ...)
	if not ok then warn("[FxReviewDemo] ", err) end
	busy = false
end

UIS.InputBegan:Connect(function(io, gp)
	if gp then return end
	local shift = UIS:IsKeyDown(Enum.KeyCode.LeftShift)
	if io.KeyCode == Enum.KeyCode.Eight then run(sell, shift)
	elseif io.KeyCode == Enum.KeyCode.Nine then run(index, shift)
	elseif io.KeyCode == Enum.KeyCode.Zero then run(potion) end
end)

-- 验收台按钮
local function hook(cd)
	local n = cd.Parent and cd.Parent.Name
	if n == "FxDemo_Sell" then cd.MouseClick:Connect(function() run(sell, false) end)
	elseif n == "FxDemo_SellAll" then cd.MouseClick:Connect(function() run(sell, true) end)
	elseif n == "FxDemo_Index" then cd.MouseClick:Connect(function() run(index, false) end)
	elseif n == "FxDemo_Index100" then cd.MouseClick:Connect(function() run(index, true) end)
	elseif n == "FxDemo_Potion" then cd.MouseClick:Connect(function() run(potion) end) end
end
for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("ClickDetector") then hook(d) end end
workspace.DescendantAdded:Connect(function(d) if d:IsA("ClickDetector") then hook(d) end end)
