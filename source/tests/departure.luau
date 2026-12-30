-- People you let go really leave: the target heads away from you, the guards
-- go along, and nobody disappears while you are looking.
local Departure=require("../src/departure")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={t=100,seen=true,ents={len={x=2,y=0,z=0},g1={x=5,y=2,z=0},g2={x=4,y=-3,z=0}},tasks={},orders=0,street=true}
    local e=f.ents
    f.rt={me="me",x=0,y=0,z=0}
    f.g={lead="len",actors={{h="len"},{h="g1"},{h="g2"}}}
    f.away=Departure({exists=function(h) return e[h]~=nil end,dead=function(h) return e[h].dead==true end,
        pos=function(h) return e[h].x,e[h].y,e[h].z end,
        street=function(x,y) if f.street then return 0,x,y end end,
        wander=function(h) f.tasks[h]={"wander"} end,
        call=function(n,_,a,b,c,d,s)
            n=n:match("::(.+)")
            if n=="IS_ENTITY_ON_SCREEN" then return f.seen end
            assert(e[a] and not e[a].dead,"task on a body") f.orders+=1
            if n=="TASK_GO_TO_COORD_ANY_MEANS" then f.tasks[a]={"walk",b,c,d,s}
            elseif n=="TASK_GO_TO_ENTITY" then f.tasks[a]={"follow",b}
            else error("unknown "..n) end
        end})
    -- walk: metres a second for whoever has an order to go somewhere.
    function f.run(s,walk) local done for _=1,s*4 do
        f.t+=.25
        local lead=e.len
        for h,p in pairs(e) do
            local k=f.tasks[h] local to=k and (if k[1]=="walk" then {x=k[2],y=k[3]} elseif k[1]=="follow" then lead else nil)
            if to and not p.dead then
                local dx,dy=to.x-p.x,to.y-p.y local d=math.sqrt(dx*dx+dy*dy)
                if d>1.5 then p.x+=dx/d*(walk or 1.5)/4 p.y+=dy/d*(walk or 1.5)/4 end
            end
        end
        done=f.away.tick(f.g,f.rt,f.t) if done then return true end
    end return false end
    return f
end
test("the target walks away from you and the guards go along",function()
    local f=setup() f.away.start(f.g,f.rt,f.t)
    same(f.tasks.len[1],"walk") assert(f.tasks.len[2]>80,"not away from you") same(f.tasks.len[5],1)
    same(f.tasks.g1[1],"follow") same(f.tasks.g1[2],"len") same(f.tasks.g2[1],"follow")
end)
test("nobody disappears in front of you, and everybody does once out of sight",function()
    local f=setup() f.away.start(f.g,f.rt,f.t)
    same(f.run(20),false) f.seen=false same(f.run(1),false) same(f.run(15),true)
end)
test("far enough away they are gone even if you watch",function()
    local f=setup() f.away.start(f.g,f.rt,f.t) f.rt.x=-60 same(f.run(60),true)
end)
test("someone who can't get anywhere strolls instead, and goes when you look away",function()
    local f=setup() f.away.start(f.g,f.rt,f.t) f.rt.x=-12
    f.run(10,0) same(f.tasks.len[1],"wander") same(f.tasks.g1[1],"wander")
    same(f.run(5,0),false) f.seen=false same(f.run(1,0),true)
end)
test("with no street nearby they still get an order",function()
    local f=setup() f.street=false f.away.start(f.g,f.rt,f.t) same(f.tasks.len[1],"wander")
end)
test("a fight stops the leaving and nobody vanishes from it",function()
    local f=setup() f.away.start(f.g,f.rt,f.t) local n=f.orders
    f.g.alert=true f.seen=false same(f.run(40,1),false) same(f.orders,n)
end)
test("bodies are left alone",function()
    local f=setup() f.ents.g1.dead=true f.away.start(f.g,f.rt,f.t) same(f.tasks.g1,nil) f.ents.len.dead=true f.run(12)
end)
test("orders are not repeated every moment",function()
    local f=setup() f.away.start(f.g,f.rt,f.t) f.run(20) assert(f.orders<=6,f.orders)
end)
