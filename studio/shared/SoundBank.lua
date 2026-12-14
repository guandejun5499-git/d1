local Debris=game:GetService("Debris")
local SoundService=game:GetService("SoundService")
local tickSample=122293143209564
local impact=9125672726
local blast=12222065
-- Free Creator Store samples. IDs, mix levels and playback rates are centralized here.
local cues={
	roll={tickSample,.8,.32}, reveal={tickSample,1.6,.45}, buy={135483737426662,1.85,.38},
	assemble={impact,.75,.43}, weld={9119992547,1.9,.35},
	charge={92777055952573,.7,.30}, launch={blast,1.15,.50}, super={blast,.72,.62},
	count={tickSample,1.1,.32}, beat={tickSample,1.8,.44}, shard={tickSample,2,.52},
	lock={impact,1.8,.44}, perfect={tickSample,1.5,.48}, crash={blast,.8,.55},
	streakEnd={75541012837733,1.6,.28}, row={tickSample,1.3,.32}, claim={135483737426662,1.8,.40},
	unlock={81435732851200,1,.50}, flyby={9119379402,1.3,.4}, kick={137721550021975,.64,.3}, snare={101273489328917,1.6,.23}, arpeggio={tickSample,1.4,.2},
	-- 12-04 F13 (M2): placeholder variants of the samples above (speed / volume only). Swap real assets in here later; names stay.
	-- {id, speed, volume = per-cue ceiling, max copies started within 0.5 s (only where given)}
	eggShake={impact,2.2,.30,3}, eggCrack={9119992547,1.2,.42,3},
	eggReveal1={81435732851200,.9,.40,2}, eggReveal2={81435732851200,1,.44,2}, eggReveal3={81435732851200,1.12,.48,2}, eggReveal4={81435732851200,1.25,.52,2},
	sell={135483737426662,2.1,.36,3}, padRise={9119992547,.7,.30,2},
	kunCall={92777055952573,.35,.55,1}, kunHorn={81435732851200,.5,.55,1}, skim={9119379402,1.6,.38,2},
	planetUnlock1={81435732851200,.8,.50,1}, planetUnlock2={81435732851200,.9,.50,1}, planetUnlock3={81435732851200,1,.50,1}, planetUnlock4={81435732851200,1.1,.50,1},
	legendary={81435732851200,1.5,.55,1}, superShiny={81435732851200,1.75,.58,1}, robuxOk={135483737426662,1.5,.45,1},
	-- 12-08 狂热 PERFECT 加强：重低音冲击、冲刺「嗖」、第 3 / 6 / 9… 次的升级音（占位，换正式资源时名字不变）
	feverBoom={impact,.5,.6,2}, whoosh={9119379402,2.1,.42,2}, feverLevel={81435732851200,1.2,.42,4},
}
local Bank={}
-- 12-04 anti-clipping: every cue goes through one SoundGroup with a compressor, each cue has a copy limit,
-- and the summed volume of one-shots started in the last 0.5 s is held under MIX_LIMIT (new sounds are scaled down, never cut).
Bank.MIX_LIMIT=1.6
local group
local live={}
local function mixGroup()
	if group and group.Parent then return group end
	group=SoundService:FindFirstChild("OrbitSFX")
	if not group then
		group=Instance.new("SoundGroup")
		group.Name="OrbitSFX"
		group.Volume=1
		local c=Instance.new("CompressorSoundEffect")
		c.Threshold=-14 c.Ratio=4 c.Attack=.01 c.Release=.15 c.GainMakeup=0
		c.Parent=group
		group.Parent=SoundService
	end
	return group
end
function Bank.has(name) return cues[name]~=nil end
function Bank.play(name,parent,ratio,looped)
	local cue=cues[name]
	if not cue then warn("SoundBank: unknown cue "..tostring(name)) return nil end
	local now=os.clock()
	local same,total=0,0
	for i=#live,1,-1 do
		local l=live[i]
		if now>l.t or not l.s.Parent then table.remove(live,i)
		else total+=l.v if l.n==name then same+=1 end end
	end
	if not looped and cue[4] and same>=cue[4] then return nil end
	local v=cue[3]
	if not looped and total+v>Bank.MIX_LIMIT then v*=math.max(.25,(Bank.MIX_LIMIT-total)/v) end
	local s=Instance.new("Sound")
	s.Name="Orbit_"..name
	s.SoundId="rbxassetid://"..cue[1]
	s.Volume=v
	s.PlaybackSpeed=cue[2]*(ratio or 1)
	s.RollOffMaxDistance=130
	s.Looped=looped==true
	s.SoundGroup=mixGroup()
	s.Parent=parent or SoundService
	s:Play()
	if not looped then
		Debris:AddItem(s,4)
		table.insert(live,{s=s,n=name,v=v,t=now+.5})
	end
	return s
end
function Bank.chord(name)
	for i,r in {1,1.25,1.5} do task.delay((i-1)*.10,Bank.play,name,nil,r) end
end
-- 升级音：四个音一级比一级高，step = 第几级（1 = 连击 3，2 = 连击 6 …），每级整体再高一点
function Bank.level(step)
	local base=1+.08*math.min((step or 1)-1,6)
	for i,r in {1,1.26,1.5,2} do task.delay((i-1)*.07,Bank.play,"feverLevel",nil,base*r) end
end
local generation=0
local playing=false
local fillUntil=0
-- 鼓点过门：接下来约 0.5 s，节拍里每个半拍都打军鼓，音高逐个升
function Bank.feverFill() fillUntil=os.clock()+.5 end
function Bank.fever(on)
	if playing==on then return end
	playing=on
	if not on then Bank.play("streakEnd") end
	generation+=1
	local id=generation
	if not on then return end
	task.spawn(function()
		local step=0
		while generation==id do
			if os.clock()<fillUntil then
				local k=1+.12*((step*2)%8)
				Bank.play("snare",nil,k)
				task.delay(.125,function() if generation==id then Bank.play("snare",nil,k*1.12) end end)
			else
				Bank.play(step%4==2 and "snare" or "kick")
			end
			Bank.play("arpeggio",nil,({1,1.25,1.5,2})[step%4+1])
			step+=1 task.wait(.25)
		end
	end)
end
return Bank
