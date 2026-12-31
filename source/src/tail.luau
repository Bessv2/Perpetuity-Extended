-- Being noticed, from 0 to 1, and the odd target worth following. Only sight
-- counts: a man you stand behind knows nothing. The guards react in steps:
-- they look, step in, warn you, and only then fight.
-- s: d (metres), sees (anybody in the party has you in clear view),
-- fast (you are running), armed (weapon in hand)
local T={}
local reach=60
local patience=45 -- seconds out of reach before you have to start over
local stops=2
local function idle(g)
    local l=g.life
    return g.held or g.alert or g.ended or g.released or not l or l.lured or not g.hunt.found
end
-- About one job in four. The job's own number decides, so a reload changes nothing.
function T.event(g)
    local n=g.hunt.seed
    return not g.plain and type(n)=="number" and (n*48271)%2147483647%4==0
end
function T.tick(g,t,dt,s)
    if idle(g) then return end
    local q=g.tail
    local far=s.d>reach
    if not q then
        if far then return end
        q={level=0,step=0,from=g.life.visits,visits=g.life.visits} g.tail=q
    end
    if far then
        -- A stop you did not see teaches you nothing.
        q.from+=g.life.visits-q.visits
        q.lost=(q.lost or 0)+dt
        if q.lost>patience then g.tail=nil return end
    else q.lost=nil end
    q.visits=g.life.visits
    local up=if s.sees and not far then .1+(if s.fast then .05 else 0)+(if s.armed then .25 else 0) else -.06
    q.level=math.clamp(q.level+up*dt,0,1)
    if q.warned then
        if q.level<.3 then q.warned,q.close,q.step=nil,nil,0 q.from=q.visits return "calm" end
        -- He told you to back off. Backing off, or getting out of sight, is enough.
        q.close=if s.sees and s.d<12 then (q.close or 0)+dt else 0
        if q.close>=12 then q.close=0 return "fight" end
        return
    end
    if q.level>=1 then q.warned,q.step=t,3 return "warn" end
    if q.level>=.72 and q.step<2 then q.step=2 return "step" end
    if q.level>=.38 and q.step<1 then q.step=1 return "look" end
    if q.level<.1 and q.step>0 then q.step=0 return "calm" end
    if not far and not g.hunt.tailed and T.event(g) and q.visits-q.from>=stops then g.hunt.tailed=true return "learned" end
end
-- How the following goes, or nothing when there is nothing to follow.
function T.progress(g)
    local q=g.tail
    if not q or idle(g) or q.warned or g.hunt.tailed or g.life.stays or not T.event(g) then return end
    return {left=math.clamp(stops-(q.visits-q.from),1,stops),lost=q.lost~=nil}
end
return T
