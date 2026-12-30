-- John Dog's own app on GTA's phone, and the page it opens.
local App=require("../src/johnapp")
local Steps=require("../src/steps")
local pretend=require("./lib/vise-phone")
local Incognito=require("../src/incognito")
Incognito.slice=math.huge -- his icon at once
local passed=0
local function test(name,fn) fn() passed+=1 print("PASS "..name) end
local function same(got,want) if got~=want then error("expected "..tostring(want).."\n     got "..tostring(got),2) end end
local function setup(change)
    local f={logs={},answers={}}
    f.vise={native={call=function(name) error("unknown native "..name) end}}
    f.phone=pretend(f.vise)
    if change then change(f) end
    f.w={t=100,jobs=4,options={names=2,searchTips=true},job=nil}
    f.rt={x=1000,y=0,z=0} f.ui={open=false} f.on=true
    function f.make(uid) return {uid=uid or 7,name="Len Massey",fee=1250,reward=300,active=false,bonuses={"quiet","clean"},flags={quiet=true,clean=true},
        hunt={label="Status Auto Imports",x=0,y=0,z=0,radius=140,found=false,guards=2}} end
    local log=function(s) table.insert(f.logs,s) end
    f.o={name="John Dog",steps=Steps(f.vise,log),
        enabled=function() return f.on end,passed=function() return "Two hours, then." end,
        answer=function(j,yes)
            table.insert(f.answers,j.uid..(if yes then " yes" else " no"))
            if f.refuse then return false end
            if yes then j.active=true else f.w.job=nil end
            return true
        end,
        luring=function() return f.can==true end,lure=function() return not f.stuck end,
        work=function() f.asked=(f.asked or 0)+1 return "Give me fifteen minutes." end}
    f.app=App(f.vise,log,f.o)
    function f.run(seconds) for _=1,math.floor((seconds or .1)*10+.5) do f.w.t+=.1 f.app.tick(f.w,f.rt,f.ui) end end
    function f.tile() for id,a in pairs(f.phone.apps) do if a.name=="perpetuity_john_dog" then return id,a end end end
    function f.launch() f.phone.launch((f.tile())) f.run() if f.ui.app then f.view() end end
    function f.view() return f.app.view(f.ui,f.w,f.rt) end
    function f.press(b) return f.app.press(f.w,f.rt,f.ui,b) end
    function f.labels() local t={} for _,a in ipairs(f.view().actions) do table.insert(t,a.button.." "..a.label) end return table.concat(t," | ") end
    return f
end

test("his tile is on the home screen with his picture",function()
    local f=setup() f.run()
    local id,a=f.tile() assert(id) same(a.label,"John Dog") assert(f.phone.shots[a.icon]) same(a.dot,false)
    local own=Incognito.painter(128,22,require("../src/johnmoods").app)()
    assert(buffer.tostring(f.phone.shots[a.icon].pixels)==buffer.tostring(own),"the app has its own icon")
    f.run(20) local n=0 for _ in pairs(f.phone.apps) do n+=1 end same(n,1)
end)
test("a dot shows while a job waits unread",function()
    local f=setup() f.w.job=f.make() f.run() local _,a=f.tile() same(a.dot,true)
    f.launch() same(a.dot,false) assert(f.ui.app)
    f.app.close(f.w,f.ui) f.run(1) same(a.dot,false)
    f.w.job=f.make(8) f.run() same(a.dot,true) f.w.job.active=true f.run() same(a.dot,false)
end)
test("a waiting job can be taken there",function()
    local f=setup() f.w.job=f.make() f.run() f.launch()
    local v=f.view() same(v.status,"Job waiting") same(v.title,"Len Massey") same(v.place,"Status Auto Imports")
    same(v.pay,"$1,250") same(v.extra,"Up to $600 more in bonuses")
    same(f.labels(),"A Take the job | X Not now | Y Who is it?")
    f.press("A") same(f.answers[1],"7 yes") same(f.view().status,"On the job")
    same(f.labels(),"A Set GPS | Y More") same(f.view().text,"Go to Status Auto Imports and search the area.")
    same(f.press("A").gps,f.w.job)
end)
test("not now passes and shows what he says",function()
    local f=setup() f.w.job=f.make() f.run() f.launch() f.press("X")
    same(f.answers[1],"7 no") local v=f.view() same(v.status,"Between jobs") same(v.text,"Two hours, then.") same(v.said,true) same(f.labels(),"A Any work?")
    f.press("A") same(f.asked,1) same(f.view().text,"Give me fifteen minutes.")
    f.refuse=true f.w.job=f.make(9) f.view() f.press("X") assert(f.w.job) same(f.view().status,"Job waiting")
end)
test("a new job on an open page is never answered by a press meant for the last one",function()
    local f=setup() f.w.job=f.make() f.run() f.launch() f.view()
    f.w.job=f.make(8) f.press("A") same(#f.answers,0) f.view() f.press("A") same(f.answers[1],"8 yes")
end)
test("get them alone appears only when it can work",function()
    local f=setup() f.w.job=f.make() f.w.job.active=true f.run() f.launch() same(f.labels(),"A Set GPS | Y More")
    assert(not f.press("X")) f.can=true same(f.labels(),"A Set GPS | X Get them alone | Y More")
    f.press("X") assert(f.view().text:find("Somewhere quiet",1,true))
    f.stuck=true f.press("X") assert(f.view().text:find("Not now",1,true))
    f.w.job.hunt.found=true same(f.view().status,"Target found")
end)
test("nothing on the page needs the menu",function()
    local T=require("../src/smalltalk")
    local f=setup() f.w.job=f.make() f.o.about=function() return {life="He runs a temp agency.",lie="He signs loans in their names."} end
    f.o.where=function() return "I'd start north of the shop." end f.o.near=function() return true end f.o.retry=function() f.tries=(f.tries or 0)+1 return not f.no,f.no end
    f.o.there=function() return f.seen==true end f.o.drop=function(j) assert(j==f.w.job) f.w.job=nil return true end
    f.run() f.launch() same(f.view().text,"He signs loans in their names.") f.press("Y") same(f.view().text,"He runs a temp agency. He signs loans in their names. Count on 2 guards.")
    f.press("A") same(f.labels(),"A Set GPS | Y More") f.press("Y") same(f.labels(),"A What now? | X I can't find them | Y Drop the job")
    f.press("A") same(f.view().text,"Go to Status Auto Imports and search the area. I'd start north of the shop.") same(f.labels(),"A Set GPS | Y More")
    f.press("Y") f.press("X") same(f.tries,1) same(f.view().text,T.look)
    f.no="Get closer first." f.press("Y") f.press("X") same(f.view().text,"Get closer first.") f.seen=true f.press("Y") f.press("X") same(f.tries,2) same(f.view().text,T.there)
    f.press("Y") f.press("Y") assert(f.w.job) same(f.view().text,T.drop) same(f.labels(),"A What now? | X I can't find them | Y Yes, drop the job")
    f.press("A") f.press("Y") f.press("Y") assert(f.w.job,"asking something else starts over") assert(f.press("Y").dropped) same(f.view().status,"Between jobs") same(f.view().text,T.dropped)
end)
test("the page closes with the phone, or when GTA's selection moves",function()
    local f=setup() f.run() f.launch() assert(f.app.valid(f.ui))
    f.phone.open=false assert(not f.app.valid(f.ui))
    f=setup() f.run() f.launch() f.phone.focus,f.phone.stock=nil,true assert(not f.app.valid(f.ui))
    -- An unreadable selection isn't a moved one.
    f=setup() f.run() f.launch() f.phone.focus=nil assert(f.app.valid(f.ui))
    f.vise.gameui.phone.screen_state=nil assert(f.app.valid(f.ui))
end)
test("presses on the page never open it again",function()
    local f=setup() f.run() local id=f.tile() f.launch() same(f.phone.overlay,id)
    f.phone.apps[id].launches=3 f.run() f.app.close(f.w,f.ui) same(f.phone.overlay,nil)
    f.phone.apps[id].launches=1 f.run(.3) assert(not f.ui.app) f.run(1) f.launch() assert(f.ui.app)
end)
test("nothing opens over another screen",function()
    for _,busy in ipairs({{open=true},{talk={}},{busy=true}}) do
        local f=setup() f.run() f.ui=busy f.launch() assert(not f.ui.app)
        f.ui={open=false} f.run(1) assert(not f.ui.app,"an old press opened it later")
    end
end)
test("the map can open the same page without a phone",function()
    local f=setup(function(q) q.phone.home=false end) f.w.job=f.make() f.run()
    f.app.open(f.w,f.ui,"map") f.view() assert(f.ui.app and f.app.valid(f.ui)) f.press("A") same(f.answers[1],"7 yes") f.app.close(f.w,f.ui) assert(not f.ui.app)
end)
test("the page from the map stays open with his texts off",function()
    local f=setup() f.w.job=f.make() f.w.options.texts=false f.run() f.app.open(f.w,f.ui,"map") f.run(1) assert(f.ui.app)
    f.on=false f.run() assert(not f.ui.app)
end)
test("phones without apps lose nothing",function()
    for _,change in ipairs({function(f) f.phone.home=false end,function(f) f.vise.gameui.phone={} end,function(f) f.vise.gameui=nil end,
        function(f) f.phone.pictures=false end,function(f) f.vise.gameui.phone.app_dot=nil end}) do
        local f=setup(change) f.w.job=f.make() f.run(30) assert(#f.logs<=1) f.app.reset(f.ui) f.app.off(f.w,f.ui)
    end
    local f=setup(function(q) q.phone.ready=false end) f.run(8) assert(not f.tile()) f.phone.ready=true f.run(6) assert(f.tile())
end)
test("the switch removes the tile and brings it back",function()
    local f=setup() f.run() f.launch() f.w.options.texts=false f.run() assert(not f.tile() and not f.ui.app)
    f.w.options.texts=nil f.run() assert(f.tile()) f.on=false f.run() assert(not f.tile())
end)
test("other mods' jobs say who sent them",function()
    local f=setup()
    f.w.job=f.make() f.w.job.added={client="Vera"} f.run() f.launch()
    same(f.view().client,"For Vera")
end)
test("an older officer job still opens the page",function()
    local f=setup() f.w.job={uid=1,name="Officer",fee=500,reward=50,site=3,active=true,bonuses={},flags={}} f.run() f.launch()
    same(f.view().title,"Officer") same(f.labels(),"A Set GPS | Y More")
end)
test("his icon is made in small steps, and VISE saying later loses nothing",function()
    Incognito.slice=4000
    local f=setup() f.run(.1) assert(not f.tile(),"the icon was made in one go") f.run(3) assert(f.tile() and #f.logs==0)
    f=setup(function(q) q.phone.ready=false end) f.run(8) f.phone.ready=true f.run(6) assert(f.tile())
    Incognito.slice=math.huge
end)
test("everything VISE says about the phone's place on screen is used",function()
    local f=setup() f.run() f.launch() f.vise.gameui.phone.screen_rect=function() return .1,.2,.3,.4 end
    same(table.concat(f.view().rect," "),"0.1 0.2 0.3 0.4")
end)
print(passed.." app tests")
