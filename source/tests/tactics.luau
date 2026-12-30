-- Families that lose ground to you post more guards. Planned raids send scouts first.
local C=require("../src/catalog")
local cfg=table.clone(require("../src/config"))
local S=require("../src/sim")(C,cfg)
local T=require("../src/tactics")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function site(w,owner) for i,b in ipairs(w.bases) do if b.owner==owner and not C.sites[i].retired and not b.head.due and not b.vacantUntil then return i end end end
local day=86400
test("only losses to you put a family on alert, and it wears off",function()
    local w=S.new(3)
    local i=site(w,"Kolt") assert(S.change(w,i,"M7",w.bases[i].head.uid,"Dispute"))
    assert(T.alert(w,"Kolt")==0)
    i=site(w,"M7") assert(S.change(w,i,C.player,w.bases[i].head.uid,"Dispute"))
    assert(T.alert(w,"M7")==1 and T.alert(w,"Kolt")==0 and T.alert(w,C.player)==0)
    for _=1,5 do T.raise(w,"M7") end assert(T.alert(w,"M7")==3)
    w.world+=2*day+1 assert(T.alert(w,"M7")==2) w.world+=20*day assert(T.alert(w,"M7")==0)
    assert(S.valid(w))
end)
test("your raid meets the extra guards, their raids do not change",function()
    local w=S.new(4) T.raise(w,"M7") T.raise(w,"M7")
    local i=site(w,"M7")
    local war={site=i,attacker=C.player} T.fortify(w,war) assert(war.extra==2)
    war={site=i,attacker="Kolt"} T.fortify(w,war) assert(war.extra==nil)
end)
test("stopped scouts delay the raid once",function()
    local w=S.new(8) local mine,theirs=site(w,"Kolt"),site(w,"M7")
    assert(S.change(w,mine,C.player,w.bases[mine].head.uid,"Dispute"))
    w.plan={site=mine,uid=w.bases[mine].head.uid,attacker="M7",at=50000}
    assert(T.scouts(w)=="M7")
    w.plan.site=theirs assert(not T.scouts(w)) w.plan.site=mine
    local e={scout=true,owner="M7"}
    T.spotted(w,e) assert(w.plan.scouted and not T.scouts(w))
    local n=#w.feed
    assert(T.stopped(w,S,e) and w.plan.at==50000+T.delay*3600 and #w.feed>n)
    assert(not T.stopped(w,S,e) and w.plan.at==50000+T.delay*3600)
    w.plan=nil assert(not T.stopped(w,S,{scout=true,owner="M7"}))
end)
test("scouts come from the family that planned the raid",function()
    for seed=1,12 do
        local w=S.new(seed) local mine=site(w,"Kolt")
        assert(S.change(w,mine,C.player,w.bases[mine].head.uid,"Dispute"))
        w.plan={site=mine,uid=w.bases[mine].head.uid,attacker="M7",at=w.world+50000}
        w.t=5000
        local commit=S.event(w,0,0,0,nil,nil,false,true,false,true,true)
        assert(w.event and w.event.scout and w.event.owner=="M7" and w.event.kind=="Patrol" and w.event.party>=2,seed)
        if commit then commit({{},{}}) end
        assert(not w.plan.scouted,"passing up a marker is not meeting them")
        S.arrive(w,w.event) assert(w.plan.scouted)
        w.event=nil S.event(w,0,0,0,nil,nil,false,true,false,true,true)
        assert(not (w.event and w.event.scout),"one group of scouts for each raid")
    end
end)
test("a raid on a fortified site can be saved",function()
    local w=S.new(5) local i=site(w,"M7")
    w.war={site=i,uid=w.bases[i].head.uid,attacker=C.player,lost=0,defeated=0,ends=w.t+300,wave=12,extra=3}
    for n=3,9 do w.war.posts=n assert(S.valid(w),n.." guards refused") end
    for _,n in ipairs({2,10,7.5,"7"}) do w.war.posts=n assert(not S.valid(w),tostring(n)) end
end)
