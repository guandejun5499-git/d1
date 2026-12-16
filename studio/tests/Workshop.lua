-- Run in Studio with the shipped rules (M2 Economy prices, save v2: no v1 migration).
-- T4: offers / sold are arrays (one entry per part pad), buy takes the pad index; T6: sell and sell duplicates.
return function(W,Rules,E)
	local Http=game:GetService("HttpService")
	local rng=Random.new(734)
	local function fresh(flights)
		local d={coins=10000,flights=flights}
		W.initialize(d)
		return d
	end
	local d=fresh(0)
	local function apply(op,slot,tier)
		local reason=W.apply(d,op,slot,tier,rng)
		assert(reason==nil,op.." "..tostring(reason))
	end
	local function denied(op,slot,tier)
		local revision=d.workshop.revision
		assert(W.apply(d,op,slot,tier,rng)~=nil,op)
		assert(d.workshop.revision==revision)
	end
	local function offer(slot,tier)
		d.workshop.offers[slot],d.workshop.sold[slot]={tier},{false}
	end
	denied("roll")
	apply("assemble")
	assert(d.workshop.guide=="launch" and d.workshop.reach==1) -- 12-01: farthest planet an assembled rocket reaches
	d.flights=1
	W.landed(d.workshop)
	assert(d.workshop.guide=="egg") -- T13: the egg stand comes first after the first flight; rolling moves on
	apply("roll")
	local w=d.workshop
	assert(w.guide=="tank" and w.bag.tank_2==1 and w.sold.tank[1] and w.offers.tank[1]==2 and #w.offers.nose==1)
	denied("buy","tank",1)
	apply("stage","tank",2)
	assert(w.bag.tank_2==0 and w.pad.tank==1)
	d=Http:JSONDecode(Http:JSONEncode(d))
	W.initialize(d)
	w=d.workshop
	assert(w.staged.tank==2 and w.pad.tank==1 and w.guide=="tank" and w.luckLv==1 and w.rollsLv==1)
	apply("assemble")
	-- staged stays as the rocket on the pad (inventory: bag + staged)
	assert(w.pad.tank==2 and w.staged.tank==2 and w.guide=="second")
	assert(#Rules.performance(w.pad).laps==2)
	W.landed(w)
	assert(w.guide=="free")
	offer("engine",3)
	denied("buy","engine",2) -- no pad 2
	denied("buy","engine",1.5)
	apply("buy","engine",1)
	assert(d.coins==7800 and w.bag.engine_3==1)
	denied("buy","engine",1) -- already bought
	offer("tank",3)
	apply("buy","tank",1)
	assert(d.coins==6000)
	apply("stage","tank",3)
	assert(w.bag.tank_2==1 and w.bag.tank_3==0)
	denied("assemble") -- basic + giant + basic + basic is too heavy
	denied("stage","nose",6) -- tiers are 1–5
	denied("stage","nose",2.5)
	apply("stage","engine",3)
	assert(w.jupiter) -- 1331 reaches Jupiter (Δv 1004)
	apply("stage","engine",0)
	assert(w.jupiter and w.bag.engine_3==1 and w.bag.engine_0==nil)
	denied("assemble") -- missing engine
	apply("stage","engine",3)
	apply("assemble")
	assert(w.bag.tank_2==1 and w.pad.tank==3 and w.pad.engine==3)
	assert(Rules.performance(w.pad).dest=="jupiter")
	assert(w.reach==E.PLANET_INDEX.jupiter)
	W.landed(w)
	-- regression: swap one slot and keep the elite parts already on the rocket
	offer("nose",2)
	apply("buy","nose",1)
	apply("stage","nose",2)
	apply("assemble")
	assert(w.pad.nose==2 and w.pad.tank==3 and w.pad.engine==3)
	assert(w.bag.nose_2==0 and w.bag.tank_3==0 and w.bag.engine_3==0 and w.bag.tank_2==1)
	-- bracket L1–L6, luck 1x–3x, pads 1–3 (each upgrade costs the current level's price)
	d.coins=3000000
	d.maxDest=6 -- 12-05 (a28c917): LUCK stays locked until elite opens
	for _,cost in {300,1500,4000,20000,300000} do
		local before=d.coins
		apply("upgrade")
		assert(d.coins==before-cost)
	end
	assert(w.level==6)
	denied("upgrade")
	for _,cost in {800,5000,20000,100000,1000000} do
		local before=d.coins
		apply("upgradeLuck")
		assert(d.coins==before-cost)
	end
	assert(w.luckLv==6 and W.context(d).luck==3)
	denied("upgradeLuck")
	for _,cost in {5000,500000} do
		local before=d.coins
		apply("upgradeRolls")
		assert(d.coins==before-cost)
	end
	assert(w.rollsLv==3 and W.context(d).pads==3)
	denied("upgradeRolls")
	-- Robux luck ×2, extra pad (+1 → 4), potion ×1.5
	local ctx=W.context(d,{luck2=true,extraPad=true,potion=true,robotLuck=.5})
	assert(math.abs(ctx.luck-(3+.5)*2*1.5)<1e-9 and ctx.pads==4)
	apply("roll")
	for _,slot in E.SLOTS do assert(#w.offers[slot]==3 and #w.sold[slot]==3) end
	d.coins=0
	offer("fins",2)
	denied("buy","fins",1)
	-- Studio test kits: each planet's kit reaches that planet
	for key,kit in W.testKits do
		local p=Rules.performance(kit)
		assert(p.route=="orbit" and (key=="range" or key=="elite" or p.dest==key),key)
	end
	-- odds: luck multiplies tiers 3–5, advanced stays, basic takes the rest; normalised once over 100%
	local function near(a,b) return math.abs(a-b)<1e-9 end
	local o=W.odds(1)
	assert(near(o[1],.497) and near(o[2],.32) and near(o[3],.13) and near(o[4],.045) and near(o[5],.008)) -- 12-11 producer: epic 4.5, legendary 0.8
	o=W.odds(3)
	assert(near(o[1],.131) and near(o[3],.39))
	o=W.odds(6)
	local sum=0 for _,p in o do sum+=p end
	assert(near(sum,1) and o[1]==0 and near(o[3]/o[4],13/4.5))
	-- v3.2 TIER_GATE: moon (and not flown) 70 / 30, mars opens elite, jupiter epic, saturn+ everything
	o=W.odds(1,0)
	assert(near(o[1],.7) and near(o[2],.3) and o[3]==0 and o[4]==0 and o[5]==0)
	assert(near(W.odds(1,1)[1],.7))
	o=W.odds(2,2)
	assert(near(o[1],.48) and near(o[3],.2) and o[4]==0)
	o=W.odds(1,3)
	assert(near(o[1],.52) and near(o[4],.04) and o[5]==0)
	assert(near(W.odds(1,4)[5],.008) and near(W.odds(1,6)[1],.497))
	assert(W.context({workshop=w,maxDest=1}).odds[3]==0)
	-- veteran save starts at the roll guide
	local legacy=fresh(3)
	assert(legacy.workshop.pad.tank==1 and legacy.workshop.guide=="roll")
	d=legacy
	apply("roll")
	apply("roll")
	assert(d.workshop.bag.tank_2==1)
	-- pity: a slot with 10 draws without elite only draws elite / epic / legendary next
	local low={NextNumber=function() return 0 end}
	d.workshop.pity={nose=10,tank=10,engine=10,fins=9}
	assert(W.apply(d,"roll",nil,nil,low)==nil)
	assert(d.workshop.offers.nose[1]==3 and d.workshop.pity.nose==0 and d.workshop.offers.fins[1]==1 and d.workshop.pity.fins==10)
	-- moon only: pity does not count and never forces elite
	d.maxDest=1
	d.workshop.pity={nose=12}
	assert(W.apply(d,"roll",nil,nil,low)==nil)
	assert(d.workshop.offers.nose[1]==1 and d.workshop.pity.nose==0)
	d.maxDest=nil
	-- 10,000 draws at luck 1x match the published odds
	local counts={0,0,0,0,0}
	for _=1,2500 do
		d.workshop.pity={}
		apply("roll")
		for _,list in d.workshop.offers do counts[list[1]]+=1 end
	end
	local want=W.odds(1)
	for i=1,5 do assert(math.abs(counts[i]/10000-want[i])<.02,("tier %d %.4f"):format(i,counts[i]/10000)) end
	assert(next(d.workshop.legend)~=nil) -- 12-01: slots that rolled a legendary are remembered (first-legendary callout)
	-- T6 sell: the rocket on the pad keeps its part even after staged moved on; one of each part is kept
	d=fresh(1)
	w=d.workshop
	w.bag={tank_2=2,engine_3=1}
	w.staged={nose=1,tank=2,engine=1,fins=1}
	w.pad={nose=1,tank=2,engine=3,fins=1}
	d.coins=0
	assert(W.sellable(w,"engine",3)==0 and W.sellable(w,"tank",2)==2)
	denied("sell","engine_3",1) -- on the pad
	denied("sell","tank_1",1) -- basic
	denied("sell","tank_2",3) -- more than the bag holds
	denied("sell","tank_2",0)
	denied("sell","rocket_2",1)
	apply("sell","tank_2",1)
	assert(d.coins==200 and w.bag.tank_2==1)
	apply("sellDuplicates")
	assert(d.coins==400 and w.bag.tank_2==0 and w.bag.engine_3==1)
	denied("sellDuplicates")
	-- T13 hints: only after the guide, first one whose coins are reached; dismissed or used once and gone
	d=fresh(1)
	w=d.workshop
	d.maxDest=6
	w.guide="second"
	d.coins=900
	assert(W.hint(d)==nil)
	w.guide="free"
	d.coins=299
	assert(W.hint(d)==nil)
	d.coins=300
	assert(W.hint(d).key=="bracket")
	denied("dismissHint","nope")
	apply("dismissHint","bracket")
	denied("dismissHint","bracket")
	assert(W.hint(d)==nil)
	d.coins=800
	assert(W.hint(d).key=="rollUp")
	apply("upgradeLuck")
	assert(w.hints.rollUp and W.hint(d)==nil)
	d=fresh(1)
	d.workshop.guide="free"
	d.maxDest=6
	d.coins=5000
	apply("upgrade")
	assert(d.workshop.hints.bracket and W.hint(d).key=="rollUp")
	-- 12-09 Studio test: skip the new-player guide (a new save counts one flight and gets the basic rocket on the pad)
	d=fresh(0)
	assert(W.applyTest(d,"testSkipGuide")==nil and d.workshop.guide=="free" and d.flights==1 and d.workshop.pad.tank==1)
	assert(W.applyTest(d,"testSkipGuide")~=nil)
	-- 12-14 sets plan 5.2 #4 / #7: chasePads = the chased set's unsold pieces on the pads (cheapest, front row on a tie)
	local cw={chase="mars",offers={nose={0,3,0},tank={2},engine={0},fins={1,0}},sold={nose={false,false,false},tank={false},engine={true},fins={false,false}},
		skinOffers={nose={"mars_1",false,"mars_0"},tank={false},engine={"mars_0"},fins={false,"jupiter_0"}},offerShiny={nose={1,0,0}}}
	local cp=W.chasePads(cw)
	assert(cp.nose and cp.nose.k==3 and cp.nose.shiny==0 and cp.nose.price==W.skinPrice("mars",0) and W.skinPrice("mars",1)>W.skinPrice("mars",0))
	assert(cp.tank==nil and cp.engine==nil and cp.fins==nil) -- part pad / bought / another set
	cw.sold.nose[3]=true
	assert(W.chasePads(cw).nose.k==1 and W.chasePads(cw).nose.shiny==1)
	cw.chase=nil
	assert(next(W.chasePads(cw))==nil)
	-- 12-14 buySlot (producer: buy from the set chip): the server picks the pad (cheapest, front-most on a tie) and buys it as "buy"
	local function slotSave(coins)
		local sd=fresh(1)
		local sw=sd.workshop
		sw.guide="free"
		sw.chase="mars"
		sw.offers.nose,sw.sold.nose={0,0,2},{false,false,false}
		sw.skinOffers={nose={"mars_1","mars_0",false}}
		sw.offerShiny={nose={1,0,0}}
		sd.coins=coins
		return sd,sw
	end
	local price0=W.skinPrice("mars",0)
	local sd,sw=slotSave(price0)
	assert(W.apply(sd,"buySlot","nose","mars")==nil)
	assert(sd.coins==0 and sw.sold.nose[2] and not sw.sold.nose[1] and sw.skins.nose_mars_0==1)
	assert(W.apply(sd,"buySlot","nose","mars")=="ALREADY OWNED")
	sd,sw=slotSave(price0-1)
	local rev=sw.revision
	local why=W.apply(sd,"buySlot","nose","mars")
	assert(why and string.find(why,"MORE COINS") and sd.coins==price0-1 and not sw.sold.nose[2] and sw.revision==rev)
	sd,sw=slotSave(10^6)
	assert(W.apply(sd,"buySlot","tank","mars")=="NOT ON A PAD")
	assert(W.apply(sd,"buySlot","nose","jupiter")=="SET CHANGED" and W.apply(sd,"buySlot","nose",3)=="SET CHANGED")
	assert(W.apply(sd,"buySlot","wing","mars")=="UNKNOWN SLOT")
	sw.sold.nose[2]=true
	assert(W.apply(sd,"buySlot","nose","mars")==nil and sw.sold.nose[1] and sw.skins.nose_mars_1==1)
	assert(W.apply(sd,"buySlot","nose","mars")=="ALREADY OWNED")
	sd,sw=slotSave(10^6)
	sw.sold.nose={true,true,false}
	assert(W.apply(sd,"buySlot","nose","mars")=="NOT ON A PAD")
	return {offers=counts,checks="gift, resume, inventory, tiers 1–5, invalid builds, prices, jupiter unlock, upgrades bracket / luck / pads, context, multi-pad roll, test kits, odds, tier gate, pity, reach, sell, hints, chase pads, buy from the chip"}
end
