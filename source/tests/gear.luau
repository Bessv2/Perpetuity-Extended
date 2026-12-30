-- Weapons crew members own and the clothes they joined in.
local C=require("../src/catalog")
local S=require("../src/sim")(C,table.clone(require("../src/config")))
local G=require("../src/gear")
local Team=require("../src/team")
local Mail=require("../src/mail")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local journal={lookup=function() end,introductions=function() return {} end}
local function member(w)
    local p=S.identity(w,"Civilian")
    assert(S.crew.hire(w,{uid=p.uid,name=p.name,owner="Civilian",status="Met",role="Local"}))
    return (S.crew.find(w,p.uid))
end
test("crew funds buy a weapon once",function()
    local w=S.new(5) local p=member(w) local f=w.families[C.player] f.funds=1000
    local spec=G.list[1]
    assert(G.buy(w,S,p,spec.id) and p.gear==spec.id and f.funds==1000-spec.cost)
    assert(not G.buy(w,S,p,spec.id) and f.funds==1000-spec.cost,"charged twice")
    assert(not G.buy(w,S,p,"nonsense"))
    f.funds=G.list[4].cost-1
    local ok,why=G.buy(w,S,p,G.list[4].id) assert(not ok and why:find("Short by $1",1,true),why)
    assert(p.gear==spec.id and f.funds==G.list[4].cost-1)
    f.fallen=nil p.fallen=true f.funds=9000 assert(not G.buy(w,S,p,G.list[2].id))
end)
test("the Crew screen asks before it spends and never releases anyone by mistake",function()
    local w=S.new(6) local p=member(w) w.families[C.player].funds=5000
    local t=Team.open(w,S,C,journal) t.tab=2 t.seq=nil
    t=Team.open(w,S,C,journal) assert(t.rows[1].id==p.uid)
    Team.input(t,w,S,C,journal,0,0,true) assert(t.posting==p.uid)
    local at for n,r in ipairs(t.rows) do if r.gear and r.gear.id==G.list[2].id then at=n end end
    assert(at and t.rows[#t.rows].id==0,"release must stay last")
    t.at=at Team.input(t,w,S,C,journal,0,0,true)
    assert(not p.gear and t.confirm and t.msg:find(G.list[2].name,1,true))
    local v={} Team.view(v,t,w,S,C,journal) assert(v.primary=="Confirm")
    Team.input(t,w,S,C,journal,0,0,true)
    assert(p.gear==G.list[2].id and S.crew.find(w,p.uid)==p and w.families[C.player].funds==5000-G.list[2].cost)
end)
test("weapons and clothes survive a saved campaign",function()
    local w=S.new(7) local p=member(w) p.gear=G.list[3].id p.outfit=0xDC7E739B p.guardModel="0XABC"
    assert(S.valid(w))
    p.gear="nonsense" G.check(p) assert(not p.gear) p.outfit="x" G.check(p) assert(not p.outfit)
end)
test("a bodyguard gets their weapon and their own clothes, and requests are always let go",function()
    local calls,loaded,refuse={},false,false
    local NONE=string.rep("\0",16) local req=string.rep("R",16)
    local function call(name,sig,...)
        table.insert(calls,{name,...})
        if name=="VISE::_GIVE_ITEM_TO_PED" then return 1 end
        if name=="VISE::_REQUEST_MODEL_OUTFIT" then assert(sig=="u64,u32->h") return if refuse then NONE else req end
        if name=="MISC::_HAS_OUTFIT_REQUEST_LOADED" then return loaded end
        if name=="PED::_GET_EQUIPPED_OUTFIT_FOR_PED" then assert(sig=="h->u32") return 0xDC7E739B end
    end
    local function count(n) local c=0 for _,x in ipairs(calls) do if x[1]==n then c+=1 end end return c end
    assert(G.outfit(call,"h")==0xDC7E739B)
    local k=G.kit(call,function(h) return h=="h" end)
    k.start("h",{gear="smg",outfit=0xDC7E739B,guardModel="0XABC"},"0xabc")
    assert(count("VISE::_GIVE_ITEM_TO_PED")==1)
    k.tick(.1) assert(count("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED")==0)
    loaded=true k.tick(.1) k.tick(.1)
    assert(count("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED")==1 and count("MISC::_RELEASE_OUTFIT_REQUEST")==1)
    calls={} k.start("h",{outfit=5,guardModel="0XABC"},"0xother") assert(#calls==0,"clothes of another model")
    refuse=true k.start("h",{outfit=5,guardModel="0XABC"},"0xABC") k.tick(1) assert(count("MISC::_RELEASE_OUTFIT_REQUEST")==0)
    refuse,loaded=false,false k.start("h",{outfit=5,guardModel="0XABC"},"0xABC")
    for _=1,10 do k.tick(1) end assert(count("MISC::_RELEASE_OUTFIT_REQUEST")==1,"a slow request must be let go")
    k.start("h",{outfit=5,guardModel="0XABC"},"0xABC") k.clear() assert(count("MISC::_RELEASE_OUTFIT_REQUEST")==2)
end)
test("a weapon is not compared with a site post",function()
    local w=S.new(5) local p=member(w) local i=1 while C.sites[i].retired do i+=1 end
    w.bases[i].owner=C.player assert(S.crew.assign(w,p.uid,i)) w.families[C.player].funds=5000
    local t=Team.open(w,S,C,journal) for n,r in ipairs(t.rows) do if r.id==p.uid then t.at=n end end
    Team.input(t,w,S,C,journal,0,0,true) for n,r in ipairs(t.rows) do if r.gear then t.at=n break end end
    assert(t.rows[t.at].gear) local v={} Team.view(v,t,w,S,C,journal) assert(v.team.compare==nil and v.primary=="Buy")
end)
