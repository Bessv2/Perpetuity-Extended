-- Holding GTA's focus button on someone: when it opens a talk, and when it must stay out of the way.
local Focus=require("../src/focustalk")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local id=function(h) return h..string.rep("\0",16-#h) end
local len,bob=id("len"),id("bob")
local function setup()
    local f={target=len,armed=false,held={},logs={}}
    local rt,w={me="me",talker=len},{options={}}
    f.rt,f.w=rt,w
    local function call(n,sig,a,b)
        if n=="PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY" then
            same(sig,"i32,buf,b,b->b")
            f.asked=(f.asked or 0)+1
            if f.missing or not f.target then return if f.missing then nil else false end
            buffer.writestring(b,0,f.target,16) return true
        elseif n=="WEAPON::IS_PED_ARMED" then same(a,"me") return f.armed
        elseif n=="PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT" then
            same(sig,"i32,buf->b") if not f.aim then return false end
            buffer.writestring(b,0,f.aim,16) return true
        end
        error("unknown "..n)
    end
    f.focus=Focus({call=call,log=function(s) table.insert(f.logs,s) end,
        pad=function() return f.held.LT==true end,key=function() return f.held.RMB==true end})
    -- Seconds held; true when a talk should open during them.
    function f.run(s) local opened for _=1,math.ceil(s/.05) do opened=f.focus.tick(w,rt,.05) or opened end return opened end
    return f
end
test("holding the left trigger on someone opens a talk, a tap does not",function()
    local f=setup() f.held.LT=true same(f.run(.15),nil)
    f.held.LT=false same(f.run(.2),nil)
    f.held.LT=true same(f.run(.5),"LT")
end)
test("the right mouse button works too, and wins when GTA reports both",function()
    local f=setup() f.held.RMB=true f.held.LT=true same(f.run(.5),"RMB")
end)
test("it never opens on somebody GTA isn't focused on, or with nothing to say",function()
    local f=setup() f.held.LT=true f.target=bob same(f.run(1),nil)
    f=setup() f.held.LT=true f.target=nil same(f.run(1),nil)
    f=setup() f.held.LT=true f.rt.talker=nil same(f.run(1),nil) same(f.asked,nil)
end)
test("aiming a gun stays aiming, even if you put it away mid hold",function()
    local f=setup() f.armed=true f.held.LT=true same(f.run(1),nil)
    f.armed=false same(f.run(1),nil)
    f.held.LT=false f.run(.2) f.held.LT=true same(f.run(.5),"LT")
end)
test("someone on the floor can be questioned at gunpoint, but not in a hurry",function()
    local f=setup() f.armed=true f.aim=len f.rt.talkerDown=true f.held.LT=true
    same(f.run(.6),nil,"no time to shoot") same(f.run(.4),"LT") same(f.run(2),nil)
    f=setup() f.armed=true f.aim=bob f.rt.talkerDown=true f.held.LT=true same(f.run(2),nil)
    f=setup() f.armed=true f.aim=len f.held.LT=true same(f.run(2),nil)
end)
test("holding it helps people on the street too, once per hold",function()
    local f=setup() local function helps(s) local n=0 for _=1,math.ceil(s/.05) do if f.focus.help(.05) then n+=1 end end return n end
    same(helps(1),0) f.held.LT=true same(helps(.2),0) same(helps(2),1)
    f.held.LT=false helps(.1) f.held.RMB=true same(helps(1),1)
end)
test("the words on screen say what to hold",function()
    local say=Focus.words
    same(say({pad="LT"}),"Hold LT or right mouse to talk")
    same(say({pad="L2",down=true}),"They're down. Hold L2 or right mouse to question")
    same(say({pad="LT",armed=true}),"Put your weapon away, then hold LT or right mouse to talk")
    same(say({pad="LT",armed=true,down=true}),"They're down. Aim at them and hold to question")
    same(say({pad="LT",key="U"}),"Press U to talk")
end)
test("without the game calls nothing happens",function()
    local f=setup() f.missing=true f.held.LT=true same(f.run(1),nil)
    f=setup() f.armed=nil f.held.LT=true same(f.run(1),nil)
end)
test("the switch in Options turns it off",function()
    local f=setup() f.w.options.talkFocus=false f.held.LT=true same(f.run(1),nil) same(f.asked,nil)
end)
test("one hold opens one talk",function()
    local f=setup() f.held.LT=true same(f.run(.5),"LT") same(f.run(2),nil)
    f.held.LT=false f.run(.2) f.held.LT=true same(f.run(.5),"LT")
end)
test("letting go ends it, a flicker does not",function()
    local f=setup() f.held.LT=true f.run(.5)
    local t={h=len,hold="LT"}
    same(f.focus.released(t,.05),false)
    f.held.LT=false same(f.focus.released(t,.05),false)
    f.held.LT=true same(f.focus.released(t,.05),false)
    f.held.LT=false f.focus.released(t,.05) f.focus.released(t,.05) same(f.focus.released(t,.05),true)
    same(f.focus.released({h=len},1),false)
end)
test("focusing again soon picks the talk up where it was",function()
    local f=setup() f.w.t=100
    local t={h=len,hold="LT"}
    f.focus.pause(f.w,t)
    f.w.t=104 same(f.focus.resume(f.w,bob),nil)
    same(f.focus.resume(f.w,len),t) same(f.focus.resume(f.w,len),nil)
    f.focus.pause(f.w,t) f.w.t=120 same(f.focus.resume(f.w,len),nil)
end)
test("a hold that opens nothing says why in the log, once",function()
    local f=setup() f.target=nil f.held.LT=true f.run(2) f.held.LT=false f.run(.2) f.held.LT=true f.run(2)
    same(#f.logs,1) assert(f.logs[1]:find("focus",1,true),f.logs[1])
end)
test("someone you just let go of can still be picked up, for a moment",function()
    local f=setup() f.w.t=100 same(f.focus.waiting(f.w),nil)
    local t={h=len,hold="LT"} f.focus.pause(f.w,t) f.w.t=104 same(f.focus.waiting(f.w),t) f.w.t=120 same(f.focus.waiting(f.w),nil)
    f.focus.pause(f.w,t) f.focus.resume(f.w,len) same(f.focus.waiting(f.w),nil)
end)
