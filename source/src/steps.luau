-- One plain sentence for whatever a landmark job needs next. John's letters
-- tell the story and hold the only directions. Nothing here repeats them.
return function(vise,log,show)
    local G={}
    local margin=60 -- metres outside the circle before "Find" goes back to "Go to"
    local life=10 -- seconds on GTA's objective line
    local retryEvery,retryFor=2,30 -- while a story objective holds the line
    local phrases={quiet="stay unseen",clean="harm nobody else",cold="get no wanted stars",
        fast="finish within 90 seconds of contact",solo="no bodyguard"}
    local area,inside=nil,false
    local lost,behind=nil,false
    local active,done,opened
    local key,pending,tryAt,giveUp
    local line,words,ends
    local broken=false
    local function dollars(n)
        return "$"..tostring(math.floor(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    end
    G.dollars=dollars
    local function people(n) return if n==1 then "the last man" else "the "..n.." men" end
    function G.paid(r)
        if r.saved then return r.name.." is safe. Get clear. "..dollars(r.amount).." arrives in BuckMe at 9 AM." end
        return "Job done. Get clear. "..dollars(r.amount).." arrives in BuckMe at 9 AM."
    end
    local function near(h,rt)
        if area~=h then area,inside=h,false end
        if not rt.x or not rt.y then inside=false return false end
        local r=h.radius+(if inside then margin else 0)
        inside=(rt.x-h.x)^2+(rt.y-h.y)^2<=r^2
        return inside
    end
    -- Found, but left behind: you died, loaded a save or drove off.
    local function away(h,rt)
        if lost~=h then lost,behind=h,false end
        if not rt.x or not rt.y then return false end
        local d=(rt.x-(h.lastX or h.x))^2+(rt.y-(h.lastY or h.y))^2
        behind=d>(h.radius+(if behind then margin else 135))^2
        return behind
    end
    local function open(j,k)
        return j.flags[k] and table.find(j.bonuses,k)~=nil
    end
    -- What still pays extra on this job, in one or two sentences.
    function G.extras(j)
        local left={}
        for _,k in ipairs(j.bonuses) do
            if j.flags[k] and not (k=="study" and j.scouted) and not (k=="identify" and j.hunt and j.hunt.found) then
                table.insert(left,if k=="study" then "watch the target unseen for 5 seconds from 18 to 85 m away" elseif k=="identify" then "find the target before you strike" else phrases[k])
            end
        end
        if #left==0 then return "Nothing extra is left on this one. Just the job." end
        local s=table.concat(left,", and ")
        return s:sub(1,1):upper()..s:sub(2)..". "..dollars(j.reward)..(if #left>1 then " for each." else ".")
    end
    function G.step(w,rt)
        local j=w.job
        local h=j and j.hunt
        if not h then return end
        if not j.active then
            return "offer","Kill "..j.name.." for "..dollars(j.fee)..". Take the job to start."
        end
        if h.found and h.twist then
            if away(h,rt) then return "back","Go back to "..h.label..". "..j.name.." is still in danger." end
            local n=rt.captors or h.guards or 0
            if n<1 then return "protect","Get to "..j.name.." and make sure he is safe." end
            return "protect","Protect "..j.name..". Stop "..people(n).." around him."
        end
        if h.found then
            if away(h,rt) then return "back","Go back to "..h.label.." and kill "..j.name.."." end
            if open(j,"study") and not j.scouted then
                return "study","Watch "..j.name.." unseen for 5 seconds from 18 to 85 m away, or make the kill now."
            end
            local f=rt.follow
            if f then
                if f.lost then return "followlost","Catch up with "..j.name..", or forget following and make the kill." end
                return "follow"..f.left,"Optional: follow "..j.name.." to "..(if f.left==1 then "one more stop" else f.left.." stops").." without being warned off. Or make the kill now."
            end
            local left={}
            for _,k in ipairs(j.bonuses) do
                if phrases[k] and j.flags[k] then table.insert(left,phrases[k]) end
            end
            return "kill","Kill "..j.name.."."..(if #left>0 then " Bonus: "..table.concat(left,", ").."." else "")
        end
        -- Identifying the target settles this bonus. Mention it on the way in.
        local alone=if rt.guard and open(j,"solo") then " Bonus: "..phrases.solo.."." else ""
        if not near(h,rt) then return "go","Go to "..h.label.." and search the area."..alone end
        if w.options.names==1 then
            return "find","Find "..j.name..". Look from within 25 m."..alone
        end
        return "find","Find "..j.name..". Look from within 25 m or use binoculars."..alone
    end
    function G.card(w,rt,ui)
        if w.options.searchTips==false then return end
        local id,text=G.step(w,rt)
        if not id then return end
        -- Retry spawn explains itself in the same spot.
        if w.job.active and ((ui.retryJob==w.job and ui.retryUntil>w.t) or (ui.pane=="actions" and ui.choice==1)) then return end
        if id=="go" or id=="find" or id=="back" then text..=" The letter ends with directions." end
        if (id=="kill" or id:sub(1,6)=="follow") and w.job.hunt.found and rt.talkable then text..=" Walk up and talk first if you want to hear them out." end
        local j=w.job
        local many=j.hunt.guards or 0
        local safe=j.hunt.twist~=nil
        local goal=(if safe then "Protect " else "Kill ")..j.name
        return {title="What to do",body=text,strip={
            {if id=="offer" then "Take the job" else "Job taken",if id=="offer" then "You are here" else dollars(j.fee).." agreed"},
            {"Search the area",j.hunt.label},
            {goal,if safe then "Stop the men around him" elseif many==0 then "No guards expected" elseif many==1 then "Watch for one guard" else "Watch for "..many.." guards"},
            {"Get clear","Paid at 9 AM"}},at=if id=="offer" then 1 elseif j.hunt.found then 3 else 2,
            list={"Take the job for "..dollars(j.fee),"Search "..j.hunt.label,goal,"Get clear, get paid at 9 AM"}}
    end
    local function post(text,seconds)
        local buf=buffer.create(#text+1)
        buffer.writestring(buf,0,text)
        local ok,id=pcall(vise.native.call,"VISE::_SHOW_OBJECTIVE","buf,i32->u32",buf,math.ceil(seconds*1000)) -- 0 would never expire
        if not ok then
            broken=true
            log("Objective line unavailable. Job steps stay in Contracts. "..tostring(id))
            return false
        end
        if type(id)~="number" or id==0 then return false end
        line,words=id,text
        return true
    end
    -- Take the words off even after the timer hides them, so GTA cannot
    -- bring back the step of a finished job.
    function G.clear()
        if line then pcall(vise.native.call,"VISE::_CLEAR_OBJECTIVE","u32->b",line) end
        line,words,ends=nil,nil,nil
        key,pending,tryAt,giveUp=nil,nil,nil,nil
        active,done,opened=nil,nil,nil
    end
    function G.tick(w,rt,ui)
        if broken then return end
        if w.options.searchTips==false then G.clear() return end
        local now=w.t
        if active and w.job~=active then
            local r=w.reply
            if r and r.uid==active.uid and type(r.amount)=="number" then
                done=G.paid(r)
            end
            active=nil
        end
        if w.job and w.job.active and w.job.hunt then active=w.job done=nil end
        local id,text
        if active then id,text=G.step(w,rt)
        elseif done then id,text="done",done end
        if not id then G.clear() return end
        if show then text=show(text) end
        local again=false
        if ui.open then opened=ui.tab
        elseif opened then again=opened==1 opened=nil end
        local k=id..(if active then active.uid else "")
        if k~=key or again then key,pending,tryAt,giveUp=k,true,now,nil end
        if pending then
            if ui.open or ui.talk or now<tryAt then return end
            giveUp=giveUp or now+retryFor
            if now>=giveUp then pending=false
            elseif post(text,life) then pending=false ends=now+life
            else tryAt=now+retryEvery end
        elseif line and now<ends then
            if words~=text and not post(text,ends-now) then words=text end
        elseif id=="done" then G.clear() end
    end
    return G
end
