--[[
	RollReveal · P1 第 13 项 Roll 揭晓（ReplicatedStorage.OrbitShared.RollReveal）
	客户端表现。部件台由 06_home_roll 建（RollArea/PartPad_1–4 + RollButton），状态切换用 OrbitShared.PartPad。
	12-05 随机滚动（用户需求，总控批准；方案 docs/M2_Roll揭晓_随机滚动方案.md）：去掉飞向部件台的能量光球；
	  0–0.15    绿色按钮按下回弹 + 绿色冲击环
	  0.15      所有要揭晓的台（前排 + 已升起的后排）同时进入「开箱中」：青色扫描环 + 星火，台上出现全息部件形状开始轮换
	  0.15–1.2  轮换越来越慢（间隔 0.05 → 0.25 s），形状在 4 部位 × 5 档之间随机换，最后 3 拍只换本部位、最后一拍就是结果；
	            全息 = Neon 半透明（ForceField 背后的半透明物体不渲染），前半段青色、后半段跟当前形状的稀有度色，自转越转越慢
	  1.2 起    按稀有度从低到高逐台落定（同档按排、再按列）：基础 / 高级间隔 0.06 s，精英以上 0.2 s；
	            史诗停前多转 EPIC_PAUSE 0.3 s（形状变紫、环灯紫闪），传说多转 LEGEND_PAUSE 0.45 s（史诗 / 传说形状慢闪 + 彩虹全息 + 轻震）
	            落定 = 全息收回、真部件在同一位置 / 朝向 / 缩放接上（自转角度归零、角速度接 SpinFX）并鼓一下，价格卡弹出，按稀有度爆点；
	            基础 / 高级只有小闪光 + 冲击环（不升光柱），精英以上照旧光柱
	  settleAt  最后一台落定 + 0.3 s：部件和价格卡都出来了，逻辑在这里开放购买；duration 是光柱淡完
	  全息形状库 RR.warm()：20 个形状只建一次、所有 Roll 复用（不在台上时 Parent = nil），每台同时只显示一个；同一个形状实例同一时刻只在一座台上，落定要的形状被别的台占着就再建一份（之后也复用）
	  opts.lite（邻居简化版）：不转全息，0.5 s 起直接按顺序弹出
	  F4（12-01）：史诗 = 紫色光柱（高 64、宽 1.45 倍）+ 沿柱盘旋上升的紫色火花 + 紫色大爆闪 / 双冲击环，停留 0.8 s；
	            传说 = 揭晓前 0.45 s 蓄力（星火变彩虹、环灯彩虹快闪、台子轻震），然后彩虹光柱（高 84、宽 1.7 倍，色带往上流动）
	            + 彩虹火花上升 + 上方落下彩虹火花雨 + 四色冲击环 + 台子重震后衰减，停留 1.3 s；两档都留下 PartPad 的常驻标记光柱。
	            「传说部件出现！」提示由逻辑会话弹（WorkshopView）。
	RR.prepare(area, results, opts) → show（show.settleAt / show.duration）；results[slot] = 档位（前排）或 w.offers 的按排列表（后排一起转）；opts.seed 固定随机；
	  show:runTo(t) 触发 t 之前的事件并摆好 t 时刻（编辑模式可逐帧检查）。
	RR.play(area, results, opts)：跑完整段，返回 show。results = { nose = tier, tank = tier, engine = tier, fins = tier }。
	RR.buy(pad, target, opts)：买下——悬浮部件缩成稀有度色光球（拖尾 + 星火），弧线飞进 target（玩家 HumanoidRootPart，
	  会跟着移动），落到身上爆一下；台子转「已售出」。
	opts.homeColor：燃料舱色带。
B 阶段（12-11，星球套装 / 闪光；逻辑方案 logic_sets_B_plan 第 4 节）：
  opts.partShiny[slot][k] = 0 | 1 | 2：部件本身的闪光。落定时 B.applyShiny 到台上的 Display；闪光 = 金色爆点，超级闪光 = 彩虹爆点 + 全屏闪
  opts.extras[slot][k] = { set, grade, shiny }：这座台额外掉的套装件。部件落定后 RR.SKIN_DELAY（0.15 s，12-11 制作人定）弹出：
    先调 opts.onExtra(pad, slot, k, extra)（逻辑在这里把套装件摆上台：PartPad.setState 的 st.skin；做好之前用 _TempSkinOffer），
    台上找得到 SkinDisplay 模型就从小鼓到 1；爆点按品级（≤ 5 = 品级色小爆点，≥ 6 = RR.gradeFX[grade]），超级闪光再来一次全屏闪；
    settleAt 顺延到最后一件套装件弹出 + 0.3 s
  k = results[slot] 列表的下标（第 1 排 = 1）。两张表都可以不传，老调用照常
  RR.gradeFX[6](pad, o)：神话红金爆裂 + 红金流动光柱（o.at = 爆点，o.base = 光柱底，缺省取台面；o.lite = 只爆不升光柱）。7 / 8 预留，调用前先判断在不在
  RR.superShinyFX(opts)：全屏彩虹闪 +「SUPER SHINY!」+ 音效 superShiny（客户端；opts.parent 缺省 LocalPlayer.PlayerGui，拿不到就不做）。一次 Roll 最多一次，邻居（lite）不做
  RR.shinyFX(mid, base, level)：闪光金色 / 超级闪光彩虹爆点
  RR.SKIN_AT：套装件在台上的位置（台的本地坐标，台的 −Z 朝玩家）。摆位 A / C 待制作人选（验收台 _SkinPadReview），先按 C
12-13 一台一件（套装方案 5.1 第 9 条，制作人定）：RR.ONE_PER_PAD = true，逻辑看到它就把套装台按
  results[slot][k] = 光柱档位（套装品级，6 封顶 5）+ partSet[slot][k] = "mars"（闪光在 partShiny）传进来；
  旧传法 extras[slot][k] = { set, grade, shiny, replace = true } 也认。品级用 logic.Economy.SETS[set].grade。
  套装台和部件台一起转、按同一节奏落定（SKIN_DELAY 0.15 s、SKIN_AT 偏位作废），落定时不建部件模型：台转 idle → onExtra 摆套装件
  （SkinDisplay 鼓一下，逻辑的临时告示牌 _TempSkinOffer 跟价格卡一样弹出）→ 档位爆点 + 品级爆点 + 闪光。
  神话（品级 6，RR.gradeFX[6]）不走彩虹光柱，换成红金爆裂 + 红金光柱。settleAt 只看落定节奏（逻辑 Workshop.revealSettle 同一算法）。
  opts.noMythicBeam（12-14 5.2 第 2 条，HarborView 低画质时传）：神话只爆点、不升红金光柱。
  opts.neighbour（邻居看到的揭晓，HarborView 同时传 lite）：不全屏闪、不震屏（揭晓音效本来就在 WorkshopView）；
  台上光柱、闪光爆点、套装件照常。两个开关等制作人定，先按美术推荐打开：
    RR.NEIGHBOUR_MYTHIC_PILLAR：邻居也看到神话红金光柱；RR.NEIGHBOUR_SHINY_TAG：邻居出超级闪光时台上方弹「SUPER SHINY!」小气泡（RR.shinyTag）
12-14 揭晓特效分级（D1_星球套装方案 5.2 第 3 条，RR.TIERED = true；关掉回到上面的老表现）：
  RR.fxLevel(p)：0 = 基础–史诗原版（不放特效，只一圈落地光）/ 1 = 闪光（金色小爆点）/ 2 = 传说（矮金光柱 36 + 中爆点）/
    3 = 神话（gradeFX 红金光柱 + 中爆点）/ 4 = 超级闪光（彩虹爆点 + 全屏闪，只给自己）。同一台只放最强一层，闪光材质照加。
  只有这次 Roll 里最强的那台升光柱（S.pillarPad），其余只爆点；光柱透明 ≥ 0.6、发光减半、不加点光源；爆点粒子减半、2 s 内收完。
  史诗蓄力（换档、停在史诗）去掉：RR.EPIC_PAUSE = 0（逻辑 Workshop.revealSettle 的史诗 +0.3 要同步改成 0）；传说蓄力保留。
  落定后的常驻标记交给 PartPad（P.TIERED：不再挂精英以上的常驻光柱，传说以上 / 闪光只留台面一圈细光环 MarkRing）。
  套装件（一台一件）按同一张表：火星精英套装件不放品级特效，套装标识见 5.2 第 4 条（版式 U-G5，待确认）。
]]

local B = require(script.Parent.BuildLib)
local PP = require(script.Parent.PartPad)
local FX = require(script.Parent.ShowFX)
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local V = Vector3.new
local NSK = NumberSequenceKeypoint.new
local RR = {}

RR.PILLAR_H = { 12, 24, 48, 64, 84 }
RR.PILLAR_W = { 1, 1, 1.25, 1.45, 1.7 }
RR.COLORS = { B.hex("DDE5F2"), B.hex("3EA0FF"), B.hex("FFC53D"), B.hex("B46BFF"), B.hex("FFB347") } -- 光柱 / 爆闪：基础偏白，比台上的银灰更亮
RR.HOLD = { 0.5, 0.5, 0.5, 0.8, 1.3 } -- 光柱全亮停留（秒）：传说停得最久
RR.LEGEND_PAUSE = 0.45 -- 传说落定前多转（蓄力）：史诗 / 传说两个形状慢闪 + 彩虹全息 + 环灯彩虹快闪 + 轻震
RR.EPIC_PAUSE = 0 -- 12-14 5.2 第 3 条：史诗蓄力去掉（原 0.3：形状变紫、环灯紫色快闪）；逻辑 revealSettle 同步改 0
RR.TIERED = true -- 12-14 5.2 第 3 条：揭晓特效分级（见文件头）
RR.BUY_IDLE = true -- 12-14 5.2 第 1 条：RR.buy 买下后台子回 idle（不显示 SOLD）
RR.TIER_PILLAR_H = 36 -- 分级后传说的矮金光柱高度
RR.ONE_PER_PAD = true -- 12-13 制作人定：一台一件，套装件顶替部件、和部件同时落定、在台中央。逻辑看到这一行才按 replace 传套装台
RR.NEIGHBOUR_MYTHIC_PILLAR = true -- 邻居也看到神话红金光柱（待制作人定，美术推荐开）
RR.NEIGHBOUR_SHINY_TAG = true -- 邻居出超级闪光：台上方弹「SUPER SHINY!」小气泡，不给全屏闪（待制作人定，美术推荐开）
RR.GRADE_COLORS = { [6] = { B.hex("FF4D6A"), B.hex("FFC53D") } } -- 神话：红 + 金（UIStyle R.TIER[6] 同色）
local GOLD = B.hex("FFD84A")
local CYAN = B.C.cyan
local GREEN = B.hex("3BD85C")
local T_START, T_FIRST = 0.15, 1.2 -- 全息开始轮换 / 第一台落定
local T_MID = (T_START + T_FIRST) / 2 -- 之前全息统一青色，之后跟当前形状的稀有度色
local T_FIRST_LITE = 0.5 -- 邻居简化版：不转全息，直接按顺序弹出
local DT0, DT1 = 0.05, 0.25 -- 轮换间隔：开始 / 第一台落定时（越转越慢）
local GAP, GAP_LOW = 0.2, 0.06 -- 落定间隔：精英以上 / 基础、高级
local SETTLE = 0.3 -- 最后一台落定后多久算「都出来了」（settleAt，逻辑开放购买）
local HOLO_T = 0.55 -- 全息形状基础透明度（Neon）
local RISE, FADE = 0.3, 1.2
if RR.TIERED then FADE = 0.8 RR.HOLD = { 0.5, 0.5, 0.5, 0.5, 0.6 } end -- 分级后：光柱 0.3 + 0.6 + 0.8 = 1.7 s 收完
-- 12-14 分级：这台该放哪一层（同一台只放最强的）
function RR.fxLevel(p)
	local sh = math.max(tonumber(p.shiny) or 0, (type(p.extra) == "table" and tonumber(p.extra.shiny)) or 0)
	local grade = (type(p.extra) == "table" and tonumber(p.extra.grade)) or 0
	if sh >= 2 then return 4 end
	if grade >= 7 then return 4 end
	if p.mythic or grade == 6 then return 3 end
	if p.tier >= 5 then return 2 end
	if sh == 1 then return 1 end
	return 0
end
local CSK = ColorSequenceKeypoint.new

-- 彩虹色带（光柱沿长度方向），offset 0–1 让色相流动
local HUES = { "FF4D6D", "FF9A2E", "FFE14D", "4DE07A", "3EC5FF", "6B7BFF", "C46BFF" }
local function rainbow(offset)
	local kp = {}
	for i = 0, 6 do
		local u = (i / 6 + (offset or 0)) % 1
		local h = u * 7
		local a, b = math.floor(h) % 7, (math.floor(h) + 1) % 7
		local c = B.hex(HUES[a + 1]):Lerp(B.hex(HUES[b + 1]), h - math.floor(h))
		table.insert(kp, CSK(i / 6, c))
	end
	return ColorSequence.new(kp)
end
RR.rainbow = rainbow
local function holdOf(p) return RR.HOLD[p.tier] or 0.5 end

local function clamp01(x) return math.clamp(x, 0, 1) end
local function smooth(x)
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end
local function seg(t, t0, t1) return clamp01((t - t0) / (t1 - t0)) end
local function bezier(a, b, c, u) return a:Lerp(b, u):Lerp(b:Lerp(c, u), u) end

local function folder()
	local f = workspace:FindFirstChild("_ShowFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_ShowFX"
		f.Archivable = false
		f.Parent = workspace
	end
	return f
end

local function anchorPart(name, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = V(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = folder()
	return p
end

-- 发光小球（光球 / 买下的部件）：Neon 球 + 点光源 + 拖尾 + 星火
local function orb(pos, color, size, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name = "Orb"
	p.Shape = Enum.PartType.Ball
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = V(size, size, size)
	p.CastShadow = false
	p.CFrame = CFrame.new(pos)
	p.Parent = folder()
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, opts.range or 8, opts.bright or 1.5
	l.Parent = p
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(0, size * 0.35, 0), V(0, -size * 0.35, 0)
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	tr.LightEmission, tr.LightInfluence = 1, 0
	tr.Lifetime = opts.trail or 0.3
	tr.WidthScale = NumberSequence.new({ NSK(0, 1), NSK(1, 0) })
	tr.Transparency = NumberSequence.new({ NSK(0, 0.1), NSK(1, 1) })
	tr.FaceCamera = true
	tr.Parent = p
	if opts.sparkles then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(color)
		pe.LightEmission, pe.LightInfluence = 1, 0
		pe.Rate = opts.sparkles
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Speed = NumberRange.new(0.5, 2)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NSK(0, size * 0.35), NSK(1, 0) })
		pe.Parent = p
	end
	return p
end

------------------------------------------------------------------ 全息形状库（12-05 随机滚动）
-- 4 部位 × 5 档 = 20 个全息形状，用 PartPad.display 在原点建一次（和台上的真部件同一个建法，所以落定时位置 / 朝向 / 缩放完全一致），
-- 之后所有 Roll 复用；不在台上时 Parent = nil。每个形状实例同一时刻只给一座台用（busy = 占用它的台），
-- 几座台要同一个形状时（比如两座油箱台都出基础）按需再建一份，放进同一格。
local CS = game:GetService("CollectionService")
local DROP = { "Decal", "Texture", "SurfaceGui", "BillboardGui", "ParticleEmitter", "Beam", "Trail", "Light", "Fire", "Smoke", "Sparkles" }
local lib -- { [slot] = { [tier] = { { model, pivot0, parts = { {part, t0} }, busy }, ... } } }
local function holoize(m)
	local parts = {}
	for _, x in ipairs(m:GetDescendants()) do
		local drop = false
		for _, c in ipairs(DROP) do
			if x:IsA(c) then drop = true break end
		end
		if drop then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Material = Enum.Material.Neon -- ForceField / Glass 背后的半透明物体不渲染（HANDOFF 第 7 节），全息用 Neon 半透明
			x.CastShadow, x.CanCollide, x.CanQuery, x.CanTouch = false, false, false, false
			x.Anchored = true
			if x:IsA("MeshPart") then x.TextureID = "" end
			if x:IsA("UnionOperation") then x.UsePartColor = true end
			table.insert(parts, { x, x.Transparency })
		elseif x:IsA("SpecialMesh") then
			x.TextureId = "" -- 贴图会盖掉颜色
			x.VertexColor = V(1, 1, 1)
		elseif x:IsA("Model") then
			CS:RemoveTag(x, "SpinFX")
		end
	end
	return parts
end
local function entry(slot, tier)
	local m = PP.display(slot, tier, CFrame.new(), nil, folder(), 0)
	CS:RemoveTag(m, "SpinFX")
	m.Name = "RollHolo"
	local e = { model = m, pivot0 = m:GetPivot(), parts = holoize(m), slot = slot, tier = tier }
	m.Parent = nil
	return e
end
function RR.warm()
	if lib then return lib end
	lib = {}
	for _, slot in ipairs(PP.SLOTS) do
		lib[slot] = {}
		for tier = 1, 5 do
			lib[slot][tier] = { entry(slot, tier) }
		end
	end
	return lib
end
local function free(slot, tier, p)
	for _, e in ipairs(lib[slot][tier]) do
		if not e.busy or e.busy == p then return e end
	end
end

local SPIN_END = 0.9 -- 落定时的自转角速度 = 真部件 SpinFX 的 SpinSpeed，接得上
local SPIN_K = 4.5 -- 越早转得越快：角速度 = SPIN_END + SPIN_K × 剩余秒数
local function holoColor(e, t, p)
	if p.chargeAt and t >= p.chargeAt then
		if p.tier >= 5 then return Color3.fromHSV((t * 1.6) % 1, 0.6, 1) end
		return B.TIER_COLOR[4]
	end
	if t < T_MID then return CYAN end
	return B.TIER_COLOR[e.tier]
end

local Econ -- 套装品级：logic.Economy.SETS[set].grade（第一次用到再 require）
local function gradeOf(set)
	if Econ == nil then
		local ok, m = pcall(require, script.Parent.logic.Economy)
		Econ = ok and m or false
	end
	local def = Econ and Econ.SETS and Econ.SETS[set]
	return def and tonumber(def.grade) or 3
end

function RR.prepare(area, results, opts)
	opts = opts or {}
	local lite = opts.lite
	local function shake(...) -- 邻居看到的揭晓不震屏
		if not opts.neighbour then FX.shake(...) end
	end
	local rng = Random.new(opts.seed or math.floor(os.clock() * 1000) % 100000)
	local S = { area = area, results = results, opts = opts, pads = {}, events = {}, ei = 1, t = -1 }
	-- 按钮
	-- 开了 StreamingEnabled：客户端刚进来时零件可能还没流到，最多等 5 s，等不到的台子跳过
	local rb = area:WaitForChild("RollButton", 5)
	local btn = rb and rb:WaitForChild("Button", 5)
	if btn then
		S.button = { part = btn, cf = btn.CFrame }
		S.buttonTop = btn.Position + V(0, btn.Size.Y / 2, 0)
	else
		S.buttonTop = area:GetPivot().Position + V(0, 3, 0)
	end
	local function pick(t, slot, k) return type(t) == "table" and type(t[slot]) == "table" and t[slot][k] or nil end
	-- 部件台：results[slot] = 档位（只有前排）或 { 第 1 排档位, 第 2 排, ... }（w.offers，后排一起转）；没升起的排（Shown = false）跳过
	for i, slot in ipairs(PP.SLOTS) do
		local r = results[slot]
		local list = type(r) == "table" and r or { r }
		for row, tier in pairs(list) do
			if type(tier) == "number" then
				local name = row == 1 and ("PartPad_" .. i) or ("PartPad_" .. i .. "_" .. row)
				local pad = area:FindFirstChild(name) or (row == 1 and area:WaitForChild(name, 5)) or nil
				local ready = pad ~= nil and pad:GetAttribute("Shown") ~= false
				for _, n in ipairs({ "RingLight", "Cap", "HoloDisc" }) do
					ready = ready and pad:WaitForChild(n, 5) ~= nil
				end
				if ready then
					-- 套装台两种传法都认：新 opts.partSet[slot][k] = "mars"（逻辑 Workshop.revealData，闪光在 partShiny 里）；旧 extras[slot][k]
					local shiny = tonumber(pick(opts.partShiny, slot, row)) or 0
					local extra = pick(opts.extras, slot, row)
					local set = pick(opts.partSet, slot, row)
					if type(set) == "string" and type(extra) ~= "table" then
						extra = { set = set, grade = gradeOf(set), shiny = shiny, replace = true }
						shiny = 0 -- 这台的闪光属于套装件（S:_extra 里放），部件那份不放
					end
					local PC = pad:GetPivot()
					local top = pad:GetAttribute("Top") or 2.15
					table.insert(S.pads, {
						pad = pad, i = i, row = row, slot = pad:GetAttribute("Slot") or slot, tier = math.clamp(tier, 1, 5),
						PC = PC, topY = top, top = (PC * CFrame.new(0, top, 0)).Position, floatY = top + 0.45,
						slotKey = slot, shiny = shiny, extra = extra,
					})
				end
			end
		end
	end
	-- 落定顺序：稀有度从低到高，同档按排、再按列；史诗 / 传说停前多转（蓄力）
	local order = table.clone(S.pads)
	table.sort(order, function(a, b)
		if a.tier ~= b.tier then return a.tier < b.tier end
		if a.row ~= b.row then return a.row < b.row end
		return a.i < b.i
	end)
	local tNext = lite and T_FIRST_LITE or T_FIRST
	S.settleAt, S.duration = tNext, tNext
	for _, p in ipairs(order) do
		if p.tier >= 5 then
			p.chargeAt = tNext
			tNext += RR.LEGEND_PAUSE
		elseif p.tier == 4 and RR.EPIC_PAUSE > 0 then
			p.chargeAt = tNext
			tNext += RR.EPIC_PAUSE
		end
		p.revealAt = tNext
		tNext += (p.tier <= 2) and GAP_LOW or GAP
		S.settleAt = math.max(S.settleAt, p.revealAt + SETTLE)
		local tail = (p.tier >= (RR.TIERED and 5 or 3)) and (RISE + holdOf(p) + FADE) or 0.6
		S.duration = math.max(S.duration, p.revealAt + tail)
		if type(p.extra) == "table" then -- 12-13 一台一件：套装件和部件同时落定（不再晚 0.15 s），settleAt 不顺延
			local grade = tonumber(p.extra.grade) or 0
			p.extraAt = p.revealAt
			p.replace = p.extra.replace == true
			p.mythic = p.replace and RR.gradeFX[grade] ~= nil -- 神话套装台：不升彩虹光柱，爆点和光柱交给 gradeFX
			S.duration = math.max(S.duration, p.extraAt + ((grade >= 6) and 2.6 or 0.9))
		else
			p.extra = nil
		end
	end
	S.duration = math.max(S.duration, S.settleAt)

	-- 每台的全息轮换节拍：越转越慢；最后 3 拍只在本部位里换；蓄力段史诗 / 传说两形状慢闪
	if not lite then
		RR.warm()
		for _, p in ipairs(S.pads) do
			local ticks = {}
			local stop = p.chargeAt or p.revealAt
			local t = T_START
			while true do
				local u = smooth(seg(t, T_START, T_FIRST))
				local dt = DT0 + (DT1 - DT0) * u
				if t + 0.12 > stop then break end -- 最后一拍离落定至少 0.12 s，让结果形状先「停稳」
				table.insert(ticks, { t = t })
				t += dt
			end
			for k, tk in ipairs(ticks) do
				if k == #ticks and not p.chargeAt then -- 最后一拍 = 结果（落定时全息和真部件对得上）
					tk.slot, tk.tier, tk.exact = p.slot, p.tier, true
				elseif k > #ticks - 3 then
					tk.slot = p.slot
					local tr = rng:NextInteger(1, 5)
					if tr == p.tier then tr = (tr % 5) + 1 end -- 最后一拍之前不提前露出结果
					tk.tier = tr
				else
					tk.slot = PP.SLOTS[rng:NextInteger(1, 4)]
					tk.tier = rng:NextInteger(1, 5)
				end
			end
			if p.tier >= 5 then -- 传说：史诗 / 传说慢闪，停在传说（离落定 0.12 s）
				for j, tr in ipairs({ 4, 5, 4, 5 }) do
					table.insert(ticks, { t = p.chargeAt + (j - 1) * 0.11, slot = p.slot, tier = tr, exact = true })
				end
			elseif p.tier == 4 and p.chargeAt then -- 史诗：精英 → 停在史诗（离落定 0.15 s）。12-14 修：EPIC_PAUSE = 0 时没有 chargeAt，跳过慢闪（上面最后一拍已停在史诗），原来 nil + 数字让整次揭晓报错
				for j, tr in ipairs({ 3, 4 }) do
					table.insert(ticks, { t = p.chargeAt + (j - 1) * 0.15, slot = p.slot, tier = tr, exact = true })
				end
			end
			p.ticks = ticks
		end
	end

	-- 12-14 分级：这次 Roll 只有最强的一台升光柱（同级取档位高的、再取后落定的）
	if RR.TIERED then
		local best, bestLv = nil, 0
		for _, p in ipairs(order) do
			local lv = RR.fxLevel(p)
			if lv >= 2 and lv >= bestLv then best, bestLv = p, lv end
		end
		S.pillarPad = best
	end
	-- 光柱（精英及以上；分级后只有 S.pillarPad 且传说）：两条 Beam（外层柔光 + 内层亮芯），顶端附件随时间升高；基础 / 高级不升光柱
	for _, p in ipairs(S.pads) do
		local col = RR.COLORS[p.tier]
		local wantPillar = if RR.TIERED then (S.pillarPad == p and p.tier >= 5) else (p.tier >= 3)
		if wantPillar and not p.mythic then
			local an = anchorPart("RevealPillar", CFrame.new(p.top))
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Parent, a1.Parent = an, an
			local function beam(w0, w1, tr0, emission)
				local bm = Instance.new("Beam")
				bm.Attachment0, bm.Attachment1 = a0, a1
				bm.FaceCamera = true
				bm.Width0, bm.Width1 = w0, w1
				bm.Color = (p.tier >= 5 and not RR.TIERED) and rainbow(0) or ColorSequence.new(col)
				bm.LightEmission, bm.LightInfluence = emission, 0
				bm.Segments = (p.tier >= 5 and not RR.TIERED) and 12 or 1 -- 彩虹色带要分段才渐变得开
				bm.Enabled = false
				bm:SetAttribute("T0", tr0)
				bm.Parent = an
				return bm
			end
			local wide = RR.PILLAR_W[p.tier] or 1
			p.pillar = {
				anchor = an, top = a1,
				outer = beam(5.2 * wide, 3.6 * wide, RR.TIERED and 0.75 or 0.45, RR.TIERED and 0.3 or 0.6),
				core = beam(1.6 * wide, 1.0 * wide, RR.TIERED and 0.6 or 0.15, RR.TIERED and 0.5 or 1),
			}
			if p.tier >= 4 and not RR.TIERED then
				-- 史诗 / 传说：沿光柱盘旋上升的同色火花（传说是彩虹）
				local pe = Instance.new("ParticleEmitter")
				pe.Name = "PillarSparks"
				pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				pe.Color = (p.tier >= 5) and rainbow(0) or ColorSequence.new(Color3.new(1, 1, 1), col)
				pe.LightEmission, pe.LightInfluence = 1, 0
				pe.Rate = 0
				pe.Lifetime = NumberRange.new(1.0, 1.6)
				pe.Speed = NumberRange.new(14, 24)
				pe.SpreadAngle = Vector2.new(6, 6)
				pe.EmissionDirection = Enum.NormalId.Top
				pe.RotSpeed = NumberRange.new(-260, 260)
				pe.Size = NumberSequence.new({ NSK(0, 0.55), NSK(1, 0) })
				pe.Shape = Enum.ParticleEmitterShape.Disc
				pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
				pe.Parent = an
				an.Size = V(2.2 * wide, 0.2, 2.2 * wide)
				p.pillar.sparks = pe
			end
		end
		if p.tier >= 5 and not p.mythic and not RR.TIERED then
			-- 传说：光柱上方往下落的彩虹火花雨
			local rain = anchorPart("LegendRain", CFrame.new(p.top + V(0, 26, 0)))
			rain.Size = V(14, 0.2, 14)
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = rainbow(0.3)
			pe.LightEmission, pe.LightInfluence = 1, 0
			pe.Rate = 0
			pe.Lifetime = NumberRange.new(1.4, 2.0)
			pe.Speed = NumberRange.new(2, 6)
			pe.Acceleration = V(0, -14, 0)
			pe.EmissionDirection = Enum.NormalId.Bottom
			pe.SpreadAngle = Vector2.new(20, 20)
			pe.RotSpeed = NumberRange.new(-200, 200)
			pe.Size = NumberSequence.new({ NSK(0, 0.5), NSK(0.8, 0.35), NSK(1, 0) })
			pe.Transparency = NumberSequence.new({ NSK(0, 0), NSK(0.8, 0.2), NSK(1, 1) })
			pe.Shape = Enum.ParticleEmitterShape.Disc
			pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			pe.Parent = rain
			p.rain = { part = rain, pe = pe }
		end
		-- 轮换中：台面上青色星火盘旋上升
		local sw = anchorPart("RollSwirl", CFrame.new(p.top + V(0, 0.2, 0)))
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(Color3.new(1, 1, 1), CYAN)
		pe.LightEmission, pe.LightInfluence = 1, 0
		pe.Rate = 0
		pe.Lifetime = NumberRange.new(0.6, 1.0)
		pe.Speed = NumberRange.new(2, 4)
		pe.SpreadAngle = Vector2.new(25, 25)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.RotSpeed = NumberRange.new(-200, 200)
		pe.Size = NumberSequence.new({ NSK(0, 0.35), NSK(1, 0) })
		pe.Shape = Enum.ParticleEmitterShape.Disc
		pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		pe.Parent = sw
		sw.Size = V(2.6, 0.2, 2.6)
		p.swirl = { part = sw, pe = pe }
	end

	-- 事件
	local function ev(t, fn) table.insert(S.events, { t, fn }) end
	ev(0, function()
		if S.buttonTop then
			FX.ring(CFrame.new(S.buttonTop - V(0, 1.7, 0)), 1.5, 6, GREEN, 0.45, { width = 0.35 })
			FX.flash(S.buttonTop, GREEN, 14, 3, 0.35)
		end
		for _, p in ipairs(S.pads) do PP.setState(p.pad, { mode = "idle" }, { homeColor = opts.homeColor }) end
	end)
	for _, p in ipairs(S.pads) do
		ev(T_START, function() -- 所有台同时亮起：青色扫描环 + 星火，全息开始轮换
			PP.setState(p.pad, { mode = "rolling" }, { homeColor = opts.homeColor })
			if not lite then
				FX.ring(CFrame.new(p.top + V(0, 0.05, 0)), 0.8, 3.4, CYAN, 0.3, { width = 0.2 })
				p.swirl.pe.Rate = (p.row == 1) and 26 or 14
			end
		end)
		for k, tk in ipairs(p.ticks or {}) do
			ev(tk.t, function() S:_show(p, tk, k) end)
		end
		if p.chargeAt then
			ev(p.chargeAt, function()
				if p.tier >= 5 then -- 传说蓄力：星火变彩虹、加密，台面闪一下
					p.swirl.pe.Color = rainbow(0)
					p.swirl.pe.Rate = 70
					p.swirl.pe.Speed = NumberRange.new(4, 8)
					FX.flash(p.top + V(0, 1, 0), Color3.new(1, 1, 1), 16, 3, RR.LEGEND_PAUSE)
					shake(p.top, 0.25, RR.LEGEND_PAUSE)
				else -- 史诗蓄力：星火变紫
					p.swirl.pe.Color = ColorSequence.new(Color3.new(1, 1, 1), RR.COLORS[4])
					p.swirl.pe.Rate = 45
					FX.flash(p.top + V(0, 1, 0), RR.COLORS[4], 12, 2.5, RR.EPIC_PAUSE)
				end
			end)
		end
		ev(p.revealAt, function() -- 落定：全息收回，换成真部件 + 价格卡，按稀有度爆点
			S:_release(p)
			p.swirl.pe.Rate = 0
			if p.replace then -- 一台一件：这台只出套装件，不建部件模型（套装件由 onExtra 摆上台，见 S:_extra）
				PP.setState(p.pad, { mode = "idle" }, { homeColor = opts.homeColor })
			else
				PP.setState(p.pad, { mode = "offer", tier = p.tier, shiny = p.shiny }, { homeColor = opts.homeColor }) -- 12-14：带闪光，环灯落定就是闪光色
			end
			local d = (not p.replace) and p.pad:FindFirstChild("Display") or nil
			p.display = d and { model = d, s0 = d:GetScale() } or nil
			local att = p.pad:FindFirstChild("Cap") and p.pad.Cap:FindFirstChild("CardAnchor")
			local card = att and att:FindFirstChildOfClass("BillboardGui")
			p.card = card and { gui = card, size = card.Size } or nil
			local col = RR.COLORS[p.tier]
			local mid = (p.PC * CFrame.new(0, p.floatY + 1.6, 0)).Position
			local W = Color3.new(1, 1, 1)
			if RR.TIERED then
				-- 12-14 分级：同一台只放最强一层；神话的爆点和光柱在 S:_extra 的 gradeFX 里
				local lv = RR.fxLevel(p)
				if p.mythic or lv == 3 then
					-- gradeFX（S:_extra）
				elseif lv == 4 then
					RR.shinyFX(mid, p.top, 2)
					S:_superOf(p, 2)
				elseif lv == 2 then
					FX.sparks(mid, 36, 1.5, { W, col })
					FX.ring(CFrame.new(p.top + V(0, 0.05, 0)), 2.2, 11, col, 0.5, { width = 0.45 })
					FX.flash(mid, col, 22, 3, 0.6)
				elseif lv == 1 then
					RR.shinyFX(mid, p.top, 1)
				else -- 基础–史诗原版：只一圈淡淡的落地光
					FX.ring(CFrame.new(p.top + V(0, 0.05, 0)), 1.4, 4.2, col, 0.35, { width = 0.18 })
				end
			elseif p.mythic then
				-- 神话套装件：爆点和红金光柱都在 S:_extra 的 gradeFX 里
			elseif p.tier >= 5 then
				for i, h in ipairs({ "FF4D6D", "FFE14D", "3EC5FF", "C46BFF" }) do
					FX.sparks(mid, 28, 1.9, { W, B.hex(h) })
					FX.ring(CFrame.new(p.top + V(0, 0.05 * i, 0)), 2.5, 12 + 4 * i, B.hex(h), 0.5 + 0.12 * i, { width = 0.55 })
				end
				FX.chunks(mid, 16, 1.4, col)
				FX.flash(mid, col, 48, 8, 1.0)
				FX.flash(p.top + V(0, 20, 0), W, 40, 4, 0.8)
				FX.puff(mid, 26, col, 11, 1.9, { light = 1, influence = 0, life = 1.1, t0 = 0.3 })
				shake(mid, 1.0, 0.5)
			elseif p.tier == 4 then
				FX.sparks(mid, 90, 1.7, { W, col })
				FX.chunks(mid, 14, 1.3, col)
				FX.flash(mid, col, 40, 7, 0.8)
				FX.ring(CFrame.new(p.top), 2.5, 15, col, 0.65, { width = 0.65 })
				FX.ring(CFrame.new(p.top + V(0, 0.1, 0)), 1.5, 9, W, 0.45, { width = 0.3 })
				FX.puff(mid, 22, col, 10, 1.7, { light = 1, influence = 0, life = 1.0, t0 = 0.3 })
				shake(mid, 0.75, 0.35)
			elseif p.tier == 3 then
				FX.sparks(mid, 70, 1.6, { W, col })
				FX.chunks(mid, 12, 1.2, col)
				FX.flash(mid, col, 34, 6, 0.7)
				FX.ring(CFrame.new(p.top), 2.5, 13, col, 0.6, { width = 0.6 })
				FX.ring(CFrame.new(p.top + V(0, 0.1, 0)), 1.5, 8, W, 0.4, { width = 0.25 })
				FX.puff(mid, 20, col, 9, 1.6, { light = 1, influence = 0, life = 0.9, t0 = 0.3 })
				shake(mid, 0.6, 0.3)
			elseif p.tier == 2 then
				FX.sparks(mid, 20, 0.9, { W, col })
				FX.flash(mid, col, 14, 3, 0.35)
				FX.ring(CFrame.new(p.top), 1.8, 6, col, 0.35, { width = 0.3 })
			else
				FX.sparks(mid, 10, 0.6, { W, col })
				FX.flash(mid, W, 10, 2, 0.25)
				FX.ring(CFrame.new(p.top), 1.6, 4.5, col, 0.3, { width = 0.25 })
			end
			if p.shiny > 0 then -- 部件闪光：换闪光材质 + 金 / 彩虹爆点，超级闪光全屏闪（分级后爆点在上面那层里放）
				if p.display and B.applyShiny then B.applyShiny(p.display.model, p.shiny) end
				if not RR.TIERED then
					RR.shinyFX(mid, p.top, p.shiny)
					S:_superOf(p, p.shiny)
				end
			end
			if p.extra then S:_extra(p) end -- 套装件和部件同一拍（在台转好状态之后，onExtra 摆的东西不会被冲掉）
		end)
	end
	table.sort(S.events, function(a, b) return a[1] < b[1] end)
	return setmetatable(S, { __index = RR })
end

-- 换一拍：把上一个形状放回库，取想要的形状。随机拍被别的台占着就换本部位别的档（各台尽量不重样）；
-- 结果拍（exact）必须是这个形状，被占着就再建一份放进库
function RR._show(S, p, tk, k)
	local want = free(tk.slot, tk.tier, p)
	if not want and not tk.exact then
		for d = 1, 4 do
			want = free(tk.slot, ((tk.tier - 1 + d) % 5) + 1, p)
			if want then break end
		end
	end
	if not want then
		want = entry(tk.slot, tk.tier)
		table.insert(lib[tk.slot][tk.tier], want)
	end
	if p.holo and p.holo ~= want then
		p.holo.busy = nil
		p.holo.model.Parent = nil
	end
	p.holo, p.tickAt, p.lastTr, p.lastCol = want, tk.t, nil, nil
	want.busy = p
	want.model.Parent = folder()
end

function RR._release(S, p)
	if p.holo then
		p.holo.busy = nil
		p.holo.model.Parent = nil
		p.holo = nil
	end
end

-- 套装件落定（12-13 一台一件：和部件同一拍、在台中央）：逻辑摆上台 → SkinDisplay 从小鼓到 1、临时告示牌弹出 → 品级爆点 → 闪光爆点
function RR._extra(S, p)
	local x = p.extra
	if S.opts.onExtra then
		local ok, err = pcall(S.opts.onExtra, p.pad, p.slotKey, p.row, x)
		if not ok then warn("RollReveal onExtra: " .. tostring(err)) end
	end
	local sd = p.pad:FindFirstChild("SkinDisplay", true)
	if not sd then -- PartPad.SKIN：套装件就是台上的 Display（属性 Skin）
		local d = p.pad:FindFirstChild("Display")
		if d and d:GetAttribute("Skin") then sd = d end
	end
	p.skinShow = (sd and sd:IsA("Model")) and { model = sd, s0 = sd:GetScale() } or nil
	local lv = tonumber(x.shiny) or 0
	if p.skinShow and lv > 0 and B.applyShiny then B.applyShiny(sd, lv) end
	local tmp = p.pad:FindFirstChild("_TempSkinOffer") -- 逻辑的临时告示牌（PartPad st.skin 做好前）：和价格卡一样弹出来
	local sign = tmp and tmp:FindFirstChildWhichIsA("BillboardGui", true)
	if not sign and p.skinShow then -- PartPad.SKIN：PartPad 自己的价格卡
		local att = p.pad:FindFirstChild("Cap") and p.pad.Cap:FindFirstChild("CardAnchor")
		sign = att and att:FindFirstChild("PriceCard")
	end
	p.signShow = sign and { gui = sign, size = sign.Size } or nil
	local grade = tonumber(x.grade) or 3
	local base = (p.PC * CFrame.new(0, p.topY, 0)).Position
	local mid = (p.PC * CFrame.new(0, p.floatY + 1.6, 0)).Position
	local fx = RR.gradeFX[grade]
	if RR.TIERED and p.replace then
		-- 12-14 分级：一台一件的套装件和部件同一张表（落定那拍已按 fxLevel 放过传说 / 超级闪光 / 闪光那层），这里只补神话
		if fx and RR.fxLevel(p) == 3 then -- 神话超级闪光按超级闪光那层（落定那拍已放），不再叠红金
			local nb = S.opts.neighbour
			local lite = (S.opts.lite and not (nb and RR.NEIGHBOUR_MYTHIC_PILLAR)) or S.pillarPad ~= p or S.opts.noMythicBeam == true -- 12-14 5.2 第 2 条低画质兜底
			fx(p.pad, { at = mid, base = base, lite = lite, noShake = nb })
		end
		return
	end
	if fx then
		local nb = S.opts.neighbour
		fx(p.pad, { at = mid, base = base, lite = (S.opts.lite and not (nb and RR.NEIGHBOUR_MYTHIC_PILLAR)) or S.opts.noMythicBeam == true, noShake = nb })
	else
		local col = RR.COLORS[math.clamp(grade, 1, 5)]
		local W = Color3.new(1, 1, 1)
		FX.sparks(mid, 24 + 8 * grade, 0.8 + 0.2 * grade, { W, col })
		FX.flash(mid, col, 14 + 4 * grade, 3, 0.4)
		FX.ring(CFrame.new(base + V(0, 0.05, 0)), 1.2, 3 + grade, col, 0.4, { width = 0.3 })
		if grade >= 5 then FX.ring(CFrame.new(base + V(0, 0.1, 0)), 1.2, 5 + grade, Color3.new(1, 1, 1), 0.5, { width = 0.2 }) end
	end
	if lv > 0 then
		RR.shinyFX(mid, base, lv)
		S:_superOf(p, lv)
	end
end

-- 超级闪光：自己 = 全屏闪（一次 Roll 最多一次）；邻居 = 台上方小气泡（RR.NEIGHBOUR_SHINY_TAG），不全屏
function RR._superOf(S, p, lv)
	if lv < 2 then return end
	if S.opts.neighbour then
		if RR.NEIGHBOUR_SHINY_TAG then RR.shinyTag(p.pad, lv) end
	elseif not S.opts.lite then
		S:_super()
	end
end

function RR._super(S)
	if S.superDone then return end
	S.superDone = true
	RR.superShinyFX(S.opts)
end

function RR.at(S, t)
	-- 按钮按下回弹
	if S.button then
		local dip = smooth(seg(t, 0, 0.1)) * (1 - smooth(seg(t, 0.1, 0.32)))
		S.button.part.CFrame = S.button.cf * CFrame.new(0, -0.3 * dip, 0)
	end
	for _, p in ipairs(S.pads) do
		local r0 = p.revealAt
		-- 传说 / 史诗蓄力：台子轻震 + 环灯快闪（传说彩虹、史诗紫），传说落定瞬间重震一下后衰减
		local shake = CFrame.new()
		if p.chargeAt then
			local amp = 0
			local ring = p.pad:FindFirstChild("RingLight")
			if t >= p.chargeAt and t < r0 then
				if ring then
					ring.Color = (p.tier >= 5) and Color3.fromHSV((t * 2.5) % 1, 0.75, 1) or RR.COLORS[4]:Lerp(Color3.new(1, 1, 1), 0.5 + 0.5 * math.sin(t * 40))
				end
				if p.tier >= 5 then amp = 0.03 + 0.05 * seg(t, p.chargeAt, r0) end
			elseif p.tier >= 5 and t >= r0 and t < r0 + 0.5 then
				amp = 0.16 * (1 - seg(t, r0, r0 + 0.5))
			end
			local k = t * 47
			shake = CFrame.new(math.sin(k) * amp, math.abs(math.sin(k * 1.3)) * amp * 0.5, math.cos(k * 0.9) * amp)
			if p.tier >= 5 then p.pad:PivotTo(p.PC * shake) end
		end
		-- 全息形状：自转（越转越慢，落定时角度归零、角速度 = 真部件自转速度），轻浮，换拍时亮一下
		local e = p.holo
		if e and t < r0 then
			local rem = r0 - t
			local ang = -(SPIN_END * rem + SPIN_K * rem * rem / 2)
			local bob = 0.12 * math.sin(t * 5) * math.min(1, rem / 0.3)
			e.model:PivotTo(p.PC * shake * CFrame.new(0, p.floatY + bob, 0) * e.pivot0 * CFrame.Angles(0, ang, 0))
			local tr = HOLO_T - 0.25 * (1 - smooth(seg(t, p.tickAt, p.tickAt + 0.12)))
			if p.chargeAt and t >= p.chargeAt then tr = HOLO_T - 0.18 - 0.1 * math.sin(t * 30) end
			local col = holoColor(e, t, p)
			if p.lastTr == nil or math.abs(p.lastTr - tr) > 0.01 or p.lastCol ~= col then
				for _, pt in ipairs(e.parts) do
					pt[1].Transparency = math.max(tr, pt[2])
					pt[1].Color = col
				end
				p.lastTr, p.lastCol = tr, col
			end
		end
		-- 光柱：升起 → 停留 → 淡出（精英以上淡到 PartPad 常驻光柱）
		local pl = p.pillar
		if pl then
			local hold = holdOf(p)
			local rise = smooth(seg(t, r0, r0 + RISE))
			local fade = smooth(seg(t, r0 + RISE + hold, r0 + RISE + hold + FADE))
			local on = t >= r0 and fade < 1
			pl.top.Position = V(0, (RR.TIERED and RR.TIER_PILLAR_H or RR.PILLAR_H[p.tier] or 48) * (0.15 + 0.85 * rise), 0)
			if pl.sparks then
				pl.sparks.Rate = (t >= r0 and t < r0 + RISE + hold) and ((p.tier >= 5) and 60 or 40) or 0
			end
			if p.tier >= 5 and not RR.TIERED then -- 彩虹色带往上流动
				local cs = rainbow(-t * 0.6)
				pl.outer.Color, pl.core.Color = cs, cs
			end
			for _, bm in ipairs({ pl.outer, pl.core }) do
				bm.Enabled = on
				local base = bm:GetAttribute("T0")
				local flick = (1 - rise) * 0.2
				local tr = base + (1 - base) * fade + flick
				bm.Transparency = NumberSequence.new({ NSK(0, math.min(1, tr)), NSK(0.7, math.min(1, tr + (1 - tr) * 0.5)), NSK(1, 1) })
			end
		end
		if p.rain then
			p.rain.pe.Rate = (t >= r0 + 0.1 and t < r0 + RISE + holdOf(p) + 0.3) and 90 or 0
		end
		-- 落定：真部件从全息形状的位置接过来，鼓一下（1 → 1.15 → 1，不跳变）；价格卡弹出
		if p.display and p.display.model.Parent then
			local u = seg(t, r0, r0 + 0.28)
			p.display.model:ScaleTo(p.display.s0 * (1 + 0.15 * math.sin(math.pi * u)))
		end
		if p.card and p.card.gui.Parent then
			local u = smooth(seg(t, r0 + 0.05, r0 + 0.25))
			local k = (u < 1) and (0.3 + 0.8 * u - 0.1 * u * u) or 1
			p.card.gui.Size = UDim2.fromScale(p.card.size.X.Scale * k, p.card.size.Y.Scale * k)
		end
		-- 套装件：从 0.2 鼓到 1（中途冲过 1 一点）
		if p.skinShow and p.skinShow.model.Parent then
			local u = seg(t, p.extraAt, p.extraAt + 0.3)
			local k = (u < 1) and (0.2 + 0.8 * smooth(u / 0.6) + 0.15 * math.sin(math.pi * u)) or 1
			p.skinShow.model:ScaleTo(p.skinShow.s0 * k)
		end
		if p.signShow and p.signShow.gui.Parent then -- 临时告示牌：和价格卡一样弹出
			local u = smooth(seg(t, p.extraAt + 0.05, p.extraAt + 0.25))
			local k = (u < 1) and (0.3 + 0.8 * u - 0.1 * u * u) or 1
			local z = p.signShow.size
			p.signShow.gui.Size = UDim2.new(z.X.Scale * k, z.X.Offset * k, z.Y.Scale * k, z.Y.Offset * k)
		end
	end
end

function RR.runTo(S, t)
	while S.events[S.ei] and S.events[S.ei][1] <= t do
		S.events[S.ei][2]()
		S.ei += 1
	end
	S:at(t)
	S.t = t
end

function RR.cleanup(S)
	for _, p in ipairs(S.pads) do
		S:_release(p)
		if p.pillar then p.pillar.anchor:Destroy() end
		p.swirl.part:Destroy()
		if p.rain then p.rain.part:Destroy() end
		if p.chargeAt and p.pad.Parent then p.pad:PivotTo(p.PC) end
		if p.display and p.display.model.Parent then p.display.model:ScaleTo(p.display.s0) end
		if p.card and p.card.gui.Parent then p.card.gui.Size = p.card.size end
		if p.skinShow and p.skinShow.model.Parent then p.skinShow.model:ScaleTo(p.skinShow.s0) end
		if p.signShow and p.signShow.gui.Parent then p.signShow.gui.Size = p.signShow.size end
	end
	if S.button then S.button.part.CFrame = S.button.cf end
end

function RR.play(area, results, opts)
	local S = RR.prepare(area, results, opts)
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		S:runTo(math.min(t, S.duration))
		if t >= S.duration then break end
		task.wait()
	end
	S:cleanup()
	return S
end

------------------------------------------------------------------ 闪光 / 神话 / 超级闪光（B 阶段，F-G2，12-11）
-- 闪光爆点：level 1 = 金色火花 + 金环 + 金光；level 2 = 四色彩虹火花 + 四道彩虹环 + 白光
function RR.shinyFX(mid, base, level)
	local W = Color3.new(1, 1, 1)
	if level >= 2 then
		for i, h in ipairs({ "FF4D6D", "FFE14D", "3EC5FF", "C46BFF" }) do
			FX.sparks(mid, RR.TIERED and 9 or 18, 1.5, { W, B.hex(h) })
			FX.ring(CFrame.new(base + V(0, 0.06 * i, 0)), 1.5, 6 + 2.5 * i, B.hex(h), 0.45 + 0.1 * i, { width = 0.35 })
		end
		FX.flash(mid, W, 30, RR.TIERED and 3 or 6, 0.7)
	else
		FX.sparks(mid, RR.TIERED and 20 or 40, 1.3, { W, GOLD })
		FX.ring(CFrame.new(base + V(0, 0.08, 0)), 1.5, 8, GOLD, 0.5, { width = 0.4 })
		FX.flash(mid, GOLD, 22, RR.TIERED and 2 or 4, 0.5)
	end
end

-- 6 级以上：RR.gradeFX[grade](pad, o)。o.at = 爆点（缺省台面上方 1.6），o.base = 光柱底（缺省台面），o.lite = 只爆、不升光柱，o.noShake = 不震屏（邻居）
RR.gradeFX = {}
local function flowing(c1, c2, offset) -- 两色交替往上流的色带（神话红金）
	local kp = {}
	for i = 0, 6 do
		local u = (i / 6 + offset) % 1
		table.insert(kp, CSK(i / 6, c1:Lerp(c2, 0.5 + 0.5 * math.cos(u * math.pi * 4))))
	end
	return ColorSequence.new(kp)
end
-- 神话（6）：比传说更重的一拍——红金双色火花、红金交替三道冲击环、碎块、红色大闪 + 顶上金闪、红烟、重震；
-- 然后红金流动光柱（高 96、宽约传说 1.3 倍）升起 0.3 s → 停 1.0 s → 淡 1.0 s，柱上红金火花盘旋上升
RR.gradeFX[6] = function(pad, o)
	o = o or {}
	local PC = pad:GetPivot()
	local base = o.base or (PC * CFrame.new(0, pad:GetAttribute("Top") or 2.15, 0)).Position
	local mid = o.at or (base + V(0, 1.6, 0))
	local RED, GLD = RR.GRADE_COLORS[6][1], RR.GRADE_COLORS[6][2]
	local W = Color3.new(1, 1, 1)
	FX.sparks(mid, 60, 2.0, { W, GLD })
	FX.sparks(mid, 50, 1.8, { GLD, RED })
	for i = 1, 3 do
		FX.ring(CFrame.new(base + V(0, 0.05 * i, 0)), 2.2, 10 + 5 * i, (i % 2 == 1) and RED or GLD, 0.5 + 0.15 * i, { width = 0.6 })
	end
	FX.chunks(mid, 18, 1.5, RED)
	FX.flash(mid, RED, 50, 8, 1.0)
	FX.flash(base + V(0, 22, 0), GLD, 40, 4, 0.8)
	FX.puff(mid, 24, RED, 11, 1.9, { light = 1, influence = 0, life = 1.1, t0 = 0.3 })
	if not o.noShake then FX.shake(mid, 1.1, 0.55) end
	if o.lite then return end
	local an = anchorPart("MythicPillar", CFrame.new(base))
	an.Size = V(3.4, 0.2, 3.4)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = an, an
	local function beam(w0, w1, emission)
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a0, a1
		bm.FaceCamera = true
		bm.Width0, bm.Width1 = w0, w1
		bm.LightEmission, bm.LightInfluence = emission, 0
		bm.Segments = 12
		bm.Parent = an
		return bm
	end
	local outer, core = beam(9.5, 6.5, 0.7), beam(2.8, 1.8, 1)
	core.Color = ColorSequence.new(W, GLD)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(GLD, RED)
	pe.LightEmission, pe.LightInfluence = 1, 0
	pe.Rate = 70
	pe.Lifetime = NumberRange.new(1.0, 1.6)
	pe.Speed = NumberRange.new(16, 28)
	pe.SpreadAngle = Vector2.new(6, 6)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.RotSpeed = NumberRange.new(-260, 260)
	pe.Size = NumberSequence.new({ NSK(0, 0.65), NSK(1, 0) })
	pe.Shape = Enum.ParticleEmitterShape.Disc
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Parent = an
	local H, UP, HOLD, OUT = 96, 0.3, 1.0, 1.0
	task.spawn(function()
		local t0 = os.clock()
		while an.Parent do
			local t = os.clock() - t0
			local rise = smooth(t / UP)
			local fade = smooth((t - UP - HOLD) / OUT)
			a1.Position = V(0, H * (0.15 + 0.85 * rise), 0)
			outer.Color = flowing(RED, GLD, -t * 0.8)
			for _, b in ipairs({ { outer, 0.4 }, { core, 0.1 } }) do
				local tr = math.min(1, b[2] + (1 - b[2]) * fade + (1 - rise) * 0.2)
				b[1].Transparency = NumberSequence.new({ NSK(0, tr), NSK(0.7, math.min(1, tr + (1 - tr) * 0.5)), NSK(1, 1) })
			end
			pe.Rate = (t < UP + HOLD) and 70 or 0
			if t >= UP + HOLD + OUT then break end
			task.wait()
		end
		outer.Enabled, core.Enabled = false, false
		Debris:AddItem(an, 1.7) -- 等火花落完
	end)
end

-- 邻居的超级闪光小气泡（12-13）：台上方 7 格弹「SUPER SHINY!」（世界里的 BillboardGui，按格数缩放），0.2 s 弹到 1.15 再回 1，
-- 慢慢上浮，1.7 s 起淡出，2.2 s 删。字两层：底层白字深紫描边，上层彩虹渐变字（同一个 TextLabel 同时挂 UIGradient 和 UIStroke 字会消失）
function RR.shinyTag(pad, level)
	local cap = pad:FindFirstChild("Cap") or pad:FindFirstChildWhichIsA("BasePart", true)
	if not cap then return nil end
	local old = pad:FindFirstChild("ShinyTag")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "ShinyTag"
	bb.Adornee = cap
	bb.Size = UDim2.fromScale(9, 2.2)
	bb.StudsOffsetWorldSpace = V(0, 7, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 185
	bb.Archivable = false
	local labels = {}
	for z = 1, 2 do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.Size = UDim2.fromScale(1, 1)
		l.Text = (level >= 2) and "SUPER SHINY!" or "SHINY!"
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = Color3.new(1, 1, 1)
		l.ZIndex = z
		if z == 1 then
			local st = Instance.new("UIStroke")
			st.Thickness = 3
			st.Color = B.hex("2A1458")
			st.Parent = l
		else
			local gr = Instance.new("UIGradient")
			gr.Color = rainbow(0)
			gr.Parent = l
		end
		l.Parent = bb
		labels[z] = l
	end
	bb.Parent = pad
	task.spawn(function()
		local t0 = os.clock()
		while bb.Parent do
			local t = os.clock() - t0
			if t >= 2.2 then break end
			local k = (t < 0.2) and (0.3 + 0.85 * smooth(t / 0.2)) or (1 + 0.15 * (1 - smooth(math.min(1, (t - 0.2) / 0.15))))
			bb.Size = UDim2.fromScale(9 * k, 2.2 * k)
			bb.StudsOffsetWorldSpace = V(0, 7 + 0.6 * t, 0)
			local tr = smooth(math.clamp((t - 1.7) / 0.5, 0, 1))
			for _, l in ipairs(labels) do l.TextTransparency = tr end
			labels[1].UIStroke.Transparency = tr
			labels[2].UIGradient.Offset = Vector2.new(((t * 0.6) % 1) - 0.5, 0)
			task.wait()
		end
		bb:Destroy()
	end)
	return bb
end

-- 超级闪光全屏闪（客户端）：彩虹色全屏闪 0.6 s 淡掉；中间「SUPER SHINY!」0.25 s 弹到 1.15 再回 1，停到 1.6 s 淡出；后面一团变色柔光；音效 superShiny
-- 文字两层（同一个 TextLabel 同时挂 UIGradient 和 UIStroke 字会消失）：底层白字深紫描边，上层彩虹渐变字
function RR.superShinyFX(opts)
	opts = opts or {}
	local lp = game:GetService("Players").LocalPlayer
	local parent = opts.parent or (lp and lp:FindFirstChildOfClass("PlayerGui"))
	if not parent then return nil end
	local ok, Bank = pcall(require, script.Parent.SoundBank)
	if ok and Bank.has and Bank.has("superShiny") then Bank.play("superShiny") end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SuperShinyFX"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.Archivable = false
	gui.Parent = parent
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BorderSizePixel = 0
	flash.Parent = gui
	local fg = Instance.new("UIGradient")
	fg.Rotation = 35
	fg.Parent = flash
	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency = 1
	glow.Image = "rbxasset://textures/ui/InGameMenu/BackgroundGlow.png"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.42)
	glow.Size = UDim2.fromScale(0.9, 0.5)
	glow.Parent = gui
	local function word(z)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.42)
		l.Size = UDim2.fromScale(0.7, 0.16)
		l.Text = "SUPER SHINY!"
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = Color3.new(1, 1, 1)
		l.ZIndex = z
		l.Parent = gui
		return l
	end
	local back, front = word(2), word(3)
	local st = Instance.new("UIStroke")
	st.Color = B.hex("2A0F3A")
	st.Thickness = 5
	st.Parent = back
	local tg = Instance.new("UIGradient")
	tg.Parent = front
	local sz = back.Size
	task.spawn(function()
		local t0 = os.clock()
		while gui.Parent do
			local t = os.clock() - t0
			local cs = rainbow(-t * 0.8)
			fg.Color, tg.Color = cs, cs
			flash.BackgroundTransparency = 0.15 + 0.85 * smooth(t / 0.6)
			local pop = (t < 0.35) and (0.3 + 0.85 * smooth(t / 0.25) - 0.15 * smooth((t - 0.25) / 0.1)) or 1
			local out = smooth((t - 1.6) / 0.5)
			for _, l in ipairs({ back, front }) do
				l.Size = UDim2.fromScale(sz.X.Scale * pop, sz.Y.Scale * pop)
				l.TextTransparency = out
			end
			st.Transparency = out
			glow.ImageTransparency = 0.2 + 0.8 * math.max(out, smooth((t - 0.2) / 1.6))
			glow.ImageColor3 = Color3.fromHSV((t * 0.8) % 1, 0.5, 1)
			if t >= 2.1 then break end
			task.wait()
		end
		gui:Destroy()
	end)
	return gui
end

------------------------------------------------------------------ 买下：部件化作光点飞进玩家
function RR.buy(pad, target, opts)
	opts = opts or {}
	local tier = tonumber(tostring(pad:GetAttribute("State")):match("Tier(%d)")) or 1
	local col = RR.COLORS[tier]
	local d = pad:FindFirstChild("Display")
	local start = d and d:GetBoundingBox().Position or (pad:GetPivot() * CFrame.new(0, 4, 0)).Position
	-- 部件缩小成光球（0.18 s）
	if d then
		local s0 = d:GetScale()
		local t0 = os.clock()
		while os.clock() - t0 < 0.18 do
			d:ScaleTo(s0 * math.max(0.05, 1 - (os.clock() - t0) / 0.18))
			task.wait()
		end
	end
	FX.flash(start, col, 14, 3, 0.3)
	FX.sparks(start, 20, 0.8, { Color3.new(1, 1, 1), col })
	PP.setState(pad, { mode = RR.BUY_IDLE and "idle" or "sold" }, { homeColor = opts.homeColor }) -- 12-14 5.2 第 1 条：买下后台子空置
	local o = orb(start, col, 1.0, { trail = 0.45, sparkles = 30, range = 10, bright = 2 })
	-- 弧线飞向玩家（终点每帧跟着玩家）
	local dur = opts.dur or 0.7
	local t0 = os.clock()
	local function goal()
		if typeof(target) == "Instance" and target.Parent then return target.Position + V(0, 0.5, 0) end
		if typeof(target) == "Vector3" then return target end
		return start + V(0, 0, 6)
	end
	while true do
		local u = math.min(1, (os.clock() - t0) / dur)
		local e = u * u * (3 - 2 * u)
		local g = goal()
		local mid = (start + g) / 2 + V(0, 7, 0)
		o.CFrame = CFrame.new(bezier(start, mid, g, e))
		o.Size = V(1, 1, 1) * (1 - 0.4 * e)
		if u >= 1 then break end
		task.wait()
	end
	local g = goal()
	o.Transparency = 1
	for _, x in ipairs(o:GetChildren()) do
		if x:IsA("ParticleEmitter") then x.Enabled = false end
	end
	Debris:AddItem(o, 0.5)
	FX.sparks(g, 30, 1, { Color3.new(1, 1, 1), col })
	FX.flash(g, col, 12, 3, 0.4)
	FX.ring(CFrame.new(g - V(0, 2.8, 0)), 0.8, 4.5, col, 0.4, { width = 0.3 })
end

return RR