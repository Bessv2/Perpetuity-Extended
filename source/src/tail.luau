-- How suspicious the person you are following is, from 0 to 1. His guards
-- react in steps: they look, step in, warn you, and only then fight.
-- s: d (metres), sees, fast (you are running), armed (weapon in hand)
local T={}
local reach=60
local patience=45 -- seconds out of reach before you have to start over
local stops=2
local function idle(g)
    local l=g.life
    return g.held or g.alert or g.ended or g.released or not l or l.lured or not g.hunt.found
end
function T.tick(g,t,dt,s)
    if idle(g) then return end
    local q=g.tail
    if s.d>reach then
        if not q then return end
        -- A stop you did not see teaches you nothing.
        q.from+=g.life.visits-q.visits
        q.visits=g.life.visits
        q.lost=(q.lost or 0)+dt
        if q.lost>patience then g.tail=nil end
        return
    end
    if not q then q={level=0,from=g.life.visits,visits=g.life.visits,step=0} g.tail=q end
    q.visits,q.lost=g.life.visits,nil
    -- Somebody across the street is nobody. Close behind is another matter.
    local up=(if s.d<12 then .05 else 0)+(if s.sees and s.d<20 then .07 else 0)
        +(if s.fast and s.d<25 then .05 else 0)+(if s.armed and s.sees then .25 else 0)
    q.level=math.clamp(q.level+(if up>0 then up else -.045)*dt,0,1)
    if q.warned then
        if q.level<.3 then q.warned,q.close,q.step=nil,nil,0 q.from=g.life.visits return "calm" end
        q.close=if s.d<8 then (q.close or 0)+dt else 0
        if q.close>=12 then q.close=0 return "fight" end
        return
    end
    if q.level>=1 then q.warned,q.step=t,3 return "warn" end
    if q.level>=.72 and q.step<2 then q.step=2 return "step" end
    if q.level>=.38 and q.step<1 then q.step=1 return "look" end
    if q.level<.1 and q.step>0 then q.step=0 return "calm" end
    if not g.hunt.tailed and g.life.visits-q.from>=stops then g.hunt.tailed=true return "learned" end
end
function T.view(g,name)
    local q=g.tail
    if not q or idle(g) then return end
    return {title="Following "..name,level=q.level,
        text=if q.warned then "Back off, or this becomes a fight."
            elseif q.level>=.6 then "They have noticed you. Drop back."
            elseif q.lost then "You are losing them. Catch up."
            elseif g.life.walking then "On the move. Stay behind."
            elseif g.hunt.tailed then "You know the routine now."
            elseif g.life.stays then "They are staying put."
            else "Stop "..math.clamp(q.visits-q.from+1,1,stops).." of "..stops..". Hang back and watch."}
end
return T
