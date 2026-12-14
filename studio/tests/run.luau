local rules=require("../shared/logic/Rules")
local economy=require("../shared/logic/Economy")
assert(require("./Performance")(rules)==10)
assert(require("./FlightRules")(rules))
assert(require("./Settle")(rules,economy)==4)
assert(require("./Sling")(rules,economy)) -- 12-13 A slingshot
print("10 performance combinations, 4 settlements and flight rule checks passed")
