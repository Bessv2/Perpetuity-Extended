-- Who has you in sight right now, and where that person is on your screen.
-- o: exists, dead, pos, call and screen(x,y,z), which gives fractions or nothing.
return function(o)
    local W={}
    local call=o.call
    local seen={}
    local hold,most=.6,4 -- seconds a mark outlives the last look, marks at once
    function W.see(h,level,t) seen[h]={level=math.clamp(level,0,1),t=t} end
    -- Clockwise from the top of the screen. From the camera to you is forward,
    -- which needs no guess about how GTA counts its angles.
    local function bearing(rt,x,y)
        local a,b=call("CAMERA::GET_GAMEPLAY_CAM_COORD","->v3")
        local fx,fy
        if type(a)=="number" and type(b)=="number" then fx,fy=rt.x-a,rt.y-b end
        if not fx or fx*fx+fy*fy<1 or fx*fx+fy*fy>15^2 then fx,fy=call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",rt.me) end
        if type(fx)~="number" or type(fy)~="number" then return end
        local dx,dy=x-rt.x,y-rt.y
        return math.atan2(dx*fy-dy*fx,dx*fx+dy*fy)
    end
    function W.view(v,w,rt)
        if not next(seen) then return end
        if w.options.watchers==false then table.clear(seen) return end
        local list={}
        for h,q in pairs(seen) do
            if w.t-q.t>hold or w.t<q.t or not o.exists(h) or o.dead(h)~=false then seen[h]=nil
            else table.insert(list,{h=h,level=q.level}) end
        end
        table.sort(list,function(a,b) return a.level>b.level end)
        local marks={}
        for i=1,math.min(#list,most) do
            local m=list[i]
            local x,y,z=o.pos(m.h)
            if not z or not rt.x then continue end
            local sx,sy=o.screen(x,y,z+1.3)
            if sx and sy and sx>.02 and sx<.98 and sy>.03 and sy<.97 then table.insert(marks,{x=sx,y=sy,level=m.level})
            else
                local a=bearing(rt,x,y)
                if a then table.insert(marks,{angle=a,level=m.level}) end
            end
        end
        if marks[1] then v.marks=marks end
    end
    return W
end
