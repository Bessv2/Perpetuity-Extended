-- Two copies of the mod must never run the same story slot together.
local running=require("../src/original")
local function host(...)
    local rows={}
    for _,name in ipairs({...}) do table.insert(rows,{name=name}) end
    return {perf={stats=function() return {scripts=rows} end}}
end
assert(running(host("PerpetuityExtended","InPerpetuity")))
assert(running(host("InPerpetuity.luau","PerpetuityExtended.luau")))
assert(running(host("scripts/InPerpetuity.luau")) and running(host("C:\\Runner\\scripts\\InPerpetuity.luau")))
assert(not running(host("PerpetuityExtended")) and not running(host("PerpetuityExtended.luau","other_mod")))
-- Older hosts may not list scripts. Play on rather than lock the mod.
assert(not running({perf={}}) and not running({}))
assert(not running({perf={stats=function() error("unavailable") end}}))
-- The same check finds any other script by name.
assert(running(host("real_south_florida.luau"),"real_south_florida") and not running(host("InPerpetuity"),"real_south_florida"))
print("PASS the original is recognized by its own script name only")
