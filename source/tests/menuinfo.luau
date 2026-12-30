-- What the rail and the page headers say. Short, true, and never a wall of text.
local Info=require("../src/menuinfo")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={off={}}
    f.w={t=1000,world=0,crew={},bases={{owner="Crew"},{owner="M7"},{owner="M7"}},pending=0,news={},runs={heat=0},options={},rep=0}
    f.ctx={w=f.w,rt={},ui={},crew="Crew",hired=function(w) return #w.crew end,limit=12,people=0,sites=3,
        enabled=function(_,k) return not f.off[k] end,dollars=function(n) return "$"..n end,payTime=function() return "9 AM" end,
        raidTime=function() return "1:20" end,clock=function(s) return "0:"..s end,place=function(i) return "Site "..i end,
        product=function() return f.stock or {} end,supplier=function() return f.supplier end,heat=function() return "low" end,
        features=function() return 16,17 end,stories=function(w) return w.news end}
    function f.view(tab,extra) local v={tab=tab or 1} for k,x in pairs(extra or {}) do v[k]=x end Info(v,f.ctx) return v end
    return f
end
test("a quiet campaign still says something on every tab",function()
    local v=setup().view()
    for i=1,7 do assert(v.rail[i].line and #v.rail[i].line>0 and #v.rail[i].line<=26,i..": "..tostring(v.rail[i].line)) assert(not v.rail[i].badge,i) end
    same(v.rail[3].line,"0 of 12 hired") same(v.rail[4].line,"You hold 1 site") same(v.rail[7].line,"16 of 17 features on")
end)
test("a waiting job gets a badge and an active one does not",function()
    local f=setup() f.w.job={active=false} local v=f.view() same(v.rail[1].line,"A job is waiting") same(v.rail[1].badge,"1") assert(not v.rail[1].hot)
    f.w.job.active=true v=f.view() same(v.rail[1].line,"Job in progress") same(v.rail[1].badge,nil)
    f.w.job=nil f.w.transfer={amount=5} v=f.view() same(v.rail[1].line,"John is looking for work") same(v.rail[1].badge,nil)
    f.w.transfer=nil f.off.contracts=true same(f.view().rail[1].line,"Switched off")
end)
test("a fight is red and carries its timer",function()
    local f=setup() f.w.war={site=2,ends=1050} local v=f.view() same(v.rail[4].line,"Turf war on now") same(v.rail[4].badge,"0:50") assert(v.rail[4].hot)
    f.w.war.ends=900 same(f.view().rail[4].badge,"Live")
    f.w.war=nil f.w.plan={site=2} v=f.view() same(v.rail[4].line,"A raid is coming") same(v.rail[4].badge,"1:20") assert(v.rail[4].hot)
end)
test("runs name what can be sold",function()
    local f=setup() same(f.view().rail[2].line,"Nothing to sell yet")
    f.supplier={} same(f.view().rail[2].line,"John's supplier is in")
    f.stock={{name="Weed",have=0},{name="Pills",have=8}} same(f.view().rail[2].line,"Pills ready to sell")
    f.w.runs.active={} same(f.view().rail[2].line,"Run in progress")
    f.off.runs=true same(f.view().rail[2].line,"Switched off")
end)
test("stories stay new until the page has been opened",function()
    local f=setup() f.w.news={{time=900},{time=500}} f.w.newsRead=500
    local v=f.view() same(v.rail[6].line,"1 new story") same(v.rail[6].badge,"1") same(f.w.newsRead,500)
    f.view(6) same(f.w.newsRead,900) same(f.view().rail[6].badge,nil)
    f.w.newsRead=nil for i=1,60 do f.w.news[i]={time=2000-i} end same(f.view().rail[6].badge,"60")
end)
test("the survey on an empty page is not news",function()
    local f=setup() f.w.news={{time=900,standing=true}} same(f.view().rail[6].badge,nil)
end)
test("a storage problem shows on Options",function()
    local f=setup() f.ctx.rt.noSave=true local v=f.view() same(v.rail[7].line,"Saving is paused") assert(v.rail[7].hot and v.rail[7].badge=="!")
end)
test("every page has a name and one sentence",function()
    local f=setup()
    for tab=1,7 do local v=f.view(tab) assert(#v.head.title>0 and #v.head.about>20 and #v.head.about<=100,tab..": "..#v.head.about) end
    for _,p in ipairs({"screen","jobs","controls","tours","compat","about"}) do local v=f.view(7,{page=p,pageTitle="Page",pageAbout="Something useful."}) same(v.head.title,"Page") same(v.head.about,"Something useful.") end
    local v=f.view(7,{featureGroups={}}) same(v.head.title,"Gameplay") same(v.head.number,"16 of 17 on")
    f.w.pending=1375 same(f.view(1).head.number,"$1375 on its way")
end)
test("a fight takes over the corner of the Map page",function()
    local f=setup() f.w.war={site=2,ends=1050}
    local v=f.view(4,{conflict={kind="War",time="0:50",place="Fishing Shacks"}}) same(v.head.number,"Turf war  0:50") same(v.head.unit,"Fishing Shacks")
end)
