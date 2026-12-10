local Rules = require(script.Parent.Rules)
local E = require(script.Parent.Economy)
local T = require(script.Parent.Text)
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
-- offers[slot] / sold[slot] are arrays, one entry per part pad (T4); luckLv 1–6, rollsLv 1–3.
function Workshop.initialize(data)
	local w = data.workshop
	if not w then
		local veteran = data.flights > 0
		data.workshop = {
			revision = 0, level = 1, rolls = 0, bag = {}, pity = {}, offers = {}, sold = {},
			staged = table.clone(Rules.basic), pad = veteran and table.clone(Rules.basic) or nil,
			guide = veteran and "roll" or "assembly", jupiter = false, luckLv = 1, rollsLv = 1, hints = {}, legend = {}, reach = 0,
		}
		return
	end
	-- v2 saves written before T4 (Studio tests): single offers become one-pad arrays
	w.luckLv, w.rollsLv = w.luckLv or 1, w.rollsLv or 1
	w.hints = w.hints or {}
	w.legend = w.legend or {} -- 12-01: slots that already rolled a legendary (first one gets a callout)
	w.reach = w.reach or (if w.pad then (Rules.performance(w.pad).destIndex or 0) else 0)
	for _,slot in E.SLOTS do
		if typeof(w.offers[slot])=="number" then w.offers[slot] = {w.offers[slot]} end
		if typeof(w.sold[slot])=="boolean" then w.sold[slot] = {w.sold[slot]} end
	end
end

--[[
	Roll context (T4). The server builds it for every command; the client gets the same numbers in the snapshot.
	total luck = (luck level + robots + index 100% node + kun treasure) × Robux luck ×2 × potion ×1.5
	pads = rolls level (1–3) + Robux extra pad (→ 4)
	extra = {robotLuck, indexLuck, kunLuck, luck2, extraPad, potion}: T7 / T8 / T11 / T9 fill these in (0 / false until then)
]]
function Workshop.context(data,extra)
	extra = extra or {}
	local w = data.workshop
	local luck = E.LUCK[w.luckLv].mult+(extra.robotLuck or 0)+(extra.indexLuck or 0)+(extra.kunLuck or 0)
	if extra.luck2 then luck *= E.PASS_LUCK end
	if extra.potion then luck *= E.KUN.potionMult end
	local pads = E.ROLLS[w.rollsLv].pads+(if extra.extraPad then 1 else 0)
	return {luck=luck,pads=pads,odds=Workshop.odds(luck,data.maxDest)}
end

-- Five-tier odds for a total luck (same as m2_economy.py tier_odds): luck multiplies the elite, epic and
-- legendary weights, advanced stays, basic takes the remainder; when nothing is left everything is normalised.
-- v3.2: tiers open with progress (E.TIER_GATE by maxDest: moon / mars / jupiter, then all); nil maxDest = all open.
function Workshop.odds(luck,maxDest)
	local base = if maxDest then E.TIER_GATE[math.max(maxDest,1)] or E.BASE_WEIGHT else E.BASE_WEIGHT
	local w = {0, base[2]}
	for i=3,5 do w[i] = base[i]*luck end
	local sum = w[2]+w[3]+w[4]+w[5]
	if sum<=100 then
		w[1] = 100-sum
	else
		for i=1,5 do w[i] = w[i]*100/sum end
	end
	for i=1,5 do w[i] /= 100 end
	return w
end

-- 12-05 (CHANCES sign): tiers still closed at this maxDest → {[tier] = the planet that opens it}. The name follows
-- the viewer's planet discovery (T.where: "???" while undiscovered), so a neighbour's sign spoils nothing.
function Workshop.tierLocks(maxDest,viewerDest)
	local locks, gate = {}, E.TIER_GATE
	local from = math.max(maxDest or 0,1)
	local open = gate[from] or E.BASE_WEIGHT
	for tier=3,5 do
		if open[tier]==0 then
			local at = #gate+1
			for g=from+1,#gate do
				if gate[g][tier]>0 then at = g break end
			end
			local planet = E.PLANETS[at]
			locks[tier] = if planet then T.where(planet.key,viewerDest) else "???"
		end
	end
	return locks
end

-- Sell price of one part (T6)
function Workshop.sellPrice(slot,tier)
	return math.round(E.PRICE[slot][tier]*E.SELL_RATE)
end
-- How many of a bag entry can be sold: the rocket on the pad keeps its part even after staged moved on
-- (staged parts are already outside the bag; basic parts are unlimited and never sold).
function Workshop.sellable(w,slot,tier)
	if not E.PRICE[slot] or tier<=1 then return 0 end
	local held = w.bag[slot.."_"..tier] or 0
	if w.pad and w.pad[slot]==tier and w.staged[slot]~=tier then held -= 1 end
	return math.max(held,0)
end
-- Duplicates to sell so that one of each part is kept (bag + staged together)
function Workshop.duplicates(w)
	local out = {}
	for _,slot in E.SLOTS do
		for tier=2,E.TIERS do
			local owned = (w.bag[slot.."_"..tier] or 0)+(if w.staged[slot]==tier then 1 else 0)
			local count = math.min(Workshop.sellable(w,slot,tier),owned-1)
			if count>0 then table.insert(out,{slot=slot,tier=tier,count=count,coins=count*Workshop.sellPrice(slot,tier)}) end
		end
	end
	return out
end

-- 12-07 W1: the first roll's Large Fuel Tank (tank pad 1) is the guide's gift: its pad shows FREE GIFT, not SOLD
function Workshop.isGift(w,slot,k)
	return w.rolls==1 and slot=="tank" and k==1
end

function Workshop.preview(staged)
	for _,slot in E.SLOTS do
		if not staged[slot] then return nil, "NEED A "..T.SLOT[slot] end
	end
	local p = Rules.performance(staged)
	if not p.duration then
		return p, if p.route=="ground" then ("TOO HEAVY · TWR %.2f"):format(p.twr) else ("NEED Δv %d TO REACH ORBIT"):format(E.PLANETS[1].dv)
	end
	return p
end

local function draw(rng,odds,from)
	local total = 0
	for i=from,5 do total += odds[i] end
	local r = rng:NextNumber()*total
	for i=from,5 do
		r -= odds[i]
		if r<=0 then return i end
	end
	return 5
end

-- T4 roll: every pad of every slot draws once with the context odds. Pity counts draws per slot: after
-- E.PITY draws without an elite or better, the next draw only picks elite / epic / legendary (by their odds).
-- v3.2: while elite is not open yet (moon only) pity does not count.
-- The first roll gives the advanced tank on pad 1 (the guide's gift).
local function roll(w,rng,ctx)
	local first = w.rolls == 0
	for _,slot in E.SLOTS do
		local offers, sold = {}, {}
		local elite = ctx.odds[3]>0
		for k=1,ctx.pads do
			local tier
			if first and slot=="tank" and k==1 then tier = 2
			elseif elite and (w.pity[slot] or 0)>=E.PITY then tier = draw(rng,ctx.odds,3)
			else tier = draw(rng,ctx.odds,1) end
			w.pity[slot] = if tier>=3 then 0 elseif elite then (w.pity[slot] or 0)+1 else 0
			if tier==5 then w.legend[slot] = true end
			offers[k], sold[k] = tier, false
		end
		w.offers[slot], w.sold[slot] = offers, sold
	end
	w.rolls += 1
	if first then
		adjust(w,"tank",2,1)
		w.sold.tank[1] = true
		w.guide = "tank"
		for _,slot in E.SLOTS do w.staged[slot] = w.staged[slot] or 1 end
	end
end

local function reaches(staged,index)
	local p = Rules.performance(staged)
	return p.destIndex ~= nil and p.destIndex >= index
end

local function whole(n,lo,hi)
	return typeof(n)=="number" and n%1==0 and n>=lo and n<=hi
end

-- op, slot, arg: buy → arg = pad index k; stage → arg = tier; sell → slot = "slot_tier", arg = count.
-- ctx = Workshop.context(...) (roll only).
function Workshop.apply(data,op,slot,tier,rng,ctx)
	local w = data.workshop
	if op=="roll" then
		if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
		roll(w,rng,ctx or Workshop.context(data))
	elseif op=="buy" then
		if not E.PRICE[slot] then return "UNKNOWN SLOT" end
		local offers, sold = w.offers[slot], w.sold[slot]
		local k = tier
		if not offers or not whole(k,1,#offers) or sold[k] or offers[k]==1 then return "NOT FOR SALE" end
		local offer = offers[k]
		local price = E.PRICE[slot][offer]
		if data.coins<price then return ("NEED %s MORE COINS"):format(T.n(price-data.coins)) end
		data.coins -= price
		sold[k] = true
		adjust(w,slot,offer,1)
	elseif op=="stage" then
		if data.flights==0 then return "FIRST FLIGHT USES BASIC PARTS" end
		if not E.PRICE[slot] or not whole(tier,0,E.TIERS) then return "INVALID PART" end
		local old = w.staged[slot]
		if old==tier or (not old and tier==0) then return "ALREADY IN" end
		if tier>1 and (w.bag[slot.."_"..tier] or 0)<1 then return "NOT IN YOUR BAG" end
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
		-- 12-01: the farthest planet an assembled rocket can reach; the client opens that planet's shield
		-- (new-planet reveal) the first time it goes up
		local p = Workshop.preview(w.staged)
		w.reach = math.max(w.reach or 0, p.destIndex or 0)
		if w.guide=="assembly" then w.guide="launch" end
		if w.guide=="tank" and w.pad.tank>=2 then w.guide="second" end
	elseif op=="upgrade" then
		local cost = E.BRACKET[w.level].cost
		if not cost then return "CATCHER MAXED" end
		if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
		if data.coins<cost then return ("NEED %s MORE COINS"):format(T.n(cost-data.coins)) end
		data.coins -= cost
		w.level += 1
		w.hints.bracket = true
	elseif op=="upgradeLuck" or op=="upgradeRolls" then
		local luck = op=="upgradeLuck"
		local cost = if luck then E.LUCK[w.luckLv].cost else E.ROLLS[w.rollsLv].cost
		if not cost then return if luck then "LUCK MAXED" else "ROLLS MAXED" end
		if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
		-- 12-05: luck multiplies elite and up only, so it stays locked until elite opens (TEST testLuck is not limited)
		local lock = luck and Workshop.tierLocks(data.maxDest,data.maxDest)[3]
		if lock then return T.LUCK_LOCKED:format(lock) end
		if data.coins<cost then return ("NEED %s MORE COINS"):format(T.n(cost-data.coins)) end
		data.coins -= cost
		if luck then w.luckLv += 1 else w.rollsLv += 1 end
		w.hints.rollUp = true
	elseif op=="sell" then
		-- T6: slot = bag key "slot_tier", tier = count
		local part, t = string.match(if typeof(slot)=="string" then slot else "", "^(%a+)_(%d)$")
		t = tonumber(t)
		if not part or not E.PRICE[part] or not whole(t,2,E.TIERS) then return "INVALID PART" end
		local count = tier
		if not whole(count,1,999) then return "INVALID COUNT" end
		if count>Workshop.sellable(w,part,t) then return "IN USE" end
		adjust(w,part,t,-count)
		data.coins += count*Workshop.sellPrice(part,t)
	elseif op=="dismissHint" then
		-- T13: the one-time arrows after the guide; slot = hint key (Economy.HINTS)
		local known = false
		for _,h in E.HINTS do if h.key==slot then known = true end end
		if not known then return "UNKNOWN HINT" end
		if w.hints[slot] then return "HINT CLOSED" end
		w.hints[slot] = true
	elseif op=="sellDuplicates" then
		local list = Workshop.duplicates(w)
		if #list==0 then return "NO DUPES" end
		for _,item in list do
			adjust(w,item.slot,item.tier,-item.count)
			data.coins += item.coins
		end
	else
		return "UNKNOWN COMMAND"
	end
	w.revision += 1
end

-- T13: the one-time hint arrow to show now (after the guide, the first one whose coins are reached and that was
-- neither dismissed nor used), nil otherwise
-- 12-08: a hint never points at something that cannot be bought yet: the luck upgrade waits for Mars (same lock as
-- upgradeLuck); nothing takes its place while it is locked. data.maxDest = farthest planet reached
function Workshop.hint(data)
	local w = data.workshop
	if w.guide~="free" then return nil end
	for _,h in E.HINTS do
		local locked = h.key=="rollUp" and Workshop.tierLocks(data.maxDest,data.maxDest)[3]~=nil
		if not locked and not (w.hints and w.hints[h.key]) and data.coins>=h.coins then return h end
	end
	return nil
end

function Workshop.landed(w)
	-- T13 (11-30): after the first flight (200 coins) the guide points to the egg stand first, then the Roll
	if w.guide=="launch" then w.guide="egg"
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
		if not kit then return "UNKNOWN TEST KIT" end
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
		if not E.BRACKET[value] then return "INVALID LEVEL" end
		w.level = value
	elseif op=="testLuck" then
		if not E.LUCK[value] then return "INVALID LEVEL" end
		w.luckLv = value
	elseif op=="testRolls" then
		if not E.ROLLS[value] then return "INVALID LEVEL" end
		w.rollsLv = value
	elseif op=="testCoins" then
		if not table.find(Workshop.testCoins,value) then return "INVALID AMOUNT" end
		data.coins += value
	elseif op=="testSkipGuide" then
		-- 12-09 (user): skip the new-player guide straight to its end state ("free"). A new save counts one flight
		-- (rolling, staging and the catcher upgrade wait for it) and gets the basic rocket on the pad, like a veteran save
		if w.guide=="free" then return "TUTORIAL ALREADY DONE" end
		if data.flights==0 then data.flights = 1 end
		w.pad = w.pad or table.clone(Rules.basic)
		w.guide = "free"
	else
		return "UNKNOWN TEST"
	end
	w.revision += 1
end
-- Catcher upgrade board (art CatchArms.updateBoard(board, level, info), 12-02): every number comes from Economy.BRACKET,
-- names from Text.CATCHER; nextName nil = max level
function Workshop.catcherInfo(level)
	local lv, nextLv = E.BRACKET[level], E.BRACKET[level+1]
	if not lv then return nil end
	return {
		name = T.CATCHER[level], bonus = lv.bonus, share = lv.share, win = lv.win, cost = lv.cost,
		nextName = nextLv and T.CATCHER[level+1], nextBonus = nextLv and nextLv.bonus, nextShare = nextLv and nextLv.share, nextWin = nextLv and nextLv.win,
	}
end

return Workshop
