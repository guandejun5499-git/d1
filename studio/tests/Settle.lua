-- T3: hand-calculated settlements (A–D; C and D are crashes that pay the floor only), flown gate by gate the way HomeSession.gate does it
-- (streak and fever run across flyby and lap gates; fever ends after the last gate).
return function(R,E)
	local GRADE={PERFECT=2,GREAT=1.5,OK=1.2,MISS=1}
	local function fly(eq,ignition,grades,shards)
		local plan=R.performance(eq)
		local rows,dust,chain,fever={},0,0,false
		for i,lap in plan.laps do
			local count=shards[i] or 0
			if lap.kind=="lap" then dust+=count*R.shardCoins(plan,lap) end
			local coins=R.gateCoins(plan,lap,ignition,GRADE[grades[i]],count,fever)
			rows[i]={kind=lap.kind,coins=coins,floor=R.gateFloor(plan,lap)}
			chain,fever=R.chain(chain,grades[i])
			if i==#plan.laps then fever=false end
		end
		return plan,rows,dust
	end
	-- 12-13: per-lap base −7% (moon 93, Mars 186, Jupiter 372, Saturn 744, Uranus 1488, Neptune 2976)
	-- A · moon, basic rocket, perfect ignition, PERFECT gate, 1 shard, bracket L1, perfect catch
	--   lap 93 × 1 × 1 × 1.25 × 2 × 1.25 = 290.625 → 291; dust 46.5 → 47; bonus (100 + 0) × 2 = 200 → 538
	local plan,rows,dust=fly({nose=1,tank=1,engine=1,fins=1},1.25,{"PERFECT"},{1})
	assert(plan.dest=="moon" and #rows==1 and rows[1].coins==291 and dust==47)
	local bill=R.settle(rows,dust,E.BRACKET[1],"perfect",2,1)
	assert(bill.bonus==200 and bill.total==538,("A %d %d"):format(bill.bonus,bill.total))
	-- B · Jupiter 2231 (nose ×1.3), good ignition ×1.1: moon PERFECT 93 × 1.3 × 1.1 × 2 = 265.98 → 266, Mars PERFECT 531.96 → 532,
	--   Jupiter entry gate (12-02) PERFECT 372 × 1.3 × 1.1 × 2 = 1063.92 → 1064 (12-08: fever starts after this third PERFECT),
	--   lap 1 GREAT in fever 372 × 1.3 × 1 × 1.1 × 1.5 × 2 = 1595.88 → 1596, lap 2 OK with 2 shards 372 × 1.3 × 1.5 × 1.1 × 1.2 × 1.5 = 1436.29 → 1436,
	--   dust 2 × 242 = 484; earned 5378; bracket L3 (550 + 10%) × great 1.4 = 1522.92 → 1523; subtotal 6901;
	--   coin ×1.18 (robots + index), money ×2 → 16286.36 → 16286
	plan,rows,dust=fly({nose=2,tank=2,engine=3,fins=1},1.1,{"PERFECT","PERFECT","PERFECT","GREAT","OK"},{[5]=2})
	assert(plan.dest=="jupiter" and plan.flybys==2 and plan.lapCount==2 and plan.laps[3].kind=="entry")
	local want={266,532,1064,1596,1436}
	for i,r in rows do assert(r.coins==want[i],("B gate %d = %d"):format(i,r.coins)) end
	assert(dust==484)
	bill=R.settle(rows,dust,E.BRACKET[3],"great",1.4,0,{coin=1.18,money=2})
	assert(bill.flyby==798 and bill.entry==1064 and bill.laps==3032 and bill.bonus==1523 and bill.subtotal==6901 and bill.total==16286,("B %d %d"):format(bill.bonus,bill.total))
	-- C · Neptune 2451, normal ignition, 5 flybys OK, the entry gate OK and 2 laps MISS, crash at L6 (11-30: crash pays the floor only):
	--   floor = flybys (93 + 186 + 372 + 744 + 1488) × 1.3 = 3747.9, entry 2976 × 1.3 = 3868.8, laps 2976 × 1.3 × (1 + 1.5) = 9672 → 17288.7 → 17289;
	--   ignition, grades, shards, fever and the bracket bonus do not count; robots / index / Robux still multiply
	plan,rows,dust=fly({nose=2,tank=4,engine=5,fins=1},1,{"OK","OK","OK","OK","OK","OK","MISS","MISS"},{})
	assert(plan.dest=="neptune" and #rows==8)
	bill=R.settle(rows,dust,E.BRACKET[6],"crash",nil,0)
	assert(bill.floor and bill.bonus==0 and bill.total==17289,("C %d %d"):format(bill.bonus,bill.total))
	bill=R.settle(rows,dust,E.BRACKET[6],"crash",nil,0,{coin=1.25,money=2})
	assert(bill.total==43223,("C mult %d"):format(bill.total))
	-- leaving mid-flight counts as a crash: only the floor of the gates flown (first two flybys of C: 279 × 1.3 = 362.7 → 363)
	bill=R.settle({rows[1],rows[2]},0,E.BRACKET[6],"crash",nil,0)
	assert(bill.total==363,("leave %d"):format(bill.total))
	-- D · first flight crashed: basic rocket, moon 1 lap → floor 93 (12-13: a plain catch gives 93 + 100 = 193, 7 short of a Moon Egg at 200)
	plan,rows,dust=fly({nose=1,tank=1,engine=1,fins=1},1,{"OK"},{})
	assert(R.settle(rows,dust,E.BRACKET[1],"crash",nil,0).total==93)
	plan,rows,dust=fly({nose=1,tank=1,engine=1,fins=1},1,{"MISS"},{})
	assert(R.settle(rows,dust,E.BRACKET[1],"early",1,0).total==193 and E.EGGS[1].price==200)
	return 4
end
