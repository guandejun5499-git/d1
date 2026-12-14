--[[
	IndexRocket · 图鉴火箭卡的整枚火箭（美术，12-08，方案 docs/M2_图鉴火箭卡_设计方案.md，用户已确认）→ ReplicatedStorage.OrbitShared.IndexRocket
	客户端用。一个 ViewportFrame 里画整枚火箭，按鼻锥 / 燃料舱 / 发动机 / 尾翼四段分别上色：
	  IndexRocket.new(parent, id, opts) → ViewportFrame 或 nil
	    id = "2_2_2_1"（鼻锥_燃料舱_发动机_尾翼 档位，同 ModelView kind "rocket"）
	    opts.state = "lock"    A 星未到：整枚锁定灰（不透明，右上角小锁由卡片自己放）
	               = "collect" B / C 收集中：opts.owned[slot] = true 的段画彩色实体，其余段画锁定灰（12-08 用户：不用半透明）
	               = "lit"     D 已点亮：整枚彩色（不看 owned）
	    opts.owned = { nose = true, tank = true, ... }（state = "collect" 时用；1 档基础件由调用方算作已拥有）
	    opts.color = 家园色（燃料舱主色，默认蓝）
	  构图：3/4 侧面定格、不转（同 ModelView 静态卡）；12-08 用户要更大：按火箭实际包围盒贴边取景，上下各留约 2%。尺寸 / 位置由调用方设。
	  每种组合只建一次模板，之后 Clone。
	12-12 星球套装 D3 / D4（美术）：id 也可以直接传整枚火箭表 eq（Workshop.rocketEq 的返回值）：
	    { nose = 3, tank = 3, engine = 3, fins = 3, skin = { nose = "mars", … }?, shiny = { nose = 1 | 2, … }? }
	    → BuildLib.rocket 按套装外观建、按 shiny 上金色 / 静态彩虹；字符串 id 照旧。
	  卡里一律静止：模板去掉 SpinFX / RainbowFX / PulseFX / BreatheFX 标签（闪光环和彩虹按高度定格，
	  不让 RocketFX 每帧去转 27 张卡；版式 U-G3「卡里不动」）。
]]
local SH = script.Parent
local B = require(SH.BuildLib)

local IR = {}

local FOV = 30
local ANGLE = -0.45 -- 同 ModelView spin = false
IR.MARGIN = 0.02 -- 上下留白（占画框高度）
IR.ELEV = math.rad(3.2) -- 相机略高于火箭中心
-- 锁定灰：星未到的整枚、收集中没拿到的段都用它（12-08 用户：不用半透明表现）
IR.DIM = Color3.fromHex("4A4F6A")
IR.DIM_T = 0
local SLOT_OF = { Nose = "nose", Tank = "tank", Engine = "engine", Fins = "fins" }

-- 「实体」件：本身较实（透明度 < 0.5），或者靠贴图显形（如 5 档六边形舱：半透明零件 + 蜂窝 Decal）。
-- 光晕类（半透明、没有贴图）不算。灰色段只画实体件；取景也只算实体件（各状态同一构图）。
local function solid(p)
	return p.Transparency < 0.5 or p:FindFirstChildWhichIsA("Decal") ~= nil or p:FindFirstChildWhichIsA("Texture") ~= nil
end

local function paint(inst, color, t, mat)
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Material = mat
			d.Color = color
			d.Reflectance = 0 -- 4 档太阳能板电池片反光 0.4，ViewportFrame 里会反出浅色（12-08 逻辑 Play 发现）
			-- 不要半透明：实体件（窗、霜边、光边、六边形舱）变不透明，光晕类直接藏掉，免得变成灰色大罩子
			-- （GetDescendants 里零件排在它的 Decal 前面，判断时贴图还在）
			d.Transparency = if solid(d) then t else 1
			d.CastShadow = false
			if d:IsA("MeshPart") then d.TextureID = "" end
		elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
			d:Destroy() -- 贴图乘上灰色会偏棕偏暗（5 档六边形舱），灰色段直接去掉贴图（12-08）
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
			d.VertexColor = Vector3.one
		end
	end
end

local SLOTS = { "nose", "tank", "engine", "fins" }
local CS = game:GetService("CollectionService")
local STILL = { "SpinFX", "RainbowFX", "PulseFX", "BreatheFX" }

-- id（字符串 "3_3_3_3" 或 eq 表）→ 建造用的 eq 和缓存键
local function eqOf(id)
	if type(id) == "table" then
		local eq, parts = {}, {}
		for _, s in ipairs(SLOTS) do
			eq[s] = tonumber(id[s])
			if not eq[s] then return nil end
			table.insert(parts, tostring(eq[s]))
		end
		local key = table.concat(parts, "_")
		if type(id.skin) == "table" then
			eq.skin = {}
			for _, s in ipairs(SLOTS) do
				if id.skin[s] then
					eq.skin[s] = id.skin[s]
					key ..= "|" .. s .. "=" .. tostring(id.skin[s])
				end
			end
		end
		if type(id.shiny) == "table" then
			eq.shiny = {}
			for _, s in ipairs(SLOTS) do
				local lv = tonumber(id.shiny[s]) or 0
				if lv > 0 then
					eq.shiny[s] = lv
					key ..= "|" .. s .. "*" .. lv
				end
			end
		end
		return eq, key
	end
	local n, t, e, f = string.match(tostring(id), "^(%d)_(%d)_(%d)_(%d)$")
	if not n then return nil end
	return { nose = tonumber(n), tank = tonumber(t), engine = tonumber(e), fins = tonumber(f) }, id
end

local templates = {}
local function template(id, state, owned, color)
	local eq, idKey = eqOf(id)
	if not eq then return nil end
	local mask = ""
	for _, s in ipairs(SLOTS) do mask ..= (owned and owned[s]) and "1" or "0" end
	local key = table.concat({ idKey, state, if state == "collect" then mask else "", color:ToHex() }, ":")
	if templates[key] ~= nil then return templates[key] or nil end
	templates[key] = false
	local ok, m = pcall(B.rocket, eq, color, CFrame.new())
	if not ok or not m then return nil end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") or d:IsA("Light") or d:IsA("BillboardGui") then
			d:Destroy()
		else
			for _, tag in ipairs(STILL) do
				if CS:HasTag(d, tag) then CS:RemoveTag(d, tag) end
			end
		end
	end
	-- 取景用：每个实体件的 8 个角，涂色前算（整体包围盒的角在 3/4 视角下会多留 5–9% 的空）
	local corners = {}
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.99 and solid(p) then
			for _, sx in ipairs({ -0.5, 0.5 }) do
				for _, sy in ipairs({ -0.5, 0.5 }) do
					for _, sz in ipairs({ -0.5, 0.5 }) do table.insert(corners, (p.CFrame * CFrame.new(p.Size * Vector3.new(sx, sy, sz))).Position) end
				end
			end
		end
	end
	if state == "lock" then
		paint(m, IR.DIM, IR.DIM_T, Enum.Material.SmoothPlastic)
	elseif state ~= "lit" then
		for _, ch in ipairs(m:GetChildren()) do
			local slot = SLOT_OF[ch.Name]
			if slot and not (owned and owned[slot]) then paint(ch, IR.DIM, IR.DIM_T, Enum.Material.SmoothPlastic) end
		end
	end
	local cf, size = m:GetBoundingBox()
	templates[key] = { model = m, center = cf.Position, radius = size.Magnitude / 2, corners = corners }
	return templates[key]
end

-- 贴边取景：方向固定（3/4 侧面、略俯）；相机沿自身上下平移让火箭上下居中，再二分出最近的距离，
-- 使所有角的竖直投影都在 (1 − 2 × MARGIN) 的画框半高以内（上下各留 MARGIN）
function IR.frame(tpl)
	local dir = CFrame.Angles(0, ANGLE, 0) * Vector3.new(0, math.sin(IR.ELEV), -math.cos(IR.ELEV))
	local th = math.tan(math.rad(FOV / 2))
	local limit = th * (1 - 2 * IR.MARGIN)
	local function cam(d, shift)
		local base = CFrame.lookAt(tpl.center + dir * d, tpl.center)
		return base * CFrame.new(0, shift, 0)
	end
	local function span(c)
		local lo, hi = math.huge, -math.huge
		for _, w in ipairs(tpl.corners) do
			local p = c:PointToObjectSpace(w)
			if p.Z >= -0.01 then return -math.huge, math.huge end
			local y = p.Y / -p.Z
			lo, hi = math.min(lo, y), math.max(hi, y)
		end
		return lo, hi
	end
	local function centered(d)
		local shift = 0
		for _ = 1, 4 do -- 投影中点 → 平移量（按中心深度近似，迭代几次收敛）
			local lo, hi = span(cam(d, shift))
			if lo == -math.huge then return cam(d, shift), math.huge end
			shift += (lo + hi) / 2 * d
		end
		local lo, hi = span(cam(d, shift))
		return cam(d, shift), (hi - lo) / 2
	end
	local lo, hi = tpl.radius * 0.5, tpl.radius / math.sin(math.rad(FOV / 2)) * 1.5
	for _ = 1, 24 do
		local mid = (lo + hi) / 2
		local _, half = centered(mid)
		if half <= limit then hi = mid else lo = mid end
	end
	return (centered(hi))
end

-- id = "3_3_3_3" 或 eq 表（见文件头）
function IR.new(parent, id, opts)
	opts = opts or {}
	local state = opts.state or "lit"
	local tpl = template(id, state, opts.owned, opts.color or Color3.fromRGB(90, 150, 255))
	if not tpl then return nil end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "IndexRocket"
	vp.BackgroundTransparency = 1
	vp.LightDirection = Vector3.new(-0.5, -1, 0.8)
	vp.Ambient, vp.LightColor = Color3.fromRGB(170, 172, 190), Color3.new(1, 1, 1) -- lock 和 collect 的灰段同一光照，灰度一致
	tpl.model:Clone().Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = vp
	vp.CurrentCamera = camera
	tpl.camCF = tpl.camCF or IR.frame(tpl) -- 取景每个模板只算一次（复杂组合约 15 ms）
	camera.CFrame = tpl.camCF
	Instance.new("UIAspectRatioConstraint").Parent = vp
	vp.Parent = parent
	return vp
end

return IR
