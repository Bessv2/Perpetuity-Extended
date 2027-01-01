-- Crew-wide upgrades, and crew who are out on a delivery.
local C=require("../src/catalog")
local S=require("../src/sim")(C,table.clone(require("../src/config")))
local U=require("../src/upgrades")
local Funds=require("../src/funds")
local Staff=require("../src/staff")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function yes() return true end
local n=0
local function member(w)
    n+=1
    local p=S.identity(w,"Civilian")
    return S.crew.hire(w,{uid=p.uid,name="Person "..n,owner="Civilian",status="Met",role="Local"}),S.crew.find(w,p.uid)
end
test("each step is paid once and the last one stops",function()
    local w=S.new(5) local f=w.families.Crew
    f.funds=9999 assert(not U.buy(w,S,1,yes) and f.funds==9999 and not w.crewGear)
    for k,t in ipairs(U.tracks) do for i,item in ipairs(t) do
        f.funds=item.price
        assert(U.buy(w,S,k,yes) and f.funds==0 and w[t.key]==i)
    end f.funds=1000000 assert(not U.buy(w,S,k,yes) and f.funds==1000000) end
    assert(S.valid(w) and U.power(w)==14 and U.damage(w)==.68 and U.aim(w,40)==90 and U.aim(w,95)==95)
end)
test("nothing is paid when the campaign can't save",function()
    local w=S.new(6) local f=w.families.Crew f.funds=50000
    assert(not U.buy(w,S,2,function() return false end) and f.funds==50000 and w.crewAim==nil)
end)
test("a damaged upgrade is dropped and the campaign stays",function()
    local w=S.new(7) w.crewGear=9 w.crewAim="x" w.crewSlots=1.5
    U.check(w) assert(w.crewGear==nil and w.crewAim==nil and w.crewSlots==nil and S.valid(w) and U.capacity(w)==12)
    w.crewSlots=2 U.check(w) assert(U.capacity(w)==30)
end)
test("more places let you hire more people",function()
    local w=S.new(8)
    for _=1,12 do assert(member(w)) end assert(not member(w))
    w.crewSlots=1 for _=1,8 do assert(member(w)) end assert(not member(w) and S.recruit.full(w) and S.valid(w))
end)
test("the Money page asks first, and again if the balance moved",function()
    local w=S.new(9) local f=w.families.Crew f.funds=20000
    local t={at=1,tab=5} local rt={}
    for _=1,9 do Funds.input(t,w,S,C,rt,1,false,yes) end assert(t.at==5)
    Funds.input(t,w,S,C,rt,-1,false,yes) assert(t.at==4)
    Funds.input(t,w,S,C,rt,0,true,yes) assert(t.upgrade and not w.crewAim)
    f.funds=19000 Funds.input(t,w,S,C,rt,0,true,yes) assert(t.upgrade and not w.crewAim and f.funds==19000)
    local v={team={name="Crew"}} Funds.view(v,t,w,S,C,rt) assert(v.primary=="Buy" and v.back=="Cancel" and v.team.cash.up.n==2)
    assert(Funds.back(t) and not t.upgrade and not Funds.back(t))
    Funds.input(t,w,S,C,rt,0,true,yes) Funds.input(t,w,S,C,rt,0,true,yes) assert(w.crewAim==1 and f.funds==14000)
    t.at=3 Funds.input(t,w,S,C,{noSave=true},0,true,yes) assert(not t.upgrade)
end)
test("a defender gets the crew's gun, aim and armor",function()
    local calls={}
    local function call(name,_,h,a) table.insert(calls,name..":"..tostring(a)) return if name=="PED::GET_PED_ACCURACY" then 30 else 1 end
    local T=Staff({upgrades=U,call=call,NPC={LOADOUTS={POLICE_OFFICER=1},give_loadout=function() table.insert(calls,"kit") end},player="Crew",workers={},residents={},log=function() end})
    local function seen(x) return table.find(calls,x)~=nil end
    T.arm({t=1},{},{h="a"}) assert(seen("kit") and not table.concat(calls," "):find("GIVE_ITEM"))
    table.clear(calls) T.arm({t=1,crewGear=2,crewAim=2},{},{h="b"})
    assert(seen("VISE::_GIVE_ITEM_TO_PED:"..0x9B877501) and seen("PED::SET_PED_ACCURACY:75") and seen("PED::_SET_TOTAL_PED_DAMAGE_MODIFIER:0.84"),table.concat(calls," "))
end)
test("someone out on a delivery can't be let go or moved",function()
    local w=S.new(10) local _,p=member(w)
    w.runs={crew={{uid=p.uid}}}
    local ok,why=S.crew.release(w,p.uid) assert(not ok and why:find("delivery",1,true))
    for i,b in ipairs(w.bases) do if not C.sites[i].retired and not b.vacantUntil then b.owner="Crew" ok,why=S.crew.assign(w,p.uid,i) break end end
    assert(not ok and why:find("delivery",1,true),why)
    w.runs.crew={} assert(S.crew.release(w,p.uid))
end)
