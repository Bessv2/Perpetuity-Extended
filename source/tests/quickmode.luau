-- Calm by default. Quick mode brings back the old pace.
local C=require("../src/catalog")
local cfg=table.clone(require("../src/config"))
local S=require("../src/sim")(C,cfg)
local Options=require("../src/options")
local Chat=require("../src/chat")
local pad={bind=function(k) return k or "PAGEDOWN" end,bindPad=function(p) return p end}
local lists={reserves={500000,1000000},nameRanges={75,100},nameSizes={80,90,100},nameHeights={1,2,3}}
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b,m) if a~=b then error((m or "").." expected "..tostring(b)..", got "..tostring(a),2) end end
local function game(quick) local w=S.new(41) w.options={quick=quick} Options.load(w,pad,lists) S.retime(w) return w end
test("quick mode starts off, and is remembered once you turn it on",function()
    local w=game() same(w.options.quick,false) w.options.quick=true Options.load(w,pad,lists) same(w.options.quick,true)
end)
test("everything that starts on its own comes at least half as often",function()
    local function gaps(quick)
        local w=game(quick) w.t=5000
        local street=S.streetDelay(w,0)
        w.warAt=0 S.contest(w,nil,0,0) local war=w.warAt-w.t
        S.rest(w) local n=0 while S.resting(w) do w.t+=1 n+=1 end
        return street,war,n
    end
    local a,b,c=gaps(true) local d,e,f=gaps(false)
    same(a,800) same(b,1200) same(c,150)
    assert(d>=2*a and e>=2*b and f>=2*c,d.." "..e.." "..f)
end)
test("John waits longer before the next job",function()
    for _,q in ipairs({true,false}) do
        local w=game(q) w.t=100 w.job={uid=1,site=1,name="A",bonuses={},flags={}}
        S.pass(w) same(w.offerWorld-w.world,if q then 7200 else 21600)
    end
end)
test("turning it on or off changes the waits already running, never makes them late",function()
    local w=game(false) w.t=1000 w.warAt=w.t+2700 w.encounterAt=w.t+1700 w.nextClash=w.t+1200 w.offerInterval=21600 w.offerWorld=w.world+21600
    w.options.quick=true S.retime(w)
    assert(w.warAt<=w.t+1200 and w.encounterAt<=w.t+1080 and w.nextClash<=w.t+360) same(w.offerWorld,w.world+7200)
    w.options.quick=false S.retime(w) same(w.offerWorld,w.world+21600) assert(w.warAt<=w.t+1200)
end)
test("minor gang news waits, your own places never do",function()
    local N=require("../src/notices")
    local w=game(false) local mine,other for i,c in ipairs(C.sites) do if not c.retired then if not mine then mine=i elseif not other then other=i end end end
    w.bases[mine].owner=C.player w.bases[other].owner="M7"
    local function minor(who,text) return N.isMinor(w,{who=who,text=text},C.sites,C.player,C.groups[C.player].label) end
    same(minor("Dispute","A held "..C.sites[other].label.."."),true) same(minor("Dispute","A held "..C.sites[mine].label.."."),false)
    same(minor("Defend your turf","x"),false) same(minor("Takeover failed","x"),false)
end)
test("a new campaign starts calmly",function() local w=game(false) assert(w.encounterAt>=900,w.encounterAt) same(game(true).encounterAt,480) end)
test("John's small talk and tips are spaced out",function()
    local function first(quick)
        local w={t=0,world=0,options={chat="all",quick=quick},bases={},jobs=0,pending=0}
        local chat=Chat({steps={dollars=tostring},sites={},groups={}})
        for _=1,4000 do w.t+=1 if chat.start(w,{},nil,nil,nil,function() return false end) then return w.t end end
        return w.t
    end
    local quick,calm=first(true),first(false)
    assert(quick<900 and calm>=1800,quick.." "..calm)
end)
