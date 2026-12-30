-- John Dog's app: a tile on GTA's home screen and the page it opens. The same
-- page opens from the map. It draws over the phone, and GTA keeps moving its
-- own selection underneath, so the page never uses a direction. A press that
-- moves the selection off this tile closes the page.
local Incognito=Incognito or require("./incognito")
local Moods=Moods or require("./johnmoods")
local Say=SmallTalk or require("./smalltalk")
local again=5 -- seconds before trying VISE again
local settle=.6 -- a press that closed the page can still reach the tile
return function(vise,log,o)
    local A={}
    local id,key,dead,tryAt,quiet,dotted,read
    local paint -- his icon, while it is being made
    local function phone(name,...)
        local r=table.pack(pcall(function(...) return vise.gameui.phone[name](...) end,...))
        if r[1] then return table.unpack(r,2,r.n) end
        return nil,"missing"
    end
    local function wanted(w) return w.options.texts~=false and o.enabled(w,"contracts") end
    local function tile(w)
        if id or dead or (tryAt and w.t<tryAt and tryAt-w.t<=again) then return end
        local why
        if not key then
            paint=paint or Incognito.painter(128,22,Moods.app)
            local picture=paint()
            if not picture then return end
            local ok,a,b=pcall(function() return vise.gameui.picture_rgba("perpetuity_john_app",128,128,picture) end)
            if ok and a then key,paint=a,nil else why=if ok then b else "missing" end
        end
        if key then
            local n
            n,why=phone("app_add","perpetuity_john_dog",o.name,key)
            if type(n)=="number" and n>0 then id,dotted=n,nil return end
        end
        if why=="unavailable" then tryAt=w.t+again return end
        dead,paint=true,nil
        log("John Dog's phone app is unavailable. His texts and the menu still work. "..tostring(why))
    end
    local function waiting(w) return w.job and not w.job.active and w.job.uid or nil end
    function A.open(w,ui,from)
        ui.app={from=from,fresh=true} read=waiting(w)
        if from=="phone" then phone("overlay_set",id,true,o.name) end
    end
    function A.close(w,ui)
        if not ui.app then return end
        if ui.app.from=="phone" and id then phone("overlay_set",id,false) end
        ui.app,quiet=nil,w.t+settle
    end
    function A.valid(ui)
        if ui.app.from~="phone" then return true end
        if phone("is_open")~=true then return false end
        local s=phone("screen_state")
        if type(s)~="table" then return true end
        return not (s.focused_app_kind=="stock_app" or (s.focused_app_kind=="vise_app" and s.focused_app_id~=id))
    end
    function A.tick(w,rt,ui)
        if not wanted(w) then
            local keep=ui and ui.app and ui.app.from=="map" and o.enabled(w,"contracts")
            A.off(w,if keep then nil else ui)
            return
        end
        tile(w)
        if not id then return end
        local pressed=false
        for _=1,8 do
            local n,why=phone("app_poll",id)
            if why=="not_found" then id=nil return end
            if n~=id then break end
            pressed=true
        end
        if quiet and (w.t>=quiet or quiet-w.t>settle) then quiet=nil end
        if pressed and ui and not (ui.app or ui.open or ui.talk or ui.busy or quiet) then A.open(w,ui,"phone") end
        if ui and ui.app then read=waiting(w) end
        local dot=waiting(w)~=nil and read~=waiting(w)
        if dot~=dotted then dotted=dot phone("app_dot",id,dot) end
    end
    -- Two short pages. The phone keeps the directions, so three buttons do it all.
    local function actions(w,p)
        local j=w.job
        if not j then return {{button="A",id="work",label="Any work?"}} end
        if not j.active then return {{button="A",id="take",label="Take the job"},{button="X",id="pass",label="Not now"},{button="Y",id="who",label="Who is it?"}} end
        if p and p.more then
            local list={{button="A",id="where",label="What now?"}}
            if j.hunt and not j.hunt.found and o.retry and o.near and o.near() then table.insert(list,{button="X",id="lost",label="I can't find them"}) end
            if o.drop then table.insert(list,{button="Y",id="drop",label=if p.sure then "Yes, drop the job" else "Drop the job"}) end
            return list
        end
        local list={{button="A",id="gps",label="Set GPS"}}
        if j.hunt and o.luring and o.luring() then table.insert(list,{button="X",id="lure",label="Get them alone"}) end
        table.insert(list,{button="Y",id="more",label="More"})
        return list
    end
    local function who(j)
        if j.added then return j.added.letter end
        local p,n=o.about and o.about(j),j.hunt and j.hunt.guards or 0
        return (if p then p.life.." "..p.lie.." " else "")..(if n<1 then "No guards that I know of." else "Count on "..n..(if n==1 then " guard." else " guards."))
    end
    local function where(j) return j.hunt and not j.hunt.found and o.where and o.where(j) or nil end
    function A.view(ui,w,rt)
        local j,p=w.job,ui.app
        -- What the buttons on screen are about. A press only counts for that.
        if p.job~=j then p.said=if p.closing then p.said else nil p.job=j p.more,p.sure=nil,nil end
        p.closing=nil
        local v={name=o.name,from=p.from,actions=actions(w,p),said=p.said~=nil}
        local a,b,c,d=phone("screen_rect")
        v.rect=if type(a)=="number" and type(b)=="number" and type(c)=="number" and type(d)=="number" and c>.02 and d>.05 then {a,b,c,d} else {.775,.445,.175,.485}
        if not j then
            v.status="Between jobs"
            v.title=if w.jobs and w.jobs>0 then w.jobs..(if w.jobs==1 then " job done" else " jobs done") else "No job yet"
            v.text=p.said or "He writes when he has a name for you."
        else
            local open=0
            for _,k in ipairs(j.bonuses) do if j.flags[k] then open+=1 end end
            v.status=if not j.active then "Job waiting" elseif j.hunt and j.hunt.twist then "He is in danger" elseif j.hunt and j.hunt.found then "Target found" else "On the job"
            v.waiting=not j.active
            v.title,v.pay=j.name,o.steps.dollars(j.fee)
            v.place=j.hunt and j.hunt.label
            v.client=j.added and "For "..j.added.client
            v.extra=if open>0 then "Up to "..o.steps.dollars(open*j.reward).." more in bonuses" else "No bonuses left"
            local _,text=o.steps.step(w,rt)
            v.text=p.said or (if j.active then text else o.about and o.about(j) and o.about(j).lie) or "He texted you the details."
        end
        return v
    end
    function A.say(ui,text) if ui.app then ui.app.said=text end end
    -- What the runtime has to do next: {gps=job}, {taken=true}, {dropped=true} or {}.
    function A.press(w,rt,ui,button)
        local p,j=ui.app,w.job
        if p.job~=j then return nil end
        for _,a in ipairs(actions(w,p)) do
            if a.button==button then
                if a.id=="gps" then return {gps=j}
                elseif a.id=="who" then p.said=who(j)
                elseif a.id=="more" then p.more,p.sure,p.said=true,nil,nil
                elseif a.id=="where" then
                    local _,s=o.steps.step(w,rt)
                    p.said,p.more,p.sure=(s or "").." "..(where(j) or ""),nil,nil
                elseif a.id=="lost" then
                    local ok,why=true,nil
                    if o.there and o.there() then why=Say.there else ok,why=o.retry() end
                    p.said,p.more,p.sure=if why and (not ok or why==Say.there) then why else Say.look,nil,nil
                elseif a.id=="drop" then
                    if not p.sure then p.sure,p.said=true,Say.drop return {} end
                    if not o.drop(j) then return nil end
                    p.said,p.closing=Say.dropped,true
                    return {dropped=true}
                elseif a.id=="work" then p.said=o.work()
                elseif a.id=="lure" then
                    p.said=if o.lure() then "I'll say I have news. Somewhere quiet, two minutes. One guard at most." else "Not now. Too many eyes on them. Try again shortly."
                elseif a.id=="take" then
                    if not o.answer(j,true) then return nil end
                    p.said=nil
                    return {taken=true}
                elseif a.id=="pass" then
                    if not o.answer(j,false) then return nil end
                    p.said,p.closing=o.passed(j.uid),true
                end
                return {}
            end
        end
        return nil
    end
    -- Another campaign is loading. Keep the tile.
    function A.reset(ui)
        if ui and ui.app then
            if ui.app.from=="phone" and id then phone("overlay_set",id,false) end
            ui.app=nil
        end
        quiet,read,tryAt=nil,nil,nil
    end
    function A.off(w,ui)
        A.reset(ui)
        if id then phone("app_remove",id) id,dotted=nil,nil end
    end
    return A
end
