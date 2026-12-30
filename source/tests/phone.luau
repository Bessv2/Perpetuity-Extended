-- John Dog's conversation in GTA's own Messages app.
local Phone=require("../src/phone")
local Steps=require("../src/steps")
local Lines=require("../src/lines")
local Talk=require("../src/smalltalk")
local pretend=require("./lib/vise-phone")
local Incognito=require("../src/incognito")
Incognito.slice=math.huge -- his pictures at once, except where a test says so
local passed=0
local function test(name,fn)
    fn()
    passed+=1
    print("PASS "..name)
end
local function same(got,want)
    if type(got)=="table" then got=table.concat(got," | ") end
    if got~=want then error("expected "..tostring(want).."\n     got "..tostring(got),2) end
end
local OFFER="Kill Len Massey at Status Auto Imports. $1,250. My letter has the rest."
local GO="Go to Status Auto Imports and search the area."
local function setup(change)
    local f={logs={},answers={}}
    f.vise={native={call=function(name) error("unknown native "..name) end}}
    f.phone=pretend(f.vise)
    if change then change(f) end
    function f.make(uid)
        return {uid=uid or 7,name="Len Massey",fee=1250,reward=300,active=false,bonuses={"quiet"},flags={quiet=true},
            hunt={label="Status Auto Imports",x=0,y=0,z=0,radius=140,found=false,guards=2,
                field="northwest of the pin, about halfway out",street="Ocean Drive"}}
    end
    f.w={t=100,world=43200,options={names=2,searchTips=true,alerts=true,texts=true,chat="jobs"},job=nil}
    f.rt={x=1000,y=0,z=0}
    f.ui={open=false}
    f.on=true
    f.words=function(s) return s end
    -- The same outcomes as S.accept and S.pass.
    function f.accept() f.w.job.active=true return true end
    function f.pass()
        local j=f.w.job
        f.w.retired=if j.active then {name=j.name,status="Abandoned"} else j
        f.w.retired.status=if j.active then "Abandoned" else "Passed"
        f.w.job=nil
    end
    function f.kill()
        f.w.reply={uid=f.w.job.uid,amount=1250}
        f.w.retired={name=f.w.job.name,status="Completed"}
        f.w.job=nil
    end
    local log=function(s) table.insert(f.logs,s) end
    local steps=Steps(f.vise,log)
    f.john=Phone(f.vise,log,{name="John Dog",steps=steps,lines=Lines,show=function(s) return f.words(s) end,
        enabled=function(w,key) assert(key=="contracts") return f.on end,
        answer=function(j,yes)
            assert(j==f.w.job and not j.active,"answered the wrong job")
            table.insert(f.answers,j.uid..(if yes then " yes" else " no"))
            if f.refuse then return false end
            if yes then f.accept() else f.pass() end
            return true
        end,
        luring=function() return f.can==true end,lure=function() f.lured=(f.lured or 0)+1 return not f.stuck end,
        work=function() f.asked=(f.asked or 0)+1 return "Give me fifteen minutes." end})
    f.john.know({about=function(j) return f.about end,quiet=function() return f.ui.open or f.hot==true end})
    function f.run(seconds)
        for _=1,math.floor((seconds or .1)*10+.5) do f.w.t+=.1 f.john.tick(f.w,f.rt,f.ui) end
    end
    function f.id()
        for id,c in pairs(f.phone.contacts) do if c.name=="John Dog" then return id end end
    end
    function f.chat() local c=f.id() and f.phone.chat(f.id()) return c and c.bubbles or {} end
    function f.replies() local c=f.id() and f.phone.chat(f.id()) return c and c.replies or {} end
    -- What the runtime does when a letter arrives: true means no popup.
    function f.offer(uid) f.w.job=f.make(uid) return f.john.offer(f.w,f.rt,f.ui) end
    -- Tap an answer and wait until he has written back. The phone stays open.
    function f.pick(label) f.phone.pick(f.id(),label) f.run(6) end
    function f.close() f.phone.close() f.run(1) end
    function f.last(n) local c=f.chat() return c[#c-(n or 0)] end
    return f
end

test("other messages can use GTA's own notification",function()
    local f=setup() f.run()
    local before=#f.phone.notices
    assert(f.john.notice("Turf war","Fishing Shacks\n   M7  vs  Kingfishers","0:40 left"))
    assert(#f.phone.notices==before+1)
    local n=f.phone.notices[#f.phone.notices]
    assert(n.title=="Turf war" and n.text=="Fishing Shacks M7 vs Kingfishers. 0:40 left",n.text)
    f.words=function(s) return (s:gsub("Fishing","Bait")) end
    f.john.notice("Bait","Fishing Shacks") assert(f.phone.notices[#f.phone.notices].text=="Bait Shacks")
    f.john.notice("Long",string.rep("a",600)) assert(#f.phone.notices[#f.phone.notices].text<=240)
    local quiet=setup(function(q) q.vise.native.call=function() error("unknown native") end end)
    assert(not quiet.john.notice("Turf war","Fishing Shacks"),"a refused notification has to stay on screen")
end)
-- One line for his texts, one for his app, and neither again.
local function once(f)
    local seen={}
    for _,s in ipairs(f.logs) do assert(not seen[s],"logged twice: "..s) seen[s]=true end
    assert(#f.logs>=1 and #f.logs<=2)
end
local OFFERED="I'll do it | What pays extra? | Not now"
local WORKING="What now? | What pays extra?"
local FREE="Any work? | Heard anything? | How are you, John?"
local function taken(f) local s=f.last() assert(s:sub(-#GO)==GO and #s>#GO,s) end
test("a new job arrives as a text you can answer",function()
    local f=setup() f.run()
    same(#f.chat(),0)
    assert(f.offer()) f.run()
    same(f.chat(),OFFER)
    same(f.replies(),OFFERED)
    same(#f.phone.notices,1)
    same(f.phone.notices[1].title,"John Dog") same(f.phone.notices[1].text,OFFER)
    f.run(20) same(#f.chat(),1) same(#f.phone.notices,1)
end)

test("asking about a job does not take it",function()
    local f=setup() f.about={life="He runs a temp agency.",lie="He sells their signatures."} f.offer() f.run()
    same(f.replies(),"I'll do it | Who are they? | What pays extra? | Not now")
    f.pick("Who are they?")
    same(f.last(2),"me: Who are they?") same(f.last(1),"He runs a temp agency.") same(f.last(),"He sells their signatures. Count on two guards.")
    f.pick("What pays extra?") same(f.last(),"Stay unseen. $300.")
    same(#f.answers,0) assert(f.w.job and not f.w.job.active) same(f.replies(),"I'll do it | Who are they? | What pays extra? | Not now")
    f.pick("I'll do it") same(f.answers,"7 yes") taken(f)
end)

test("I'll do it takes the job and gets the first step",function()
    local f=setup() f.offer() f.run() f.phone.pick(f.id(),"I'll do it") f.run(.3)
    -- He needs a moment. There is nothing to tap while he writes.
    same(f.chat(),OFFER.." | me: I'll do it") same(f.replies(),"") f.run(6)
    same(f.answers,"7 yes") assert(f.w.job.active)
    same(#f.chat(),3) taken(f)
    same(f.replies(),WORKING)
    same(#f.phone.notices,1)
end)

test("an answer alerts you only when the phone is away",function()
    local f=setup() f.offer() f.run() f.phone.pick(f.id(),"What pays extra?") f.run(.2) f.phone.close() f.run(6)
    same(#f.phone.notices,2) same(f.phone.notices[2].text,"Stay unseen. $300.")
end)

test("Not now passes and leaves the everyday answers",function()
    local f=setup() f.offer() f.run() f.pick("Not now")
    same(f.answers,"7 no") assert(not f.w.job)
    same(f.chat(),OFFER.." | me: Not now | I understand. Someone always has plans. Two hours, then.")
    same(f.replies(),FREE)
end)

test("the same job offered again is a new text",function()
    local f=setup() f.offer() f.run() local j=f.w.job f.pick("Not now") f.run(5)
    j.status=nil f.w.job=j
    assert(f.john.offer(f.w,f.rt,f.ui)) f.run()
    same(f.chat()[4],OFFER) same(f.replies(),OFFERED)
    same(#f.phone.notices,2)
end)

test("John can draw the target out once you know the routine",function()
    local f=setup() f.w.job=f.make() f.run() f.pick("I'll do it") same(f.replies(),WORKING)
    f.can=true f.run(2) same(f.replies(),WORKING.." | Get them alone") f.pick("Get them alone")
    same(f.lured,1) local c=f.chat() same(c[#c-1],"me: Get them alone") assert(c[#c]:find("One guard at most",1,true),c[#c])
    f.can=false f.run(2) same(f.replies(),WORKING)
    f.can=true f.stuck=true f.run(2) f.pick("Get them alone") c=f.chat() assert(c[#c]:find("Not now",1,true),c[#c])
end)
test("What now? gives the current step, even with Job guidance off",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it")
    f.w.options.searchTips=false
    f.rt.x=0 f.pick("What now?")
    same(f.chat()[4],"me: What now?")
    same(f.chat()[5],"Find Len Massey. Look from within 25 m or use binoculars.")
    f.w.job.hunt.found=true f.pick("What now?")
    same(f.chat()[7],"Kill Len Massey. Bonus: stay unseen.")
    same(f.replies(),WORKING)
end)

test("answering in the F3 menu updates the phone",function()
    local f=setup() f.offer() f.run() f.accept() f.run(6)
    same(#f.chat(),3) same(f.chat()[2],"me: I'll do it") taken(f) same(f.replies(),WORKING)
    f=setup() f.offer() f.run() f.pass() f.run(6)
    same(f.chat(),OFFER.." | me: Not now | I understand. Someone always has plans. Two hours, then.") same(f.replies(),FREE)
    same(#f.answers,0)
end)

local PAID="Job done. Get clear. $1,250 arrives in BuckMe at 9 AM."
local function killed(flags)
    local f=setup() f.offer() f.run() f.pick("I'll do it") f.close() f.kill()
    if flags then f.w.reply.bonuses,f.w.reply.flags={"quiet","clean"},flags end
    f.run(1) return f
end
test("you tell him it's done, and he answers",function()
    local f=killed({quiet=true,clean=true})
    same(f.replies(),"It's done | It's done. Nobody saw a thing.") local n=#f.chat() same(n,3)
    f.pick("It's done") same(f.last(2),"me: It's done") same(f.last(1),PAID) assert(table.find(Lines.pools.john.perfect,f.last()),f.last())
    same(f.replies(),FREE) f.close() f.run(400) same(f.replies(),FREE)
end)
test("the second answer fits what happened",function()
    local f=killed({clean=true}) same(f.replies(),"It's done | It's done. Somebody saw me.")
    f.pick("It's done. Somebody saw me.") same(f.last(1),"Then we will both be hoping for a bad memory.") same(f.last(),PAID)
    f=killed({quiet=true}) same(f.replies(),"It's done | It's done. It got messy.")
    -- Nothing is known about how it went: only the plain answer.
    f=killed() same(f.replies(),"It's done")
end)
test("a bonus that is still open settles before the second answer shows",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it") f.close() f.kill()
    f.w.reply.bonuses,f.w.reply.flags={"quiet","clean"},{quiet=true,clean=true} f.w.clean={uid=7} f.run(1)
    same(f.replies(),"It's done")
    -- You got away clean: the bonus is paid, and he can hear about it.
    f.w.clean=nil f.w.reply.amount=1550 f.run(2) same(f.replies(),"It's done | It's done. Nobody saw a thing.")
    f.pick("It's done") assert(f.last(1):find("$1,550",1,true),f.last(1))
end)
test("he asks when you say nothing, but not in the middle of trouble",function()
    local f=killed({quiet=true,clean=true}) f.hot=true f.run(60) same(#f.chat(),3) same(#f.phone.notices,1)
    f.hot=false f.run(2) same(#f.chat(),4) assert(table.find(Talk.asking,f.last()),f.last()) same(#f.phone.notices,2)
    same(f.replies(),"It's done | It's done. Nobody saw a thing.")
    -- No answer. The money never depended on it.
    f.run(250) assert(table.find(Talk.heard,f.last(1)),f.last(1)) same(f.last(),PAID) same(f.replies(),FREE) same(#f.phone.notices,3)
end)
test("a new letter settles an unsaid It's done first",function()
    local f=killed({quiet=true,clean=true}) assert(f.offer(8)) f.run()
    assert(table.find(Talk.heard,f.last(2)),f.last(2)) same(f.last(1),PAID) same(f.last(),OFFER) same(f.replies(),OFFERED)
end)
test("giving up a job, and letting someone go",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it") f.pass() f.run(6)
    same(f.last(),"Contract closed.") same(f.replies(),FREE)
    local function freed(deal)
        f=setup() f.offer() f.run() f.pick("I'll do it") f.w.retired={name=f.w.job.name,status="Let go",said="I hear our friend went home.",deal=deal} f.w.job=nil f.run(6)
        same(f.last(),"I hear our friend went home.")
    end
    freed() same(f.replies(),"They had a reason | It won't happen again | Any work?") f.pick("They had a reason") assert(f.last():find("separate drawer",1,true)) same(f.replies(),FREE)
    freed(800) same(f.replies(),"It was a good offer | You'd have done the same | Any work?")
end)

test("an old answer never counts for a new job",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it")
    -- What now? and I'll do it are both the first button.
    f.phone.pick(f.id(),"What now?")
    f.kill() f.w.job=f.make(8)
    f.john.offer(f.w,f.rt,f.ui) f.run(2)
    same(f.answers,"7 yes") assert(not f.w.job.active)
    same(f.replies(),OFFERED)
    f.phone.pick(f.id(),"I'll do it") f.phone.pick(f.id(),"I'll do it") f.run(2)
    same(f.answers,"7 yes | 8 yes")
    -- The offer changed in the same moment the player answered it.
    f=setup() f.offer() f.run() f.phone.pick(f.id(),"I'll do it")
    f.w.job=f.make(8) f.run(2)
    same(#f.answers,0) assert(not f.w.job.active)
end)

test("a refused answer leaves the offer open",function()
    local f=setup() f.offer() f.run() f.refuse=true f.pick("I'll do it") f.run(3)
    same(#f.answers,1) same(f.chat(),OFFER) same(f.replies(),OFFERED)
    f.refuse=false f.pick("I'll do it") assert(f.w.job.active)
end)

test("calling him gets the current step by text",function()
    local f=setup() f.run()
    f.phone.press(f.id()) f.run()
    same(f.chat(),"Give me fifteen minutes.") same(#f.phone.notices,1)
    f.run(10) f.offer() f.run() f.phone.press(f.id()) f.run()
    same(f.chat()[3],OFFER) same(f.replies(),OFFERED) same(#f.answers,0)
    f.run(10) f.pick("I'll do it") f.phone.press(f.id()) f.phone.press(f.id()) f.phone.press(f.id()) f.run(2)
    same(#f.chat(),6) same(f.chat()[6],GO) same(f.replies(),WORKING)
    same(f.phone.notices[#f.phone.notices].text,GO)
end)

test("selecting him without calling sends nothing",function()
    local f=setup() f.offer() f.run() f.phone.press(f.id(),"select") f.run(2)
    same(#f.chat(),1) same(#f.phone.notices,1)
end)

test("between jobs you can ask for work",function()
    local f=setup() f.offer() f.run() f.pick("Not now") same(f.replies(),FREE)
    f.pick("Any work?") same(f.asked,1)
    local c=f.chat() same(c[#c],"Give me fifteen minutes.") same(c[#c-1],"me: Any work?") same(f.replies(),FREE)
    f.offer(8) f.run() same(f.replies(),OFFERED)
    f=setup() f.run() f.phone.press(f.id()) f.run() same(f.asked,1) same(f.replies(),FREE)
end)
test("answers he never got disappear after a while, and the everyday ones return",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it") f.close()
    f.w.retired={name=f.w.job.name,status="Let go",said="I hear our friend went home."} f.w.job=nil f.run(200)
    same(f.replies(),"They had a reason | It won't happen again | Any work?") f.run(120) same(f.replies(),FREE)
end)
test("one alert, never two",function()
    -- The menu is open: the popup waits for it to close, so the text is silent.
    local f=setup() f.ui.open=true
    assert(not f.offer()) f.run() same(f.chat(),OFFER) same(#f.phone.notices,0)
    -- GTA refuses the alert.
    f=setup() f.phone.alerts=false
    assert(not f.offer()) f.run() same(f.chat(),OFFER)
    -- Brief alerts are off, so the runtime never asks.
    f=setup() f.w.job=f.make() f.run() same(f.chat(),OFFER) same(#f.phone.notices,0)
end)

test("the phone may not be ready yet",function()
    local f=setup(function(f) f.phone.ready=false end)
    assert(not f.offer()) f.run(8) assert(not f.id())
    f.phone.ready=true f.run(6)
    same(f.chat(),OFFER) same(f.replies(),OFFERED) same(#f.phone.notices,0)
end)

test("no phone, no problem",function()
    local changes={
        function(f) f.phone.supported=false end,
        function(f) f.vise.gameui=nil end,
        function(f) f.vise.gameui.phone={} end,
        function(f) f.vise.gameui.phone.contact_add=function() error("broken") end end,
    }
    for _,change in ipairs(changes) do
        local f=setup(change)
        assert(not f.offer()) f.run(30) once(f) f.john.reset() f.john.off()
    end
    -- The contact works but texts do not.
    local f=setup(function(f) f.phone.missing=true end)
    assert(not f.offer()) f.run(30) once(f) f.john.reset() f.john.off()
end)

test("texts that fail are tried again with the latest news only",function()
    local f=setup() f.run() f.phone.sms=false
    assert(not f.offer()) f.run(3) f.accept() f.run(3)
    f.phone.sms=true f.run(12)
    same(#f.chat(),2) same(f.chat()[1],"me: I'll do it") taken(f) same(f.replies(),WORKING)
end)

test("loading a save starts again with the latest text",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it")
    f.phone.pick(f.id(),"What now?") f.phone.close()
    f.john.reset() f.w.t=5 f.w.job=f.make(3) f.run()
    same(f.chat(),OFFER) same(f.replies(),OFFERED) same(f.answers,"7 yes")
    f.john.reset() f.w.job=f.make(4) f.w.job.active=true f.run()
    same(f.chat(),GO) same(f.replies(),WORKING)
    f.john.reset() f.w.job=nil f.run()
    same(#f.chat(),0) same(#f.phone.notices,1)
    local rows=0 for _ in pairs(f.phone.contacts) do rows+=1 end same(rows,1)
end)

test("many loads never use up the places all mods share",function()
    local f=setup() f.run()
    for n=1,40 do f.w.job=f.make(n) f.run() f.john.reset() end
    f.w.job=f.make(50) f.run()
    assert(#f.phone.places<=7,#f.phone.places)
    same(f.chat()[#f.chat()],OFFER) same(f.replies(),OFFERED)
    -- Opening Messages frees them.
    f.phone.openChat(f.id()) f.run() f.phone.close() f.john.reset() f.w.job=f.make(51) f.run()
    same(f.chat(),OFFER)
end)

-- No two bubbles may turn into the same words, and the newest is always right.
local function readable(f)
    assert(#f.chat()<=16) local c=f.phone.chat(f.id()) local seen={}
    for _,row in ipairs(c.rows) do assert(not seen[row.slot],"two texts share their words") seen[row.slot]=true end
end
test("a long session stays readable, whether or not you put the phone away",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it") f.close()
    for _=1,100 do f.pick("What now?") same(f.last(),GO) readable(f) f.close() same(f.replies(),WORKING) readable(f) end
    assert(#f.phone.places<=3,#f.phone.places) same(#f.logs,0)
    -- In one sitting he says good-bye before the conversation is full.
    f=setup() f.offer() f.run() f.pick("I'll do it") local n=0
    while #f.replies()>0 do n+=1 assert(n<9,"never full") f.pick("What now?") readable(f) end
    assert(n>=4,n) assert(table.find(Talk.bye,f.last()),f.last()) f.run(30) same(f.replies(),"") readable(f)
    f.close() same(f.replies(),WORKING) assert(#f.chat()<=4) f.pick("What now?") same(f.last(),GO)
end)
test("a letter can always be answered, even in a full conversation",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it") for _=1,3 do f.pick("What now?") end f.kill() f.run(3) f.w.job=f.make(9) f.run(3)
    assert(table.find(f.replies(),"I'll do it") and table.find(f.replies(),"Not now"),table.concat(f.replies()," | ")) f.pick("I'll do it") same(f.answers,"7 yes | 9 yes")
end)

test("a letter leaves room for every question, however full it was",function()
    for before=0,12 do
        local f=setup() f.about={life="He runs a temp agency.",lie="He sells their signatures."} f.offer() f.run() f.pick("I'll do it") f.close()
        for _=1,before do f.phone.press(f.id()) f.run(6) end
        f.kill() f.run(2) f.offer(8) f.run(2)
        local texts=0
        for _,q in ipairs({"Who are they?","What pays extra?","Who are they?","What pays extra?","I'll do it"}) do
            if table.find(f.replies(),q) then f.pick(q) readable(f) texts+=1 end
        end
        same(f.answers,"7 yes | 8 yes") assert(texts>=3,before..": "..texts) f.run(10) readable(f)
        f.close() same(f.replies(),WORKING)
    end
end)
test("another mod wiping every text brings back his latest",function()
    local f=setup() f.offer() f.run() f.phone.wipe() f.run(1)
    same(f.chat(),OFFER) same(f.replies(),OFFERED)
    -- Once read, VISE gives no sign of it. A call starts the conversation again.
    f.phone.openChat(f.id()) f.run() f.phone.wipe() f.run(3) same(#f.chat(),0)
    f.phone.press(f.id()) f.run() same(f.last(),OFFER) same(f.replies(),OFFERED)
end)

test("other mods' contacts and texts are never touched",function()
    local f=setup()
    local other=f.vise.gameui.phone.contact_add("Someone Else",nil,nil,nil,false)
    local b=buffer.create(4) buffer.writestring(b,0,"Hey")
    f.vise.native.call("VISE::_SMS_SEND","u32,buf,i32,u32->u32",other,b,0,0)
    f.offer() f.run() f.pick("I'll do it") f.kill() f.run() f.phone.close() f.john.reset() f.john.off()
    same(f.phone.chat(other).bubbles,"Hey") assert(f.phone.contacts[other])
end)

test("turning his texts off removes him, and on brings him back",function()
    local f=setup() f.offer() f.run() f.w.options.texts=false f.run()
    assert(not f.id()) for _,c in ipairs(f.phone.places) do assert(not c.active) end
    f.w.job=nil f.run() assert(not f.offer()) f.run() assert(not f.id())
    f.w.options.texts=nil f.run() same(f.chat(),OFFER) same(#f.phone.notices,1)
    f.on=false f.run() assert(not f.id())
end)

test("texts use the names on the player's map",function()
    local f=setup() f.words=function(s) return (s:gsub("Status Auto Imports","Miami Imports"):gsub("BuckMe","Cash App")) end
    f.offer() f.run() f.pick("I'll do it") f.kill() f.run() f.pick("It's done")
    same(f.chat()[1],"Kill Len Massey at Miami Imports. $1,250. My letter has the rest.")
    assert(f.chat()[3]:find("Go to Miami Imports and search the area.",1,true))
    same(f.chat()[5],"Job done. Get clear. $1,250 arrives in Cash App at 9 AM.")
    same(f.phone.notices[1].text,f.chat()[1])
end)

test("no text gives away the direction, and long ones are cut cleanly",function()
    local f=setup() f.offer() f.run() f.pick("I'll do it")
    f.rt.x=0 f.pick("What now?") f.phone.press(f.id()) f.run() f.w.job.hunt.found=true f.pick("What now?")
    for _,m in ipairs(f.phone.log) do
        assert(not m.text:find("northwest",1,true) and not m.text:find("the pin",1,true) and not m.text:find("Ocean Drive",1,true),m.text)
    end
    f=setup() f.w.job=f.make() f.w.job.name=string.rep("é",150).."\nLen" f.run()
    local s=f.chat()[1]
    assert(#s<=240 and #s>=238 and utf8.len(s))
end)

test("older officer jobs stay out of the phone",function()
    local f=setup() f.w.job={uid=1,name="Officer",fee=500,site=3,active=false,bonuses={},flags={}}
    assert(not f.john.offer(f.w,f.rt,f.ui)) f.run() same(#f.chat(),0)
end)

test("each text wears its own picture, and his row keeps his face",function()
    local f=setup() f.offer() f.run()
    local function row() return f.phone.shots[f.phone.contacts[f.id()].icon].name end
    local function chat() return f.phone.shots[f.phone.chat(f.id()).picture].name end
    local function wears(mood) same(chat(),"perpetuity_john_"..mood) same(row(),"perpetuity_john_dog") end
    local shot=f.phone.shots[f.phone.contacts[f.id()].icon] same(shot.width,128) same(shot.height,128)
    wears("letter") same(f.phone.shots[f.phone.notices[1].picture].name,"perpetuity_john_letter")
    f.pick("I'll do it") wears("go")
    f.can=true f.run(2) f.pick("Get them alone") wears("hush")
    f.stuck=true f.run(2) f.pick("Get them alone") wears("later")
    f.pick("What now?") wears("go")
    -- He never picks up. The answer comes with him on the line.
    f.phone.press(f.id()) f.run() wears("call") same(f.phone.shots[f.phone.notices[2].picture].name,"perpetuity_john_call")
    f.close() f.kill() f.run() f.pick("It's done") wears("paid") f.close()
    f.pick("Any work?") wears("peek")
    f.close() f.offer(8) f.run() wears("letter") f.pick("Not now") wears("later") f.close()
    f.offer(9) f.run() f.pick("I'll do it") f.pass() f.run(6) wears("closed")
    -- A few pictures, each loaded once and only when needed. All mods share 64.
    local n=0 for _ in pairs(f.phone.shots) do n+=1 end assert(n<=10,n)
    f=setup() f.run() n=0 for _ in pairs(f.phone.shots) do n+=1 end assert(n<=2,n)
    -- The mod's other notices are not from him.
    f.john.notice("Turf war","Fishing Shacks") same(f.phone.notices[1].picture,0)
end)

test("one refused picture leaves his face",function()
    local f=setup(function(q)
        local draw=q.vise.gameui.picture_rgba
        q.vise.gameui.picture_rgba=function(name,...) if name=="perpetuity_john_letter" then return false,"out_of_memory" end return draw(name,...) end
    end)
    assert(f.offer()) f.run() same(f.chat(),OFFER)
    same(f.phone.shots[f.phone.chat(f.id()).picture].name,"perpetuity_john_dog") same(f.phone.shots[f.phone.notices[1].picture].name,"perpetuity_john_dog") same(#f.logs,0)
end)

test("texts work without a picture, and it is added when VISE is ready",function()
    local f=setup(function(q) q.phone.pictures="unavailable" end)
    assert(f.offer()) f.run() same(f.chat(),OFFER) same(f.phone.notices[1].picture,0)
    local id=f.id() assert(not f.phone.contacts[id].icon)
    f.phone.pictures=true f.run(12)
    assert(f.phone.contacts[id].icon,"never added") same(f.id(),id) same(#f.logs,0)
    f.pick("I'll do it") same(f.phone.shots[f.phone.chat(id).picture].name,"perpetuity_john_go")
    for _,change in ipairs({function(q) q.phone.pictures=false end,function(q) q.vise.gameui.picture_rgba=nil end,
        function(q) q.vise.gameui.picture_rgba=function() error("broken") end end}) do
        f=setup(change) assert(f.offer()) f.run(30) same(f.chat(),OFFER) assert(#f.logs<=1) -- the app needs a picture, his texts do not
    end
end)
test("his pictures are made in small steps, and a text waits for its own",function()
    Incognito.slice=4000
    local f=setup() f.run(.1) assert(f.id(),"his row must not wait") same(#f.chat(),0)
    f.offer() same(#f.chat(),0) f.run(3) same(f.chat(),OFFER)
    local shots=0 for _ in pairs(f.phone.shots) do shots+=1 end f.run(12) local all=0 for _ in pairs(f.phone.shots) do all+=1 end
    assert(shots<all and all>=9,shots.." then "..all)
    -- While VISE says later, he writes without one.
    f=setup() f.vise.gameui.picture_rgba=function() return nil,"unavailable" end f.offer() f.run(4) same(f.chat(),OFFER)
    Incognito.slice=math.huge
end)
test("payday between the job and your It's done",function()
    local f=setup() f.w.receipt={at=1,amount=5} f.w.pending=1250 f.offer() f.run() f.pick("I'll do it") f.close() f.kill()
    f.w.reply.bonuses,f.w.reply.flags={},{} f.run(1)
    f.w.receipt={at=2,amount=1250} f.w.pending=0 f.run(1) f.pick("It's done")
    assert(f.last(1):find("in BuckMe already",1,true),f.last(1))
    -- Another payday that didn't hold this money changes nothing.
    f=setup() f.w.receipt={at=1,amount=5} f.w.pending=1250 f.offer() f.run() f.pick("I'll do it") f.close() f.kill() f.run(1)
    f.w.receipt={at=2,amount=9} f.run(1) f.pick("It's done") assert(f.last()==PAID or f.last(1)==PAID,f.last())
end)
print(passed.." phone tests")
