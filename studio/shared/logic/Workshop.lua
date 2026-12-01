local Rules = require(script.Parent.Rules)
local E = require(script.Parent.Economy)
local Workshop = {}

-- Numeric tiers 1–5 (Economy). Bag keys identify both slot and tier.
local function adjust(w,slot,tier,delta)
	if not tier or tier <= 1 then return end
	local key = slot.."_"..tier
	w.bag[key] = (w.bag[key] or 0) + delta
end

-- Inventory invariant: every owned non-basic part is either in the bag or in a staged slot.
-- The pad is a snapshot of the staged set at assembly time, so its parts are not counted a second time.
-- Save v2 (M2) starts fresh: there is no migration from v1 saves.
function Workshop.initialize(data)
	if data.workshop then return end
	local veteran = data.flights > 0
	data.workshop = {
		revision = 0, level = 1, rolls = 0, bag = {}, pity = {}, offers = {}, sold = {},
		staged = table.clone(Rules.basic), pad = veteran and table.clone(Rules.basic) or nil,
		guide = veteran and "roll" or "assembly", jupiter = false,
	}
end

function Workshop.preview(staged)
	for _,slot in E.SLOTS do
		if not staged[slot] then return nil, "还缺"..E.SLOT_NAMES[slot] end
	end
	local p = Rules.performance(staged)
	if not p.duration then
		return p, if p.route=="ground" then ("太重 · 推重比 %.2f"):format(p.twr) else ("Δv 不足 %d，无法入轨"):format(E.PLANETS[1].dv)
	end
	return p
end

-- Loop 1 roll (3 tiers, 55 / 35 / 10). M2 five-tier odds, luck and multiple pads arrive in T4.
local function roll(w,rng)
	local pity = {}
	local first = w.rolls == 0
	for _,slot in E.SLOTS do
		if (w.pity[slot] or 0)>=E.PITY and not (first and slot=="tank") then table.insert(pity,slot) end
	end
	local guaranteed = {}
	for _=1,math.min(#pity,rng:NextInteger(1,2)) do
		guaranteed[table.remove(pity,rng:NextInteger(1,#pity))] = true
	end
	w.sold = {}
	for _,slot in E.SLOTS do
		local n = rng:NextInteger(1,100)
		local tier = if guaranteed[slot] or n>90 then 3 elseif n>55 then 2 else 1
		if first and slot=="tank" then tier=2 end
		w.offers[slot] = tier
		w.pity[slot] = if tier>=3 then 0 else (w.pity[slot] or 0)+1
	end
	w.rolls += 1
	if first then
		adjust(w,"tank",2,1)
		w.sold.tank = true
		w.guide = "tank"
		for _,slot in E.SLOTS do w.staged[slot] = w.staged[slot] or 1 end
	end
end

local function reaches(staged,index)
	local p = Rules.performance(staged)
	return p.destIndex ~= nil and p.destIndex >= index
end

function Workshop.apply(data,op,slot,tier,rng)
	local w = data.workshop
	if op=="roll" then
		if data.flights==0 then return "先完成首飞" end
		roll(w,rng)
	elseif op=="buy" then
		if not E.PRICE[slot] then return "未知部位" end
		local offer = w.offers[slot]
		if w.sold[slot] or offer~=tier or not offer or offer==1 then return "该部件不可购买" end
		local price = E.PRICE[slot][offer]
		if data.coins<price then return ("还差 %d 金币"):format(price-data.coins) end
		data.coins -= price
		w.sold[slot] = true
		adjust(w,slot,offer,1)
	elseif op=="stage" then
		if data.flights==0 then return "首飞使用预装基础件" end
		if not E.PRICE[slot] or typeof(tier)~="number" or tier%1~=0 or tier<0 or tier>E.TIERS then return "无效部件" end
		local old = w.staged[slot]
		if old==tier or (not old and tier==0) then return "槽位没有变化" end
		if tier>1 and (w.bag[slot.."_"..tier] or 0)<1 then return "背包数量不足" end
		adjust(w,slot,old,1)
		adjust(w,slot,tier,-1)
		w.staged[slot] = if tier>0 then tier else nil
		local p = Workshop.preview(w.staged)
		if p and p.destIndex and p.destIndex>=E.PLANET_INDEX.jupiter then w.jupiter=true end
	elseif op=="assemble" then
		local _,reason = Workshop.preview(w.staged)
		if reason then return reason end
		-- Staged stays as the new rocket: parts swapped out of staged already went back to the bag,
		-- so nothing is returned here and the rocket's parts can be kept in the next build.
		w.pad = table.clone(w.staged)
		if w.guide=="assembly" then w.guide="launch" end
		if w.guide=="tank" and w.pad.tank>=2 then w.guide="second" end
	elseif op=="upgrade" then
		local cost = E.BRACKET[w.level].cost
		if not cost then return "支架已满级" end
		if data.flights==0 then return "先完成首飞" end
		if data.coins<cost then return ("还差 %d 金币"):format(cost-data.coins) end
		data.coins -= cost
		w.level += 1
	else
		return "未知操作"
	end
	w.revision += 1
end

function Workshop.landed(w)
	if w.guide=="launch" then w.guide="roll"
	elseif w.guide=="second" and w.pad.tank>=2 then w.guide="free" end
	w.revision += 1
end

-- Studio test kits: the cheapest combination that reaches each planet (经济数值表第 3 节), plus the Loop 1 kits.
Workshop.testKits = {
	moon = {nose=1, tank=1, engine=1, fins=1},
	mars = {nose=2, tank=2, engine=2, fins=1},
	jupiter = {nose=2, tank=2, engine=3, fins=1},
	saturn = {nose=2, tank=3, engine=4, fins=1},
	uranus = {nose=2, tank=4, engine=4, fins=4},
	neptune = {nose=2, tank=4, engine=5, fins=1},
	range = {nose=2, tank=3, engine=3, fins=1},
	elite = {nose=3, tank=3, engine=3, fins=3},
}
Workshop.testCoins = {1000, 10000, 100000}

function Workshop.applyTest(data,op,slot,value)
	local w = data.workshop
	if op=="testKit" then
		local kit = Workshop.testKits[slot]
		if not kit then return "未知测试配装" end
		for _,part in E.SLOTS do
			local old,new = w.staged[part],kit[part]
			if old~=new then
				adjust(w,part,old,1)
				-- Studio-only test grant: a kit part the bag does not hold is given to the player (it then counts as
				-- owned, so moving it out later returns it to the bag). Once owned it is reused, so each part is
				-- granted at most once and the bag + staged invariant still holds.
				if (w.bag[part.."_"..new] or 0)>0 then adjust(w,part,new,-1) end
				w.staged[part] = new
			end
		end
		if reaches(kit,E.PLANET_INDEX.jupiter) then w.jupiter=true end
		return Workshop.apply(data,"assemble")
	elseif op=="testLevel" then
		if not E.BRACKET[value] then return "无效支架等级" end
		w.level = value
	elseif op=="testCoins" then
		if not table.find(Workshop.testCoins,value) then return "无效金币数量" end
		data.coins += value
	else
		return "未知测试操作"
	end
	w.revision += 1
end
return Workshop
