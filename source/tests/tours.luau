-- Walkthroughs borrow GTA's camera. Whatever happens, they must give it back.
local Tours=require("../src/tours")
local Shots=require("../src/tourshots")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b).."\n     got "..tostring(a),2) end end
local function setup(store)
    local f={calls={},store=store or {},notes={},hp=200,stars=0,loaded=true,ground=true,camera=true,cam=7,rows={}}
    f.sites={{label="La Perle Trap House",x=900,y=0,z=5},{label="Stash House",x=5000,y=0,z=13},{label="Weed Grow",x=100,y=0,z=30}}
    f.w={t=0,crew={},bases={{owner="S4S"},{owner="Kolt"},{owner="Crew"}},options={}}
    f.rt={me="me",x=0,y=0,z=0}
    f.ui={open=false,tab=1}
    f.frozen=false f.rendering=false f.focus=false f.alive={}
    f.t=Tours({
        store={get=function(k) return f.store[k] end,set=function(k,v) f.store[k]=v return true end},
        log=function(s) f.logged=s end,sites=f.sites,player="Crew",staged=function() return f.staged==true end,
        notify=function(...) table.insert(f.notes,{...}) end,
        call=function(name,sig,...)
            local a={...}
            f.calls[name]=(f.calls[name] or 0)+1
            if f.fail==name then return nil end
            if name=="CAMERA::IS_GAMEPLAY_CAM_RENDERING" then return f.camera
            elseif name=="CAMERA::CREATE_CAMERA_WITH_PARAMS" then f.alive[f.cam]=true f.eye={a[2],a[3],a[4]} f.rot={a[5],a[6],a[7]} return f.cam
            elseif name=="CAMERA::SET_CAM_COORD" then f.eye={a[2],a[3],a[4]} if a[5] then f.forced=(f.forced or 0)+1 end
            elseif name=="CAMERA::SET_CAM_ROT" then f.rot={a[2],a[3],a[4]}
            elseif name=="CAMERA::DOES_CAM_EXIST" then return f.alive[a[1]]==true
            elseif name=="CAMERA::DESTROY_CAM" then f.alive[a[1]]=nil
            elseif name=="CAMERA::RENDER_SCRIPT_CAMS" then f.rendering=a[1]
            elseif name=="STREAMING::SET_FOCUS_POS_AND_VEL" then f.focus=true
            elseif name=="STREAMING::CLEAR_FOCUS" then f.focus=false
            elseif name=="STREAMING::LOAD_SCENE_START_SPHERE" then f.scene=true return true
            elseif name=="STREAMING::LOAD_SCENE_STOP" then f.scene=false
            elseif name=="STREAMING::IS_LOAD_SCENE_LOADED" then return f.loaded
            elseif name=="STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" then return false
            elseif name=="ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION" then return f.ground
            elseif name=="ENTITY::FREEZE_ENTITY_POSITION" then f.frozen=a[2]
            elseif name=="ENTITY::GET_ENTITY_HEALTH" then return f.hp
            elseif name=="PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS" then return f.foes or 0
            elseif name=="PED::IS_PED_SHOOTING" then return f.shooting==true
            elseif name=="PED::IS_PED_IN_MELEE_COMBAT" then return f.melee==true
            elseif name=="PLAYER::GET_PLAYER_WANTED_LEVEL" then return f.stars end
        end,
    })
    -- What the game loop does on every frame, between the slower world updates.
    function f.frame(seconds,each) for _=1,math.ceil(seconds*60) do f.t.frame(1/60) if each then each() end end end
    function f.run(seconds) for _=1,math.ceil((seconds or .1)/.1) do f.w.t+=.1 f.t.tick(f.w,f.rt,f.ui,.1) end end
    function f.clean()
        same(f.rendering,false) same(f.frozen,false) same(f.focus,false) same(f.scene or false,false) same(next(f.alive),nil) same(f.t.running(),false)
    end
    f.run()
    return f
end
local function hunt() return {uid=1,name="Len Massey",active=false,hunt={label="Rusty Anchor",x=2000,y=0,z=4,radius=140}} end

test("every walkthrough is short and readable",function()
    assert(#Shots>=4)
    for _,t in ipairs(Shots) do
        assert(#t.shots>=4 and #t.shots<=7,t.id)
        assert(#t.offer<=80,t.offer)
        for _,s in ipairs(t.shots) do
            assert(#s.title<=44,s.title) assert(#s.text<=230,#s.text.." "..s.text)
            assert(s.at or s.tab,s.title)
            assert(not (s.title..s.text):find("—"),s.title)
        end
    end
end)
test("a walkthrough is offered once, and never again after a reload",function()
    local f=setup() f.w.job=hunt() f.run(30) same(#f.notes,1) f.run(300) same(#f.notes,1)
    local g=setup(f.store) g.w.job=hunt() g.run(60) same(#g.notes,0)
end)
test("offers wait for a calm moment and respect the switch",function()
    for _,k in ipairs({"car","fight","stars","menu"}) do
        local f=setup() f.w.job=hunt()
        if k=="car" then f.rt.car="v" elseif k=="fight" then f.rt.scene={owner="M7",battle=true} elseif k=="stars" then f.stars=2 else f.ui.open=true end
        f.run(30) same(#f.notes,0)
        if k=="car" then f.rt.car=nil f.run(15) same(#f.notes,1) end
    end
    local f=setup() f.t.offers(false) f.w.job=hunt() f.run(60) same(#f.notes,0) same(f.t.offering(),false)
end)
test("the key starts the offered one, and only while it is offered",function()
    local f=setup() same(f.t.accept(f.w,f.rt,f.ui),false)
    f.w.job=hunt() f.run(15) same(f.t.accept(f.w,f.rt,f.ui),true) same(f.t.running(),true)
    f=setup() f.w.job=hunt() while #f.notes==0 do f.run() end f.run(14) same(f.t.accept(f.w,f.rt,f.ui),false)
end)
test("a far place loads behind the map, then the camera looks at it",function()
    local f=setup() f.loaded=false f.w.job=hunt()
    assert(f.t.start("job",f.w,f.rt,f.ui)) f.t.next(f.w,f.rt,f.ui) f.run(1)
    local v={} f.t.view(v) same(v.tour.map,true) same(f.rendering,false) same(f.focus,true)
    f.loaded=true f.run(1) v={} f.t.view(v) same(v.tour.map,false) same(f.rendering,true) same(f.frozen,true)
    -- Forward is (-sin z cos x, cos z cos x, sin x). It has to point from the eye to the place.
    local x,z=f.rot[1],f.rot[3]
    local dx,dy,dz=2000-f.eye[1],0-f.eye[2],4-f.eye[3]
    local n=math.sqrt(dx*dx+dy*dy+dz*dz)
    assert((-math.sin(z)*math.cos(x)*dx+math.cos(z)*math.cos(x)*dy+math.sin(x)*dz)/n>.98)
    f.t.stop() f.run(1) f.clean()
end)
test("a place that does not load in three seconds stays on the map",function()
    local f=setup() f.loaded=false f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(4)
    local v={} f.t.view(v) same(v.tour.map,true) same(f.focus,false) same(f.scene,false) same(f.t.running(),true)
    f.t.stop() f.run(1) f.clean()
end)
test("walking through every shot ends it and gives everything back",function()
    for _,t in ipairs(Shots) do
        local f=setup() f.w.job=hunt()
        same(f.t.start(t.id,f.w,f.rt,f.ui),true)
        for _=1,#t.shots do same(f.t.running(),true) f.run(1.5) f.t.next(f.w,f.rt,f.ui) end
        f.run(1) f.clean() same(f.t.done(t.id),true)
    end
end)
test("trouble ends it at once",function()
    for _,k in ipairs({"hp","stars","fight","reset"}) do
        local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(2)
        if k=="hp" then f.hp=170 elseif k=="stars" then f.stars=1 elseif k=="fight" then f.rt.scene={owner="M7",battle=true} else f.t.reset() end
        f.run(.2) f.clean() same(f.t.done("job"),false)
    end
end)
test("ground under the player comes back before they can fall",function()
    local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(2) f.ground=false f.t.stop() f.run(1)
    same(f.rendering,false) same(f.frozen,true) f.ground=true f.run(.2) f.clean()
    f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(2) f.ground=false f.t.stop() f.run(6) f.clean()
end)
test("it will not start in a car, a fight or while another mod has the camera",function()
    local f=setup() f.rt.car="v" local ok,why=f.t.start("job",f.w,f.rt,f.ui) same(ok,false) assert(why)
    f=setup() f.camera=false ok,why=f.t.start("job",f.w,f.rt,f.ui) same(ok,false) assert(why:find("camera"))
    f=setup() f.stars=1 same(f.t.start("job",f.w,f.rt,f.ui),false)
end)
test("people around the player keep far shots on the map",function()
    for _,k in ipairs({"scene","guard"}) do
        local f=setup() f.w.job=hunt() if k=="scene" then f.rt.scene={owner="M7"} else f.rt.guard={} end
        f.t.start("job",f.w,f.rt,f.ui) f.t.next(f.w,f.rt,f.ui) f.run(1) same(f.focus,false) local v={} f.t.view(v) same(v.tour.map,true) f.t.stop() f.run(1) f.clean()
    end
end)
test("a camera that cannot be made leaves the captions on the map",function()
    local f=setup() f.fail="CAMERA::CREATE_CAMERA_WITH_PARAMS" f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(2)
    local v={} f.t.view(v) same(v.tour.map,true) same(f.rendering,false) same(f.focus,false) f.t.stop() f.run(1) f.clean()
end)
test("the menu walkthrough opens real tabs and never touches the camera",function()
    local f=setup() f.t.start("menu",f.w,f.rt,f.ui) f.run() same(f.ui.open,true)
    local seen={}
    while f.t.running() do seen[f.ui.tab]=true local v={} f.t.view(v) same(v.tour.map,false) f.t.next(f.w,f.rt,f.ui) f.run() end
    for _,n in ipairs({1,2,3,4,5,7,8}) do assert(seen[n],"tab "..n) end
    same(f.calls["CAMERA::CREATE_CAMERA_WITH_PARAMS"],nil)
end)

local function apart(a,b) return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2) end
test("the camera moves on every frame, not only on world updates",function()
    local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(1) f.t.next(f.w,f.rt,f.ui) f.run(1)
    same(f.rendering,true)
    local last,still=f.eye,0
    f.frame(1,function() if apart(f.eye,last)==0 then still+=1 end last=f.eye end)
    same(still,0)
end)
test("the picture is only reset on a cut",function()
    local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(1) f.t.next(f.w,f.rt,f.ui) f.run(1)
    f.forced=0 f.frame(2) f.run(1) same(f.forced,0)
end)
test("the next shot of the same place glides without loading it again",function()
    local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(1)
    local t for _,s in ipairs(Shots) do if s.id=="job" then t=s end end
    local at for i=1,#t.shots-1 do if t.shots[i].at=="job" and t.shots[i+1].at=="job" then at=i break end end
    for _=2,at do f.t.next(f.w,f.rt,f.ui) f.run(1) f.frame(3) end
    same(f.rendering,true) same(f.focus,true)
    local loads,before=f.calls["STREAMING::LOAD_SCENE_START_SPHERE"],f.eye
    f.forced=0
    f.t.next(f.w,f.rt,f.ui)
    local v={} f.t.view(v) same(v.tour.map,false) same(v.tour.index,at+1)
    assert(apart(f.eye,before)<1,"the camera jumped")
    local last,most=f.eye,0
    f.frame(3,function() most=math.max(most,apart(f.eye,last)) last=f.eye end)
    assert(apart(f.eye,before)>3,"the camera did not move on") assert(most<2,"a step of "..most.." m in one frame")
    same(f.calls["STREAMING::LOAD_SCENE_START_SPHERE"],loads) same(f.forced,0) same(f.focus,true)
    f.t.stop() f.run(1) f.clean()
end)
test("loading stops once the place is there",function()
    local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.run(1) f.t.next(f.w,f.rt,f.ui) f.run(1)
    same(f.rendering,true) same(f.focus,true) same(f.scene,false)
end)
test("coming back waits until the streets around you are loaded",function()
    local f=setup() f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui)
    local t for _,s in ipairs(Shots) do if s.id=="job" then t=s end end
    while f.t.running() do
        local v={} f.t.view(v)
        if t.shots[v.tour.index].at=="me" and f.calls["STREAMING::SET_FOCUS_POS_AND_VEL"] then
            same(v.tour.map,true) f.run(1) v={} f.t.view(v) same(v.tour.map,false) f.t.stop() f.run(1) f.clean() return
        end
        f.run(1) f.t.next(f.w,f.rt,f.ui)
    end
end)
test("frames do nothing while the map, the menu or no walkthrough is up",function()
    local f=setup() f.t.frame(.02) f.loaded=false f.w.job=hunt() f.t.start("job",f.w,f.rt,f.ui) f.t.next(f.w,f.rt,f.ui)
    local n=f.calls["CAMERA::SET_CAM_COORD"] f.frame(.5) same(f.calls["CAMERA::SET_CAM_COORD"],n)
    f=setup() f.t.start("menu",f.w,f.rt,f.ui) f.frame(.5) same(f.calls["CAMERA::SET_CAM_COORD"],nil)
end)
test("the menu walkthrough plays from inside a car, but not in a chase or a fight",function()
    local f=setup() f.rt.car="v" assert(f.t.start("menu",f.w,f.rt,f.ui)) f.run(1) assert(f.t.running())
    f.stars=4 f.run(1) f.clean()
    for _,why in ipairs({"stars","foes","shooting","melee"}) do
        f=setup() f.rt.car="v" f[why]=if why=="stars" or why=="foes" then 3 else true
        local ok,text=f.t.start("menu",f.w,f.rt,f.ui) same(ok,false) assert(#text>10) same(f.t.running(),false)
    end
end)
test("a gunfight without stars is still a fight",function()
    local f=setup() f.w.job=hunt() f.foes=2 same(f.t.start("job",f.w,f.rt,f.ui),false) f.run(120) same(#f.notes,0)
    f.foes=0 f.t.start("job",f.w,f.rt,f.ui) f.run(1) assert(f.t.running()) f.foes=1 f.run(1) f.clean()
end)
test("people from a visit, an event or a run keep the camera near you too",function()
    for _,k in ipairs({"visit","enc","staged"}) do
        local f=setup() f.w.job=hunt() if k=="staged" then f.staged=true else f.rt[k]={} end
        f.t.start("job",f.w,f.rt,f.ui) f.t.next(f.w,f.rt,f.ui) f.run(4) same(f.focus,false) same(f.frozen,false)
    end
end)
test("an offer behind the menu waits for you",function()
    for _,k in ipairs({"open","talk"}) do
        local f=setup() f.w.job=hunt() while #f.notes==0 do f.run() end
        f.ui[k]=true f.run(60) f.ui[k]=false assert(f.t.accept(f.w,f.rt,f.ui),k)
    end
end)
