-- Who still counts as a defender. Hurt and motionless is out of the fight, and
-- so is someone who ran. Nobody has to be dead.
local Reports=require("../src/reports")
local Standing=require("../src/standing")
local Site=require("../src/siteview")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b,m) if a~=b then error((m or "").." expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={w={t=100},on={},x=0,hp=200}
    local function call(n)
        local k=n:match("::(.+)$")
        if f.on[k]~=nil then return f.on[k] end
        if k=="GET_PED_BONE_INDEX" then return -1 end
        if k=="GET_ENTITY_HEALTH" then return f.hp elseif k=="GET_PED_MAX_HEALTH" then return 200 end
        return false
    end
    local function pos() return f.x,0,0 end
    f.rt={me="me",x=0,y=0,z=0}
    f.r=Reports(f.w,{},f.rt,call,pos,function() return false end)
    f.s=Standing(f.w,f.rt,call,pos)
    f.a={}
    function f.run(s) local v for _=1,math.ceil(s/.125) do f.w.t+=.125 v=f.r.out("h",f.a) end return v end
    function f.away(s,war) local v for _=1,math.ceil(s/.125) do f.w.t+=.125 v=f.s.away("h",f.a,{x=0,y=0,z=0},62,war) end return v end
    return f
end
test("hurt by anyone, on the floor and still, is out without any signal from GTA",function()
    local f=setup() f.on.HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED=true f.on.IS_PED_RAGDOLL=true
    same(f.run(1),false) same(f.run(2),true)
end)
test("a stale combat flag only makes it take a second longer",function()
    local f=setup() f.on.HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED=true f.on.IS_PED_RAGDOLL=true f.on.IS_PED_IN_COMBAT=true
    same(f.run(2.5),false) same(f.run(1.5),true)
end)
test("badly hurt and motionless counts even when they are not flat on the floor",function()
    local f=setup() f.on.HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED=true f.hp=90
    same(f.run(6),false) same(f.run(4),true)
end)
test("a scratch, or no injury, never takes a standing guard out",function()
    local f=setup() f.on.HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED=true f.hp=170 same(f.run(20),false)
    f=setup() f.on.IS_PED_RAGDOLL=true same(f.run(20),false)
end)
test("moving, shooting or getting up keeps them in the fight",function()
    local f=setup() f.on.HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED=true f.on.IS_PED_RAGDOLL=true
    for _=1,20 do f.x+=.8 same(f.run(.5),false) end
    for _,k in ipairs({"IS_PED_SHOOTING","IS_PED_GETTING_UP"}) do
        f=setup() f.on.HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED=true f.on.IS_PED_RAGDOLL=true same(f.run(4),true)
        f.on[k]=true same(f.run(.5),false,k)
    end
end)
test("someone who ran is gone after four seconds, and counts again if they come back",function()
    local f=setup() f.on.IS_PED_FLEEING=true same(f.away(3),false) same(f.away(2),true)
    f.on.IS_PED_FLEEING=nil same(f.away(1),false)
    f=setup() f.x=90 same(f.away(5),true) f.x=10 same(f.away(1),false)
end)
test("someone fighting you from outside still counts",function()
    local f=setup() f.x=80 f.rt.x=60 f.on.IS_PED_IN_COMBAT=true same(f.away(10),false)
    f.x=300 same(f.away(5),true,"nobody fights from that far")
end)
test("in a turf war people arrive from outside, so only running away counts",function()
    local f=setup() f.x=90 same(f.away(8,true),false) f.on.IS_PED_FLEEING=true same(f.away(5,true),true)
end)

-- The message at the top of the screen.
local C={player="Crew",sites={{label="Warehouse",x=0,y=0,z=0},{label="Stash House",x=900,y=0,z=0}},groups={PTT={label="PTT"},Crew={label="Crew"}}}
local cfg={radius=62,exitRange=185,countIncapacitated=true}
local function screen(o)
    local f={w={t=100,options={},bases={{owner="PTT",head={uid=7,name="Aaron Grant"}},{owner="PTT",head={uid=9}}}},rt={x=0,y=0,z=0,actors={}},d=10,claims=true}
    f.rt.scene={i=1,uid=7,owner="PTT",center=C.sites[1]}
    f.S={enabled=function() return f.claims end,vacantPost=function() return f.w.bases[1].head.due~=nil end,located=function() return true end,
        displayName=function(p) return p.name end,rank=function() return "Captain" end,odds=function() return 75,2,4 end}
    function f.add(role,k,x) table.insert(f.rt.actors,{role=role,owner="PTT",identity={uid=#f.rt.actors+1},px=x or 20,py=0,[k or "x"]=true}) end
    function f.go() return Site.takeover(f.w,f.rt,C,f.S,cfg,f.d) end
    if o then o(f) end
    return f
end
test("inside a rival site you are told it can be taken, and how",function()
    local f=screen() f.add("head") f.add("guard") f.add("guard")
    local t=f.go() same(t.title,"Takeover available") same(t.text,"Take out Aaron Grant   /   2 guards") same(t.open,true)
end)
test("without a leader you see who is still in the way",function()
    local f=screen(function(f) f.w.bases[1].head={uid=-2,due=5} end)
    f.add("guard",nil,30) f.add("guard",nil,12) f.add("guard","killed") f.add("guard","out") f.add("guard","left")
    local t=f.go() same(t.title,"Takeover available") same(t.text,"No leader. 2 left to clear, nearest 12 m")
    f.rt.actors={} same(f.go().text,"No leader. Clear everyone who works here")
end)
test("a leader on the floor counts once the guards are out",function()
    local f=screen() f.add("head","out") f.add("guard")
    assert(f.go().text:find("not by you",1,true)) f.rt.actors[1].credit=true
    same(f.go().text,"Leader down. 1 left to clear, nearest 20 m")
    f.w.job={active=true,site=f.rt.scene.i,uid=f.rt.scene.uid} assert(f.go().text:find("your job",1,true)) f.w.job=nil
end)
test("a leader who is not there or got away is said plainly",function()
    local f=screen() f.add("guard") same(f.go().title,"No takeover yet") same(f.go().text,"The leader isn't here right now")
    f.rt.failed=true same(f.go().text,"The leader got away. Leave and come back")
end)
test("when it cannot be taken, it says why",function()
    local f=screen() f.add("head") f.claims=false same(f.go().title,"No takeover here") same(f.go().text,"Site takeovers are off in Gameplay")
    f.claims=true f.w.claim={site=2} local t=f.go() same(t.title,"No takeover yet") same(t.text,"Finish the one at Stash House first")
end)
test("once it is yours to win it shows the odds and how far to go",function()
    local f=screen() f.w.claim={site=1} f.d=100 local t=f.go()
    same(t.title,"Takeover 75%") same(t.text,"2 of 4 cleared. Leave the area: 85 m to go")
end)
test("your own sites, other places and the street stay quiet",function()
    local f=screen() f.d=120 same(f.go(),nil)
    f=screen() f.rt.scene.owner="Crew" f.w.bases[1].owner="Crew" same(f.go(),nil)
    f=screen() f.rt.scene=nil same(f.go(),nil)
    f=screen() f.w.options.alerts=false same(f.go(),nil)
end)
test("during a turf war it says what your part in it is worth",function()
    local f=screen() f.w.war={site=1,attacker="Crew",ends=160} same(f.go().title,"Turf war") same(f.go().time,"1:00") same(f.go().text,"No takeover until the fight ends")
    f.w.war.playerClaim=true same(f.go().text,"You got the leader. Yours to take after the fight")
end)
