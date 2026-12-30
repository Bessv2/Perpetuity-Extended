-- Everyday help that the original never had: a route when you take a job, a
-- summary when it is over, live status for the screen and a health check.
local Arrange=Arrange or require("./arrange")
local Theme=Theme or require("./theme")
local won={quiet="Unseen",clean="Nobody else hurt",cold="No wanted stars",fast="Fast finish",solo="Worked alone",
    identify="Identified first",study="Watched first",public="Public finish"}
local lost={quiet="you were seen",clean="someone else got hurt",cold="you had a wanted star",fast="it took over 90 seconds",solo="your bodyguard was there",
    identify="you hit before identifying the target",study="you didn't watch for 5 seconds",public="it didn't happen on the street"}
-- Keys other popular mods open with.
local busy={F3=true,F4=true,F5=true,F6=true,F7=true,F8=true,End=true,Insert=true}
-- The size of a value the way VISE counts it: as JSON text.
local function bytes(v)
    if type(v)=="string" then
        local _,extra=v:gsub('["\\\n\r\t]',"")
        return #v+2+extra
    elseif type(v)~="table" then return #tostring(v) end
    local n=1
    if #v>0 then for _,x in ipairs(v) do n+=bytes(x)+1 end return n end
    for k,x in pairs(v) do n+=#tostring(k)+4+bytes(x) end
    return math.max(2,n)
end
-- Everything in VISE's store for this mod, or nil when it can't be read.
local function size(store)
    local ok,keys=pcall(store.keys)
    if not ok or type(keys)~="table" then return nil end
    local n=2
    for _,k in ipairs(keys) do
        local got,v=pcall(store.get,k)
        if got and v~=nil then n+=#k+4+bytes(v) end
    end
    return n
end
return setmetatable({bytes=bytes,size=size},{__call=function(_,o)
    local E={arrange=Arrange(o.store),theme=Theme,hud={}}
    Theme.apply(E.arrange.theme,E.arrange.accent)
    local active,known,routing,giveUp,creditAt,credit,rejoin
    local cached,cachedAt
    function E.reset()
        active,known,routing,giveUp,creditAt,credit,rejoin=nil,nil,nil,nil,nil,nil,nil
        E.hud={}
    end
    local function clock(s)
        s=math.max(0,math.floor(s))
        return string.format("%d:%02d",math.floor(s/60),s%60)
    end
    local function away(rt,p) return math.sqrt((rt.x-p.x)^2+(rt.y-p.y)^2) end
    -- The route survives a trip to the hospital. The runtime's own state does not.
    function E.died(w) if w.job and w.job.active and w.options.route~=false then rejoin=w.job end end
    local function summary(w,r)
        local parts={"Fee "..o.dollars(r.base).."."}
        local missed={}
        for _,k in ipairs(r.bonuses) do
            if r.flags[k] and w.clean and k=="clean" and w.clean.uid==r.uid then
                table.insert(parts,"Leave without hurting anyone for "..o.dollars(r.reward).." more.")
            elseif r.flags[k] then table.insert(parts,won[k].." +"..o.dollars(r.reward)..".")
            else table.insert(missed,"Missed "..o.dollars(r.reward)..": "..lost[k]..".") end
        end
        for _,s in ipairs(missed) do table.insert(parts,s) end
        o.notify(r.name..(if r.saved then " is safe" else " is done"),table.concat(parts," "),10,nil,o.dollars(r.amount).." at 9 AM")
    end
    local function jobs(w)
        local j=w.job
        if known and active and j~=active then
            local r=w.reply
            if r and r.uid==active.uid and r.base and r.bonuses and w.options.summary~=false then summary(w,r) end
        end
        local now=if j and j.active then j else nil
        if now and now~=active and known and w.options.route~=false then routing,giveUp=now,w.t+8 end
        if rejoin then
            if rejoin==now then
                routing,giveUp=now,w.t+8
                o.notify("Still on the job","The route to "..(if now.hunt then now.hunt.label else now.name).." is set again.",6)
            end
            rejoin=nil
        end
        active,known=now,true
        if routing and (routing~=now or w.t>giveUp) then routing=nil end
        if routing and o.navigate(w,routing) then routing=nil end
    end
    local function status(w,rt)
        local h,opt={},w.options
        local j=w.job
        if j and j.active and j.hunt and opt.searchTips~=false then
            local _,text=o.step(w,rt)
            if text then h.step={title=j.hunt.label,text=text} end
        end
        if w.receipt then
            if w.receipt~=credit then
                if credit~=false and creditAt==nil then creditAt=w.t+8 end
                credit=w.receipt
            end
            if creditAt and w.t<creditAt then
                if opt.receipts~=false then h.credit={amount="+"..o.dollars(w.receipt.amount)} end
            else creditAt=nil end
        else credit=nil end
        local claim,war=w.claim,w.war
        if opt.alerts~=false and claim then
            local p=o.sites[claim.site]
            local left=math.max(0,math.ceil(o.exitRange-away(rt,p)))
            h.takeover={kind="Takeover",title="Takeover",text=p.label.."   /   "..left.." m to clear"}
        elseif opt.alerts~=false and war then
            local p=o.sites[war.site]
            if w.bases[war.site].owner==o.player or away(rt,p)<600 then
                h.takeover={kind="War",title="Turf war",text=p.label,time=clock(war.ends-w.t)}
            end
        end
        -- A long fight needs to show it is working. Everyone else stays a mystery.
        local who,name,role=nil,nil,nil
        if j and j.active and j.hunt and j.hunt.found then who,name,role=o.lead(w),j.name,if j.hunt.twist then "Protect him" else "Contract target"
        elseif rt.focus then who,name,role=rt.focus,j and j.name,"Contract target" end
        if not who then
            for _,a in ipairs(rt.actors or {}) do
                if a.role=="head" and a.h and not a.killed and not a.down and a.identity then who,name,role=a.h,a.identity.name,"Boss" break end
            end
        end
        if who and name and o.exists(who) and not o.dead(who) then
            local hp,max=o.call("ENTITY::GET_ENTITY_HEALTH","h->i32",who),o.call("PED::GET_PED_MAX_HEALTH","h->i32",who)
            if type(hp)=="number" and type(max)=="number" and max>0 and hp<max and hp>0 then h.boss={name=name,role=role,health=hp/max} end
        end
        return h
    end
    function E.tick(w,rt,ui)
        if credit==nil and not known then credit=if w.receipt then w.receipt else false end
        jobs(w)
        E.hud=if ui.open or ui.talk or not rt.x then {} else status(w,rt)
    end
    function E.view(v) for k,x in pairs(E.hud) do v[k]=x end end
    function E.forget() cached=nil end
    -- What VISE says about itself, once every few seconds at most.
    function E.checks(c)
        local rows={}
        local function add(id,name,value,good,about) table.insert(rows,{id=id,name=name,value=value,good=good,about=about}) end
        local version=o.version()
        version=type(version)=="table" and type(version.version)=="string" and version.version or nil
        local a,b=nil,nil
        if version then a,b=version:match("(%d+)%.(%d+)") end
        local fresh=a and (tonumber(a)>0 or tonumber(b)>=9 and not version:find("^0%.9%.[0-6]%f[%D]"))
        add("vise","VISE",version or "Unknown",if version then not not fresh else nil,
            if version and not fresh then "Extended needs VISE 0.9.7 or newer. Update VISE, then start the game again."
            elseif version then "This version works. PlayStation controllers may need 1.2.0 or newer." else "This VISE doesn't say which version it is. Extended needs 0.9.7 or newer.")
        local stuck=c.stuck
        local packed=c.used~=nil and c.used>900000
        add("storage","Campaign storage",if stuck then "Can't save" else "Ready",not stuck,
            if stuck and packed then "All the space VISE allows is in use. Extended is forgetting passers-by it saw long ago and tries again every few seconds." elseif stuck then "VISE refused the last save. Run setup, or set max_storage_bytes = 1048576 in vise.ini, then start the game again." else "VISE has room for your campaign, and the last save worked.")
        if c.used then
            local kb=math.ceil(c.used/1024)
            add("space","Saved data",string.format("%d KB of 1,024 KB",kb):gsub("^(%d)(%d%d%d) ","%1,%2 "),not packed,
                if packed then "Nearly full. Extended forgets passers-by it saw long ago to keep your campaigns safe. Rivals, crew and targets stay."
                else "Everything Extended remembers, for all campaigns together. Each keeps up to 2,500 people and forgets passers-by first.")
        end
        if c.addons then add("addons","Jobs from other mods",c.addons.value,c.addons.good,c.addons.about) end
        add("original","Original Perpetuity",if c.original then "Also on" else "Off",not c.original,
            if c.original then "Only one of the two can run your contracts. Turn the original off in your mod manager." else "Only one of the two can run. Extended is the one running.")
        add("overhaul","Real Florida Overhaul",if c.overhaul then "On" else "Not running",true,
            if c.overhaul then "Contracts, texts and markers use its place and app names. If GTA lists such as a drinks menu won't open, run setup and choose 3. It raises the text limits in vise.ini."
            else "Extended uses GTA's own place names. It switches by itself if you add the overhaul.")
        add("key","Menu hotkey",c.key,not busy[c.key],
            if busy[c.key] then "Other popular mods use "..c.key.." too, so one press may open both. Pick another key in Options > Controls." else "Few other mods use this key. Change it in Options > Controls.")
        add("pad","Controller shortcut",c.padText,c.pad~="Down",
            if c.pad=="Down" then "Driver's HUD uses this shortcut too. Pick another in Options > Controls." else "Clear of Driver's HUD and most trainers. They use D-pad Down, LB or RB.")
        local stats=o.stats()
        local list=type(stats)=="table" and type(stats.scripts)=="table" and stats.scripts or {}
        local names,mine={},nil
        for _,s in ipairs(list) do
            local n=tostring(s.name):gsub("%.luau$",""):match("[^/\\]+$") or "?"
            if n=="PerpetuityExtended" then mine=tonumber(s.max_ms) else table.insert(names,n) end
        end
        table.sort(names)
        local shown=table.concat(names,", ",1,math.min(12,#names))
        add("others","Other VISE scripts",tostring(#names),true,if #names==0 then "No other scripts are listed." else "Running besides Extended. "..shown..(if #names>12 then " and "..(#names-12).." more." else "."))
        if mine then
            local slow=mine>=250
            add("pause","Longest pause",if mine>=1000 then string.format("%.2f s",mine/1000) else math.floor(mine+.5).." ms",not slow,
                if slow then "The longest single hold-up since it started. vise.log names the game call that was slow." else "The longest single hold-up since it started.")
        end
        return rows
    end
    -- One look at everything saved, only while the Compatibility page is open.
    local usedAt,used
    function E.used(store,now)
        if not usedAt or now-usedAt>=30 then usedAt,used=now,size(store) end
        return used
    end
    return E
end})
