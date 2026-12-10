-- 12-08 star map: flight log (10 newest), records by priority, one red dot per flight, crashes never count, old saves (4.1).
return function(S,E)
	-- new player: the card's first appearance lights the intro dot
	local d={coins=0,flights=0,maxDest=0,bestFlight=0}
	S.initialize(d)
	assert(#d.flightLog==0 and S.view(d).dot=="intro")
	local function fly(f)
		local maxBefore,bestBefore=d.maxDest,d.bestFlight
		d.flights+=1
		f.maxBefore,f.bestBefore=maxBefore,bestBefore
		local recs=S.record(d,f)
		-- like HomeSession.settle: maxDest and bestFlight move on a crash too
		d.maxDest=math.max(d.maxDest,f.reached or 0)
		d.bestFlight=math.max(d.bestFlight,f.coins)
		return recs
	end
	-- 1. first flight to the Moon: new planet (dot "planet", newPlanet moon)
	local r=fly({dest="moon",laps=1,dv=300,coins=200,perfects=1,gates=1,reached=1})
	assert(#r==1 and r[1].kind=="planet" and r[1].key=="moon")
	assert(d.starMap.dot=="planet" and d.starMap.newPlanet=="moon")
	assert(d.planets.moon.firstFlight==1 and d.planets.moon.bestLaps==1 and d.planets.moon.visits==1)
	S.apply(d,"starSeen")
	assert(d.starMap.dot==nil and d.starMap.newPlanet==nil and S.view(d).dot==nil)
	-- 2. more laps at the Moon and more coins: two records, laps first, one dot "record"
	r=fly({dest="moon",laps=3,dv=520,coins=500,perfects=3,gates=3,reached=1})
	assert(#r==2 and r[1].kind=="laps" and r[1].before==1 and r[2].kind=="coins" and r[2].before==200)
	assert(d.starMap.dot=="record" and d.starMap.newPlanet==nil)
	-- 3. a crash at the Moon: no laps / coins records, no stats
	S.apply(d,"starSeen")
	r=fly({dest="moon",laps=4,dv=560,coins=900,perfects=2,gates=4,crashed=true,reached=1})
	assert(#r==0 and d.starMap.dot==nil and d.flightLog[1].crashed==true and d.planets.moon.bestLaps==3 and d.planets.moon.visits==2)
	-- 4. first time at Mars but crashed (12-08 user): still a new planet (dot, newPlanet, firstFlight), no laps / coins stats
	r=fly({dest="mars",laps=1,dv=640,coins=300,perfects=0,gates=3,crashed=true,reached=2})
	assert(#r==1 and r[1].kind=="planet" and r[1].key=="mars" and d.starMap.dot=="planet" and d.starMap.newPlanet=="mars")
	assert(d.planets.mars.firstFlight==d.flights and d.planets.mars.bestLaps==nil and d.planets.mars.visits==nil)
	local firstMars=d.flights
	-- 5. landed at Mars with more coins: laps (none recorded yet) + coins; the unopened planet dot stays
	r=fly({dest="mars",laps=2,dv=720,coins=1000,perfects=2,gates=3,reached=2})
	assert(r[1].kind=="laps" and r[1].before==nil and r[2].kind=="coins" and r[2].before==900 and #r==2)
	assert(d.starMap.dot=="planet" and d.starMap.newPlanet=="mars" and d.planets.mars.firstFlight==firstMars and d.planets.mars.visits==1)
	-- a later plain record does not downgrade the unopened planet dot
	r=fly({dest="mars",laps=3,dv=760,coins=100,perfects=2,gates=4,reached=2})
	assert(r[1].kind=="laps" and d.starMap.dot=="planet" and d.starMap.newPlanet=="mars")
	-- 6. first time at Jupiter, landed: new planet with laps and stats
	S.apply(d,"starSeen")
	r=fly({dest="jupiter",laps=2,dv=950,coins=950,perfects=2,gates=4,reached=3})
	assert(r[1].kind=="planet" and r[1].key=="jupiter" and d.planets.jupiter.firstFlight==d.flights and d.planets.jupiter.bestLaps==2)
	-- same laps, fewer coins: nothing
	S.apply(d,"starSeen")
	r=fly({dest="mars",laps=3,dv=760,coins=100,perfects=2,gates=4,reached=3})
	assert(#r==0 and d.starMap.dot==nil)
	-- log keeps the 10 newest, newest first
	for _=1,8 do fly({dest="moon",laps=1,dv=300,coins=10,perfects=0,gates=1,reached=1}) end
	assert(#d.flightLog==S.MAX and d.flightLog[1].n==d.flights and d.flightLog[10].n==d.flights-9)
	-- lastDv follows the pad
	d.workshop={pad={nose=1,tank=1,engine=1,fins=1}}
	S.noteRocket(d)
	local dv=S.padDv(d)
	assert(dv==nil or d.lastDv==dv)
	-- old save (4.1): planets up to maxDest are legacy, no intro dot, a legacy planet's first laps are recorded silently
	local old={coins=50,flights=7,maxDest=2,bestFlight=1200}
	S.initialize(old)
	assert(old.planets.moon.legacy and old.planets.mars.legacy and old.planets.jupiter==nil and S.view(old).dot==nil)
	old.flights+=1
	r=S.record(old,{dest="mars",laps=2,dv=700,coins=800,perfects=1,gates=3,reached=2,maxBefore=2,bestBefore=1200})
	assert(#r==1 and r[1].kind=="laps" and r[1].before==nil and old.starMap.dot==nil)
	assert(old.planets.mars.visits==1 and old.planets.mars.firstFlight==nil and old.planets.mars.bestLaps==2)
	-- the next more-laps flight there is a normal record
	old.flights+=1
	r=S.record(old,{dest="mars",laps=3,dv=760,coins=900,perfects=1,gates=4,reached=2,maxBefore=2,bestBefore=1200})
	assert(r[1].kind=="laps" and r[1].before==2 and old.starMap.dot=="record")
	return true
end
