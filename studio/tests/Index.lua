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
	assert(#Index.entries("rocket")==18 and #Index.entries("robot")==12 and #Index.entries("planet")==6)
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
	-- rockets: 5/18 = 27.8% → 25% node; the bonus adds up across tabs
	for _,id in {"moon_full","moon_rich","moon_craft","mars_rich","mars_craft"} do d.index.rockets[id]=true end
	assert(Index.reached(d,"rocket")==1)
	apply("claimIndex","rocket")
	b=Index.bonus(d)
	assert(math.abs(b.coin-.18)<1e-9)
	local v=Index.view(d)
	assert(v.tabs.rocket.count==5 and v.tabs.rocket.claimed==1 and v.tabs.planet.reached==4)
	-- rocket models: full needs all 3 laps flown at a 3-lap destination; rich = nose 3 / 5; craft = fins >= 3
	local plan=Rules.performance({nose=3,tank=3,engine=3,fins=3})
	local models=Index.rocketModels(plan,{nose=3,tank=3,engine=3,fins=3},plan.lapCount)
	local set={}
	for _,id in models do set[id]=true end
	assert(set[plan.dest.."_rich"] and set[plan.dest.."_craft"])
	assert((set[plan.dest.."_full"]==true)==(plan.lapCount>=3))
	assert(#Index.rocketModels(plan,{nose=3,tank=3,engine=3,fins=3},0)==0)
	plan=Rules.performance({nose=1,tank=1,engine=1,fins=1})
	assert(#Index.rocketModels(plan,{nose=1,tank=1,engine=1,fins=1},1)==0)
	return {planet=Index.reached(d,"planet"),robot=n,bonus=b.coin}
end
