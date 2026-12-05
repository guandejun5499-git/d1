--[[
	PotionFX · F11 幸运药水生效（美术，12-03）→ ReplicatedStorage.OrbitShared.PotionFX
	客户端表现。驱动方式：服务器把到期时间写进玩家属性 LuckPotionUntil（workspace:GetServerTimeNow() 时间），
	客户端脚本 StarterPlayerScripts.PotionAura 监听所有玩家：有效期内给角色挂光环，本地玩家另有屏幕边计时图标。
	逻辑只需要写这一个属性；「喝下」那一刻 PotionAura 看到属性变大会自动放一次 burst。
	  PF.aura(character) → h          脚下三叶草光环（贴图圆盘，不用霓虹）+ 慢慢往上飘的小三叶草；h:destroy()
	  PF.auraAt(h, t)                 按时间摆光环（转动 / 呼吸），PotionAura 每帧调用；编辑模式可逐帧检查
	  PF.burst(character)             喝下：细绿环 + 一把三叶草散开 + 柔光一闪（克制，不全屏）
	  PF.slot(buffs, opts) → s        计时图标：药水图标 + 绿色倒计时点环 + 「×1.5 4:59」；opts.total 总时长（默认 300）
	  PF.slotAt(s, remaining)         按剩余秒数摆好（最后 10 s 闪烁；≤ 0 时缩小淡出，返回 true = 播完可删）
	  PF.buffBar(screenGui, counter)  增益栏：竖排容器，贴在 HUD 金币计数器下方（用户 12-03：以后其他增益也竖着排这里）
]]
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Shared = script.Parent
local FX = require(Shared.ShowFX)
local Sound = require(Shared.SoundBank)
local Style = require(Shared.UIStyle)
local R = Style.R

local V = Vector3.new
local V2 = Vector2.new
local hex = Color3.fromHex

local PF = {}
PF.CLOVER_TEX = "rbxassetid://111098248929834" -- pk_clover（M8 拾取物三叶草贴图）
PF.GLOW = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
PF.GREEN, PF.DEEP = hex("49E27F"), hex("1E8A4A")
PF.RADIUS = 3.2 -- 光环半径（格）
PF.TOTAL = 300

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function footY(ch)
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hrp then return 3 end
	return hrp.Size.Y / 2 + (hum and hum.HipHeight or 2) - 0.05
end

---------------------------------------------------------------- 3D 光环
function PF.aura(ch)
	local hrp = ch:WaitForChild("HumanoidRootPart", 5)
	if not hrp then return nil end
	local d = PF.RADIUS * 2
	local disc = new("Part", { Name = "_PotionAura", Size = V(d, 0.05, d), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
		Massless = true, CastShadow = false, Anchored = false }, nil)
	disc.CFrame = hrp.CFrame * CFrame.new(0, -footY(ch), 0)
	local w = new("Weld", { Part0 = hrp, Part1 = disc, C0 = CFrame.new(0, -footY(ch), 0) }, disc)
	local sg = new("SurfaceGui", { Name = "Aura", Face = Enum.NormalId.Top, LightInfluence = 0, AlwaysOnTop = false,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40 }, disc)
	local glow = new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = PF.GLOW, ImageColor3 = PF.GREEN, ImageTransparency = 0.45,
		Size = UDim2.fromScale(1, 1) }, sg)
	-- 细圆环
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.82, 0.82) }, sg)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local rs = new("UIStroke", { Color = PF.GREEN, Thickness = 3, Transparency = 0.35 }, ring)
	-- 6 片三叶草绕圈（容器整体旋转）
	local spin = new("Frame", { Name = "Spin", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1) }, sg)
	for i = 1, 6 do
		local a = (i - 1) / 6 * math.pi * 2
		new("ImageLabel", { Name = "Leaf" .. i, BackgroundTransparency = 1, Image = PF.CLOVER_TEX, ImageTransparency = 0.15,
			AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.41 * math.cos(a), 0.5 + 0.41 * math.sin(a)),
			Size = UDim2.fromScale(0.15, 0.15), Rotation = math.deg(a) + 90 }, spin)
	end
	-- 往上飘的小三叶草（稀疏，从圆盘面上冒出）
	local pe = new("ParticleEmitter", {
		Texture = PF.CLOVER_TEX, Rate = 3, Lifetime = NumberRange.new(1.4, 2.0), Speed = NumberRange.new(1.2, 2),
		SpreadAngle = V2(12, 12), Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Top, LightEmission = 0.25, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.4), NumberSequenceKeypoint.new(1, 0.25) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Drag = 0.5,
	}, disc)
	disc.Parent = ch
	local h = { part = disc, glow = glow, ringStroke = rs, spin = spin, emitter = pe, weld = w, t0 = os.clock() }
	function h:destroy() disc:Destroy() end
	PF.auraAt(h, 0)
	return h
end

function PF.auraAt(h, t)
	if not h or not h.part.Parent then return end
	h.spin.Rotation = (t * 25) % 360
	local b = 0.5 + 0.5 * math.sin(t * 2.2)
	h.glow.ImageTransparency = 0.5 + 0.15 * b
	h.ringStroke.Transparency = 0.3 + 0.2 * b
end

function PF.burst(ch)
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local feet = hrp.Position - V(0, footY(ch) - 0.1, 0)
	FX.ring(CFrame.new(feet), 1, PF.RADIUS + 1.6, PF.GREEN, 0.55, { width = 0.18, t0 = 0.3, grow = 0.3 })
	FX.flash(hrp.Position, PF.GREEN, 12, 1.2, 0.4)
	local a = Instance.new("Attachment")
	a.Parent = workspace.Terrain
	a.WorldPosition = hrp.Position
	local pe = new("ParticleEmitter", {
		Texture = PF.CLOVER_TEX, Rate = 0, Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(6, 10), SpreadAngle = V2(180, 180),
		Acceleration = V(0, -6, 0), Drag = 2, LightEmission = 0.3, LightInfluence = 0, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	}, a)
	pe:Emit(14)
	game:GetService("Debris"):AddItem(a, 1.6)
	Sound.play("unlock")
end

---------------------------------------------------------------- 屏幕边计时图标
-- 增益栏：竖排容器，每帧贴在 counter 下方 8 px
function PF.buffBar(screenGui, counter)
	local bar = screenGui:FindFirstChild("BuffBar")
	if bar then return bar end
	bar = new("Frame", { Name = "BuffBar", BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 400), ZIndex = 5 }, screenGui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	local function place()
		if not counter or not counter.Parent then return end
		local p = counter.AbsolutePosition
		local csg = counter:FindFirstAncestorOfClass("ScreenGui")
		if csg and not csg.IgnoreGuiInset and screenGui.IgnoreGuiInset then p += GuiService:GetGuiInset() end
		if csg and csg.IgnoreGuiInset and not screenGui.IgnoreGuiInset then p -= GuiService:GetGuiInset() end
		bar.Position = UDim2.fromOffset(p.X, p.Y + counter.AbsoluteSize.Y + 8)
	end
	place()
	if counter then
		counter:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		counter:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	end
	return bar
end

local DOTS = 24
function PF.slot(buffs, opts)
	opts = opts or {}
	local f = new("Frame", { Name = "Buff_LuckPotion", BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 96), LayoutOrder = opts.order or 1 }, buffs)
	local tile = new("Frame", { Name = "Tile", BackgroundColor3 = R.PANEL, BackgroundTransparency = 0.05, AnchorPoint = V2(0.5, 0),
		Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(64, 64) }, f)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, tile)
	new("UIStroke", { Color = R.OUT, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
	local icon = R.icon(tile, "potion")
	icon.AnchorPoint, icon.Position, icon.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.66, 0.66)
	local dots = {}
	for i = 1, DOTS do
		local a = (i - 1) / DOTS * math.pi * 2 - math.pi / 2
		local d = new("Frame", { Name = "Dot" .. i, BackgroundColor3 = PF.GREEN, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + 0.56 * math.cos(a), 0.5 + 0.56 * math.sin(a)), Size = UDim2.fromOffset(5, 5), ZIndex = tile.ZIndex + 2 }, tile)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
		dots[i] = d
	end
	local lbl = new("TextLabel", { Name = "Time", Text = "×1.5 5:00", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(96, 26), TextScaled = true }, f)
	R.text(lbl, nil, R.GREEN, 2.5)
	local sc = new("UIScale", {}, f)
	return { frame = f, tile = tile, icon = icon, dots = dots, label = lbl, scale = sc, total = opts.total or PF.TOTAL, mult = opts.mult or "×1.5" }
end

function PF.slotAt(s, remaining)
	if remaining <= 0 then
		local u = math.clamp(-remaining / 0.4, 0, 1)
		s.scale.Scale = 1 - 0.6 * u
		s.icon.ImageTransparency = u
		s.tile.BackgroundTransparency = 0.05 + 0.95 * u
		s.label.TextTransparency = u
		s.label.RStroke.Transparency = u
		for _, d in ipairs(s.dots) do d.BackgroundTransparency = 1 end
		return u >= 1
	end
	local frac = math.clamp(remaining / s.total, 0, 1)
	local lit = math.ceil(frac * DOTS)
	for i, d in ipairs(s.dots) do
		d.BackgroundColor3 = i <= lit and PF.GREEN or hex("2A3060")
		d.BackgroundTransparency = 0
	end
	local secs = math.ceil(remaining)
	s.label.Text = ("%s %d:%02d"):format(s.mult, secs // 60, secs % 60)
	local blink = remaining <= 10 and (math.floor(remaining * 3) % 2 == 0)
	s.icon.ImageTransparency = blink and 0.55 or 0
	s.label.TextColor3 = remaining <= 10 and hex("FFB347") or R.GREEN
	s.scale.Scale = 1
	return false
end

return PF
