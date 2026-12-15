-- T8 index: entries, progress nodes, one claim per node, bonus, rocket models, robots lit by hatching.
return function(Index,Robots,W,Rules,E)
	local d={coins=0,flights=1,maxDest=0}
	W.initialize(d)
	Index.initialize(d)
	Robots.initialize(d)
	local function apply(op,tab)
		local revision=d.workshop.revision
		assert(Index.apply(d,op,tab)==nil,op.." "..tostring(tab))
		assert(d.workshop.revision==revision+1)
	end
	local function denied(op,tab)
		local revision=d.workshop.revision
		assert(Index.apply(d,op,tab)~=nil,op)
		assert(d.workshop.revision==revision)
	end
	assert(#Index.entries("rocket")==27 and #Index.entries("robot")==12 and #Index.entries("planet")==6)
	for _,tab in Index.TABS do assert(#Index.entries(tab)==E.INDEX_TOTAL[tab]) end
	denied("claimIndex","planet")
	denied("claimIndex","nope")
	-- planets: 1/6 = 17% → no node; 2/6 = 33% → 25% node; 6/6 → all four
	d.index.planets.moon=true
	assert(Index.reached(d,"planet")==0)
	d.index.planets.mars=true
	assert(Index.reached(d,"planet")==1)
	apply("claimIndex","planet")
	denied("claimIndex","planet")
	assert(math.abs(Index.bonus(d).coin-.03)<1e-9 and Index.bonus(d).luck==0)
	for _,pl in E.PLANETS do d.index.planets[pl.key]=true end
	assert(Index.reached(d,"planet")==4)
	for _=1,3 do apply("claimIndex","planet") end
	denied("claimIndex","planet")
	local b=Index.bonus(d)
	assert(math.abs(b.coin-.15)<1e-9 and math.abs(b.luck-.1)<1e-9)
	-- robots: event / limited entries do not count; 3/12 = 25%
	d.index.robots.kun=true
	d.index.robots.limited_1=true
	assert(Index.count(d,"robot")==0)
	d.maxDest=1
	d.coins=600
	assert(Robots.apply(d,"hatch","moon",3,Random.new(5))==nil)
	local n=Index.count(d,"robot")
	assert(n>=1 and n<=3)
	-- rockets (D stage, 27 cards: 4 factory + 5 planet sets × original / shiny / super): 6/27 = 22% → no node,
	-- 7/27 = 25.9% → 25% node; the bonus adds up across tabs
	local cards=Index.entries("rocket")
	for k=1,6 do d.index.rockets[cards[k]]=true end
	assert(Index.reached(d,"rocket")==0)
	d.index.rockets[cards[7]]=true
	assert(Index.reached(d,"rocket")==1)
	apply("claimIndex","rocket")
	b=Index.bonus(d)
	assert(math.abs(b.coin-.18)<1e-9)
	local v=Index.view(d)
	assert(v.tabs.rocket.count==7 and v.tabs.rocket.claimed==1 and v.tabs.planet.reached==4)
	-- D stage: flights no longer light rocket cards (rocketModels is off); a card lights when all 4 pieces are held
	-- (noteSets: factory = 4 parts of the tier, planet = 4 set pieces, at the card's shiny level or better)
	local plan=Rules.performance({nose=3,tank=3,engine=3,fins=3})
	assert(#Index.rocketModels(plan,{nose=3,tank=3,engine=3,fins=3},plan.lapCount)==0)
	local sd={coins=0,flights=1,maxDest=6}
	W.initialize(sd)
	Index.initialize(sd)
	for _,slot in E.SLOTS do sd.workshop.skins[slot.."_mars_1"]=1 end
	sd.workshop.bag={nose_3=1,tank_3=1,engine_3=1}
	Index.noteSets(sd)
	assert(sd.index.rockets.s_mars_1 and sd.index.rockets.s_mars_0 and not sd.index.rockets.s_mars_2 and not sd.index.rockets.f_3_0)
	sd.workshop.bag.fins_3=1
	Index.noteSets(sd)
	assert(sd.index.rockets.f_3_0)
	-- 12-14 ownsPiece (price card NEW = not owned; same rule as the chase chip): bag / bay look / pad look, any shiny level
	local ow={bag={},shinyBag={},staged={},pad={},skins={},look={},padLook={}}
	assert(not Index.ownsPiece(ow,"nose","mars"))
	ow.skins["nose_mars_2"]=1
	assert(Index.ownsPiece(ow,"nose","mars") and not Index.ownsPiece(ow,"tank","mars") and not Index.ownsPiece(ow,"nose","jupiter"))
	ow.skins["nose_mars_2"]=0
	assert(not Index.ownsPiece(ow,"nose","mars")) -- sold the last one
	ow.look.tank="mars_0"
	ow.padLook.fins="jupiter_1"
	assert(Index.ownsPiece(ow,"tank","mars") and Index.ownsPiece(ow,"fins","jupiter"))
	local _,heldSkin=Index.held(ow)
	assert(Index.ownsPiece(ow,"fins","jupiter",heldSkin) and not Index.ownsPiece(ow,"engine","mars",heldSkin))
	return {planet=Index.reached(d,"planet"),robot=n,bonus=b.coin}
end
