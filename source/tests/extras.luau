-- Extended's everyday help: routes, job summaries, on-screen status and checks.
local Extras=require("../src/extras")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b).."\n     got "..tostring(a),2) end end
local function setup()
    local f={notes={},routes={},hp=200,max=400,store={},route=true}
    f.job={uid=7,name="Len Massey",fee=1250,reward=300,active=false,bonuses={"quiet","clean"},flags={quiet=true,clean=true},
        hunt={label="Rusty Anchor",x=0,y=0,radius=140,found=false}}
    f.w={t=100,world=5000,job=f.job,options={searchTips=true,alerts=true,receipts=true},bases={}}
    f.rt={x=0,y=0,z=0,actors={}}
    f.ui={open=false}
    f.e=Extras({
        store={get=function(k) return f.store[k] end,set=function(k,v) f.store[k]=v return true end},
        dollars=function(n) return "$"..n end,step=function() return "go","Go there." end,
        call=function(name) if name=="ENTITY::GET_ENTITY_HEALTH" then return f.hp end return f.max end,
        dead=function() return f.down end,exists=function(h) return h~=nil end,
        lead=function() return f.lead end,sites={{label="Fishing Shacks",x=300,y=0,z=0}},exitRange=185,player="Crew",
        notify=function(...) table.insert(f.notes,{...}) end,
        navigate=function(_,j) if f.route then table.insert(f.routes,j) return true end return false,"not yet" end,
        stats=function() return f.stats end,version=function() return f.version end,
    })
    function f.run(n) for _=1,n or 1 do f.w.t+=.1 f.e.tick(f.w,f.rt,f.ui) end end
    f.run()
    return f
end
test("taking a job sets the route once",function()
    local f=setup() same(#f.routes,0)
    f.job.active=true f.run(20) same(#f.routes,1) same(f.routes[1],f.job)
end)
test("the route waits until the map is ready, then gives up quietly",function()
    local f=setup() f.route=false f.job.active=true f.run(10) f.route=true f.run(10) same(#f.routes,1)
    f=setup() f.route=false f.job.active=true f.run(120) f.route=true f.run(20) same(#f.routes,0) same(#f.notes,0)
end)
test("the route switch is respected and loading a save never sets one",function()
    local f=setup() f.w.options.route=false f.job.active=true f.run(20) same(#f.routes,0)
    f=setup() f.e.reset() f.job.active=true f.run(20) same(#f.routes,0)
end)
test("after dying on a job the route comes back",function()
    local f=setup() f.job.active=true f.run(20) f.e.died(f.w) f.run(20) same(#f.routes,2)
    same(f.notes[1][1],"Still on the job")
    f=setup() f.e.died(f.w) f.run(20) same(#f.routes,0)
end)
local function finish(f,flags)
    f.job.active=true f.run()
    local n=1250
    for _,k in ipairs(f.job.bonuses) do if flags[k] then n+=300 end end
    f.w.reply={uid=7,amount=n,name="Len Massey",base=1250,reward=300,bonuses=f.job.bonuses,flags=flags}
    f.w.job=nil f.run()
end
test("the summary says what paid and why a bonus was lost",function()
    local f=setup() finish(f,{quiet=true,clean=false})
    same(#f.notes,1) same(f.notes[1][1],"Len Massey is done") same(f.notes[1][2],"Fee $1250. Unseen +$300. Missed $300: someone else got hurt.") same(f.notes[1][5],"$1550 at 9 AM")
    f=setup() finish(f,{quiet=true,clean=true}) same(f.notes[1][2],"Fee $1250. Unseen +$300. Nobody else hurt +$300.")
    f=setup() f.w.options.summary=false finish(f,{}) same(#f.notes,0)
end)
test("every bonus has words for both outcomes",function()
    for _,k in ipairs({"quiet","clean","cold","fast","solo","identify","study","public"}) do
        local f=setup() f.job.bonuses={k} finish(f,{[k]=true}) assert(f.notes[1][2]:find("+$300",1,true))
        f=setup() f.job.bonuses={k} finish(f,{}) assert(f.notes[1][2]:find("Missed $300: %l"),f.notes[1][2])
    end
end)
test("target health shows once hurt and goes when they die",function()
    local f=setup() f.job.active=true f.lead="h" f.job.hunt.found=true f.hp=400 f.run()
    same(f.e.hud.boss,nil) f.hp=100 f.run() same(f.e.hud.boss.health,.25) same(f.e.hud.boss.name,"Len Massey")
    f.down=true f.run() same(f.e.hud.boss,nil)
end)
test("a deposit shows for a few seconds, never on load",function()
    local f=setup() f.w.receipt={amount=500,at=1} f.e.reset() f.run() same(f.e.hud.credit,nil)
    f.w.receipt={amount=900,at=2} f.run() same(f.e.hud.credit.amount,"+$900") f.run(100) same(f.e.hud.credit,nil)
end)
test("claims and wars say what is left to do",function()
    local f=setup() f.rt.x=200 f.w.claim={site=1} f.run() same(f.e.hud.takeover.text,"Fishing Shacks   /   85 m to clear")
    f.w.claim=nil f.w.war={site=1,ends=f.w.t+100} f.w.bases[1]={owner="M7"} f.run() same(f.e.hud.takeover.time,"1:39")
    f.rt.x=5000 f.run() same(f.e.hud.takeover,nil) f.w.bases[1].owner="Crew" f.run() assert(f.e.hud.takeover)
end)
test("nothing is prepared while the menu is open",function()
    local f=setup() f.job.active=true f.run() assert(f.e.hud.step) f.ui.open=true f.run() same(f.e.hud.step,nil)
end)
test("the checks cope with a VISE that reports nothing",function()
    local f=setup() local rows=f.e.checks({key="F3",pad="Down",padText="RS + D-pad Down"})
    local by={} for _,r in ipairs(rows) do by[r.id]=r assert(r.name and r.value and r.about) end
    same(by.vise.value,"Unknown") same(by.key.good,false) same(by.pad.good,false)
    f.version={version="1.2.0"} f.stats={scripts={{name="PerpetuityExtended.luau",max_ms=1700},{name="real_apps.luau",max_ms=2}}}
    f.e.forget() rows=f.e.checks({key="Page Down",pad="Up",padText="RS + D-pad Up"})
    for _,r in ipairs(rows) do by[r.id]=r end
    same(by.vise.good,true) same(by.key.good,true) same(by.pad.good,true) same(by.pause.value,"1.70 s") same(by.pause.good,false) same(by.others.value,"1")
    f.version={version="0.9.6"} f.e.forget() for _,r in ipairs(f.e.checks({key="F1",pad="Up",padText=""})) do by[r.id]=r end same(by.vise.good,false)
end)
test("a full store explains the refused save instead of sending you to setup",function()
    local f=setup() local function row(used) for _,r in ipairs(f.e.checks({key="F1",pad="Up",padText="",stuck=true,used=used})) do if r.about:find("refused",1,true) or r.about:find("space VISE allows",1,true) then return r.about end end end
    assert(row(40000):find("setup",1,true)) assert(row(950000):find("tries again",1,true))
end)
test("the size on screen is counted at most every 30 seconds",function()
    local f=setup() local n=0 local store={keys=function() n+=1 return {"a"} end,get=function() return "hello" end}
    local first=f.e.used(store,10) assert(first>5) f.e.used(store,39) same(n,1) f.e.used(store,41) same(n,2)
    same(Extras.size(store),first) same(Extras.size({keys=function() error("closed") end}),nil)
end)
