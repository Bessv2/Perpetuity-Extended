-- Runs in the world: picking the load up, the car that carries it, the hand
-- over, rivals waiting at the far end, and shipments you can stop. People are
-- created one at a time and never during a fight.
local collectRange,dropRange,keepRange=70,35,14
local settle=2 -- seconds standing still to load or hand over
local arrive,leave=170,240
return function(o)
    local F={}
    local call=o.call
    local runs=o.runs
    local dir=o.NPC.Director.new({auto_cleanup_on_unload=false})
    local party,request -- the rivals at one place
    local car,carried,still,hint,police,routed,marked,seenTip,pendingRoute
    local function away(rt,p) return math.sqrt((rt.x-p.x)^2+(rt.y-p.y)^2) end
    local function stars(rt) return call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me) or 0 end
    local function slow(h) local n=call("ENTITY::GET_ENTITY_SPEED","h->f32",h) return type(n)=="number" and n<1.5 end
    local function fighting(w,rt)
        local s=rt.scene
        return s and (s.battle or w.t<(s.combatUntil or 0)) or stars(rt)>0 or call("PED::IS_PED_SHOOTING","h->b",rt.me)==true
    end

    -- Rivals ----------------------------------------------------------------
    local function disband()
        request=nil
        dir:cleanup("delete")
        if party then
            for _,a in ipairs(party.actors) do
                if o.exists(a.h) then
                    if o.dead(a.h)==true and o.keepBody then o.keepBody(dir,a.h) else dir:delete(a.h) end
                end
            end
        end
        party=nil
    end
    local function standing()
        local n=0
        for _,a in ipairs(party and party.actors or {}) do
            if o.exists(a.h) and o.dead(a.h)==false and call("PED::IS_PED_INCAPACITATED","h->b",a.h)~=true then n+=1 end
        end
        return n
    end
    local function gather(w,p,owner,size,key,near,far)
        party={key=key,p=p,owner=owner,size=size,near=near,far=far,actors={},probe=0,tries=0,at=w.t}
    end
    local function place(g,rt)
        for _=1,4 do
            g.probe+=1
            local a=g.probe*2.399963
            local r=g.near+(g.far-g.near)*((g.probe*.37)%1)
            local x,y=g.p.x+r*math.cos(a),g.p.y+r*math.sin(a)
            if (x-rt.x)^2+(y-rt.y)^2<35^2 then continue end
            local function fits(p) return math.abs(p.z-g.p.z)<=12 and call("PATH::IS_POINT_ON_ROAD","v3->b",p.x,p.y,p.z)==false end
            local q=o.walkable(x,y,g.p.z,nil,"huntGround",true,fits)
            if not q or q.interior or not fits(q) then continue end
            if #o.nearby(q.x,q.y,q.z,3)==0 then return q end
        end
        return nil
    end
    local function muster(w,rt,dt)
        local g=party
        if request then dir:tick(dt) return end
        if g.hot or #g.actors>=g.size or g.tries>=14 or w.t<g.at or fighting(w,rt) then return end
        g.at=w.t+.6
        local q=place(g,rt)
        if not q then g.tries+=.5 return end
        g.tries+=1
        local models=o.groups[g.owner].models
        local boss=#g.actors==0
        local model=models[if boss then 1 else 2+#g.actors%(#models-1)]
        local id=model:upper()
        -- Only a person who was not there before can be the one we asked for.
        local r={before={}}
        request=r
        for _,h in ipairs(o.nearby(q.x,q.y,q.z,9)) do r.before[h]=true end
        local function fresh(h)
            if not h or r.before[h] or h==rt.me or not o.exists(h) then return false end
            local m=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
            return type(m)=="string" and m:upper()==id and call("PED::IS_PED_A_PLAYER","h->b",h)==false
        end
        local function candidates(x,y,z,range)
            local rows={}
            for _,h in ipairs(o.nearby(x,y,z,range)) do
                if not r.queued then r.before[h]=true elseif fresh(h) then table.insert(rows,h) end
            end
            r.queued=true
            return rows
        end
        dir:spawn_async({model=model,x=q.x,y=q.y,z=q.z,heading=math.atan2(q.x-rt.x,rt.y-q.y),behavior="none",snap_ground=false,search_radius=2.5,
            async_candidates=candidates,timeout_ms=3500},function(h,why)
            if request~=r or party~=g then return end
            request=nil
            if h then dir:untrack(h) end
            if not fresh(h) then o.log("Run rival deferred / "..tostring(why)) return end
            local a={h=h,owner=g.owner,identity={uid=-1000-#g.actors,name=if boss then "Crew leader" else "Runner"}}
            table.insert(g.actors,a)
            if o.NPC.give_loadout and o.NPC.LOADOUTS and o.NPC.LOADOUTS.POLICE_OFFICER then pcall(o.NPC.give_loadout,h,o.NPC.LOADOUTS.POLICE_OFFICER) end
            -- Whoever leads them counts as a boss. The others are ordinary people.
            if boss then o.harden(a,false,nil,"Boss") end
        end)
        dir:tick(dt)
    end
    local function provoke(w,rt)
        local g=party
        if not g then return end
        for _,a in ipairs(g.actors) do
            if not o.exists(a.h) or o.dead(a.h)~=false then g.hot=true continue end
            if not g.hot then
                local x,y,z=o.pos(a.h)
                if not z then continue end
                local d=math.sqrt((x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2)
                if d<14 or d<32 and call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",a.h,rt.me,true,false)==true
                    or call("PED::IS_PED_IN_COMBAT","h,h->b",a.h,rt.me)==true or o.hit(a.h,rt.me) then g.hot=true end
            end
        end
        if g.hot then for _,a in ipairs(g.actors) do if o.exists(a.h) and o.dead(a.h)==false then o.engage(a,rt.me) end end end
    end

    -- The load --------------------------------------------------------------
    local function word(a) return runs.names[a.kind]:lower() end
    local function drop(w,why)
        runs.lose(w,why)
        car,carried,still=nil,nil,nil
        o.save()
    end
    function F.died(w) if o.on(w) and w.runs and w.runs.active and w.runs.active.stage~="collect" then drop(w,"You went down with it.") end end
    local function wait(w,rt,p,range)
        local here=rt.car and away(rt,p)<=range and slow(rt.car) and stars(rt)==0
        if not here then still=nil return false end
        still=still or w.t
        return w.t-still>=settle
    end
    local function trouble(w,rt,a)
        -- Heat brings the police sooner. It never makes them stronger.
        if a.police~=nil or not rt.car then return end
        police=police or w.t+20
        if w.t<police then return end
        police=nil
        a.police=w.runs.heat>=40 and (w.t*37)%100<w.runs.heat*.6
        if a.police and stars(rt)==0 then
            call("PLAYER::SET_PLAYER_WANTED_LEVEL","h,i32->",rt.me,if w.runs.heat>=80 then 2 else 1)
            o.notify("Someone talked","Police are looking for your car. Lose them before you hand over.",7)
        end
    end
    local function carry(w,rt,a)
        if car then
            if not o.exists(car) then car=nil -- the game cleared it away; the load stays with you
            elseif o.dead(car)==true then
                if carried then drop(w,"The car was destroyed.") return false end
                car=nil
            end
        end
        if rt.car and rt.car~=car then
            local x,y=nil,nil
            if car then x,y=o.pos(car) end
            -- Swapping cars side by side moves the load over.
            if not car or (x and (x-rt.x)^2+(y-rt.y)^2<=keepRange^2) then car=rt.car end
        end
        carried=car~=nil
        return true
    end
    local function advance(w,rt,a)
        if a.stage=="collect" then
            hint="Drive here and stop to load the "..word(a).."."
            if away(rt,a)<=collectRange then hint=if not rt.car then "Bring a car to load the "..word(a).."." elseif stars(rt)>0 then "Lose the police first." else "Stop to load the "..word(a).."." end
            if wait(w,rt,a,if a.loan then dropRange else collectRange) then
                still=nil
                if runs.loaded(w) then
                    car,carried,police=rt.car,true,nil
                    routed=nil
                    o.notify("Loaded",a.n.." "..runs.units[a.kind].." for "..a.to..".",6)
                end
                o.save()
            end
            return
        end
        if not carry(w,rt,a) then return end
        local b=runs.spot(a.to)
        trouble(w,rt,a)
        local d=away(rt,b)
        if a.ambush and d<=arrive and (not party or party.key~=a) and not rt.scene and not rt.visit then
            disband()
            gather(w,b,o.groups[a.owner] and a.owner or "Independent",2+(if a.odds>=45 then 1 else 0)+(if w.runs.heat>=65 then 1 else 0),a,18,42)
        end
        local x,y=nil,nil
        if car then x,y=o.pos(car) end
        local foes=if party and party.key==a then standing() else 0
        -- Everyone who was waiting for you is down. Coming back must not bring them back.
        if a.ambush and party and party.key==a and party.hot and foes==0 and not request then a.ambush=false end
        if stars(rt)>0 then hint="Lose the police before you hand over."
        elseif car and rt.car~=car and x and (x-rt.x)^2+(y-rt.y)^2>keepRange^2 then hint="Go back to your car. The "..word(a).." is in it."
        elseif not rt.car then hint="Get in a car with the "..word(a).."."
        elseif foes>0 and party.hot then hint="Deal with the ambush or get away from it."
        elseif d<=dropRange then hint="Stop to hand over."
        else hint="Deliver "..a.n.." "..runs.units[a.kind]..(if a.kind=="goods" then "." else " of "..word(a)..".") end
        local stopped=rt.car==car and wait(w,rt,b,dropRange)
        -- They may not have seen you pull up. Someone has to make the first move.
        if stopped and foes>0 and not request then party.hot=true end
        if stopped and foes==0 then
            local pay,back=runs.finish(w)
            car,carried,still=nil,nil,nil
            if pay then
                o.notify("Delivered",a.to.." took the "..word(a).."."..(if back>0 then " $"..back.." went to the supplier." else ""),8,o.dollars(pay).." at 9 AM")
            end
            o.save()
        end
    end

    -- A shipment to stop ------------------------------------------------------
    local function intercept(w,rt)
        local t=w.runs.tip
        if not t or w.runs.active then return end
        local p=runs.spot(t.at)
        local d=away(rt,p)
        if d<=arrive and (not party or party.key~=t) and not rt.scene and not rt.visit and not fighting(w,rt) then
            disband()
            gather(w,p,t.owner,3+(if t.n>=14 then 1 else 0),t,3,12)
        end
        if not party or party.key~=t then return end
        local met=#party.actors>0
        if met and party.hot and standing()==0 and not request and d<=12 then
            local a=runs.take(w)
            if a then
                disband()
                routed=nil
                o.notify("Shipment taken",a.n.." "..runs.units[a.kind]..(if a.kind=="goods" then "" else " of "..word(a))..". Get in a car and sell it at "..a.to..".",9)
                o.save()
            end
        elseif not met and party.tries>=14 and d<60 then
            t.ends=w.t
            o.notify("Shipment","They have already moved on.",6)
        elseif not met and d<25 then party.tries+=.02 end
    end

    local function target(w)
        local r=w.runs
        local a=r.active
        if a then
            if a.stage=="collect" then return {x=a.x,y=a.y,z=a.z,title="Pick up - "..a.from,key=a} end
            local b=runs.spot(a.to)
            return {x=b.x,y=b.y,z=b.z,title="Deliver - "..a.to,key=a,done=true}
        end
        local t=r.tip
        if t then local p=runs.spot(t.at) return {x=p.x,y=p.y,z=p.z,title="Shipment - "..t.at,key=t} end
        return nil
    end
    -- Asks for a route to wherever the run goes next.
    function F.route() pendingRoute={manual=true,left=8} end
    function F.tick(w,rt,ui,dt)
        hint=nil
        if not w.runs or not rt.x then return end
        if not o.on(w) then
            if party then disband() end
            if marked then o.mark(w,nil) marked=nil end
            return
        end
        local a,t=w.runs.active,w.runs.tip
        if party and (party.key~=a and party.key~=t or away(rt,party.p)>leave) then
            -- People you are still fighting stay until you have left them behind.
            if not party.hot or standing()==0 or away(rt,party.p)>leave then disband() end
        end
        if a then advance(w,rt,a) else car,carried,still,police=nil,nil,nil,nil intercept(w,rt) end
        if party then muster(w,rt,dt) provoke(w,rt) end
        local x=target(w)
        local id=x and x.title
        -- Every tick, so a marker the game declined or dropped comes back.
        if x or marked then o.mark(w,x) marked=id end
        if a and routed~=id then routed=id if not pendingRoute and w.options.route~=false then pendingRoute={left=8} end end
        if not a then routed=nil end
        if pendingRoute then
            pendingRoute.left-=dt
            if x and o.navigate(w,pendingRoute.manual) or pendingRoute.left<=0 then pendingRoute=nil end
        end
    end
    function F.view(v,w)
        local r=w.runs
        if not r or not o.on(w) then return end
        local a=r.active
        if a and hint then v.run={title=if a.stage=="collect" then a.from else a.to,text=hint,warn=hint:find("^Lose") or hint:find("^Deal") and true or nil} end
        if (a or r.heat>=30) then v.heat={level=math.ceil(r.heat/20),of=5,text=({low="Nobody is looking for you.",medium="Word is getting around.",high="Police may come looking for you."})[runs.heat(w)]} end
    end
    function F.hint() return hint end
    function F.party() return party end
    -- The world is going away. The run itself is saved with the campaign.
    function F.reset()
        disband()
        car,carried,still,hint,police,routed,marked,pendingRoute=nil,nil,nil,nil,nil,nil,nil,nil
    end
    return F
end
