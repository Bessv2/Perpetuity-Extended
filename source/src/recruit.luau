-- Asking someone to join. Anyone on the street can be asked once, and John
-- passes on a name now and then. How well known you are sets the odds.
-- Everybody has a rarity, worked out from who they are, so it never changes
-- and asking again can't improve it. No rarity means the usual stats: people
-- hired before RC27, and former rivals.
local grades={
    {name="Common",share=60,odds=18,step=.8},
    {name="Uncommon",share=26,odds=12,step=.7},
    {name="Rare",share=11,odds=8,step=.6},
    {name="Elite",share=3,odds=4,step=.5},
}
local first={quick=120,calm=300} -- until John's first name
local gap={quick=600,calm=1500} -- between names
local keeps=2700 -- how long a name stays good
return function(S)
    local R={price=100,grades=grades}
    function R.grade(uid)
        local n=math.floor(((uid%1000003)*69621+17)%2147483647/7)%100
        for i,g in ipairs(grades) do
            if n<g.share then return i end
            n-=g.share
        end
        return 1
    end
    function R.label(p) return p and p.grade and grades[p.grade] and grades[p.grade].name or nil end
    local no=setmetatable({},{__mode="k"}) -- who said no, for this session
    local function pace(w,t) return if S.calm(w) then t.calm else t.quick end
    local function roll(w)
        w.rng=(w.rng*48271)%2147483647
        return w.rng%100+1
    end
    function R.on(w) return S.enabled(w,"sites") end
    function R.full(w) return #S.crew.list(w)>=S.crew.capacity(w) end
    -- how: met (they like you already), paid, prospect, grade
    function R.odds(w,how)
        if how.met then return 100 end
        local rep=math.clamp(w.rep or 0,0,25)
        if how.prospect then return math.min(95,50+2*rep) end
        local g=grades[how.grade] or grades[1]
        return math.floor(g.odds+g.step*rep)+(if how.paid then 10 else 0)
    end
    function R.refused(w,uid) return no[w]~=nil and no[w][uid]==true end
    -- r: a journal row. True and a line when they join, false when they won't,
    -- nil and the reason when it can't be asked now.
    function R.ask(w,r,how)
        local p,why=S.crew.offer(w,r)
        if not p then return nil,why end
        if roll(w)>R.odds(w,{met=how.met,paid=how.paid,prospect=how.prospect,grade=p.grade}) then
            no[w]=no[w] or {}
            no[w][r.uid]=true
            return false,r.name.." said no."
        end
        return S.crew.hire(w,r)
    end
    -- John's prospect ---------------------------------------------------------
    local function row(q)
        return {uid=q.uid,name=q.name,female=q.female,owner="Civilian",role="Local",status="Met",site=0,grade=3}
    end
    local function drop(w)
        w.prospect=nil
        w.prospectAt=w.t+pace(w,gap)
    end
    function R.prospect(w)
        local q=w.prospect
        if type(q)~="table" or type(q.uid)~="number" or type(q.name)~="string" or not R.on(w) then return nil end
        return q,row(q),R.odds(w,{prospect=true})
    end
    function R.tick(w)
        if not R.on(w) then return end
        if w.prospect then
            -- A save from another session can carry an odd clock. Never keep a name for longer.
            local q=w.prospect
            if type(q)~="table" or type(q.ends)~="number" or w.t>=q.ends or q.ends>w.t+keeps then drop(w) end
            return
        end
        if R.full(w) then return end
        local wait=pace(w,gap)
        if type(w.prospectAt)~="number" then w.prospectAt=w.t+pace(w,first)
        elseif w.prospectAt>w.t+wait then w.prospectAt=w.t+wait end
        if w.t<w.prospectAt then return end
        -- John checks people first. His are always Rare.
        while R.grade(w.serial+1)~=3 do w.serial+=1 end
        local p=S.identity(w,"Civilian",nil,roll(w)>40)
        w.prospect={uid=p.uid,name=p.name,trait=p.trait,female=p.female,ends=w.t+keeps}
        return w.prospect
    end
    -- One answer each: yes asks them, no lets the name go.
    function R.answer(w,uid,yes)
        local q,r=R.prospect(w)
        if not q or q.uid~=uid then return nil,"They found something else." end
        if not yes then drop(w) return false end
        local ok,text=R.ask(w,r,{prospect=true})
        if ok~=nil then drop(w) end
        return ok,text
    end
    return R
end
