-- The people log is ours, not GTA's, so it must never crowd out the campaign.
local Journal=require("../src/history")
local Figure=require("../src/figure")
local Extras=require("../src/extras")
local passed=0
local function test(name,fn) fn() passed+=1 print("PASS "..name) end
-- VISE's own rule: one budget for every key, counted as JSON.
local LIMIT=1048576
local function json(v)
    if type(v)=="string" then return '"'..v:gsub('[%c"\\]',"\\?")..'"' end
    if type(v)~="table" then return tostring(v) end
    local out={}
    if #v>0 then for _,x in ipairs(v) do table.insert(out,json(x)) end return "["..table.concat(out,",").."]" end
    for k,x in pairs(v) do table.insert(out,json(k)..":"..json(x)) end
    return "{"..table.concat(out,",").."}"
end
local function store(limit)
    local s={data={},sizes={},used=2,refused=0}
    function s.get(k) return s.data[k] end
    function s.set(k,v)
        local n=if v==nil then 0 else #json(k)+#json(v)+2
        if s.used-(s.sizes[k] or 0)+n>(limit or LIMIT) then s.refused+=1 return false end
        s.used+=n-(s.sizes[k] or 0)
        s.sizes[k]=if v==nil then nil else n
        s.data[k]=if type(v)=="table" then table.clone(v) else v
        return true
    end
    function s.at(prefix)
        return {get=function(k) return s.get(prefix..k) end,set=function(k,v) return s.set(prefix..k,v) end}
    end
    return s
end
local function person(i,over)
    local r={uid=i,t=1000+i,site=i%60,owner="Civilian",name="Bartholomew Montgomery "..i,role="Night manager",status="Seen"}
    for k,v in pairs(over or {}) do r[k]=v end
    return r
end

test("a full log forgets strangers first and keeps everyone who matters",function()
    local j=Journal.new(store())
    j.protect=function() return {[1]=true,[2]=true} end
    j:record(person(1,{status="Met"}))                       -- protected
    j:record(person(2,{owner="S4S",role="Boss",status="Wounded"})) -- protected
    j:record(person(3,{owner="S4S",role="Member",status="Met"}))   -- somebody, but not important
    for i=4,2500 do assert(j:record(person(i))) end
    assert(j.total==2500)
    assert(j:record(person(2501)))
    assert(j.total<=2500 and j.index[2501] and j:lookup(2501).name=="Bartholomew Montgomery 2501")
    assert(j.index[1] and j.index[2] and j.index[3],"people outlast passers-by")
    assert(not j.index[4],"the oldest passer-by goes first") assert(j.index[2500])
    for i=2502,9000 do j:record(person(i)) end
    assert(j.total<=2500 and j.index[1] and j.index[2] and j.index[3])
    local all=0 for _,b in ipairs(j.blocks) do all+=b.All end
    assert(all==j.total)
end)
test("when nobody is a stranger, the oldest unprotected person goes",function()
    local j=Journal.new(store())
    j.protect=function() return {[1]=true} end
    for i=1,2501 do assert(j:record(person(i,{owner="S4S",status="Met"}))) end
    assert(j.index[1] and not j.index[2] and j.index[2501])
end)
test("a log of 10,000 people opens whole, then shrinks a little at a time",function()
    local s=store()
    local blocks,row={},{}
    for i=10000,1,-1 do
        table.insert(row,string.format("~%d|CS|%d|3|Civilian|Old Friend %d|Local",i,i,i))
        if #row==125 then table.insert(blocks,table.concat(row)) row={} end
    end
    s.set("inPerpetuityJournalV1",blocks)
    local j=Journal.new(s)
    assert(j.total==10000 and not j.locked)
    j.protect=function() return {[1]=true,[77]=true} end
    local steps=0
    while j:tidy() do
        steps+=1
        assert(steps<60)
    end
    assert(steps>=30 and j.total==2500,"at most 250 people per step")
    assert(j.index[1] and j.index[77] and j.index[10000] and not j.index[2])
    assert(j:save())
    local again=Journal.new(s)
    assert(again.total==2500 and again:lookup(77).name=="Old Friend 77")
end)
test("injury detail stays full for 40 people and becomes a summary after that",function()
    local s=store()
    local j=Journal.new(s)
    local pose=string.rep("28,1,2,3 ",30)
    for i=1,60 do
        local r=j:detail(i,true)
        r.outcome="Wounded" r.region="Head" r.answer="Raid / Marina / at noon"
        Figure.append(r,"Torso",24816,pose,50,nil,nil,2)
        Figure.append(r,"Head",31086,pose,60,nil,nil,3,true)
    end
    assert(j:save())
    assert(#j.entries==60)
    for i=1,60 do
        local r=j:detail(i)
        local view=Figure.details(r)
        assert(r.outcome=="Wounded" and r.answer=="Raid / Marina / at noon" and view.region=="Head")
        if i>20 then assert(#view.frames==2 and view.pose) else
            assert(#view.frames==1 and not view.pose and view.frames[1].severity==3 and view.frames[1].projectile,"summary "..i)
            assert(#r.track<60)
        end
    end
    assert(#json(s.get("encounterReports"))<40*700+20*160)
    -- An old save is trimmed on the way in.
    local old={}
    for i=1,96 do old[i]={uid=i,outcome="Wounded",region="Head",track="Head/31086/60/"..pose} end
    s.set("encounterReports",old)
    local k=Journal.new(s)
    assert(k.reportsDirty and Figure.details(k:detail(40)).pose and not Figure.details(k:detail(41)).pose)
end)
test("a save VISE refuses is tried again with fewer strangers",function()
    local s=store(60000)
    local j=Journal.new(s)
    for i=1,1500 do j:record(person(i)) end
    local tries=0
    repeat tries+=1 until j:save() or tries>20
    assert(tries<=20 and j.total<1500 and j.total>400,tostring(j.total))
    assert(not j.dirty and Journal.new(s).total==j.total)
end)
test("three campaigns at their limits still save, even with the longest names",function()
    local s=store()
    for n=1,3 do
        local at=s.at("CAMP000"..n..".")
        local j=Journal.new(at)
        for i=1,2500 do j:record(person(i+1000000,{role="Restaurant night manager"})) end
        for i=1,96 do
            local r=j:detail(i,true)
            r.outcome="Wounded" r.region="Head"
            for _=1,5 do Figure.append(r,"Head",31086,string.rep("28,12,-22,31 ",24),60) end
        end
        assert(j:save(),"log "..n)
        assert(at.set("worldNews",{string.rep("n",14000)})) assert(at.set("campaign",{string.rep("c",16000),string.rep("c",16000)})) assert(at.set("known",string.rep("k",10240)))
        assert(j:bytes()>150000)
    end
    assert(s.refused==0 and s.used<LIMIT,tostring(s.used))
end)
test("the size on screen matches what VISE counts",function()
    for _,v in ipairs({"plain",'quote " and \\ slash',12,true,{1,2,3},{a="b",c={1,"x"}},{}}) do
        assert(math.abs(Extras.bytes(v)-#json(v))<=2,json(v))
    end
end)
test("a refused save during a reload costs nobody their place",function()
    local s=store()
    local j=Journal.new(s)
    for i=1,600 do j:record(person(i)) end
    s.set=function() return false end
    assert(not j:save() and not j:save() and j.total==600)
end)
test("everyone the campaign still mentions is protected",function()
    local S=require("../src/sim")(require("../src/catalog"),table.clone(require("../src/config")))
    local w={bases={{head={uid=5},next={uid=6},vets={{uid=7}}}},job={uid=8},links={{uid=9,name="A"}},known={owes="~12|4|Len Massey"},seq=3}
    local keep=S.mentioned(w)
    for _,n in ipairs({5,6,7,8,9,12}) do assert(keep[n],n) end
    assert(not keep[3] and not keep[4])
end)
print(passed.." people log tests")
