-- Following a target: what makes him nervous, how his guards react in steps,
-- and what you learn by hanging back.
local Tail=require("../src/tail")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={g={hunt={found=true},life={visits=0},actors={}},t=0,events={}}
    f.s={d=25,sees=false,fast=false,armed=false}
    function f.run(s) for _=1,s*4 do f.t+=.25 local e=Tail.tick(f.g,f.t,.25,f.s) if e then table.insert(f.events,e) end end end
    function f.list() return table.concat(f.events," ") end
    return f
end
test("hanging back is safe for as long as you like",function() local f=setup() f.run(300) same(f.list(),"") same(f.g.tail.level,0) end)
test("two stops without being noticed teach you something, once",function()
    local f=setup() f.run(2) f.g.life.visits=1 f.run(2) same(f.list(),"") f.g.life.visits=2 f.run(2) same(f.list(),"learned") same(f.g.hunt.tailed,true)
    f.g.life.visits=5 f.run(5) same(f.list(),"learned")
end)
test("too far away teaches nothing",function() local f=setup() f.s.d=90 f.run(1) f.g.life.visits=3 f.run(3) same(f.list(),"") same(f.g.tail,nil) end)
test("losing them for a moment is not the end of it, losing them for long is",function()
    local f=setup() f.run(2) f.g.life.visits=1 f.run(1) f.s.d=85 f.run(20) assert(Tail.view(f.g,"Len").text:find("Catch up"),Tail.view(f.g,"Len").text)
    f.s.d=30 f.run(1) f.g.life.visits=2 f.run(1) same(f.list(),"learned")
    f=setup() f.run(2) f.g.life.visits=1 f.run(1) f.s.d=85 f.run(60) same(f.g.tail,nil) f.s.d=30 f.g.life.visits=2 f.run(2) same(f.list(),"")
    f=setup() f.run(2) f.s.d=85 f.run(5) f.g.life.visits=2 f.run(5) f.s.d=30 f.run(2) same(f.list(),"","a stop you did not see")
end)
test("being seen across the street is fine, close behind is not",function()
    local f=setup() f.s.d=24 f.s.sees=true f.run(120) same(f.list(),"") f.s.d=14 f.run(30) assert(f.list():find("look"),"never noticed")
end)
test("the card counts the stops",function()
    local f=setup() f.run(1) assert(Tail.view(f.g,"Len").text:find("Stop 1 of 2",1,true),Tail.view(f.g,"Len").text)
    f.g.life.visits=1 f.run(1) assert(Tail.view(f.g,"Len").text:find("Stop 2 of 2",1,true),Tail.view(f.g,"Len").text)
end)
test("crowding him goes look, step in, warning",function()
    local f=setup() f.s.d=7 f.s.sees=true f.run(12) same(f.list(),"look step warn")
end)
test("walking straight up leaves time to start a talk",function() local f=setup() f.s.d=3.4 f.s.sees=true f.run(5) assert(not f.list():find("warn"),f.list()) end)
test("backing off calms them, and it can start again",function()
    local f=setup() f.s.d=7 f.s.sees=true f.run(12) f.s.d=30 f.s.sees=false f.run(40) same(f.events[#f.events],"calm") same(f.g.tail.warned,nil)
    f.s.d=7 f.s.sees=true f.run(12) same(f.events[#f.events],"warn")
end)
test("a warning ends what you were learning",function()
    local f=setup() f.run(2) f.g.life.visits=1 f.run(1) f.s.d=7 f.s.sees=true f.run(12) f.s.d=30 f.s.sees=false f.run(40) f.g.life.visits=2 f.run(2) same(f.g.hunt.tailed,nil)
    f.g.life.visits=3 f.run(2) same(f.g.hunt.tailed,true)
end)
test("ignoring the warning up close ends in a fight, and only then",function()
    local f=setup() f.s.d=6 f.s.sees=true f.run(11) assert(not f.list():find("fight"),f.list()) f.run(20) same(f.events[#f.events],"fight")
end)
test("running and a drawn gun make it worse",function()
    local function level(k) local f=setup() f.s.d=15 f.s.sees=true if k then f.s[k]=true end f.run(4) return f.g.tail.level end
    assert(level("fast")>level() and level("armed")>level("fast"))
end)
test("nothing counts while you talk, after a lure, in a fight or before he is found",function()
    for _,k in ipairs({"held","alert","ended","released"}) do local f=setup() f.s.d=5 f.s.sees=true f.g[k]=true f.run(60) same(f.list(),"") end
    local f=setup() f.s.d=5 f.s.sees=true f.g.life.lured=true f.run(60) same(f.list(),"")
    f=setup() f.s.d=5 f.s.sees=true f.g.hunt.found=false f.run(60) same(f.list(),"")
end)
test("the bar only shows when there is something to say",function()
    local f=setup() f.run(1) local v=Tail.view(f.g,"Len Massey") same(v.level,0) assert(v.text:find("Hang back"),v.text) assert(#v.text<=36,"the card cuts it off")
    f.s.d=7 f.s.sees=true f.run(12) assert(Tail.view(f.g,"Len Massey").text:find("Back off"))
    f.g.life.walking={} f.s.d=20 f.s.sees=false f.run(40) assert(Tail.view(f.g,"Len Massey").text:find("On the move"))
    f.g.held=true same(Tail.view(f.g,"Len Massey"),nil) f.g.held=nil f.s.d=80 f.run(50) same(Tail.view(f.g,"Len Massey"),nil)
end)
test("someone with nowhere to go is not \"on the move\"",function()
    local f=setup() f.g.life.stays=true f.run(1) assert(Tail.view(f.g,"Len Massey").text:find("staying put",1,true))
end)
