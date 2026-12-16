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

-- C 阶段（12-11）：套装效果写进 plan，服务器判定 / 结算和客户端提示都读 plan 上同一个值，所以两边一致。
-- active = Workshop.activeSet(台上外观) → {set, n} 或 nil；shiny = 闪光金币加成合计（0.02 / 0.05 每件，看得见的那件）。
--   plan.set / setPieces / setBonus（2 件起 +E.SET_TWO）/ shinyBonus / setFour（4 件的效果名）
--   火星 plan.flybyMult；木星 每圈 lap.shards 3 颗；土星 plan.window +；天王星 plan.feverNeed；海王星 plan.catchBoost
--   不穿套装时只多写 feverNeed / setBonus=0 / shinyBonus，其余和 R.performance 完全一样。
function R.applySet(p,active,shiny)
	p.feverNeed, p.setBonus, p.shinyBonus = E.FEVER_NEED, 0, shiny or 0
	if not (active and active.n>=2 and E.SETS[active.set]) then return p end
	local s = E.SETS[active.set]
	p.set, p.setPieces, p.setBonus = active.set, active.n, E.SET_TWO
	if active.n<4 then return p end
	p.setFour = s.four
	if s.four=="flybyX2" then
		p.flybyMult = s.mult
	elseif s.four=="shardPlus1" then
		for _,lap in p.laps do
			if lap.kind=="lap" then
				local d = lap.gate-lap.start
				lap.shards = {}
				for j,u in s.at do lap.shards[j] = lap.start+u*d end
			end
		end
	elseif s.four=="perfectWindow" then
		p.window += s.window
	elseif s.four=="feverNeed" then
		p.feverNeed = s.need
	elseif s.four=="catchBonus" then
		p.catchBoost = s.bonus
	end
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
		-- C stage: the 4-piece Mars set doubles flyby gates (not the entry gate); plan.flybyMult is nil otherwise
		local setMult = if lap.kind=="flyby" and plan.flybyMult then plan.flybyMult else 1
		return math.round(lap.base*plan.coinFactor*ignition*gate*feverMult*setMult), 1, 1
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
	-- C stage: the rocket bonus (2-piece set + shiny pieces) joins the permanent multipliers (Economy.SET_STACK)
	local rocket = mult and mult.rocket or 0
	if rocket~=0 then coinMult = if E.SET_STACK=="add" then coinMult+rocket else coinMult*(1+rocket) end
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
	-- C stage: the 4-piece Neptune set adds to the catch bonus only (mult.catch = 0.40), not to gates or stardust
	local bonus = math.round((bracket.bonus+earned*bracket.share)*factor*streakMult*(1+(mult and mult.catch or 0)))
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
--[[
	12-13 A 引力弹弓（E.SLING_ON 打开时才用；关着时掠过门照旧走 R.gate，航段时刻不变）
	R.sling(errorTime, window, fever, held, first)：掠过门按住、松手判定。errorTime = 松手时刻 − 门时刻；held = 按住的秒数，
	  不到 E.SLING.holdMin（只点一下）最多 GREAT；first = 第一次用弹弓，PERFECT 窗口加宽 E.SLING.firstWindow。
	R.slingSegment(plan, i)：掠过门 i 后面那一段：from = 掠过窗口结束，to = 下一道掠过门的开始（或入轨门 = 转场结束）。
	R.slingBelt(plan, i)：这一段有没有小行星（E.BELT_ON 关着时都没有；B 上线后火星之后的段有）。
	R.applySling(plan, i, grade, t)：按判定缩短这一段，返回 info（不缩也返回，给演出用）：
	  {i, grade, cut, from, len = 原段长, newLen = 缩短后段长, delta = 缩掉的秒数, belt}
	  t = 判定那一刻的服务器时刻；判得晚、段已经开始时，只缩剩下的部分。delta > 0 时改 plan（R.commitSling）。
	R.commitSling(plan, info)：把 info.to 以后的所有时刻（后面的门、碎片、返航、落地、预告）提前 info.delta 秒，
	  记进 plan.slings。服务器和客户端各自对同一个 plan 用同一个 info，所以两边一致。
	R.showTime(plan, t)：FlightShow 是按发射时的原始航段排的；把服务器时刻 t 换算回原始时间轴（缩短的那段按比例快放）。
	R.unsling(plan)：复制一份、把缩短撤掉的原始 plan（邻居半路看到时用来排 FlightShow）。
]]
function R.sling(errorTime,window,fever,held,first)
	local grade,k=R.gate(errorTime,window+(if first then E.SLING.firstWindow else 0),fever)
	if grade=="PERFECT" and (held or 0)<E.SLING.holdMin then grade,k="GREAT",1.5 end
	return grade,k
end
function R.slingSegment(plan,i)
	local lap,nxt=plan.laps[i],plan.laps[i+1]
	if not lap or lap.kind~="flyby" or not nxt then return nil end
	return lap.finish,if nxt.kind=="entry" then nxt.gate else nxt.start
end
function R.slingBelt(plan,i)
	-- 掠过门的序号就是途经星的序号（1 月球 …）；火星（2）起后面那段是小行星带
	return E.BELT_ON and plan.laps[i]~=nil and plan.laps[i].kind=="flyby" and i>=2
end
local SHIFT={"start","gate","finish"}
local function shift(plan,at,delta)
	local function move(v) return if v>=at-1e-6 then v+delta else v end
	for _,lap in plan.laps do
		for _,f in SHIFT do if lap[f] then lap[f]=move(lap[f]) end end
		if lap.shards then for j,v in lap.shards do lap.shards[j]=move(v) end end
	end
	plan.landStart,plan.duration=move(plan.landStart),move(plan.duration)
	if plan.teaser then plan.teaser.start,plan.teaser.finish=move(plan.teaser.start),move(plan.teaser.finish) end
end
function R.applySling(plan,i,grade,t)
	if not E.SLING_ON then return nil end
	local from,to=R.slingSegment(plan,i)
	if not from then return nil end
	local cut=E.SLING.cut[grade] or 0
	local info={i=i,grade=grade,cut=cut,from=from,to=to,len=to-from,newLen=to-from,delta=0,belt=R.slingBelt(plan,i)}
	if cut<=0 or info.belt then return info end
	local left=to-math.max(from,t or from)-E.SLING.margin
	info.delta=math.max(0,math.min(cut*info.len,left))
	info.newLen=info.len-info.delta
	if info.delta>0 then R.commitSling(plan,info) end
	return info
end
function R.commitSling(plan,info)
	if not info or (info.delta or 0)<=0 then return plan end
	plan.slings=plan.slings or {}
	for _,s in plan.slings do if s.i==info.i then return plan end end -- 同一道门只缩一次
	shift(plan,info.to,-info.delta)
	table.insert(plan.slings,{i=info.i,from=info.from,to=info.to-info.delta,len=info.len})
	return plan
end
function R.showTime(plan,t)
	local add=0
	for _,s in plan.slings or {} do
		if t>=s.to then add+=s.len-(s.to-s.from)
		elseif t>s.from then return s.from+add+(t-s.from)*s.len/(s.to-s.from)
		else break end
	end
	return t+add
end
function R.unsling(plan)
	if not plan.slings or #plan.slings==0 then return plan end
	local copy=table.clone(plan)
	copy.laps={}
	for k,lap in plan.laps do
		copy.laps[k]=table.clone(lap)
		if lap.shards then copy.laps[k].shards=table.clone(lap.shards) end
	end
	if plan.teaser then copy.teaser=table.clone(plan.teaser) end
	for k=#plan.slings,1,-1 do
		local s=plan.slings[k]
		shift(copy,s.to,s.len-(s.to-s.from))
	end
	copy.slings=nil
	return copy
end
R.FEVER_NEED = E.FEVER_NEED -- PERFECTs in a row for orbit fever (the HUD shows FEVER n/3)
function R.chain(previous,grade,need)
	local count=if grade=="PERFECT" then previous+1 else 0
	return count,count>=(need or E.FEVER_NEED) -- 12-08: 3 PERFECTs in a row (was 2); C stage: plan.feverNeed (4-piece Uranus = 2)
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
