-- A site you could go into stays that way, whoever holds it.
local lib=require("../release/Extended/scripts/lib/perpetuityextended_people")
local guide=require("../release/Extended/scripts/lib/perpetuityextended_guide")
local World=require("../src/catalog")
local C=World
local n=0
local function test(name,f) local ok,e=pcall(f) if not ok then error(name..": "..tostring(e),0) end n+=1 print("PASS "..name) end
local quietNatives={["PLAYER::GET_PLAYER_WANTED_LEVEL"]=0,["PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS"]=0,
    ["PED::IS_PED_SHOOTING"]=false,["PED::IS_PED_IN_MELEE_COMBAT"]=false}
local target
for i,p in ipairs(C.sites) do if p.label=="Stash House" then target=i end end
local site=C.sites[target]
local function world(owner,o)
    o=o or {}
    local g={regroup=true,rec=130000,res=if o.split then 0 else 130000,done=3,cleared=true,active=false,night=true,opens=0,logs={}}
    local w={t=0,world=86400,takes=0,bases={}}
    for i,p in ipairs(C.sites) do w.bases[i]={owner=p.owner} end
    w.bases[target]={owner=owner,vacantUntil=o.vacant}
    local function call(k,_,id,a,b)
        if quietNatives[k]~=nil then return quietNatives[k] end
        if k:find("COMPOUND",1,true) and id~=site.compound then
            assert(not k:find("::_SET_",1,true),"touched a site that isn't shut: "..k)
            return if k:find("IS_STATE_FLAG") then false else 0
        end
        if k=="MISC::_GET_RECOVERY_TIME_OF_COMPOUND" then return g.rec end
        if k=="MISC::_GET_RESET_TIME_OF_COMPOUND" then return g.res end
        if k=="MISC::_SET_RECOVERY_TIME_OF_COMPOUND" then g.rec=a return end
        if k=="MISC::_SET_SCHEDULED_RESET_TIME_OF_COMPOUND" then g.res=a return end
        if k=="MISC::_GET_CURRENT_NUMBER_OF_TASKS_IN_COMPOUND" then return 3 end
        if k=="MISC::_GET_COMPOUND_NUM_COMPLETED_TASKS" then return g.done end
        if k=="MISC::_IS_STATE_FLAG_OF_COMPOUND_SET" then return ({[10]=g.regroup,[11]=g.cleared,[6]=g.active})[a] end
        if k=="MISC::_SET_STATE_FLAG_OF_COMPOUND" then assert(a==10 and b==false) g.regroup=false g.opens+=1 return end
        error(k)
    end
    local L=lib.localSpawns(C,{},call,nil,nil,nil,nil,tostring,function(s) table.insert(g.logs,s) end)
    local rt={me="P",x=site.x+300,y=site.y,z=site.z}
    function g.run(seconds) for _=1,seconds*4 do w.t+=.25 L.reopen(w,{},rt,100000,215) end end
    g.w,g.rt,g.L=w,rt,L
    return g
end
test("a shut site opens again whoever holds it, even at night",function()
    for _,row in ipairs({{C.player},{site.owner},{"PTT"},{"Vacant",{vacant=999999}}}) do
        local g=world(row[1],row[2]) assert(g.L.shut(target)) g.run(30)
        assert(g.opens==1 and not g.regroup and g.rec==99999 and g.res==99999,row[1]) assert(not g.L.shut(target))
        g.run(60) assert(g.opens==1,"opened twice")
        -- Fought over again: it opens again.
        g.regroup=true g.rec=150000 g.res=150000 g.run(40) assert(g.opens==2,row[1].." stayed shut after a second fight")
    end
end)
test("it waits while you are there, in a fight or not done",function()
    for _,f in ipairs({function(g) g.rt.x=site.x+100 end,function(g) g.rt.scene={i=target} end,function(g) g.w.war={site=target} end,
        function(g) g.w.claim={site=target} end,function(g) g.active=true end,function(g) g.done=1 end,function(g) g.cleared=false end}) do
        local g=world(C.player) f(g) g.run(200) assert(g.opens==0 and g.rec==130000)
    end
end)
test("dates that never match can't keep it shut for good",function()
    local g=world(site.owner,{split=true}) g.run(120) assert(g.opens==0) g.run(400) assert(g.opens==1 and g.res==0)
end)
-- Doors. The door is 1.5 m east of you.
local function place(owner,o)
    local g={flags=o.flags,asks={},logs={},told=0,moved=nil,shut=o.shut,room=o.room or 7,ready=o.ready~=false}
    local w={t=0,bases={[target]={owner=owner}}}
    local rt={me="P",x=site.x,y=site.y,z=site.z,scene={i=target,center=site,owner=owner}}
    local function call(k,_,a,b,c,d)
        if k=="VISE::_DOOR_FIND_NEAREST" then return "0x00000000000000AB" end
        if k=="VISE::_DOOR_GET_INFO" then return true,g.flags,0,0 end
        if k=="VISE::_DOOR_GET_POS" then return true,site.x+1.5,site.y,site.z end
        if k=="OBJECT::_REQUEST_SET_DOOR_FLAGS" then table.insert(g.asks,c) if o.obeys then g.flags=0 end return end
        if k=="PATH::_FIND_CLOSEST_NAVMESH_POINT" then if o.void then return 0,0,0 end return a,b,site.z-1 end
        if k=="INTERIOR::GET_INTERIOR_AT_COORDS" then return g.room end
        if k=="INTERIOR::IS_INTERIOR_READY" then return g.ready end
        if k=="ENTITY::SET_ENTITY_COORDS_NO_OFFSET" then g.moved={b,c,d} return end
        error(k)
    end
    local D=guide.doors({call=call,log=function(s) table.insert(g.logs,s) end,notify=function(_,body) g.told+=1 assert(body:find("Press H",1,true)) end,
        player=C.player,shut=function() return g.shut==true end})
    function g.run(s) for _=1,s*2 do w.t+=.5 D.tick(w,rt,80) end end
    g.w,g.rt,g.D=w,rt,D
    return g
end
test("a locked door at your site unlocks, sealed or not",function()
    for _,flags in ipairs({1,0x1000001}) do
        local g=place(C.player,{flags=flags,obeys=true}) g.run(10)
        assert(#g.asks==1 and g.asks[1]==flags and g.told==0 and not g.D.offered(g.w))
    end
end)
test("a door that won't unlock can be walked through",function()
    local g=place(C.player,{flags=0x1000001}) g.run(6)
    assert(#g.asks>=3 and g.told==1 and g.D.offered(g.w)) assert(g.D.pass(g.w,g.rt))
    assert(g.moved[1]>site.x+2 and math.abs(g.moved[2]-site.y)<.01 and g.moved[3]==site.z)
    assert(not g.D.offered(g.w) and not g.D.pass(g.w,g.rt))
end)
test("never into a room GTA hasn't loaded, or into nothing",function()
    for _,o in ipairs({{flags=1,ready=false},{flags=1,void=true}}) do local g=place(C.player,o) g.run(10) assert(not g.D.offered(g.w) and g.told==0) end
    local g=place(C.player,{flags=1}) g.run(6) g.rt.x-=3 assert(not g.D.pass(g.w,g.rt) and not g.moved)
end)
test("a rival's locks are left alone unless GTA shut the place",function()
    local g=place("Kolt",{flags=1,obeys=true}) g.run(10) assert(#g.asks==0) g.shut=true g.run(3) assert(#g.asks==1 and g.flags==0)
end)
test("a site changing hands counts as yours, and distance and cars matter",function()
    local g=place("Vacant",{flags=1,obeys=true}) g.rt.scene.handoff=5 g.run(3) assert(#g.asks==1)
    g=place(C.player,{flags=1,obeys=true}) g.rt.x+=200 g.run(3) assert(#g.asks==0)
    g=place(C.player,{flags=1,obeys=true}) g.rt.car=true g.run(3) assert(#g.asks==0)
end)
test("searching for doors stays cheap",function()
    local ms,searches,stood=0,0,nil
    local w={t=0,bases={[target]={owner=C.player}}}
    local rt={me="P",x=site.x,y=site.y,z=site.z,scene={i=target,center=site,owner=C.player}}
    local D=guide.doors({now=function() return ms end,log=function() end,notify=function() end,player=C.player,call=function(k)
        if k=="VISE::_DOOR_FIND_NEAREST" then ms+=18 searches+=1 return "0x0000000000000000" end
        error(k)
    end})
    for _=1,600 do w.t+=.1 D.tick(w,rt,80) end
    assert(searches==1,"standing still kept searching: "..searches) searches=0
    -- Walking past doors is free. Stopping at one looks once, and not again a moment later.
    searches=0 for _=1,600 do w.t+=.1 rt.x+=.1 D.tick(w,rt,80) end
    assert(searches==0,"searched while walking: "..searches)
    for _=1,40 do w.t+=.1 D.tick(w,rt,80) end assert(searches==1,searches)
    rt.x+=5 for _=1,40 do w.t+=.1 D.tick(w,rt,80) end assert(searches==2)
    rt.x-=5 for _=1,40 do w.t+=.1 D.tick(w,rt,80) end assert(searches==2,"searched the same place twice")
    for _=1,600 do w.t+=.1 D.tick(w,rt,80) end
    rt.x+=5 for _=1,40 do w.t+=.1 D.tick(w,rt,80) end assert(searches==3,"never looked again")
end)
print(n.." door and reopening tests")
