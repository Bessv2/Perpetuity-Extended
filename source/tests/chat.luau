-- What John brings up on his own, and what he answers between jobs.
local Chat=require("../src/chat")
local T=require("../src/smalltalk")
local Steps=require("../src/steps")
local Lines=require("../src/lines")
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b).."\n     got "..tostring(a),2) end end
local function setup()
    local f={}
    f.runs={rows={},hot="low",lines=function() return f.runs.rows end,heat=function() return f.runs.hot end,supplier=function() return f.runs.lender and {place=f.runs.lender} end}
    f.o={name="John Dog",steps=Steps({native={call=function() end}},function() end),lines=Lines,work=function() return "Patience." end,
        sites={{label="Fishing Shacks",x=0,y=0},{label="Brickworks",x=500,y=0},{label="Old Pier",x=9000,y=0}},groups={M7={label="M7"},KF={label="Kingfishers"},CREW={label="Your crew"}},player="CREW",
        wars=function() return true end,raidTime=function(w) return if w.plan.at then "9:00 PM" else "Pending" end,raidWait=function() return "3 hours 5 minutes from now" end,
        land=function() return f.land or 0 end,runs=function() return f.runs end,gps=function(i) f.pin=i return not f.lost end,quiet=function() return f.hot==true end,
        about=function() end}
    f.c=Chat(f.o)
    f.w={t=100,world=43200,options={chat="all"},jobs=0,pending=0,banked=0,crew={},bases={{owner="CREW",head={uid=1}},{owner="M7",head={uid=2}},{owner="KF",head={uid=3}}}}
    f.rt={x=0,y=0}
    -- Everything he writes on his own within a time.
    function f.run(seconds,stage,j,since)
        local got={}
        for _=1,seconds do
            f.w.t+=1
            local s=f.c.start(f.w,f.rt,stage,j,since,f.o.quiet)
            if s then f.c.touch(f.w) table.insert(got,{at=f.w.t,say=s.say,asks=s.asks,mood=s.mood}) end
        end
        return got
    end
    function f.ask(label) for _,c in ipairs(f.c.standing(f.w,f.rt,f.stage,f.w.job)) do if c.label==label then return c.run(f.w,f.rt) end end error("no "..label) end
    return f
end
test("every text fits a bubble, every answer fits a button, and nothing is used twice",function()
    local seen,chats=0,{}
    local function text(s,most)
        s=s:gsub("{(%a+)}",function(k) return ({family="Vice City Kingfishers",place="Swampy Sal's Safari",time="11:00 PM tomorrow",wait="23 hours 59 minutes",what="contraband",name="Ernesto Gil",money="$1,250,000"})[k] or error("unknown "..k) end)
        assert(#s>0 and #s<=most and utf8.len(s) and not s:find("[{}%%\n]") and not s:find("  ",1,true),#s.." "..s) seen+=1
    end
    local function walk(list,from,deep)
        local labels={}
        assert(#list-from+1<=3 and deep<4)
        for i=from,#list do local b=list[i] assert(not labels[b[1]],b[1]) labels[b[1]]=true text(b[1],32) text(b[2],240) if b[3] then walk(b,3,deep+1) end end
    end
    for _,c in ipairs(T.chats) do assert(not chats[c[1]],c[1]) chats[c[1]]=true text(c[1],240) assert(#c>=3) walk(c,2,1) end
    assert(#T.chats>=35 and #T.chats%7~=0,#T.chats)
    local plain=0 for _,c in ipairs(T.chats) do if not c.when then plain+=1 end end assert(plain>=25)
    for _,k in ipairs({"enough","since","bye","taken","asking","heard","waiting","stalled","nothing","thanks","gps","coming","landed","payday","broke"}) do
        assert(#T[k]>=2,k) for _,s in ipairs(T[k]) do text(s,240) end end
    for _,p in pairs(T.tips) do assert(#p>=2) for _,s in ipairs(p) do text(s,240) end end
    for _,p in pairs(T.report) do text(p[1],32) text(p[2],240) end
    for _,p in ipairs({T.spared,T.sold,T.payAnswers,T.stalledAnswers}) do for _,b in ipairs(p) do text(b[1],32) text(b[2],240) end end
    text(T.nogps,240) print("     "..#T.chats.." chats, "..seen.." texts")
end)
test("small talk is rare, never repeats early, and fits the moment",function()
    local f=setup() f.runs=nil f.o.wars=function() return false end
    local got=f.run(36000) local gap=1e9 local seen={}
    for i,g in ipairs(got) do
        if i>1 then gap=math.min(gap,g.at-got[i-1].at) end
        assert(#g.asks>=2) if i<=25 then assert(not seen[g.say[1]],g.say[1]) seen[g.say[1]]=true end
    end
    assert(gap>=480 and #got>=42 and #got<=75,gap.." "..#got)
    for _,c in ipairs(T.chats) do for _,g in ipairs(got) do if g.say[1]==c[1] then assert(not c.when,c.when) end end end
    f.w.world=23*3600 f.land=2 f.w.crew={{}} f.w.jobs=9 f.w.banked=60000 local when={}
    for _,g in ipairs(f.run(36000)) do for _,c in ipairs(T.chats) do if g.say[1]==c[1] and c.when then when[c.when]=true end end end
    assert(when.night and when.sites and when.crew and when.rich and when.veteran and not when.morning and not when.evening)
end)
test("he stays quiet in trouble, near the target and when told to",function()
    local f=setup() f.hot=true same(#f.run(3000),0) f.hot=false same(#f.run(2),1)
    same(#f.run(3000,"active",{uid=1,name="Len",hunt={found=true}},0),0)
    f.w.options.chat="useful" f.runs.hot="high" same(#f.run(3000),1)
    f=setup() f.w.options.chat="jobs" f.runs.hot="high" f.w.pending=500 f.w.payAt=20*86400+32400 f.w.world=f.w.payAt-600 same(#f.run(3000),0)
end)
test("a raid on your turf is told once, in time, with a route",function()
    local f=setup() f.w.options.chat="useful" f.w.plan={site=1,attacker="M7",at=60000}
    local got=f.run(4000) same(#got,1)
    local s=got[1].say[1] assert(s:find("M7",1,true) and s:find("Fishing Shacks",1,true) and s:find("9:00 PM",1,true) and s:find("3 hours 5 minutes",1,true) and not s:find("from now",1,true),s)
    same(got[1].asks[1].label,"Set my GPS") assert(table.find(T.gps,got[1].asks[1].run().say[1])) same(f.pin,1)
    f.lost=true same(got[1].asks[1].run().say[1],T.nogps)
    f.w.plan={site=1,attacker="KF",at=90000} same(#f.run(4000),1)
    -- A raid that has no time yet, or one GTA's day has already reached.
    f.w.plan={site=1,attacker="M7"} same(#f.run(3000),0)
    f.w.plan={site=1,attacker="M7",at=99000} f.o.raidWait=function() return "Now" end same(#f.run(3000),0)
end)
test("tips are only ever true, and other people's business is rarer",function()
    local f=setup() f.w.options.chat="useful" same(#f.run(3000),0)
    local told=0
    for i=1,20 do f.w.plan={site=2,attacker="KF",at=1000+i} told+=#f.run(600) end
    assert(told>=6 and told<=14,told) f.w.plan=nil
    f.runs.rows={{kind="weed",name="Weed",have=20,cap=20,place="Brickworks"},{kind="pills",name="Pills",have=0,cap=0}}
    local got=f.run(3000) same(#got,1) assert(got[1].say[1]:find("weed",1,true) and got[1].say[1]:find("Brickworks",1,true))
    f.runs.rows[1].have=2 f.run(5) f.runs.rows[1].have=19 same(#f.run(3000),1)
    f.runs.lender="Rusty Anchor" same(#f.run(3000),0) f.w.jobs=1 same(#f.run(3000),1)
    f.o.runs=function() return nil end same(#f.run(3000),0)
end)
test("Heard anything? goes through what is going on, then says there is nothing",function()
    local f=setup() assert(table.find(T.nothing,f.ask("Heard anything?").say[1]))
    f.w.bases[3].head={uid=-6,due=99} f.w.bases[2].head={uid=-4,due=99} f.w.war={site=3,uid=3,attacker="M7"}
    local a,b,c=f.ask("Heard anything?").say[1],f.ask("Heard anything?").say[1],f.ask("Heard anything?").say[1]
    assert(a:find("Old Pier",1,true) and a:find("M7",1,true),a) assert(b:find("Brickworks",1,true),"the nearest one: "..b) assert(c:find("Old Pier",1,true) and c:find("M7",1,true),c)
    f.w.war.site=1 f.w.bases[2].head={uid=2} f.w.bases[3].head={uid=3} assert(table.find(T.nothing,f.ask("Heard anything?").say[1]),"a war at your own door is no news")
end)
test("one text for each payday, before or after",function()
    local f=setup() f.w.options.chat="useful" f.w.pending=1250 f.w.payAt=20*86400+32400 f.w.world=f.w.payAt-7200
    same(#f.run(300),0) f.w.world=f.w.payAt-1800 local got=f.run(300) same(#got,1) assert(got[1].say[1]:find("$1,250",1,true)) same(got[1].mood,"paid")
    f.w.receipt={amount=1250,at=f.w.t} f.w.pending=0 f.w.payAt+=86400 same(#f.run(300),0)
    f.w.pending=900 f.w.world=f.w.payAt-1800 same(#f.run(300),0)
    f.w.receipt={amount=900,at=f.w.t} f.w.pending=0 f.w.payAt+=86400 got=f.run(300) same(#got,1) assert(got[1].say[1]:find("$900",1,true),got[1].say[1])
    same(#f.run(900),0)
    -- A deposit from before the campaign was loaded is not news.
    f.c.reset() f.w.payAt+=2*86400 same(#f.run(900),0)
end)
test("one reminder for a letter and one for a job",function()
    local f=setup() f.w.options.chat="jobs" local j={uid=5,name="Len Massey",hunt={found=false}}
    local got=f.run(3000,"offer",j,f.w.t) same(#got,1) assert(got[1].say[1]:find("Len Massey",1,true) and not got[1].asks) assert(got[1].at-100>=360)
    got=f.run(3000,"active",j,f.w.t) same(#got,1) same(#got[1].asks,2) same(#f.run(3000,"active",{uid=6,name="Ann",hunt={}},f.w.t),1)
end)
test("writing to him first",function()
    local f=setup() local function labels() local l={} for _,c in ipairs(f.c.standing(f.w,f.rt,f.stage,f.w.job)) do table.insert(l,c.label) end return table.concat(l," | ") end
    same(labels(),"Any work? | Heard anything? | How are you, John?") f.w.pending=1250
    same(labels(),"Any work? | When do I get paid? | Heard anything? | How are you, John?")
    local s=f.ask("When do I get paid?").say[1] assert(s:find("$1,250",1,true) and s:find("9 AM",1,true),s)
    for _=1,3 do local a=f.ask("How are you, John?") same(#a.say,2) assert(#a.asks>=2) end
    local a=f.ask("How are you, John?") assert(table.find(T.enough,a.say[1]) and not a.asks) f.w.t+=700 same(#f.ask("How are you, John?").say,2)
end)
test("the save only gets three small numbers, whatever was in it",function()
    local f=setup() f.run(20000) local k=0 for _,v in pairs(f.w.chat) do k+=1 assert(type(v)=="number" and v%1==0) end same(k,3)
    for _,bad in ipairs({"x",{next=-1,turn=1.5,pay="z"},{next=1e300,turn=0/0},7}) do f.w.chat=bad assert(#f.run(2000)>=1) end
end)
print(n.." chat tests")
