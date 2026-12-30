-- How families answer you: more guards after a loss, and scouts before a raid.
-- More people, never tougher ones.
local T={delay=6}
local most,rest=3,2*86400
T.posts=6+most -- the most guards a raid can meet. A campaign with more is damaged.
function T.alert(w,id)
    local f=w.families[id]
    if not f or not f.alert then return 0 end
    return math.clamp(f.alert-math.floor(math.max(0,w.world-(f.alertAt or 0))/rest),0,most)
end
function T.raise(w,id)
    local f=w.families[id]
    if not f or id=="Crew" then return end
    f.alert,f.alertAt=math.min(most,T.alert(w,id)+1),w.world
end
-- Only a raid you ordered meets them. Fights between families stay the same.
function T.fortify(w,war)
    local n=if war.attacker=="Crew" then T.alert(w,w.bases[war.site].owner) else 0
    war.extra=if n>0 then n else nil
end
function T.scouts(w)
    local p=w.plan
    local b=p and w.bases[p.site]
    return if b and b.owner=="Crew" and p.attacker~="Crew" and not p.scouted then p.attacker else nil
end
function T.spotted(w,e)
    if e.scout and w.plan and w.plan.attacker==e.owner then w.plan.scouted=true end
end
function T.stopped(w,S,e)
    local p=w.plan
    if not e.scout or e.stopped or not p or p.attacker~=e.owner or type(p.at)~="number" then return false end
    e.stopped=true
    p.at+=T.delay*3600
    S.say(w,"Scouts stopped",S.familyName(e.owner).." lost their scouts. The raid on "..S.siteName(p.site).." is pushed back to "..S.raidTime(w)..".",nil,nil,"Planned")
    return true
end
return T
