-- Who left the fight on their own feet. reports.luau says who is hurt or down,
-- this says who ran or wandered off. Together they decide who still counts as
-- a defender: the takeover rules, the turf war, the screen and the log all
-- read the same answer from the actor's row.
return function(w,rt,call,pos)
    local T={}
    local reach,far,hold=15,60,4 -- meters past the edge, meters you can fight from, seconds
    -- arriving: a turf war, where both sides walk in from outside the site.
    function T.away(h,a,center,radius,arriving)
        if a.leftFor~=h then a.leftFor=h a.leftCheck=nil a.leftAt=nil a.px=nil a.py=nil end
        if a.leftCheck and w.t>=a.leftCheck and w.t-a.leftCheck<.5 then return a.gone==true end
        if a.leftCheck and w.t-a.leftCheck>2 then a.leftAt=nil end
        a.leftCheck=w.t
        local x,y=pos(h)
        if not x then return a.gone==true end
        a.px,a.py=x,y
        local outside=(x-center.x)^2+(y-center.y)^2>(radius+reach)^2
        local fleeing=call("PED::IS_PED_FLEEING","h->b",h)==true
        local leaving=if arriving then outside and fleeing else outside or fleeing
        if leaving and (x-rt.x)^2+(y-rt.y)^2<=far^2 and call("PED::IS_PED_IN_COMBAT","h,h->b",h,rt.me)==true then leaving=false end
        a.leftAt=if leaving then a.leftAt or w.t else nil
        a.gone=a.leftAt~=nil and w.t-a.leftAt>=hold
        return a.gone
    end
    -- One line for the log: who is still in the way of a takeover.
    function T.waiting(owner)
        local list={}
        for _,p in ipairs(rt.actors) do
            if p.owner~=owner or p.role=="raider" or p.down or p.killed or p.out or p.left then continue end
            local d=if p.px then math.floor(math.sqrt((p.px-rt.x)^2+(p.py-rt.y)^2)).." m" else "?"
            table.insert(list,(p.identity and p.identity.name or "Unidentified").." ("..p.role..", "..d..(if p.hurt then ", hurt" else "")..")")
        end
        return list
    end
    return T
end
