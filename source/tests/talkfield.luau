-- Conversations in a small made-up world: the prompt, the camera, the target and every way out.
local Field=require("../src/talkfield")
local Known=require("../src/known")
local Targets=require("../src/scenetargets")
local C=require("../src/catalog")
local Campaign=require("../src/sim")
local Config=require("../src/config")
local Street=require("../src/talkstreet")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={ents={me={x=0,y=0,z=0,hp=200},len={x=2,y=0,z=0,hp=400}},cams={},prompts={},notes={},tasks={},view=nil,los=true,labels=true,next=0,saves={}}
    local w={t=100,rep=0,pending=0,options={gamePrompt=true},rng=1,job={uid=7,chapter=1,name=Targets[1].name,active=true,fee=900,hunt={found=true}}}
    f.w=w f.rt={me="me",x=0,y=0,z=0,pin=1,gpsJob=1} f.ui={}
    local e=f.ents
    local function native(n,_,a,b,c,d)
        n=n:match("::(.+)")
        if n=="_REGISTER_STANDALONE_INTERACTION" then if f.refuse then return 0 end f.next+=1 f.prompts[f.next]={h=f.args} return f.next
        elseif n=="_SET_INTERACTION_PROMPT_TEXT" then assert(f.labels,"no such native") f.prompts[a].text=buffer.readstring(b,0,buffer.len(b)-1)
        elseif n=="_GRANT_INTERACTION" then f.prompts[a].on=true
        elseif n=="IS_PLAYER_CONTROL_ON" then return f.prompts[a]~=nil
        elseif n=="_UNREGISTER_STANDALONE_INTERACTION" then assert(f.prompts[a]) f.prompts[a]=nil
        elseif n=="_GET_HAS_INTERACTION_BEEN_COMPLETED" then return f.prompts[a]~=nil and f.prompts[a].done==true
        elseif n=="IS_PED_IN_ANY_VEHICLE" then return e[a].car==true
        elseif n=="IS_PED_INCAPACITATED" then return e[a].down==true
        elseif n=="IS_PED_IN_COMBAT" then return f.fight==true
        elseif n=="HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return f.los
        elseif n=="GET_ENTITY_HEALTH" then return e[a].hp
        elseif n=="CREATE_CAMERA_WITH_PARAMS" then f.next+=1 f.cams[f.next]={x=b,y=c,z=d} return f.next
        elseif n=="SET_CAM_ACTIVE" then assert(f.cams[a])
        elseif n=="SET_CAM_COORD" then f.cams[a].x,f.cams[a].y,f.cams[a].z=b,c,d
        elseif n=="SET_CAM_ROT" then assert(f.cams[a])
        elseif n=="RENDER_SCRIPT_CAMS" then f.view=a
        elseif n=="DOES_CAM_EXIST" then return f.cams[a]~=nil
        elseif n=="DESTROY_CAM" then assert(not f.view,"destroyed while in use") f.cams[a]=nil
        elseif n=="IS_GAMEPLAY_CAM_RENDERING" then return not f.view
        elseif n:find("TASK_") or n=="CLEAR_PED_TASKS" then assert(e[a] and not e[a].dead,"task on a body") f.tasks[a]=n
        else error("unknown "..n) end
    end
    f.native=native
    f.search={talker=function() return if e.len and not e.len.dead and not f.alarm and w.job and not f.released then "len" else nil end,
        actor=function() return {p={x=2,y=0,z=0}} end,approach=function() f.seen=true end,release=function() f.released=true end,depart=function() f.tasks.len="leaving" end,alarmed=function() return f.alarm==true end}
    f.deal,f.fee=600,900
    local S={deal=function() return f.deal end,value=function() return f.fee end,observe=function(_,_,seen) if seen and f.costly then f.deal,f.fee=450,700 end end,letGo=function(w2,uid,paid)
        if f.locked then return false end
        assert(w2.job.uid==uid) f.letGo,f.took=if paid then "paid" else "free",paid w2.job=nil return true end}
    f.field=Field({call=native,native=native,S=S,search=f.search,people={},exists=function(h) return e[h]~=nil end,dead=function(h) return e[h].dead==true end,
        pos=function(h) return e[h].x,e[h].y,e[h].z end,wander=function(h) f.tasks[h]="wander" end,notify=function(a,b) table.insert(f.notes,a.." / "..b) end,
        log=function() end,hash=5,dollars=function(n) return "$"..n end,broker="John Dog"})
    -- What the runtime does each frame.
    function f.run(s) for _=1,math.ceil((s or .1)*20) do
        w.t+=.05
        local t=f.ui.talk
        if t and (not f.field.valid(w,f.rt,t) or f.field.interrupted(f.rt)) then f.ui.talk=nil end
        if f.ui.talk then f.field.refresh(w,f.ui.talk) end
        f.field.frame(w,f.rt,f.ui,.05)
        f.field.prompt(w,if f.ui.talk then nil else f.field.near(w,f.rt))
    end end
    function f.talk() f.ui.talk=f.field.begin(w,f.rt) f.run() return f.ui.talk end
    function f.say(test)
        local t=f.ui.talk
        for i,x in ipairs(t.items) do if test(x.choice) then t.row=i local r=f.field.choose(w,f.rt,t) if r.over then f.ui.talk=nil end f.run() return r end end
        error("not on offer: "..t.prompt)
    end
    function f.prompt() local n,one=0 for _,p in pairs(f.prompts) do n+=1 one=p end assert(n<=1,"two prompts") return one end
    function f.clean() f.run(1) assert(not f.view and next(f.cams)==nil,"the camera was not given back") end
    -- Follow the first line that is not an ending until one of these is on offer.
    function f.reach(act)
        for _=1,8 do
            for _,x in ipairs(f.ui.talk.items) do if x.choice.act==act then return end end
            f.say(function(c) return c.to~=nil and not c.act end)
        end
        error("never offered "..act)
    end
    return f,w
end

test("knowing the routine opens a line that gets him away from his guards",function()
    local f,w=setup() local function offered() for _,x in ipairs(f.ui.talk.items) do if x.choice.act=="lure" then return true end end return false end
    f.talk() same(offered(),false) f.ui.talk=nil f.run()
    f.search.lureable=function() return true end f.search.lure=function() f.lured=true return true end
    f.talk() same(offered(),true) f.say(function(c) return c.act=="lure" end) same(f.lured,true) same(f.ui.talk,nil) same(w.job~=nil,true)
    f.search.lure=function() return false end f.talk() same(f.say(function(c) return c.act=="lure" end).refused,true)
end)
test("the prompt says Talk, only beside someone you can talk to",function()
    local f,w=setup() f.run() local p=f.prompt() same(p.text,"Talk") same(p.on,true)
    f.rt.x=-10 f.run() same(f.prompt(),nil)
    f.rt.x=0 f.los=false f.run() same(f.prompt(),nil)
    f.los=true f.rt.car="car" f.run() same(f.prompt(),nil)
    f.rt.car=nil f.ents.len.car=true f.run() same(f.prompt(),nil)
    f.ents.len.car=nil f.alarm=true f.run() same(f.prompt(),nil)
    f.alarm=nil w.options.gamePrompt=false f.run() same(f.prompt(),nil)
    w.options.talkFocus=false f.run() same(f.prompt().text,"Talk","no way left to see it")
end)
test("pressing it counts once",function()
    local f=setup() f.run() f.prompt().done=true same(f.field.pressed(),true) same(f.field.pressed(),false) same(f.prompt(),nil)
end)
test("a prompt GTA dropped with a save load comes back",function()
    local f=setup() f.run() table.clear(f.prompts) f.run(3) same(f.prompt().text,"Talk")
end)
test("an older VISE keeps our own hint and never leaves a blank prompt",function()
    local f=setup() f.labels=false f.run(2) same(f.prompt(),nil) same(f.field.prompting(),false)
    f=setup() f.refuse=true f.run(2) same(f.prompt(),nil) same(f.field.prompting(),false)
    assert(f.talk(),"the key stopped working too")
end)
test("a talk faces you both, moves the camera in and gives it back",function()
    local f=setup() assert(f.talk()) same(f.seen,true) same(f.view,true) same(f.tasks.len,"TASK_TURN_PED_TO_FACE_COORD") same(f.prompt(),nil)
    f.run(2) same(f.tasks.len,"TASK_STAND_STILL")
    f.ui.talk=nil f.clean() same(f.tasks.len,"wander") same(f.rt.me,"me")
end)
test("the camera can be switched off",function()
    local f,w=setup() w.options.talkCamera=false assert(f.talk()) f.run(1) same(f.view,nil) same(next(f.cams),nil)
end)
test("letting them go closes the job, sends them off and stays closed",function()
    local f,w=setup() f.talk() f.reach("spare") f.say(function(c) return c.act=="spare" end)
    same(f.letGo,"free") same(w.job,nil) same(f.released,true) same(f.rt.pin,nil) same(f.rt.gpsJob,nil) same(Known.scene(w,"t1:7"),"done")
    assert(f.ui.talk,"no goodbye") f.say(function(c) return c.act=="leave" end) same(f.ui.talk,nil) f.clean() same(f.tasks.len,"leaving")
    same(f.prompt(),nil)
end)
test("taking the money closes it too",function()
    local f=setup() f.talk() f.reach("bribe") local t=f.ui.talk
    local shown for _,x in ipairs(t.items) do if x.choice.act=="bribe" then shown=x[1]..(x.note or "") end end assert(shown:find("$600",1,true),shown)
    f.say(function(c) return c.act=="bribe" end) same(f.letGo,"paid")
end)
test("the price they name is the price you get",function()
    local f=setup() f.costly=true f.talk() f.reach("bribe")
    local function shown(act) for _,x in ipairs(f.ui.talk.items) do if x.choice.act==act then return x[1]..(x.note or "") end end end
    -- Being seen costs a bonus. That is settled before anyone names a figure.
    assert(shown("bribe"):find("$450",1,true),shown("bribe")) assert(shown("finish"):find("$700",1,true),shown("finish"))
    -- Whatever happens to the bonuses now, an offer stands. The job's own pay keeps up.
    f.deal,f.fee=300,500 f.run(1.2)
    assert(shown("bribe"):find("$450",1,true),shown("bribe")) assert(shown("finish"):find("$500",1,true),shown("finish"))
    f.say(function(c) return c.act=="bribe" end) same(f.took,450)
end)
test("if the campaign can't close the job, nothing is half done",function()
    local f,w=setup() f.locked=true f.talk() f.reach("spare") local node=f.ui.talk.node
    local e=f.say(function(c) return c.act=="spare" end) same(e.refused,true) same(f.ui.talk.node,node)
    assert(w.job and not f.released and f.rt.pin and Known.scene(w,"t1:7")~="done")
end)
test("walking away leaves the talk open for later",function()
    local f,w=setup() f.talk() f.rt.x=-9 f.run() same(f.ui.talk,nil) f.clean() same(Known.scene(w,"t1:7"),"left")
    f.rt.x=0 f.run() same(f.prompt().text,"Talk") same(f.talk().node,"again")
end)
test("after \"This is the job\" there is nothing left to say",function()
    local f,w=setup() f.talk() f.reach("finish") f.say(function(c) return c.act=="finish" end)
    same(f.ui.talk,nil) assert(w.job) f.clean() f.run(1) same(f.prompt(),nil) same(f.talk(),nil)
end)
test("a death, a guard's attack, a wound or a new character ends it cleanly",function()
    for _,how in ipairs({"dead","gone","alarm","hurt","swap"}) do
        local f=setup() f.talk() f.run(.5)
        if how=="dead" then f.ents.len.dead=true elseif how=="gone" then f.ents.len=nil elseif how=="alarm" then f.alarm=true
        elseif how=="hurt" then f.ents.me.hp-=20 else f.ents.other={x=0,y=0,z=0,hp=200} f.rt.me="other" end
        f.run() same(f.ui.talk,nil) f.clean()
    end
end)
test("a restart in the middle gives everything back at once",function()
    local f=setup() f.run() f.talk() f.run(.3) f.field.reset() assert(not f.view and next(f.cams)==nil) same(f.prompt(),nil)
    f=setup() f.run() f.field.reset() same(f.prompt(),nil)
end)
test("a lead is announced and written down once",function()
    local f,w=setup() f.talk()
    for _=1,6 do
        if #Known.leads(w)>0 or not f.ui.talk then break end
        local t=f.ui.talk local pick
        for _,x in ipairs(t.items) do if x.choice.lead or (x.choice.to and not x.choice.act) then pick=pick or x.choice end end
        f.say(function(c) return c==pick end)
    end
    same(#Known.leads(w),1) same(#f.notes,1) assert(f.notes[1]:find("New lead",1,true)) same(Known.leads(w)[1].from,w.job.name)
end)
test("the wrong person's name never gets this scene",function()
    local f,w=setup() w.job.name="Somebody Else" f.run() same(f.prompt(),nil) same(f.talk(),nil)
end)
test("every answer has its own sound",function()
    local cue=setup().field.cue
    same(cue({leads={}}),"talkpick") same(cue({leads={"forger"}}),"talklead") same(cue({leads={},act="leave",over=true}),"talkclose")
    same(cue({leads={},act="spare"}),"talkdeal") same(cue({leads={},act="bribe"}),"talkdeal") same(cue({leads={},act="mercy"}),"talkdeal")
    same(cue({leads={},act="spare",refused=true}),"talkno") same(cue({}),"talkpick")
end)
test("a calm gang member uses the same prompt, camera and leads list",function()
    local real=Campaign(C,Config)
    local f=setup() local w=real.new(12) w.options={gamePrompt=true} w.rep=9 f.w=w
    local site for i,b in ipairs(w.bases) do if b.owner=="M7" and not b.head.due then site=i break end end
    local p={uid=900,name="Ana Cole",trait="Bold",grudge=0}
    f.ents.ana={x=2,y=0,z=0,hp=200}
    local street=Street({S=real,w=w,memory={tactic=function() end,question=function() end,peace=function() f.peace=true end},history=function() return {} end,
        canSpare=function() return false end,spared=function() end,place=function() return "" end})
    f.search.talker=function() return nil end
    w.event={kind="Hangout",owner="M7",site=site,person=900,approached=true,ends=0}
    f.rt.visit={e=w.event,lead="ana",actors={{h="ana",kind="lead",identity=p,owner="M7"}}}
    local plain=f.native
    f.field=Field({call=plain,native=plain,S=real,search=f.search,people={open=street.open,reply=street.choose,refresh=street.refresh},groups=C.groups,state=function() return f.rt end,
        exists=function(h) return f.ents[h]~=nil end,dead=function(h) return f.ents[h].dead==true end,pos=function(h) return f.ents[h].x,f.ents[h].y,f.ents[h].z end,
        wander=function(h) f.tasks[h]="wander" end,notify=function(a,b) table.insert(f.notes,a.." / "..b) end,log=function() end,hash=5,dollars=function(n) return "$"..n end,broker="John Dog"})
    local function run(n) for _=1,n*20 do w.t+=.05 local t=f.ui.talk
        if t and (not f.field.valid(w,f.rt,t) or f.field.interrupted(f.rt)) then f.ui.talk=nil end
        if f.ui.talk then f.field.refresh(w,f.ui.talk) end
        f.field.frame(w,f.rt,f.ui,.05) f.field.prompt(w,if f.ui.talk then nil else f.field.near(w,f.rt)) end end
    run(1) same(f.prompt().text,"Talk")
    f.ui.talk=f.field.begin(w,f.rt) same(f.ui.talk.scene.id,"out1") same(f.ui.talk.role,"Member") same(f.ui.talk.group,C.groups.M7.label)
    run(3) same(f.tasks.ana,"TASK_STAND_STILL") same(f.view,true) assert(w.event.ends>w.t+20)
    local function pick(act) for i,x in ipairs(f.ui.talk.items) do if act and x.choice.act==act or not act and x.choice.lead then f.ui.talk.row=i return f.field.choose(w,f.rt,f.ui.talk) end end error("no "..tostring(act)) end
    pick() same(Known.has(w,"out"),true) same(#f.notes,1)
    same(pick("leave").over,true) f.ui.talk=nil run(1) same(f.tasks.ana,"wander") same(not f.view,true) same(next(f.cams),nil) same(f.prompt(),nil)
    -- Fighting ends it, and nobody offers to chat in the middle of a battle.
    w.event={kind="Hangout",owner="M7",site=site,person=900,approached=true,ends=0} f.rt.visit.e=w.event
    run(1) assert(f.prompt()) f.fight=true run(1) same(f.prompt(),nil)
end)
test("coming back after leaving early still teaches what they know",function()
    local f,w=setup()
    for _,s in ipairs(Targets) do
        local back=s.nodes.again.ask same(back[1][1],"Where were we?") assert(s.nodes[back[1].to],s.name)
        for _,act in ipairs({"spare","bribe"}) do local has for _,c in ipairs(back) do has=has or c.act==act end assert(has,s.name.." lost "..act) end
    end
    f.talk() f.say(function(c) return c.to~=nil and not c.act end) f.ui.talk=nil f.run(1)
    f.talk() same(f.ui.talk.node,"again") f.say(function(c) return c.to~=nil and not c.act end)
    for _=1,8 do if #Known.leads(w)>0 then break end
        local taught for _,x in ipairs(f.ui.talk.items) do taught=taught or x.choice.lead end
        f.say(function(c) return if taught then c.lead~=nil else c.to~=nil and not c.act end) end
    assert(#Known.leads(w)>0,"nothing learned")
end)
test("someone fighting anybody won't stop to talk, and a talk that ends never calls off their fight",function()
    for _,foe in ipairs({"rival","me"}) do
        local S=Campaign(C,Config) local w=S.new(12) w.options={} w.rep=0
        local site for i,b in ipairs(w.bases) do if b.owner=="M7" and not b.head.due then site=i break end end
        local fighting,task local rt={me="me",x=0,y=0,z=0} local at={me={0,0,0},ana={2,0,0}}
        local function call(n,_,a,b)
            if n:find("IS_PED_IN_COMBAT") then return fighting~=nil and a=="ana" and (b==fighting or b==string.rep("\0",16)) end
            if n:find("LOS") then return true elseif n:find("HEALTH") then return 200 elseif n:find("TASK") and a=="ana" then task=n return end
            return false
        end
        local st=Street({S=S,w=w,memory={tactic=function() end,question=function() end,peace=function() end},history=function() return {} end,canSpare=function() return false end,spared=function() end,place=function() return "" end})
        w.event={kind="Hangout",owner="M7",site=site,person=900,approached=true,ends=0}
        rt.visit={e=w.event,lead="ana",actors={{h="ana",identity={uid=900,name="Ana",trait="Bold",grudge=0},owner="M7"}}}
        local field=Field({call=call,native=call,S=S,search={talker=function() end},people={open=st.open,refresh=st.refresh,reply=st.choose},groups=C.groups,state=function() return rt end,
            exists=function() return true end,dead=function() return false end,pos=function(h) return table.unpack(at[h]) end,wander=function() task="WANDER" end,notify=function() end,log=function() end,dollars=tostring,broker="J"})
        same(field.near(w,rt),"ana") local ui={talk=field.begin(w,rt)}
        local function run(s) for _=1,s*20 do w.t+=.05 if ui.talk and not field.valid(w,rt,ui.talk) then ui.talk=nil end field.frame(w,rt,ui,.05) end end
        run(.5) fighting=foe task="COMBAT" run(2) same(ui.talk,nil) same(task,"COMBAT") same(field.near(w,rt),nil)
    end
end)
print("talk field tests done")
