-- People have to stand where people walk. A roof is flat, dry and has open sky,
-- so it passes every other check. (Seen at the vineyard: the target and two
-- guards stood on the roof because the player was on a hill level with it.)
local Footing=require("../src/footing")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
-- layers: functions of x,y that return a height or nil. The game answers with the highest one below the probe.
local calls=0
local function world(...)
    local layers={...}
    return function(x,y,z)
        calls+=1
        local best
        for _,f in ipairs(layers) do local h=f(x,y) if h and h<=z and (not best or h>best) then best=h end end
        return best
    end
end
local function box(x,y,w,d,h) return function(a,b) if math.abs(a-x)<=w/2 and math.abs(b-y)<=d/2 then return if type(h)=="function" then h(a,b) else h end end end
local function flat(z) return function() return z end end
local function at(x,y,z) return {x=x,y=y,z=z} end
local hill=function(x) return 45+x*.12 end
test("open ground and hillsides are fine",function()
    same(Footing.roof(at(0,0,45),world(flat(45))),false)
    same(Footing.roof(at(10,5,hill(10)),world(hill)),false)
    same(Footing.roof(at(0,0,0),world(function(x) return x*.45 end)),false)
end)
test("the vineyard roof is not ground, with or without a floor under it",function()
    local roof=box(0,0,14,22,function(x) return 50.1-math.abs(x)*.3 end)
    same(Footing.roof(at(1,0,49.8),world(hill,roof),function() return 45 end),true)
    same(Footing.roof(at(1,0,49.8),world(hill,roof)),true)
    local shell=function(x,y) if not roof(x,y) then return hill(x) end end
    same(Footing.roof(at(1,0,49.8),world(shell,roof)),true)
end)
test("a warehouse roof too wide to walk off is still a roof",function()
    same(Footing.roof(at(0,0,53),world(flat(45),box(0,0,90,90,53)),function() return 45.2 end),true)
end)
test("the yard beside a building is fine",function()
    local w=world(flat(45),box(0,0,14,22,50))
    same(Footing.roof(at(9,0,45),w,function() return 45 end),false)
end)
test("a street above a garage and a pier above the seabed are fine",function()
    same(Footing.roof(at(0,0,5),world(flat(5),flat(1)),function() return 5.1 end),false)
    same(Footing.roof(at(0,0,3),world(flat(-6),box(0,0,60,60,3)),function() return 3 end),false)
end)
test("steps, kerbs and a loading dock with a ramp are fine",function()
    same(Footing.roof(at(0,0,45.9),world(flat(45),box(0,0,6,6,45.9)),function() return 45 end),false)
    local dock=box(0,0,10,10,46.6)
    local ramp=function(x,y) if x>5 and x<=13 and math.abs(y)<=2 then return 46.6-(x-5)*.2 end end
    same(Footing.roof(at(0,0,46.6),world(flat(45),dock,ramp),function() return 45 end),false)
end)
-- Solid buildings: no floor answers from inside one.
local function solid(street,x,y,w,d,h) return function(a,b,z)
    calls+=1
    local level=if math.abs(a-x)<=w/2 and math.abs(b-y)<=d/2 then h else street
    if z>=level then return level end
end end
test("a wide solid building is a roof as well",function()
    same(Footing.roof(at(0,0,50),solid(45,0,0,70,70,50),function() return 45 end),true)
    same(Footing.roof(at(0,0,50),solid(45,0,0,70,70,50)),true)
end)
test("so is the corner of one, far from the other side",function()
    same(Footing.roof(at(50,50,50),solid(45,0,0,130,130,50),function() return 45 end),true)
    same(Footing.roof(at(50,50,50),solid(45,0,0,130,130,50)),true)
end)
test("a terrace above the street, with a drop on one side, is fine",function()
    local terrace=function(a,b,z) local level=if a<4 then 50 else 45 if z>=level then return level end end
    same(Footing.roof(at(0,0,50),terrace,function() return 45 end),false)
end)
test("a yard walled in by buildings is still the ground",function()
    local yard=function(a,b,z)
        local level=if math.abs(a)<=9 and math.abs(b)<=9 then 45 else 55
        if z>=level then return level end
    end
    same(Footing.roof(at(0,0,45),yard,function() return 45 end),false) same(Footing.roof(at(0,0,45),yard),false)
end)
test("a hill above the street is fine",function()
    same(Footing.roof(at(0,0,50),world(function(x) return 50-math.max(0,math.abs(x)-6)*.3 end),function() return 41 end),false)
end)
test("checking open ground stays cheap",function()
    calls=0 Footing.roof(at(0,0,45),world(flat(45)),function() return 45 end) assert(calls<=16,calls)
    calls=0 Footing.roof(at(0,0,50),world(flat(45),box(0,0,14,14,50))) assert(calls<=110,calls)
    calls=0 Footing.roof(at(0,0,50),solid(45,0,0,70,70,50)) assert(calls<=250,calls)
end)
