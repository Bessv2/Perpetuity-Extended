-- The people at a site you hold: guards at its posts and workers on the floor.
-- They come whether or not the foreman could be brought in. Workers carry no
-- weapon, are never counted in a raid and run when one starts.
local guardsWanted,handsWanted=3,3
local most=18 -- people the mod looks after at one site
local gone=1800 -- seconds before someone replaces a worker who died
local work={
    weed={"stand_inspect","stand_write_notebook","stand_clipboard_inventory"},
    pills={"stand_inspect","stand_clipboard_inventory","stand_tablet"},
    goods={"stand_clipboard_inventory","stand_tablet","stand_inspect"},
    any={"stand_clipboard_inventory","stand_write_notebook","stand_tablet"},
}
local slack={"stand_smoke_gangvibe","stand_cellphone_gangvibe","stand_drink_gangvibe"}
return function(o)
    local T={}
    local call=o.call
    local lost={} -- by site: when each dead worker's place is filled again. This session only
    local function on(w) return w.options==nil or w.options.staff~=false end
    local function spots(s)
        if s.spots then return s.spots end
        local rows={}
        for k,book in ipairs({o.workers,o.residents}) do
            for _,list in pairs(book[s.i] or {}) do
                for n=1,#list,3 do
                    local x,y,z=list[n]/10,list[n+1]/10,list[n+2]/10
                    local d=math.sqrt(x*x+y*y)
                    if d<=45 and math.abs(z)<=9 then
                        table.insert(rows,{x=s.center.x+x,y=s.center.y+y,z=s.center.z+z,worker=k==1,d=d+(if k==1 then 0 else 8)})
                    end
                end
            end
        end
        table.sort(rows,function(a,b) if a.d~=b.d then return a.d<b.d end if a.x~=b.x then return a.x<b.x end return a.y<b.y end)
        -- No authored post on this ground: walk rings around the map pin.
        for n=1,12 do
            local a=n*2.399963
            table.insert(rows,{x=s.center.x+(6+n*2)*math.cos(a),y=s.center.y+(6+n*2)*math.sin(a),z=s.center.z,d=99})
        end
        s.spots=rows
        return rows
    end
    local function place(s,rt)
        local rows=spots(s)
        for _=1,3 do
            s.spot=(s.spot or 0)%#rows+1
            local q=rows[s.spot]
            if s.spot==#rows then s.laps=(s.laps or 0)+1 end
            local p=o.walkable(q.x,q.y,q.z,s.center,if rt.inside then "mesh" else "terrain")
            if not p or (p.x-q.x)^2+(p.y-q.y)^2>6^2 then continue end
            local d=math.sqrt((p.x-rt.x)^2+(p.y-rt.y)^2+(p.z-rt.z)^2)
            -- Nobody appears in front of you while there is anywhere else.
            if d<(if p.interior then 5 else 10) or (d<25 and (s.laps or 0)<1 and o.seen(p)) then continue end
            return p
        end
        return nil
    end
    local function live(s)
        local guards,hands=0,0
        for _,a in ipairs(o.actors()) do
            if a.owner==s.owner and a.role=="guard" and not a.down and not a.killed then guards+=1 end
        end
        for _ in pairs(s.hands or {}) do hands+=1 end
        return guards,hands
    end
    local function welcome(w,s,h,worker)
        o.show(h)
        if worker then
            local row={h=h,owner=s.owner,role="worker",homePost=true,worker=true,turn=0,nextAt=w.t+1}
            s.hands=s.hands or {}
            s.hands[h]=row
            o.befriend(row,h,s.i)
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",h,true)
        else
            o.register(s,h,s.owner,"guard")
            if s.roster[h] then s.roster[h].onDuty=true end
        end
        o.log((if worker then "Site worker" else "Site guard").." arrived / "..s.center.label)
    end
    local function ask(w,s,rt,worker)
        local p=place(s,rt)
        if not p then return end
        local models=o.models
        s.asked=(s.asked or 0)+1
        local model=models[2+s.asked%(#models-1)]
        local find=o.matcher(model)
        s.staffAt=w.t+.8
        s.crewed:spawn_async({model=model,x=p.x,y=p.y,z=p.z,heading=math.atan2(p.x-s.center.x,s.center.y-p.y),snap_ground=false,search_radius=2.8,
            behavior="none",block_non_temp_events=true,async_candidates=find,timeout_ms=5000},function(h,why)
            if o.scene()~=s then return end
            if h and o.exists(h) and o.dead(h)==false then welcome(w,s,h,worker) return end
            s.failed=(s.failed or 0)+1
            s.staffAt=w.t+3
            s.late=find and {find=find,p=p,worker=worker,ends=w.t+15} or nil
            o.log((if worker then "Site worker" else "Site guard").." deferred / "..s.center.label.." / "..tostring(why))
        end)
    end
    local function busy(w,s,led)
        local kind=o.makes(s.i)
        for h,a in pairs(s.hands or {}) do
            if not o.exists(h) then s.hands[h]=nil continue end
            if o.dead(h)==true then
                s.hands[h]=nil
                lost[s.i]=lost[s.i] or {}
                table.insert(lost[s.i],w.t+gone)
                continue
            end
            o.duty(a)
            if a.scared then continue end
            if s.battle or call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED","h->b",h)==true or call("PED::IS_PED_FLEEING","h->b",h)==true then
                a.scared=true
                call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",h,false)
                o.NPC.clear_tasks(h,false)
                continue
            end
            if w.t<a.nextAt then continue end
            a.turn+=1
            if a.turn%3==0 then
                -- Carry on somewhere else for a moment.
                a.nextAt=w.t+9
                o.NPC.set_ambient_wander(h,{x=s.center.x,y=s.center.y,z=s.center.z,radius=14,keep_blocking=true})
            else
                -- Without anyone in charge they stand around.
                local list=if led then work[kind] or work.any else slack
                local seconds=14+a.turn*5%9
                a.nextAt=w.t+seconds+1
                pcall(o.NPC.set_scenario,h,list[(a.turn+(s.asked or 0))%#list+1],{duration_ms=seconds*1000,keep_blocking=true})
            end
        end
    end
    function T.tick(w,s,rt,dt,near)
        if s.owner~=o.player or s.handoff or s.center.retired then return end
        s.disband=s.disband or function() T.clear(s) end
        local b=w.bases[s.i]
        local led=b.head~=nil and not b.head.due
        if s.crewed then s.crewed:tick(dt) end
        busy(w,s,led)
        if not on(w) or not near or s.battle or w.claim or rt.visit or w.t-s.since<4 or w.t<(s.staffAt or 0) then return end
        local late=s.late
        if late then
            -- They can turn up after the wait ended, and stay unseen until shown.
            local h=late.find(late.p.x,late.p.y,late.p.z,2.8)[1]
            if h then
                s.late=nil
                s.crewed:track(h)
                welcome(w,s,h,late.worker)
            elseif w.t>=late.ends then s.late=nil end
            s.staffAt=w.t+.8
            if h or (s.failed or 0)>=8 then return end
        end
        -- The foreman and the people beside them come first, one at a time.
        if s.crewed and s.crewed:pending_count()>0 or s.guest and s.guest:pending_count()>0 or s.escort then return end
        if not rt.focus and not rt.failed and led and w.t-s.since<16 and not s.missedForeman then return end
        if (s.failed or 0)>=8 or #o.actors()>=most then return end
        local places=lost[s.i] or {}
        for n=#places,1,-1 do if w.t>=places[n] then table.remove(places,n) end end
        local guards,hands=live(s)
        s.sent=s.sent or {guard=0,hand=0}
        local guard=guards<guardsWanted and s.sent.guard<guardsWanted
        local hand=hands<handsWanted-#places
        if not guard and not hand then return end
        s.crewed=s.crewed or o.NPC.Director.new({auto_cleanup_on_unload=false})
        rt.inside=call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",rt.me)
        rt.inside=type(rt.inside)=="number" and rt.inside>0
        local worker=hand and (not guard or hands<guards)
        local before=s.asked
        ask(w,s,rt,worker)
        if s.asked~=before then
            -- A guard who falls is not replaced during the same visit.
            if not worker then s.sent.guard+=1 end
        else s.staffAt=w.t+.5 end
    end
    -- GTA leaves a cleared site dark. Work lights hang over the people there.
    -- One frame each, so nothing is left behind.
    function T.lights(w,s,rt)
        if s.owner~=o.player or s.handoff or not on(w) or not s.hands or not rt.x then return end
        if not s.lamps or w.t>=(s.lampsAt or 0) then
            s.lampsAt=w.t+2
            s.lamps={}
            local hour=if w.lastCalendar then math.floor(w.lastCalendar/3600)%24 else 12
            local dark=hour>=19 or hour<7
            for h in pairs(s.hands) do
                local x,y,z=o.pos(h)
                if not z or #s.lamps>=4 then continue end
                local room=call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,z)
                if dark or type(room)=="number" and room>0 then table.insert(s.lamps,{x=x,y=y,z=z+2.6}) end
            end
        end
        for _,p in ipairs(s.lamps) do
            if (p.x-rt.x)^2+(p.y-rt.y)^2<80^2 then call("GRAPHICS::DRAW_LIGHT_WITH_RANGE","v3,i32,i32,i32,f32,f32->",p.x,p.y,p.z,255,214,170,9,3) end
        end
    end
    function T.clear(s)
        for h,a in pairs(s.hands or {}) do if o.exists(h) then o.restore(h,a) end end
        s.hands=nil
        if s.crewed then o.cleanup(s.crewed) s.crewed=nil end
    end
    return T
end
