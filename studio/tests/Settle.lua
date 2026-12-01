-- T3: three hand-calculated settlements, flown gate by gate the way HomeSession.gate does it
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
			rows[i]={kind=lap.kind,coins=coins}
			chain,fever=R.chain(chain,grades[i])
			if i==#plan.laps then fever=false end
		end
		return plan,rows,dust
	end
	-- A · moon, basic rocket, perfect ignition, PERFECT gate, 1 shard, bracket L1, perfect catch
	--   lap 100 × 1 × 1 × 1.25 × 2 × 1.25 = 312.5 → 313; dust 50; bonus (100 + 0) × 2 = 200 → 563
	local plan,rows,dust=fly({nose=1,tank=1,engine=1,fins=1},1.25,{"PERFECT"},{1})
	assert(plan.dest=="moon" and #rows==1 and rows[1].coins==313 and dust==50)
	local bill=R.settle(rows,dust,E.BRACKET[1],"perfect",2,1)
	assert(bill.bonus==200 and bill.total==563,("A %d %d"):format(bill.bonus,bill.total))
	-- B · Jupiter 2231 (nose ×1.3), good ignition ×1.1: moon PERFECT 286, Mars PERFECT 572 (fever starts after it),
	--   lap 1 GREAT in fever 400 × 1.3 × 1 × 1.1 × 1.5 × 2 = 1716, lap 2 OK with 2 shards 400 × 1.3 × 1.5 × 1.1 × 1.2 × 1.5 = 1544.4 → 1544,
	--   dust 2 × 260 = 520; earned 4638; bracket L3 (550 + 10%) × great 1.4 = 1419.32 → 1419; subtotal 6057;
	--   coin ×1.18 (robots + index), money ×2 → 14294.52 → 14295
	plan,rows,dust=fly({nose=2,tank=2,engine=3,fins=1},1.1,{"PERFECT","PERFECT","GREAT","OK"},{[4]=2})
	assert(plan.dest=="jupiter" and plan.flybys==2 and plan.lapCount==2)
	local want={286,572,1716,1544}
	for i,r in rows do assert(r.coins==want[i],("B gate %d = %d"):format(i,r.coins)) end
	assert(dust==520)
	bill=R.settle(rows,dust,E.BRACKET[3],"great",1.4,0,{coin=1.18,money=2})
	assert(bill.flyby==858 and bill.laps==3260 and bill.bonus==1419 and bill.subtotal==6057 and bill.total==14295,("B %d %d"):format(bill.bonus,bill.total))
	-- C · Neptune 2451, normal ignition, 5 flybys OK and 2 laps MISS, crash at L6:
	--   flybys 156 + 312 + 624 + 1248 + 2496, laps 4160 + 6240 = 15236; bonus (9000 + 3809) × 0.5 = 6404.5 → 6405; total 21641
	plan,rows,dust=fly({nose=2,tank=4,engine=5,fins=1},1,{"OK","OK","OK","OK","OK","MISS","MISS"},{})
	assert(plan.dest=="neptune" and #rows==7)
	bill=R.settle(rows,dust,E.BRACKET[6],"crash",nil,0)
	assert(bill.flyby==4836 and bill.laps==10400 and bill.bonus==6405 and bill.total==21641,("C %d %d"):format(bill.bonus,bill.total))
	-- leaving mid-flight: only the gates flown count (first two flybys of C)
	bill=R.settle({rows[1],rows[2]},0,E.BRACKET[6],"crash",nil,0)
	assert(bill.total==468+math.round((9000+468*.25)*.5))
	return 3
end
