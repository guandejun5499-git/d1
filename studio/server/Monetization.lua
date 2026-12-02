--[[
	Monetization · Robux（ServerScriptService.Monetization，T9）
	通行证：进服查一次 UserOwnsGamePassAsync 并缓存，PromptGamePassPurchaseFinished 买到后刷新。ID 为 0（还没创建）的不查。
	开发者商品：ProcessReceipt 用存档里的 purchases[receiptId] 做幂等，写盘成功才返回 PurchaseGranted。
	  金币包：小 / 中 / 大，按已到达的最远星球发 Economy.COIN_PACKS；机器人直购：Economy.ROBOT_PRODUCTS[机器人 ID]。
	客户端请求 robux(action, arg)：action = "pass"（key）/ "coins"（1–3）/ "robot"（机器人 ID）。
	  商品 / 通行证 ID 还是 0 时：Studio 里直接模拟购买成功（testGrant，通行证再点一次取消），线上提示「商业化阶段开放」。
	Studio 另可用 Economy.TEST_PASSES 模拟已拥有。
]]
local Players = game:GetService("Players")
local MPS = game:GetService("MarketplaceService")
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.OrbitShared.logic.Economy)
local Robots = require(RS.OrbitShared.logic.Robots)
local studio = game:GetService("RunService"):IsStudio()

local M = {}
local owned = {} -- player → {key = true}
local testOwned = {} -- Studio: passes granted by testGrant
local sessionOf

function M.passes(player)
	local out = {}
	for k, v in owned[player] or {} do out[k] = v end
	if studio then
		for k, v in E.TEST_PASSES do out[k] = v end
		for k, v in testOwned[player] or {} do out[k] = v end
	end
	return out
end

local function changed(player, reason)
	local api = sessionOf and sessionOf(player)
	if api then api.refresh(player, reason) end
end

local function check(player)
	local list = {}
	for key, id in E.PASSES do
		if id ~= 0 then
			local ok, has = pcall(MPS.UserOwnsGamePassAsync, MPS, player.UserId, id)
			if ok and has then list[key] = true end
		end
	end
	owned[player] = list
	changed(player)
end

-- What a product gives, as a change of the save
local function coinPack(size)
	return function(d)
		local tier = E.COIN_PACKS[math.max(1, d.maxDest or 0)]
		d.coins += tier[size]
	end
end
local function robot(id, player)
	return function(d)
		Robots.give(d, id, M.passes(player))
	end
end

local products = {} -- product ID → function(player) → change
for size, id in E.COIN_PACK_PRODUCTS do
	if id ~= 0 then products[id] = function() return coinPack(size) end end
end
for robotId, id in E.ROBOT_PRODUCTS do
	if id ~= 0 then products[id] = function(player) return robot(robotId, player) end end
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local make = products[info.ProductId]
	local api = player and sessionOf and sessionOf(player)
	if not make or not api then return Enum.ProductPurchaseDecision.NotProcessedYet end
	if api.grant(player, info.PurchaseId, make(player)) then return Enum.ProductPurchaseDecision.PurchaseGranted end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Client request: prompt the real purchase, or simulate it in Studio while the IDs are placeholders
function M.request(player, action, arg)
	local api = sessionOf and sessionOf(player)
	if not api then return end
	if action == "pass" then
		local id = E.PASSES[arg]
		if not id then return end
		if id ~= 0 then
			if not (owned[player] or {})[arg] then MPS:PromptGamePassPurchase(player, id) end
		elseif studio then
			testOwned[player] = testOwned[player] or {}
			testOwned[player][arg] = if testOwned[player][arg] then nil else true
			changed(player, nil)
		else
			changed(player, "COMING SOON")
		end
	elseif action == "coins" or action == "robot" then
		local id, change
		if action == "coins" then
			if not E.COIN_PACKS[1][arg] then return end
			id, change = E.COIN_PACK_PRODUCTS[arg], coinPack(arg)
		else
			local data = api.data(player)
			if not data or not Robots.robux(data, arg) then changed(player, "NOT FOR SALE") return end
			id, change = E.ROBOT_PRODUCTS[arg] or 0, robot(arg, player)
		end
		if id ~= 0 then
			MPS:PromptProductPurchase(player, id)
		elseif studio then
			-- testGrant: the same grant path as ProcessReceipt with a made-up receipt
			if not api.grant(player, "test-" .. Http:GenerateGUID(false), change) then changed(player, "TEST PURCHASE NOT SAVED") end
		else
			changed(player, "COMING SOON")
		end
	end
end

function M.start(lookup)
	sessionOf = lookup
	MPS.ProcessReceipt = processReceipt
	MPS.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		if not bought then return end
		for key, pid in E.PASSES do
			if pid == id then
				owned[player] = owned[player] or {}
				owned[player][key] = true
			end
		end
		changed(player)
	end)
	Players.PlayerRemoving:Connect(function(player) owned[player], testOwned[player] = nil, nil end)
end

-- Called by the home session once the player has a home (so the refresh reaches the session)
function M.join(player)
	task.spawn(check, player)
end

return M
