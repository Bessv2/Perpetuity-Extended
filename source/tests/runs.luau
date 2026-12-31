-- The rules of drug and contraband runs, without the game.
local C=require("../src/catalog")
local Venues=require("../src/venues")
local Runs=require("../src/runs")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function index(label) for i,s in ipairs(C.sites) do if s.label==label then return i end end error(label) end
local GROW,LAB,YARD,STASH,DOCK=index("Industrial Weed Grow"),index("Ocean Beach Lab"),index("Saber Shipping Yard"),index("Stash House"),index("Fishing Shacks")
local function setup(...)
    local f={news={}}
    local w={t=100,rng=7,pending=0,bases={},crew={},feed={},options={}}
    for i,s in ipairs(C.sites) do w.bases[i]={owner=s.owner,head={uid=i,name="Boss "..i}} end
    for _,i in ipairs({...}) do w.bases[i].owner="Crew" end
    f.on=true
    f.r=Runs({sites=C.sites,places=Venues,player="Crew",groups=C.groups,on=function() return f.on end,say=function(_,who,text) table.insert(f.news,who..": "..text) end,
        name=function(p) return p.name end})
    f.w=w
    f.rt={x=0,y=0,z=0}
    function f.run(seconds,step) step=step or 1 for _=1,seconds/step do w.t+=step f.r.tick(w,step,f.rt) end end
    f.run(1)
    return f,f.r,w
end
local function stocked(...)
    local f,r,w=setup(...)
    for _,k in ipairs({"weed","pills","goods"}) do if r.source(w,k) then w.runs.stock[k]=20 end end
    return f,r,w
end

test("a new or old campaign starts with nothing and no heat",function()
    local _,r,w=setup()
    same(w.runs.heat,0) for _,x in ipairs(r.lines(w)) do same(x.have,0) end
    same(r.product(w),nil)
end)
test("sites make what they are known for",function()
    local f,r,w=setup(GROW,LAB,YARD)
    same(r.source(w,"weed"),GROW) same(r.source(w,"pills"),LAB) same(r.source(w,"goods"),YARD)
    same(r.product(w),GROW)
    f.run(1200) assert(w.runs.stock.weed>=6 and w.runs.stock.weed<=12,w.runs.stock.weed)
    f.run(12000,5) same(w.runs.stock.weed,20)
end)
test("more sites of a kind and stash houses hold more",function()
    local _,r,w=setup(YARD) same(r.cap(w,"goods"),20)
    _,r,w=setup(YARD,DOCK) same(r.cap(w,"goods"),30)
    _,r,w=setup(YARD,DOCK,STASH) same(r.cap(w,"goods"),40)
end)
test("a site that is lost, retired or not staffed yet makes nothing, and its product goes with it",function()
    local f,r,w=stocked(GROW)
    w.bases[GROW].vacantUntil=999 same(r.source(w,"weed"),nil)
    w.bases[GROW].vacantUntil=nil w.bases[GROW].owner="S4S" f.run(2) same(w.runs.stock.weed,0)
    assert(f.news[#f.news]:find("Weed",1,true))
end)
test("three buyers at different distances, worth 700 to 2000 a full load",function()
    for _,i in ipairs({GROW,LAB,YARD,STASH,DOCK}) do
        local f,r,w=stocked(i)
        for _,k in ipairs({"weed","pills","goods"}) do
            if not r.source(w,k) then continue end
            local list=r.buyers(w,k)
            same(#list,3)
            for a,b in ipairs(list) do
                assert(b.km>.5,"too close") assert(b.pay>=700 and b.pay<=2000,b.pay)
                assert(b.risk=="Low risk" or b.risk=="Medium risk" or b.risk=="High risk")
                for c=a+1,3 do assert(list[c].label~=b.label) end
            end
            f.run(30) same(r.buyers(w,k)[1].label,list[1].label)
        end
    end
end)
test("a solo run pays through BuckMe once and raises heat",function()
    local _,r,w=stocked(GROW)
    local b=r.buyers(w,"weed")[2]
    local a=assert(r.start(w,"weed",2))
    same(a.stage,"collect") same(a.n,20) same(w.runs.stock.weed,20)
    same(select(2,r.start(w,"weed",1)),"Finish the run you're on first.")
    r.loaded(w) same(w.runs.stock.weed,0) same(a.stage,"deliver")
    same(r.finish(w),b.pay) same(w.pending,b.pay) same(w.runs.active,nil) assert(w.runs.heat>0)
    same(r.finish(w),nil) same(w.pending,b.pay)
end)
test("the same buyer pays less until they have sold it",function()
    local f,r,w=stocked(GROW)
    local before=r.buyers(w,"weed")[1]
    r.start(w,"weed",1) r.loaded(w) r.finish(w) w.runs.stock.weed=20
    local after for _,b in ipairs(r.buyers(w,"weed")) do if b.label==before.label then after=b end end
    assert(not after or after.pay<before.pay)
end)
test("product does not grow past what is held, and the load is what you had at pickup",function()
    local _,r,w=stocked(GROW) w.runs.stock.weed=7
    r.start(w,"weed",1) w.runs.stock.weed=9 r.loaded(w) same(w.runs.active.n,9) same(w.runs.stock.weed,0)
end)
test("nothing to sell means no run",function()
    local _,r,w=setup(GROW) local a,why=r.start(w,"weed",1) same(a,nil) assert(why:find("yet"))
end)
test("losing the load costs it once and keeps the site",function()
    local f,r,w=stocked(GROW) r.start(w,"weed",1) r.loaded(w) r.lose(w,"The car was destroyed.") r.lose(w,"again")
    same(w.runs.active,nil) same(w.pending,0) same(w.bases[GROW].owner,"Crew") same(#f.news,1)
end)
test("giving up before pickup is free, after it the load is gone",function()
    local _,r,w=stocked(GROW) r.start(w,"weed",1) r.cancel(w) same(w.runs.stock.weed,20) same(w.runs.active,nil)
    r.start(w,"weed",1) r.loaded(w) r.cancel(w) same(w.runs.stock.weed,0) same(w.runs.active,nil)
end)
test("crew earn about half, take time and sometimes lose it",function()
    local paid,lost=0,0
    for seed=1,40 do
        local f,r,w=stocked(GROW) w.runs.seed=seed*7919
        w.crew={{uid=900,name="Tariq"}}
        local b=r.buyers(w,"weed")[1]
        assert(r.send(w,"weed",1)) same(w.runs.stock.weed,0) same(#r.working(w),1)
        same(select(2,r.send(w,"weed",1)),"Nothing to sell yet.")
        f.run(60) same(w.pending,0) f.run(2400,5)
        if w.pending>0 then paid+=1 same(w.pending,math.floor(b.pay*.5/10+.5)*10) else lost+=1 end
        same(#r.working(w),0) same(#w.crew,1)
    end
    assert(paid>20 and lost>0,paid.." paid, "..lost.." lost")
end)
test("crew need someone free, never your bodyguard or someone already out",function()
    local f,r,w=stocked(GROW,LAB) same(select(2,r.send(w,"weed",1)),"No recruit is free. Hire one under Crew.")
    w.crew={{uid=1,name="A"}} f.r.busy=function(uid) return uid==1 end same(r.send(w,"weed",1),nil)
    w.crew={{uid=2,name="B"}} assert(r.send(w,"weed",1)) same(r.send(w,"pills",1),nil)
end)
test("a runner who leaves or gets a post brings the load back",function()
    local f,r,w=stocked(GROW) w.crew={{uid=2,name="B"}} r.send(w,"weed",1) w.crew={} f.run(2)
    same(#r.working(w),0) assert(w.runs.stock.weed>=20-1)
end)
test("heat falls with time and makes ambushes and losses likelier",function()
    local f,r,w=stocked(GROW) w.runs.heat=80 local hot=r.buyers(w,"weed")[1].odds w.runs.heat=0 assert(r.buyers(w,"weed")[1].odds<hot)
    w.runs.heat=50 f.run(900,5) assert(w.runs.heat<40 and w.runs.heat>0) same(r.heat({runs={heat=0}}),"low") same(r.heat({runs={heat=50}}),"medium") same(r.heat({runs={heat=90}}),"high")
end)
test("without a site, a supplier lends a first load and takes his money from the sale",function()
    local _,r,w=setup() local x=r.supplier(w,{x=0,y=0}) assert(x and x.n==10)
    local a=assert(r.borrow(w,1,{x=0,y=0})) same(a.stage,"collect") r.loaded(w)
    local pay=a.pay same(r.finish(w),pay-300) same(w.runs.owed,0) same(w.pending,pay-300)
    same(r.supplier(w,{x=0,y=0}),nil)
end)
test("a lost loan stays owed and comes out of the next sale",function()
    local _,r,w=setup() r.borrow(w,1,{x=0,y=0}) r.loaded(w) r.lose(w,"x") same(w.runs.owed,300)
    w.bases[GROW].owner="Crew" r.tick(w,1,{x=0,y=0}) w.runs.stock.weed=20 local a=r.start(w,"weed",1) r.loaded(w) same(r.finish(w),a.pay-300) same(w.runs.owed,0)
end)
test("rivals move loads too, and stopping one starts a run with it",function()
    local f,r,w=setup() w.runs.tipAt=w.t+5 f.run(8)
    local t=assert(w.runs.tip) assert(C.groups[t.owner] and t.owner~="Crew" and t.ends>w.t) assert(#f.news==1)
    local a=assert(r.take(w)) same(a.stage,"deliver") assert(a.stolen and a.n==t.n and a.pay>0) same(w.runs.tip,nil)
end)
test("a shipment nobody stops moves on",function()
    local f,r,w=setup() w.runs.tipAt=w.t+5 f.run(8) f.run(1300,2) same(w.runs.tip,nil) assert(w.runs.tipAt>w.t)
end)
test("switched off, everything waits and nothing is lost",function()
    local f,r,w=stocked(GROW) w.runs.heat=50 w.runs.stock.weed=5 f.on=false f.run(3000,5)
    same(w.runs.stock.weed,5) same(w.runs.heat,50) same(w.runs.tip,nil) same(r.start(w,"weed",1),nil)
end)
test("bad saved values are repaired, good ones are kept",function()
    local _,r,w=setup(GROW)
    w.runs={stock={weed="x",pills=-4,goods=1e9},heat=0/0,active={stage="?"},crew="no",tip={},taken=3,buyers={weed={1,2}}}
    r.tick(w,1,{x=0,y=0}) same(w.runs.stock.weed,0) same(w.runs.heat,0) same(w.runs.active,nil) same(#w.runs.crew,0) same(w.runs.tip,nil) same(#r.buyers(w,"weed"),3)
    w.runs.stock.weed=20 r.start(w,"weed",1) r.loaded(w) local a=w.runs.active
    local _,r2=setup(GROW) r2.tick(w,1,{x=0,y=0}) same(w.runs.active,a)
end)
test("a campaign with runs is saved in a few short strings and comes back the same",function()
    local Mail=require("../src/mail")
    local f,r,w=stocked(GROW,LAB) w.dogSent=0 w.dogVersion=1 w.letters={} w.runs.heat=42.5
    w.crew={{uid=2,name="B|r~an%"}} r.send(w,"pills",1) r.start(w,"weed",2) r.loaded(w) r.buyers(w,"pills")
    w.runs.tip={at=Venues[3].label,owner="S4S",kind="goods",n=9,ends=5000}
    w.runs.taken[Venues[4].label]=12
    local was=w.runs
    local out=Mail.storage(w) assert(out.runs~=was) local n=0 for _,v in pairs(out.runs) do n+=1 assert(type(v)=="string" and #v<16384) end assert(n<=7)
    assert(w.runs==was and was.active.stage=="deliver","saving changed the live run")
    Mail.restore(out)
    local function equal(a,b,at) if type(a)=="table" then for k,v in pairs(a) do equal(v,b[k],at.."."..k) end for k in pairs(b) do assert(a[k]~=nil,at.."."..tostring(k)) end elseif type(a)=="number" then assert(math.abs(a-b)<1e-6,at) else assert(a==b,at) end end
    equal(was,out.runs,"runs")
    out.runs={main="garbage"} Mail.restore(out) same(out.runs,nil)
    out.runs={stock={weed=3}} Mail.restore(out) same(out.runs.stock.weed,3)
end)
test("a stopped shipment goes to a buyer in reach whenever there is one",function()
    for seed=1,120 do
        local f,r,w=setup() w.runs.seed=seed*7919 w.runs.tipAt=w.t f.run(1)
        if w.runs.tip then
            local at=r.spot(w.runs.tip.at) local near=false
            for _,p in ipairs(Venues) do local d=math.sqrt((p.x-at.x)^2+(p.y-at.y)^2) if d>=600 and d<6000 then near=true end end
            local a=r.take(w) local t=r.spot(a.to) assert(not near or math.sqrt((t.x-at.x)^2+(t.y-at.y)^2)<6000,"seed "..seed)
        end
    end
end)
test("ambushes happen about as often as the odds say, rare on quiet runs and common on hot ones",function()
    for _,heat in ipairs({0,100}) do
        local sum,n,hits=0,0,0
        for seed=1,400 do
            local f,r,w=stocked(GROW) w.runs.seed=seed*7919 w.runs.heat=heat
            local a=r.start(w,"weed",1+seed%3) if a then n+=1 sum+=a.odds/100 if a.ambush then hits+=1 end end
        end
        assert(n>300 and math.abs(hits-sum)<n*.09,"heat "..heat..": "..hits.." of "..n..", expected "..math.floor(sum))
    end
end)
test("crew bring back their pay minus what you owe",function()
    local f,r,w=stocked(GROW) w.crew={{uid=4,name="Tariq"}} w.runs.owed=100
    assert(r.send(w,"weed",1)) local c=w.runs.crew[1] c.odds=0 c.back=w.t f.run(2) same(w.pending,c.pay-100) same(w.runs.owed,0) same(w.runs.last.pay,c.pay-100)
    assert(f.news[#f.news]:find("$"..(c.pay-100).." goes to BuckMe",1,true),f.news[#f.news])
end)

local function managed(...)
    local f,_,w=setup(...)
    f.r=Runs({sites=C.sites,places=Venues,player="Crew",groups=C.groups,on=function() return f.on end,say=function(_,who,text) table.insert(f.news,who..": "..text) end,
        name=function(p) return p.name end,staffed=function(d) return d.options.staff~=false end,pace=function(p) return ({1.15,1.3,1.5,1.75})[p.grade or 3] end,calm=function() return true end})
    f.run(1)
    return f,f.r,w
end
test("whoever runs the site makes it produce more, and better people make more",function()
    local _,r,w=managed(GROW)
    same(r.rate(w,"weed"),6)
    w.bases[GROW].head.grade=1 assert(r.rate(w,"weed")<5)
    w.bases[GROW].head.grade=4 same(r.rate(w,"weed"),7)
    w.bases[GROW].head.due=9999 same(r.rate(w,"weed"),4)
    w.bases[GROW].head.due=nil w.options.staff=false same(r.rate(w,"weed"),4)
end)
test("a manager sends spare product out, keeps you at least half, and pays in",function()
    local f,r,w=managed(GROW)
    w.runs.stock.weed=20 w.runs.shipAt=0 f.run(1)
    same(#w.runs.crew,1)
    local c=w.runs.crew[1]
    same(c.uid,w.bases[GROW].head.uid) same(c.n,10) same(w.runs.stock.weed,10) same(c.site,GROW)
    c.odds=0 f.run(c.back-w.t+1,5)
    same(#w.runs.crew,0) assert(w.pending>=c.pay and f.news[#f.news]:find("Run complete",1,true),f.news[#f.news])
end)
test("no load leaves without a full store, a manager or the option, and a lost site loses its load",function()
    local f,r,w=managed(GROW)
    w.runs.stock.weed=10 w.runs.shipAt=0 f.run(1) same(#w.runs.crew,0)
    w.options.staff=false w.runs.stock.weed=20 w.runs.shipAt=0 f.run(1) same(#w.runs.crew,0)
    w.options.staff=true w.bases[GROW].head.due=9999 f.run(1) same(#w.runs.crew,0)
    w.bases[GROW].head.due=nil w.runs.shipAt=0 f.run(1) same(#w.runs.crew,1)
    w.bases[GROW].owner="S4S" f.run(2) same(#w.runs.crew,0) same(w.runs.stock.weed,0) same(w.pending,0)
end)
