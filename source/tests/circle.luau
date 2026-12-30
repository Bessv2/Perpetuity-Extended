-- Talks with people who aren't targets: your bodyguard, calm gang members,
-- someone you have a past with, and the two stories that run through them.
local Circle=require("../src/talkcircle")
local Street=require("../src/talkstreet")
local Known=require("../src/known")
local Talk=require("../src/talk")
local Scenes=require("../src/scenecircle")
local Book=require("../src/leadbook")
local campaign=require("../src/sim")
local C=require("../src/catalog")
local cfg=require("../src/config")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local S=campaign(C,cfg)
    local w=S.new(91)
    w.pending=900 w.rep=20
    local f={S=S,w=w,peace=0,combat=false,ents={guard={x=1,y=0,z=0},lead={x=2,y=0,z=0}}}
    local site for i,b in ipairs(w.bases) do if b.owner=="M7" and not b.head.due and not b.vacantUntil then site=i break end end
    f.site=site
    local lead={uid=501,name="Cristian Mendoza",trait="Loyal",grudge=0}
    f.lead=lead
    f.guard={uid=77,name="Dana Reyes",trait="Bold",trust=2}
    f.rt={me="me",x=0,y=0,z=0,guard={h="guard",identity=f.guard,owner="Crew"}}
    f.people=Street({S=S,w=w,memory={tactic=function() end,question=function() end,peace=function(p) assert(p==lead) f.peace+=1 end},
        history=function() return {} end,canSpare=function() return false end,spared=function() end,place=function() return "" end})
    f.circle=Circle({S=S,groups=C.groups,open=f.people.open,talkable=function(h) return f.ents[h]~=nil and not f.combat end,
        status=function(uid) return f.status end})
    function f.visit(kind)
        w.event={kind=kind,owner="M7",site=site,person=lead.uid,uid=lead.uid,name=lead.name,approached=true,ends=w.t+100}
        f.rt.visit={e=w.event,lead="lead",phase="linger",actors={{h="lead",kind="lead",identity=lead,owner="M7"}}}
        return w.event
    end
    function f.say(t,pick)
        for i,x in ipairs(t.items) do if pick(x.choice) then t.row=i return f.people.choose(t) end end
        error("not on offer: "..t.prompt)
    end
    -- Straight to a line that does this.
    function f.reach(t,act)
        for _=1,8 do
            for _,x in ipairs(t.items) do if x.choice.act==act then local e=f.say(t,function(c) return c==x.choice end) f.circle.after(w,t,e) return e end end
            local e=f.say(t,function(c) return c.to~=nil and not c.act end) f.circle.after(w,t,e)
            for _,id in ipairs(e.leads) do Known.learn(w,id,t.name) end
        end
        error("never offered "..act)
    end
    return f,w
end
test("no scene has a loose end, and every line fits",function()
    local n=0
    for id,s in pairs(Scenes) do
        n+=1 same(s.id,id)
        local bad=Talk.check(s,Book) assert(#bad==0,table.concat(bad,"\n"))
        for name,node in pairs(s.nodes) do
            local at=id.." / "..name
            assert(#node.say<=190 and not node.say:find("[\128-\255]"),at.." / "..#node.say)
            for _,c in ipairs(node.ask) do assert(#c[1]<=46,at.." / "..c[1]) assert(#(c.note or "")<=26,at.." / "..(c.note or "")) end
        end
    end
    same(n,18)
    for _,trait in ipairs({"Cautious","Loyal","Bold","Hotheaded","Resourceful"}) do assert(Scenes["calm"..trait] and Scenes["crew"..trait]) end
end)
test("your bodyguard brings things up once a day, and not before they trust you",function()
    local f,w=setup()
    f.guard.trust=1 same(f.circle.near(w,f.rt),nil)
    f.guard.trust=2 same(f.circle.near(w,f.rt),"guard")
    local t=f.circle.begin(w,f.rt) same(t.scene.id,"leak1") same(t.guard,true) same(t.stands,nil)
    local e=f.reach(t,"leave") same(e.over,true) assert(Known.has(w,"leak"))
    same(f.circle.near(w,f.rt),nil)
    w.world+=86400 same(f.circle.near(w,f.rt),"guard")
end)
test("the leak has a beginning, a middle and an ending that pays off",function()
    local f,w=setup()
    for i,act in ipairs({"leave","leave","trust"}) do
        local t=f.circle.begin(w,f.rt) same(t.scene.id,"leak"..i)
        f.reach(t,act) w.world+=86400
    end
    same(f.guard.trust,3) assert(Known.has(w,"leakend"))
    -- Then their own trouble, once each.
    local t=f.circle.begin(w,f.rt) same(t.scene.id,"crewBold")
    local before=w.pending f.reach(t,"pay") same(w.pending,before-200)
    w.world+=86400 same(f.circle.near(w,f.rt),nil)
    f.guard.uid=78 same(f.circle.near(w,f.rt),"guard")
end)
test("trust never goes past five",function()
    local f,w=setup() f.guard.trust=5 Known.learn(w,"leak","x") Known.learn(w,"leaktwo","x") w.world+=86400
    f.reach(f.circle.begin(w,f.rt),"trust") same(f.guard.trust,5)
end)
test("only people standing around calmly will talk, once per visit",function()
    local f,w=setup() f.guard.trust=1
    for _,k in ipairs({"Patrol","Walk","Ambush","Reprisal","Deal","Funeral","DriveBy"}) do f.visit(k) same(f.circle.near(w,f.rt),nil) end
    local e=f.visit("Hangout") e.approached=false same(f.circle.near(w,f.rt),nil)
    e.approached=true same(f.circle.near(w,f.rt),"lead")
    f.combat=true same(f.circle.near(w,f.rt),nil) f.combat=false
    f.visit("Hangout").rival="Kolt" same(f.circle.near(w,f.rt),nil)
    f.visit("Hangout").scout=true same(f.circle.near(w,f.rt),nil)
    f.visit("Meeting") same(f.circle.near(w,f.rt),nil) f.rt.visit.heard=true same(f.circle.near(w,f.rt),"lead")
    f.visit("Hangout") w.rep=0
    local t=f.circle.begin(w,f.rt) same(t.scene.id,"calmLoyal") same(t.stands,true)
    f.reach(t,"leave") same(f.circle.near(w,f.rt),nil)
end)
test("talking keeps the visit from ending under you",function()
    local f,w=setup() local e=f.visit("Hangout") f.rt.visit.leaveAt=w.t+1
    local t=f.circle.begin(w,f.rt) w.t+=20 f.circle.keep(w,t) assert(e.ends>w.t+20 and f.rt.visit.leaveAt>w.t)
    w.event=nil same(f.circle.valid(w,f.rt,t),false)
end)
test("a truce by talking is a real truce",function()
    local f,w=setup() w.rep=0 f.visit("Hangout") f.reach(f.circle.begin(w,f.rt),"truce") same(f.peace,1)
end)
test("someone you have a past with talks about that",function()
    local f,w=setup() w.rep=0 f.lead.grudge=2 f.visit("Reunion")
    local t=f.circle.begin(w,f.rt) same(t.scene.id,"past") f.reach(t,"truce") same(f.peace,1)
    f.lead.grudge=0 f.status="Truce" f.visit("Hangout") same(f.circle.begin(w,f.rt).scene.id,"friend")
end)
test("a family that wants out stops raiding you until you take from them",function()
    local f,w=setup() f.guard.trust=1
    f.visit("Hangout") f.reach(f.circle.begin(w,f.rt),"leave") assert(Known.has(w,"out"))
    f.visit("Hangout") same(f.circle.begin(w,f.rt).scene.id,"calmLoyal") -- the next step takes a day
    w.world+=86400
    f.visit("Hangout") f.reach(f.circle.begin(w,f.rt),"leave") assert(Known.has(w,"outtwo"))
    w.world+=86400
    local mine for i,b in ipairs(w.bases) do if b.owner~="M7" and b.owner~="Vacant" and not b.head.due and not b.vacantUntil then mine=i break end end
    w.bases[mine].owner="Crew" w.bases[mine].since=-1e6
    w.plan={site=mine,uid=w.bases[mine].head.uid,attacker="M7",at=w.world+9000}
    f.visit("Hangout") f.reach(f.circle.begin(w,f.rt),"pact")
    same(Known.sworn(w,"M7"),true) same(w.plan,nil)
    for n=1,40 do w.war,w.plan=nil,nil w.warAt=0 w.rng=n*977 f.S.contest(w,"M7") local x=w.plan or w.war
        assert(not x or w.bases[x.site].owner~="Crew","they broke the pact") end
    w.war,w.plan=nil,nil
    f.S.change(w,f.site,"Crew",w.bases[f.site].head.uid,"Dispute")
    same(Known.sworn(w,"M7"),false)
end)
test("another family never continues the first one's story",function()
    local f,w=setup() f.guard.trust=1
    f.visit("Hangout") f.reach(f.circle.begin(w,f.rt),"leave") w.world+=86400
    local e=f.visit("Hangout") e.owner="Kolt" f.rt.visit.actors[1].owner="Kolt"
    same(f.circle.begin(w,f.rt).scene.id,"calmLoyal")
end)
test("a wounded rival comes before your bodyguard",function()
    local f,w=setup() f.circle=Circle({S=f.S,groups=C.groups,open=f.people.open,talkable=function(h) return f.ents[h]~=nil end,status=function() end,wounded=function() return f.wounded end})
    same(f.circle.near(w,f.rt),"guard") f.wounded="rival" same(f.circle.near(w,f.rt),nil) same(f.circle.begin(w,f.rt),nil)
    f.wounded=nil same(f.circle.near(w,f.rt),"guard")
end)
test("letting go halfway keeps the story for the next try",function()
    local f,w=setup() local t=f.circle.begin(w,f.rt)
    f.circle.after(w,t,f.say(t,function(c) return c.to~=nil and not c.act and not c.lead end)) same(f.circle.near(w,f.rt),"guard")
    f.guard.trust=1 f.visit("Hangout") t=f.circle.begin(w,f.rt)
    f.circle.after(w,t,f.say(t,function(c) return c.to~=nil and not c.act and not c.lead end)) same(f.circle.near(w,f.rt),"lead")
    f.reach(t,"leave") same(f.circle.near(w,f.rt),nil)
end)
test("what you tell someone from your past stands after you walk away",function()
    for _,act in ipairs({"truce","enemy"}) do
        local f,w=setup() w.rep=0 f.lead.grudge=2 f.visit("Reunion") same(f.rt.visit.settled,nil)
        f.reach(f.circle.begin(w,f.rt),act) same(f.rt.visit.settled,true)
    end
end)
test("emptying someone's pockets pays exactly what was in them, once",function()
    for uid=1,6 do
        local f,w=setup() local t={uid=uid,name="N",owner="M7",site=f.site,trait="Bold",actor={identity={uid=uid},owner="M7"},items={{"x",choice={act="rob"}}},row=1}
        f.people.open(t) t.items={{"Your pockets.",choice={act="rob",to=nil}}} t.row=1
        local before=w.pending pcall(f.people.choose,t) same(w.pending-before,40+uid%5*15)
        t.items={{"Your pockets.",choice={act="rob"}}} t.row=1 pcall(f.people.choose,t) same(w.pending-before,40+uid%5*15)
    end
end)
print("circle tests done")
