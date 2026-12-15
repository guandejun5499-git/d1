local O=require(game.ReplicatedStorage.OrbitShared.Orbits)
--[[
	FlightCamera · ignition and flight camera (client, art). 12-02 F2 v2 after the playtest ("shaky flybys,
	unnatural orbit entry / exit"):
	  - every flight mode computes an ideal eye / look from smoothed inputs only: the chase direction is the rocket
	    velocity eased at DIR_RATE, flybys use the flyby's own fixed frame (FlightShow seg.dir / seg.radial), so
	    nothing follows the raw per-frame velocity any more;
	  - a mode change cross-fades in rocket-relative space (offsets from the rocket), so a fast rocket never leaves
	    the camera behind and no switch is a cut: ascent → flyby → chase (transfers) → orbit → land (return + landing);
	  - orbit entry blends over 2 s from the chase to the wide orbit shot; the return blends once (1.6 s) from the orbit
	    shot into the landing ride-along, which stays level beside the rocket all the way down;
	  - show.boostKick (FS.boost) swings the camera back and widens the FOV once.
	  - 12-04 F10: during the level-2 teaser segment the shot comes from show.teaserCam (Level2Teaser).
	  - 12-04 A8: show.arriveKick (entering a planet's flyby / orbit) narrows the FOV by up to 8° and releases it.
]]
local View={}
View.__index=View
local DIR_RATE=2.5 -- chase direction easing (1/s)
local BLEND={orbit=2.0,chase=1.0,land=1.6,flyby=1.2,teaser=1.2}
local BLEND_DEFAULT=.8
local function smooth(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
function View.new(camera,frame,pad)
	return setmetatable({camera=camera,frame=frame,pad=pad},View)
end
function View:aim(eye,target,dt,rate)
	if not self.eye then
		self.eye=self.camera.CFrame.Position
		self.look=self.eye+self.camera.CFrame.LookVector*math.max(8,(self.eye-target).Magnitude)
		self.fov=self.camera.FieldOfView
	end
	local k=1-math.exp(-rate*dt)
	self.eye=self.eye:Lerp(eye,k)
	self.look=self.look:Lerp(target,k)
	self.mode=nil
	self.camera.CFrame=CFrame.lookAt(self.eye,self.look)
end
function View:reset()
	if self.fov then self.camera.FieldOfView=self.fov end
	self.fov,self.eye,self.look,self.mode,self.from,self.dir=nil,nil,nil,nil,nil,nil
end
function View:fit()
	local size=self.camera.ViewportSize
	return size.X/size.Y<.8 and 1.35 or 1
end
function View:ignite(hold,height,dt)
	local base=self.pad.Position
	self:aim(base+self.frame:VectorToWorldSpace(Vector3.new(-20,4.5,30))*O.S*self:fit()*(1-.14*math.clamp(hold/1.6,0,1)),base+Vector3.yAxis*height*.62,dt,3.5)
end
-- ideal camera for the current segment → mode, eye, look (world), extra FOV
function View:ideal(show)
	local seg,u,r=show.segment,show.progress,show.position
	local base=self.pad.Position
	local s=O.S*self:fit()
	local d=self.dir
	local up=Vector3.yAxis-d*d.Y
	up=up.Magnitude>1e-3 and up.Unit or Vector3.xAxis
	local side=d:Cross(up).Unit
	if seg.type=="ascent" then
		return "ascent",r+self.frame:VectorToWorldSpace(Vector3.new(-20,4.5,30))*s*(1+.45*u),(r+Vector3.yAxis*6):Lerp(O.bodies.moon.c,.3*u),0
	elseif seg.type=="flyby" and seg.dir then
		-- the flyby's own fixed frame: the rocket holds still on screen while the planet and the gate stream past;
		-- the camera creeps in from 46 to 34 behind, a little outside and to the side, looking slightly down at the planet
		local D,radial=seg.dir,seg.radial
		local across=D:Cross(radial).Unit
		return "flyby",r+(-D*(46-12*u)+radial*12+across*16)*s,r+(D*24-radial*8)*s,8
	elseif seg.type=="teaser" and show.teaserCam then
		-- F10 level-2 teaser (12-04): Level2Teaser writes the shot every frame (over the shoulder toward the wormhole,
		-- long-lens push-in, back to the rocket); the camera only cross-fades into it and out of it
		local c=show.teaserCam
		return "teaser",c.eye,c.look,c.fov-60
	elseif seg.type=="orbit" or seg.type=="teaser" then
		local b=O.bodies[seg.body]
		local normal=b.v:Cross(b.u).Unit
		local radial=(r-b.c).Unit
		local tangent=O.tan(b,b.a0+2*math.pi*u)
		local outward=radial*math.cos(.5)-tangent*math.sin(.5)
		return "orbit",b.c+(outward*(seg.body=="moon" and 2.1 or 1.75)+normal*.62)*b.orbit*self:fit(),r:Lerp(b.c,.42),0
	elseif seg.type=="land" or seg.type=="return" then
		-- return + landing (12-02 "camera swings twice on landing"): one blend from the orbit shot, then ride home and
		-- down beside the rocket on the landing shot's bearing, level with it. The view never goes overhead (the chase
		-- used to, as the return turns vertical) and never swings from looking down to looking up; it settles on the
		-- landing shot (pad offset) as the rocket touches down.
		local off=self.frame:VectorToWorldSpace(Vector3.new(-16,6.5,25))*s
		local h=math.max(0,r.Y-base.Y)
		local look=r+Vector3.yAxis*(seg.type=="land" and 3+2*smooth(u) or 3)
		return "land",r+off*(1+.5*math.clamp(h/(120*O.S),0,1)),look,0
	end
	-- transfers: chase from behind, to the side and above along the eased direction, looking partly toward the next
	-- planet; tightens to a tail chase in a warp
	local w=show.warp or 0
	local ahead=d
	local target=seg.type=="transfer" and seg.body and O.bodies[seg.body] and O.bodies[seg.body].c
	if target and (target-r).Magnitude>1 then
		local a=d:Lerp((target-r).Unit,.4)
		if a.Magnitude>1e-3 then ahead=a.Unit end
	end
	local eye=r+((-d*48+side*20+up*12)*s):Lerp((-d*40+up*8)*s,w)
	local look=r+(ahead*70*s):Lerp(d*60*s,w)
	return "chase",eye,look,24*w
end
function View:flight(show,dt)
	local r=show.position
	local vel=show.velocity
	if vel and vel.Magnitude>1 then
		local v=vel.Unit
		if not self.dir then self.dir=v
		else
			local nd=self.dir:Lerp(v,1-math.exp(-DIR_RATE*dt))
			self.dir=nd.Magnitude>1e-3 and nd.Unit or v
		end
	end
	self.dir=self.dir or Vector3.yAxis
	local mode,eye,look,fovAdd=self:ideal(show)
	-- boost: the camera is shoved back and the FOV widens once (sin bump over the boost decay)
	local kick=show.boostKick or 0
	local bump=kick>0 and math.sin(math.pi*(1-kick)) or 0
	if bump>0 then eye-=self.dir*(16*O.S*bump) fovAdd+=12*bump end
	-- 12-14 A slingshot WARP (FlightShow show.slingKick 0–1): FOV +22 and a short pull back; the FOV eases faster
	-- while it is on and until it is back, so the view is settled before the next gate
	local sk=show.slingKick or 0
	if sk>0 then eye-=self.dir*(10*O.S*sk) fovAdd+=22*sk end
	local ak=show.arriveKick or 0 -- A8：进入一颗星时视野收一下（≤ 8°），收完放回
	if ak>0 then fovAdd-=8*math.sin(math.pi*(1-ak)) end
	if not self.fov then self.fov=self.camera.FieldOfView end
	if mode~=self.mode then
		-- cross-fade from wherever the camera is now, measured from the rocket
		local cf=self.camera.CFrame
		local fromEye=self.eye or cf.Position
		local fromLook=self.look or cf.Position+cf.LookVector*30
		self.from={eye=fromEye-r,rot=CFrame.lookAt(fromEye,fromLook).Rotation,t=0,w=0,dur=BLEND[mode] or BLEND_DEFAULT}
		self.mode=mode
	end
	-- the position blends as an offset from the rocket; the view direction turns each frame from where it is now
	-- toward the (moving) target by the remaining share of the blend, so it never swings through a near-zero look
	-- offset and never flips to the other side when the target has turned past 180°
	local cf=CFrame.lookAt(eye,look)
	local f=self.from
	if f and f.t<f.dur then
		f.t+=dt
		local w=smooth(f.t/f.dur)
		local dist=(look-eye).Magnitude
		eye=r+f.eye:Lerp(eye-r,w)
		f.rot=f.rot:Lerp(cf.Rotation,(w-f.w)/(1-f.w))
		f.w=w
		cf=CFrame.new(eye)*f.rot
		look=eye+cf.LookVector*dist
	end
	self.eye,self.look=eye,look
	self.camera.CFrame=cf
	local fovGoal=(show.fever and 72 or 60)+fovAdd
	self.slingTail=sk>0 or (self.slingTail and math.abs(fovGoal-self.camera.FieldOfView)>0.5) or nil
	self.camera.FieldOfView+=(fovGoal-self.camera.FieldOfView)*(1-math.exp(-(self.slingTail and 14 or 6)*dt))
end
return View
