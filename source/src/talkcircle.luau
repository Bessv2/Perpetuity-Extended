-- Who has something to say besides John's targets: your bodyguard once a day,
-- and gang members who are standing around calmly near you.
local Known=Known or require("./known")
local Scenes=Scenes2 or require("./scenecircle")
local Asks=Asks or require("./scenerecruit")
local day=86400
local far=10 -- metres, when you pick someone on purpose
local idle={Hangout=true,Tip=true,Survivor=true,Reunion=true}
-- Anyone else GTA has you focused on can be asked to join your crew.
-- o: S, groups, open(t), talkable(h), status(uid), stranger(rt), person(h), rival(h)
return function(o)
    local M={}
    local talked=setmetatable({},{__mode="k"})
    local spoken={}
    -- The next part of a story, once the last part has had a day to settle.
    local function step(w,parts)
        for i,id in ipairs(parts) do
            if not Known.has(w,id) then
                if i>1 and (w.world or 0)-(Known.at(w,parts[i-1]) or 0)<day then return nil end
                return i
            end
        end
        return nil
    end
    local function crewScene(w,p)
        if (p.trust or 1)<2 or not Known.crewReady(w) then return nil end
        local i=step(w,{"leak","leaktwo","leakend"})
        if i then return Scenes["leak"..i] end
        if not Known.has(w,"leakend") or Known.scene(w,"crew"..p.uid) then return nil end
        return Scenes["crew"..tostring(p.trait)],"crew"..p.uid
    end
    local function calmScene(w,p,owner)
        local bond=o.status(p.uid)
        if not bond and ((p.grudge or 0)>0 or p.hurtAt or p.motive) then return Scenes.past end
        if (w.rep or 0)>=5 and w.families[owner] and #o.S.land(w,owner)>0 then
            local i=step(w,{"out","outtwo","outend"})
            local f=Known.family(w)
            -- If that family is gone, another one can pick the story up.
            local fresh=i==1 or f==nil or not w.families[f] or #o.S.land(w,f)==0
            if i and (fresh or f==owner) then return Scenes["out"..i],nil,fresh end
        end
        if bond then return Scenes.friend end
        return Scenes["calm"..tostring(p.trait)] or Scenes.calmCautious
    end
    -- The one visitor who can speak for the others, or nil.
    local function visitor(w,rt)
        local e,v=w.event,rt.visit
        if not e or not e.approached or e.rival or e.scout or e.job or talked[e] then return end
        if e.kind=="Meeting" and not ((v or rt.enc or {}).heard) or e.kind~="Meeting" and not idle[e.kind] then return end
        if v and v.e==e then
            local a=v.actors[1]
            if a and a.h==v.lead and a.identity then return a,v end
        elseif rt.enc and rt.enc.identity then return rt.enc end
    end
    local function who(w,rt)
        if rt.car then return end
        local a,v=visitor(w,rt)
        if a and a.identity.uid and not a.identity.fallen and w.families[a.owner] and o.talkable(a.h) then
            return a,v,calmScene(w,a.identity,a.owner)
        end
        local x=rt.focusHeld and not (w.event and w.event.approached) and w.options.recruit~=false and o.stranger and o.S.recruit.on(w)
            and not o.S.recruit.full(w) and o.stranger(rt)
        if x and (x.lastState=="Met" or not o.S.recruit.refused(w,x.identity.uid)) and o.talkable(x.h,nil,far) then
            return x,nil,Asks[x.identity.trait] or Asks.Cautious,nil,nil,true
        end
        local g=rt.guard
        -- A wounded rival won't wait. Your bodyguard will.
        if o.wounded and o.wounded() then return end
        if g and g.identity and not g.needsAid and not g.aidCheck then
            local s,id=crewScene(w,g.identity)
            if s and o.talkable(g.h,nil,2.2) then return g,nil,s,id end
        end
    end
    function M.near(w,rt)
        local a,_,_,_,_,ask=who(w,rt)
        rt.askWho=if ask then a.h else nil
        return a and a.h
    end
    local function start(w,rt,a,v,scene,id,first,ask)
        local guard=a==rt.guard
        local p=a.identity
        if ask then
            local t={h=a.h,uid=p.uid,actor=a,owner="Civilian",site=0,trait=p.trait,scene=scene,name=p.name,role="Local",
                group=o.S.recruit.grades[o.S.recruit.grade(p.uid)].name,circle=true,stands=true,recruit=true,far=true,met=a.lastState=="Met"}
            o.open(t)
            return t
        end
        local e=if guard then nil else w.event
        local t={h=a.h,uid=p.uid,actor=a,owner=a.owner,site=if e then e.site else 0,trait=p.trait,scene=scene,id=id,
            name=if o.S.displayName then o.S.displayName(p) else p.name,circle=true,guard=guard or nil,stands=if guard then nil else true,
            event=e,visit=v,first=first,
            group=o.groups[if guard then o.groups.Crew and "Crew" or a.owner else a.owner] and o.groups[a.owner].label or "Your crew",
            role=if guard then "Your bodyguard" elseif e and w.bases[e.site] and w.bases[e.site].head.uid==p.uid then "Officer" else "Member"}
        o.open(t)
        return t
    end
    function M.begin(w,rt)
        local a,v,scene,id,first,ask=who(w,rt)
        if a and scene then return start(w,rt,a,v,scene,id,first,ask) end
    end
    -- The person you picked with LT + Y, or nil and why not.
    function M.at(w,rt,h)
        if not o.talkable(h,nil,far) then return nil,"You can't talk to them right now." end
        local a,v=visitor(w,rt)
        if a and a.h==h and a.identity.uid and w.families[a.owner] then return start(w,rt,a,v,calmScene(w,a.identity,a.owner)) end
        local g=rt.guard
        if g and g.h==h then
            local s,id
            if g.identity and not g.needsAid then s,id=crewScene(w,g.identity) end
            if not s then return nil,"Your bodyguard has nothing new to tell you." end
            local t=start(w,rt,g,nil,s,id)
            t.far=true
            return t
        end
        local r=o.rival and o.rival(h)
        if r then
            if spoken[r.identity.uid] then return nil,"They've said all they're going to say." end
            local s,id,first=calmScene(w,r.identity,r.owner)
            local t={h=h,uid=r.identity.uid,actor=r,owner=r.owner,site=rt.scene and rt.scene.roster[h] and rt.scene.i or 0,trait=r.identity.trait,
                scene=s,id=id,first=first,name=if o.S.displayName then o.S.displayName(r.identity) else r.identity.name,circle=true,stands=true,
                far=true,rival=true,group=o.groups[r.owner] and o.groups[r.owner].label or r.owner,role="Member"}
            o.open(t)
            return t
        end
        local x,why
        if o.person then x,why=o.person(h) end
        if not x then return nil,why or "They have nothing to say." end
        if w.options.recruit==false then return nil,"Asking people to join is off in Options." end
        if not o.S.recruit.on(w) then return nil,"They have nothing to say." end
        if o.S.recruit.full(w) then return nil,"Your crew is full." end
        if x.lastState~="Met" and o.S.recruit.refused(w,x.identity.uid) then return nil,"They already said no." end
        return start(w,rt,x,nil,Asks[x.identity.trait] or Asks.Cautious,nil,nil,true)
    end
    function M.keep(w,t)
        local e,v=t.event,t.visit
        if e then e.ends=math.max(e.ends or 0,w.t+30) end
        if v and v.leaveAt then v.leaveAt=math.max(v.leaveAt,w.t+10) end
    end
    function M.valid(w,rt,t)
        if rt.car or not o.talkable(t.h,true,if t.far then far else nil,w.t) then return false end
        if t.recruit or t.rival then return true end
        if t.guard then return rt.guard==t.actor end
        return w.event==t.event
    end
    -- Any answer counts as having talked. They won't start over on the spot.
    function M.after(w,t,e)
        if e.refused then return end
        -- What you said stands, even when you walk away.
        if t.visit and (e.act=="truce" or e.act=="enemy") then t.visit.settled=true end
        -- Halfway through, the talk can still be picked up again.
        if not (e.over or e.act or #(e.leads or {})>0) then return end
        if t.rival then spoken[t.uid]=true end
        if t.guard then Known.crewTalked(w) elseif t.event then talked[t.event]=true end
        if t.id then Known.mark(w,t.id,"done") end
        if t.first then
            if #(e.leads or {})>0 then Known.setFamily(w,t.owner) end
        end
    end
    return M
end
