-- What John and the player say to each other by text. This file decides the
-- words and the moment. phone.luau sends them. Nothing here touches the game.
local T=SmallTalk or require("./smalltalk")
local gaps={remind=120,pay=20,tip=240,chat=480} -- seconds since the last text
local calm={remind=300,pay=60,tip=900,chat=1800} -- unless quick mode is on
local waitFor,stallFor=360,900 -- before he asks about a letter, or about a job
local function fill(s,v) return (s:gsub("{(%a+)}",v)) end
local function turn(list,n) return list[n%#list+1] end
local function whole(n) return type(n)=="number" and n>=0 and n<2^31 and n%1==0 end
return function(o)
    local C={}
    -- Anything he isn't told about, he keeps quiet about.
    o.about=o.about or function() end
    o.wars=o.wars or function() return false end
    o.quiet=o.quiet or function() return false end
    local at,told,nudged,receipt,asked,looked
    function C.reset() at,told,nudged,receipt,asked,looked=nil,{},{},nil,{},nil end
    C.reset()
    -- Three numbers in the save: which chat is next, which phrase, which payday.
    local function saved(w)
        local s=w.chat
        if type(s)~="table" then s={} w.chat=s end
        for _,k in ipairs({"next","turn","pay"}) do if not whole(s[k]) then s[k]=0 end end
        return s
    end
    local function say(w,list)
        local s=saved(w)
        s.turn+=1
        return turn(list,s.turn)
    end
    local function now(w) return w.lastCalendar or w.world or 0 end
    function C.touch(w) at=w.t end
    -- A finished answer: his words, his picture, and what you can say next.
    local function node(text,mood,asks) return {say=if type(text)=="table" then text else {text},mood=mood,asks=asks} end
    -- A letter as texts. Whole sentences, as few texts as they fit in.
    function C.letter(p)
        local out={}
        for i=1,3 do
            for part in ((p and p[i] or ""):gsub("%s+"," ").." "):gmatch("(.-[%.%?!]['\"]?)%s") do
                local s=part:gsub("^%s+","")
                if #out>0 and #out[#out]+1+#s<=235 then out[#out]..=" "..s else table.insert(out,s) end
            end
        end
        return out
    end
    local function branch(list,from)
        local out={}
        for i=from,#list do
            local b=list[i]
            table.insert(out,{label=b[1],run=function() return node(b[2],nil,if b[3] then branch(b,3) else nil) end})
        end
        return out
    end

    -- Small talk ---------------------------------------------------------------
    local fits={
        night=function(w,h) return h>=22 or h<5 end,
        morning=function(w,h) return h>=5 and h<10 end,
        evening=function(w,h) return h>=18 and h<22 end,
        sites=function(w) return o.land and o.land(w)>0 end,
        crew=function(w) return type(w.crew)=="table" and #w.crew>0 end,
        rich=function(w) return (w.banked or 0)>=50000 end,
        veteran=function(w) return (w.jobs or 0)>=8 end,
    }
    -- Every chat comes up once before any comes back. Seven is no divisor.
    local function chat(w)
        local s,h=saved(w),math.floor(now(w)/3600)%24
        for _=1,#T.chats do
            s.next=(s.next+7)%#T.chats
            local c=T.chats[s.next+1]
            if not c.when or fits[c.when](w,h) then return c end
        end
    end
    local function hello(w)
        for i=#asked,1,-1 do if w.t-asked[i]>600 or asked[i]>w.t then table.remove(asked,i) end end
        if #asked>=3 then return node(say(w,T.enough),"later") end
        table.insert(asked,w.t)
        local c=chat(w)
        return node({say(w,T.since),c[1]},nil,branch(c,2))
    end

    -- Tips ---------------------------------------------------------------------
    local function mark(w,site)
        return {{label="Set my GPS",run=function() return node(if o.gps and o.gps(site) then say(w,T.gps) else T.nogps,"go") end},
            {label="Thanks, John",run=function() return node(say(w,T.thanks)) end}}
    end
    local function thanks(w) return {{label="Thanks, John",run=function() return node(say(w,T.thanks)) end}} end
    local function site(i) return o.sites and o.sites[i] end
    -- What is true at this moment, most urgent first. rare: he keeps every
    -- other one to himself unless you ask.
    local function rumors(w,rt)
        local list={}
        local function add(kind,key,values,i,rare)
            table.insert(list,{kind=kind,key=kind.."/"..key,values=values,site=i,rare=rare})
        end
        local p=w.plan
        if p and o.wars(w) and site(p.site) and o.groups[p.attacker] then
            local time,wait=o.raidTime(w),o.raidWait(w):gsub(" from now$","")
            if time~="Pending" and wait~="" and wait~="Now" then
                local mine=w.bases[p.site].owner==o.player
                add(if mine then "raid" else "plan",p.site.."/"..math.floor(p.at),{family=o.groups[p.attacker].label,place=site(p.site).label,time=time,wait=wait},p.site,not mine)
            end
        end
        local r=o.runs and o.runs(w)
        if r then
            if r.heat(w)=="high" then add("heat","high",{}) else told["heat/high"]=nil end
            for _,x in ipairs(r.lines(w)) do
                if x.place and x.cap>0 and x.have>=x.cap*.9 then add("stock",x.kind,{what=x.name:lower(),place=x.place})
                elseif x.have<x.cap*.5 then told["stock/"..x.kind]=nil end
            end
            if (w.jobs or 0)>0 then
                local s=r.supplier(w,rt)
                if s then add("supplier",s.place,{place=s.place}) end
            end
        end
        local war=w.war
        if war and o.wars(w) and site(war.site) and o.groups[war.attacker] and w.bases[war.site].owner~=o.player then
            add("war",war.site.."/"..tostring(war.uid),{family=o.groups[war.attacker].label,place=site(war.site).label},war.site,true)
        end
        local best,near
        for i,b in ipairs(w.bases or {}) do
            local s=site(i)
            if s and not s.retired and b.head and b.head.due and not b.vacantUntil and b.owner~=o.player and o.groups[b.owner] and b.owner~="Vacant" then
                local d=if rt.x and rt.y and s.x and s.y then (s.x-rt.x)^2+(s.y-rt.y)^2 else i
                if not near or d<near then best,near=i,d end
            end
        end
        if best then add("empty",best.."/"..tostring(w.bases[best].head.uid),{family=o.groups[w.bases[best].owner].label,place=site(best).label},best,true) end
        return list
    end
    local function shares(key)
        local n=0
        for i=1,#key do n=(n*31+string.byte(key,i))%997 end
        return n%2==0
    end
    local function tell(w,x)
        told[x.key]=true
        return node(fill(say(w,T.tips[x.kind]),x.values),"hush",if x.site then mark(w,x.site) else thanks(w))
    end
    local function news(w,rt)
        local list=rumors(w,rt)
        if #list==0 then return node(say(w,T.nothing),"peek") end
        -- Ask again and you hear the next thing, then it starts over.
        for _,x in ipairs(list) do if not told[x.key] then return tell(w,x) end end
        for _,x in ipairs(list) do told[x.key]=nil end
        return tell(w,list[1])
    end

    -- Money --------------------------------------------------------------------
    local function pay(w)
        if (w.pending or 0)<=0 then return node(say(w,T.broke),"later") end
        return node(fill(say(w,T.payday),{money=o.steps.dollars(w.pending)}),"paid")
    end
    -- One text for each payday: before it on even days, after it on odd ones.
    local function money(w)
        local s,r=saved(w),w.receipt
        local before=receipt
        receipt=r and r.at or 0
        if not w.payAt then return end
        -- Once the money is in, payAt is the next payday already.
        local landed=before~=nil and receipt~=before and r~=nil
        local day=math.floor(w.payAt/86400)-(if landed then 1 else 0)
        if s.pay==day or (day%2==1)~=landed then return end
        local left=w.payAt-now(w)
        local text
        if landed then text=fill(say(w,T.landed),{money=o.steps.dollars(r.amount)})
        elseif left>0 and left<=3600 and not w.transfer and (w.pending or 0)>0 then text=fill(say(w,T.coming),{money=o.steps.dollars(w.pending)}) end
        if not text then return end
        s.pay=day
        return node(text,"paid",branch(T.payAnswers,1))
    end

    -- The job ------------------------------------------------------------------
    local numbers={"one guard","two guards","three guards","four guards","five guards","six guards"}
    local function who(j)
        local p=o.about(j)
        local n=j.hunt.guards or 0
        return node(p.life.." "..(if n<1 then "No guards that I know of." else "Count on "..(numbers[n] or n.." guards").."."),"letter")
    end
    -- What to do next, and where to look while the target is still out there.
    function C.next(w,rt,j)
        local id,s=o.steps.step(w,rt)
        local where=(id=="go" or id=="find") and o.where and o.where(j)
        return node({s,where or nil},"go")
    end
    local function lost(j)
        return node(if o.there and o.there() then {T.there,o.where and o.where(j) or nil} else (function()
            local ok,why=o.retry()
            return if ok then T.look else why or T.look
        end)(),"peek")
    end
    local function drop(j)
        return node(T.drop,"later",{
            {label="Yes, drop it",run=function() if o.drop(j) then return node({},"closed") end return node(T.kept) end},
            {label="No, I'm on it",run=function() return node(T.kept) end}})
    end
    -- What you can always say. short: under another conversation, or when the
    -- conversation is nearly full.
    function C.standing(w,rt,stage,j,short)
        local list={}
        local function add(label,run,id) table.insert(list,{label=label,run=run,id=id}) end
        if stage=="offer" then
            add("I'll do it",nil,"yes")
            if not short then
                if o.about(j) then add("Who are they?",function() return who(j) end) end
                if #j.bonuses>0 then add("What pays extra?",function() return node(o.steps.extras(j),"paid") end) end
            end
            add("Not now",nil,"no")
        elseif stage=="active" then
            add("What now?",function(w2,rt2) return C.next(w2,rt2,j) end)
            if short then return list end
            if #j.bonuses>0 then add("What pays extra?",function() return node(o.steps.extras(j),"paid") end) end
            if o.luring and o.luring() then
                add("Get them alone",function()
                    if o.lure() then return node("I'll tell them I've got something they'll want to see. Somewhere quiet, two minutes. One guard at most.","hush") end
                    return node("Not now. There are too many people around. Give it a few minutes and ask me again.","later")
                end)
            end
            if o.retry and not j.hunt.found and o.near and o.near() then add("I can't find them",function() return lost(j) end) end
            if o.drop then add("I can't do this one",function() return drop(j) end) end
        else
            add("Any work?",function() return node(o.work(),"peek") end)
            if short then return list end
            if (w.pending or 0)>0 then add("When do I get paid?",pay) end
            add("Heard anything?",news)
            add("How are you, John?",hello)
            if o.prospect and o.prospect(w) then add("Anyone for my crew?",function(w2)
                local q,_,odds=o.prospect(w2)
                return if q then C.prospect(w2,q,odds) else node(say(w2,T.prospectNone))
            end) end
        end
        return list
    end
    -- since: the last deposit when the job ended. He may hear of it after payday.
    local function paid(w,r,since)
        local x=w.receipt
        if since and x and x.at~=since and (w.pending or 0)<r.amount then return "Job done. "..o.steps.dollars(r.amount).." is in BuckMe already." end
        return o.steps.paid(r)
    end
    function C.taken(w,step,j) return node({say(w,T.taken).." "..step,j and o.where and o.where(j) or nil},"go") end
    -- The second letter of a job, once the player has told him.
    local function closing(n,r)
        n.story=if o.letter and r.chapter and not r.added then C.letter(o.letter(r.chapter*2,if r.saved then "saved" else nil)) else nil
        return n
    end
    -- The kill is settled already. This only tells him.
    function C.report(_,r,pending,since)
        local kind=o.lines.kind(r,pending)
        local t=o.twist and (r.saved or r.late) and o.twist(r)
        if t and r.saved then
            return {{label="He's safe",run=function(w) return closing(node({paid(w,r,since),t.saved},"paid"),r) end}}
        elseif t then
            return {{label="It's done",run=function(w) return closing(node({paid(w,r,since),t.late},"paid"),r) end}}
        end
        local list={{label="It's done",run=function(w) return closing(node({paid(w,r,since),o.lines.john(r,pending)},"paid"),r) end}}
        local second=kind and T.report[kind]
        if second then table.insert(list,{label=second[1],run=function(w) return closing(node({second[2],paid(w,r,since)},"paid"),r) end}) end
        return list
    end
    -- He got it wrong, and says so while there is still time.
    function C.twist(j) local t=o.twist and o.twist(j) return t and node(t.tell,"hush") or nil end
    function C.asking(w) return node(say(w,T.asking),"later") end
    function C.heard(w,r,since) 
        local t=o.twist and (r.saved or r.late) and o.twist(r)
        return node({say(w,T.heard),paid(w,r,since),t and (if r.saved then t.saved else t.late) or nil},"paid")
    end
    function C.letGo(paid) return branch(if paid then T.sold else T.spared,1) end
    function C.bye(w) return node(say(w,T.bye),"later") end

    -- Gang news --------------------------------------------------------------
    local function clock(s)
        if s<90 then return math.max(5,math.floor(s/5+.5)*5).." seconds" end
        return math.floor(s/60+.5).." minutes"
    end
    -- A fight that has just begun. The second result says it is one of yours.
    function C.war(w)
        local a=w.war
        if not a or not site(a.site) or not o.groups[a.attacker] then return end
        local mine=w.bases[a.site].owner==o.player
        told["war/"..a.site.."/"..tostring(a.uid)]=true
        return node(fill(say(w,if mine then T.attack else T.tips.war),{family=o.groups[a.attacker].label,place=site(a.site).label,
            time=clock((a.ends or w.t)-w.t)}),"hush",mark(w,a.site)),mine
    end
    -- Somebody who could join. The button asks them, and the odds are yours.
    function C.prospect(w,q,odds)
        told["prospect/"..q.uid]=true
        local name={name=q.name}
        return node({fill(say(w,T.prospect),name),(T.good[q.trait] or T.good.Cautious).." With your name the way it is, I'd say "..odds.."%."},"peek",{
            {label="Ask them",run=function(w2)
                local ok,why=o.recruit(w2,q.uid,true)
                if ok==nil then return node(why) end
                return node(fill(say(w2,if ok then T.prospectYes else T.prospectNo),name),if ok then "paid" else "later")
            end},
            {label="Not this one",run=function(w2) o.recruit(w2,q.uid,false) return node("Fair enough. I had my doubts about the haircut.") end}})
    end
    function C.radio(w,news) return node(fill(say(w,T.radio),{news=news}),"hush",thanks(w)) end

    -- Does he write first? -----------------------------------------------------
    -- since: when this letter or job began. quiet: something else has you busy.
    function C.start(w,rt,stage,j,since,quiet)
        if looked and w.t>=looked and w.t<looked+1 then return end
        looked=w.t
        if not at or at>w.t then at=w.t end
        local mode,gone=w.options.chat or "all",w.t-at
        local gaps=if w.options.quick==false then calm else gaps
        local cash=if mode~="jobs" and gone>=gaps.pay and not quiet() then money(w) else nil
        if cash then return cash end
        if j and j.hunt and j.hunt.found or gone<gaps.remind then return end
        local due=if stage=="offer" then waitFor elseif stage=="active" then stallFor else nil
        if due and since and w.t-since>=due and nudged[stage]~=j.uid then
            if quiet() then return end
            nudged[stage]=j.uid
            return node(fill(say(w,if stage=="offer" then T.waiting else T.stalled),{name=j.name}),"later",if stage=="active" then branch(T.stalledAnswers,1) else nil)
        end
        if mode~="jobs" and stage~="offer" and o.prospect then
            local q,_,odds=o.prospect(w)
            if q and not told["prospect/"..q.uid] and not quiet() then return C.prospect(w,q,odds) end
        end
        if mode=="jobs" or gone<gaps.tip then return end
        if quiet() then return end
        for _,x in ipairs(rumors(w,rt)) do
            if told[x.key] then continue end
            if x.rare and not shares(x.key) then told[x.key]=true continue end
            return tell(w,x)
        end
        if mode=="all" and gone>=gaps.chat+(saved(w).next*97)%360 then
            local c=chat(w)
            return node(c[1],nil,branch(c,2))
        end
    end
    return C
end
