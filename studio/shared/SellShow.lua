--[[
	SellShow · F8 出售演出（美术，12-03）→ ReplicatedStorage.OrbitShared.SellShow
	客户端表现，不改数据。逻辑在服务器回 sell / sellDuplicates 成功后调用。用户 12-03：整体简洁，特效别夸张；出售页偏到一侧（逻辑做）。
	  SellShow.play(opts)              阻塞跑完（约 2.4–2.8 s，S.len）
	  SellShow.prepare(opts) → S;  S:at(t) 按时间摆好每一帧（编辑模式可逐帧检查）；S:finish() 清理
	opts：
	  shop     回收站 Model（家园 ShopSlots 里 ShopKind = "sell"，里面有 Attachment「SellMouth」）；或直接给 mouth = Vector3
	  from     光点出发点（Vector3），默认本地角色胸前
	  items    { { color = Color3, count = n }, … }：卖掉的每种东西一颗光点（部件用档位色、机器人用稀有度色），最多 10 颗
	  coins    卖得的金币数（决定喷出几枚：< 1,000 → 5，< 50,000 → 8，否则 11）
	  counter  HUD 金币计数器 GuiObject（可省：只播 3D 段）；飞到它中心，它会轻跳，旁边飘「+1,240」
	  all      true = 「卖出所有重复件」：光点和金币按最大档，最后多一圈淡金光
	  gui      2D 部分放进哪个 ScreenGui 的父级（默认 LocalPlayer.PlayerGui；编辑模式预览用 StarterGui）
	时间轴：
	  0.00–0.85 光点从玩家胸前依次飞出（间隔 0.06 s），沿低弧线进投料口，带短尾迹
	  0.85      投料口一圈细绿环 + 柔光一闪，正面三箭头标转 1/3 圈（0.85–1.25）
	  1.10–1.55 投料口向上弹出几枚金币（Billboard 金币图标），升到顶点
	  1.55–2.15 有计数器：金币换成屏幕图标，沿弧线依次飞进计数器（每枚到达计数器轻跳一下）；没计数器：原地缩小淡出
	  2.00–2.40 计数器旁飘出绿色「+1,240」
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = script.Parent
local FX = require(Shared.ShowFX)
local Sound = require(Shared.SoundBank)
local Style = require(Shared.UIStyle)
local R = Style.R

local V = Vector3.new
local hex = Color3.fromHex

local SS = {}
SS.FLY, SS.GAP, SS.EAT, SS.POP, SS.APEX, SS.HOME = 0.5, 0.06, 0.85, 1.1, 1.55, 0.42
SS.COIN_TEX = "rbxassetid://121128587412676" -- pk_coin（M8 金币贴图）
SS.GREEN = hex("7CF29A")

local function ease(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function easeIn(u) u = math.clamp(u, 0, 1) return u * u end
local function easeOut(u) u = math.clamp(u, 0, 1) return 1 - (1 - u) * (1 - u) end
local function bez(a, b, c, u) local m = 1 - u return a * (m * m) + b * (2 * m * u) + c * (u * u) end

local function fxFolder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name, f.Archivable, f.Parent = "_ShowFX", false, workspace
	end
	return f
end

local function guiRoot(opts)
	if opts.gui then return opts.gui end
	local lp = Players.LocalPlayer
	if lp then return lp:WaitForChild("PlayerGui") end
	return game:GetService("StarterGui")
end

local function anchor(name, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, V(0.2, 0.2, 0.2), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

function SS.prepare(opts)
	opts = opts or {}
	local S = setmetatable({ opts = opts, t = -1 }, { __index = SS })
	local mouthAtt = opts.shop and opts.shop:FindFirstChild("SellMouth", true)
	S.mouth = opts.mouth or (mouthAtt and mouthAtt.WorldPosition) or V(0, 6, 0)
	if opts.from then
		S.from = opts.from
	else
		local ch = Players.LocalPlayer and Players.LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		S.from = hrp and (hrp.Position + V(0, 1, 0)) or (S.mouth + V(0, -3, -9))
	end
	S.root = Instance.new("Folder")
	S.root.Name = "SellShow"
	S.root.Parent = fxFolder()

	-- 光点：每种一颗，数量多的大一点
	local items = opts.items or { { color = SS.GREEN, count = 1 } }
	S.orbs = {}
	local maxN = opts.all and 10 or math.min(#items, 10)
	local rng = Random.new(7)
	for i = 1, math.max(1, maxN) do
		local it = items[(i - 1) % math.max(#items, 1) + 1] or { color = SS.GREEN, count = 1 }
		local p = anchor("Orb" .. i, S.root)
		p.Shape = Enum.PartType.Ball
		local d = 0.5 + math.min((it.count or 1) - 1, 4) * 0.06
		p.Size = V(d, d, d)
		p.Color, p.Material, p.Transparency = it.color or SS.GREEN, Enum.Material.Neon, 1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V(0, d * 0.3, 0), V(0, -d * 0.3, 0)
		a0.Parent, a1.Parent = p, p
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime, tr.LightEmission, tr.FaceCamera = 0.18, 0.6, true
		tr.Color = ColorSequence.new(p.Color)
		tr.Transparency = NumberSequence.new(0.35, 1)
		tr.Enabled = false
		tr.Parent = p
		local side = (i % 2 == 0) and 1 or -1
		local spread = V(rng:NextNumber(-1.2, 1.2), rng:NextNumber(-0.4, 0.6), rng:NextNumber(-1.2, 1.2))
		local a = S.from + spread
		local mid = (a + S.mouth) / 2 + V(side * rng:NextNumber(0.5, 1.5), 3 + rng:NextNumber(0, 1.2), 0)
		S.orbs[i] = { part = p, trail = tr, t0 = (i - 1) * SS.GAP, a = a, b = mid, c = S.mouth + V(0, 0.2, 0) }
	end
	S.flyEnd = (#S.orbs - 1) * SS.GAP + SS.FLY
	S.eat = math.max(SS.EAT, S.flyEnd)

	-- 正面三箭头标（转 1/3 圈）
	S.arrows = {}
	if opts.shop then
		local sum, n = V(), 0
		for _, d in ipairs(opts.shop:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "LogoArrow" then
				table.insert(S.arrows, { part = d, base = d.CFrame })
				sum += d.Position
				n += 1
			end
		end
		if n > 0 then
			S.logoC = sum / n
			S.logoAxis = S.arrows[1].base.LookVector
		end
	end

	-- 金币（3D：Billboard 图标，喷出到顶点）
	local coins = opts.coins or 0
	local nc = opts.all and 11 or (coins < 1000 and 5 or coins < 50000 and 8 or 11)
	S.coins = {}
	for i = 1, nc do
		local p = anchor("Coin" .. i, S.root)
		local bb = Instance.new("BillboardGui")
		bb.Size, bb.LightInfluence, bb.AlwaysOnTop, bb.Enabled = UDim2.fromScale(1.3, 1.3), 0, false, false
		bb.Parent = p
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency, img.Size, img.Image = 1, UDim2.fromScale(1, 1), SS.COIN_TEX
		img.Parent = bb
		local ang = (i / nc) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = rng:NextNumber(1.2, 2.6)
		S.coins[i] = {
			part = p, bb = bb, img = img,
			t0 = SS.POP + (i - 1) * 0.025,
			apex = S.mouth + V(math.cos(ang) * r, 4.4 + rng:NextNumber(0, 1.0), math.sin(ang) * r),
			fly0 = SS.APEX + (i - 1) * 0.035,
		}
	end

	-- 2D：飞向计数器的金币图标 + 「+N」
	if opts.counter then
		S.sg = Instance.new("ScreenGui")
		S.sg.Name, S.sg.IgnoreGuiInset, S.sg.DisplayOrder, S.sg.ResetOnSpawn = "_SellShowUI", true, 50, false
		S.sg.Archivable = false
		S.sg.Parent = guiRoot(opts)
		for _, c in ipairs(S.coins) do
			local img = Instance.new("ImageLabel")
			img.Name, img.BackgroundTransparency, img.Image = "FlyCoin", 1, R.ICONS.coin
			img.AnchorPoint, img.Size, img.Visible = Vector2.new(0.5, 0.5), UDim2.fromOffset(34, 34), false
			img.Parent = S.sg
			c.ui = img
		end
		S.plus = Instance.new("TextLabel")
		S.plus.Name, S.plus.Text, S.plus.Visible = "Plus", "+" .. Style.fmt(coins), false
		S.plus.AnchorPoint, S.plus.Size, S.plus.TextXAlignment = Vector2.new(0, 0.5), UDim2.fromOffset(220, 34), Enum.TextXAlignment.Left
		S.plus.Parent = S.sg
		R.text(S.plus, 30, SS.GREEN, 3)
		S.scale = opts.counter:FindFirstChild("_SellPop") or Instance.new("UIScale")
		S.scale.Name = "_SellPop"
		S.scale.Parent = opts.counter
	end
	local last = S.coins[#S.coins]
	S.len = (last and last.fly0 or SS.APEX) + (opts.counter and SS.HOME + 0.45 or 0.35)
	S.fired = {}
	return S
end

-- 计数器中心（屏幕像素，ScreenGui IgnoreGuiInset 坐标）
local function counterPoint(S)
	local c = S.opts.counter
	local inset = game:GetService("GuiService"):GetGuiInset()
	local p = c.AbsolutePosition + c.AbsoluteSize / 2
	local root = c:FindFirstAncestorOfClass("ScreenGui")
	if root and not root.IgnoreGuiInset then p += inset end
	return p, c
end

local function once(S, key, fn)
	if S.fired[key] then return end
	S.fired[key] = true
	if S.live then fn() end
end

function SS.at(S, t)
	S.t = t
	-- ① 光点
	for _, o in ipairs(S.orbs) do
		local u = (t - o.t0) / SS.FLY
		local on = u >= 0 and u < 1
		o.part.Transparency = on and (u < 0.12 and 1 - u / 0.12 or 0.1) or 1
		o.trail.Enabled = on and S.live == true
		if on then
			local k = easeIn(u) * 0.55 + ease(u) * 0.45
			o.part.Position = bez(o.a, o.b, o.c, k)
			if u > 0.8 then o.part.Transparency = 0.1 + (u - 0.8) / 0.2 * 0.9 end -- 进口前淡掉
		end
	end
	-- ② 吃进：细绿环 + 柔光；三箭头转 1/3 圈
	if t >= S.eat then
		once(S, "eat", function()
			FX.ring(CFrame.new(S.mouth), 1.2, 3.2, SS.GREEN, 0.45, { width = 0.15, t0 = 0.3, grow = 0.3 })
			FX.flash(S.mouth, SS.GREEN, 10, 1.2, 0.35)
			Sound.play("sell") -- 12-04 F13
		end)
	end
	if S.logoC then
		local u = ease((t - S.eat) / 0.4)
		local rot = CFrame.new(S.logoC) * CFrame.fromAxisAngle(S.logoAxis, -u * math.pi * 2 / 3) * CFrame.new(-S.logoC)
		for _, a in ipairs(S.arrows) do a.part.CFrame = rot * a.base end
	end
	-- ③ 金币：弹出到顶点 → 飞向计数器（或原地淡出）
	local cp = S.opts.counter and counterPoint(S)
	local cam = workspace.CurrentCamera
	for i, c in ipairs(S.coins) do
		local u = (t - c.t0) / (SS.APEX - SS.POP)
		local up = u >= 0 and t < c.fly0
		c.bb.Enabled = up or (not cp and t >= c.fly0 and t < c.fly0 + 0.3)
		if u >= 0 then
			local k = easeOut(math.min(u, 1))
			c.part.Position = S.mouth:Lerp(c.apex, k) + V(0, math.sin(math.min(u, 1) * math.pi) * 0.6, 0)
			c.img.ImageTransparency = u < 0.15 and 1 - u / 0.15 or 0
		end
		if not cp and t >= c.fly0 then
			local f = math.clamp((t - c.fly0) / 0.3, 0, 1)
			c.bb.Size = UDim2.fromScale(1.3 * (1 - f), 1.3 * (1 - f))
		end
		if cp and c.ui then
			local f = (t - c.fly0) / SS.HOME
			c.ui.Visible = f >= 0 and f < 1
			if f >= 0 and f < 1 then
				local sp = cam:WorldToViewportPoint(c.apex)
				local a = Vector2.new(sp.X, sp.Y)
				local mid = (a + cp) / 2 + Vector2.new(0, -80)
				local k = easeIn(f) * 0.6 + ease(f) * 0.4
				local p = bez(a, mid, cp, k)
				c.ui.Position = UDim2.fromOffset(p.X, p.Y)
				local s = 34 * (1 - 0.35 * f)
				c.ui.Size = UDim2.fromOffset(s, s)
			elseif f >= 1 then
				once(S, "hit" .. i, function() if i % 2 == 1 then Sound.play("count") end end)
			end
		end
	end
	-- ④ 计数器轻跳 + 「+N」
	if cp then
		local last = S.coins[#S.coins]
		local endT = last and (last.fly0 + SS.HOME) or SS.APEX
		local pulse = 0
		for _, c in ipairs(S.coins) do
			local d = t - (c.fly0 + SS.HOME)
			if d >= 0 and d < 0.16 then pulse = math.max(pulse, math.sin(d / 0.16 * math.pi)) end
		end
		S.scale.Scale = 1 + 0.08 * pulse
		local f = (t - endT + 0.15) / 0.55
		S.plus.Visible = f >= 0 and f < 1
		if S.plus.Visible then
			local _, c = counterPoint(S)
			S.plus.Position = UDim2.fromOffset(cp.X + c.AbsoluteSize.X / 2 + 10, cp.Y - 6 - 24 * easeOut(f))
			S.plus.TextTransparency = f > 0.6 and (f - 0.6) / 0.4 or 0
			S.plus.RStroke.Transparency = S.plus.TextTransparency
		end
		if f >= 0 then once(S, "plus", function() Sound.play("claim") end) end
	end
	-- ⑤ 全部卖出：最后一圈淡金光
	if S.opts.all and t >= SS.APEX then
		once(S, "all", function() FX.ring(CFrame.new(S.mouth), 1.5, 5, R.GOLD, 0.6, { width = 0.18, t0 = 0.35, grow = 0.3 }) end)
	end
end

function SS.finish(S)
	for _, a in ipairs(S.arrows) do a.part.CFrame = a.base end
	if S.scale then S.scale:Destroy() end
	if S.sg then S.sg:Destroy() end
	if S.root then S.root:Destroy() end
end

function SS.play(opts)
	local S = SS.prepare(opts)
	S.live = true
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		S:at(math.min(t, S.len))
		if t >= S.len then break end
		RunService.RenderStepped:Wait()
	end
	S:finish()
end

return SS
