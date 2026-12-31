-- The routine, the suspicion and the guards working as one, with an off switch.
local Natural=require("../src/natural")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local Tail=require("../src/tail")
local yes=1 while not Tail.event({hunt={seed=yes}}) do yes+=1 end
local function setup(seed)
    local e={len={x=0,y=0,z=0},g1={x=4,y=1,z=0},g2={x=-9,y=-2,z=0}}
    local f={e=e,tasks={},said={},w={t=50,options={}},rt={me="me",x=0,y=25,z=0},sees=false,marks={},speed=0,armed=false}
    f.g={lead="len",ready=true,anchor={x=0,y=0,z=0},job={name="Len Massey"},hunt={x=0,y=0,z=0,radius=140,seed=seed or 77,found=true},
        actors={{h="len",slot=0,p=e.len},{h="g1",slot=1,p=e.g1,identity={name="Ray Cole"}},{h="g2",slot=2,p=e.g2}}}
    f.n=Natural({exists=function(h) return e[h]~=nil or #h==16 end,dead=function(h) return e[h].dead==true end,pos=function(h) return e[h].x,e[h].y,e[h].z end,
        street=function(x,y) return 0,x,y end,wander=function(h,w)
            if w and w.keep_blocking then f.tasks[h]="walk" f.tasks[h.."at"]={w.x,w.y} else f.tasks[h]="wander" end end,pose=function(h) f.tasks[h]="pose" return true end,
        spots=function(h,limit,strict) assert(strict,"sight only") return f.sees==true or f.sees==h end,say=function(_,who,text) table.insert(f.said,who..": "..text) end,
        speak=function(_,who,role,text) table.insert(f.said,who.." / "..role..": "..text) end,see=function(h,level) f.marks[h]=level end,
        call=function(n,_,a,b,c) n=n:match("::(.+)")
            if n=="GET_ENTITY_SPEED" then return f.speed elseif n=="IS_PED_ARMED" then return f.armed elseif n=="IS_PED_USING_ANY_SCENARIO" then return true end
            if n=="GET_VEHICLE_PED_IS_ENTERING" then return e[a].entering or "" elseif n=="GET_VEHICLE_PED_IS_USING" then return e[a].car or "" end
            if n=="CLEAR_PED_TASKS" then e[a].entering=nil elseif n=="CLEAR_PED_TASKS_IMMEDIATELY" then e[a].car=nil e[a].entering=nil end
            f.tasks[a]=n f.last=n end})
    function f.run(s,talk) for _=1,s*20 do f.w.t+=.05 f.n.tick(f.g,f.w,f.rt,.05,talk) end end
    return f
end
test("they settle in, and nobody has noticed you",function()
    local f=setup() f.run(2) same(f.tasks.len,"TASK_USE_NEAREST_SCENARIO_TO_COORD") same(f.tasks.g1,"pose") same(next(f.marks),nil)
end)
test("the nearest guard looks, steps between you and warns you by name",function()
    local f=setup() f.run(1) f.rt.y=8 f.sees=true
    f.run(5) same(f.tasks.g1,"TASK_TURN_PED_TO_FACE_COORD") same(f.tasks.g2,"pose")
    f.run(4) same(f.tasks.g1,"walk") local p=f.tasks.g1at assert(p[2]>1 and p[2]<8,"not between you")
    f.run(3) same(#f.said,1) same(f.said[1],"Ray Cole / Private security: That's close enough. Back off.") same(f.g.alert,nil)
    f.rt.y=6 f.run(14) same(f.g.alert,true)
end)
test("backing off sends the guard back to his post",function()
    local f=setup() f.run(1) f.rt.y=8 f.sees=true f.run(6) f.rt.y=30 f.sees=false f.run(16) same(f.tasks.g1,"pose")
end)
test("hiding him leaves the men around him fighting",function()
    local f=setup() f.run(2) f.tasks={g1="fight",g2="fight"} f.n.hide(f.g)
    same(f.tasks.len,"pose") same(f.tasks.g1,"fight") same(f.tasks.g2,"fight") same(f.g.life,nil)
end)
test("without guards he does the noticing himself",function()
    local f=setup() f.e.g1.dead=true f.e.g2.dead=true f.run(1) f.rt.y=8 f.sees=true f.run(12)
    assert(f.said[1]:find("Len Massey",1,true),f.said[1])
end)
test("a talk holds everything, and he only moves again once it has closed",function()
    local f=setup() f.run(1) f.rt.y=3 f.sees=true f.tasks={} f.run(60,{target=true}) same(next(f.tasks),nil) same(#f.said,0)
    f.w.t+=.05 f.n.tick(f.g,f.w,f.rt,.05,nil) same(f.tasks.len,nil) f.run(1) assert(f.tasks.len,"left standing")
end)
test("whoever sees you is the one who reacts, near or not",function()
    local f=setup() f.run(1) f.rt.y=8 f.sees="g2" f.run(5) same(f.tasks.g2,"TASK_TURN_PED_TO_FACE_COORD") same(f.tasks.g1,"pose")
    assert(f.marks.g2 and f.marks.g2>.3 and not f.marks.g1 and not f.marks.len)
end)
test("a guard who is down sees nothing",function() local f=setup() f.run(1) f.rt.y=8 f.sees="g2" f.e.g2.dead=true f.run(20) same(#f.said,0) same(next(f.marks),nil) end)
test("on a job worth following the next step is told, and goes away while you talk",function()
    local f=setup(yes) f.run(1) same(f.rt.follow.left,2) f.run(1,{target=true}) same(f.rt.follow,nil)
    f=setup() f.run(1) same(f.rt.follow,nil)
end)
test("talking to someone else changes nothing",function() local f=setup() f.run(1,{target=nil}) same(f.g.held,nil) end)
test("nobody gets into a car while you follow them, least of all yours",function()
    local f=setup() f.run(2) f.e.len.car=("yours"..("-"):rep(11)) f.run(1) same(f.e.len.car,nil) assert(f.tasks.len~="CLEAR_PED_TASKS_IMMEDIATELY","left standing there")
    f.e.g1.entering=("yours"..("-"):rep(11)) f.run(1) same(f.e.g1.entering,nil) assert(f.tasks.g1~="CLEAR_PED_TASKS","left standing there")
    f.g.alert=true f.e.g1.entering=("theirs"..("-"):rep(10)) f.run(1) assert(f.e.g1.entering,"a fight is a fight")
end)
test("two stops teach you the routine and save it",function()
    local f=setup(yes) f.run(1) f.g.life.visits=2 f.run(1) same(f.g.hunt.tailed,true) same(#f.said,1) assert(f.rt.dirtyAt)
end)
test("the switch turns all of it off, even halfway",function()
    local f=setup() f.run(2) f.w.options.routines=false f.rt.y=5 f.sees=true f.run(30)
    same(f.tasks.len,"wander") same(f.g.life,nil) same(f.g.alert,nil) same(#f.said,0) same(next(f.marks),nil)
    f.w.options.routines=nil f.run(2) assert(f.g.life,"did not start again")
end)
test("any target can be drawn away, unless this is the one to follow first",function()
    local f=setup() f.run(1) same(f.n.can(f.g,f.w,f.rt),true) f=setup(yes) f.run(1) same(f.n.can(f.g,f.w,f.rt),false) f.g.hunt.tailed=true same(f.n.can(f.g,f.w,f.rt),true)
    f.w.options.routines=false same(f.n.can(f.g,f.w,f.rt),false)
end)
test("asked during a talk, he leaves once it has closed, with one guard",function()
    local f=setup() f.run(1) f.g.hunt.tailed=true f.run(1,{target=true}) same(f.n.lure(f.g,f.w,f.rt),true) f.run(1,{target=true})
    assert(f.tasks.len~="walk","left in the middle of a sentence")
    f.run(1) same(f.tasks.len,"walk") same(f.g.life.lured,true)
    local n=0 for _,h in ipairs({"g1","g2"}) do if f.tasks[h]=="TASK_GO_TO_ENTITY" then n+=1 end end same(n,1)
    same(#f.said,1) same(f.n.can(f.g,f.w,f.rt),false)
end)
test("asked by text he sets off straight away",function() local f=setup() f.run(1) f.g.hunt.tailed=true same(f.n.lure(f.g,f.w,f.rt),true) same(f.g.life.lured,true) end)
