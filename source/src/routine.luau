-- What a target does all day. A seat, a call round the corner, a turn around
-- the block and back again. GTA's own spots do the sitting. If an order fails,
-- he strolls as he always did. Only the target and his guards are touched.
-- g.held: he is talking to you. g.resume: the talk is over, pick up again.
-- o: call, exists, dead, pos, street(x,y) -> z,x,y, wander(h,where), pose(h,name,ms) -> ok
local busy={"stand_cellphone","stand_wait","stand_checkmap"}
local watch={"stand_guard_unarmed","stand_armscrossed_gangvibe"}
return function(o)
    local R={}
    local call=o.call
    local function living(a) return o.exists(a.h) and o.dead(a.h)==false end
    local function lead(g) for _,a in ipairs(g.actors) do if a.h==g.lead and living(a) then return a end end end
    local function stroll(a,p) o.wander(a.h,{x=p.x,y=p.y,z=p.z,radius=2.2,min_length=1.2,time_between_walks=10}) end
    local function pose(a,list,n,p) if not o.pose(a.h,list[n%#list+1],240000) then stroll(a,p) end end
    -- Strolling around a spot gets him there on foot. GTA's order to reach a
    -- place by any means takes the nearest car, and that was usually yours.
    function R.go(h,x,y,z) o.wander(h,{x=x,y=y,z=z,radius=1.5,min_length=.5,time_between_walks=30,keep_blocking=true}) end
    -- A walkable spot about r meters from his seat, on the same level.
    local function spot(g,angle,r)
        local s,h=g.anchor,g.hunt
        for _,turn in ipairs({0,.6,-.6,1.3,-1.3,2.4}) do
            local z,x,y=o.street(s.x+r*math.cos(angle+turn),s.y+r*math.sin(angle+turn))
            if z and math.abs(z-s.z)<=3 then
                local d=math.sqrt((x-s.x)^2+(y-s.y)^2)
                if d>=r*.5 and d<=r*1.8 and (x-h.x)^2+(y-h.y)^2<(h.radius-8)^2 then return {x=x,y=y,z=z} end
            end
        end
    end
    local function plan(g)
        local s=g.anchor
        local list={{x=s.x,y=s.y,z=s.z,seat=true}}
        if not s.interior then
            local a=(g.hunt.seed*.41421%1)*6.283185
            for i,r in ipairs({22,42,30}) do
                local p=spot(g,a+(i-1)*2.1,r)
                if p then table.insert(list,p) end
            end
        end
        return list
    end
    local function guards(g,f) local n=0 for _,a in ipairs(g.actors) do if a.h~=g.lead and living(a) then n+=1 f(a,n) end end end
    local function settle(g,p,t)
        local l,a=g.life,lead(g)
        l.walking=nil l.at=t
        if p.seat then
            call("TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD","h,v3,f32,i32,b,b,b,b->",a.h,p.x,p.y,p.z,10,-1,false,false,false,false)
            l.sitAt=t+10
        else pose(a,busy,l.stop+g.hunt.seed,p) end
        guards(g,function(b,n) if not l.along or l.along==b.h then pose(b,watch,n,b.p) end end)
        l.untilTime=t+28+(g.hunt.seed*.37+l.visits*.61)%1*22
    end
    local function walk(g,p,t)
        local l,a=g.life,lead(g)
        l.walking=p l.at=t l.checkAt=t+9 l.sitAt=nil
        l.x,l.y=o.pos(a.h)
        R.go(a.h,p.x,p.y,p.z)
        guards(g,function(b,n)
            if not l.along or l.along==b.h then call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",b.h,a.h,120000,2.4+n*.8,1.1) end
        end)
    end
    -- Whoever still gets into a car is taken back out, and carries on walking.
    function R.onFoot(g,t)
        if not g.life or g.alert or g.ended or g.released then return end
        local empty=string.rep("\0",16)
        for _,a in ipairs(g.actors) do if living(a) then
            local function at(n,flag) local v=call(n,"h,b->h",a.h,flag) return type(v)=="string" and #v==16 and v~=empty and o.exists(v)~=false end
            local inside=at("PED::GET_VEHICLE_PED_IS_USING",false)
            if inside or at("PED::GET_VEHICLE_PED_IS_ENTERING",false) then
                if inside then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",a.h,false,false) else call("TASK::CLEAR_PED_TASKS","h,b->",a.h,false) end
                if o.log then o.log("Kept on foot / "..(if a.h==g.lead then "target" else "guard")) end
                if a.h==g.lead then
                    local x,y,z=o.pos(a.h)
                    if g.life.walking then walk(g,g.life.walking,t) elseif z then stroll(a,{x=x,y=y,z=z}) end
                elseif g.life.walking and lead(g) then call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",a.h,g.lead,120000,2.4,1.1)
                else pose(a,watch,1,a.p) end
            end
        end end
    end
    -- Back to their posts after stepping up to you.
    function R.regroup(g,t)
        if not g.life or g.alert then return end
        if g.life.walking then walk(g,g.life.walking,t) return end
        guards(g,function(b,n) pose(b,watch,n,b.p) end)
    end
    function R.stop(g)
        if not g.life then return end
        g.life=nil
        for _,a in ipairs(g.actors) do if living(a) then
            local x,y,z=o.pos(a.h)
            stroll(a,if z then {x=x,y=y,z=z} else a.p)
        end end
    end
    -- A quiet spot away from you and the others, or nothing.
    function R.quiet(g,rt)
        if not g.life or g.alert or g.ended or not lead(g) or g.anchor.interior then return end
        local p
        local a=if rt.x then math.atan2(g.anchor.y-rt.y,g.anchor.x-rt.x) else 0
        for _,turn in ipairs({0,1.6,-1.6,3.1}) do p=p or spot(g,a+turn,48) end
        return p
    end
    -- He goes there with one guard, or none. False when there is nowhere.
    function R.lure(g,rt,t,alone)
        local l,p=g.life,R.quiet(g,rt)
        if not p then return false end
        l.along="nobody"
        if not alone then guards(g,function(b,n) if n==1 then l.along=b.h end end) end
        l.lured,l.quiet=true,nil
        g.held,g.resume=nil,nil
        walk(g,p,t)
        return true
    end
    function R.tick(g,rt,t)
        if g.held or g.alert or g.ended or g.released or not g.anchor then return end
        local a=lead(g)
        if not a then return end
        local l=g.life
        if not l then
            if not g.ready then return end
            l={stop=1,visits=0,nextAt=0}
            g.life=l
            settle(g,{x=g.anchor.x,y=g.anchor.y,z=g.anchor.z,seat=true},t)
            return
        end
        if t<l.nextAt then return end
        l.nextAt=t+.25
        if g.resume then
            g.resume=nil
            local x,y,z=o.pos(a.h)
            if l.walking then walk(g,l.walking,t)
            elseif z then pose(a,busy,g.hunt.seed,{x=x,y=y,z=z}) l.untilTime=math.max(l.untilTime,t+20) end
            return
        end
        local x,y,z=o.pos(a.h)
        if not z then return end
        if l.walking then
            local p=l.walking
            if (x-p.x)^2+(y-p.y)^2<=3^2 then
                if l.lured then
                    l.walking=nil l.quiet=true l.untilTime=t+120
                    pose(a,busy,g.hunt.seed,p)
                    guards(g,function(b,n) if b.h==l.along then pose(b,watch,n,p) end end)
                else l.visits+=1 settle(g,p,t) end
            elseif t>=l.checkAt then
                -- Not getting anywhere: stop pretending and stroll.
                if (x-l.x)^2+(y-l.y)^2<2^2 or t>l.at+150 then
                    l.walking,l.lured,l.quiet,l.along=nil,nil,nil,nil
                    l.untilTime=t+45
                    stroll(a,{x=x,y=y,z=z})
                else l.x,l.y,l.checkAt=x,y,t+9 end
            end
            return
        end
        if l.sitAt and t>=l.sitAt then
            l.sitAt=nil
            if call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",a.h,false)~=true then pose(a,busy,g.hunt.seed,{x=x,y=y,z=z}) end
        end
        if t<l.untilTime then return end
        if l.lured then
            l.lured,l.quiet,l.along=nil,nil,nil
            l.stop=1
            walk(g,{x=g.anchor.x,y=g.anchor.y,z=g.anchor.z,seat=true},t)
            return
        end
        -- Finding him is hard enough. He only gets up once you have.
        if not g.hunt.found then l.untilTime=t+20 return end
        l.plan=l.plan or plan(g)
        -- Nowhere to go yet. The street may still be loading, so look again later.
        l.stays=if #l.plan<2 then true else nil
        if l.stays then l.plan=nil l.untilTime=t+30 return end
        l.stop=l.stop%#l.plan+1
        walk(g,l.plan[l.stop],t)
    end
    return R
end
