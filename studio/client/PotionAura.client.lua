--[[
	PotionAura · F11 幸运药水光环（StarterPlayerScripts.PotionAura，美术，12-03）
	监听所有玩家的属性 LuckPotionUntil（服务器写，workspace:GetServerTimeNow() 时间）：
	  有效期内给该玩家角色挂 PotionFX.aura（别的玩家也看得到）；属性变大（新喝一瓶）且玩家在线时放一次 PotionFX.burst。
	  本地玩家：屏幕左侧金币计数器下方的增益栏里出现计时图标（PotionFX.slot），倒计时，结束缩小淡出。
	金币计数器：PlayerGui 里名字叫 CoinCounter、或带属性 HudCoinCounter = true 的 GuiObject（逻辑会话的 HUD 给一个即可）；
	  找不到时增益栏放在屏幕左侧 (16, 140)。
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local PF = require(game.ReplicatedStorage:WaitForChild("OrbitShared"):WaitForChild("PotionFX"))

local function now() return workspace:GetServerTimeNow() end

local auras = {} -- [player] = { h = aura handle, untilT }
local hud = nil  -- { sg, bar, slot, untilT, total }

local function findCounter()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("GuiObject") and (d.Name == "CoinCounter" or d:GetAttribute("HudCoinCounter") == true) then return d end
	end
	return nil
end

local function ensureHud()
	if hud and hud.sg.Parent then return hud end
	local sg = Instance.new("ScreenGui")
	sg.Name, sg.ResetOnSpawn, sg.IgnoreGuiInset, sg.DisplayOrder = "BuffHud", false, true, 5
	sg.Parent = player:WaitForChild("PlayerGui")
	local counter = findCounter()
	local bar = PF.buffBar(sg, counter)
	if not counter then bar.Position = UDim2.fromOffset(16, 140) end
	hud = { sg = sg, bar = bar }
	return hud
end

local function refresh(plr, isJoin)
	local untilT = plr:GetAttribute("LuckPotionUntil") or 0
	local st = auras[plr] or {}
	auras[plr] = st
	local active = untilT > now()
	local ch = plr.Character
	if active and ch then
		if not st.h or not st.h.part.Parent then st.h = PF.aura(ch) end
		if not isJoin and untilT > (st.untilT or 0) + 1 then PF.burst(ch) end
	end
	st.untilT = untilT
	if plr == player and active then
		local H = ensureHud()
		if not H.slot or not H.slot.frame.Parent then
			H.slot = PF.slot(H.bar, { total = math.max(untilT - now(), 1) })
		elseif untilT > (H.untilT or 0) + 1 then
			H.slot.total = math.max(untilT - now(), H.slot.total) -- 续一瓶：总长按新的剩余算
		end
		H.untilT = untilT
	end
end

local function watch(plr)
	plr:GetAttributeChangedSignal("LuckPotionUntil"):Connect(function() refresh(plr, false) end)
	plr.CharacterAdded:Connect(function()
		local st = auras[plr]
		if st then st.h = nil end
		task.wait(0.5)
		refresh(plr, true)
	end)
	refresh(plr, true)
end

for _, p in ipairs(Players:GetPlayers()) do watch(p) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(p)
	local st = auras[p]
	if st and st.h then st.h:destroy() end
	auras[p] = nil
end)

RunService.RenderStepped:Connect(function()
	local t = now()
	for plr, st in pairs(auras) do
		if st.h then
			if t >= (st.untilT or 0) then
				st.h:destroy()
				st.h = nil
			else
				PF.auraAt(st.h, os.clock() - st.h.t0)
			end
		end
	end
	if hud and hud.slot then
		local done = PF.slotAt(hud.slot, (hud.untilT or 0) - t)
		if done then
			hud.slot.frame:Destroy()
			hud.slot = nil
		end
	end
end)
