-- Private client security. Never use a gang hostility table or the raid director.
return function(S,rt,party,call,exists,dead,pos,hit,responsible,engage,spots,inCombat,sample,departure,natural)
    local R={}
    local current
    function R.clear()
        if rt.visit and rt.visit.hunt then rt.visit=nil end
        current=nil
        party.clear()
    end
    function R.near(w)
        local j=current and current.ended and current.job or w.job
        if not j or not j.active or not j.hunt then return false end
        local h=j.hunt
        return (h.x-rt.x)^2+(h.y-rt.y)^2<(h.radius+135)^2
    end
    local function actor(w,g,a)
        if a.identity then return end
        local j=g.job
        local lead=a.h==g.lead
        a.huntLead=lead
        a.owner="Civilian"
        a.street=true
        a.post=if lead then "Contract target" else "Private security"
        if lead then
            a.identity=S.identity(w,a.owner,j.uid,true,nil,nil,j.name)
        else
            local key="guard"..a.slot
            local id=j.hunt[key]
            local p=S.identity(w,a.owner,id,true,a.p.x,a.p.y,j.hunt[key.."Name"])
            j.hunt[key],j.hunt[key.."Name"]=p.uid,p.name
            a.identity=p
        end
    end
    local function hostile(a)
        if dead(a.h)~=false or call("PED::IS_PED_INCAPACITATED","h->b",a.h)==true then return end
        if not a.against or not inCombat(a.h) and (a.retry or 0)<=current.world.t then
            a.against=nil
            a.retry=current.world.t+1.25
            engage(a,rt.me)
        end
    end
    local function mark(w,j,h,x,y,z,people)
        j.hunt.found=true
        j.hunt.lastX,j.hunt.lastY,j.hunt.lastZ=x,y,z
        people.sight(h,x,y,z)
        rt.dirtyAt=w.t
        S.say(w,"Contracts",j.name.." identified. Target marked.")
        if S.jobEvent then S.jobEvent("target_found",j) end
    end
    -- GTA blocks binoculars at some landmarks, such as bars. A steady look
    -- from close by always works, whatever the label settings are.
    local function closeup(w,g,j,x,y,z,dt,open,people)
        local close=not open and (x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2<=25^2 and dead(g.lead)==false
            and call("ENTITY::IS_ENTITY_ON_SCREEN","h->b",g.lead)==true
            and call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,g.lead,true,false)==true
        g.look=if close then (g.look or 0)+dt else 0
        if g.look>=.95 then mark(w,j,g.lead,x,y,z,people) end
    end
    function R.tick(w,people,dt,open,talk)
        if current and current.untilTime and w.t>=current.untilTime then R.clear() return end
        local j=current and current.ended and current.job or w.job
        local g=party.tick(w,j,dt)
        if g and current~=g then rt.witnesses={} end
        current=g
        rt.visit=g
        if not g then return end
        g.e=g.e or {site=0,owner="Civilian",person=j.uid,hunt=true}
        local h=j.hunt
        local x,y,z
        if g.lead then x,y,z=pos(g.lead) end
        if z then
            g.center={x=x,y=y,z=z}
            if h.found then h.lastX,h.lastY,h.lastZ=x,y,z
            elseif not g.ended and not g.alert and (not g.reported or (x-g.reported.x)^2+(y-g.reported.y)^2>26^2) then
                g.reported=g.center
                h.field=S.hunts.sector(h,x,y)
                h.street=rt.localNews and rt.localNews.road and rt.localNews.road(x,y,z)
                rt.dirtyAt=w.t
            end
        end
        if z and not g.reminded and not h.found and not g.ended and w.options.searchTips~=false
            and (rt.x-h.x)^2+(rt.y-h.y)^2<=h.radius^2 then
            g.reminded=true
            S.say(w,"Contracts",S.hunts.reminder)
        end
        g.scan=g.scan or 0
        local sight,harm,assault=false,false,false
        for _,a in ipairs(g.actors) do
            actor(w,g,a)
            local killed=dead(a.h)
            local damage=hit(a.h,rt.me) or hit(a.h,rt.car) or (rt.guard and hit(a.h,rt.guard.h))
            if damage or (killed and responsible(a.h)) then
                assault=true
                if a.h~=g.lead then harm=true end
            end
            if not killed then
                if inCombat(a.h) then g.alert=true end
                if spots(a.h,17) then sight=true end
            end
            people.search(a,killed,damage,j)
        end
        if z and not j.hunt.found and not g.ended then closeup(w,g,j,x,y,z,dt,open,people) end
        -- A fatal first hit can earn Stay unseen. The surviving detail still
        -- reacts immediately, before closing that contract and issuing pay.
        local detected=g.alert or (assault and not g.ended)
        if assault then g.alert=true end
        if g.alert then
            for _,a in ipairs(g.actors) do hostile(a) end
        end
        if g.released then
            -- They walk off while you watch, and stay gone. Killing them now breaks your word.
            if not g.broken and g.lead and dead(g.lead)==true and responsible(g.lead) then
                g.broken=true
                if S.breakPromise(w,g.job.uid,g.job.name) then rt.dirtyAt=w.t end
            end
        end
        -- Sitting, moving about and noticing you. A fight or a goodbye ends it.
        if natural and not g.ended and not g.alert then natural.tick(g,w,rt,dt,talk) end
        if g.released and departure.tick(g,rt,w.t) then R.clear() return end
        if g.ended and g.untilTime then return end
        g.aware=math.clamp((g.aware or 0)+(if sight then dt else -dt*2),0,2)
        g.seen=g.seen or g.aware>=.65 or detected
        if assault and not j.hunt.found then j.flags.identify=false end
        local contact=g.seen or assault or j.hunt.found or (z and (rt.x-x)^2+(rt.y-y)^2<=55^2)
        if contact then
            j.contactClock=true
            S.contracts.contact(j,rt.guard~=nil)
            if j.flags.clean and g.center and table.find(j.bonuses,"clean") and sample(g,g.lead) then harm=true end
            local stars=call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me)
            S.observe(w,0,g.seen,harm,stars and stars>0)
        end
        if dead(g.lead)==true then
            -- Close once, after issuing tasks even on a lethal first shot.
            g.ended=true
            g.untilTime=w.t+25
            if responsible(g.lead) then S.completeHunt(w,j)
            else S.pass(w) S.say(w,"Contracts","Target lost. No fee.") end
            rt.dirtyAt=w.t
        elseif j.hunt.found then
            S.contracts.survey(w,g,j,rt,g.lead,call,pos,open)
        end
    end
    function R.retry(w)
        if not w.job or not w.job.active or not w.job.hunt or not R.near(w) then
            return false,"Get closer to the search area first."
        end
        if rt.scene or (rt.visit and not rt.visit.hunt) or w.claim then
            return false,"Leave the operation before retrying."
        end
        return party.retry(w,w.job)
    end
    function R.lead(w)
        local g=current
        if not g or g.job~=w.job or g.ended or not g.center or not exists(g.lead) or dead(g.lead)~=false then return end
        local p=g.center
        return g.lead,p.x,p.y,p.z
    end
    -- The target, while they can still be spoken to.
    function R.talker(w)
        local g=current
        if g and g.job==w.job and not g.ended and not g.alert and g.lead and g.job.hunt.found
            and exists(g.lead) and dead(g.lead)==false then return g.lead end
    end
    function R.actor(h)
        for _,a in ipairs(current and current.actors or {}) do if a.h==h then return a end end
    end
    function R.view(v) if natural and current and not current.ended then natural.view(v,current) end end
    function R.lureable(w)
        local g=current
        return natural~=nil and g~=nil and g.job==w.job and w.job.hunt.found==true and natural.can(g,w,rt)
    end
    function R.lure(w) return R.lureable(w) and natural.lure(current,w,rt) end
    -- True while the routine decides what he does next.
    function R.living() return current~=nil and current.life~=nil end
    function R.approach() if current then current.seen=true end end
    function R.alarmed() return not current or current.alert==true end
    function R.release(w)
        local g=current
        if not g then return end
        -- Long enough to walk out of sight. They are cleared sooner, once you can't see them.
        g.ended=true g.released=w.t g.untilTime=w.t+300
    end
    -- The goodbye is over: everyone goes.
    function R.depart(w)
        local g=current
        if g and g.released and not g.alert then departure.start(g,rt,w.t) end
    end
    function R.identify(w,t,people)
        local j=w.job
        if not j or not j.hunt or j.hunt.found or j.uid~=t.uid or not t.job
            or not t.x or not t.y or t.x<=0 or t.x>=1 or t.y<=0 or t.y>=1 or R.lead(w)~=t.h then return end
        mark(w,j,t.h,t.wx,t.wy,t.wz,people)
    end
    return R
end
