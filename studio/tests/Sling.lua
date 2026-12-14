-- 12-13 A 引力弹弓（E.SLING_ON）：判定、缩短下一段、服务器 / 客户端同一个 plan 位移、演出时间换算、撤销
return function(R,E)
	local near=function(a,b) return math.abs(a-b)<1e-6 end
	local function times(p)
		local out={}
		for _,lap in p.laps do
			for _,f in {"start","gate","finish"} do if lap[f] then table.insert(out,lap[f]) end end
			for _,v in lap.shards or {} do table.insert(out,v) end
		end
		table.insert(out,p.landStart) table.insert(out,p.duration)
		if p.teaser then table.insert(out,p.teaser.start) table.insert(out,p.teaser.finish) end
		return out
	end
	local on,belt=E.SLING_ON,E.BELT_ON
	local ok,err=pcall(function()
		-- 开关关着：和现在一样（不判弹弓、不改 plan）
		E.SLING_ON,E.BELT_ON=false,false
		local off=R.performance({nose=2,tank=4,engine=5,fins=1})
		assert(off.dest=="neptune" and off.flybys==5)
		local before=times(off)
		assert(R.applySling(off,1,"PERFECT",off.laps[1].gate)==nil)
		for k,v in times(off) do assert(v==before[k]) end

		E.SLING_ON=true
		-- 判定：按住够久才有 PERFECT，只点一下最多 GREAT；第一次绿区放宽
		assert(R.sling(.04,.24,false,.5,false)=="PERFECT")
		assert(R.sling(.04,.24,false,.1,false)=="GREAT")
		assert(R.sling(.04+.30,.24,false,.5,false)=="GREAT" and R.sling(.04+.30,.24,false,.5,true)=="PERFECT")
		assert(R.sling(.04+.24+.17,.24,false,.5,false)=="GREAT" and R.sling(.6,.24,false,.5,false)=="MISS")

		-- 海王星：月球掠过门 PERFECT → 月 → 火跳段缩 35%，后面所有时刻提前同样的秒数
		local p=R.performance({nose=2,tank=4,engine=5,fins=1})
		local orig=times(p)
		local from,to=R.slingSegment(p,1)
		assert(near(from,p.laps[1].finish) and near(to,p.laps[2].start) and near(to-from,E.HOPS[1]/p.speed))
		local info=R.applySling(p,1,"PERFECT",p.laps[1].gate)
		assert(info and info.grade=="PERFECT" and not info.belt and near(info.delta,.35*(to-from)) and near(info.newLen,.65*(to-from)))
		assert(near(p.laps[1].finish,from) and near(p.laps[2].start,to-info.delta) and near(p.duration,orig[#orig]-info.delta))
		local d0=p.duration
		-- 同一道门只缩一次；客户端用服务器的 info 做同样的位移
		R.commitSling(p,info)
		assert(near(p.duration,d0))
		local client=R.performance({nose=2,tank=4,engine=5,fins=1})
		R.commitSling(client,info)
		for k,v in times(client) do assert(near(v,times(p)[k])) end
		-- 演出时间：缩短前不变，缩短后的段按比例快放，之后整体加回 delta
		assert(near(R.showTime(p,from-.1),from-.1))
		assert(near(R.showTime(p,from+info.newLen/2),from+info.len/2))
		assert(near(R.showTime(p,p.laps[2].gate),p.laps[2].gate+info.delta))
		-- 第 2 道门 GREAT → 火 → 木跳段缩 10%；两次缩短叠加
		local info2=R.applySling(p,2,"GREAT",p.laps[2].gate)
		assert(near(info2.delta,.10*E.HOPS[2]/p.speed))
		assert(near(p.duration,orig[#orig]-info.delta-info2.delta))
		assert(near(R.showTime(p,p.landStart),R.performance({nose=2,tank=4,engine=5,fins=1}).landStart))
		-- 撤销：邻居半路看到时排 FlightShow 用的原始 plan
		local back=R.unsling(p)
		for k,v in times(back) do assert(near(v,orig[k])) end
		assert(#p.slings==2 and back.slings==nil)
		-- OK / MISS 不缩，但也回 info（演出用）
		local info3=R.applySling(p,3,"OK",p.laps[3].gate)
		assert(info3 and info3.delta==0 and #p.slings==2)
		-- 判得晚（段已经开始）：只缩剩下的，至少留 margin
		local q=R.performance({nose=2,tank=4,engine=5,fins=1})
		local _,t4=R.slingSegment(q,4)
		local late=R.applySling(q,4,"PERFECT",t4-.2)
		assert(near(late.delta,.2-E.SLING.margin))

		-- 火星：最后一道掠过门后面是入轨转场，缩的是入轨门（转场结束），入轨门的开始不动
		local m=R.performance({nose=2,tank=2,engine=2,fins=1})
		assert(m.dest=="mars" and m.laps[2].kind=="entry")
		local entryStart,entryGate=m.laps[2].start,m.laps[2].gate
		local mi=R.applySling(m,1,"PERFECT",m.laps[1].gate)
		assert(near(mi.len,E.PLANETS[2].transfer/m.speed) and near(m.laps[2].start,entryStart) and near(m.laps[2].gate,entryGate-mi.delta))
		assert(near(m.laps[3].start,m.laps[2].gate))

		-- 二级预告（第一次飞海王星）跟着提前
		local tz=R.teaser(R.performance({nose=2,tank=4,engine=5,fins=1}))
		local ts=tz.teaser.start
		local ti=R.applySling(tz,1,"PERFECT",tz.laps[1].gate)
		assert(near(tz.teaser.start,ts-ti.delta))

		-- B 小行星带打开时：火星之后的段不缩（月 → 火照缩）
		E.BELT_ON=true
		local b=R.performance({nose=2,tank=4,engine=5,fins=1})
		local b2=R.applySling(b,2,"PERFECT",b.laps[2].gate)
		assert(b2.belt and b2.delta==0 and b.slings==nil)
		local b1=R.applySling(b,1,"PERFECT",b.laps[1].gate)
		assert(not b1.belt and b1.delta>0)
	end)
	E.SLING_ON,E.BELT_ON=on,belt
	if not ok then error(err,0) end
	return true
end
