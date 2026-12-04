--[[
	Orbit Roll · M7 星际鲲鹏新版验收台（Workspace.OrbitWorld._M7ReviewB）
	按用户 12-02 新原画重做的 OrbitShared.KunPeng，（旧版 KunKit / _M7Review 已于 12-03 删除）：
	  近景版 z = 800、远景版 z = 960，高 70，头朝 −X。
	Play 里客户端脚本 KunPengReviewAnim 让它们原地游动。验收通过、用户说删再删。
]]
local SH = game.ReplicatedStorage.OrbitShared:Clone()
SH.Parent = game.ServerStorage
local B = require(SH.BuildLib)
local KP = require(SH.KunPeng)
local V = Vector3.new
local hex = B.hex

local root = workspace.OrbitWorld
local old = root:FindFirstChild("_M7ReviewB")
if old then old:Destroy() end
local m = B.model("_M7ReviewB")
m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

local function label(pos, text, sub, color)
	local a = B.box(V(0.4, 0.4, 0.4), CFrame.new(pos), { Name = "LabelAnchor", Transparency = 1 }, m)
	B.deco(a)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(60, 14)
	bb.LightInfluence = 0
	bb.MaxDistance = 1200
	bb.Parent = a
	for i, t in ipairs({ text, sub }) do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, i == 1 and 0 or 0.6)
		l.Size = UDim2.fromScale(1, i == 1 and 0.58 or 0.4)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = t
		l.TextColor3 = i == 1 and color or hex("C9D1E0")
		l.Parent = bb
		local st = Instance.new("UIStroke", l)
		st.Color = hex("101326")
		st.Thickness = 3
	end
end

local SPOTS = {
	{ lod = "near", base = CFrame.lookAt(V(-150, 70, 800), V(-151, 70, 800)), title = "KUNPENG v2 · NEAR", sub = "new concept · full detail" },
	{ lod = "far", base = CFrame.lookAt(V(-150, 70, 960), V(-151, 70, 960)), title = "KUNPENG v2 · FAR", sub = "new concept · distance LOD" },
}
for _, s in ipairs(SPOTS) do
	local k = KP.build({ lod = s.lod })
	k.Name = "KunPeng_" .. s.lod
	k:SetAttribute("Base", s.base)
	KP.pose(k, KP.wave(s.base, 0), 0)
	k.Parent = m
	label(s.base.Position + V(0, 85, 0), s.title, s.sub, hex("FFD36A"))
end

local anim = Instance.new("Script")
anim.Name = "KunPengReviewAnim"
anim.RunContext = Enum.RunContext.Client
anim.Source = [[
local KP = require(game.ReplicatedStorage:WaitForChild("OrbitShared"):WaitForChild("KunPeng"))
local m = script.Parent
local t0 = os.clock()
game:GetService("RunService").RenderStepped:Connect(function()
	local t = os.clock() - t0
	for _, k in ipairs(m:GetChildren()) do
		local base = k:IsA("Model") and k:GetAttribute("Base")
		if base then KP.pose(k, KP.wave(base, t), t) end
	end
end)
]]
anim.Parent = m

m.Parent = root
SH:Destroy()
return "m7b review ok"
