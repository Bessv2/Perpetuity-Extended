-- One thing at a time: nothing new starts while you are busy, or right after.
local C=require("../src/catalog")
local cfg=table.clone(require("../src/config"))
local S=require("../src/sim")(C,cfg)
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function run(w,s,x,y) for _=1,s do S.update(w,1,x or 0,y or 0,false,false,false) if w.war then return true end end return false end
test("a turf war waits until you have had a moment",function()
    local w=S.new(41) w.offerAt=1e9 w.warAt=10
    for _=1,60 do S.rest(w) assert(not run(w,1)) end
    assert(S.resting(w) and not run(w,cfg.breather-5),"it did not wait") assert(run(w,30),"it never came")
end)
test("starting one thing holds off the next",function()
    local w=S.new(41) w.offerAt=1e9 w.warAt=1 assert(not S.resting(w)) assert(run(w,5)) assert(S.resting(w))
end)
test("a gang never picks the place you are attacking",function()
    for seed=1,25 do
        local w=S.new(seed) w.offerAt=1e9
        for i,c in ipairs(C.sites) do
            if c.retired or w.bases[i].owner==C.player then continue end
            w.war=nil w.plan=nil w.t+=1
            S.contest(w,nil,c.x+20,c.y)
            assert(not w.war or w.war.site~=i,c.label)
        end
    end
end)
test("a planned raid holds too, but not for ever",function()
    local w=S.new(41) w.offerAt=1e9 w.warAt=1e9
    local i for k,b in ipairs(w.bases) do if b.owner~="M7" and not b.head.due and not C.sites[k].retired then i=k break end end
    w.world=1e6 w.lastCalendar=1e6
    w.plan={site=i,uid=w.bases[i].head.uid,attacker="M7",at=1e6+10}
    S.rest(w) S.update(w,1,0,0,1e6+60) assert(w.plan and not w.war,"it cut in")
    S.rest(w) S.update(w,1,0,0,1e6+4*3600) assert(w.war,"it was held for ever")
end)
test("street encounters come a quarter as often",function()
    local w=S.new(1948) assert(w.encounterAt==480,w.encounterAt)
    w.t=500 S.event(w,10,12,4,nil,nil,false,true)
    local gap=w.encounterAt-w.t assert(gap>=804 and gap<=1080,gap)
end)
