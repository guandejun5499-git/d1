-- T7 robots: hatch prices and unlocks, hatched robots go to the bag (no auto-equip, 12-07), equip slots, bonus, repairer, guide, rarity odds.
return function(Robots,W,E)
	local rng=Random.new(9157)
	local function fresh(coins)
		local d={coins=coins,flights=1,maxDest=1,index={rockets={},robots={},planets={},claimed={}}}
		W.initialize(d)
		Robots.initialize(d)
		return d
	end
	local d=fresh(200)
	local function apply(op,arg,n,passes)
		local revision=d.workshop.revision
		local reason=Robots.apply(d,op,arg,n,rng,passes)
		assert(reason==nil,op.." "..tostring(reason))
		assert(d.workshop.revision==revision+1)
	end
	local function denied(op,arg,n,passes)
		local revision,coins=d.workshop.revision,d.coins
		assert(Robots.apply(d,op,arg,n,rng,passes)~=nil,op)
		assert(d.workshop.revision==revision and d.coins==coins)
	end
	-- first flight pays 200 = one moon egg (11-30); the guide moves from the egg stand to the Roll
	assert(E.EGGS[1].price==200)
	d.workshop.guide="egg"
	denied("hatch","moon",3)
	denied("hatch","jupiter",1)
	denied("hatch","moon",2)
	apply("hatch","moon",1)
	assert(d.coins==0 and #d.robots==1 and #d.equipped==0 and d.index.robots[d.robots[1].id])
	apply("equip",d.robots[1].uid)
	assert(d.equipped[1]==d.robots[1].uid)
	assert(d.workshop.guide=="roll")
	denied("skipEgg")
	-- one slot: the next robot stays in the bag; the bonus is the equipped one only
	d.coins=600
	apply("hatch","moon",3)
	assert(d.coins==0 and #d.robots==4 and #d.equipped==1 and Robots.slots(d)==1)
	local first=Robots.info(d.robots[1].id)
	local bonus=Robots.bonus(d)
	assert(bonus.coin==first.coin and bonus.luck==first.luck)
	denied("equip",d.robots[2].uid)
	denied("equip","nope")
	apply("unequip",d.robots[1].uid)
	assert(#d.equipped==0 and Robots.bonus(d).coin==0 and #Robots.repairer(d)==0)
	denied("unequip",d.robots[1].uid)
	-- Jupiter arrival: second slot and the Jupiter egg; the Robux pass adds a third
	d.maxDest=3
	assert(Robots.slots(d)==2 and Robots.slots(d,{robotSlot=true})==3)
	apply("equip",d.robots[2].uid)
	apply("equip",d.robots[3].uid)
	denied("equip",d.robots[4].uid)
	apply("equip",d.robots[4].uid,nil,{robotSlot=true})
	d.coins=10000
	apply("hatch","jupiter",1,{robotSlot=true})
	assert(#d.equipped==3) -- hatching never equips: the new robot stays in the bag
	-- losing the pass keeps the first two equipped ones active
	assert(#Robots.active(d)==2 and #Robots.view(d).equipped==2)
	-- repairers (12-04): every equipped robot, highest rarity first
	d.robots={{id="moon_2",uid="a"},{id="jupiter_1",uid="b"},{id="moon_4",uid="c"},{id="neptune_3",uid="d"}}
	d.equipped={"a","b"}
	local rep=Robots.repairer(d)
	assert(#rep==2 and rep[1]=="moon_2" and rep[2]=="jupiter_1")
	d.equipped={"b","c"}
	rep=Robots.repairer(d)
	assert(#rep==2 and rep[1]=="moon_4" and rep[2]=="jupiter_1")
	local b=Robots.bonus(d)
	assert(math.abs(b.coin-(.08+.25))<1e-9 and math.abs(b.luck-.25)<1e-9)
	-- skipping the egg guide
	d.workshop.guide="egg"
	apply("skipEgg")
	assert(d.workshop.guide=="roll")
	-- landing after the first flight points to the egg stand (T13)
	local f=fresh(0)
	f.workshop.guide="launch"
	W.landed(f.workshop)
	assert(f.workshop.guide=="egg")
	-- 10,000 moon eggs: rarity frequencies against the published 60 / 28 / 10 / 2 %
	local counts={0,0,0,0}
	local big=fresh(200*10000)
	for _=1,10000 do
		big.robots,big.equipped={},{}
		assert(Robots.apply(big,"hatch","moon",1,rng)==nil)
		local info=Robots.info(big.robots[1].id)
		counts[info.rarity]+=1
	end
	for r,o in E.EGGS[1].odds do
		assert(math.abs(counts[r]/10000-o.p)<.015,("rarity %d %d"):format(r,counts[r]))
	end
	assert(big.coins==0)
	-- equipBest (U6 / U7): rarity first, then coin bonus; fills only the slots there are (1 before Jupiter, +1 at Jupiter, +1 Robux)
	local e=fresh(0)
	e.robots={{id="moon_1",uid="1"},{id="moon_3",uid="2"},{id="jupiter_2",uid="3"},{id="moon_2",uid="4"}}
	e.robotSerial=4
	assert(Robots.apply(e,"equipBest",nil,nil,rng)==nil)
	assert(#e.equipped==1 and e.equipped[1]=="2")
	e.maxDest=E.EQUIP_BONUS_DEST
	assert(Robots.apply(e,"equipBest",nil,nil,rng,{robotSlot=true})==nil)
	assert(#e.equipped==3 and e.equipped[1]=="2" and e.equipped[2]=="3" and e.equipped[3]=="4")
	assert(Robots.apply(fresh(0),"equipBest",nil,nil,rng)~=nil) -- no robots yet
	return counts
end
