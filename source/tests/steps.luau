-- What the player is told to do next, in Contracts and on GTA's objective line.
local Steps=require("../src/steps")
local files=require("../src/cases")
local venues=require("../src/venues")
local passed=0
local function test(name,fn)
    fn()
    passed+=1
    print("PASS "..name)
end
local function same(got,want)
    if got~=want then error("expected "..tostring(want).."\n     got "..tostring(got),2) end
end
local letter=" The letter ends with directions."
-- A small stand-in for the campaign, the player and VISE.
local function setup()
    local f={shown={},cleared={},logs={},answer=true}
    local ids=0
    f.vise={native={call=function(name,sig,a,b)
        if f.missing then error("unknown native") end
        if name=="VISE::_SHOW_OBJECTIVE" then
            assert(sig=="buf,i32->u32" and type(a)=="buffer")
            local size=buffer.len(a)
            assert(size>=2 and size<=256 and buffer.readu8(a,size-1)==0,"text needs 1 to 255 bytes and a NUL")
            f.tries=(f.tries or 0)+1
            if not f.answer then return 0 end
            ids+=1
            table.insert(f.shown,{text=buffer.readstring(a,0,size-1),ms=b,id=ids})
            return ids
        end
        assert(name=="VISE::_CLEAR_OBJECTIVE" and sig=="u32->b")
        table.insert(f.cleared,a)
        return true
    end}}
    f.job={uid=7,name="Len Massey",fee=1250,reward=300,active=false,bonuses={"quiet","clean"},
        flags={quiet=true,clean=true,cold=true,fast=true},
        hunt={label="Status Auto Imports",x=0,y=0,z=0,radius=140,found=false,guards=2}}
    f.w={t=100,job=f.job,options={names=2,searchTips=true}}
    f.rt={x=1000,y=0,z=0}
    f.ui={open=false,tab=1,pane="actions",choice=0}
    f.guide=Steps(f.vise,function(s) table.insert(f.logs,s) end)
    function f.step() return f.guide.step(f.w,f.rt) end
    function f.text() local _,s=f.step() return s end
    function f.body() local c=f.guide.card(f.w,f.rt,f.ui) return c and c.body end
    function f.run(seconds)
        for _=1,math.floor((seconds or .1)*10+.5) do
            f.w.t+=.1
            f.guide.tick(f.w,f.rt,f.ui)
        end
    end
    function f.last() local n=f.shown[#f.shown] return n and n.text end
    return f
end

test("the objective line uses the names on the player's map",function()
    local f=setup()
    f.guide=Steps(f.vise,print,function(s) return (s:gsub("Status Auto Imports","Miami Imports"):gsub("BuckMe","Cash App")) end)
    f.job.active=true f.run()
    same(f.last(),"Go to Miami Imports and search the area.")
    -- Contracts changes the names as it draws. Never hand it changed words.
    same(f.body(),"Go to Status Auto Imports and search the area."..letter)
    f.w.reply={uid=7,amount=1250} f.w.job=nil f.run()
    same(f.last(),"Job done. Get clear. $1,250 arrives in Cash App at 9 AM.")
end)

test("the whole job is a list with the current step marked",function()
    local f=setup()
    local function now() local c=f.guide.card(f.w,f.rt,f.ui) return c.at,c.list[c.at],c.list end
    local at,s,all=now()
    assert(at==1 and #all==4) same(s,"Take the job for $1,250")
    f.job.active=true at,s=now() assert(at==2) same(s,"Search Status Auto Imports")
    f.rt.x=0 at,s=now() assert(at==2,"still searching")
    f.job.hunt.found=true at,s,all=now() assert(at==3) same(s,"Kill Len Massey") same(all[4],"Get clear, get paid at 9 AM")
end)

test("every state has one plain step",function()
    local f=setup()
    same(f.step(),"offer")
    same(f.text(),"Kill Len Massey for $1,250. Take the job to start.")
    same(f.body(),f.text())
    same(f.guide.card(f.w,f.rt,f.ui).title,"What to do")
    f.job.active=true
    same(f.step(),"go")
    same(f.text(),"Go to Status Auto Imports and search the area.")
    same(f.body(),f.text()..letter)
    f.rt.x=100
    same(f.step(),"find")
    same(f.text(),"Find Len Massey. Look from within 25 m or use binoculars.")
    same(f.body(),f.text()..letter)
    f.w.options.names=1
    -- Binoculars name nobody while labels are off.
    same(f.step(),"find")
    same(f.text(),"Find Len Massey. Look from within 25 m.")
    f.w.options.names=2
    f.job.hunt.found=true
    same(f.step(),"kill")
    same(f.text(),"Kill Len Massey. Bonus: stay unseen, harm nobody else.")
    same(f.body(),f.text())
    f.job.bonuses={"cold","study"}
    f.job.flags.study=true
    same(f.step(),"study")
    same(f.text(),"Watch Len Massey unseen for 5 seconds from 18 to 85 m away, or make the kill now.")
    f.job.scouted=true
    same(f.step(),"kill")
    same(f.text(),"Kill Len Massey. Bonus: get no wanted stars.")
end)

test("only a target worth following asks you to follow, and it is never the only way",function()
    local f=setup() f.job.active=true f.job.hunt.found=true f.rt.x=0 same(f.step(),"kill")
    f.rt.follow={left=2} same(f.step(),"follow2") assert(f.text():find("^Optional: follow Len Massey to 2 stops") and f.text():find("make the kill now",1,true),f.text())
    f.rt.follow={left=1} same(f.step(),"follow1") assert(f.text():find("one more stop",1,true))
    f.rt.follow={left=1,lost=true} same(f.step(),"followlost") f.rt.follow=nil same(f.step(),"kill")
end)

test("a target you found and left behind sends you back",function()
    local f=setup()
    f.job.active=true f.job.hunt.found=true f.rt.x=0 same(f.step(),"kill")
    -- Following them around the block is still the job.
    f.rt.x=270 same(f.step(),"kill")
    f.rt.x=280 same(f.step(),"back") same(f.text(),"Go back to Status Auto Imports and kill Len Massey.")
    assert(f.body():find("directions",1,true)) f.rt.x=240 same(f.step(),"back") f.rt.x=190 same(f.step(),"kill")
    -- What counts is where they were seen last, not the pin.
    f.rt.x=900 f.job.hunt.lastX,f.job.hunt.lastY=880,0 same(f.step(),"kill")
end)
test("What pays extra? never says that nothing is left while finding them still pays",function()
    local f=setup() f.job.active=true f.job.bonuses={"identify"} f.job.flags={identify=true}
    same(f.guide.extras(f.job),"Find the target before you strike. $300.")
    f.job.hunt.found=true assert(f.guide.extras(f.job):find("Nothing extra is left",1,true))
end)
test("lost bonuses drop out",function()
    local f=setup()
    f.job.active=true f.job.hunt.found=true f.rt.x=0
    f.job.flags.quiet=false
    same(f.text(),"Kill Len Massey. Bonus: harm nobody else.")
    f.job.flags.clean=false
    same(f.text(),"Kill Len Massey.")
    f.job.bonuses={"fast","study"}
    f.job.flags.study=false
    same(f.step(),"kill")
    same(f.text(),"Kill Len Massey. Bonus: finish within 90 seconds of contact.")
    -- Identifying the target already earned this one.
    f.job.bonuses={"identify","quiet"}
    f.job.flags.identify=true
    same(f.text(),"Kill Len Massey.")
end)

test("the bodyguard bonus is mentioned before it is lost",function()
    local f=setup()
    f.job.active=true
    f.job.bonuses={"quiet","solo"}
    f.job.flags.solo=true
    same(f.text(),"Go to Status Auto Imports and search the area.")
    f.rt.guard={}
    same(f.text(),"Go to Status Auto Imports and search the area. Bonus: no bodyguard.")
    f.rt.x=0
    same(f.text(),"Find Len Massey. Look from within 25 m or use binoculars. Bonus: no bodyguard.")
    f.job.flags.solo=false
    same(f.text(),"Find Len Massey. Look from within 25 m or use binoculars.")
    f.job.flags.solo=true f.job.hunt.found=true
    same(f.text(),"Kill Len Massey. Bonus: stay unseen, no bodyguard.")
end)

test("the edge of the area does not flicker",function()
    local f=setup()
    f.job.active=true
    f.rt.x=141 same(f.step(),"go")
    f.rt.x=140 same(f.step(),"find")
    f.rt.x=199 same(f.step(),"find")
    f.rt.x=201 same(f.step(),"go")
    f.rt.x=141 same(f.step(),"go")
    -- The next job starts fresh, even inside the ring left by this one.
    f.rt.x=100 same(f.step(),"find")
    f.rt.x=150
    f.w.job=table.clone(f.job)
    f.w.job.uid=8 f.w.job.hunt=table.clone(f.job.hunt)
    same(f.step(),"go")
    f.rt.x=nil same(f.step(),"go")
end)

test("no step gives away the direction",function()
    local f=setup()
    f.job.hunt.field="northwest of the pin, about halfway out"
    f.job.hunt.street="Ocean Drive"
    local function check()
        for _,s in ipairs({f.text(),f.body()}) do
            assert(not s:find("northwest",1,true) and not s:find("the pin",1,true) and not s:find("Ocean Drive",1,true),s)
        end
    end
    check()
    f.job.active=true check()
    f.rt.x=0 check()
    f.w.options.names=1 check()
    f.job.hunt.found=true check()
end)

test("all fifty jobs fit",function()
    local pairsOf={{"quiet","clean"},{"cold","fast"},{"fast","study"},{"fast","solo"},{"clean","identify"}}
    assert(#files==50 and #venues==50)
    local card,line=0,0
    for _,p in ipairs(files) do
        for _,v in ipairs(venues) do
            for _,b in ipairs(pairsOf) do
                local f=setup()
                local j=f.job
                j.name,j.hunt.label,j.fee,j.bonuses=p.name,v.label,25000,b
                f.rt.guard={}
                for _,k in ipairs(b) do j.flags[k]=true end
                local function measure() card=math.max(card,#f.body()) line=math.max(line,#f.text()) end
                measure() j.active=true measure() f.rt.x=0 measure()
                f.w.options.names=1 measure()
                j.hunt.found=true measure() j.scouted=true measure()
            end
        end
    end
    print("     longest card "..card.." bytes, longest line "..line.." bytes")
    assert(line<=255)
    -- Notes about an earlier meeting start where a fourth line of the card would be.
    assert(card<=116,"card may run past three lines")
end)

test("gang site jobs keep their old hints",function()
    local f=setup()
    f.job.hunt=nil f.job.active=true
    same(f.step(),nil) same(f.body(),nil)
    f.run(5) same(#f.shown,0)
    f.w.job=nil
    same(f.step(),nil) same(f.body(),nil)
end)

test("the line shows once per step and again after Contracts closes",function()
    local f=setup()
    f.run(3) same(#f.shown,0) -- An offer already has its own alert.
    f.ui.open=true f.job.active=true
    f.run(3) same(#f.shown,0)
    f.ui.open=false
    f.run(60)
    same(#f.shown,1) same(f.last(),"Go to Status Auto Imports and search the area.") same(f.shown[1].ms,10000)
    f.rt.x=0 f.run(60)
    same(#f.shown,2) same(f.last(),"Find Len Massey. Look from within 25 m or use binoculars.")
    -- Closing another tab is quiet. Closing Contracts repeats the step.
    f.ui.open=true f.ui.tab=3 f.run(1) f.ui.open=false f.run(5)
    same(#f.shown,2)
    f.ui.open=true f.ui.tab=1 f.run(1) f.ui.open=false f.run(5)
    same(#f.shown,3)
    -- Talking to someone holds a new step until the conversation ends.
    f.run(20) f.ui.talk={} f.job.hunt.found=true f.run(5)
    same(#f.shown,3)
    f.ui.talk=nil f.run(1)
    same(#f.shown,4) same(f.last(),"Kill Len Massey. Bonus: stay unseen, harm nobody else.")
    -- A lost bonus corrects a visible line for the time it has left.
    f.run(3) f.job.flags.quiet=false f.run(1)
    same(#f.shown,5) same(f.last(),"Kill Len Massey. Bonus: harm nobody else.")
    assert(f.shown[5].ms>5000 and f.shown[5].ms<7000,f.shown[5].ms)
    f.run(20) f.job.flags.clean=false f.run(5)
    same(#f.shown,5)
    f.w.job=nil f.w.reply={uid=7,amount=1250} f.run(30)
    same(#f.shown,6) same(f.last(),"Job done. Get clear. $1,250 arrives in BuckMe at 9 AM.")
end)

test("a story objective is left alone",function()
    local f=setup()
    f.job.active=true f.answer=false
    f.run(1) same(f.tries,1)
    f.run(4) same(f.tries,3)
    f.run(120)
    assert(f.tries>=14 and f.tries<=17,"gave up after "..f.tries)
    same(#f.shown,0) same(#f.cleared,0)
    f.answer=true f.run(30) same(#f.shown,0)
    f.answer=false f.rt.x=0 f.run(3)
    f.answer=true f.run(3)
    same(#f.shown,1) same(f.last(),"Find Len Massey. Look from within 25 m or use binoculars.")
end)

test("abandoned and lost targets never say Job done",function()
    local f=setup()
    f.job.active=true f.run(1) same(#f.shown,1)
    f.w.reply={uid=3,amount=900} -- The receipt from the job before.
    f.w.job=nil f.run(20)
    same(#f.shown,1) same(f.cleared[1],f.shown[1].id)
    f.w.reply=nil
    f.w.job=table.clone(f.job) f.w.job.uid=9 f.run(1) same(#f.shown,2)
    f.w.job=nil f.run(20)
    same(#f.shown,2) same(#f.cleared,2)
end)

test("a loaded job shows its step",function()
    local f=setup()
    f.job.active=true f.job.hunt.found=true f.rt.x=0
    f.run(1)
    same(#f.shown,1) same(f.last(),"Kill Len Massey. Bonus: stay unseen, harm nobody else.")
    -- A receipt that was already in the save is not news.
    local g=setup()
    g.w.job=nil g.w.reply={uid=7,amount=1250} g.run(5)
    same(#g.shown,0)
end)

test("a missing native logs once and keeps the card",function()
    local f=setup()
    f.job.active=true f.missing=true
    f.run(5) f.rt.x=0 f.run(5) f.guide.clear() f.run(5)
    same(#f.logs,1) same(#f.shown,0)
    same(f.body(),"Find Len Massey. Look from within 25 m or use binoculars."..letter)
end)

test("guidance off clears the line and hides the card",function()
    local f=setup()
    f.job.active=true f.run(1) same(#f.shown,1)
    f.w.options.searchTips=false
    same(f.body(),nil)
    f.run(5) f.rt.x=0 f.run(5)
    same(#f.shown,1) same(#f.cleared,1)
    -- Finishing a job with guidance off stays quiet after it is back on.
    f.w.job=nil f.w.reply={uid=7,amount=1250} f.run(1)
    f.w.options.searchTips=true f.run(5)
    same(#f.shown,1)
    f.w.job=f.job f.run(1)
    same(#f.shown,2)
end)

test("clear resets, so the step shows again after a story mission",function()
    local f=setup()
    f.job.active=true f.run(1)
    f.guide.clear() same(#f.cleared,1)
    f.guide.clear() same(#f.cleared,1)
    f.run(1)
    same(#f.shown,2) same(f.shown[2].text,f.shown[1].text)
end)

test("a finished step cannot come back after its timer",function()
    -- GTA keeps the words after hiding them. Take them off when the job ends.
    local f=setup()
    f.job.active=true f.run(20)
    same(#f.cleared,0)
    f.w.job=nil f.w.reply={uid=7,amount=1250}
    f.run(5) same(f.last(),"Job done. Get clear. $1,250 arrives in BuckMe at 9 AM.") same(#f.cleared,0)
    f.run(10) same(f.cleared[1],f.shown[2].id)
    f.run(20) same(#f.shown,2) same(#f.cleared,1)
    local g=setup()
    g.job.active=true g.run(20) g.guide.clear()
    same(g.cleared[1],g.shown[1].id)
end)

test("a change in the last instant cannot pin the line",function()
    -- VISE keeps a line up until it is cleared when the time is zero.
    local f=setup()
    f.job.active=true f.job.hunt.found=true
    f.guide.tick(f.w,f.rt,f.ui)
    f.w.t+=9.9999 f.job.flags.quiet=false
    f.guide.tick(f.w,f.rt,f.ui)
    for _,row in ipairs(f.shown) do assert(row.ms>0,"line would never expire") end
end)

test("retry messages keep their place",function()
    local f=setup()
    f.job.active=true f.ui.open=true
    assert(f.body())
    f.ui.choice=1 same(f.body(),nil)
    f.ui.choice=0 assert(f.body())
    f.ui.retryJob=f.job f.ui.retryUntil=f.w.t+5 same(f.body(),nil)
    f.w.t+=6 assert(f.body())
    -- Before the job starts, the second button is NO, not Retry spawn.
    f.job.active=false f.ui.choice=1 assert(f.body())
end)
print("PASS "..passed.." job guidance tests")
