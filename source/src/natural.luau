-- Makes a target and his guards behave like people with somewhere to be:
-- the routine, who has noticed you, and what the guards do about it.
-- o: everything routine needs, plus spots(h,limit,strict), say(w,title,text),
-- speak(w,name,role,words) and see(h,level,t)
local Routine=Routine or require("./routine")
local Tail=Tail or require("./tail")
return function(o)
    local N={}
    local call=o.call
    local routine=Routine(o)
    local sight=25
    -- Everybody in the party who has you in plain view.
    local function seers(g)
        local list={}
        for _,a in ipairs(g.actors) do
            if o.exists(a.h) and o.dead(a.h)==false and o.spots(a.h,sight,true)==true then table.insert(list,a.h) end
        end
        return list
    end
    -- The closest guard who sees you does the reacting, or the closest one when
    -- only the target does. Alone, the target does it himself.
    local function watcher(g,rt,seen)
        local best,near
        for _,a in ipairs(g.actors) do
            if a.h~=g.lead and o.exists(a.h) and o.dead(a.h)==false then
                local x,y,z=o.pos(a.h)
                local d=z and (x-rt.x)^2+(y-rt.y)^2+(if table.find(seen,a.h) then 0 else 1e6)
                if d and (not near or d<near) then best,near=a,d end
            end
        end
        return best
    end
    local function react(g,w,rt,e,seen)
        local a=watcher(g,rt,seen)
        if e=="look" or e=="warn" then
            call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",a and a.h or g.lead,rt.x,rt.y,rt.z,2500)
        end
        if e=="step" and a then
            local x,y,z=o.pos(g.lead)
            local d=math.max(.1,math.sqrt((rt.x-x)^2+(rt.y-y)^2))
            local r=math.min(2.5,d*.5)
            routine.go(a.h,x+(rt.x-x)/d*r,y+(rt.y-y)/d*r,z)
        elseif e=="warn" then
            local who=a and a.identity and a.identity.name or (a and "Guard") or g.job.name
            o.speak(w,who,if a then "Private security" else "Contract target","That's close enough. Back off.")
        elseif e=="calm" then routine.regroup(g,w.t)
        elseif e=="fight" then g.alert=true
        elseif e=="learned" then
            rt.dirtyAt=w.t
            o.say(w,"Contracts","You know "..g.job.name.."'s routine now. It may come up if you talk.")
        end
    end
    local function leave(g,w,rt)
        if not routine.lure(g,rt,w.t) then return false end
        o.say(w,"Contracts",g.job.name.." is heading somewhere quiet and will wait about two minutes.")
        return true
    end
    -- Can he be drawn away from the others? Looking for a spot is slow, so remember it for a while.
    function N.can(g,w,rt)
        local l=g.life
        if w.options.routines==false or not l or l.lured or g.luring or g.alert or g.ended or (Tail.event(g) and not g.hunt.tailed) or not rt.x then return false end
        if not g.canAt or w.t>=g.canAt then g.canAt=w.t+5 g.canGo=routine.quiet(g,rt)~=nil end
        return g.canGo
    end
    function N.lure(g,w,rt)
        if not N.can(g,w,rt) then return false end
        if g.held then g.luring=true return true end
        return leave(g,w,rt)
    end
    -- He gets down and stays there. The men around him keep their orders: a fight.
    function N.hide(g)
        g.life=nil
        o.pose(g.lead,"sit_ground_depressed",180000)
    end
    function N.tick(g,w,rt,dt,talk)
        rt.follow=if w.options.routines==false or talk and talk.target then nil else Tail.progress(g)
        if w.options.routines==false then
            routine.stop(g)
            g.tail,g.held,g.freeAt=nil,nil,nil
            return
        end
        if talk and talk.target then g.held,g.freeAt=true,nil return end
        if g.held then
            -- Closing a talk clears his orders. Give new ones after that, not before.
            g.freeAt=g.freeAt or w.t+.5
            if w.t<g.freeAt then return end
            g.held,g.freeAt,g.resume=nil,nil,true
            if g.luring then g.luring=nil leave(g,w,rt) end
        end
        routine.tick(g,rt,w.t)
        g.tailDt=(g.tailDt or 0)+dt
        if g.tailDt<.25 or not g.life or not rt.x then return end
        local step=math.min(g.tailDt,.5)
        g.tailDt=0
        routine.onFoot(g,w.t)
        local x,y=o.pos(g.lead)
        if not x then return end
        local d=math.sqrt((x-rt.x)^2+(y-rt.y)^2)
        local near=d<30
        local seen=if d<60 and not g.life.lured then seers(g) else {}
        local e=Tail.tick(g,w.t,step,{d=d,sees=#seen>0,
            fast=near and (call("ENTITY::GET_ENTITY_SPEED","h->f32",rt.me) or 0)>3.2,
            armed=near and call("WEAPON::IS_PED_ARMED","h,i32->b",rt.me,6)==true})
        if g.tail then for _,h in ipairs(seen) do o.see(h,g.tail.level,w.t) end end
        if e then react(g,w,rt,e,seen) end
    end
    return N
end
