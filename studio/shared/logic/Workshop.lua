local Rules = require(script.Parent.Rules)
local E = require(script.Parent.Economy)
local T = require(script.Parent.Text)
local Index = require(script.Parent.Index) -- 12-14 buySlot: "owned" is the chip's Index.ownsPiece
local Workshop = {}

-- Numeric tiers 1–5 (Economy). Bag keys identify both slot and tier.
local function adjust(w,slot,tier,delta)
	if not tier or tier <= 1 then return end
	local key = slot.."_"..tier
	w.bag[key] = (w.bag[key] or 0) + delta
end
local function whole(n,lo,hi)
	return typeof(n)=="number" and n%1==0 and n>=lo and n<=hi
end
-- Shiny parts bag (stage B): level 0 goes to the original bag
local function adjustShiny(w,slot,tier,shiny,delta)
	if not shiny or shiny<=0 then adjust(w,slot,tier,delta) return end
	local key = slot.."_"..tier.."_"..shiny
	local n = (w.shinyBag[key] or 0)+delta
	w.shinyBag[key] = if n>0 then n else nil
end

-- Inventory invariant: every owned non-basic part is either in the bag or in a staged slot.
-- The pad is a snapshot of the staged set at assembly time, so its parts are not counted a second time.
-- Save v2 (M2) starts fresh: there is no migration from v1 saves.
-- offers[slot] / sold[slot] are arrays, one entry per part pad (T4); luckLv 1–6, rollsLv 1–3.
-- Save v3 (12-10, planet sets stage A): set pieces are a look layer over the parts (they never change performance).
--   w.skins = { ["nose_mars_0"] = count }  set-piece bag, key "slot_set_shiny" (shiny 0 original / 1 shiny / 2 super shiny)
--   w.look = { nose = "mars_0" }           look worn in the bay per slot (nil = the part's own look), next to w.staged
--   w.padLook = { … } or nil               snapshot of w.look at assembly, next to w.pad (the rocket on the pad)
--   Same invariant as the parts: every owned set piece is in w.skins or in w.look; w.padLook is not counted twice.
--   The v2 → v3 step only adds the two empty tables, so it is idempotent and loses nothing.
-- Save v4 (12-10, planet sets stage B: Roll drops and shiny parts). All new fields are optional (missing = none):
--   w.chase = "mars" or nil                 the set the player chases at the Roll (only planets already reached)
--   w.skinOffers[slot][k] = "mars_0" | false the set piece pad k dropped on the last roll
--   w.offerShiny[slot][k] = 0 | 1 | 2        shiny level of the item on pad k (the part, or the set piece on a set pad)
--   12-13 (producer, sets plan 5.1 #9): one item per pad. A set piece takes its pad's place: w.offers[slot][k] = 0
--   (no part on that pad), w.skinOffers[slot][k] = "mars_1", w.sold[slot][k] covers whichever item is on the pad, and
--   "buy" buys it ("buySkin" is the same command, kept for old clients). w.skinSold is gone (dropped on load).
--   w.shinyBag = { ["tank_4_1"] = count }    shiny parts (level ≥ 1) live in their own bag, key "slot_tier_shiny";
--                                            w.bag keeps only original parts, so every "slot_tier" reader stays as it was
--   w.stagedShiny[slot] / w.padShiny[slot]   shiny level of the part in the bay / on the pad (nil = 0)
--   Same invariant: every shiny part is in w.shinyBag or staged (staged + stagedShiny); padShiny is a snapshot.
--   w.testForce = { skin = true, shiny = 1 | 2, tier = 2–5 }  Studio test only: the next roll forces a set drop / shiny /
--   that part tier on every pad (tier: 12-14, to see the legendary reveal without waiting for the odds).
-- Stage D (12-12, fusion and the set picker), both optional:
--   w.fused = "tank_4_1" | "nose_mars_1" | nil  the piece the last fuse made (the FUSED popup's EQUIP may put it on once)
--   w.setsSeen = n                           planet sets the player has seen in the set picker (NEW badge when more are open)
function Workshop.initialize(data)
	local w = data.workshop
	if not w then
		local veteran = data.flights > 0
		data.workshop = {
			revision = 0, level = 1, rolls = 0, bag = {}, pity = {}, offers = {}, sold = {},
			staged = table.clone(Rules.basic), pad = veteran and table.clone(Rules.basic) or nil,
			guide = veteran and "roll" or "assembly", jupiter = false, luckLv = 1, rollsLv = 1, hints = {}, legend = {}, reach = 0,
			skins = {}, look = {}, shinyBag = {}, stagedShiny = {},
		}
		return
	end
	-- v3 → v4: shiny parts bag and bay shiny levels (planet sets stage B); the roll extras stay nil until the next roll
	w.shinyBag = if typeof(w.shinyBag)=="table" then w.shinyBag else {}
	w.stagedShiny = if typeof(w.stagedShiny)=="table" then w.stagedShiny else {}
	-- v2 → v3: the set-piece bag and the bay look (planet sets stage A)
	w.skins = if typeof(w.skins)=="table" then w.skins else {}
	w.look = if typeof(w.look)=="table" then w.look else {}
	-- v2 saves written before T4 (Studio tests): single offers become one-pad arrays
	w.luckLv, w.rollsLv = w.luckLv or 1, w.rollsLv or 1
	w.hints = w.hints or {}
	w.legend = w.legend or {} -- 12-01: slots that already rolled a legendary (first one gets a callout)
	w.reach = w.reach or (if w.pad then (Rules.performance(w.pad).destIndex or 0) else 0)
	-- 12-13: the set piece of the last roll used to be an extra drop next to the part (w.skinSold). Those offers are
	-- dropped (the parts on the pads stay); the next roll uses the one-item-per-pad layout.
	if w.skinSold~=nil then w.skinSold, w.skinOffers = nil, nil end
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

-- Prices (T6 + planet sets stage B). shiny = 0 / 1 / 2; Economy.SHINY.buy / sell are drafts (sell < buy, see the test)
local function mult(list,shiny) return if shiny and shiny>0 then list[shiny] else 1 end
function Workshop.partPrice(slot,tier,shiny)
	return math.round(E.PRICE[slot][tier]*mult(E.SHINY.buy,shiny))
end
function Workshop.sellPrice(slot,tier,shiny)
	return math.round(E.PRICE[slot][tier]*E.SELL_RATE*mult(E.SHINY.sell,shiny))
end
function Workshop.skinPrice(set,shiny)
	local s = E.SETS[set]
	return s and s.price and math.round(s.price*mult(E.SHINY.buy,shiny)) or nil
end
function Workshop.skinSell(set,shiny)
	local s = E.SETS[set]
	return s and s.price and math.round(s.price*E.SELL_RATE*mult(E.SHINY.sell,shiny)) or nil
end
-- How many of a bag entry can be sold: the rocket on the pad keeps its part even after staged moved on
-- (staged parts are already outside the bag; basic parts are unlimited and never sold).
-- shiny > 0 counts w.shinyBag; the pad / staged part only matches when its shiny level matches too.
function Workshop.sellable(w,slot,tier,shiny)
	if not E.PRICE[slot] or not tier or tier<=1 then return 0 end
	shiny = shiny or 0
	local held = if shiny>0 then ((w.shinyBag or {})[slot.."_"..tier.."_"..shiny] or 0) else (w.bag[slot.."_"..tier] or 0)
	local onPad = w.pad and w.pad[slot]==tier and ((w.padShiny or {})[slot] or 0)==shiny
	local inBay = w.staged[slot]==tier and ((w.stagedShiny or {})[slot] or 0)==shiny
	if onPad and not inBay then held -= 1 end
	return math.max(held,0)
end
-- Set pieces: the pad rocket keeps the piece it wears even after the bay look moved on
function Workshop.skinSellable(w,slot,look)
	local held = (w.skins or {})[slot.."_"..look] or 0
	if w.padLook and w.padLook[slot]==look and w.look[slot]~=look then held -= 1 end
	return math.max(held,0)
end
-- Duplicates to sell so that one of each is kept (bag + bay together): original parts, each shiny level of each part,
-- and each set piece (kind = "part" / "shiny" / "skin"; key = the sell key)
function Workshop.duplicates(w)
	local out = {}
	for _,slot in E.SLOTS do
		for tier=2,E.TIERS do
			local owned = (w.bag[slot.."_"..tier] or 0)+(if w.staged[slot]==tier and ((w.stagedShiny or {})[slot] or 0)==0 then 1 else 0)
			local count = math.min(Workshop.sellable(w,slot,tier),owned-1)
			if count>0 then table.insert(out,{kind="part",key=slot.."_"..tier,slot=slot,tier=tier,count=count,coins=count*Workshop.sellPrice(slot,tier)}) end
		end
	end
	for key,n in w.shinyBag or {} do
		local slot, tier, shiny = string.match(key,"^(%a+)_(%d)_(%d)$")
		tier, shiny = tonumber(tier), tonumber(shiny)
		if slot and E.PRICE[slot] and tier and shiny and n>0 then
			local owned = n+(if w.staged[slot]==tier and ((w.stagedShiny or {})[slot] or 0)==shiny then 1 else 0)
			local count = math.min(Workshop.sellable(w,slot,tier,shiny),owned-1)
			if count>0 then table.insert(out,{kind="shiny",key=key,slot=slot,tier=tier,shiny=shiny,count=count,coins=count*Workshop.sellPrice(slot,tier,shiny)}) end
		end
	end
	for key,n in w.skins or {} do
		local slot, set, shiny = string.match(key,"^(%a+)_(%a+)_(%d)$")
		shiny = tonumber(shiny)
		local price = set and Workshop.skinSell(set,shiny)
		if slot and E.PRICE[slot] and price and n>0 then
			local look = set.."_"..shiny
			local owned = n+(if w.look[slot]==look then 1 else 0)
			local count = math.min(Workshop.skinSellable(w,slot,look),owned-1)
			if count>0 then table.insert(out,{kind="skin",key=key,slot=slot,set=set,shiny=shiny,count=count,coins=count*price}) end
		end
	end
	return out
end

-- 12-07 W1: the first roll's Large Fuel Tank (tank pad 1) is the guide's gift: its pad shows FREE GIFT, not SOLD
function Workshop.isGift(w,slot,k)
	return w.rolls==1 and slot=="tank" and k==1
end

-- Planet sets (stage A). A look value is "set_shiny" ("mars_0"); a bag key is "slot_set_shiny".
function Workshop.parseLook(v)
	if typeof(v)~="string" then return nil end
	local set, shiny = string.match(v, "^(%a+)_(%d)$")
	shiny = tonumber(shiny)
	if not set or not E.SET_KEYS[set] or not shiny or shiny>E.SHINY_LEVELS then return nil end
	return set, shiny
end
local function skinKey(slot,look) return slot.."_"..look end
-- Count of one set piece in the bag (0 when the key is unknown)
function Workshop.skinCount(w,slot,set,shiny)
	return (w.skins and w.skins[slot.."_"..set.."_"..shiny]) or 0
end
-- Stage D (12-12): fusion. E.SHINY.merge (5) of the same piece → 1 piece one shiny level up (original → shiny → super).
-- A fuse key is the sell key of the source: "slot_tier" (original part) / "slot_tier_1" (shiny part), tier ≥ 2 (basic
-- parts never get a shiny, 12-11); "slot_set_0" / "slot_set_1" (set piece). Only pieces that could be sold are used: the
-- bay's part / look and the pad rocket's pieces stay (Workshop.sellable / skinSellable). Set pieces without a price (kun)
-- cannot be fused until stage E sets their fee. Returns {kind, key, out, slot, tier | set, shiny, grade, base} or nil.
function Workshop.fuseSource(key)
	if typeof(key)~="string" then return nil end
	local slot, mid, lv = string.match(key,"^(%a+)_(%w+)_(%d)$")
	local tagged = slot~=nil
	if not slot then slot, mid = string.match(key,"^(%a+)_(%d)$") lv = "0" end
	local shiny = tonumber(lv)
	if not slot or not E.PRICE[slot] or not whole(shiny,0,E.SHINY_LEVELS-1) then return nil end
	local tier = tonumber(mid)
	if tier then
		if not whole(tier,2,E.TIERS) or (tagged and shiny==0) then return nil end -- originals are "slot_tier", never "slot_tier_0"
		return {kind="part",key=key,out=slot.."_"..tier.."_"..(shiny+1),slot=slot,tier=tier,shiny=shiny,grade=tier,base=E.PRICE[slot][tier]}
	end
	local s = E.SETS[mid]
	if not s or not s.price then return nil end
	return {kind="skin",key=key,out=slot.."_"..mid.."_"..(shiny+1),slot=slot,set=mid,shiny=shiny,grade=s.grade,base=s.price}
end
function Workshop.fuseFee(src)
	return math.round(src.base*E.SHINY.mergeFee[src.shiny+1])
end
-- How many of the source can go into the fuse (equipped pieces are not used)
function Workshop.fuseHave(w,src)
	if src.kind=="part" then return Workshop.sellable(w,src.slot,src.tier,src.shiny) end
	return Workshop.skinSellable(w,src.slot,src.set.."_"..src.shiny)
end
-- The FUSE page list (U-G4): rows = every piece with at least E.SHINY.merge to use, super shiny results first, then the
-- higher grade, then slot order; almost = up to 4 pieces with 2 to merge - 1 ("STORM TANK 3/5"), most first.
-- Row: {key, kind, slot, tier | set, grade, shiny (source), to (result level), count, price, afford, need}
function Workshop.fusable(w,coins)
	local rows, almost = {}, {}
	local function add(src)
		if not src then return end
		local have, fee = Workshop.fuseHave(w,src), Workshop.fuseFee(src)
		local row = {key=src.key,kind=src.kind,slot=src.slot,tier=src.tier,set=src.set,grade=src.grade,shiny=src.shiny,to=src.shiny+1,
			count=have,price=fee,afford=coins>=fee,need=math.max(0,fee-coins)}
		if have>=E.SHINY.merge then table.insert(rows,row) elseif have>=2 then table.insert(almost,row) end
	end
	for _,slot in E.SLOTS do
		for tier=2,E.TIERS do
			add(Workshop.fuseSource(slot.."_"..tier))
			add(Workshop.fuseSource(slot.."_"..tier.."_1"))
		end
	end
	for key,n in w.skins or {} do
		if n>0 then add(Workshop.fuseSource(key)) end
	end
	local order = {}
	for i,slot in E.SLOTS do order[slot] = i end
	table.sort(rows,function(a,b)
		if a.to~=b.to then return a.to>b.to end
		if a.grade~=b.grade then return a.grade>b.grade end
		if a.slot~=b.slot then return order[a.slot]<order[b.slot] end
		return a.key<b.key
	end)
	table.sort(almost,function(a,b)
		if a.count~=b.count then return a.count>b.count end
		if a.grade~=b.grade then return a.grade>b.grade end
		return a.key<b.key
	end)
	for i=#almost,5,-1 do almost[i] = nil end
	return rows, almost
end
-- Stage D set picker: planet sets open to chase (planet reached), for the NEW badge (w.setsSeen)
function Workshop.setsOpen(data)
	local n = 0
	for _,set in E.SET_ORDER do
		if Workshop.chaseOpen(data,set) then n += 1 end
	end
	return n
end

-- The rocket table the art builds from (BuildLib.rocket / RocketKit.build / AssemblyShow): the tiers, plus
-- eq.skin = { slot = set } for the slots wearing a look and eq.shiny = { slot = 1 | 2 } (0 is left out).
-- tiers = w.staged or w.pad; look = w.look or w.padLook (nil = factory look); partShiny = w.stagedShiny or w.padShiny.
-- Invalid look values are skipped. eq.shiny per slot is the visible piece only: the look's shiny when a look is worn,
-- otherwise the part's own shiny (12-10, the bonus counts the visible piece too).
function Workshop.rocketEq(tiers,look,partShiny)
	local eq = {}
	for _,slot in E.SLOTS do eq[slot] = tiers and tiers[slot] or nil end
	local skin, shiny = nil, nil
	for _,slot in E.SLOTS do
		local set, lv = Workshop.parseLook(look and look[slot])
		if set then
			skin = skin or {}
			skin[slot] = set
		else
			lv = partShiny and eq[slot] and eq[slot]>1 and partShiny[slot] or 0
			if not whole(lv,0,E.SHINY_LEVELS) then lv = 0 end
		end
		if lv>0 then shiny = shiny or {} shiny[slot] = lv end
	end
	eq.skin, eq.shiny = skin, shiny
	return eq
end

-- C stage: the set that counts for a look (the pad's padLook at launch, or the bay's look for the BUILD page line):
-- the set with the most pieces, ties go to the farther planet; below 2 pieces nil. Star whale (kun) is left out until stage E.
function Workshop.activeSet(look)
	local count = {}
	for _,slot in E.SLOTS do
		local set = Workshop.parseLook(look and look[slot])
		if set and E.SETS[set].planet then count[set] = (count[set] or 0)+1 end
	end
	local best, n = nil, 0
	for set,c in count do
		if c>n or (c==n and E.PLANET_INDEX[E.SETS[set].planet]>E.PLANET_INDEX[E.SETS[best].planet]) then best, n = set, c end
	end
	if n<2 then return nil end
	return {set = best, n = n}
end
-- C stage: coin bonus of the shiny pieces on a rocket (eq from Workshop.rocketEq: only the visible piece of a slot counts)
function Workshop.shinyBonus(eq)
	local b = 0
	for _,lv in (eq and eq.shiny) or {} do b += E.SHINY.bonus[lv] or 0 end
	return b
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
-- 12-13 sets[slot][k] (set piece on that pad): the part is still drawn (the part stream stays the same) but is not put
-- on the pad: offers[k] = 0, and pity / the legendary callout do not count it (the player never saw that part).
local function roll(w,rng,ctx,sets)
	local first = w.rolls == 0
	for _,slot in E.SLOTS do
		local offers, sold = {}, {}
		local elite = ctx.odds[3]>0
		for k=1,ctx.pads do
			local tier
			if first and slot=="tank" and k==1 then tier = 2
			elseif elite and (w.pity[slot] or 0)>=E.PITY then tier = draw(rng,ctx.odds,3)
			else tier = draw(rng,ctx.odds,1) end
			if sets and sets[slot] and sets[slot][k] then
				tier = 0
			else
				w.pity[slot] = if tier>=3 then 0 elseif elite then (w.pity[slot] or 0)+1 else 0
				if tier==5 then w.legend[slot] = true end
			end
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

-- Planet sets: the set pieces and shiny levels of one roll, drawn with their own random stream (rng2) so the part
-- stream stays as before. 12-13 (one item per pad): rollSets runs first, per pad of the chased set (planet reached,
-- never the guide's gift pad): the set's drop rate, then the piece's shiny level; a pad that drops one has no part.
-- rollExtras then gives the parts left on the pads their shiny level (not on basic parts or the gift). Luck does not
-- touch these rates.
local function shinyDraw(rng2,force)
	if force then return force end
	local r = rng2:NextNumber()
	return if r<E.SHINY.drop[2] then 2 elseif r<E.SHINY.drop[2]+E.SHINY.drop[1] then 1 else 0
end
function Workshop.chaseOpen(data,set)
	local s = E.SETS[set]
	return s~=nil and s.planet~=nil and s.price~=nil and (data.maxDest or 0)>=E.PLANET_INDEX[s.planet]
end
local function rollSets(data,rng2,pads)
	local w = data.workshop
	local force = w.testForce
	w.testForce = nil
	local chase = if w.chase and (Workshop.chaseOpen(data,w.chase) or (force and force.skin)) then w.chase else nil
	local first = w.rolls==0
	local sets = {}
	for _,slot in E.SLOTS do
		sets[slot] = {}
		for k=1,pads do
			local gift = first and slot=="tank" and k==1
			if chase and not gift and ((force and force.skin) or rng2:NextNumber()<E.SETS[chase].drop) then
				sets[slot][k] = chase.."_"..shinyDraw(rng2,force and force.shiny)
			end
		end
	end
	return sets, force
end
local function rollExtras(data,rng2,sets,force)
	local w = data.workshop
	w.skinOffers, w.offerShiny = {}, {}
	for _,slot in E.SLOTS do
		local skins, shiny = {}, {}
		for k,tier in w.offers[slot] do
			local look = sets[slot][k]
			skins[k] = look or false
			if look then shiny[k] = select(2,Workshop.parseLook(look))
			else shiny[k] = if tier>1 and not Workshop.isGift(w,slot,k) then shinyDraw(rng2,force and force.shiny) else 0 end
		end
		w.skinOffers[slot], w.offerShiny[slot] = skins, shiny
	end
end
-- Did the last roll drop a super shiny (part or set piece)? The server announces it to everyone.
function Workshop.rolledSuper(w)
	for _,slot in E.SLOTS do
		for k,lv in (w.offerShiny or {})[slot] or {} do
			if lv==2 then return true end
		end
	end
	return false
end
-- 12-13: the beam tier RollReveal shows on pad k: the part's tier, or on a set pad the set's grade (1–5)
function Workshop.beamTier(w,slot,k)
	local kind, what = Workshop.padItem(w,slot,k)
	if kind=="set" then
		local g = E.SETS[what].grade
		return math.clamp(if typeof(g)=="number" then g else 5,1,5)
	end
	return if kind then math.clamp(what,1,5) else nil
end
-- 12-13 RollReveal data for one roll, the owner's and a neighbour's alike (the art's RollReveal in Studio, 12-13):
--   results[slot][k] = beam tier 1–5; partShiny[slot][k] = the part's shiny 0 / 1 / 2 (0 on a set pad: the set piece's
--   shiny rides in its extra, or the effect would play twice); extras[slot][k] = {set, grade, shiny, replace = true} on a
--   set pad (that pad shows only the set piece, same moment as a part; RollReveal calls opts.onExtra to put it there).
--   onePerPad = the art's RollReveal handles replace (RR.ONE_PER_PAD); until then set pads are false in results (they
--   sit the reveal out) and extras is empty. rows = how many rows to include (nil = all).
function Workshop.revealData(w,onePerPad,rows)
	local results, partShiny, extras = {}, {}, {}
	for _,slot in E.SLOTS do
		results[slot], partShiny[slot], extras[slot] = {}, {}, {}
		for k in w.offers[slot] or {} do
			if rows==nil or k<=rows then
				local kind, what, shiny = Workshop.padItem(w,slot,k)
				if kind=="set" and E.SETS[what] then
					results[slot][k] = if onePerPad then Workshop.beamTier(w,slot,k) else false
					partShiny[slot][k] = 0
					if onePerPad then extras[slot][k] = {set=what, grade=E.SETS[what].grade, shiny=shiny, replace=true} end
				elseif kind=="part" and what>0 then
					results[slot][k], partShiny[slot][k] = math.clamp(what,1,5), shiny
				end
			end
		end
	end
	return results, partShiny, extras
end
-- 12-13 (producer, sets plan 5.1 #10): seconds from the roll to RollReveal's settleAt (every pad settled), so the
-- super shiny notice waits for the reveal. Same timing as RollReveal.prepare (art): first pad at 1.2 s, then in rising
-- tier order each pad waits 0.06 s (basic / advanced) or 0.2 s, legendary +0.45 s before it lands (12-14, sets plan 5.2 #3:
-- the epic charge is gone, RollReveal EPIC_PAUSE = 0, so epic +0 s), settleAt = last landing + 0.3 s. If the art changes
-- those numbers, change them here too.
function Workshop.revealSettle(w)
	local tiers = {}
	for _,slot in E.SLOTS do
		for k in w.offers[slot] or {} do table.insert(tiers,Workshop.beamTier(w,slot,k)) end
	end
	table.sort(tiers)
	local t, settle = 1.2, 1.2
	for _,tier in tiers do
		if tier>=5 then t += 0.45 end -- 12-14: epic +0 (RollReveal EPIC_PAUSE = 0)
		settle = math.max(settle,t+0.3)
		t += if tier<=2 then 0.06 else 0.2
	end
	return settle
end
-- 12-13: what is on pad k of a slot after the last roll: "part", tier, shiny / "set", "mars", shiny / nil (no pad)
function Workshop.padItem(w,slot,k)
	local tier = (w.offers[slot] or {})[k]
	if tier==nil then return nil end
	local shiny = ((w.offerShiny or {})[slot] or {})[k] or 0
	local set = Workshop.parseLook(((w.skinOffers or {})[slot] or {})[k])
	if tier==0 and set then return "set", set, shiny end
	return "part", tier, (if Workshop.isGift(w,slot,k) then 0 else shiny)
end
-- 12-14 (sets plan 5.2 #4 / #7): the chased set's pieces on the pads after the last roll, not bought yet.
-- Returns {[slot] = {k = pad index, shiny, price}}: the cheapest one (same price: the front-most pad); empty when nothing is chased.
-- The chip's slot states (owned / on a pad / none) and the "MARS SET PIECE!" callout read this.
function Workshop.chasePads(w)
	local out = {}
	if not w.chase then return out end
	for _,slot in E.SLOTS do
		for k=1,#(w.offers[slot] or {}) do
			local kind, what, shiny = Workshop.padItem(w,slot,k)
			if kind=="set" and what==w.chase and not ((w.sold[slot] or {})[k]) then
				local price = Workshop.skinPrice(what,shiny)
				local best = out[slot]
				if not best or price<best.price then out[slot] = {k=k, shiny=shiny, price=price} end
			end
		end
	end
	return out
end

-- op, slot, arg: buy → arg = pad index k; stage → arg = tier; sell → slot = "slot_tier", arg = count.
-- ctx = Workshop.context(...) (roll only).
-- rng2 = the second random stream for the planet-set extras (server: Random.new(seed + 1)); nil = a fresh one.
function Workshop.apply(data,op,slot,tier,rng,ctx,rng2)
	local w = data.workshop
	if op=="roll" then
		if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
		ctx = ctx or Workshop.context(data)
		rng2 = rng2 or Random.new()
		local sets, force = rollSets(data,rng2,ctx.pads)
		roll(w,rng,ctx,sets)
		-- 12-14 Studio test (testForceTier): every part pad (not set pads, not the first-roll gift) gets that tier
		if force and force.tier then
			for _,slot in E.SLOTS do
				for k,t in w.offers[slot] do
					if t>0 and not Workshop.isGift(w,slot,k) then w.offers[slot][k] = force.tier end
				end
			end
		end
		rollExtras(data,rng2,sets,force)
	elseif op=="buy" or op=="buySkin" then
		-- 12-13: one item per pad. arg = pad index k; buys whatever the last roll put there (part or set piece), once
		if not E.PRICE[slot] then return "UNKNOWN SLOT" end
		local offers, sold = w.offers[slot], w.sold[slot]
		local k = tier
		if not offers or not whole(k,1,#offers) or sold[k] then return "NOT FOR SALE" end
		local kind, what, shiny = Workshop.padItem(w,slot,k)
		local price
		if kind=="set" then price = Workshop.skinPrice(what,shiny)
		elseif kind=="part" and what>1 then price = Workshop.partPrice(slot,what,shiny) end
		if not price then return "NOT FOR SALE" end
		if data.coins<price then return ("NEED %s MORE COINS"):format(T.n(price-data.coins)) end
		data.coins -= price
		sold[k] = true
		if kind=="set" then
			local key = slot.."_"..what.."_"..shiny
			w.skins[key] = (w.skins[key] or 0)+1
		else
			adjustShiny(w,slot,what,shiny,1)
		end
	elseif op=="buySlot" then
		-- 12-14 (producer, overrides U-G5 "no buying on the chip"): tap a lit slot on the set chip = buy that piece, the same as
		-- pressing E at its pad. slot = part, arg = the set the chip shows (must still be the chased set). The server finds the
		-- pad itself (Workshop.chasePads: the cheapest unsold piece of that set for this part, the front-most on a tie, which is
		-- the pad the chip's slot price points at) and buys it through "buy", so the price, coin and sold checks are the pad's
		if not E.PRICE[slot] then return "UNKNOWN SLOT" end
		if typeof(tier)~="string" or tier~=w.chase then return "SET CHANGED" end
		if Index.ownsPiece(w,slot,tier) then return "ALREADY OWNED" end
		local p = Workshop.chasePads(w)[slot]
		if not p then return "NOT ON A PAD" end
		return Workshop.apply(data,"buy",slot,p.k)
	elseif op=="chaseSet" then
		-- Planet sets stage B: slot = set to chase at the Roll ("" = none); only sets of planets already reached
		if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
		if slot=="" then
			if not w.chase then return "ALREADY IN" end
			w.chase = nil
		else
			if typeof(slot)~="string" or not Workshop.chaseOpen(data,slot) then return "REACH THAT PLANET FIRST" end
			if w.chase==slot then return "ALREADY IN" end
			w.chase = slot
		end
	elseif op=="stage" then
		if data.flights==0 then return "FIRST FLIGHT USES BASIC PARTS" end
		-- Stage B: slot = "tank_1" stages the shiny level 1 part of that tier (from w.shinyBag)
		local shiny = 0
		if typeof(slot)=="string" then
			local part, lv = string.match(slot,"^(%a+)_(%d)$")
			if part then slot, shiny = part, tonumber(lv) end
		end
		if not E.PRICE[slot] or not whole(tier,0,E.TIERS) or not whole(shiny,0,E.SHINY_LEVELS) then return "INVALID PART" end
		if shiny>0 and tier<=1 then return "INVALID PART" end
		local old, oldShiny = w.staged[slot], w.stagedShiny[slot] or 0
		if (old==tier and oldShiny==shiny) or (not old and tier==0) then return "ALREADY IN" end
		if shiny>0 and (w.shinyBag[slot.."_"..tier.."_"..shiny] or 0)<1 then return "NOT IN YOUR BAG" end
		if shiny==0 and tier>1 and (w.bag[slot.."_"..tier] or 0)<1 then return "NOT IN YOUR BAG" end
		if old then adjustShiny(w,slot,old,oldShiny,1) end
		adjustShiny(w,slot,tier,shiny,-1)
		w.staged[slot] = if tier>0 then tier else nil
		w.stagedShiny[slot] = if shiny>0 then shiny else nil
		local p = Workshop.preview(w.staged)
		if p and p.destIndex and p.destIndex>=E.PLANET_INDEX.jupiter then w.jupiter=true end
	elseif op=="look" then
		-- Planet sets (stage A): slot = "nose" takes the look off; slot = "nose_mars" with tier = shiny (0–2) puts that piece on.
		-- Everything is checked here against the save (the piece must be in w.skins); the client's values are not trusted.
		if data.flights==0 then return "FIRST FLIGHT USES BASIC PARTS" end
		if typeof(slot)~="string" then return "INVALID PART" end
		local part, set = string.match(slot, "^(%a+)_(%a+)$")
		part = part or slot
		if not E.PRICE[part] then return "INVALID PART" end
		local new = nil
		if set then
			if not E.SET_KEYS[set] or not whole(tier,0,E.SHINY_LEVELS) then return "INVALID PART" end
			new = set.."_"..tier
		elseif tier~=nil then
			return "INVALID PART"
		end
		local old = Workshop.parseLook(w.look[part]) and w.look[part] or nil
		if old==new then return "ALREADY IN" end
		if new and (w.skins[skinKey(part,new)] or 0)<1 then return "NOT IN YOUR BAG" end
		if old then w.skins[skinKey(part,old)] = (w.skins[skinKey(part,old)] or 0)+1 end
		if new then
			local key = skinKey(part,new)
			w.skins[key] -= 1
			if w.skins[key]<=0 then w.skins[key] = nil end
		end
		w.look[part] = new
	elseif op=="assemble" then
		local _,reason = Workshop.preview(w.staged)
		if reason then return reason end
		-- Staged stays as the new rocket: parts swapped out of staged already went back to the bag,
		-- so nothing is returned here and the rocket's parts can be kept in the next build.
		w.pad = table.clone(w.staged)
		-- Planet sets: the pad rocket keeps the bay look it was built with (nil when nothing is worn)
		w.padLook = if next(w.look) then table.clone(w.look) else nil
		w.padShiny = if next(w.stagedShiny) then table.clone(w.stagedShiny) else nil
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
		-- T6: slot = bag key, tier = count. "slot_tier" original part, "slot_tier_shiny" shiny part (stage B),
		-- "slot_set_shiny" set piece (stage B; the piece the pad rocket wears stays, like the pad's part)
		local key = if typeof(slot)=="string" then slot else ""
		local count = tier
		if not whole(count,1,999) then return "INVALID COUNT" end
		local part, t, sh = string.match(key, "^(%a+)_(%d)_(%d)$")
		local spart, set, ssh = string.match(key, "^(%a+)_(%a+)_(%d)$")
		if not part and not spart then part, t = string.match(key, "^(%a+)_(%d)$") end
		if spart then
			ssh = tonumber(ssh)
			if not E.PRICE[spart] or not whole(ssh,0,E.SHINY_LEVELS) then return "INVALID PART" end
			local price = Workshop.skinSell(set,ssh)
			if not price then return "INVALID PART" end
			local look = set.."_"..ssh
			if count>Workshop.skinSellable(w,spart,look) then return "IN USE" end
			local n = w.skins[key]-count
			w.skins[key] = if n>0 then n else nil
			data.coins += count*price
		else
			t, sh = tonumber(t), tonumber(sh) or 0
			if not part or not E.PRICE[part] or not whole(t,2,E.TIERS) or not whole(sh,0,E.SHINY_LEVELS) then return "INVALID PART" end
			if count>Workshop.sellable(w,part,t,sh) then return "IN USE" end
			adjustShiny(w,part,t,sh,-count)
			data.coins += count*Workshop.sellPrice(part,t,sh)
		end
	elseif op=="dismissHint" then
		-- T13: the one-time arrows after the guide; slot = hint key (Economy.HINTS)
		local known = false
		for _,h in E.HINTS do if h.key==slot then known = true end end
		if not known then return "UNKNOWN HINT" end
		if w.hints[slot] then return "HINT CLOSED" end
		w.hints[slot] = true
	elseif op=="fuse" then
		-- Stage D: slot = fuse key (Workshop.fuseSource). One fuse per command, the fee is paid in the same command.
		if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
		local src = Workshop.fuseSource(slot)
		if not src then return "CAN'T FUSE THIS" end
		local need = E.SHINY.merge
		if Workshop.fuseHave(w,src)<need then return ("NEED %d OF THE SAME PART"):format(need) end
		local fee = Workshop.fuseFee(src)
		if data.coins<fee then return ("NEED %s MORE COINS"):format(T.n(fee-data.coins)) end
		data.coins -= fee
		if src.kind=="part" then
			adjustShiny(w,src.slot,src.tier,src.shiny,-need)
			adjustShiny(w,src.slot,src.tier,src.shiny+1,1)
		else
			local n = w.skins[src.key]-need
			w.skins[src.key] = if n>0 then n else nil
			w.skins[src.out] = (w.skins[src.out] or 0)+1
		end
		w.fused = src.out
	elseif op=="equipFused" then
		-- Stage D, FUSED popup EQUIP (option a, 总控 12-12): puts the piece the last fuse made into the bay from the fusion
		-- furnace, without standing at the bay. Only that piece (slot = w.fused) and only once. Option b (no EQUIP button):
		-- set E.FUSE_EQUIP = false, or delete this branch, the "equipFused" entry in HomeSession and the button.
		if not E.FUSE_EQUIP then return "UNKNOWN COMMAND" end
		if not w.fused or slot~=w.fused then return "NOTHING TO EQUIP" end
		local part, mid, lv = string.match(w.fused,"^(%a+)_(%w+)_(%d)$")
		local tierN = tonumber(mid)
		local reason = if tierN then Workshop.apply(data,"stage",part.."_"..lv,tierN) else Workshop.apply(data,"look",part.."_"..mid,tonumber(lv))
		if not reason then w.fused = nil end
		return reason -- the stage / look branch already counted the revision
	elseif op=="seeSets" then
		-- Stage D set picker: the player opened it, the NEW badge goes until another planet set opens
		local n = Workshop.setsOpen(data)
		if (w.setsSeen or 0)>=n then return "ALREADY IN" end
		w.setsSeen = n
	elseif op=="sellDuplicates" then
		local list = Workshop.duplicates(w)
		if #list==0 then return "NO DUPES" end
		for _,item in list do
			if item.kind=="skin" then
				local n = w.skins[item.key]-item.count
				w.skins[item.key] = if n>0 then n else nil
			else
				adjustShiny(w,item.slot,item.tier,item.shiny,-item.count)
			end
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
	elseif op=="testGrantSet" then
		-- Planet sets (stage A test): give the 4 pieces of a set; slot = set, value = shiny 0–2
		if not E.SET_KEYS[slot] or not whole(value,0,E.SHINY_LEVELS) then return "UNKNOWN SET" end
		for _,part in E.SLOTS do
			local key = part.."_"..slot.."_"..value
			w.skins[key] = (w.skins[key] or 0)+1
		end
	elseif op=="testWearSet" then
		-- Planet sets (stage A test): slot = set (value = shiny) puts on all 4 pieces, granting the missing ones; slot = "" takes
		-- every look off. Then the rocket is assembled (like testKit) so the pad shows it straight away.
		if slot=="" then
			for _,part in E.SLOTS do
				if w.look[part] then Workshop.apply(data,"look",part) end
			end
		else
			if not E.SET_KEYS[slot] or not whole(value,0,E.SHINY_LEVELS) then return "UNKNOWN SET" end
			if data.flights==0 then return "FINISH THE FIRST FLIGHT" end
			for _,part in E.SLOTS do
				local look = slot.."_"..value
				if w.look[part]~=look then
					local key = part.."_"..look
					if (w.skins[key] or 0)<1 then w.skins[key] = (w.skins[key] or 0)+1 end
					local reason = Workshop.apply(data,"look",part.."_"..slot,value)
					if reason then return reason end
				end
			end
		end
		return Workshop.apply(data,"assemble")
	elseif op=="testDest" then
		-- D4 test (12-13): the farthest planet reached, so the set chip / CHOOSE A SET popup can be tried on a new save
		if not whole(value,0,#E.PLANETS) then return "INVALID LEVEL" end
		data.maxDest = value
	elseif op=="testChase" then
		-- Stage B test: chase a set without the UI. Unlike chaseSet the planet need not be reached (a new test save has only
		-- the Moon); a real roll still drops nothing until it is, unless testForceSkin is armed
		if slot=="" then w.chase = nil
		elseif not E.SETS[slot] or not E.SETS[slot].planet then return "UNKNOWN SET"
		else w.chase = slot end
	elseif op=="testForceSkin" then
		-- Stage B test: the next roll drops a piece of the chased set on every pad
		if not w.chase then return "CHASE A SET FIRST" end
		w.testForce = w.testForce or {}
		w.testForce.skin = true
	elseif op=="testForceShiny" then
		-- Stage B test: the next roll makes every part (and set piece) shiny level value (1 / 2)
		if not whole(value,1,E.SHINY_LEVELS) then return "INVALID LEVEL" end
		w.testForce = w.testForce or {}
		w.testForce.shiny = value
	elseif op=="testForceTier" then
		-- 12-14 (producer): the next roll puts this part tier (2–5, 5 = legendary) on every part pad
		if not whole(value,2,5) then return "INVALID TIER" end
		w.testForce = w.testForce or {}
		w.testForce.tier = value
	elseif op=="testForceSet" then
		-- 12-14 (producer): chase this set (planet not needed) and drop a piece of it on every pad next roll; uranus /
		-- neptune are the mythic sets (grade 6), saturn the legendary one
		if not E.SETS[slot] or not E.SETS[slot].planet then return "UNKNOWN SET" end
		w.chase = slot
		w.testForce = w.testForce or {}
		w.testForce.skin = true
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
