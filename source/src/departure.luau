-- When you let somebody go, they go. The target heads for a street away from
-- you, the guards walk along, and the group is only removed out of your sight.
-- o: call, exists, dead, pos, street(x,y) -> z,x,y, wander(h)
local none=string.rep("\0",16)
return function(o)
    local D={}
    local call=o.call
    local function living(a) return o.exists(a.h) and o.dead(a.h)==false end
    local function goal(rt,x,y)
        local dx,dy=x-rt.x,y-rt.y
        local base=if dx*dx+dy*dy>.01 then math.atan2(dy,dx) else 0
        for _,turn in ipairs({0,.7,-.7,1.4,-1.4}) do
            local z,u,v=o.street(x+90*math.cos(base+turn),y+90*math.sin(base+turn))
            if z and (u-rt.x)^2+(v-rt.y)^2>=50^2 then return u,v,z end
        end
    end
    function D.start(g,rt,t)
        if g.away then return end
        g.away={at=t,from={}}
        local lead
        for _,a in ipairs(g.actors) do if a.h==g.lead and living(a) then lead=a end end
        local x,y,z
        if lead then
            x,y=o.pos(lead.h)
            if y and rt.x then x,y,z=goal(rt,x,y) else z=nil end
        end
        for _,a in ipairs(g.actors) do if living(a) then
            local u,v=o.pos(a.h)
            g.away.from[a.h]={x=u,y=v}
            if not z then o.wander(a.h)
            elseif a==lead then call("TASK::TASK_GO_TO_COORD_ANY_MEANS","h,v3,f32,h,u64,u32,f32->",a.h,x,y,z,1,none,0,0,-1)
            else call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",a.h,lead.h,180000,2.2,1.1) end
        end end
    end
    -- True once everyone can be removed without you seeing it.
    function D.tick(g,rt,t)
        local s=g.away
        if not s or t<(s.nextAt or 0) or not rt.x then return false end
        s.nextAt=t+.5
        local gone=true
        for _,a in ipairs(g.actors) do if living(a) then
            local x,y=o.pos(a.h)
            local from=s.from[a.h]
            if y then
                -- Nowhere to walk to, such as a fenced yard: stroll, and leave sooner.
                if from and not from.checked and not g.alert and t>=s.at+8 then
                    from.checked=true
                    if (x-from.x)^2+(y-from.y)^2<3^2 then from.stuck=true o.wander(a.h) end
                end
                local d=math.sqrt((x-rt.x)^2+(y-rt.y)^2)
                local near=if from and from.stuck then 10 else 35
                if d<90 and (g.alert or d<near or call("ENTITY::IS_ENTITY_ON_SCREEN","h->b",a.h)~=false) then gone=false end
            end
        end end
        return gone
    end
    return D
end
