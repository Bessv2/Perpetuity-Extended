-- Walkthroughs. Each one is a few shots of real places with a caption. The
-- camera, the streaming focus and the player are borrowed, so every way out of
-- here ends in release().
local Shots=Shots or require("./tourshots")
local near=250 -- meters around the player that are loaded anyway
local wait=3 -- seconds a place gets to load before the map stands in for it
local window=12 -- seconds an offer stays open
local travel=2.2 -- seconds the camera takes between two shots of one place
return function(o)
    local T={list=Shots}
    local call=o.call
    local saved={seen={},done={},off=false}
    local run,offer,landing
    local now,calm,nextOffer,wasOpen,opened=0,0,8,false,false
    do
        local ok,data=pcall(o.store.get,"tours")
        if ok and type(data)=="table" then
            for _,k in ipairs({"seen","done"}) do
                if type(data[k])=="table" then for _,t in ipairs(Shots) do saved[k][t.id]=data[k][t.id]==true or nil end end
            end
            saved.off=data.off==true
        end
    end
    local function keep() pcall(o.store.set,"tours",{v=1,seen=saved.seen,done=saved.done,off=saved.off}) end
    local function find(id) for _,t in ipairs(Shots) do if t.id==id then return t end end end
    local function away(rt,p) return math.sqrt((rt.x-p.x)^2+(rt.y-p.y)^2) end

    -- Streaming -----------------------------------------------------------
    local function loaded()
        if run.loading then run.loading=nil call("STREAMING::LOAD_SCENE_STOP","->") end
    end
    local function unload()
        if not run then return end
        loaded()
        if run.focus then run.focus=nil call("STREAMING::CLEAR_FOCUS","->") end
    end
    local function release(at_once)
        if not run then return end
        local r=run
        if r.rendering then call("CAMERA::RENDER_SCRIPT_CAMS","b,b,i32,b,b,i32->",false,false,0,true,false,0) end
        if r.cam and call("CAMERA::DOES_CAM_EXIST","i32->b",r.cam) then
            call("CAMERA::SET_CAM_ACTIVE","i32,b->",r.cam,false)
            call("CAMERA::DESTROY_CAM","i32,b->",r.cam,false)
        end
        unload()
        run=nil
        if r.frozen then
            -- The ground here may have unloaded while the camera was away.
            if r.traveled and not at_once then landing={me=r.frozen,x=r.x,y=r.y,z=r.z,left=5}
            else call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",r.frozen,false) end
        end
    end
    local function settle(dt)
        landing.left-=dt
        if landing.left>0 and call("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION","v3->b",landing.x,landing.y,landing.z)==false then return end
        call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",landing.me,false)
        landing=nil
    end

    -- What stops a walkthrough. The first list also keeps one from starting.
    -- seated: a walkthrough of the menu works from inside a car.
    local function danger(w,rt,seated)
        if call("PED::IS_PED_SHOOTING","h->b",rt.me)==true or call("PED::IS_PED_IN_MELEE_COMBAT","h->b",rt.me)==true
            or (call("PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS","h,v3,f32,i32->i32",rt.me,rt.x,rt.y,rt.z,150,0) or 0)>0 then return "Finish the fight first." end
        local s=rt.scene
        if s and (s.battle or w.t<(s.combatUntil or 0)) then return "Finish the fight first." end
        if (call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me) or 0)>0 then return "Lose the police first." end
        if rt.car and not seated then return "Get out of the car first." end
    end
    local function blocked(w,rt)
        local why=danger(w,rt)
        if why then return why end
        if landing then return "Wait a moment and try again." end
        if call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")==true then return "Wait until the switch is over." end
        if call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==false then return "Something else is using the camera." end
    end

    -- Shots ---------------------------------------------------------------
    local function site(w,rt,mine)
        local best,d
        for i,p in ipairs(o.sites) do
            local owner=w.bases[i] and w.bases[i].owner
            if not p.retired and owner and owner~="Vacant" and (owner==o.player)==mine then
                local r=away(rt,p)
                if not d or r<d then best,d=p,r end
            end
        end
        return best
    end
    local function place(at,w,rt)
        if at=="city" then return {x=-16.9,y=-905,z=40,label="Vice City"} end
        if at=="job" then
            local h=w.job and w.job.hunt
            if h then return h end
        end
        if at=="rival" or at=="own" or at=="job" then
            local p=site(w,rt,at=="own") or site(w,rt,at~="own")
            if p then return p end
        end
        return {x=rt.x,y=rt.y,z=rt.z,label="You"}
    end
    local function aim(r)
        local p=r.place
        local eye={p.x+math.cos(r.angle)*r.far,p.y+math.sin(r.angle)*r.far,p.z+r.high}
        local dx,dy,dz=p.x-eye[1],p.y-eye[2],p.z+1-eye[3]
        -- Radians. North is zero and turning left is positive.
        return eye,{math.atan2(dz,math.sqrt(dx*dx+dy*dy)),0,math.atan2(-dx,dy)}
    end
    -- The last argument of both setters resets the game's picture smoothing.
    -- That belongs on a cut. On a moving camera it shows as stutter.
    local function film(rt,cut)
        local r=run
        local eye,turn=aim(r)
        if not r.cam then
            local cam=call("CAMERA::CREATE_CAMERA_WITH_PARAMS","u32,v3,v3,f32,b,i32->i32",o.hash or 0,eye[1],eye[2],eye[3],turn[1],turn[2],turn[3],50,true,2)
            if type(cam)~="number" or cam==0 then
                o.log("Walkthrough / no camera. The map is used instead.")
                r.noCamera=true r.map=true unload()
                return
            end
            r.cam=cam
            call("CAMERA::SET_CAM_ACTIVE","i32,b->",cam,true)
        end
        if not r.frozen then r.frozen=rt.me call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",rt.me,true) end
        call("CAMERA::SET_CAM_COORD","i32,v3,b->",r.cam,eye[1],eye[2],eye[3],cut)
        call("CAMERA::SET_CAM_ROT","i32,v3,i32,b->",r.cam,turn[1],turn[2],turn[3],2,cut)
        if not r.rendering then
            r.rendering=true
            call("CAMERA::RENDER_SCRIPT_CAMS","b,b,i32,b,b,i32->",true,false,0,true,false,0)
        end
        r.map=false
    end
    local function show(w,rt,ui)
        local r=run
        local s=r.tour.shots[r.index]
        r.shot=s
        if s.tab then
            unload()
            r.map=false
            if ui.tab~=s.tab or not ui.open then ui.open=true ui.tab=s.tab if o.tab then o.tab() end end
            return
        end
        local p=place(s.at,w,rt)
        local q=r.place
        if r.rendering and not r.map and s.at~="map" and q and p.x==q.x and p.y==q.y and p.z==q.z then
            -- Still the same place. Move there instead of loading it again.
            r.from={r.angle,r.far,r.high} r.moved=0
            return
        end
        unload()
        r.map,r.waited,r.ready,r.from=true,nil,0,nil
        r.place=p
        r.angle,r.far,r.high=(r.index*2.1)%6.28,s.far,s.high
        if s.at=="map" or r.noCamera then return end
        if away(rt,p)<=near then
            -- After a far place, the streets around the player have to come back first.
            if r.traveled then r.waited=0 else film(rt,true) end
            return
        end
        -- Leaving would unload the people around the player. Keep them.
        if rt.scene or rt.guard or rt.visit or rt.enc or o.staged and o.staged() then return end
        local eye=aim(r)
        r.focus,r.traveled=true,true
        if not r.frozen then r.frozen=rt.me call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",rt.me,true) end
        call("STREAMING::SET_FOCUS_POS_AND_VEL","v3,v3->",eye[1],eye[2],eye[3],0,0,0)
        r.loading=call("STREAMING::LOAD_SCENE_START_SPHERE","v3,f32,i32->b",p.x,p.y,p.z,100,0)==true
        r.waited=0
    end

    -- Offers --------------------------------------------------------------
    local due={
        job=function(w) return w.job and w.job.hunt and not w.job.active end,
        menu=function() return opened end,
        territory=function(_,rt) return rt.scene and rt.scene.owner and rt.scene.owner~=o.player and rt.scene.owner~="Vacant" end,
        crew=function(w) return w.crew and #w.crew>0 end,
        runs=function(w) return o.product and o.product(w) end,
    }
    local function suggest(w,rt)
        if saved.off or offer or now<nextOffer or calm<3 then return end
        for _,t in ipairs(Shots) do
            if not saved.seen[t.id] and due[t.id] and due[t.id](w,rt) then
                saved.seen[t.id]=true keep()
                offer={id=t.id,left=window} nextOffer=now+90
                o.notify("Walkthrough: "..t.name,t.offer,window-3,if o.keys then o.keys() else "H")
                return
            end
        end
    end

    -- For the runtime -----------------------------------------------------
    function T.running() return run~=nil end
    function T.onMenu() return run~=nil and run.shot~=nil and run.shot.tab~=nil end
    function T.done(id) return saved.done[id]==true end
    function T.offered() return offer~=nil end
    function T.offering() return not saved.off end
    function T.offers(on) saved.off=not on if saved.off then offer=nil end keep() end
    function T.start(id,w,rt,ui)
        local t=find(id)
        if not t then return false,"That walkthrough is missing." end
        if run then return false,"One is already running." end
        if not t.shots[1].tab then
            local why=blocked(w,rt)
            if why then return false,why end
            ui.open=false
        else
            local why=danger(w,rt,true)
            if why then return false,why end
        end
        offer=nil
        saved.seen[id]=true keep()
        run={tour=t,index=1,hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",rt.me),x=rt.x,y=rt.y,z=rt.z,me=rt.me}
        o.log("Walkthrough / "..t.name)
        show(w,rt,ui)
        return true
    end
    function T.accept(w,rt,ui)
        if not offer or run then return false end
        return (T.start(offer.id,w,rt,ui))
    end
    function T.next(w,rt,ui)
        if not run then return end
        if run.index>=#run.tour.shots then
            saved.done[run.tour.id]=true keep()
            release()
            return
        end
        run.index+=1
        show(w,rt,ui)
    end
    function T.stop(why)
        if not run then return end
        if why then o.log("Walkthrough ended / "..why) end
        release()
    end
    function T.reset()
        release(true)
        if landing then call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",landing.me,false) landing=nil end
        offer=nil calm=0 nextOffer=now+8
    end
    function T.tick(w,rt,ui,dt)
        now+=dt
        if landing then settle(dt) end
        -- Its card waits behind an open menu, so the offer does too.
        if offer and not (ui.open or ui.talk) then offer.left-=dt if offer.left<=0 then offer=nil end end
        if not run then
            if wasOpen and not ui.open then opened=true end
            wasOpen=ui.open
            if ui.open or ui.talk or danger(w,rt) then calm=0 else calm+=dt end
            suggest(w,rt)
            return
        end
        local r=run
        if rt.me~=r.me then T.stop("the character changed") return end
        local hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",rt.me)
        if type(hp)=="number" and type(r.hp)=="number" and hp<r.hp-1 then T.stop("you were hurt") return end
        r.hp=hp
        local why=danger(w,rt,r.shot.tab~=nil)
        if why then T.stop(why) return end
        if r.shot.tab then
            if not ui.open then T.stop("the menu closed") end
            return
        end
        if r.waited then
            r.waited+=dt
            local there=(not r.loading or call("STREAMING::IS_LOAD_SCENE_LOADED","->b")==true)
                and call("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION","v3->b",r.place.x,r.place.y,r.place.z)==true
            r.ready=if there then r.ready+1 else 0
            if r.ready>=3 and r.waited>=.4 then
                r.waited=nil loaded() film(rt,true)
            elseif r.waited>=wait then
                r.waited=nil unload()
                o.log("Walkthrough / "..(r.place.label or "place").." did not load in time. The map is used instead.")
            end
        end
    end
    -- Every frame, unlike tick. The camera drifts around a place and glides
    -- from one shot of it to the next.
    function T.frame(dt)
        local r=run
        if not r or not r.cam or r.map or r.waited or r.shot.tab then return end
        dt=math.clamp(dt,0,.1)
        r.angle+=dt*.03
        if r.from then
            r.moved=math.min(1,r.moved+dt/travel)
            local p=r.moved
            local e=p*p*p*(p*(p*6-15)+10)
            local f=r.from
            r.angle=f[1]+.6*e r.far=f[2]+(r.shot.far-f[2])*e r.high=f[3]+(r.shot.high-f[3])*e
            if p==1 then r.from=nil end
        end
        film(nil,false)
    end
    function T.view(v)
        if not run then return end
        local s=run.shot
        local p=run.place
        v.tour={title=run.tour.name,index=run.index,count=#run.tour.shots,heading=s.title,text=s.text,tab=s.tab,map=run.map==true,
            place=if s.tab or s.at=="map" or s.at=="me" then nil else p and p.label,x=p and p.x,y=p and p.y,meX=run.x,meY=run.y,last=run.index==#run.tour.shots}
    end
    return T
end
