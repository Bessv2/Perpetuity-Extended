-- Being noticed, and the odd job where the target is worth following.
-- Only somebody who can see you gets suspicious. Distance alone never counts.
local Tail=require("../src/tail")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local yes,no
for n=1,200 do if Tail.event({hunt={seed=n}}) then yes=yes or n else no=no or n end end
local function setup(seed)
    local f={g={hunt={found=true,seed=seed or yes},life={visits=0},actors={}},t=0,events={}}
    f.s={d=25,sees=false,fast=false,armed=false}
    function f.run(s) for _=1,s*4 do f.t+=.25 local e=Tail.tick(f.g,f.t,.25,f.s) if e then table.insert(f.events,e) end end end
    function f.list() return table.concat(f.events," ") end
    function f.level() return f.g.tail and f.g.tail.level or 0 end
    return f
end
test("about one job in four is worth following, and it is always the same one",function()
    local n,seed=0,12345
    for _=1,4000 do seed=(seed*48271)%2147483647 local g={hunt={seed=seed}} if Tail.event(g) then n+=1 end same(Tail.event(g),Tail.event({hunt={seed=seed}})) end
    assert(n>850 and n<1150,n) same(Tail.event({hunt={}}),false) same(Tail.event({hunt={seed=yes},plain=true}),false)
end)
test("standing right behind them is nothing as long as nobody sees you",function()
    for _,seed in ipairs({yes,no}) do local f=setup(seed) f.s.d=2 f.s.fast=true f.s.armed=true f.run(300) same(f.list(),"") same(f.level(),0) end
end)
test("being seen goes look, step in, warning, from near or far alike",function()
    for _,d in ipairs({4,22}) do local f=setup(no) f.s.d=d f.s.sees=true f.run(14) same(f.list(),"look step warn") end
end)
test("breaking the line of sight calms them down",function()
    local f=setup(no) f.s.d=6 f.s.sees=true f.run(5) assert(f.level()>.3) f.s.sees=false f.run(12) same(f.level(),0) same(f.events[#f.events],"calm")
end)
test("walking straight up leaves time to start a talk",function() local f=setup() f.s.d=3.4 f.s.sees=true f.run(5) assert(not f.list():find("warn"),f.list()) end)
test("a warning wears off out of sight, and it can start again",function()
    local f=setup(no) f.s.d=7 f.s.sees=true f.run(14) f.s.sees=false f.run(30) same(f.events[#f.events],"calm") same(f.g.tail.warned,nil)
    f.s.sees=true f.run(14) same(f.events[#f.events],"warn")
end)
test("staying in plain sight after the warning ends in a fight, hiding never does",function()
    local f=setup(no) f.s.d=6 f.s.sees=true f.run(11) assert(f.list():find("warn") and not f.list():find("fight"),f.list()) f.run(20) same(f.events[#f.events],"fight")
    f=setup(no) f.s.d=6 f.s.sees=true f.run(11) f.s.sees=false f.run(60) assert(not f.list():find("fight"),f.list())
    f=setup(no) f.s.d=22 f.s.sees=true f.run(40) assert(not f.list():find("fight"),"you had backed off")
end)
test("running and a drawn gun make it worse, but only in sight",function()
    local function level(k) local f=setup() f.s.d=15 f.s.sees=true if k then f.s[k]=true end f.run(2) return f.level() end
    assert(level("fast")>level() and level("armed")>level("fast"))
end)
test("two stops without being warned teach you something, once",function()
    local f=setup() f.run(2) f.g.life.visits=1 f.run(2) same(f.list(),"") f.g.life.visits=2 f.run(2) same(f.list(),"learned") same(f.g.hunt.tailed,true)
    f.g.life.visits=5 f.run(5) same(f.list(),"learned")
end)
test("on every other job there is nothing to follow",function()
    local f=setup(no) f.run(2) f.g.life.visits=5 f.run(5) same(f.list(),"") same(Tail.progress(f.g),nil)
end)
test("too far away teaches nothing",function() local f=setup() f.s.d=90 f.run(1) f.g.life.visits=3 f.run(3) same(f.list(),"") same(f.g.tail,nil) end)
test("losing them for a moment is not the end of it, losing them for long is",function()
    local f=setup() f.run(2) f.g.life.visits=1 f.run(1) f.s.d=85 f.run(20) same(Tail.progress(f.g).lost,true)
    f.s.d=30 f.run(1) f.g.life.visits=2 f.run(1) same(f.list(),"learned")
    f=setup() f.run(2) f.g.life.visits=1 f.run(1) f.s.d=85 f.run(60) same(f.g.tail,nil) f.s.d=30 f.g.life.visits=2 f.run(2) same(f.list(),"")
    f=setup() f.run(2) f.s.d=85 f.run(5) f.g.life.visits=2 f.run(5) f.s.d=30 f.run(2) same(f.list(),"","a stop you did not see")
end)
test("a warning ends what you were learning",function()
    local f=setup() f.run(2) f.g.life.visits=1 f.run(1) f.s.d=7 f.s.sees=true f.run(14) same(Tail.progress(f.g),nil) f.s.sees=false f.run(30) f.g.life.visits=2 f.run(2) same(f.g.hunt.tailed,nil)
    f.g.life.visits=3 f.run(2) same(f.g.hunt.tailed,true)
end)
test("progress counts the stops that are left",function()
    local f=setup() f.run(1) same(Tail.progress(f.g).left,2) f.g.life.visits=1 f.run(1) same(Tail.progress(f.g).left,1) f.g.life.visits=2 f.run(1) same(Tail.progress(f.g),nil)
    f=setup() f.g.life.stays=true f.run(1) same(Tail.progress(f.g),nil)
end)
test("nothing counts while you talk, after a lure, in a fight or before he is found",function()
    for _,k in ipairs({"held","alert","ended","released"}) do local f=setup() f.s.d=5 f.s.sees=true f.g[k]=true f.run(60) same(f.list(),"") end
    local f=setup() f.s.d=5 f.s.sees=true f.g.life.lured=true f.run(60) same(f.list(),"")
    f=setup() f.s.d=5 f.s.sees=true f.g.hunt.found=false f.run(60) same(f.list(),"")
end)
