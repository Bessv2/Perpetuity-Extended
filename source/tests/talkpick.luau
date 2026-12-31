-- LT + Y: whoever you look at within 10 m, whatever GTA's own focus says.
local Field=require("../src/talkfield")
local Focus=require("../src/focustalk")
local Controller=require("../src/controller")
local Street=require("../src/talkstreet")
local C=require("../src/catalog")
local Campaign=require("../src/sim")
local cfg=require("../src/config")
local n=0
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) n+=1 print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local id=function(h) return h..string.rep("\0",16-#h) end
local me,ana,bo=id("me"),id("ana"),id("bo")
local function setup()
    local S=Campaign(C,cfg) local w=S.new(3) w.options={}
    local f={w=w,S=S,armed=false,logs={},los={},fight={},people={[ana]={x=8,y=0,z=0},[bo]={x=4,y=2,z=0},[me]={x=0,y=0,z=0}},rows={},kind={}}
    f.rt={me=me,x=0,y=0,z=0}
    f.who={[ana]={h=ana,owner="Civilian",identity={uid=9001,name="Ana Ruiz",trait="Loyal"}},[bo]={h=bo,owner="Civilian",identity={uid=9002,name="Bo Lee",trait="Bold"}}}
    local function call(k,_,a,b)
        if k:find("INTERACTION_TARGET") then if f.focus then buffer.writestring(b,0,f.focus,16) return true end return false
        elseif k:find("FREE_AIMING") then return false
        elseif k:find("IS_PED_ARMED") then return f.armed
        elseif k:find("LOS_TO_ENTITY") then return not f.los[b]
        elseif k:find("IS_PED_IN_COMBAT") then return f.fight[a]==true
        elseif k:find("INCAPACITATED") or k:find("IN_ANY_VEHICLE") then return false end
        if k:find("TASK_") or k:find("CLEAR_PED") or k:find("CAM") then return false end
        if k:find("ENTITY_HEALTH") then return 200 end
        error(k)
    end
    local st=Street({S=S,w=w,memory={tactic=function() end,peace=function() f.peace=true end},history=function() return {} end,canSpare=function() end,spared=function() end,join=function() return true end})
    f.field=Field({call=call,native=call,S=S,search={talker=function() end},groups=C.groups,exists=function(h) return f.people[h]~=nil end,dead=function() return false end,
        pos=function(h) local p=f.people[h] return p.x,p.y,p.z end,state=function() return f.rt end,busy=function() return f.busy end,log=function(s) table.insert(f.logs,s) end,wander=function() end,notify=function() end,
        around=function() return {me,ana,bo} end,screen=function(x,y) if x<=0 then return nil end return .5+y/x/2,.5 end,dollars=function(v) return "$"..v end,broker="John Dog",
        people={hint=function() end,open=st.open,refresh=st.refresh,reply=st.choose,stranger=function(h) if f.no then return nil,f.no end local a=f.who[h] return if a.owner=="Civilian" then a else nil end,
            rival=function(h) local a=f.who[h] return if a.owner~="Civilian" then a else nil end}})
    return f
end
test("it talks to the person in the middle of the screen, 8 m away, with no focus from GTA",function()
    local f=setup() local t=assert(f.field.pick(f.w,f.rt)) same(t.h,ana) assert(t.recruit and #t.items>=3)
    -- The other one is closer, but off to the side.
    f.focus=bo same(f.field.pick(f.w,f.rt).h,bo)
end)
test("the next best person is asked when the first one can't talk",function()
    local f=setup() f.fight[ana]=true same(f.field.pick(f.w,f.rt).h,bo)
    f.los[bo]=true local t,why=f.field.pick(f.w,f.rt) same(t,nil) same(why,"You can't talk to them right now.")
end)
test("it says why not",function()
    local f=setup() f.armed=true same(select(2,f.field.pick(f.w,f.rt)),"Put your weapon away first.")
    f=setup() f.people[ana].x=14 f.people[bo].x=-3 same(select(2,f.field.pick(f.w,f.rt)),"Look at someone within 10 m.")
    f=setup() f.no="Not with the police." same(select(2,f.field.pick(f.w,f.rt)),"Not with the police.")
    f=setup() f.S.recruit.full=function() return true end same(select(2,f.field.pick(f.w,f.rt)),"Your crew is full.")
    f=setup() f.rt.car="car" same(f.field.pick(f.w,f.rt),nil)
end)
test("a calm gang member talks too, once, and nothing breaks without a visit",function()
    local f=setup() f.who[ana]={owner="M7",identity=f.S.identity(f.w,"M7")}
    local t=assert(f.field.pick(f.w,f.rt)) assert(t.rival and t.group==C.groups.M7.label) assert(f.field.valid(f.w,f.rt,t))
    f.w.event={kind="Hangout"} assert(f.field.valid(f.w,f.rt,t),"somebody else's visit ended it")
    for i,x in ipairs(t.items) do if x.choice.act=="truce" then t.row=i end end
    f.field.choose(f.w,f.rt,t) assert(f.peace)
    f.w.event=nil f.fight[bo]=true same(select(2,f.field.pick(f.w,f.rt)),"They've said all they're going to say.")
end)
test("someone passing between you doesn't end the talk, walking off or a fight does",function()
    local f=setup() local t=f.field.pick(f.w,f.rt)
    f.los[ana]=true assert(f.field.valid(f.w,f.rt,t)) f.w.t+=1 assert(f.field.valid(f.w,f.rt,t))
    f.los[ana]=nil assert(f.field.valid(f.w,f.rt,t)) f.los[ana]=true f.w.t+=1 assert(f.field.valid(f.w,f.rt,t))
    f.w.t+=2 assert(not f.field.valid(f.w,f.rt,t))
    f=setup() t=f.field.pick(f.w,f.rt) f.people[ana].x=11 assert(f.field.valid(f.w,f.rt,t)) f.people[ana].x=12 assert(not f.field.valid(f.w,f.rt,t))
    f=setup() t=f.field.pick(f.w,f.rt) f.fight[ana]=true assert(not f.field.valid(f.w,f.rt,t))
end)
test("the log says how a talk began and ended",function()
    local f=setup() local ui={talk=f.field.pick(f.w,f.rt)} ui.talk.how="LT + Y" f.field.frame(f.w,f.rt,ui,.1) same(f.logs[1],"Talk started / Ana Ruiz / LT + Y")
    ui.talk.why="you were hurt" ui.talk=nil f.field.frame(f.w,f.rt,ui,.1) assert(f.logs[2]:find("you were hurt"))
end)
test("Y counts only with the trigger down, and never in a car",function()
    local down={}
    local input={pad_is_down=function(b) return down[b]==true end,pad_just_pressed=function() return false end,is_down=function() return false end,just_pressed=function() return false end,pad_connected=function() return true end}
    local c=Controller(input,{key="Page Down",menuKeys={"Page Down"},menuPads={"Up"},padOpen=true},function() return false end,function() end)
    local F=Focus({call=function() end,log=function() end,pad=function() return c.down("LT") end,key=function() return false end})
    local function frame(car) c.sample(false,car,.05) return F.combo(c.pressed("Y"),false) end
    down.Y=true same(frame(),nil) down.LT=true same(frame(),"LT") same(frame(),nil) down.Y=false same(frame(),nil) down.Y=true same(frame(),"LT")
    down.Y=false frame("car") down.Y=true same(frame("car"),nil)
    local G=Focus({call=function() end,log=function() end,pad=function() return false end,key=function() return true end}) same(G.combo(false,true),"RMB") same(G.combo(true,false),nil)
end)
print(n.." LT + Y tests")
