-- Targets with a life: they take a seat, move between a few stops, and their
-- guards spread out. A failed order always ends in strolling, never in a statue.
local Routine=require("../src/routine")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={t=100,seats=true,street=true,sitting={},tasks={},orders=0,ents={len={x=0,y=0,z=0},g1={x=5,y=2,z=0},g2={x=4,y=-3,z=0}}}
    local e=f.ents
    f.rt={me="me",x=0,y=-40,z=0}
    f.g={lead="len",anchor={x=0,y=0,z=0},hunt={x=0,y=0,z=0,radius=140,seed=77,found=false},ready=true,
        actors={{h="len",slot=0,p=e.len},{h="g1",slot=1,p={x=5,y=2,z=0}},{h="g2",slot=2,p={x=4,y=-3,z=0}}}}
    f.life=Routine({exists=function(h) return e[h]~=nil end,dead=function(h) return e[h].dead==true end,
        pos=function(h) return e[h].x,e[h].y,e[h].z end,
        street=function(x,y) if f.street then return f.level or 0,x,y end end,
        -- Strolling around a spot is the only walking order: it never takes a car.
        wander=function(h,w)
            f.orders+=1
            if w and (w.x-e[h].x)^2+(w.y-e[h].y)^2>3^2 then assert(w.radius<=2 and w.keep_blocking,"loose walk") f.tasks[h]={"walk",w.x,w.y}
            else f.tasks[h]={"wander"} end
        end,
        pose=function(h,name) f.tasks[h]={"pose",name} f.orders+=1 return true end,
        call=function(n,sig,a,b,c,d,r)
            n=n:match("::(.+)")
            if n=="IS_PED_USING_ANY_SCENARIO" then same(sig,"h,b->b") return f.sitting[a]==true end
            assert(e[a] and not e[a].dead,"task on a body") f.orders+=1 f.sitting[a]=nil
            if n=="TASK_USE_NEAREST_SCENARIO_TO_COORD" then same(sig,"h,v3,f32,i32,b,b,b,b->") f.tasks[a]={"seat",b,c,d,r} if f.seats then f.sitting[a]=true end
            elseif n=="TASK_GO_TO_ENTITY" then f.tasks[a]={"follow",b}
            else error("unknown "..n) end
        end})
    function f.run(s,speed) for _=1,s*4 do
        f.t+=.25
        for h,p in pairs(e) do
            local k=f.tasks[h] local to=k and (if k[1]=="walk" then {x=k[2],y=k[3]} elseif k[1]=="follow" then e.len else nil)
            if to and not p.dead then
                local dx,dy=to.x-p.x,to.y-p.y local d=math.sqrt(dx*dx+dy*dy)
                if d>1.5 then p.x+=dx/d*(speed or 1.5)/4 p.y+=dy/d*(speed or 1.5)/4 end
            end
        end
        f.life.tick(f.g,f.rt,f.t)
    end end
    return f
end
test("he takes the nearest seat and stays there until you find him",function()
    local f=setup() f.run(1) same(f.tasks.len[1],"seat") assert(f.tasks.len[5]<=12)
    f.run(300) same(f.tasks.len[1],"seat") same(f.g.life.stop,1)
end)
test("without a seat he stands busy instead",function()
    local f=setup() f.seats=false f.run(14) same(f.tasks.len[1],"pose")
end)
test("his guards spread out and keep watch",function()
    local f=setup() f.run(2) same(f.tasks.g1[1],"pose") same(f.tasks.g2[1],"pose")
end)
test("once found he moves between stops inside the search area, and the guards go along",function()
    local f=setup() f.run(2) f.g.hunt.found=true
    local seen,far={},0
    for _=1,300 do f.run(1) seen[f.g.life.stop]=true far=math.max(far,math.sqrt(f.ents.len.x^2+f.ents.len.y^2))
        if f.tasks.len[1]=="walk" and f.g.life.walking then same(f.tasks.g1[1],"follow") end end
    assert(seen[1] and seen[2] and seen[3],"never made his rounds") assert(far>15 and far<110,far)
    assert(f.g.life.visits>=3,f.g.life.visits)
end)
test("a blocked way sends him back to strolling, and he tries again later",function()
    local f=setup() f.run(2) f.g.hunt.found=true f.run(60,0) assert(f.tasks.len[1]~="walk",f.tasks.len[1])
    f.run(200) assert(f.g.life.visits>=1)
end)
test("no street, a cliff or a roof between the stops means he stays put",function()
    for _,k in ipairs({"street","level"}) do local f=setup() if k=="street" then f.street=false else f.level=9 end
        f.g.hunt.found=true f.run(200) assert(math.abs(f.ents.len.x)<2 and math.abs(f.ents.len.y)<2,k) end
end)
test("indoors he never walks out through the walls",function()
    local f=setup() f.g.anchor.interior=27 f.g.hunt.found=true f.run(200) assert(math.abs(f.ents.len.x)<2)
end)
test("a talk holds him, and letting go puts him back",function()
    local f=setup() f.g.hunt.found=true f.run(2) f.g.held=true local n=f.orders f.run(120) same(f.orders,n)
    f.g.held=nil f.g.resume=true f.run(2) assert(f.orders>n)
end)
test("a fight, a release or the off switch ends the routine at once",function()
    for _,k in ipairs({"alert","released","ended"}) do local f=setup() f.g.hunt.found=true f.run(2) f.g[k]=true local n=f.orders f.run(120) same(f.orders,n) end
    local f=setup() f.run(2) f.life.stop(f.g) same(f.tasks.len[1],"wander") same(f.tasks.g1[1],"wander") same(f.g.life,nil)
end)
test("bodies are left alone and orders stay few",function()
    local f=setup() f.g.hunt.found=true f.ents.g1.dead=true f.run(600) assert(f.orders<140,f.orders)
end)
test("being led somewhere quiet takes one guard and leaves the rest",function()
    local f=setup() f.g.hunt.found=true f.run(2)
    same(f.life.lure(f.g,f.rt,f.t),true) f.run(3)
    same(f.tasks.len[1],"walk")
    local along=0 for _,h in ipairs({"g1","g2"}) do if f.tasks[h][1]=="follow" then along+=1 end end same(along,1)
    f.run(60) same(f.g.life.quiet,true) local x=f.ents.len.x f.run(60) assert(math.abs(f.ents.len.x-x)<2,"left too early")
    f.run(150) same(f.g.life.quiet,nil)
end)
test("if they trust you nobody comes along",function()
    local f=setup() f.g.hunt.found=true f.run(2) f.life.lure(f.g,f.rt,f.t,true) f.run(3)
    assert(f.tasks.g1[1]~="follow" and f.tasks.g2[1]~="follow")
end)
test("nowhere quiet to go is said, not faked",function()
    local f=setup() f.street=false f.g.hunt.found=true f.run(2) same(f.life.lure(f.g,f.rt,f.t),false)
end)
test("found after a long sit, he takes his time before he gets up",function()
    for _,s in ipairs({5,60,180}) do
        local f=setup() f.run(s) f.g.hunt.found=true f.run(10) same(f.tasks.len[1],"seat") f.run(60) assert(f.g.life.visits>0,"he never got up")
    end
end)
test("a street that is still loading is looked for again",function()
    local f=setup() f.street=false f.g.hunt.found=true f.run(60) same(f.g.life.stays,true) assert(f.tasks.len[1]~="walk")
    f.street=true f.run(60) same(f.g.life.stays,nil) assert(f.g.life.visits>0)
end)
