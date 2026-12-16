return function(R)
	local chain,on=R.chain(0,"PERFECT")
	assert(chain==1 and not on)
	chain,on=R.chain(chain,"PERFECT")
	assert(chain==2 and not on) -- 12-08: fever needs 3 PERFECTs in a row
	chain,on=R.chain(chain,"PERFECT")
	assert(chain==3 and on)
	assert(R.gate(.25,.18,on)=="PERFECT")
	chain,on=R.chain(chain,"GREAT")
	assert(chain==0 and not on)
	assert(R.gate(.25,.18,on)=="GREAT")
	assert(R.gate(.53,.18,false)=="OK" and R.gate(.55,.18,false)=="MISS")
	-- 12-02 anti-mash: 0.3 s before the OK window counts as MISS, earlier is ignored, late is not "too early"
	assert(not R.tooEarly(-.45) and R.tooEarly(-.5) and R.tooEarly(-.75) and not R.tooEarly(-.8) and not R.tooEarly(.6))
	assert(R.ignition(1.36)=="perfect" and R.ignition(3.265)=="super")
	assert(R.ignition(3.4)=="stall" and R.ignition(.3)=="normal")
	assert(R.ignition(1.21)=="perfect" and R.ignition(1.51)=="perfect" and R.ignition(1.18)=="good" and R.ignition(1.53)=="good")
	assert(R.ignition(3.21)=="super" and R.ignition(3.33)=="super" and R.ignition(3.19)=="stall" and R.ignition(3.35)=="stall")
	assert(R.catch(.15,.16)=="perfect" and R.catch(.5,.16)=="great")
	assert(R.catch(.6,.16)=="early" and R.catch(-.01,.16)=="crash")
	local clock={wall=1,t=2,rate=1.2,slow=8}
	assert(math.abs(R.position(clock,7)-8.36)<.00001)
	return true
end