-- Who is out of the fight, and how a turf war ends. Shot in the leg and
-- bleeding on the floor is out, whether or not GTA still calls it combat.
local Reports=require("../src/reports")
local raid=require("../src/assault")
local Site=require("../src/siteview")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b,m) if a~=b then error((m or "").." expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={w={t=100},on={},x=0,calls=0}
    local function call(n,sig,h)
        f.calls+=1
        local k=n:match("::(.+)$")
        if f.on[k]~=nil then return f.on[k] end
        if k=="GET_PED_BONE_INDEX" then return -1 end
        return false
    end
    f.r=Reports(f.w,{},{me="me"},call,function() return f.x,0,0 end,function() return false end)
    f.a={}
    function f.run(s) local v for _=1,math.ceil(s/.125) do f.w.t+=.125 v=f.r.out("h",f.a) end return v end
    return f
end
test("someone on their feet is in the fight",function() same(setup().run(8),false) end)
for _,k in ipairs({"IS_PED_INCAPACITATED","IS_PED_IN_WRITHE","IS_PED_FATALLY_INJURED","_IS_PED_DYING","_IN_DOWNED_MOTION_STATE"}) do
    test("bleeding out counts, even while GTA still calls it combat / "..k,function()
        local f=setup() f.on[k]=true f.on.IS_PED_IN_COMBAT=true
        same(f.run(.3),false,"counted at once") same(f.run(2),true)
    end)
end
test("crawling away does not put them back in the fight",function()
    local f=setup() f.on.IS_PED_INCAPACITATED=true f.run(2)
    for _=1,20 do f.x+=.4 same(f.run(.25),true) end
end)
test("shooting from the floor or getting up does",function()
    for _,k in ipairs({"IS_PED_SHOOTING","IS_PED_GETTING_UP"}) do
        local f=setup() f.on.IS_PED_INCAPACITATED=true f.on.IS_PED_IN_COMBAT=true same(f.run(2),true)
        f.on[k]=true same(f.run(.3),false,k)
    end
    local f=setup() f.on.IS_PED_INCAPACITATED=true f.run(2) f.on.IS_PED_INCAPACITATED=nil same(f.run(.5),false)
end)
test("asking often stays cheap",function() local f=setup() f.run(1) local n=f.calls for _=1,50 do f.r.out("h",f.a) end same(f.calls,n) end)

local function war(o)
    local f={w={t=100},a={wave=4,defeated=0,lost=0,posts=3,ends=200},s={defenseSize=3,engaged=true},n={holding=true,attacking=true,resting=0,foesDown=0,gone=0,down=true}}
    for k,v in pairs(o or {}) do f.n[k]=v end
    function f.go() return raid.result(f.w,f.a,f.s,f.n) end
    return f
end
test("downed raiders end the war like dead ones",function()
    local f=war({attacking=false,foesDown=3}) f.a.defeated=1 same(f.go(),"held")
    f.n.foesDown=2 same(f.go(),nil,"one more is still on the way")
    f.n.gone=1 same(f.go(),"held","someone who left for good still counted")
    f.n.down=false f.n.gone=0 f.n.foesDown=3 same(f.go(),nil,"the option was off")
end)
test("downed defenders lose the site, but never in the middle of an arrival",function()
    local f=war({holding=false,resting=2}) f.a.lost=1 f.n.pending=true same(f.go(),nil) f.n.pending=nil same(f.go(),"taken")
    f.n.holding=true same(f.go(),nil)
end)
test("nobody left on either side is a defense",function() local f=war({holding=false,attacking=false,foesDown=4,resting=3}) same(f.go(),"held") end)
test("zero on the clock starts a last minute, then it is over",function()
    local f=war() f.w.t=259 same(f.go(),nil) f.w.t=260 same(f.go(),"held")
    f=war({holding=false}) f.w.t=260 same(f.go(),"settle","nobody saw the defenders fall")
    f=war({attacking=false}) f.w.t=260 f.n.pending=true same(f.go(),"held","an arrival that never comes held it open")
    f=war({attacking=false,holding=false}) f.a.wave=nil f.w.t=260 same(f.go(),"settle")
end)
test("a late last group gets its own minute, once",function()
    local f=war() f.s.lastArrival=230 f.w.t=280 same(f.go(),nil) f.w.t=290 same(f.go(),"held")
    same(raid.left(f.w,f.a,f.s),0) f.w.t=250 same(raid.left(f.w,f.a,f.s),40)
    f.w.t=150 same(raid.left(f.w,f.a,f.s),nil,"the clock is still running")
end)
test("the tracker counts standing, down and dead on both sides",function()
    local rows={}
    local function add(role,owner,k) local p={role=role,owner=owner} if k then p[k]=true end table.insert(rows,p) end
    add("raider","A") add("raider","A","out") add("raider","A","prone") add("raider","A","killed") add("raider","A","down")
    add("guard","B") add("guard","B") add("head","B","out") add("guard","B","killed") add("guard","C")
    local up,own,due,c=Site.raidCounts({attacker="A",wave=7,defeated=1},{owner="B",raiders=5},rows)
    same(up,1) same(own,2) same(due,1) same(c.foesDown,2) same(c.foesDead,1) same(c.ownDown,1) same(c.ownDead,1)
end)
