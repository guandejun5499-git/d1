-- T11 star-whale + T9 robot grants: orbs from the seed, open window, coins, haul → save (potion, scales → kun),
-- event / limited robot info, Robux price rules, Robots.give.
return function(Kun,Robots,W,E)
	local K=E.KUN
	-- 12-14: the cruise is switched off for now (KunEvent reads K.enabled); the orb / reward rules below stay tested
	assert(K.enabled==false)
	-- Orbs: perBody on every planet, the same list for the same seed, all inside the duration
	local a,b=Kun.orbs(77),Kun.orbs(77)
	assert(#a==K.perBody*#E.PLANETS)
	local per={}
	for i,orb in a do
		assert(orb.id==i and orb.t>=0 and orb.t<=K.duration and orb.a>=0 and orb.a<=1)
		assert(b[i].t==orb.t and b[i].a==orb.a and b[i].body==orb.body)
		per[orb.body]=(per[orb.body] or 0)+1
	end
	for _,pl in E.PLANETS do assert(per[pl.key]==K.perBody) end
	assert(Kun.orbs(78)[1].a~=a[1].a)
	-- Open window: from t (a little slack) to t + life
	local orb={t=3}
	assert(not Kun.open(orb,100,102.5) and Kun.open(orb,100,103) and Kun.open(orb,100,108) and not Kun.open(orb,100,108.5))
	-- Coins: destination base × 1.5 × (1 + robot coin) (12-13: base −7% from Mars on, Neptune 2976; the moon stays 100)
	assert(Kun.coins(1,0)==150 and Kun.coins(1,.1)==165 and Kun.coins(6,0)==4464)
	local rng=Random.new(5)
	local potions,scales=0,0
	for _=1,20000 do
		local r=Kun.roll(3,0,rng)
		assert(r.coins==558)
		if r.potion then potions+=1 end
		if r.scale then scales+=1 end
	end
	assert(math.abs(potions/20000-K.potionChance)<.006 and math.abs(scales/20000-K.scaleChance)<.003)
	-- Haul into the save: coins, potion time stacks, 12 scales = one kun robot and 2 left
	local d={coins=0,flights=3,maxDest=1,index={rockets={},robots={},planets={},claimed={}}}
	W.initialize(d)
	Robots.initialize(d)
	local haul=Kun.haul()
	assert(Kun.grant(d,haul,1000)==0 and d.coins==0)
	for _=1,12 do Kun.add(haul,{coins=150,potion=false,scale=true}) end
	Kun.add(haul,{coins=150,potion=true,scale=false})
	assert(haul.orbs==13 and haul.coins==1950 and haul.potions==1 and haul.scales==12)
	assert(Kun.grant(d,haul,1000)==1)
	assert(d.coins==1950 and d.kunScales==2 and d.luckPotionUntil==1000+K.potionTime)
	assert(#d.robots==1 and d.robots[1].id=="kun" and d.equipped[1]==d.robots[1].uid and d.index.robots.kun)
	local bonus=Robots.bonus(d)
	assert(bonus.coin==K.kunCoin and bonus.luck==K.kunLuck)
	-- A second potion while the first runs adds 5 min to it
	local h2=Kun.haul()
	Kun.add(h2,{coins=0,potion=true,scale=false})
	Kun.grant(d,h2,1100)
	assert(d.luckPotionUntil==1000+2*K.potionTime)
	-- Robot info: event and limited robots are legend rarity and not regular
	assert(Robots.info("kun").kind=="event" and Robots.info("limited_2").kind=="limited" and Robots.info("limited_4")==nil)
	assert(Robots.info("moon_1").kind=="regular" and Robots.info("kun_1")==nil)
	-- Robux prices: unlocked egg, not yet lit; limited always; kun never
	assert(Robots.robux(d,"moon_4")==E.ROBOT_ROBUX[4] and Robots.robux(d,"jupiter_1")==nil)
	assert(Robots.robux(d,"limited_1")==E.LIMITED_ROBOT.robux and Robots.robux(d,"kun")==nil and Robots.robux(d,"nope")==nil)
	Robots.give(d,"moon_4")
	assert(Robots.robux(d,"moon_4")==nil and d.index.robots.moon_4)
	assert(#d.robots==2 and #d.equipped==1) -- one slot: the bought robot waits in the bag
	d.maxDest=3
	assert(Robots.robux(d,"jupiter_1")==E.ROBOT_ROBUX[1])
	return {orbs=#a,potions=potions,scales=scales}
end
