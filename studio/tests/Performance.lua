-- M2 rules: cheapest combination per planet (经济数值表第 3 节) plus a few edge cases.
-- {eq, twr, Δv, destIndex, laps, coins, duration (12-03: galaxy v2 hops = distance / 400, Neptune lap 9 s)}; the full 625-combination check is T10 (m2_economy.py --dump-json).
return function(R)
	local rows={
		{1111,2.12,285,1,1,100,16.4},{2221,2.16,643,2,2,605,24.0}, -- 12-13: per-lap base −7% from Mars on (moon stays 100)
		{2231,2,937,3,2,1209,26.7},{2341,2.32,1430,4,2,2418,29.0},
		{2444,1.71,1795,5,2,4836,33.7},{2451,2.46,2210,6,2,9672,35.4},
		{1211,1.37,489,1,2,250,22.4},{1131,2.94,504,1,2,250,15.8},
		{1311,.92,nil,0,0},{3111,1.89,191,0,0},
	}
	for _,row in rows do
		local n,t,e,f=tostring(row[1]):match("(.)(.)(.)(.)")
		local p=R.performance({nose=tonumber(n),tank=tonumber(t),engine=tonumber(e),fins=tonumber(f)})
		local function check(value,want)
			assert(value==want,("%d expected %s got %s"):format(row[1],tostring(want),tostring(value)))
		end
		check(math.round(p.twr*100)/100,row[2])
		check(p.dv and math.round(p.dv),row[3])
		check(p.destIndex or 0,row[4])
		check(p.lapCount or 0,row[5])
		if p.route=="orbit" then
			check(p.coins,row[6])
			check(math.round(p.duration*10)/10,row[7])
			-- gate sequence: one flyby per planet passed, the entry gate (outer planets, 12-02), then the laps; gates strictly increasing
			local entry=if p.destIndex>1 then 1 else 0
			check(#p.laps,p.flybys+entry+p.lapCount)
			local prev=0
			for i,g in p.laps do
				check(g.kind,if i<=p.flybys then "flyby" elseif i<=p.flybys+entry then "entry" else "lap")
				assert(g.gate>prev and g.gate<p.landStart)
				prev=g.gate
			end
		end
	end
	-- A5: the teaser shifts the return and landing by 6 s, starting at the last gate
	local p=R.performance({nose=2,tank=4,engine=5,fins=1})
	local land,dur,last=p.landStart,p.duration,p.laps[#p.laps].gate
	R.teaser(p)
	R.teaser(p)
	assert(p.teaser.body=="neptune" and p.teaser.start==last and p.teaser.finish==last+6)
	assert(p.landStart==land+6 and p.duration==dur+6)
	return #rows
end
