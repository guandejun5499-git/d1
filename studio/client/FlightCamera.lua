local O=require(game.ReplicatedStorage.OrbitShared.Orbits)
local View={}
View.__index=View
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
	self.camera.CFrame=CFrame.lookAt(self.eye,self.look)
end
function View:reset()
	if self.fov then self.camera.FieldOfView=self.fov end
	self.fov,self.eye,self.look=nil,nil,nil
end
function View:fit()
	local size=self.camera.ViewportSize
	return size.X/size.Y<.8 and 1.35 or 1
end
function View:ignite(hold,height,dt)
	local base=self.pad.Position
	self:aim(base+self.frame:VectorToWorldSpace(Vector3.new(-20,4.5,30))*O.S*self:fit()*(1-.14*math.clamp(hold/1.6,0,1)),base+Vector3.yAxis*height*.62,dt,3.5)
end
function View:flight(show,dt)
	local seg,u,r=show.segment,show.progress,show.position
	local eye,target,rate
	local base=self.pad.Position
	if seg.type=="orbit" then
		local b=O.bodies[seg.body]
		local normal=b.v:Cross(b.u).Unit
		local radial=(r-b.c).Unit
		local tangent=O.tan(b,b.a0+2*math.pi*u)
		local outward=radial*math.cos(.5)-tangent*math.sin(.5)
		eye=b.c+(outward*(seg.body=="moon" and 2.1 or 1.75)+normal*.62)*b.orbit*self:fit()
		target=r:Lerp(b.c,.42)
		rate=2.4
	elseif seg.type=="ascent" then
		eye=r+self.frame:VectorToWorldSpace(Vector3.new(-20,4.5,30))*O.S*self:fit()*(1+.45*u)
		target=(r+Vector3.yAxis*6):Lerp(O.bodies.moon.c,.3*u)
	elseif seg.type=="transfer" then
		eye=r+Vector3.new(40,-10,60)*O.S
		target=r:Lerp(O.bodies[seg.body].c,.4)
	elseif seg.type=="return" then
		eye=r+self.frame:VectorToWorldSpace(Vector3.new(-26,10,46))*O.S
		target=r:Lerp(base,.25)
	else
		eye=base+self.frame:VectorToWorldSpace(Vector3.new(-16,6.5,25))*O.S*self:fit()
		target=(r+Vector3.yAxis*3):Lerp(base+Vector3.yAxis*5,u)
	end
	self:aim(eye,target,dt,rate or 3)
	self.camera.FieldOfView+=( (show.fever and 72 or 60)-self.camera.FieldOfView)*(1-math.exp(-6*dt))
end
return View
