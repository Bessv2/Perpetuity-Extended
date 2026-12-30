-- Five jobs where the men around the target came to kill him. John says so once
-- you have seen enough, and the job turns into a rescue.
local Systems,C,settings,_,_,Mail=table.unpack(require("../release/Extended/scripts/PerpetuityExtended"))
local Known=require("../release/Extended/scripts/lib/perpetuityextended_talks").known
local Twists=require("../src/twists")
local cases=require("../src/cases")
local letters=require("../src/dispatches")
local book=require("../src/leadbook")
local Search=require("../src/search")
local Steps=require("../src/steps")
local Chat=require("../src/chat")
local Lines=require("../src/lines")
local cfg=table.clone(settings)
cfg.hunts=true
local S=Systems(C,cfg)
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b).."\n     got "..tostring(a),2) end end
-- A campaign with this chapter's job taken.
local function campaign(chapter)
    local w=S.new(4242) w.options={} Mail.init(w) w.offerWorld=nil S.offer(w,0,0)
    while w.job.chapter<chapter do
        S.accept(w) w.job.hunt.found=true assert(S.completeHunt(w,w.job))
        w.world=w.offerWorld S.offer(w,0,0)
    end
    S.accept(w)
    return w,w.job
end
local function reload(w)
    local function clone(v) if type(v)~="table" then return v end local t={} for k,x in pairs(v) do t[k]=clone(x) end return t end
    local copy=clone(Mail.storage(w)) Mail.restore(copy) Mail.init(copy) assert(S.valid(copy)) return copy
end
-- The scene around him, with every person under our control.
local function scene(chapter)
    local w,j=campaign(chapter)
    local h=j.hunt
    local f={w=w,j=j,fights={},poses={},released=0,shown=true,seen=false,harm=false}
    local e={him={x=h.x,y=h.y,z=h.z}}
    f.e=e
    local rt={me="me",x=h.x,y=h.y+20,z=h.z,witnesses={}}
    f.rt=rt
    function f.party(losses)
        local g={job=j,hunt=h,world=w,lead="him",ready=true,anchor={x=h.x,y=h.y,z=h.z},actors={{h="him",slot=0,p=e.him}}}
        e.him.dead,e.him.down=nil,nil
        for i=1,h.guards do if not bit32.btest(losses or 0,bit32.lshift(1,i-1)) then
            local id="man"..i e[id]={x=h.x+3+i,y=h.y,z=h.z} table.insert(g.actors,{h=id,slot=i,p=e[id]})
        end end
        f.g=g
    end
    f.party()
    local party={clear=function() f.g=nil end,tick=function(_,job)
        local g=f.g if not g or (not g.ended and w.job~=g.job) then return nil end
        for _,a in ipairs(g.actors) do if a.slot>0 and e[a.h].dead then h.losses=bit32.bor(h.losses or 0,bit32.lshift(1,a.slot-1)) end end
        return g end}
    local people={sight=function() end,search=function() end}
    f.search=Search(S,rt,party,function(k,_,a)
            if k=="PED::IS_PED_INCAPACITATED" then return e[a].down==true end
            if k=="ENTITY::IS_ENTITY_ON_SCREEN" or k=="ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return f.shown end
            if k=="PLAYER::GET_PLAYER_WANTED_LEVEL" then return 0 end
            if k=="TASK::CLEAR_PED_TASKS" then f.fights[a]=nil end
        end,function(x) return e[x]~=nil end,function(x) return e[x].dead==true end,function(x) return e[x].x,e[x].y,e[x].z end,
        function(x,by) return by~=nil and e[x].hurt==by end,function(x) return e[x].hurt=="me" end,
        function(a,target) f.fights[a.h]=target a.against=target end,function() return f.seen end,function(x) return f.fights[x]=="me" end,
        function(g,lead) f.skip=g.skip return f.harm end,
        {start=function(g) f.released+=1 end,tick=function() return false end},
        {tick=function() end,view=function() end,can=function() return true end,lure=function() end,hide=function(g) f.poses[g.lead]=true end})
    function f.run(s) for _=1,math.floor(s*10+.5) do w.t+=.1 f.search.tick(w,people,.1,false,nil) end end
    function f.stop(how) for id,p in pairs(e) do if id~="him" then p[how]=true p.hurt="me" end end end
    return f
end

test("the five men, their clues and their letters all exist",function()
    local count=0
    for chapter,t in pairs(Twists) do
        count+=1 same(cases[chapter].name,t.name) assert(book[t.lead],t.lead)
        same(#t.tell,2) assert(t.tell[2]:find(t.name,1,true),"the alert must name him")
        for _,s in ipairs({t.tell[1],t.tell[2],t.saved,t.late,t.alive,t.dead}) do
            assert(#s<=235 and not s:find("[\128-\255]"),#s.." "..s)
            local low=" "..s:lower():gsub("[^%w']"," ").." "
            for _,word in ipairs({"god","gods","blood","client","clients","finch","reese","machine"}) do assert(not low:find(" "..word.." ",1,true),s) end
        end
        local usual,alive,dead=Mail.read(chapter*2),Mail.read(chapter*2,"saved"),Mail.read(chapter*2,"lost")
        same(usual[3],letters[chapter*2][3]) same(alive[1],usual[1]) same(alive[3],t.alive) same(dead[3],t.dead) same(alive[4],"John Dog")
    end
    same(count,5)
    same(Mail.read(2,"saved")[3],letters[2][3]) same(Mail.read(27,"saved")[3],letters[27][3])
end)
test("watching him for five seconds changes the job, and he can no longer be your target",function()
    local f=scene(14) f.run(2) assert(f.j.hunt.found and not f.j.hunt.twist)
    assert(not f.search.talker(f.w),"you could let him go to the men who want him dead")
    f.run(5) same(f.j.hunt.twist,"known") same(f.w.feed[1].letter,"twist") same(next(f.fights),nil)
    f.run(20) same(next(f.fights),nil)
end)
test("nothing gives it away on any other job",function()
    local f=scene(13) f.run(20) assert(f.j.hunt.found and not f.j.hunt.twist and f.search.talker(f.w)=="him")
    f.e.man1.hurt="me" f.run(1) same(f.fights.him,"me")
end)
test("stopping the men saves him, pays in full and teaches you what he knows",function()
    for _,how in ipairs({"dead","down"}) do
        local f=scene(14) f.run(6)
        local full=S.value(f.j,true)
        f.stop(how) f.seen=true f.run(4)
        local w=f.w
        assert(not w.job and w.reply.saved and not w.reply.late,how) same(w.reply.amount,full) same(w.reply.count,2)
        same(Known.free(w,14),"saved") assert(Known.has(w,"seven")) same(f.released,1) assert(not f.e.him.dead)
        same(w.reply.text,Mail.preview(28,"saved"))
        f.run(5) same(f.released,1) same(f.fights.him,nil)
        w=reload(w) same(Known.free(w,14),"saved") w.world=w.offerWorld S.offer(w,0,0) same(w.job.chapter,15)
    end
end)
test("a fight that starts first tells you as well, and he never fights you",function()
    local f=scene(20) f.j.bonuses={"quiet","clean"} f.shown=false f.e.man1.hurt="me" f.run(1)
    same(f.j.hunt.twist,"known") assert(f.j.hunt.found and f.fights.man1=="me" and f.fights.him==nil and f.poses.him)
    assert(f.j.flags.clean,"hurting his captors counted as a bystander") assert(f.skip.man1)
    f.harm=true f.run(1) assert(not f.j.flags.clean,"a bystander still counts")
end)
test("take too long and one of them turns on him",function()
    local f=scene(38) f.run(6) f.run(80) same(next(f.fights),nil) f.run(12)
    local after=0 for id,t in pairs(f.fights) do if t=="him" then after+=1 end end same(after,1) same(f.fights.man2,"me")
    f.e.man1.dead=true f.run(1) same(f.fights.man2,"him")
end)
test("crowding them starts it, but only if they see you",function()
    local f=scene(38) f.run(6) f.rt.x,f.rt.y=f.e.man1.x+4,f.e.man1.y f.run(2) same(next(f.fights),nil) f.seen=true f.run(1) same(f.fights.man1,"me")
end)
test("if he dies after the warning there is no fee, and the story goes on",function()
    for _,by in ipairs({"me","man1"}) do
        local f=scene(43) f.run(6) local w=f.w local pending,jobs=w.pending,w.jobs
        f.e.him.dead=true f.e.him.hurt=by f.run(1)
        assert(not w.job and not w.reply) same(w.retired.status,"Died") same(w.pending,pending) same(w.jobs,jobs) same(Known.free(w,43),"lost")
        w=reload(w) w.world=w.offerWorld S.offer(w,0,0) same(w.job.chapter,44)
    end
end)
test("killing him before John knows pays as agreed, and John owns the mistake",function()
    local f=scene(47) f.run(2) f.e.him.dead=true f.e.him.hurt="me" f.run(1)
    local w=f.w assert(not w.job and w.reply.late and not w.reply.saved and w.reply.amount>0) same(Known.free(w,47),nil)
end)
test("coming back later keeps the warning and the men you already stopped",function()
    local f=scene(47) f.run(6) f.e.man1.dead=true f.e.man1.hurt="me" f.run(1)
    f.w=reload(f.w) same(f.w.job.hunt.twist,"known") same(f.w.job.hunt.losses,1)
    f=scene(47) f.run(6) f.search.clear() f.party(1) f.run(4) same(f.rt.captors,f.j.hunt.guards-1) assert(f.w.job)
    f.stop("dead") f.run(4) assert(f.w.reply.saved)
end)
test("if nobody could be placed beside him, walking up to him is enough",function()
    local f=scene(43) f.run(6) f.search.clear() f.party(15) f.j.hunt.losses=nil f.rt.y+=25 f.run(5) assert(f.w.job)
    f.rt.y=f.j.hunt.y+8 f.run(1) assert(f.w.reply.saved)
end)
test("the step on screen, the letter card and John's answers follow",function()
    local f=scene(14) local steps=Steps({native={call=function() end}},function() end)
    f.w.options.searchTips=true f.run(2)
    local id,text=steps.step(f.w,f.rt) assert(id~="protect")
    f.run(5) f.rt.captors=2 id,text=steps.step(f.w,f.rt) same(id,"protect") same(text,"Protect Oscar Leal. Stop the 2 men around him.")
    f.rt.captors=1 _,text=steps.step(f.w,f.rt) same(text,"Protect Oscar Leal. Stop the last man around him.")
    f.rt.captors=0 _,text=steps.step(f.w,f.rt) assert(text:find("make sure he is safe",1,true))
    local card=steps.card(f.w,f.rt,{}) assert(card.strip[3][1]=="Protect Oscar Leal" and not table.concat(card.list," "):find("Kill",1,true))
    f.rt.x+=2000 id,text=steps.step(f.w,f.rt) same(id,"back") assert(text:find("in danger",1,true)) f.rt.x-=2000
    local chat=Chat({steps=steps,lines=Lines,twist=function(j) return S.hunts.twist(j) end,letter=Mail.read,work=function() end})
    same(chat.twist(f.j).say[1],Twists[14].tell[1])
    f.stop("down") f.run(4)
    local list=chat.report(f.w,f.w.reply,false) same(#list,1) same(list[1].label,"He's safe")
    local a=list[1].run(f.w) same(a.say[2],Twists[14].saved) assert(a.say[1]:find("Oscar Leal is safe",1,true)) assert(table.concat(a.story," "):find("Seven families had supper",1,true))
    f.w.reply.saved,f.w.reply.late=nil,true
    a=chat.report(f.w,f.w.reply,false)[1].run(f.w) same(a.say[2],Twists[14].late)
end)
print(n.." half the story tests")
