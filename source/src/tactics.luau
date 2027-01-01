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
-- What you can do for a site of your own. Hired guards stay until they fall.
-- Backup is once per raid. Both come out of the crew's reserves.
T.most,T.guardPrice,T.backupPrice,T.backup=4,400,600,3
function T.defense(w,i,war)
    return 3*((w.bases[i].posted or 0)+(if war and war.called then T.backup else 0))
end
function T.offer(w,S,i)
    local b=w.bases[i]
    if not b or b.owner~="Crew" then return end
    local war=w.war and w.war.site==i and w.war or nil
    local n=b.posted or 0
    local q={war=war,price=if war then T.backupPrice else T.guardPrice}
    if war then
        q.name="Call backup"
        q.about="Three armed people join the fight. Costs $"..q.price.." from reserves, once per raid."
        if war.called then q.name="Backup called" q.why="Backup is already on this raid." end
    else
        q.name="Hire a guard"
        q.about="$"..q.price.." from reserves. "..n.." of "..T.most.." hired. They stay until they fall."
        if n>=T.most then q.name="Guards hired" q.why="All "..T.most.." extra posts are filled."
        elseif b.vacantUntil or b.tasks then q.why="Wait for your crew to move in." end
    end
    local short=q.price-w.families.Crew.funds
    if not q.why and short>0 then q.why="Reserves are $"..math.ceil(short).." short. Add money in Crew > Money." end
    return q
end
function T.pay(w,S,i,save)
    local q=T.offer(w,S,i)
    if not q or q.why then return false,q and q.why end
    local b,f=w.bases[i],w.families.Crew
    local funds,change,reason,posted=f.funds,f.change,f.reason,b.posted
    S.bank.post(f,-q.price,if q.war then "Backup" else "Guard")
    if q.war then q.war.called=true q.war.backup=T.backup else b.posted=(posted or 0)+1 end
    if not save() then
        f.funds,f.change,f.reason,b.posted=funds,change,reason,posted
        if q.war then q.war.called=nil q.war.backup=nil end
        return false,"Your campaign could not be saved. Nothing was paid."
    end
    return true
end
return T
