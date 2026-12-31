-- Asking people to join: strangers on the street, John's prospects, the odds,
-- and the doors of buildings you own.
local Circle=require("../src/talkcircle")
local Street=require("../src/talkstreet")
local Talk=require("../src/talk")
local Focus=require("../src/focustalk")
local Scenes=require("../src/scenerecruit")
local Chat=require("../src/chat")
local Team=require("../src/team")
local campaign=require("../src/sim")
local C=require("../src/catalog")
local cfg=require("../src/config")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function world(rep)
    local S=campaign(C,cfg)
    local w=S.new(91)
    w.rep=rep or 0 w.pending=500 w.options=w.options or {}
    return S,w
end
local serial=9000
local function local_(name) serial+=1 return {uid=serial,name=name or "Ana Ruiz",owner="Civilian",role="Local",status="Met",site=0,female=true} end
test("the odds are low on the street, lower for better people, and John's are as before",function()
    local S,w=world(0)
    for g,n in ipairs({18,12,8,4}) do same(S.recruit.odds(w,{grade=g}),n) same(S.recruit.odds(w,{grade=g,paid=true}),n+10) end
    same(S.recruit.odds(w,{prospect=true}),50) same(S.recruit.odds(w,{met=true,grade=4}),100)
    w.rep=25
    for g,n in ipairs({38,29,23,16}) do same(S.recruit.odds(w,{grade=g}),n) end
    same(S.recruit.odds(w,{prospect=true}),95)
end)
test("most people are Common, few are Elite, whatever their temperament",function()
    local S,w=world(0)
    for t=0,4 do
        local n={0,0,0,0}
        for uid=t+5,100000,5 do local g=S.recruit.grade(uid) n[g]+=1 end
        for g,want in ipairs({60,26,11,3}) do assert(math.abs(n[g]/200-want)<1.5,t.." / "..g.." / "..n[g]/200) end
    end
    same(S.recruit.grade(4294967296+123456),S.recruit.grade(4294967296+123456))
end)
test("asking hires about as often as it says, and only once each",function()
    local yes,want=0,0
    local S,w=world(5)
    for _=1,4000 do
        local r=local_()
        local g=S.recruit.grade(r.uid)
        want+=S.recruit.odds(w,{grade=g})/100
        local ok=S.recruit.ask(w,r,{})
        if ok then yes+=1 same(#w.crew,1) same(w.crew[1].grade,g) assert(w.crew[1].female) w.crew=nil else same(ok,false) assert(S.recruit.refused(w,r.uid)) end
    end
    assert(math.abs(yes-want)<90,yes.." / "..want)
end)
test("stats run from terrible to good, and Rare is what everyone had before",function()
    local S=world(0) local M=S.crew
    for _,trait in ipairs({"Bold","Cautious","Loyal","Hotheaded","Resourceful"}) do
        local last
        for g=1,4 do
            local p={trait=trait,trust=1,grade=g}
            local _,money,defense=M.role(p)
            local now={M.guardHealth(p),M.guardAim(p),money,defense}
            if last then for k=1,4 do assert(now[k]>=last[k],trait.." / "..g.." / "..k) end assert(now[1]>last[1]) end
            last=now
            same(M.perk(p),g>=3) p.trust=5 same(M.perk(p),true)
        end
        local a,b={trait=trait,trust=2},{trait=trait,trust=2,grade=3}
        same(M.guardHealth(a),M.guardHealth(b)) same(M.guardAim(a),M.guardAim(b))
        local _,x,y=M.role(a) local _,u,v=M.role(b) same(x,u) same(y,v)
    end
    local _,money=M.role({trait="Cautious",trust=1,grade=1}) assert(money<8,"a Common manager should not earn their wage")
end)
test("somebody keeps their rarity, and the talk shows it",function()
    local S,w=world(25)
    local r=local_() S.recruit.ask(w,r,{met=true})
    local g=w.crew[1].grade same(g,S.recruit.grade(r.uid))
    assert(S.crew.release(w,r.uid)) assert(S.recruit.ask(w,r,{met=true})) same(w.crew[1].grade,g)
    same(S.recruit.label({grade=1}),"Common") same(S.recruit.label({}),nil)
end)
test("John only sends Rare people",function()
    local S,w=world(3) w.options.quick=true
    for _=1,20 do
        w.prospect,w.prospectAt=nil,w.t
        local q=assert(S.recruit.tick(w)) same(S.recruit.grade(q.uid),3)
        assert(S.crew.offer(w,select(2,S.recruit.prospect(w))).grade==3)
    end
end)
test("a full crew can't be asked into",function()
    local S,w=world(25)
    while not S.recruit.full(w) do S.recruit.ask(w,local_(),{met=true}) end
    same(#S.crew.list(w),S.crew.limit)
    local ok,why=S.recruit.ask(w,local_(),{met=true}) same(ok,nil) same(why,"Your crew is full.")
end)
test("every line fits and no scene has a loose end",function()
    local n=0
    for trait,s in pairs(Scenes) do
        n+=1
        local bad=Talk.check(s,{}) assert(#bad==0,table.concat(bad,"\n"))
        for _,node in pairs(s.nodes) do
            assert(#node.say<=190 and not node.say:find("[\128-\255]"),trait)
            for _,c in ipairs(node.ask) do assert(#c[1]<=46,c[1]) assert(#(c.note or "")<=26) end
        end
    end
    same(n,5)
end)
local function street(rep,answer)
    local S,w=world(rep)
    local p={uid=7001,name="Ana Ruiz",trait="Bold"}
    local f={S=S,w=w,a={h="ana",identity=p,owner="Civilian"},joins=0}
    f.people=Street({S=S,w=w,memory={},history=function() return {} end,canSpare=function() end,spared=function() end,
        join=function(t,paid) f.joins+=1 f.paid=paid if answer==nil then return nil,"Your crew is full." end return answer end})
    f.circle=Circle({S=S,groups=C.groups,open=f.people.open,status=function() end,talkable=function() return true end,stranger=function() return f.a end})
    f.rt={me="me",focusHeld=true}
    return f
end
local function pick(f,t,act,paid)
    for i,x in ipairs(t.items) do if x.choice.act==act and (x.choice.paid==true)==(paid==true) then t.row=i return f.people.choose(t) end end
    error("not offered: "..act)
end
test("someone on the street can be asked, says yes or no, and you see the odds",function()
    local f=street(2,true)
    same(f.circle.near(f.w,f.rt),"ana") same(f.rt.askWho,"ana")
    local t=f.circle.begin(f.w,f.rt)
    local g=f.S.recruit.grade(7001) local n=f.S.recruit.odds(f.w,{grade=g})
    same(t.group,f.S.recruit.grades[g].name) same(t.items[1].note,n.."% chance") same(t.items[2].note,(n+10).."% chance") assert(f.circle.valid(f.w,f.rt,t))
    local e=pick(f,t,"join") same(e.joined,true) same(t.node,"yes") same(f.w.pending,500)
    f=street(2,false) t=f.circle.begin(f.w,f.rt)
    e=pick(f,t,"join",true) same(e.joined,false) same(t.node,"no") same(f.paid,true) same(f.w.pending,400)
    f=street(2,nil) t=f.circle.begin(f.w,f.rt)
    e=pick(f,t,"join",true) assert(e.refused) same(t.node,"open") same(f.w.pending,500)
end)
test("nobody is asked unless you hold, want to and have room",function()
    local f=street(2,true)
    f.rt.focusHeld=false assert(not f.circle.near(f.w,f.rt)) same(f.rt.askWho,nil)
    f.rt.focusHeld=true f.w.options.recruit=false assert(not f.circle.near(f.w,f.rt))
    f.w.options.recruit=nil f.w.event={approached=true,kind="Deal"} assert(not f.circle.near(f.w,f.rt))
    f.w.event=nil assert(f.circle.near(f.w,f.rt))
    f.S.recruit.ask(f.w,{uid=7001,name="Ana Ruiz",owner="Civilian",role="Local",status="Met"},{}) -- any answer
    if f.S.recruit.refused(f.w,7001) then assert(not f.circle.near(f.w,f.rt)) end
end)
test("a stranger takes a longer hold than someone who wants to talk",function()
    local down=true
    local focus=Focus({log=function() end,pad=function() return down end,key=function() return false end,call=function(name,_,...)
        if name:find("IS_PED_ARMED") then return false end
        if name:find("INTERACTION_TARGET") then buffer.writestring(select(2,...),0,string.rep("a",16)) return true end
    end})
    local h=string.rep("a",16)
    local function hold(ask)
        down=false focus.tick({t=0,options={}},{},.1) down=true
        local rt={talker=h,askWho=ask} local s=0
        repeat s+=.1 until focus.tick({t=0,options={}},rt,.1) or s>5
        same(rt.focusHeld,true)
        return s
    end
    assert(hold(nil)<.45) local s=hold(h) assert(s>1.1 and s<1.4,s)
    assert(Focus.words({pad="LT",ask=true}):find("ask them to join"))
end)
test("John finds somebody at a calm pace, and lets them go after a while",function()
    for _,quick in ipairs({true,false}) do
        local S,w=world(0) w.options.quick=quick
        local at={}
        local start=w.t
        for _=1,7200 do w.t+=1 if S.recruit.tick(w) then table.insert(at,w.t-start) S.recruit.answer(w,w.prospect.uid,false) end end
        if quick then assert(at[1]<130 and #at>=11,#at) else assert(at[1]>=300 and #at>=4 and #at<=5,#at) end
    end
    local S,w=world(0) w.options.quick=true
    while not S.recruit.tick(w) do w.t+=1 end
    w.t+=2701 S.recruit.tick(w) same(w.prospect,nil)
    w.t+=5000 w.features={sites=false} same(S.recruit.tick(w),nil) same(S.recruit.prospect(w),nil)
end)
test("the Recruit page asks John's prospect at the odds it shows",function()
    local joined,refused=0,0
    for seed=1,60 do
        local S=campaign(C,cfg) local w=S.new(seed) w.rep=2 w.options=w.options or {}
        w.prospectAt=w.t S.recruit.tick(w)
        local uid=w.prospect.uid
        local journal={introductions=function() return {} end,lookup=function() end}
        local t=Team.open(w,S,C,journal) same(t.tab,1) same(t.rows[1].id,uid)
        local v={} Team.view(v,t,w,S,C,journal) assert(v.team.rows[1].note:find("54%%"),v.team.rows[1].note)
        Team.input(t,w,S,C,journal,0,0,true) assert(t.msg:find("54%% chance"),t.msg)
        local ok=Team.input(t,w,S,C,journal,0,0,true)
        same(w.prospect,nil)
        if ok then joined+=1 same(#w.crew,1) else refused+=1 assert(t.msg:find("said no")) end
    end
    assert(joined>=20 and refused>=15,joined.." / "..refused)
end)
test("John writes about each prospect once, and the button asks them",function()
    local T=require("../src/smalltalk")
    local S,w=world(2) w.chat=nil w.options={chat="useful",quick=true}
    w.prospectAt=w.t S.recruit.tick(w)
    local quiet=false
    local chat=Chat({name="John Dog",sites=C.sites,groups=C.groups,player=C.player,wars=function() return false end,quiet=function() return quiet end,
        runs=function() end,land=function() return 0 end,prospect=S.recruit.prospect,recruit=S.recruit.answer})
    chat.touch(w) w.t+=200
    quiet=true same(chat.start(w,{},nil,nil,nil,function() return quiet end),nil)
    quiet=false w.t+=2
    local n=chat.start(w,{},nil,nil,nil,function() return quiet end)
    assert(n.say[1]:find(w.prospect.name,1,true) and n.say[2]:find("54%%")) same(#n.asks,2)
    for _,s in ipairs(n.say) do assert(#s<=240) end
    w.t+=5 local again=chat.start(w,{},nil,nil,nil,function() return false end)
    assert(not again or not again.say[1]:find(w.prospect.name,1,true))
    local r=n.asks[1].run(w,{}) assert(#r.say[1]>0) same(w.prospect,nil)
    for _,k in ipairs({"Cautious","Loyal","Bold","Hotheaded","Resourceful"}) do assert(T.good[k]) end
end)
