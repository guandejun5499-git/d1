local E = require(script.Parent.Economy)
local R = {}
R.basic = {nose=1, tank=1, engine=1, fins=1}

--[[
	R.performance(eq) → plan（M2：5 档部件、6 星直飞、掠过门）
	eq = {nose, tank, engine, fins}，档位 1–5。
	plan.route = "ground" | "suborbital" | "orbit"；入轨时：
	  plan.dest / plan.destIndex：目的地（Economy.PLANETS 的 key / 序号，1 月球 … 6 海王星）
	  plan.laps：门序列（约定 5），按时刻排序：
	    先是途经星的掠过门 {kind="flyby", body, start, gate, finish, base}；相邻两道之间隔一段星间转场 Economy.HOPS
	    外层星（火星起）再有一道入轨门 {kind="entry", body=目的地, start=转场开始, gate=转场结束（= 第 1 圈 start）, base}（12-02）
	    再是目的地的绕圈门 {kind="lap", body, lap=圈序 1…, start, gate, shards={t1,t2}, base}
	    所有时刻都是从点火松手起算的秒数（已 ÷ 发动机速度）
	  plan.legs：{{body, orbits=0, flyby=true} …, {body=dest, orbits=圈数}}（航线摘要）
	  plan.lapCount / plan.flybys：绕圈门数 / 掠过门数
	  plan.coins：预计绕行金币（只算绕圈门、不含技巧，取整），plan.baseCoins 为未取整值
	  plan.landStart / plan.duration：返航到达台上空 / 落地
	  plan.teaser（只在 R.teaser 之后）：{body, start=最后一圈结束, finish=start+6}，返航从 finish 开始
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
		-- star-to-star hop before the next flyby gate (12-02, so the flight between planets can be seen)
		if k<dest-1 then cursor += E.HOPS[k]/speed end
	end
	-- 12-02: flying into an outer planet passes its gate once before the first lap (the entry gate, judged like a flyby)
	if dest>1 then
		local from = cursor
		cursor += pl.transfer/speed
		table.insert(p.laps,{kind="entry",body=pl.key,start=from,gate=cursor,base=pl.base})
	end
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

-- A5（12-04）：首次飞海王星（存档 seenLevel2 还没置）的那趟，最后一圈结束后在海王星多停 E.L2_TEASER 秒播二级预告，
-- 返航和落地整体后移（catchWindow 不变）。时长按实际秒数，不 ÷ 发动机速度（最后一道门后狂热已退，时钟倍率 = 1）。
function R.teaser(p)
	if p.route~="orbit" or p.teaser then return p end
	local start = p.laps[#p.laps].gate
	p.teaser = {body=p.dest, start=start, finish=start+E.L2_TEASER}
	p.landStart += E.L2_TEASER
	p.duration += E.L2_TEASER
	return p
end

-- 一道门的金币。绕圈门：基础 × 鼻锥 × (1 + 0.5 × 圈序) × 点火 × 判定 × 碎片 × 狂热；
-- 掠过门 / 入轨门：这颗星的每圈基础 × 鼻锥 × 点火 × 判定 × 狂热（没有圈序和碎片）。
function R.gateCoins(plan,lap,ignition,gate,shards,fever)
	local feverMult = fever and E.FEVER_MULT or 1
	if lap.kind ~= "lap" then
		return math.round(lap.base*plan.coinFactor*ignition*gate*feverMult), 1, 1
	end
	local order = 1+E.LAP_STEP*(lap.lap-1)
	local shard = 1+E.SHARD_BONUS*shards
	return math.round(lap.base*plan.coinFactor*order*ignition*gate*shard*feverMult), order, shard
end
-- 一道门的保底金币（坠毁时只给这部分，11-30）：每圈基础 × 鼻锥，绕圈再乘圈序；不取整，结算时合计后再取整
function R.gateFloor(plan,lap)
	if lap.kind ~= "lap" then return lap.base*plan.coinFactor end
	return lap.base*plan.coinFactor*(1+E.LAP_STEP*(lap.lap-1))
end
function R.shardCoins(plan,lap)
	return math.round(lap.base*E.SHARD_COIN*plan.coinFactor)
end

--[[
	R.settle(rows, dust, bracket, result, catchFactor, streak, mult) → 结算
	rows：已飞过的门（gate 的 coins 已含全部倍率）；dust：星尘碎片金币；bracket：Economy.BRACKET 的一级
	回收奖金 = (固定奖金 + 本趟门金币与星尘 × 分成) × 接住倍率 × 连续完美加成（与 m2_economy.py 一致）
	本趟到账 = (掠过门 + 入轨门 + 绕圈门 + 星尘 + 回收奖金) × mult.coin（1 + 机器人 + 图鉴）× mult.money（Robux 金钱 ×2）
	坠毁（11-30）：只给保底 = Σ 已飞过的门的 r.floor（R.gateFloor）× mult.coin × mult.money；点火、判定、星尘、狂热、
	  回收奖金都不算（bill.floor = true，bonus = 0）
]]
function R.settle(rows,dust,bracket,result,catchFactor,streak,mult)
	local flyby,entry,laps = 0,0,0
	for _,r in rows do
		if r.kind=="flyby" then flyby+=r.coins elseif r.kind=="entry" then entry+=r.coins else laps+=r.coins end
	end
	local coinMult,money = mult and mult.coin or 1, mult and mult.money or 1
	if result=="crash" then
		local floor = 0
		for _,r in rows do floor += r.floor or 0 end
		floor = math.round(floor)
		return {flyby=flyby,entry=entry,laps=laps,dust=dust,bonus=0,subtotal=floor,coinMult=coinMult,money=money,floor=true,
			total=math.round(floor*coinMult*money)}
	end
	local earned = flyby+entry+laps+dust
	local factor = catchFactor
	local streakMult = 1+E.STREAK_STEP*math.clamp(streak-1,0,E.STREAK_MAX)
	local bonus = math.round((bracket.bonus+earned*bracket.share)*factor*streakMult)
	local subtotal = earned+bonus
	return {flyby=flyby,entry=entry,laps=laps,dust=dust,bonus=bonus,subtotal=subtotal,coinMult=coinMult,money=money,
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
-- 12-02 anti-mash: a press within Economy.EARLY_MISS seconds before a gate's OK window is that gate's MISS
-- (earlier presses are still ignored), so mashing BOOST no longer finds the PERFECT window for free
function R.tooEarly(errorTime)
	local d=math.abs(errorTime-.04)
	return errorTime<.04 and d>.5 and d<=.5+E.EARLY_MISS
end
R.FEVER_NEED = E.FEVER_NEED -- PERFECTs in a row for orbit fever (the HUD shows FEVER n/3)
function R.chain(previous,grade)
	local count=if grade=="PERFECT" then previous+1 else 0
	return count,count>=E.FEVER_NEED -- 12-08: 3 PERFECTs in a row (was 2)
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
