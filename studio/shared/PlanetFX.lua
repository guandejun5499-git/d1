--[[
	PlanetFX · 星球锁定态 / 特性特效分层（ReplicatedStorage.OrbitShared.PlanetFX）—— S4 / M5，原画 A-B4（12-01）
	03_planets 建的星球模型里：
	  锁定件：ShieldHex（六边形纹护盾球）、LockIcon（锁图标 BillboardGui 所在 Part）、GlowAnchor 的 LockGlow；
	  特性特效件：属性 FXLayer = 1–4，最外一层另有 FXOuter = true（Part / Decal / ParticleEmitter / Beam / Trail / PointLight 都可以挂）。
	P.setLocked(model, locked)
	  锁定：特性特效只留最外层，并额外 35% 透明（粒子发射率 ×0.65）；锁定件显示。
	  解锁：四层全开，恢复原透明度 / 发射率；锁定件隐藏。
	  建造时（Edit / 服务器）调一次；解锁演出在客户端再调（只改本地显示）。
	  原值第一次读到时存进属性 FX_*，之后都从属性取（和 JupiterReveal 的 Locked* 同一做法）。
	  PulseFX 件：隐藏时打 FXHidden，RocketFX 跳过；锁定外层时 PulseBase / PulseAmp 按 35% 缩。
]]
local P = {}

local function orig(d, key, cur)
	local v = d:GetAttribute("FX_" .. key)
	if v == nil then
		d:SetAttribute("FX_" .. key, cur)
		v = cur
	end
	return v
end

local function fade(t, locked) return locked and 1 - (1 - t) * 0.65 or t end

function P.setLocked(m, locked)
	for _, d in ipairs(m:GetDescendants()) do
		if d:GetAttribute("FXLayer") then
			local show = (not locked) or d:GetAttribute("FXOuter") == true
			if d:IsA("BasePart") or d:IsA("Decal") then
				local t = orig(d, "T", d.Transparency)
				d.Transparency = show and fade(t, locked) or 1
				if d:IsA("BasePart") then
					d:SetAttribute("FXHidden", not show)
					if d:GetAttribute("PulseBase") ~= nil then
						local b = orig(d, "PulseBase", d:GetAttribute("PulseBase"))
						local a = orig(d, "PulseAmp", d:GetAttribute("PulseAmp") or 0.4)
						d:SetAttribute("PulseBase", fade(b, locked and show))
						d:SetAttribute("PulseAmp", (locked and show) and a * 0.65 or a)
					end
				end
			elseif d:IsA("ParticleEmitter") then
				local on = orig(d, "On", d.Enabled)
				local rate = orig(d, "Rate", d.Rate)
				d.Enabled = on and show
				d.Rate = locked and rate * 0.65 or rate
			elseif d:IsA("Beam") or d:IsA("Trail") or d:IsA("PointLight") then
				d.Enabled = orig(d, "On", d.Enabled) and show
			end
		end
	end
	local hex = m:FindFirstChild("ShieldHex")
	if hex then
		local t = orig(hex, "T", hex.Transparency)
		hex.Transparency = locked and t or 1
	end
	local li = m:FindFirstChild("LockIcon")
	local bb = li and li:FindFirstChildOfClass("BillboardGui")
	if bb then bb.Enabled = locked end
	local ga = m:FindFirstChild("GlowAnchor")
	local gb = ga and ga:FindFirstChild("LockGlow")
	if gb then gb.Enabled = locked end
end

return P
