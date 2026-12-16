--[[
	Text · 游戏里显示的英文文案（ReplicatedStorage.OrbitShared.logic.Text）
	12-01 用户定：游戏 UI 用英文（HANDOFF_STUDIO 18.1 对照表）；部件 / 机器人 / 支架 / 型号的英文名取 18.2 提案（待用户确认，改名只改这里）。
	Economy 里的中文名只作设计参照，界面一律从这里取。写法：短、按钮和标题全大写、能用数字就用数字。
]]
local T = {}

T.PLANET = { moon = "MOON", mars = "MARS", jupiter = "JUPITER", saturn = "SATURN", uranus = "URANUS", neptune = "NEPTUNE" }
T.SLOT = { nose = "NOSE", tank = "TANK", engine = "ENGINE", fins = "FINS" }
T.TIER = { "BASIC", "ADVANCED", "ELITE", "EPIC", "LEGEND" }
T.PART = {
	nose = { "Basic Nose Cone", "Aerodynamic Nose Cone", "Golden Nose Cone", "Meteor Nose Cone", "Crown Nose Cone" },
	tank = { "Basic Fuel Tank", "Large Fuel Tank", "Mega Fuel Tank", "Cryo Fuel Tank", "Antimatter Fuel Tank" },
	engine = { "Basic Engine", "Turbo Engine", "Plasma Engine", "Ion Engine", "Warp Engine" },
	fins = { "Basic Fins", "Swept Fins", "Grid Fins", "Blade Fins", "Star Fins" },
}
T.RARITY = { "COMMON", "RARE", "EPIC", "LEGEND" }
-- Rarity keys of UIStyle.R.card (the art's table is keyed in Chinese)
T.CARD_RARITY = { "普通", "稀有", "史诗", "传说" }
T.CARD_KIND = { limited = "限定", event = "活动" }
T.EGG = { moon = "MOON EGG", jupiter = "JUPITER EGG", neptune = "NEPTUNE EGG" }
T.ROBOT = {
	moon_1 = "Wrenchy", moon_2 = "Bunny Fixer", moon_3 = "Crater Scanner", moon_4 = "Moonlight Knight",
	jupiter_1 = "Stripe Welder", jupiter_2 = "Storm Copter", jupiter_3 = "Red Spot Pincer", jupiter_4 = "Jovian Commander",
	neptune_1 = "Frosty Hammer", neptune_2 = "Deep Diver", neptune_3 = "Gale Patcher", neptune_4 = "Trident King",
	limited_1 = "Golden Smith", limited_2 = "Neon Kitty", limited_3 = "Pixel Dragon",
	kun = "Baby Kun",
}
T.CATCHER = { "Basic Catcher", "Hydraulic Catcher", "Heavy Catcher", "Starlight Catcher", "Aurora Catcher", "Halo Catcher" }
T.MODEL = { full = "ORBITER", rich = "TYCOON", craft = "PRECISION" }
T.MODEL_HINT = { full = "Fly all 3 laps here", rich = "Golden or Crown Nose Cone", craft = "Grid, Blade or Star Fins" }
T.TAB = { rocket = "ROCKETS", robot = "ROBOTS", planet = "PLANETS" }
-- 12-05: luck only multiplies elite and up, so the LUCK upgrade waits until that tier opens (Mars)
T.LUCK_LOCKED = "REACH %s FIRST · LUCK BOOSTS ELITE AND UP"
T.PASS = { money2 = "x2 MONEY", luck2 = "x2 LUCK", extraPad = "+1 ROLL", robotSlot = "+1 SLOT" }
T.PASS_NAME = { money2 = "MONEY", luck2 = "LUCK", extraPad = "EXTRA ROLL", robotSlot = "ROBOT SLOT" }
T.PASS_TEXT = { money2 = "Every flight pays x2", luck2 = "Total luck x2", extraPad = "+1 part pad per slot", robotSlot = "+1 robot slot" }
T.PACK = { "SMALL", "MEDIUM", "BIG" }
T.HINT = { bracket = "300 COINS! UPGRADE YOUR CATCHER", rollUp = "800 COINS! UPGRADE YOUR LUCK" }
T.GUIDE = {
	assembly = "Go to BUILD ROCKET and build your first rocket",
	launch = "Go to the LAUNCH PAD · let go in the green zone",
	egg = "HATCH ROBOTS HERE! A Moon Egg costs 200",
	roll = "Go to the ROLL machine for 4 free parts",
	tank = "Large Fuel Tank is in your bag · put it in at BUILD ROCKET",
	second = "Launch your new rocket · 2 laps around the Moon!",
	free = "ROLL new parts, or upgrade your CATCHER",
}
T.JUDGE = { perfect = "PERFECT CATCH", great = "GREAT CATCH", early = "EARLY CATCH", crash = "CRASHED" }

-- 1234567 → "1,234,567"
function T.n(n)
	local s = tostring(math.floor(n + 0.5))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^(-?),", "%1"))
end
function T.planet(key) return T.PLANET[key] or string.upper(tostring(key)) end
-- 12-03 planet discovery (art Orbits.visible: Moon from the start, Mars after the Moon, the rest after Mars):
-- T.seen = may the UI show this planet for this maxDest; T.where = its name, or "???" while it is undiscovered
local Orbits
function T.seen(key, maxDest)
	if Orbits == nil then
		local m = script.Parent.Parent:FindFirstChild("Orbits")
		Orbits = m and require(m) or false
	end
	return not (Orbits and Orbits.visible) or Orbits.visible(key, maxDest or 0)
end
function T.where(key, maxDest) return if T.seen(key, maxDest) then T.planet(key) else "???" end
T.GALAXY = { "ALL PLANETS DISCOVERED!", "Look up · Jupiter and the outer planets are in the sky now" }
function T.part(slot, tier) return T.PART[slot] and T.PART[slot][tier] or "?" end
function T.robot(id) return T.ROBOT[id] or tostring(id) end
-- 12-04: crash receipt, one row per repairing robot with its coin bonus ("Bunny Fixer" / "+10%")
-- C stage (12-11): planet set effects in words (BUILD page line, launch hint); kun waits for stage E
T.SET_FOUR = { flybyX2 = "FLYBY COINS x2", shardPlus1 = "+1 STARDUST PER LAP", perfectWindow = "WIDER PERFECT",
	feverNeed = "FEVER AFTER 2 PERFECTS", catchBonus = "CATCH BONUS +40%" }
-- "MARS SET 4/4 · FLYBY COINS x2" / "MARS SET 2/4 · +5% COINS" (set nil → nil); shiny > 0 adds "SHINY +7% COINS"
function T.setLine(set, n, four, two, shiny)
	local out = {}
	if set then
		table.insert(out, ("%s SET %d/4 · %s"):format(T.planet(set), n, if n >= 4 and four and T.SET_FOUR[four] then T.SET_FOUR[four]
			else ("+%d%% COINS"):format(math.round(100 * (two or 0)))))
	end
	if shiny and shiny > 0 then table.insert(out, ("SHINY +%d%% COINS"):format(math.round(100 * shiny))) end
	return if #out > 0 then table.concat(out, "  ·  ") else nil
end
T.REPAIR_ROW = "+%d%%"
T.REPAIR_NOTE = "Every equipped robot helps repair and adds its coin bonus"
-- "moon_rich" → "MOON TYCOON"
function T.model(id)
	local planet, kind = string.match(id, "^(%a+)_(%a+)$")
	return T.planet(planet) .. " " .. (T.MODEL[kind] or "")
end

return T
