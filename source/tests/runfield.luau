-- Runs in a small made-up world: cars, rivals, police and the hand over.
local C=require("../src/catalog")
local Venues=require("../src/venues")
local Runs=require("../src/runs")
local Field=require("../src/runfield")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local GROW for i,s in ipairs(C.sites) do if s.label=="Industrial Weed Grow" then GROW=i end end
local function setup(mine)
    local f={ents={},notes={},stars=0,combat={},hard={},made=0,saves=0,routes=0}
    local w={t=100,rng=7,pending=0,bases={},crew={},feed={},options={}}
    for i,s in ipairs(C.sites) do w.bases[i]={owner=s.owner,head={uid=i,name="B"}} end
    if mine~=false then w.bases[GROW].owner="Crew" end
    f.on=true
    f.runs=Runs({sites=C.sites,places=Venues,player="Crew",groups=C.groups,on=function() return f.on end,say=function(_,who,text) table.insert(f.notes,who.." / "..text) end,name=function(p) return p.name end})
    f.rt={me="me",x=0,y=0,z=0} f.w=w f.ui={open=false}
    local e=f.ents
    e.me={x=0,y=0,z=0,speed=0} 
    function f.car(id) e[id]=e[id] or {x=f.rt.x,y=f.rt.y,z=0,speed=0} f.rt.car=id end
    function f.go(p) f.rt.x,f.rt.y,f.rt.z=p.x,p.y,p.z or 0 if f.rt.car then e[f.rt.car].x,e[f.rt.car].y=p.x,p.y end end
    local D={} D.__index=D
    function D:spawn_async(q,fn) self.q={q,fn} end
    function D:tick() if self.q then local q,fn=table.unpack(self.q) self.q=nil q.async_candidates(q.x,q.y,q.z,2.5) f.made+=1 local h="npc"..f.made e[h]={x=q.x,y=q.y,z=q.z,model=q.model,npc=true} fn(h) end end
    function D:cleanup() self.q=nil end function D:untrack() end function D:delete(h) e[h]=nil end
    local call=function(n,_,h,x)
        n=n:match("::(.+)")
        if n=="GET_PLAYER_WANTED_LEVEL" then return f.stars elseif n=="SET_PLAYER_WANTED_LEVEL" then f.stars=x
        elseif n=="GET_ENTITY_SPEED" then return e[h].speed elseif n=="IS_PED_SHOOTING" then return false
        elseif n=="IS_PED_INCAPACITATED" then return e[h].down==true elseif n=="HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return f.los~=false
        elseif n=="IS_POINT_ON_ROAD" then return f.road==true elseif n=="GET_ENTITY_MODEL" then return e[h].model elseif n=="IS_PED_A_PLAYER" then return h=="me"
        elseif n=="IS_PED_IN_COMBAT" then return f.combat[h]~=nil else error("unknown "..n) end
    end
    f.field=Field({runs=f.runs,groups=C.groups,NPC={Director={new=function() return setmetatable({},D) end}},call=call,exists=function(h) return e[h]~=nil end,
        dead=function(h) return e[h].dead==true end,pos=function(h) return e[h].x,e[h].y,e[h].z end,hit=function() return false end,
        walkable=function(x,y,z) return {x=x,y=y,z=z} end,engage=function(a) f.combat[a.h]=true end,harden=function(a,_,_,s) table.insert(f.hard,s) end,
        notify=function(t,b,_,pay) table.insert(f.notes,t.." / "..b..(if pay then " / "..pay else "")) end,log=function() end,save=function() f.saves+=1 end,
        nearby=function(x,y,z,r) local t={} for h,p in pairs(e) do if (p.npc or p.stranger) and (p.x-x)^2+(p.y-y)^2<r*r then table.insert(t,h) end end return t end,on=function() return f.on end,mark=function(_,x) f.mark=x and x.title end,navigate=function() f.routes+=1 return true end,dollars=function(n) return "$"..n end})
    function f.run(s) for _=1,math.ceil(s*10) do w.t+=.1 f.runs.tick(w,.1,f.rt) f.field.tick(w,f.rt,f.ui,.1) end end
    function f.last() return f.notes[#f.notes] end
    f.run(.1)
    function f.begin(ambush,heat) w.runs.stock.weed=20 w.runs.heat=heat or 0 local a=assert(f.runs.start(w,"weed",1)) a.ambush=ambush==true return a end
    function f.npcs() local n={} for h,x in pairs(e) do if x.npc then table.insert(n,h) end end return n end
    return f,w
end
local function loaded(ambush,heat) local f,w=setup() local a=f.begin(ambush,heat) f.car("car") f.go(a) f.run(3) assert(a.stage=="deliver") return f,w,a,f.runs.spot(a.to) end

test("pick up by stopping at the site in any car, then deliver the same way",function()
    local f,w=setup() local a=f.begin() f.run(1) same(f.mark,"Pick up - Industrial Weed Grow") same(f.routes,1)
    f.go(a) f.run(3) same(a.stage,"collect") f.car("car") f.ents.car.speed=20 f.run(3) same(a.stage,"collect")
    f.ents.car.speed=0 f.run(1) same(a.stage,"collect") f.run(2) same(a.stage,"deliver") same(f.mark,"Deliver - "..a.to) same(f.routes,2)
    f.go(f.runs.spot(a.to)) f.run(3) same(w.runs.active,nil) same(w.pending,a.pay) same(f.mark,nil) assert(f.last():find("Delivered",1,true))
end)
test("no hand over with the police after you",function()
    local f,w,a,b=loaded() f.stars=1 f.go(b) f.run(5) same(w.pending,0) same(f.field.hint(),"Lose the police before you hand over.") f.stars=0 f.run(3) assert(w.pending>0)
end)
test("the load stays in the car you left, and moves if you swap beside it",function()
    local f,w,a,b=loaded() f.rt.car=nil f.rt.x,f.rt.y=b.x,b.y f.run(4) same(w.pending,0) assert(f.field.hint():find("Go back to your car",1,true))
    f.car("other") f.run(4) same(w.pending,0) assert(f.field.hint():find("Go back",1,true))
    f.ents.car.x,f.ents.car.y=b.x+5,b.y f.run(4) assert(w.pending>0)
end)
test("a destroyed car loses the load once",function()
    local f,w,a=loaded() f.run(1) f.ents.car.dead=true f.run(2) same(w.runs.active,nil) same(w.pending,0) assert(f.last():find("The car was destroyed",1,true)) same(w.runs.stock.weed,0)
end)
test("a car the game clears away does not cost you the load",function()
    local f,w,a,b=loaded() f.rt.car=nil f.go({x=a.x+500,y=a.y}) f.ents.car=nil f.run(2) assert(w.runs.active) f.car("new") f.go(b) f.run(4) assert(w.pending>0)
end)
test("dying loses the load, dying before pickup does not",function()
    local f,w=loaded() f.field.died(w) same(w.runs.active,nil) same(w.pending,0)
    f,w=setup() f.begin() f.field.died(w) same(w.runs.stock.weed,20)
end)
test("an ambush gathers one at a time, one leader is tougher, and holds up the hand over",function()
    local f,w,a,b=loaded(true) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(.5) assert(#f.npcs()<=1) f.run(8)
    local n=#f.npcs() assert(n>=2 and n<=4,n) same(#f.hard,1) same(f.hard[1],"Boss")
    f.go(b) f.run(5) same(w.pending,0) assert(next(f.combat)) assert(f.field.hint():find("ambush",1,true))
    for _,h in ipairs(f.npcs()) do f.ents[h].dead=true end f.run(4) assert(w.pending>0)
end)
test("nobody new appears once the fight has started or while you are wanted",function()
    local f,w,a,b=loaded(true) f.stars=2 f.go({x=b.x+120,y=b.y,z=b.z}) f.run(5) same(#f.npcs(),0) f.stars=0 f.run(1) local n=#f.npcs() assert(n>=1)
    f.go(b) f.run(6) assert(#f.npcs()<=n+1)
end)
test("ambushers go when you leave the area",function()
    local f,w,a,b=loaded(true) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(6) f.go({x=b.x+900,y=b.y}) f.run(1) same(#f.npcs(),0) assert(w.runs.active)
end)
test("heat brings police once, never on a cool run",function()
    local f,w=loaded() f.run(60) same(f.stars,0)
    local seen=0 for i=1,12 do local g=loaded(false,95) g.w.t+=i*3.7 g.run(40) assert(g.stars<=2) if g.stars>0 then seen+=1 g.stars=0 g.run(60) same(g.stars,0) end end assert(seen>0 and seen<12,seen)
end)
test("stop a shipment, take the load and sell it",function()
    local f,w=setup(false) w.runs.tipAt=w.t f.run(1) local t=assert(w.runs.tip) assert(f.mark:find("Shipment",1,true)) same(f.routes,0)
    local p=f.runs.spot(t.at) f.go({x=p.x+100,y=p.y,z=p.z}) f.run(8) assert(#f.npcs()>=3) f.go(p) f.run(2) assert(w.runs.tip)
    for _,h in ipairs(f.npcs()) do f.ents[h].dead=true end f.run(1) local a=assert(w.runs.active) assert(a.stolen) same(w.runs.tip,nil)
    a.ambush=false f.car("van") f.go(f.runs.spot(a.to)) f.run(4) same(w.pending,a.pay)
end)
test("switched off, nobody and nothing is left in the world",function()
    local f,w,a,b=loaded(true) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(6) f.on=false f.run(1) same(#f.npcs(),0) same(f.mark,nil) assert(w.runs.active)
end)
test("a reset cleans up and the run carries on",function()
    local f,w,a,b=loaded(true) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(6) f.field.reset() same(#f.npcs(),0) a.ambush=false f.run(1) same(f.mark,"Deliver - "..a.to) f.go(b) f.run(4) assert(w.pending>0)
end)
test("the screen shows the next step and heat",function()
    local f,w,a=loaded(false,70) local v={} f.field.tick(w,f.rt,f.ui,.1) f.field.view(v,w) same(v.run.title,a.to) assert(#v.run.text<=44) same(v.heat.of,5) assert(v.heat.level>=3)
    f.on=false v={} f.field.view(v,w) same(next(v),nil)
end)
test("rivals never appear on a road or take over someone who was already there",function()
    local f,w,a,b=loaded(true) f.road=true f.go({x=b.x+120,y=b.y,z=b.z}) f.run(6) same(#f.npcs(),0) f.road=false f.run(1) assert(#f.npcs()>=0)
    f,w,a,b=loaded(true) for i=0,40 do f.ents["walker"..i]={x=b.x+math.cos(i)*(18+i%24),y=b.y+math.sin(i)*(18+i%24),z=0,model="walker",stranger=true} end
    f.go({x=b.x+120,y=b.y,z=b.z}) f.run(8) for h in pairs(f.combat) do assert(not h:find("walker")) end
end)
test("ambushers you can't see from the car still get the fight going",function()
    local f,w,a,b=loaded(true) f.los=false f.go({x=b.x+120,y=b.y,z=b.z}) f.run(8) assert(#f.npcs()>=2) same(next(f.combat),nil)
    f.go(b) f.run(4) assert(next(f.combat),"parked on the spot and nobody moved")
    for _,h in ipairs(f.npcs()) do f.ents[h].dead=true end f.run(4) assert(w.pending>0)
    -- Not quite on the spot, but close enough to hand over.
    f,w,a,b=loaded(true) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(8) f.go({x=b.x+16,y=b.y,z=b.z}) f.run(5) assert(next(f.combat) or w.pending>0)
end)
test("ambushers you beat stay beaten",function()
    local f,w,a,b=loaded(true) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(8) assert(#f.npcs()>0) f.go(b) f.run(1)
    for _,h in ipairs(f.npcs()) do f.ents[h].dead=true end f.stars=1 f.run(4) same(w.pending,0)
    f.go({x=b.x+900,y=b.y,z=b.z}) f.run(3) f.stars=0 f.run(1) f.go({x=b.x+120,y=b.y,z=b.z}) f.run(8) same(#f.npcs(),0) f.go(b) f.run(4) assert(w.pending>0)
end)
test("dying on the way to the pickup keeps the run and the supplier",function()
    local f,w=setup(false) assert(f.runs.borrow(w,1,f.rt)) f.run(1) f.field.died(w) assert(w.runs.active)
    f,w=loaded() f.on=false f.run(1) f.field.died(w) assert(w.runs.active,"switched off, everything waits")
end)
test("a marker the game drops is asked for again",function()
    local f,w=setup() f.begin() f.run(1) same(f.mark,"Pick up - Industrial Weed Grow") f.mark=nil f.run(1) same(f.mark,"Pick up - Industrial Weed Grow")
end)
