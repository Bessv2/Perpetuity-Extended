-- Moving around the Runs tab and what each press does.
local C=require("../src/catalog")
local Venues=require("../src/venues")
local Runs=require("../src/runs")
local Menu=require("../src/runsmenu")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local GROW for i,s in ipairs(C.sites) do if s.label=="Industrial Weed Grow" then GROW=i end end
local function setup(mine)
    local f={routes=0,saves=0,on=true}
    local w={t=100,rng=7,pending=0,bases={},crew={{uid=4,name="Tariq"}},options={}}
    for i,s in ipairs(C.sites) do w.bases[i]={owner=s.owner,head={uid=i,name="B"}} end
    if mine~=false then w.bases[GROW].owner="Crew" end
    f.rt={x=0,y=0,z=0,me="me"} f.w=w f.ui={open=true,tab=2,tabs=false}
    f.runs=Runs({sites=C.sites,places=Venues,player="Crew",groups=C.groups,on=function() return f.on end,say=function() end,name=function(p) return p.name end})
    f.menu=Menu({runs=f.runs,field={route=function() f.routes+=1 end},groups=C.groups,save=function() f.saves+=1 end,on=function() return f.on end,name=function(p) return p.name end,dollars=function(n) return "$"..n end})
    f.runs.tick(w,1,f.rt) if mine~=false then w.runs.stock.weed=20 end
    function f.press(k) f.menu.input(f.ui,w,f.rt,if k=="left" then -1 elseif k=="right" then 1 else 0,if k=="up" then -1 elseif k=="down" then 1 else 0,k=="enter") end
    function f.view() local v={tab=2,tabs=f.ui.tabs} f.menu.view(v,f.ui,w,f.rt) return v,v.runs end
    return f,w,f.ui
end
test("pick a product, a buyer, then drive it",function()
    local f,w,ui=setup() local v,r=f.view() same(r.rows[1].name,"Weed") same(#r.buyers,3) same(r.pane,"product") assert(r.steps[1]:find("20 bags",1,true)) same(v.primary,"Choose buyer")
    f.press("enter") _,r=f.view() same(r.pane,"buyer") f.press("down") f.press("enter") v,r=f.view() same(r.pane,"act") same(r.buyer,2) same(v.primary,"Drive it myself")
    f.press("enter") assert(w.runs.active) same(w.runs.active.to,r.buyers[2].label) same(ui.open,false) same(f.routes,1) assert(f.saves>0)
end)
test("send crew from the same place",function()
    local f,w,ui=setup() f.press("enter") f.press("enter") f.press("right") local v,r=f.view() same(v.primary,"Send my crew") assert(r.crewText:find("Tariq",1,true) and r.crewText:find("%",1,true))
    f.press("enter") same(#w.runs.crew,1) same(ui.open,true) _,r=f.view() same(#r.working,1) same(r.pane,"product") same(w.runs.stock.weed,0)
end)
test("nothing to sell yet explains itself and goes nowhere",function()
    local f,w=setup() w.runs.stock.weed=0 f.press("enter") local v,r=f.view() same(r.pane,"product") assert(v.primary==nil and #r.note>0)
    f.press("down") _,r=f.view() same(r.sel,2) assert(r.note:find("Trap House",1,true) or r.note:find("site",1,true)) f.press("enter") _,r=f.view() same(r.pane,"product")
end)
test("without a site the supplier is the way in",function()
    local f,w,ui=setup(false) local _,r=f.view() same(r.rows[4].name,"John's supplier") same(r.sel,4)
    f.press("enter") f.press("enter") _,r=f.view() same(r.pane,"act") assert(not r.crewText) assert(r.steps[4]:find("$"..(r.buyers[1].pay-300).." goes",1,true),r.steps[4]) same(f.view().nav,nil) f.press("enter") assert(w.runs.active.loan) same(ui.open,false)
end)
test("a run underway shows where it goes, and calling it off after pickup asks twice",function()
    local f,w,ui=setup() f.runs.start(w,"weed",1) local v,r=f.view() assert(r.active) same(v.primary,"Set route")
    f.press("right") v=f.view() same(v.primary,"Call it off") f.press("enter") same(w.runs.active,nil) same(w.runs.stock.weed,20)
    f.runs.start(w,"weed",1) f.runs.loaded(w) f.press("right") f.press("enter") assert(w.runs.active) v=f.view() same(v.primary,"Confirm") f.press("enter") same(w.runs.active,nil)
    f.runs.start(w,"weed",1) w.runs.stock.weed=20 f.view()
end)
test("a shipment can be chosen and routed to",function()
    local f,w,ui=setup() w.runs.tip={at=Venues[2].label,owner="S4S",kind="goods",n=12,ends=w.t+600} local _,r=f.view() same(r.rows[4].name,"Shipment")
    for _=1,3 do f.press("down") end f.press("enter") local v=f.view() same(v.primary,"Set route") f.press("enter") same(f.routes,1) same(ui.open,false)
end)
test("back steps out one level at a time, up stays on the page",function()
    local f,w,ui=setup() f.press("enter") f.press("enter") same(f.menu.back(ui),true) same(select(2,f.view()).pane,"buyer") same(f.menu.back(ui),true) same(f.menu.back(ui),false) f.press("up") same(select(2,f.view()).sel,1) same(ui.tabs,false)
end)
test("the switch and a list that shrinks are both safe",function()
    local f,w,ui=setup() w.runs.tip={at=Venues[2].label,owner="S4S",kind="goods",n=12,ends=w.t+600} for _=1,5 do f.press("down") end f.press("enter") w.runs.tip=nil local v,r=f.view() same(r.sel,3) same(r.pane,"product")
    f.on=false v,r=f.view() assert(r.off) f.press("enter") same(w.runs.active,nil)
end)
test("every button says what it does, and why when it can't",function()
    local f,w,ui=setup() f.press("enter") f.press("enter") local _,r=f.view()
    same(#r.strip,4) same(#r.tell,2) assert(r.tell[1]:find("$",1,true) and r.tell[2]:find("Tariq",1,true),r.tell[2]) assert(not r.why[2])
    for _,s in ipairs(r.strip) do assert(#s[1]<=19 and #s[2]<=44,s[1].." / "..s[2]) end
    for _,b in ipairs(r.buyers) do assert(#b.note>0 and #b.note<=60,b.note) end
    w.crew={} _,r=f.view() same(r.why[2],"Hire someone in Crew first.")
    f.runs.start(w,"weed",1) _,r=f.view() same(#r.tell,2) assert(r.tell[2]:find("free",1,true)) f.runs.loaded(w) _,r=f.view() assert(r.tell[2]:find("lose",1,true))
end)
test("left from the products stays on the page",function()
    local f,w,ui=setup() f.press("left") same(ui.tabs,false) same(select(2,f.view()).pane,"product")
end)
test("the supplier sends you to the buyer you picked",function()
    local f,w=setup(false) f.press("enter") f.press("down") local _,r=f.view() same(r.buyer,2) local want=r.buyers[2].label
    f.press("enter") f.press("enter") same(w.runs.active.to,want)
end)
test("on the road shows the drive, or says nobody is out",function()
    local f,w,ui=setup() ui.road=true local v,r=f.view() assert(r.road and not r.active and #r.note>0 and not v.primary) f.press("enter") same(w.runs.active,nil)
    f.runs.start(w,"weed",1) v,r=f.view() assert(r.active) same(v.primary,"Set route")
    ui.road=false v,r=f.view() assert(#r.rows>0 and #r.buyers>0,"the products vanished during a run")
end)
test("another run waits until this one ends",function()
    local f,w,ui=setup() f.runs.start(w,"weed",1) w.runs.stock.pills=20 ui.road=false local to=w.runs.active.to
    f.press("enter") f.press("enter") f.press("enter") same(w.runs.active.to,to) same(w.runs.active.kind,"weed")
end)
