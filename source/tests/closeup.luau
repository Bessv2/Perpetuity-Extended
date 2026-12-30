-- GTA blocks binoculars at some landmarks. Getting close must work everywhere.
local Search=require("../src/search")
local passed=0
local function setup()
    local f={near=20,z=0,screen=true,clear=true,alive=true,said={},recorded=0}
    f.job={uid=7,name="Len Massey",active=true,bonuses={"identify"},flags={identify=true},
        hunt={label="The Rusty Anchor Outdoor Bar",x=0,y=0,z=0,radius=155,found=false}}
    f.w={t=0,job=f.job,options={names=2}}
    f.rt={x=0,y=0,z=0,me="player",witnesses={}}
    local party={job=f.job,lead="len",actors={{h="len",slot=0}}}
    local S={identity=function() return {uid=7,name="Len Massey"} end,say=function(_,_,s) table.insert(f.said,s) end,
        observe=function() end,hunts={sector=function() end,reminder="John's texts and Contracts have the directions."},
        contracts={contact=function() end,survey=function() end}}
    local function call(name,sig,a,b)
        if name=="ENTITY::IS_ENTITY_ON_SCREEN" then return f.screen end
        if name=="ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then assert(a=="player" and b=="len") return f.clear end
        if name=="PLAYER::GET_PLAYER_WANTED_LEVEL" then return 0 end
        error(name)
    end
    f.search=Search(S,f.rt,{tick=function() return party end,clear=function() end},call,function() return true end,
        function() return not f.alive end,function() return f.near,0,f.z end,function() return false end,
        function() return false end,function() end,function() return false end,function() return false end,function() return false end)
    local people={search=function() end,sight=function(h,x) assert(h=="len" and x==f.near) f.recorded+=1 end}
    function f.run(seconds,open)
        for _=1,math.floor(seconds*10+.5) do f.w.t+=.1 f.search.tick(f.w,people,.1,open) end
        return f.job.hunt.found
    end
    return f
end
local function test(name,fn) fn() passed+=1 print("PASS "..name) end

test("a second in clear view up close identifies the target",function()
    local f=setup()
    assert(not f.run(.8),"a glance is not enough") assert(f.run(.4))
    assert(f.said[#f.said]=="Len Massey identified. Target marked." and f.recorded==1 and f.job.flags.identify)
    f.run(5) assert(f.recorded==1,"identified once")
end)
test("it works with Floating names off, and never asks for them",function()
    local f=setup() f.w.options.names=1 assert(f.run(1.2))
    for _,s in ipairs(f.said) do assert(not s:find("Turn on",1,true),s) end
end)
test("not from too far, another floor, behind cover, off screen or through the menu",function()
    for _,change in ipairs({function(f) f.near=26 end,function(f) f.z=20 end,function(f) f.clear=false end,function(f) f.screen=false end}) do
        local f=setup() change(f) assert(not f.run(5))
    end
    assert(not setup().run(5,true))
end)
test("losing sight starts the second again",function()
    local f=setup() f.run(.8) f.clear=false f.run(.1) f.clear=true
    assert(not f.run(.8)) assert(f.run(.4))
end)
test("people you let go stay as long as you watch, then the party is cleared",function()
    local f=setup() local cleared,away=0,false
    local party={job=f.job,lead="len",actors={{h="len",slot=0}}}
    local S={identity=function() return {uid=7,name="Len Massey"} end,say=function() end,observe=function() end,hunts={sector=function() end,reminder=""},
        contracts={contact=function() end,survey=function() end},breakPromise=function() end}
    local started=0
    local s=Search(S,f.rt,{tick=function() return party end,clear=function() cleared+=1 party=nil end},function(n) if n=="ENTITY::IS_ENTITY_ON_SCREEN" then return true end return 0 end,
        function() return true end,function() return false end,function() return 20,0,0 end,function() return false end,
        function() return false end,function() end,function() return false end,function() return false end,function() return false end,
        {start=function(g) started+=1 g.away={} end,tick=function() return away end})
    local people={search=function() end,sight=function() end}
    local function run(n) for _=1,n*10 do f.w.t+=.1 s.tick(f.w,people,.1,false) end end
    f.job.hunt.found=true run(1) s.release(f.w) run(5) assert(started==0) s.depart(f.w) assert(started==1)
    run(150) assert(cleared==0,"removed in plain sight") away=true run(1) assert(cleared==1,"still there")
end)
print(passed.." close identification tests")
