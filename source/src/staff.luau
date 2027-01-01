-- The people at a site you hold: guards at its posts and workers on the floor.
-- They come whether or not the foreman could be brought in. Workers are not
-- counted as defenders until a raid starts. Then they pick up a gun and join in.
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
    local function welcome(w,s,h,worker,hired)
        o.show(h)
        if worker then
            local row={h=h,owner=s.owner,role="worker",homePost=true,worker=true,turn=0,nextAt=w.t+1}
            s.hands=s.hands or {}
            s.hands[h]=row
            o.befriend(row,h,s.i)
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",h,true)
        else
            o.register(s,h,s.owner,"guard")
            if s.roster[h] then s.roster[h].onDuty=true s.roster[h].posted=hired end
        end
        o.log((if worker then "Site worker" else "Site guard").." arrived / "..s.center.label)
    end
    local function ask(w,s,rt,worker,hired)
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
            if h and o.exists(h) and o.dead(h)==false then welcome(w,s,h,worker,hired) return end
            s.failed=(s.failed or 0)+1
            s.staffAt=w.t+3
            s.late=find and {find=find,p=p,worker=worker,hired=hired,ends=w.t+15} or nil
            o.log((if worker then "Site worker" else "Site guard").." deferred / "..s.center.label.." / "..tostring(why))
        end)
    end
    -- Everyone who defends your site needs a gun in hand and has to stay. GTA can
    -- drop the first request, or send an unarmed person running, so look again.
    local function steady(h)
        call("PED::SET_PED_COMBAT_ABILITY","h,i32->",h,2)
        for _,k in ipairs({5,7,8,17,46,65}) do call("PED::SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",h,k,k==5 or k==7 or k==46) end
        call("PED::SET_PED_FLEE_ATTRIBUTES","h,i32,b->",h,0,false)
    end
    local function gun(w,h)
        local kit=o.NPC.LOADOUTS and o.NPC.LOADOUTS.POLICE_OFFICER
        if kit and o.NPC.give_loadout then pcall(o.NPC.give_loadout,h,kit) end
        if o.upgrades then o.upgrades.issue(w,call,h) end
    end
    function T.arm(w,s,a)
        if not a.equipped or not a.steadied then
            if not a.equipped then gun(w,a.h) end
            if o.upgrades then o.upgrades.outfit(w,call,a.h) end
            a.equipped=true a.steadied=true a.gunAt=w.t+1.5
            steady(a.h)
            return
        end
        if not s.battle or a.prone or a.out or w.t<(a.gunAt or 0) then return end
        a.gunAt=w.t+1.5
        if call("PED::IS_PED_FLEEING","h->b",a.h)==true then
            steady(a.h)
            o.NPC.clear_tasks(a.h,true)
            a.against=nil a.nextTask=nil a.objective=nil a.closeAt=nil
            a.rallied=(a.rallied or 0)+1
            if a.rallied==1 then o.log("Defender rallied / "..s.center.label.." / "..(a.identity and a.identity.name or a.role)) end
        end
        if a.gunSeen then return end
        if call("WEAPON::IS_PED_ARMED","h,i32->b",a.h,4)==true then
            a.gunSeen=true
            s.armed=(s.armed or 0)+1
            o.log("Defender armed / "..s.center.label.." / "..s.armed)
        elseif (a.gunTries or 0)<5 then
            a.gunTries=(a.gunTries or 0)+1
            gun(w,a.h)
            if a.gunTries==5 then o.log("Defender without a gun / "..s.center.label.." / "..(a.identity and a.identity.name or a.role)) end
        end
    end
    -- Back to work once it is over. A hired guard who fell is gone for good.
    local function settle(w,s)
        local list,b=o.actors(),w.bases[s.i]
        for n=#list,1,-1 do
            local a=list[n]
            if a.owner~=s.owner or a.role~="guard" then continue end
            if a.killed and a.posted and not a.counted then
                a.counted=true
                if b.posted then b.posted=if b.posted>1 then b.posted-1 else nil end
                if s.sent then s.sent.hired-=1 end
            end
            if not a.worker or s.battle then continue end
            if a.killed or not o.exists(a.h) then
                a.worker=nil
                lost[s.i]=lost[s.i] or {}
                table.insert(lost[s.i],w.t+gone)
            elseif not a.down and not a.prone and not a.out then
                table.remove(list,n)
                s.roster[a.h]=nil
                o.NPC.clear_tasks(a.h,false)
                s.hands=s.hands or {}
                s.hands[a.h]={h=a.h,owner=s.owner,role="worker",homePost=true,worker=true,turn=0,nextAt=w.t+2,
                    station=a.station,model=a.model,site=a.site,group=a.group,prior=a.prior,baseGroup=a.baseGroup,postBlock=a.postBlock}
            end
        end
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
            if s.battle and call("PED::IS_PED_INCAPACITATED","h->b",h)==false then
                s.hands[h]=nil
                o.NPC.clear_tasks(h,true)
                o.register(s,h,s.owner,"guard")
                local row=s.roster[h]
                if row then
                    row.onDuty=true row.worker=true
                    row.prior=row.prior or a.prior row.baseGroup=row.baseGroup or a.baseGroup
                    T.arm(w,s,row)
                    o.log("Worker joins the defense / "..s.center.label)
                end
                continue
            end
            if call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED","h->b",h)==true or call("PED::IS_PED_FLEEING","h->b",h)==true then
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
        settle(w,s)
        if not on(w) or not near or s.battle or w.claim or rt.visit or w.t-s.since<4 or w.t<(s.staffAt or 0) then return end
        local late=s.late
        if late then
            -- They can turn up after the wait ended, and stay unseen until shown.
            local h=late.find(late.p.x,late.p.y,late.p.z,2.8)[1]
            if h then
                s.late=nil
                s.crewed:track(h)
                welcome(w,s,h,late.worker,late.hired)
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
        s.sent=s.sent or {guard=0,hand=0,hired=0}
        local guard=guards<guardsWanted and s.sent.guard<guardsWanted
        -- The ones you hired come on top of whoever is already there.
        local hired=not guard and s.sent.hired<(b.posted or 0)
        guard=guard or hired
        local hand=hands<handsWanted-#places
        if not guard and not hand then return end
        s.crewed=s.crewed or o.NPC.Director.new({auto_cleanup_on_unload=false})
        rt.inside=call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",rt.me)
        rt.inside=type(rt.inside)=="number" and rt.inside>0
        local worker=hand and (not guard or hands<guards)
        local before=s.asked
        ask(w,s,rt,worker,hired and not worker or nil)
        if s.asked~=before then
            -- A guard who falls is not replaced during the same visit.
            if not worker then if hired then s.sent.hired+=1 else s.sent.guard+=1 end end
        else s.staffAt=w.t+.5 end
    end
    -- GTA's site script puts the first gang back without asking VISE, so no
    -- spawn filter sees them. Take them away once they stand there: from afar,
    -- or when you aren't looking. Story characters, dogs and the dead stay.
    local function watched(rt,h,x,y,z,d)
        if d>70 then return false end
        if d<6 then return true end
        if not o.seen({x=x,y=y,z=z}) then return false end
        return d<12 or call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,h,true,false)~=false
    end
    local function posts(s)
        if s.oldGround then return s.oldGround end
        local rows={}
        for _,book in ipairs({o.residents,o.workers}) do
            for _,list in pairs(book[s.i] or {}) do
                for n=1,#list,3 do
                    local p={x=s.center.x+list[n]/10,y=s.center.y+list[n+1]/10,z=s.center.z+list[n+2]/10}
                    local covered=false
                    for _,q in ipairs(rows) do if (p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2<8^2 then covered=true break end end
                    if not covered then table.insert(rows,p) end
                end
            end
        end
        s.oldGround=rows
        return rows
    end
    function T.sweep(w,s,rt)
        if s.owner~=o.player or s.center.owner==o.player or s.handoff or s.center.retired or w.claim or not rt.candidates
            -- In a raid by that gang only the raiders on the roster belong here. Never
            -- look while one of them is still arriving.
            or (s.battle and s.wave and s.wave:pending_count()>0) or (w.war and w.war.site==s.i and not s.battle) or rt.enc or rt.visit or (w.runs and w.runs.active) or w.t<(s.sweepAt or 0) then return end
        local ground=posts(s)
        if #ground==0 then return end
        s.sweepAt=w.t+.3
        s.leaving=s.leaving or {}
        for h,row in pairs(s.leaving) do
            if not o.exists(h) then
                s.leaving[h]=nil s.removed=(s.removed or 0)+1
                if s.removed==1 or s.removed%10==0 then o.log("Old gang removed / "..s.center.label.." / "..s.removed) end
            elseif w.t>=row.at and not row.hidden then
                -- GTA held on to them. Keep them out of sight instead.
                row.hidden=true
                call("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,false)
                call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,true)
                call("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,false,false,false)
                if not s.clung then s.clung=true o.log("Old gang hidden / "..s.center.label.." / GTA kept them") end
            end
        end
        s.sweeper=s.sweeper or o.NPC.Director.new({auto_cleanup_on_unload=false})
        s.ground=(s.ground or 0)%#ground+1
        local p=ground[s.ground]
        local left=3
        for _,h in ipairs(rt.candidates(p.x,p.y,p.z,12) or {}) do
            if left==0 then break end
            if h==rt.me or h==rt.focus or s.leaving[h] or s.roster[h] or (s.hands and s.hands[h]) or (rt.guard and rt.guard.h==h)
                or not o.exists(h) or o.dead(h)~=false or not o.former(s,h) then continue end
            local x,y,z=o.pos(h)
            if not z or call("PED::IS_PED_HUMAN","h->b",h)~=true or call("PED::IS_PED_A_PLAYER","h->b",h)~=false
                or call("PED::_IS_PED_A_COP","h->b",h)~=false or o.named(h) then continue end
            local d=math.sqrt((x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2)
            if watched(rt,h,x,y,z,d) then
                if not s.watching then s.watching=true o.log("Old gang in view / "..s.center.label.." / they go when you look away") end
                continue
            end
            left-=1
            o.forget(s,h)
            s.leaving[h]={at=w.t+2}
            s.sweeper:delete(h)
        end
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
        for h,row in pairs(s.leaving or {}) do
            if row.hidden and o.exists(h) then
                call("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,true,false,false)
                call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,false)
                call("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
            end
        end
        s.leaving=nil
        if s.crewed then o.cleanup(s.crewed) s.crewed=nil end
    end
    return T
end
