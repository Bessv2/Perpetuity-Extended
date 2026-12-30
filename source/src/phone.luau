-- John Dog on GTA's own phone: a row in Contacts and one conversation in
-- Messages. It follows the current job, so the menu and the phone always agree.
-- This uses VISE's phone functions directly. Its phone library also draws over
-- the phone and clears every mod's texts when it unloads.
local yes,no="I'll do it","Not now"
local again=5 -- seconds before trying VISE again
-- VISE keeps the words of the 16th text and every later one in one place. From
-- the 17th on, all of those bubbles would show the newest words.
local most=16
local keep=4 -- texts that stay when the conversation starts again
local low=3 -- room left when he says good-bye until the phone is put away
local askAt,giveUp=20,240 -- seconds after a kill, and after he asked
local moods={"letter","go","paid","later","closed","call","hush","peek"} -- in the order he needs them
local clears=4 -- cleared conversations hold one of 16 shared places until Messages opens
local Incognito=Incognito or require("./incognito")
local Moods=Moods or require("./johnmoods")
local App=JohnApp or require("./johnapp")
local Chat=Chat or require("./chat")
local SmallTalk=SmallTalk or require("./smalltalk")
return function(vise,log,o)
    local P={}
    local tries=12 -- times VISE may say "not yet" to his picture
    local face,worn,faceAt -- his picture's key, whether his row has it, next try
    local contact,dead,bindAt,sendAt,callAt
    local job,stage -- what the conversation is about
    local chat=Chat(o)
    -- choices: what each button does. asks: answers to the text he just sent.
    local outbox,choices,asks,last={},{},nil,nil -- last: the newest text from him
    local since,report,resting,read,touched -- the running job, the unsaid "It's done", a full conversation
    local recent={}
    local spoke -- his latest text
    local letters={} -- jobs whose letter is in the conversation
    local checkAt -- when the buttons are looked at again
    local shots={} -- a picture key for each kind of text, or false
    local work -- the picture being made: name, step()
    local asked -- the job the buttons on the phone belong to
    local count,cleared,unread=0,0,false
    local warned=false
    local function warn(why)
        if not warned then warned=true log("John Dog's texts are unavailable. Jobs stay in the menu. "..tostring(why)) end
    end
    local function call(name,sig,...)
        local ok,a,b=pcall(vise.native.call,name,sig,...)
        if ok then return a,b end
        return nil,a
    end
    local function clean(s,n)
        s=s:gsub("%c+"," ")
        if #s>n then
            while n>0 and math.floor(string.byte(s,n+1)/64)==2 do n-=1 end
            s=s:sub(1,n)
        end
        return s
    end
    local function bytes(s)
        local b=buffer.create(#s+1)
        buffer.writestring(b,0,s)
        return b
    end
    local function poll(choice)
        return call("VISE::_SMS_POLL_REPLY","u32,i32->i32,u32",contact,choice)
    end
    -- VISE only redraws the buttons when their number changes.
    local shown
    local function buttons(list)
        local names={}
        for i,c in ipairs(list) do names[i]=c.label end
        names=table.concat(names,"\n")
        poll(-3) -- a waiting answer would count for the new buttons
        if names~="" then call("VISE::_SMS_SET_REPLIES","u32,buf->i32",contact,bytes("")) end
        call("VISE::_SMS_SET_REPLIES","u32,buf->i32",contact,bytes(names))
        shown=names
    end
    -- Clearing a conversation that is on screen would throw the player out.
    local function open(w)
        local ok,yes=pcall(function() return vise.gameui.phone.is_open() end)
        if ok and type(yes)=="boolean" then return yes end
        return touched~=nil and w.t-touched<30
    end
    local function clear()
        if count>0 then
            call("VISE::_SMS_CLEAR_THREAD","u32->b",contact)
            cleared+=1
        end
        count,unread,shown=0,false,nil
    end
    local function wanted(w)
        return not dead and w.options.texts~=false and o.enabled(w,"contracts")
    end
    -- One picture at a time, a slice on each tick. The key once VISE has it,
    -- false if VISE won't take it. Nil means not yet, and true that VISE said so.
    local function make(name,look)
        if not work or work.name~=name then work={name=name,step=Incognito.painter(128,nil,look)} end
        local b=work.step()
        if not b then return nil end
        local ok,key,why=pcall(function() return vise.gameui.picture_rgba(name,128,128,b) end)
        if ok and (type(key)=="string" or type(key)=="number") then work=nil return key end
        if ok and why=="unavailable" then return nil,true end
        work=nil
        return false
    end
    local function paused(w) return faceAt~=nil and w.t<faceAt and faceAt-w.t<=again end
    -- first: the kind of text that is waiting for its picture.
    local function pictures(w,first)
        if paused(w) or face==false then return end
        if face==nil then
            local key,wait=make("perpetuity_john_dog")
            face=key
            if wait then
                tries-=1
                if tries>0 then faceAt=w.t+again else face,work=false,nil end
            end
        else
            local mood=work and work.mood or first and Moods[first] and shots[first]==nil and first
            for _,name in ipairs(moods) do if mood then break elseif shots[name]==nil then mood=name end end
            if not mood then return end
            local key,wait=make("perpetuity_john_"..mood,Moods[mood])
            shots[mood]=key
            if work then work.mood=mood end
            if wait then faceAt=w.t+again end
        end
        -- VISE puts the picture of his row on the conversation with the next text.
        if face and contact and not worn then
            worn=true
            pcall(vise.gameui.phone.contact_add,o.name,nil,face,nil,false,contact)
        end
    end
    -- Each text wears its own picture. It waits for that one, but never for VISE.
    local function dressed(w,mood)
        if face~=false and (face==nil or Moods[mood] and shots[mood]==nil) then pictures(w,mood) end
        return face==false or paused(w) or face~=nil and (not Moods[mood] or shots[mood]~=nil)
    end
    local function shot(mood) return shots[mood] or face or nil end
    -- VISE copies the picture of his row when a text is sent.
    local function wear(key)
        if contact then pcall(vise.gameui.phone.contact_add,o.name,nil,key,nil,false,contact) end
    end
    local function bind(w)
        pictures(w)
        if contact then return true end
        if bindAt and w.t<bindAt then return false end
        local ok,id,why=pcall(function()
            return vise.gameui.phone.contact_add(o.name,nil,face or nil,nil,false)
        end)
        if ok and type(id)=="number" and id>0 then contact,worn=id,face~=nil and face~=false return true end
        if ok and why=="unavailable" then bindAt=w.t+again return false end
        dead=true
        warn(why or id)
        return false
    end
    -- After: "always" tells the player, "closed" only when the phone is away.
    local function queue(lines,after)
        if sendAt or #outbox==0 then outbox={} else for _,m in ipairs(outbox) do m.at,m.after=nil,nil m.wait=0 end end
        for i,m in ipairs(lines) do
            if not m.mine and i==#lines then m.after=after end
            table.insert(outbox,m)
        end
        asked=nil
        if contact and shown~="" then buttons({}) end
    end
    local function post(m)
        local mood=not m.mine and shot(m.mood)
        local changed=mood and mood~=face
        if changed then wear(mood) end
        local id,why=call("VISE::_SMS_SEND","u32,buf,i32,u32->u32",contact,bytes(m.text),if m.mine then 1 else 0,0)
        if changed then wear(face) end
        if type(id)~="number" or id==0 then return false,why end
        count+=1
        return true
    end
    -- Start the conversation again with its last few texts.
    local function trim(n)
        clear()
        for i=math.max(1,#recent-(n or keep)+1),#recent do
            if post(recent[i]) and not recent[i].mine then unread=true end
        end
        resting=false
    end
    -- Everything he has to say, each text in its own time.
    local function flush(w)
        if #outbox==0 then return true end
        if sendAt and w.t<sendAt then return false end
        while outbox[1] do
            local m=outbox[1]
            -- The letter also stays in Contracts. A full conversation goes without.
            if m.story and open(w) and count+#outbox>most-4 then table.remove(outbox,1) continue end
            if not m.at or m.at-w.t>10 then m.at=w.t+(m.wait or 0) end
            if w.t<m.at or not (m.mine or dressed(w,m.mood)) then return false end
            if count>=most and not open(w) then trim() end
            local ok,why=post(m)
            if not ok then
                warn(why)
                sendAt=w.t+again
                return false
            end
            chat.touch(w)
            if not m.mine then last,unread,spoke=m,true,w.t end
            table.insert(recent,m)
            if #recent>keep then table.remove(recent,1) end
            table.remove(outbox,1)
            if m.after=="always" or m.after=="closed" and not open(w) then P.alert(m) end
        end
        sendAt=nil
        return true
    end
    local function john(s,mood) return {text=clean(o.show(s),240),mood=mood} end
    local function mine(s) return {text=s,mine=true} end
    -- An answer from him: how long he takes depends on how much he writes.
    local function lines(node,first)
        local out={}
        for _,s in ipairs(node.say) do
            local m=john(s,node.mood)
            m.wait=if first and #out==0 then 0 else math.clamp(1+#s*.02,1.2,3.5)
            table.insert(out,m)
        end
        for _,s in ipairs(node.story or {}) do
            local m=john(s,node.mood)
            m.story,m.wait=true,math.clamp(1+#s*.02,1.2,3.5)
            table.insert(out,m)
        end
        return out
    end
    local function step(w,rt)
        local _,s=o.steps.step(w,rt)
        return john(s,"go")
    end
    -- The whole job in one text: who, why, where and how much.
    local function offer(j)
        local p,pay=o.about and o.about(j),o.steps.dollars(j.fee)
        return john((if j.added then "Passing this on for "..j.added.client..". " else "").."Kill "..j.name
            ..(if p then ". "..p.lie.." Look for him at "..j.hunt.label else " at "..j.hunt.label)..". It pays "..pay..".","letter")
    end
    -- His letter comes first, once for each job.
    local function letter(j)
        local out={}
        if letters[j.uid] then return out end
        letters[j.uid]=true
        local p=if j.added then {j.added.letter} elseif o.letter and j.chapter then o.letter(j.chapter*2-1) else nil
        for _,s in ipairs(chat.letter(p)) do local m=john(s,"letter") m.story=true table.insert(out,m) end
        return out
    end
    local function finished(w,node)
        report,asks=nil,nil
        return lines(node,true)
    end
    local function sync(w,rt)
        local j=w.job
        if j and not j.hunt then j=nil end
        local now=j and (if j.active then "active" else "offer")
        if j==job and now==stage then return end
        local old,was=job,stage
        job,stage,since,asks=j,now,w.t,nil
        local out={}
        local function add(list) for _,m in ipairs(list) do table.insert(out,m) end end
        if old and old~=j then
            local r=w.reply
            if was=="active" and r and r.uid==old.uid and type(r.amount)=="number" then
                -- The money is settled. He still likes to hear it from you.
                report={r=r,at=w.t,since=w.receipt and w.receipt.at or 0}
            elseif was=="active" and w.retired and (w.retired.status=="Let go" or w.retired.status=="Died") and w.retired.name==old.name then
                table.insert(out,john(w.retired.said or "Contract closed.","closed"))
                if w.retired.said and w.retired.status=="Let go" then asks=chat.letGo((w.retired.deal or 0)>0) end
            elseif was=="offer" and w.retired==old and old.status=="Passed" then
                table.insert(out,mine(no))
                table.insert(out,john(if o.lines then o.lines.passed(old.uid) else "I'll check back in two hours.","later"))
            else
                table.insert(out,john(if was=="active" and w.retired and w.retired.status=="Abandoned" then SmallTalk.dropped else "Contract closed.","closed"))
            end
        end
        if j and report then
            out={} add(finished(w,chat.heard(w,report.r,report.since)))
            for _,m in ipairs(out) do m.wait=0 end
        end
        if now=="offer" then
            add(letter(j))
            table.insert(out,offer(j))
            -- A letter brings questions with it. Leave room for them.
            if count+#out>6 and cleared<clears and not open(w) then trim(2) end
        elseif now=="active" then
            local _,s=o.steps.step(w,rt)
            if old==j then
                table.insert(out,mine(yes))
                add(lines(chat.taken(w,s,j)))
            else table.insert(out,john(s,"go")) end
        end
        queue(out)
    end
    local function answers(w,rt)
        local opened,waiting=poll(-2)
        if opened==1 then cleared,unread,touched=0,false,w.t
        elseif unread and opened==0 and waiting==0 then
            -- Another mod cleared every conversation. Say the latest again.
            count,unread,shown=0,false,nil
            if #outbox==0 and last then queue({{text=last.text,mood=last.mood}}) end
        end
        local n=poll(-3)
        if type(n)~="number" or n<0 or asked==nil or asked~=(job or false) or job and job~=w.job then return end
        touched=w.t
        local c=choices[n+1]
        if not c then return end
        if c.id then
            if asked and not asked.active then o.answer(asked,c.id=="yes") end
            shown=nil -- a refused answer needs its buttons again
            return
        end
        local out={mine(c.label)}
        local told=report~=nil and asks~=nil and table.find(asks,c)~=nil
        local node=c.run(w,rt)
        for _,m in ipairs(lines(node)) do table.insert(out,m) end
        asks=node.asks
        if told then report=nil end
        queue(out,"closed")
    end
    -- Keep the buttons right: they come and go with what is true.
    local function offerChoices(w,rt)
        if #outbox>0 or count==0 then return end
        local reading=open(w)
        -- Make room when the phone goes away, so the next sitting is a long one.
        if not reading and (resting or count>(if read or cleared==0 then 6 else 10) and cleared<clears) then trim() end
        read=reading
        if asked~=nil and shown and checkAt and w.t<checkAt and checkAt-w.t<=1 then return end
        checkAt=w.t+.5
        -- What you left unanswered is over after five minutes.
        if asks and not report and not reading and spoke and w.t-spoke>300 then asks=nil end
        -- The clean bonus is still open right after a kill, so look again.
        if report then asks=chat.report(w,report.r,w.clean~=nil and w.clean.uid==report.r.uid,report.since) end
        local list={}
        if not resting then
            local room=most-count
            if reading and room<=low and stage~="offer" and not report then
                resting,asks=true,nil
                if room>0 then queue(lines(chat.bye(w))) return end
                buttons({})
                choices,asked={},job or false
                return
            end
            for _,c in ipairs(asks or {}) do table.insert(list,c) end
            if not report then
                for _,c in ipairs(chat.standing(w,rt,stage,job,asks~=nil or room<=(if stage=="offer" then 5 else low))) do table.insert(list,c) end
            end
        end
        local names={}
        for i,c in ipairs(list) do names[i]=c.label end
        names=table.concat(names,"\n")
        if shown==nil or names~=shown then buttons(list) end
        choices,asked=list,job or false
    end
    -- He asks once the street has calmed down, and gives up politely.
    local function reports(w,ui)
        if not report or #outbox>0 then return end
        if not report.asked then
            if w.t-report.at<askAt or o.quiet(w,ui) then return end
            report.asked=w.t
            queue(lines(chat.asking(w),true),"always")
        elseif w.t-report.asked>=giveUp then
            queue(finished(w,chat.heard(w,report.r,report.since)),"closed")
        end
    end
    local function starts(w,rt,ui)
        if #outbox>0 or report or resting or cleared>=clears or open(w) then return end
        local node=chat.start(w,rt,stage,job,since,function() return o.quiet(w,ui) end)
        if not node then return end
        asks=node.asks
        queue(lines(node,true),"always")
    end
    local function calls(w,rt)
        for _=1,4 do
            local ok,e,why=pcall(vise.gameui.phone.contact_poll,contact)
            if not ok or type(e)~="table" then
                if why=="not_found" then contact,count,job,stage,shown=nil,0,nil,nil,nil end
                return
            end
            if e.kind=="none" then return end
            -- He never picks up. Nothing rings, and the answer is a text.
            if e.kind=="call" and (not callAt or w.t>=callAt) then
                callAt=w.t+again
                local s=if stage=="offer" then offer(job) elseif stage=="active" then step(w,rt)
                    else john(o.work())
                s.mood="call"
                queue({s},"always")
            end
        end
    end
    function P.alert(m)
        local name=bytes(o.name)
        local id=call("VISE::_PHONE_NOTIFY","u32,buf,buf,buf,u32,u64,u32->u32",contact,name,name,bytes(m.text),1,shot(m.mood) or 0,8000)
        return type(id)=="number" and id>0
    end
    -- Any other message, as an app notification. GTA stacks these with its own.
    function P.notice(title,body,extra)
        if extra and extra~="" then body=body:gsub("%.$","")..". "..extra end
        body=clean(o.show(body):gsub("%s+"," "),240)
        local id=call("VISE::_PHONE_NOTIFY","u32,buf,buf,buf,u32,u64,u32->u32",0,bytes("Perpetuity"),bytes(clean(o.show(title),120)),bytes(body),0,0,8000)
        return type(id)=="number" and id>0
    end
    -- A new letter has arrived. True when GTA's own alert has told the player.
    function P.offer(w,rt,ui)
        if ui.open or not wanted(w) or not bind(w) then return false end
        sync(w,rt)
        return stage=="offer" and flush(w) and P.alert(last)
    end
    -- Gang news he would know about. True when his text has told the player, or
    -- when it can wait: routine news comes a minute apart, and News has it all.
    function P.news(w,ui,kind,text)
        if ui.open or ui.talk or w.options.chat=="jobs" or not wanted(w) or not contact or resting then return false end
        local urgent=kind=="war" and w.war~=nil and w.bases[w.war.site].owner==o.player
        if not urgent and (#outbox>0 or spoke and w.t>=spoke and w.t-spoke<60) then return true end
        if open(w) and count>=most-4 then return false end
        local node
        if kind=="war" then node=chat.war(w) else node=chat.radio(w,text) end
        if not node then return false end
        -- An open question of his keeps its answers.
        if not asks and not report and stage~="offer" then asks=node.asks end
        queue(lines(node,true))
        return flush(w) and P.alert(last)
    end
    -- He was wrong about a target. This can't wait for a quiet moment. True when
    -- his texts tell the player.
    function P.twist(w,ui)
        local j=w.job
        if not wanted(w) or not contact or resting or not j or not j.hunt or not j.hunt.twist then return false end
        if open(w) and count+#outbox>=most-2 then return false end
        local node=chat.twist(j)
        if not node then return false end
        local list=lines(node,true)
        for _,m in ipairs(list) do m.wait=math.min(m.wait or 0,1.5) end
        queue(list,"always")
        flush(w)
        return true
    end
    if o.lines then o.passed=o.lines.passed end
    P.app=App(vise,log,o)
    -- What the rest of the mod can tell him, once it has started.
    function P.know(facts) for k,v in pairs(facts) do o[k]=v end end
    function P.tick(w,rt,ui)
        P.app.tick(w,rt,ui)
        if not wanted(w) then P.off() return end
        if not bind(w) then return end
        answers(w,rt)
        sync(w,rt)
        if contact then calls(w,rt) end
        if not contact then return end
        reports(w,ui)
        flush(w)
        offerChoices(w,rt)
        starts(w,rt,ui)
        flush(w)
    end
    local function forget()
        job,stage,asked,last=nil,nil,nil,nil
        since,report,resting,read,touched,asks=nil,nil,nil,nil,nil,nil
        outbox,choices,recent,letters={},{},{},{}
        checkAt,spoke=nil,nil
        bindAt,sendAt,callAt=nil,nil,nil
        unread=false
        chat.reset()
    end
    -- Another campaign is loading. Keep his row and start the conversation again.
    function P.reset(ui)
        P.app.reset(ui)
        if contact then
            buttons({})
            if cleared<clears then clear() end
        end
        forget()
    end
    function P.off()
        if contact then
            buttons({})
            clear()
            pcall(vise.gameui.phone.contact_remove,contact)
            contact=nil
        end
        forget()
    end
    return P
end
