-- Talking to a wounded gang member. The scene comes from their temperament,
-- the facts come from the campaign, and the same words always work the same way.
local Talk=Talk or require("./talk")
local Known=Known or require("./known")
local Scenes=Scenes or require("./scenestreet")
local most=2 -- questions one person answers in one talk
local openers={
    Betrayed="You promised me a way out last time.",Revenge="Leave my friend's name out of this.",
    ["Survived a hit"]="Same client as last time?",Defector="I don't work for you anymore.",
    Overconfident="Look at us. Other way around this time.",Wary="You keep leaving me alive. Why?",
    Spared="You could've collected on me. I remember.",
}
-- o: S, w, memory, history(uid, write), line(owner), canSpare(t), spared(t)
return function(o)
    local M={}
    local S,w=o.S,o.w
    local talks=0
    local function dollars(n) return "$"..n end
    local function price(t) return if t.recruit then S.recruit.price elseif t.role=="Officer" then 300 else 200 end
    local function pocket(t) return 40+t.uid%5*15 end
    local function context(t)
        local c={fill={price=dollars(price(t)),pocket=dollars(pocket(t)),name=t.name,gang=t.group}}
        local p,owner=t.actor.identity,t.actor.owner
        local function answers(topic)
            return (t.told or 0)<most and (S.knows(w,p,owner,topic,o.history(t.uid) or {}))~=nil
        end
        if t.recruit then
            local grade=S.recruit.grade(t.uid)
            c.fill.odds=S.recruit.odds(w,{met=t.met,grade=grade}).."%"
            c.fill.better=S.recruit.odds(w,{met=t.met,grade=grade,paid=true}).."%"
        end
        function c.has(kind,value)
            if kind=="topic" then
                if value=="any" then return answers("orders") or answers("locate") or answers("successor") end
                if value=="locate" then
                    local i=S.findLead(w,owner,p.uid)
                    c.fill.officer=if i then w.bases[i].head.name else "your boss"
                end
                return answers(value)
            elseif kind=="lead" then return Known.has(w,value)
            elseif kind=="money" then return not t.met and S.spendable(w)>=price(t)
            elseif kind=="mercy" then return o.canSpare(t)==true
            elseif kind=="pocket" then return Known.scene(w,"rob"..t.uid)==nil end
            return false
        end
        return c
    end
    function M.open(t)
        t.role=t.role or "Member"
        t.ctx=context(t)
        for k,v in pairs(Talk.open(t.scene or Scenes[t.trait] or Scenes.Cautious,t.ctx)) do t[k]=v end
        if t.circle then return end
        local tried=o.memory.tactic(t.actor.identity)
        t.remembered=if type(tried)=="number" and tried>=1 and tried<=3 then tried else nil
        talks+=1
        local read=S.rivalRead and S.rivalRead(t.uid)
        t.prompt=read and openers[read.tag] or (if talks%2==0 and o.line then o.line(t.owner) else t.prompt)
    end
    function M.refresh(t) Talk.refresh(t,t.ctx) end
    local function act(t,kind,c,pad)
        local p,owner=t.actor.identity,t.actor.owner
        if kind=="tell" then
            local r=o.history(t.uid,true) or {}
            if not t.noted then t.noted=true o.memory.question(p,t.site) end
            local site,tip,key=S.tell(w,p,owner,c.topic,r)
            t.told=(t.told or 0)+1
            t.ctx.fill.tip=tip
            if key=="memorial" then t.revealed="Funeral marked on map"
            elseif site then
                t.found=site
                t.revealed=if c.topic=="locate" then "Officer marked on map"
                    elseif c.topic=="orders" then "Raid marked on map  /  "..(if pad then "Menu" else w.options and w.options.menuKey or "Menu").." > Map  /  "..o.place(site)
                    else "Vacancy marked on map"
            end
        elseif kind=="pay" then
            if S.spendable(w)<price(t) then return false end
            w.pending-=price(t)
            S.say(w,t.name,"Paid "..dollars(price(t)).." for answers.")
        elseif kind=="rob" then
            if Known.scene(w,"rob"..t.uid) then return false end
            Known.mark(w,"rob"..t.uid,"done")
            w.pending+=pocket(t)
        elseif kind=="join" then
            if c.paid and S.spendable(w)<price(t) then return false end
            local ok,why=o.join(t,c.paid)
            if ok==nil then t.revealed=why return false end
            if c.paid then w.pending-=price(t) end
            t.joined=ok
        elseif kind=="truce" then o.memory.peace(p)
        elseif kind=="trust" then
            p.trust=math.min(5,(p.trust or 1)+1)
            if p.trust==5 then p.trustProgress=nil end
        elseif kind=="credit" then w.pending+=500
        elseif kind=="pact" then S.pact(w,owner)
        elseif kind=="warn" then S.warn(w,owner,p.uid)
        elseif kind=="enemy" then
            p.grudge=math.min(5,(p.grudge or 0)+1)
            S.warn(w,owner,p.uid)
        elseif kind=="favor" then Known.owe(w,p.uid,t.name,150)
        elseif kind=="mercy" then
            if not o.canSpare(t) or not S.spare(w,t.uid) then return false end
            o.spared(t)
        end
        return true
    end
    function M.choose(t,pad)
        local item=t.items[t.row]
        local c=item.choice
        t.revealed=nil
        if c.way then
            if not t.tried then t.tried=true o.memory.tactic(t.actor.identity,c.way) end
            if c.way==t.remembered then
                t.remembered=nil t.skip=c.way t.said=item[1]
                Talk.go(t,t.ctx,"stale")
                return {leads={},choice=c}
            end
        end
        local e=Talk.choose(t,t.ctx,function(kind,choice) return act(t,kind,choice,pad) end)
        if e.act=="join" and not e.refused then
            e.joined=t.joined
            if not t.joined then Talk.go(t,t.ctx,"no") end
        end
        e.site=t.found t.found=nil
        return e
    end
    return M
end
