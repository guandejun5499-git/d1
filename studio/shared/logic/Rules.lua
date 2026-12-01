local E = require(script.Parent.Economy)
local R = {}
R.basic = {nose=1, tank=1, engine=1, fins=1}

--[[
	R.performance(eq) → plan（M2：5 档部件、6 星直飞、掠过门）
	eq = {nose, tank, engine, fins}，档位 1–5。
	plan.route = "ground" | "suborbital" | "orbit"；入轨时：
	  plan.dest / plan.destIndex：目的地（Economy.PLANETS 的 key / 序号，1 月球 … 6 海王星）
	  plan.laps：门序列（约定 5），按时刻排序：
	    先是途经星的掠过门 {kind="flyby", body, start, gate, finish, base}
	    再是目的地的绕圈门 {kind="lap", body, lap=圈序 1…, start, gate, shards={t1,t2}, base}
	    所有时刻都是从点火松手起算的秒数（已 ÷ 发动机速度）
	  plan.legs：{{body, orbits=0, flyby=true} …, {body=dest, orbits=圈数}}（航线摘要）
	  plan.lapCount / plan.flybys：绕圈门数 / 掠过门数
	  plan.coins：预计绕行金币（只算绕圈门、不含技巧，取整），plan.baseCoins 为未取整值
	  plan.landStart / plan.duration：返航到达台上空 / 落地
]]
function R.performance(eq)
	local n,t,e,f = E.NOSE[eq.nose], E.TANK[eq.tank], E.ENGINE[eq.engine], E.FINS[eq.fins]
	local dry = n[1]+t[1]+e[1]+f[1]
	local wet = dry+t[2]
	local p = {dry=dry,wet=wet,twr=e[2]/wet,speed=e[4],coinFactor=n[3],window=f[3],laps={},legs={}}
	if p.twr < 1 then p.route="ground" return p end
	p.ideal = 1000*e[3]*math.log(wet/dry)
	p.gravity,p.drag,p.stability = 300/p.twr,100*n[2],80/f[2]
	p.dv = p.ideal-p.gravity-p.drag-p.stability
	if p.dv < E.PLANETS[1].dv then p.route="suborbital" return p end
	local dest = 1
	for i,pl in E.PLANETS do if p.dv >= pl.dv then dest = i end end
	local pl = E.PLANETS[dest]
	local count
	if dest == 1 then
		count = math.min(E.MOON_MAX_LAPS, math.floor((p.dv-E.MOON_LAP_OFFSET)/pl.step))
	else
		count = math.min(E.OUTER_MAX_LAPS, E.OUTER_MIN_LAPS+math.floor((p.dv-pl.dv)/pl.step))
	end
	p.route, p.dest, p.destIndex, p.lapCount, p.flybys = "orbit", pl.key, dest, count, dest-1
	local speed = p.speed
	local cursor = E.ASCENT/speed
	-- 途经星：月球 … 目的地的上一颗，各一道掠过门
	for k=1,dest-1 do
		local via = E.PLANETS[k]
		local span = E.FLYBY/speed
		table.insert(p.laps,{kind="flyby",body=via.key,start=cursor,gate=cursor+span*E.FLYBY_GATE_AT,finish=cursor+span,base=via.base})
		table.insert(p.legs,{body=via.key,orbits=0,flyby=true})
		cursor += span
	end
	cursor += pl.transfer/speed
	p.baseCoins = 0
	for k=1,count do
		local duration = pl.lap/speed
		table.insert(p.laps,{kind="lap",body=pl.key,lap=k,start=cursor,gate=cursor+duration,
			shards={cursor+.36*duration,cursor+.64*duration},base=pl.base})
		p.baseCoins += pl.base*n[3]*(1+E.LAP_STEP*(k-1))
		cursor += duration
	end
	table.insert(p.legs,{body=pl.key,orbits=count})
	p.coins = math.round(p.baseCoins)
	p.returnTime = (dest==1 and E.MOON_RETURN or pl.transfer+E.OUTER_RETURN_EXTRA)/speed
	p.landStart = cursor+p.returnTime
	p.duration = p.landStart+E.LAND
	return p
end

-- 一道门的金币。绕圈门：基础 × 鼻锥 × (1 + 0.5 × 圈序) × 点火 × 判定 × 碎片 × 狂热；
-- 掠过门：途经星基础 × 鼻锥 × 点火 × 判定 × 狂热（没有圈序和碎片）。
function R.gateCoins(plan,lap,ignition,gate,shards,fever)
	local feverMult = fever and E.FEVER_MULT or 1
	if lap.kind == "flyby" then
		return math.round(lap.base*plan.coinFactor*ignition*gate*feverMult), 1, 1
	end
	local order = 1+E.LAP_STEP*(lap.lap-1)
	local shard = 1+E.SHARD_BONUS*shards
	return math.round(lap.base*plan.coinFactor*order*ignition*gate*shard*feverMult), order, shard
end
-- 一道门的保底金币（坠毁时只给这部分，11-30）：每圈基础 × 鼻锥，绕圈再乘圈序；不取整，结算时合计后再取整
function R.gateFloor(plan,lap)
	if lap.kind == "flyby" then return lap.base*plan.coinFactor end
	return lap.base*plan.coinFactor*(1+E.LAP_STEP*(lap.lap-1))
end
function R.shardCoins(plan,lap)
	return math.round(lap.base*E.SHARD_COIN*plan.coinFactor)
end

--[[
	R.settle(rows, dust, bracket, result, catchFactor, streak, mult) → 结算
	rows：已飞过的门（gate 的 coins 已含全部倍率）；dust：星尘碎片金币；bracket：Economy.BRACKET 的一级
	回收奖金 = (固定奖金 + 本趟门金币与星尘 × 分成) × 接住倍率 × 连续完美加成（与 m2_economy.py 一致）
	本趟到账 = (掠过门 + 绕圈门 + 星尘 + 回收奖金) × mult.coin（1 + 机器人 + 图鉴）× mult.money（Robux 金钱 ×2）
	坠毁（11-30）：只给保底 = Σ 已飞过的门的 r.floor（R.gateFloor）× mult.coin × mult.money；点火、判定、星尘、狂热、
	  回收奖金都不算（bill.floor = true，bonus = 0）
]]
function R.settle(rows,dust,bracket,result,catchFactor,streak,mult)
	local flyby,laps = 0,0
	for _,r in rows do
		if r.kind=="flyby" then flyby+=r.coins else laps+=r.coins end
	end
	local coinMult,money = mult and mult.coin or 1, mult and mult.money or 1
	if result=="crash" then
		local floor = 0
		for _,r in rows do floor += r.floor or 0 end
		floor = math.round(floor)
		return {flyby=flyby,laps=laps,dust=dust,bonus=0,subtotal=floor,coinMult=coinMult,money=money,floor=true,
			total=math.round(floor*coinMult*money)}
	end
	local earned = flyby+laps+dust
	local factor = catchFactor
	local streakMult = 1+E.STREAK_STEP*math.clamp(streak-1,0,E.STREAK_MAX)
	local bonus = math.round((bracket.bonus+earned*bracket.share)*factor*streakMult)
	local subtotal = earned+bonus
	return {flyby=flyby,laps=laps,dust=dust,bonus=bonus,subtotal=subtotal,coinMult=coinMult,money=money,
		total=math.round(subtotal*coinMult*money)}
end

function R.gauge(t)
	if t<1.6 then return math.clamp(t/1.6,0,1),0 end
	if t<2.5 then return (t-1.6)/.9,1 end
	return math.clamp((t-2.5)/.9,0,1),2
end
function R.ignition(t)
	local v,stage=R.gauge(t)
	if stage==0 then
		if v>=.75 and v<=.95 then return "perfect",1.25 end
		if v>=.60 and v<=.97 then return "good",1.1 end
		return "normal",1
	end
	if stage==2 and v>=.78 and v<=.93 then return "super",1.6 end
	return "stall",1
end
function R.gate(errorTime,window,fever)
	local d=math.abs(errorTime-.04)
	local perfect=window+(fever and .05 or 0)
	if d<=perfect then return "PERFECT",2 end
	if d<=perfect+.18 then return "GREAT",1.5 end
	if d<=.5 then return "OK",1.2 end
	return "MISS",1
end
function R.chain(previous,grade)
	local count=if grade=="PERFECT" then previous+1 else 0
	return count,count>=2
end

function R.catch(left,win)
	if left<0 then return "crash",.5 end
	if left<=win then return "perfect",2 end
	if left<=win+.4 then return "great",1.4 end
	return "early",1
end
-- Clock segments are rebased whenever fever or an early catch changes playback speed.
function R.position(clock,now)
	local t=clock.t+math.max(0,now-clock.wall)*clock.rate
	if clock.slow and t>clock.slow then
		t=clock.slow+(t-clock.slow)*.36/clock.rate
	end
	return t
end
return R
