-- Runs: product your sites make, buyers, crew runners, heat, a supplier who
-- lends a first load, and rival shipments. Rules only. The people and places
-- in the world belong to runfield.luau.
local kinds={"weed","pills","goods"}
local names={weed="Weed",pills="Pills",goods="Contraband"}
local units={weed="bags",pills="boxes",goods="crates"}
local worth={weed=.95,pills=1.12,goods=1}
-- What the game world already says a place is for, by its name.
local makes={weed={"Weed"},pills={"Trap House","Lab","Meth"},goods={"Shipping","Fishing","Boatworks","Boathouse","Carrier Warehouse","June Warehouse","Cigar"}}
local stash={"Stash House","Safehouse","Storage"}
local most=20 -- a car load
local cycle=600 -- seconds in which one site makes `perSite`
local perSite=4
local loan,loanSize,loanGap=300,10,1800
local buyerTime=1500
local shipGap,shipMost,shipShare=1200,10,.75 -- a manager sends spare product out once the store is this full
local function named(label,list) for _,s in ipairs(list) do if label:find(s,1,true) then return true end end return false end
local function number(x,low,high) return type(x)=="number" and x==x and x>=low and x<=high end
return function(o)
    local R={kinds=kinds,names=names,units=units}
    local what,holds={},{}
    for i,s in ipairs(o.sites) do
        if s.retired then continue end
        for _,k in ipairs(kinds) do if named(s.label,makes[k]) then what[i]=k break end end
        if named(s.label,stash) then holds[i]=true end
    end
    R.makes=what
    local spot={}
    for i,p in ipairs(o.places) do spot[p.label]=p end
    local checked
    local function plan(a)
        return type(a)=="table" and table.find(kinds,a.kind) and (a.stage=="collect" or a.stage=="deliver") and spot[a.to]
            and number(a.n,1,most) and number(a.pay,0,5000) and number(a.odds,0,100) and type(a.from)=="string"
            and number(a.x,-20000,20000) and number(a.y,-20000,20000) and number(a.z,-500,2000)
    end
    -- Saved by another version, or damaged: keep what makes sense.
    local function state(w)
        local r=w.runs
        if r~=nil and r==checked then return r end
        if type(r)~="table" then r={} w.runs=r end
        if type(r.stock)~="table" then r.stock={} end
        if type(r.made)~="table" then r.made={} end
        for _,k in ipairs(kinds) do
            if not number(r.stock[k],0,500) then r.stock[k]=0 end
            r.stock[k]=math.floor(r.stock[k])
            if not number(r.made[k],0,1) then r.made[k]=0 end
        end
        if not number(r.heat,0,100) then r.heat=0 end
        if not number(r.owed,0,5000) then r.owed=0 end
        if not number(r.seed,1,2147483646) then r.seed=(w.rng or 1)%2147483646+1 end
        if type(r.taken)~="table" then r.taken={} end
        for k,n in pairs(r.taken) do if not spot[k] or not number(n,0,1000) then r.taken[k]=nil end end
        if type(r.buyers)~="table" then r.buyers={} end
        for k,b in pairs(r.buyers) do
            local good=type(b)=="table" and type(b.list)=="table" and #b.list==3 and number(b.untilTime,0,1e12) and type(b.from)=="string"
            for _,name in ipairs(if good then b.list else {}) do if not spot[name] then good=false end end
            if not good then r.buyers[k]=nil end
        end
        if r.active and not plan(r.active) then r.active=nil end
        if type(r.crew)~="table" then r.crew={} end
        for i=#r.crew,1,-1 do
            local c=r.crew[i]
            if type(c)~="table" or not table.find(kinds,c.kind) or not number(c.back,0,1e12) or not number(c.pay,0,5000) or not number(c.odds,0,100)
                or not number(c.n,1,most) or type(c.uid)~="number" or type(c.name)~="string" or type(c.to)~="string" then table.remove(r.crew,i) end
        end
        local t=r.tip
        if t and not (type(t)=="table" and spot[t.at] and o.groups[t.owner] and table.find(kinds,t.kind) and number(t.n,1,most) and number(t.ends,0,1e12)) then r.tip=nil end
        if not number(r.tipAt,0,1e12) then r.tipAt=w.t+1200 end
        if not number(r.creditAt,0,1e12) then r.creditAt=0 end
        if not number(r.shipAt,0,1e12) then r.shipAt=w.t+300 end
        checked=r
        return r
    end
    -- Its own dice, so runs never change what the campaign would have rolled.
    local function roll(r,n)
        r.seed=(r.seed*48271)%2147483647
        return r.seed%n+1
    end
    local function works(w,i)
        local b=w.bases[i]
        return b and b.owner==o.player and not b.vacantUntil and not b.tasks
    end
    local function away(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
    function R.source(w,kind)
        for i in ipairs(o.sites) do if what[i]==kind and works(w,i) then return i end end
        return nil
    end
    function R.product(w)
        for _,k in ipairs(kinds) do local i=R.source(w,k) if i then return i end end
        return nil
    end
    local function count(w,kind)
        local n=0
        for i in pairs(what) do if what[i]==kind and works(w,i) then n+=1 end end
        return n
    end
    -- Whoever runs a site for you, while the site has its crew.
    local function boss(w,i)
        local p=w.bases[i].head
        return if o.staffed and o.staffed(w) and p and not p.due then p else nil
    end
    function R.rate(w,kind)
        local n=0
        for i in pairs(what) do
            if what[i]==kind and works(w,i) then
                local p=boss(w,i)
                n+=perSite*(if p and o.pace then o.pace(p) else 1)
            end
        end
        return n
    end
    function R.cap(w,kind)
        local n=count(w,kind)
        if n==0 then return 0 end
        local extra=0
        for i in pairs(holds) do if works(w,i) then extra+=10 end end
        return math.min(60,10+10*n+extra)
    end
    function R.lines(w)
        local r,rows=state(w),{}
        for _,k in ipairs(kinds) do
            local i=R.source(w,k)
            table.insert(rows,{kind=k,name=names[k],unit=units[k],have=r.stock[k],cap=R.cap(w,k),rate=R.rate(w,k),place=i and o.sites[i].label,sites=count(w,k)})
        end
        return rows
    end
    function R.heat(w)
        local h=w.runs and w.runs.heat or 0
        return if h>=65 then "high" elseif h>=30 then "medium" else "low"
    end

    -- Buyers ---------------------------------------------------------------
    -- Who controls the ground around a place, if anyone but you does.
    local function ground(w,p)
        local owner,best=nil,1500
        for i,s in ipairs(o.sites) do
            local d=away(s,p)
            if not s.retired and d<best then owner,best=w.bases[i].owner,d end
        end
        return if owner~=o.player and owner~="Vacant" then owner else nil
    end
    local function choose(w,r,from,skip)
        local bands={{},{},{}}
        for _,p in ipairs(o.places) do
            local d=away(p,from)
            if d<600 or p.label==skip or (w.job and w.job.hunt and w.job.hunt.label==p.label) then continue end
            table.insert(bands[if d<2500 then 1 elseif d<5000 then 2 else 3],{p.label,d})
        end
        for _,b in ipairs(bands) do table.sort(b,function(a,b) return a[2]<b[2] end) end
        local list={}
        local function add(b,far)
            -- Never send anyone across the whole state while closer buyers exist.
            local span=if far then math.min(#b,8) else #b
            if span==0 then return end
            table.insert(list,table.remove(b,roll(r,span))[1])
        end
        add(bands[3],true) add(bands[2]) add(bands[1])
        for _,k in ipairs({2,1,3}) do while #list<3 and #bands[k]>0 do add(bands[k],true) end end
        return list
    end
    local function quote(w,r,kind,label,from,n)
        local p=spot[label]
        local km=away(p,from)/1000
        local owner=ground(w,p)
        local odds=math.clamp(math.floor(6+2.5*math.min(km,8)+(if owner=="Independent" then 14 elseif owner then 30 else 0)+r.heat*.35),5,85)
        local each=(34+9*math.min(km,5.5))*worth[kind]*(if owner and owner~="Independent" then 1.2 elseif owner then 1.1 else 1)
        each=math.clamp(each,35,100)*(1-math.min(.6,(r.taken[label] or 0)*.025))
        return {label=label,x=p.x,y=p.y,z=p.z,km=km,owner=owner,odds=odds,n=n,pay=math.floor(each*n/10+.5)*10,
            risk=if odds>=45 then "High risk" elseif odds>=25 then "Medium risk" else "Low risk"}
    end
    local function list(w,kind,from,name)
        local r=state(w)
        local b=r.buyers[kind]
        if not b or b.from~=name or w.t>=b.untilTime then
            b={from=name,untilTime=w.t+buyerTime,list=choose(w,r,from,name)}
            r.buyers[kind]=b
        end
        return b.list
    end
    function R.buyers(w,kind)
        local i=R.source(w,kind)
        if not i then return {} end
        local r,rows=state(w),{}
        local n=math.min(most,r.stock[kind])
        for _,label in ipairs(list(w,kind,o.sites[i],o.sites[i].label)) do
            table.insert(rows,quote(w,r,kind,label,o.sites[i],if n>0 then n else most))
        end
        return rows
    end

    -- Driving it yourself --------------------------------------------------
    local function free(w)
        if not o.on(w) then return false,"Runs are switched off in Options > Gameplay." end
        if state(w).active then return false,"Finish the run you're on first." end
        return true
    end
    local function begin(w,kind,b,from,extra)
        local r=state(w)
        local a={kind=kind,n=b.n,to=b.label,pay=b.pay,odds=b.odds,owner=b.owner,from=from.label,x=from.x,y=from.y,z=from.z,stage="collect",
            ambush=roll(r,100)<=b.odds,since=w.t}
        for k,v in pairs(extra or {}) do a[k]=v end
        r.active=a
        return a
    end
    function R.start(w,kind,k)
        local ok,why=free(w)
        if not ok then return nil,why end
        local b=R.buyers(w,kind)[k]
        if not b or state(w).stock[kind]<1 then return nil,"Nothing to sell yet." end
        return begin(w,kind,b,o.sites[R.source(w,kind)])
    end
    function R.loaded(w)
        local r=state(w)
        local a=r.active
        if not a or a.stage~="collect" then return end
        if not a.loan then
            local n=math.min(most,r.stock[a.kind])
            if n<1 then r.active=nil return end
            if n~=a.n then a.pay=math.floor(a.pay/a.n*n/10+.5)*10 a.n=n end
            r.stock[a.kind]-=n
        else r.owed+=loan end
        a.stage="deliver"
        return a
    end
    local function warm(r,n) r.heat=math.min(100,r.heat+n) end
    local function sold(r,to,n) r.taken[to]=math.min(1000,(r.taken[to] or 0)+n) end
    function R.finish(w)
        local r=state(w)
        local a=r.active
        if not a or a.stage~="deliver" then return nil end
        r.active=nil
        sold(r,a.to,a.n) warm(r,8+a.n*.5)
        local back=math.min(r.owed,a.pay)
        r.owed-=back
        local pay=a.pay-back
        w.pending+=pay
        r.done=(tonumber(r.done) or 0)+1
        r.earned=(tonumber(r.earned) or 0)+pay
        return pay,back
    end
    function R.lose(w,why)
        local r=state(w)
        local a=r.active
        if not a then return false end
        r.active=nil
        if a.stage=="deliver" then
            warm(r,5)
            o.say(w,"Run lost","The "..names[a.kind]:lower().." is gone. "..why)
            return true
        end
        return false
    end
    -- What is left of a price once the supplier has taken what he is owed.
    function R.net(w,pay,borrowing)
        return pay-math.min(pay,state(w).owed+(if borrowing then loan else 0))
    end
    -- Backing out before you have the load costs nothing.
    function R.cancel(w)
        local a=state(w).active
        if not a then return false end
        if a.stage=="collect" then
            w.runs.active=nil
            if a.loan then w.runs.creditAt=0 end
            return true
        end
        return R.lose(w,"You dumped it.")
    end

    -- Sending crew -----------------------------------------------------------
    R.busy=function() return false end
    function R.idle(w)
        local r,rows=state(w),{}
        for _,p in ipairs(w.crew or {}) do
            local out=R.busy(p.uid)
            for _,c in ipairs(r.crew) do if c.uid==p.uid then out=true end end
            if not out then table.insert(rows,p) end
        end
        return rows
    end
    function R.crewTerms(b)
        return {pay=math.floor(b.pay*.5/10+.5)*10,odds=math.clamp(math.floor(b.odds*.45),4,45),time=math.floor(240+60*b.km)}
    end
    function R.send(w,kind,k)
        if not o.on(w) then return nil,"Runs are switched off in Options > Gameplay." end
        local r=state(w)
        local b=R.buyers(w,kind)[k]
        if not b or r.stock[kind]<1 then return nil,"Nothing to sell yet." end
        if r.active and r.active.kind==kind and not r.active.loan and r.active.stage=="collect" then return nil,"You're about to collect this load yourself." end
        local p=R.idle(w)[1]
        if not p then return nil,"No recruit is free. Hire one under Crew." end
        local t=R.crewTerms(b)
        local c={uid=p.uid,name=o.name(p),kind=kind,n=b.n,to=b.label,pay=t.pay,odds=t.odds,back=w.t+t.time}
        r.stock[kind]-=b.n
        table.insert(r.crew,c)
        return c
    end
    function R.working(w) return state(w).crew end
    local function returns(w,r)
        for i=#r.crew,1,-1 do
            local c=r.crew[i]
            local here=false
            for _,p in ipairs(w.crew or {}) do if p.uid==c.uid and not R.busy(p.uid) then here=true end end
            -- A manager's load is out as long as the site is still yours.
            if c.site and w.bases[c.site] and works(w,c.site) then here=true end
            if not here then
                table.remove(r.crew,i)
                r.stock[c.kind]+=c.n
            elseif w.t>=c.back then
                table.remove(r.crew,i)
                sold(r,c.to,c.n)
                if roll(r,100)<=c.odds then
                    warm(r,8)
                    r.last={name=c.name,text=names[c.kind].." to "..c.to,lost=true}
                    o.say(w,"Run lost",c.name.." lost the "..names[c.kind]:lower().." on the way to "..c.to..". They got away.")
                else
                    warm(r,5)
                    local back=math.min(r.owed,c.pay)
                    r.owed-=back
                    w.pending+=c.pay-back
                    r.last={name=c.name,text=names[c.kind].." to "..c.to,pay=c.pay-back}
                    o.say(w,"Run complete",c.name.." sold the "..names[c.kind]:lower().." at "..c.to..". $"..(c.pay-back).." goes to BuckMe.")
                end
            end
        end
    end

    -- A manager sells what the store has no room for, and leaves you the rest.
    local function ship(w,r)
        for _,k in ipairs(kinds) do
            local cap=R.cap(w,k)
            if cap==0 or r.stock[k]<cap*shipShare or (r.active and r.active.kind==k and r.active.stage=="collect") then continue end
            for i in ipairs(o.sites) do
                local p=what[i]==k and works(w,i) and boss(w,i)
                if not p then continue end
                local out=false
                for _,c in ipairs(r.crew) do if c.uid==p.uid then out=true end end
                if out then continue end
                local best
                local n=math.min(shipMost,math.floor(r.stock[k]/2))
                for _,label in ipairs(list(w,k,o.sites[R.source(w,k)],o.sites[R.source(w,k)].label)) do
                    local b=quote(w,r,k,label,o.sites[i],n)
                    if not best or b.odds<best.odds then best=b end
                end
                if not best then return end
                local t=R.crewTerms(best)
                r.stock[k]-=n
                table.insert(r.crew,{uid=p.uid,name=o.name(p),kind=k,n=n,to=best.label,pay=t.pay,odds=t.odds,back=w.t+t.time,site=i})
                return
            end
        end
    end

    -- John's supplier ----------------------------------------------------------
    local function nearest(rt)
        local best,d
        for _,p in ipairs(o.places) do
            local n=away(p,rt)
            if n>300 and (not d or n<d) then best,d=p,n end
        end
        return best
    end
    -- He stays put once offered, so his address does not move with you.
    function R.supplier(w,rt)
        local r=state(w)
        if R.product(w) or r.active or w.t<r.creditAt or not rt.x then return nil end
        if not spot[r.lender] then r.lender=nearest(rt).label end
        local p=spot[r.lender]
        local rows={}
        for _,label in ipairs(list(w,"loan",p,p.label)) do table.insert(rows,quote(w,r,"goods",label,p,loanSize)) end
        return {place=p.label,n=loanSize,cost=loan,buyers=rows}
    end
    function R.borrow(w,k,rt)
        local ok,why=free(w)
        if not ok then return nil,why end
        local s=R.supplier(w,rt)
        if not s then return nil,"The supplier has nothing for you yet." end
        local r=state(w)
        r.creditAt=w.t+loanGap
        r.lender,r.buyers.loan=nil,nil
        return begin(w,"goods",s.buyers[k],spot[s.place],{loan=true})
    end

    -- Rival shipments ------------------------------------------------------------
    local function rival(w,r)
        local makers={}
        for i,k in pairs(what) do
            local owner=w.bases[i].owner
            if owner~=o.player and owner~="Vacant" and not w.bases[i].vacantUntil then table.insert(makers,i) end
        end
        table.sort(makers)
        if #makers==0 then return end
        local i=makers[roll(r,#makers)]
        local close={}
        for _,p in ipairs(o.places) do
            local d=away(p,o.sites[i])
            if d>500 and d<6000 and not (w.job and w.job.hunt and w.job.hunt.label==p.label) then table.insert(close,p.label) end
        end
        if #close==0 then return end
        local t={at=close[roll(r,#close)],owner=w.bases[i].owner,kind=what[i],n=8+roll(r,8),ends=w.t+900}
        r.tip=t
        o.say(w,"Shipment",o.groups[t.owner].label.." are handing over "..names[t.kind]:lower().." at "..t.at..". Take it within 15 minutes.")
    end
    function R.take(w)
        local r=state(w)
        local t=r.tip
        if not t or r.active then return nil end
        r.tip,r.tipAt=nil,w.t+1500+roll(r,900)
        local p=spot[t.at]
        local best
        for _,label in ipairs(choose(w,r,p,p.label)) do
            local b=quote(w,r,t.kind,label,p,t.n)
            if not best or (b.km<6 and (best.km>=6 or b.pay>best.pay)) then best=b end
        end
        warm(r,6)
        return begin(w,t.kind,best,p,{stolen=true,stage="deliver"})
    end
    function R.spot(label) return spot[label] end

    function R.tick(w,dt,rt)
        local r=state(w)
        if not o.on(w) then
            -- Hold the clocks, so switching back on does not settle everything at once.
            r.tipAt+=dt r.shipAt+=dt r.creditAt+=if r.creditAt>w.t then dt else 0
            for _,c in ipairs(r.crew) do c.back+=dt end
            r.tip=nil
            return
        end
        for _,k in ipairs(kinds) do
            local n=count(w,k)
            if n==0 then
                if r.stock[k]>0 then
                    r.stock[k]=0
                    o.say(w,"Product lost",names[k].." went with the last site that made it.")
                end
                r.made[k]=0
                if r.active and r.active.kind==k and r.active.stage=="collect" and not r.active.loan then r.active=nil end
                continue
            end
            local cap=R.cap(w,k)
            if r.stock[k]<cap then
                r.made[k]+=dt*R.rate(w,k)/cycle
                local whole=math.floor(r.made[k])
                r.made[k]-=whole
                r.stock[k]=math.min(cap,r.stock[k]+whole)
            end
        end
        r.heat=math.max(0,r.heat-dt/45)
        for label,n in pairs(r.taken) do r.taken[label]=if n>dt/60 then n-dt/60 else nil end
        returns(w,r)
        if r.tip and w.t>=r.tip.ends then
            r.tip,r.tipAt=nil,w.t+1500+roll(r,900)
        elseif not r.tip and not r.active and w.t>=r.tipAt then
            r.tipAt=w.t+1200
            rival(w,r)
        end
        if o.staffed and o.staffed(w) and w.t>=r.shipAt then
            r.shipAt=w.t+(if o.calm and o.calm(w) then shipGap else shipGap/2)
            ship(w,r)
        end
    end
    return R
end
