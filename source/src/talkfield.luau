-- Conversations in the world: who has something to say, the Talk prompt, the
-- camera over your shoulder and how people stand. Everything borrowed from GTA
-- is given back in one place, whatever ended the talk.
local Talk=Talk or require("./talk")
local Known=Known or require("./known")
local Book=Book or require("./leadbook")
local Circle=Circle or require("./talkcircle")
local Targets=Targets or require("./scenetargets")
local none=string.rep("\0",16)
local definition=0x86466347-0x100000000 -- GTA's plain press prompt, as a signed number
local reach=3.5
local far=10 -- how far away you can pick someone with LT + Y
local blink=1.5 -- seconds somebody can step out of sight without ending a talk
-- o: call, native, S, search, people, exists, dead, pos, wander, notify, log, hash, dollars
return function(o)
    local F={}
    local call,S=o.call,o.S
    local run,leaving,prompt,hidden
    local unsupported=false
    local target=buffer.create(16)

    -- Prompt ----------------------------------------------------------------
    local function drop()
        if not prompt then return end
        local id=prompt.id
        prompt=nil
        if call("PLAYER::IS_PLAYER_CONTROL_ON","i32->b",id)==true then call("PLAYER::_UNREGISTER_STANDALONE_INTERACTION","i32->",id) end
    end
    local function offer(h)
        local ok,id=pcall(o.native,"PLAYER::_REGISTER_STANDALONE_INTERACTION","i32,v3,h,v3,b,b,i32,b->i32",definition,0,0,0,h,0,0,0,false,false,0,false)
        if not ok or type(id)~="number" or id==0 then
            unsupported=true
            o.log("Talk prompt unavailable. The usual key still works.")
            return
        end
        prompt={h=h,id=id,checkAt=0}
        local words="Talk"
        local text=buffer.create(#words+1)
        buffer.writestring(text,0,words)
        -- Without words it would look like any other prompt. Use our own hint then.
        if not pcall(o.native,"VISE::_SET_INTERACTION_PROMPT_TEXT","i32,buf->",id,text)
            or not pcall(o.native,"PLAYER::_GRANT_INTERACTION","i32->",id) then
            unsupported=true drop()
            o.log("This VISE can't label a Talk prompt. The usual key still works.")
        end
    end
    -- Ten times a second. who: the person you could talk to now, or nil.
    function F.prompt(w,who)
        -- Our own hint says what to hold. With holding off, GTA's button is the way in.
        local wanted=w.options.gamePrompt==true or w.options.talkFocus==false
        if prompt and (prompt.h~=who or not wanted) then drop() end
        if not who or unsupported or not wanted then return end
        if not prompt then offer(who)
        elseif w.t>=prompt.checkAt then
            prompt.checkAt=w.t+2
            -- GTA forgets prompts when a save loads.
            if call("PLAYER::IS_PLAYER_CONTROL_ON","i32->b",prompt.id)~=true then prompt=nil end
        end
    end
    function F.prompting() return prompt~=nil end
    -- Every frame.
    function F.pressed()
        if not prompt or call("PLAYER::_GET_HAS_INTERACTION_BEEN_COMPLETED","i32->b",prompt.id)~=true then return false end
        drop()
        return true
    end

    -- One more line for every target, once you know where he goes.
    local away={"Not here. Walk with me, somewhere quiet.",need="tail",act="lure",note="Away from the other guards"}
    local function widen(s)
        local wide=table.clone(s)
        wide.nodes=table.clone(s.nodes)
        for _,k in ipairs({s.first,"again"}) do
            local n=s.nodes[k]
            if n and #n.ask<Talk.most then
                n=table.clone(n) n.ask=table.clone(n.ask)
                table.insert(n.ask,away)
                wide.nodes[k]=n
            end
        end
        return wide
    end
    -- John's targets --------------------------------------------------------
    local function sceneFor(w)
        local j=w.job
        if not j or not j.hunt or not j.active then return end
        local s=Targets[j.chapter]
        if not s or s.name~=j.name then return end
        local id=s.id..":"..j.uid
        if Known.scene(w,id)=="done" then return end
        return s,id
    end
    function F.open(w) return sceneFor(w)~=nil end
    local function beside(rt,h,range)
        local x,y,z=o.pos(h)
        return z~=nil and rt.x~=nil and (x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2<=range^2
    end
    -- Everyone else worth talking to: your bodyguard and calm gang members.
    local circle=o.groups and Circle({S=S,groups=o.groups,open=function(t) o.people.open(t) end,status=function(uid) return S.peaceful and S.peaceful(uid) end,
        wounded=function() return o.people.hint and o.people.hint() end,
        stranger=function(rt)
            if call("WEAPON::IS_PED_ARMED","h,i32->b",rt.me,6)~=false or (call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me) or 0)>0 then return end
            buffer.fill(target,0,0)
            if call("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY","i32,buf,b,b->b",0,target,false,false)~=true then return end
            return o.people.stranger(buffer.readstring(target,0,16))
        end,
        person=function(h) return o.people.stranger(h) end,rival=function(h) return o.people.rival and o.people.rival(h) end,
        talkable=function(h,holding,range,now)
            local rt=o.state()
            local ok= o.exists(h) and o.dead(h)==false and beside(rt,h,(range or reach)+(if holding then 1.5 else 0)) and not (o.busy and o.busy())
                and call("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",h,false)~=true and call("PED::IS_PED_INCAPACITATED","h->b",h)~=true
                and call("PED::IS_PED_IN_COMBAT","h,h->b",h,none)~=true
            if not ok then return false end
            if call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,h,true,false)==true then
                if holding then hidden=nil end
                return true
            end
            if not holding or not now then return false end
            if not hidden or hidden.h~=h or now<hidden.t then hidden={h=h,t=now} end
            return now-hidden.t<blink
        end})
    -- Can John's target be spoken to right now?
    local function targetNear(w,rt)
        if rt.car or not sceneFor(w) then return end
        local h=o.search.talker(w)
        if h and beside(rt,h,reach) and call("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",h,false)~=true
            and call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,h,true,false)==true then return h end
    end
    function F.near(w,rt)
        local h=targetNear(w,rt)
        if h then return h end
        return circle and circle.near(w,rt) or nil
    end
    local function meet(w,rt,h)
        local s,id=sceneFor(w)
        local j=w.job
        -- Standing in front of someone is being seen. That costs its bonus now,
        -- before a price is named, so the figure they say is the figure you get.
        o.search.approach()
        S.observe(w,0,true,false,false)
        local deal=S.deal(j)
        local ctx={fill={name=j.name,deal=o.dollars(deal),fee=o.dollars((S.value(j,true)))}}
        function ctx.has(kind,value)
            if kind=="lead" then return Known.has(w,value)
            elseif kind=="rep" then return (w.rep or 0)>=(tonumber(value) or 0)
            elseif kind=="guard" then return rt.guard~=nil
            elseif kind=="tail" then return o.search.lureable~=nil and o.search.lureable(w) end
            return false
        end
        local t=Talk.open(widen(s),ctx,if Known.scene(w,id)=="left" then "again" else nil)
        t.ctx,t.h,t.uid,t.name,t.role,t.id,t.job,t.target,t.owner=ctx,h,j.uid,j.name,o.broker.."'s target",id,j,true,"Civilian"
        t.actor,t.deal=o.search.actor(h),deal
        return t
    end
    function F.begin(w,rt)
        local h=targetNear(w,rt)
        if h then return meet(w,rt,h) end
        return circle and circle.begin(w,rt) or nil
    end
    -- Who you mean: GTA's own choice first, then whoever is nearest the middle
    -- of the screen. A talk within 10 m, or nil and why not.
    function F.pick(w,rt)
        if rt.car or not rt.z then return nil,"Not from a vehicle." end
        if call("WEAPON::IS_PED_ARMED","h,i32->b",rt.me,6)~=false then return nil,"Put your weapon away first." end
        local list,known={},{}
        local function add(h,score)
            if not h or h==none or h==rt.me or known[h] or not o.exists(h) or not beside(rt,h,far) then return end
            known[h]=true
            table.insert(list,{h=h,score=score})
        end
        for i,name in ipairs({"PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY","PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT"}) do
            buffer.fill(target,0,0)
            local on
            if i==1 then on=call(name,"i32,buf,b,b->b",0,target,false,false) else on=call(name,"i32,buf->b",0,target) end
            if on==true then add(buffer.readstring(target,0,16),i-9) end
        end
        local fx,fy
        if not o.screen then fx,fy=call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",rt.me) end
        for _,h in ipairs(o.around and o.around(rt.x,rt.y,rt.z,far) or {}) do
            local x,y,z=o.pos(h)
            if not z then continue end
            local dx,dy=x-rt.x,y-rt.y
            local d=math.sqrt(dx*dx+dy*dy)
            if o.screen then
                local sx,sy=o.screen(x,y,z+.5)
                if sx and sy and sx>.1 and sx<.9 and sy>0 and sy<1 then add(h,math.abs(sx-.5)*1.8+math.abs(sy-.5)*.5+.03*d) end
            elseif type(fx)=="number" and type(fy)=="number" and dx*fx+dy*fy>.8*d then add(h,d) end
        end
        table.sort(list,function(a,b) return a.score<b.score end)
        local why
        for i=1,math.min(#list,5) do
            local h=list[i].h
            local t,no
            if sceneFor(w) and o.search.talker(w)==h then
                if call("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",h,false)~=true
                    and call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,h,true,false)==true then
                    t=meet(w,rt,h)
                    t.far=true
                end
            elseif circle then t,no=circle.at(w,rt,h) end
            if t then return t end
            why=why or no
        end
        return nil,why or "Look at someone within 10 m."
    end
    local function deed(w,rt,t,kind)
        if kind=="spare" or kind=="bribe" then
            if not S.letGo(w,t.uid,if kind=="bribe" then t.deal else nil) then return false end
            Known.mark(w,t.id,"done")
            o.search.release(w)
            t.free=true
            rt.pin=nil rt.gpsJob=nil
        elseif kind=="lure" then return o.search.lure(w)
        elseif kind=="finish" then Known.mark(w,t.id,"done") end
        return true
    end
    -- For both kinds of talk. The runtime saves when something happened.
    function F.choose(w,rt,t,pad)
        local e
        if t.target then
            e=Talk.choose(t,t.ctx,function(kind) return deed(w,rt,t,kind) end)
            if t.free and Known.patience(w)==1 and e.act~="leave" then
                o.notify(o.broker,"One more and "..o.broker.." lowers his rates.",6)
            end
        else
            e=o.people.reply(t,pad)
            if t.circle then circle.after(w,t,e) end
        end
        for _,id in ipairs(e.leads or {}) do
            if Known.learn(w,id,t.name) then o.notify("New lead",Book[id].title..".  People > Leads",5) end
        end
        e.keep=e.act~=nil or #e.leads>0
        return e
    end
    -- Which sound goes with an answer.
    function F.cue(e)
        if e.refused or e.joined==false then return "talkno"
        elseif e.joined then return "talkdeal"
        elseif e.act=="spare" or e.act=="bribe" or e.act=="mercy" or e.act=="truce" or e.act=="pact" or e.act=="trust" then return "talkdeal"
        elseif #(e.leads or {})>0 then return "talklead"
        elseif e.over then return "talkclose" end
        return "talkpick"
    end
    function F.valid(w,rt,t)
        if t.circle then return circle.valid(w,rt,t) end
        if not t.target then return o.people.validTalk(t) end
        return o.exists(t.h) and o.dead(t.h)==false and not o.search.alarmed() and beside(rt,t.h,if t.far then far+2 else reach+1)
            and (t.free or w.job==t.job)
    end
    function F.refresh(w,t)
        if t.checkAt and w.t<t.checkAt then return end
        t.checkAt=w.t+.5
        if t.circle then circle.keep(w,t) end
        if t.target then
            if not t.free then t.ctx.fill.fee=o.dollars((S.value(t.job,true))) end
            Talk.refresh(t,t.ctx)
        else o.people.refresh(t) end
    end

    -- Camera and posture ----------------------------------------------------
    local function aim(r)
        local x,y,z=o.pos(r.t.h)
        local u,v,q=o.pos(r.me)
        if not z or not q then return end
        local dx,dy=x-u,y-v
        local d=math.sqrt(dx*dx+dy*dy)
        if d<.4 then return end
        dx/=d dy/=d
        -- Behind the right shoulder, closing in a little as the talk begins.
        local p=r.age/1.6
        p=if p>=1 then 1 else p*p*(3-2*p)
        local back=.95-.3*p
        local eye={u-dx*back+dy*.48,v-dy*back-dx*.48,q+.66}
        local a,b,c=x-eye[1],y-eye[2],z+(if r.t.target or r.t.circle then .5 else .1)-eye[3]
        return eye,{math.atan2(c,math.sqrt(a*a+b*b)),0,math.atan2(-a,b)}
    end
    local function film(r)
        local eye,turn=aim(r)
        if not eye then return false end
        if not r.cam then
            local cam=call("CAMERA::CREATE_CAMERA_WITH_PARAMS","u32,v3,v3,f32,b,i32->i32",o.hash or 0,eye[1],eye[2],eye[3],turn[1],turn[2],turn[3],42,true,2)
            if type(cam)~="number" or cam==0 then return false end
            r.cam=cam
            call("CAMERA::SET_CAM_ACTIVE","i32,b->",cam,true)
            -- The game's own camera eases into this one.
            call("CAMERA::RENDER_SCRIPT_CAMS","b,b,i32,b,b,i32->",true,true,450,true,false,0)
        else
            call("CAMERA::SET_CAM_COORD","i32,v3,b->",r.cam,eye[1],eye[2],eye[3],false)
            call("CAMERA::SET_CAM_ROT","i32,v3,i32,b->",r.cam,turn[1],turn[2],turn[3],2,false)
        end
        return true
    end
    local function destroy(cam)
        if call("CAMERA::DOES_CAM_EXIST","i32->b",cam) then
            call("CAMERA::SET_CAM_ACTIVE","i32,b->",cam,false)
            call("CAMERA::DESTROY_CAM","i32,b->",cam,false)
        end
    end
    local function start(w,rt,t)
        if leaving then destroy(leaving.cam) leaving=nil end
        run={t=t,me=rt.me,age=0,w=w,hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",rt.me)}
        local x,y,z=o.pos(t.h)
        if z then call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",rt.me,x,y,z,900) end
        if (t.target or t.stands) and rt.z then call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",t.h,rt.x,rt.y,rt.z,1400) end
        if w.options.talkCamera~=false and call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==true then film(run) end
    end
    local function release(at_once)
        local r=run
        run=nil
        if not r then return end
        if r.cam then
            call("CAMERA::RENDER_SCRIPT_CAMS","b,b,i32,b,b,i32->",false,not at_once,350,true,false,0)
            if at_once then destroy(r.cam) else leaving={cam=r.cam,left=.4} end
        end
        local t=r.t
        if t.stands and o.exists(t.h) and o.dead(t.h)==false and call("PED::IS_PED_IN_COMBAT","h,h->b",t.h,none)~=true then
            call("TASK::CLEAR_PED_TASKS","h,b->",t.h,false)
            -- Someone off the street goes back to their own day.
            local x,y,z
            if not t.recruit then x,y,z=o.pos(t.h) end
            if z then o.wander(t.h,{x=x,y=y,z=z,radius=5,min_length=1.5,time_between_walks=9}) end
        end
        if not t.target then return end
        if not t.free and Known.scene(r.w,t.id)~="done" then Known.mark(r.w,t.id,"left") end
        if o.exists(t.h) and o.dead(t.h)==false then
            call("TASK::CLEAR_PED_TASKS","h,b->",t.h,false)
            local p=t.actor and t.actor.p
            if t.free then o.search.depart(r.w)
            elseif p and not (o.search.living and o.search.living()) then o.wander(t.h,{x=p.x,y=p.y,z=p.z,radius=2.2,min_length=1.2,time_between_walks=10}) end
        end
    end
    -- Every frame, with or without a talk.
    function F.frame(w,rt,ui,dt)
        if leaving then
            leaving.left-=dt
            if leaving.left<=0 then destroy(leaving.cam) leaving=nil end
        end
        if run and ui.talk~=run.t then
            o.log(string.format("Talk ended / %s / %.1f s / %s",tostring(run.t.name),run.age,run.t.why or "closed"))
            release() rt.dirtyAt=w.t end
        if ui.talk and not run then
            start(w,rt,ui.talk)
            o.log("Talk started / "..tostring(ui.talk.name).." / "..(ui.talk.how or ui.talk.hold or "key"))
        end
        local r=run
        if not r then return end
        r.age+=math.clamp(dt,0,.1)
        if (r.t.target or r.t.stands) and not r.still and r.age>=1.4 then
            r.still=true
            call("TASK::TASK_STAND_STILL","h,i32->",r.t.h,180000)
        end
        if r.cam and not r.placed then
            film(r)
            r.placed=r.age>=1.6
        end
    end
    -- Getting hurt ends a talk, whoever did it.
    function F.interrupted(rt)
        local r=run
        if not r then return false end
        if rt.me~=r.me then return true end
        local hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",rt.me)
        if type(hp)~="number" then return false end
        local hurt=type(r.hp)=="number" and hp<r.hp-1
        r.hp=hp
        return hurt
    end
    function F.reset()
        drop()
        release(true)
        if leaving then destroy(leaving.cam) leaving=nil end
    end
    return F
end
