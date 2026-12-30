-- A pretend GTA phone that keeps VISE's real rules, read from its source.
-- A lenient stand-in would hide the mistakes that matter in the game. VISE
-- raises an error for anything it refuses.
local function text(b)
    assert(type(b)=="buffer","buf expected")
    local size=buffer.len(b)
    assert(size>=1 and buffer.readu8(b,size-1)==0,"text needs a NUL at the end")
    local s=buffer.readstring(b,0,size-1)
    assert(not s:find("%z"),"text ends early")
    return s
end
local function plain(s,most,empty)
    return (#s>0 or empty) and #s<=most and not s:find("[%z\1-\31\127]") and utf8.len(s)~=nil
end
return function(vise)
    local p={contacts={},threads={},places={},notices={},log={},ready=true,supported=true,sms=true,alerts=true,calls={},
        pictures=true,shots={},apps={},home=true,rect={.775,.445,.175,.485}}
    local ids=100
    local function id() ids+=1 return ids end
    -- Sixteen conversations for all mods. A cleared one keeps its place until
    -- the player opens Messages.
    local function place(contact)
        for _,c in ipairs(p.places) do if c.active and c.contact==contact then return c end end
        if #p.places>=16 then return end
        local c={active=true,contact=contact,rows={},words={},replies={},labels={},pending=nil}
        -- What the player reads. The 16th text and all later ones share one
        -- place for their words, so the older of them change with the newest.
        setmetatable(c,{__index=function(t,k)
            if k~="bubbles" then return nil end
            local out={}
            for _,r in ipairs(t.rows) do table.insert(out,(if r.mine then "me: " else "")..t.words[r.slot]) end
            return out
        end})
        table.insert(p.places,c)
        return c
    end
    function p.chat(contact)
        for _,c in ipairs(p.places) do if c.active and c.contact==contact then return c end end
    end
    function p.openMessages()
        for i=#p.places,1,-1 do if not p.places[i].active then table.remove(p.places,i) end end
    end
    function p.openChat(contact)
        p.openMessages()
        local c=assert(p.chat(contact),"no conversation to open")
        c.opened=true
        p.open,p.reading=true,contact
        return c
    end
    function p.close() p.open,p.reading=false,nil end
    function p.pick(contact,label)
        local c=p.openChat(contact)
        c.pending=assert(table.find(c.replies,label),"no such reply: "..label)-1
    end
    function p.press(contact,kind) table.insert(p.contacts[contact].events,{kind=kind or "call",contact_id=contact,choice=-1,call_id=0}) end
    vise.gameui=vise.gameui or {}
    vise.gameui.phone={
        contact_add=function(name,subtitle,icon,choices,arm,old)
            if not p.supported then return false,"not_supported" end
            if not p.ready then return false,"unavailable" end
            if type(name)~="string" or not plain(name,255) then return false,"invalid_arg" end
            assert(arm==false,"an armed call blocks every text alert until it ends")
            if old and not p.contacts[old] then return false,"not_found" end
            assert(icon==nil or p.shots[icon],"a picture VISE never gave out")
            local n=old or id()
            p.contacts[n]={name=name,icon=icon,events=old and p.contacts[old].events or {}}
            return n
        end,
        contact_poll=function(n)
            local c=p.contacts[n]
            if not c then return false,"not_found" end
            return table.remove(c.events,1) or {kind="none",contact_id=n,choice=-1,call_id=0}
        end,
        contact_remove=function(n)
            if not p.contacts[n] then return false,"not_found" end
            p.contacts[n]=nil
            return true
        end,
    }
    -- Pixels go in, a key comes out. The same name keeps its key.
    vise.gameui.picture_rgba=function(name,width,height,pixels)
        if p.pictures~=true then return false,p.pictures or "not_supported" end
        local size=if type(pixels)=="buffer" then buffer.len(pixels) else #pixels
        assert(size==width*height*4,"pixels must be width * height * 4 bytes")
        local n=7 for i=1,#name do n=(n*31+string.byte(name,i))%2^31 end
        local key=string.format("0x%016X",n)
        p.shots[key]={name=name,width=width,height=height,pixels=pixels}
        return key
    end
    local ph=vise.gameui.phone
    ph.is_open=function() return p.open==true end
    ph.screen_rect=function() return table.unpack(p.rect) end
    ph.app_add=function(name,label,icon)
        if not p.home then return false,"not_supported" end
        if not p.ready then return false,"unavailable" end
        local shot=assert(p.shots[icon],"an app needs a picture")
        if shot.width>512 or shot.height>512 then return false,"invalid_arg" end
        for n,a in pairs(p.apps) do if a.name==name then a.label,a.icon=label,icon return n end end
        local n=id()
        p.apps[n]={name=name,label=label,icon=icon,launches=0,dot=false}
        return n
    end
    ph.app_remove=function(n) if not p.apps[n] then return false,"not_found" end p.apps[n]=nil return true end
    ph.app_poll=function(n)
        local a=p.apps[n]
        if not a then return false,"not_found" end
        if a.launches==0 then return 0 end
        a.launches-=1
        return n
    end
    ph.app_dot=function(n,on)
        assert(type(on)=="boolean")
        if not p.apps[n] then return false,"not_found" end
        p.apps[n].dot=on
        return true
    end
    ph.overlay_set=function(token,active)
        if active then
            if not p.open then return false,"unavailable" end
            p.overlay=token return true
        end
        if p.overlay and token and p.overlay~=token then return false,"not_found" end
        p.overlay=nil
        return true
    end
    ph.screen_state=function()
        return {home_active=p.open==true,focused_app_id=p.focus or 0,focused_app_kind=if p.focus and p.apps[p.focus] then "vise_app" elseif p.stock then "stock_app" else "none"}
    end
    -- The player opens the phone and presses A on our tile.
    function p.launch(n) p.open,p.focus,p.stock=true,n,nil p.apps[n].launches+=1 end
    local natives={}
    natives["VISE::_SMS_SEND"]=function(sig,contact,body,direction,stock)
        assert(sig=="u32,buf,i32,u32->u32" and stock==0 and (direction==0 or direction==1))
        if not p.sms then error("VISE::_SMS_SEND: unavailable") end
        local s=text(body)
        if not plain(s,255) then error("VISE::_SMS_SEND: invalid argument") end
        local t=p.threads[contact]
        if not t then
            t={count=0,unread=0} p.threads[contact]=t
        end
        if t.count>=64 then error("VISE::_SMS_SEND: out of memory") end
        t.count+=1
        if direction==0 then t.unread+=1 end
        table.insert(p.log,{contact=contact,text=s,mine=direction==1})
        -- A full Messages list fails without a word.
        local c=place(contact)
        if c then
            -- VISE copies the contact's picture when a text is sent.
            c.picture=p.contacts[contact] and p.contacts[contact].icon or c.picture
            local slot=math.min(#c.rows+1,16)
            c.words[slot]=s
            table.insert(c.rows,{slot=slot,mine=direction==1})
            if #c.rows>16 then table.remove(c.rows,1) end
            c.replies=table.clone(c.labels) -- a new text draws everything again
        end
        return id()
    end
    natives["VISE::_SMS_SET_REPLIES"]=function(sig,contact,list)
        assert(sig=="u32,buf->i32")
        local s=text(list)
        local out={}
        if s~="" then
            for _,line in ipairs(s:split("\n")) do
                if not plain(line,63) or #out>=8 then error("VISE::_SMS_SET_REPLIES: invalid argument") end
                table.insert(out,line)
            end
        end
        -- VISE keeps an unread pick here. It would count for the new replies.
        local c=p.chat(contact)
        if c then
            -- The screen only changes when the number of buttons does.
            if #out~=#c.labels then c.replies=out end
            c.labels=out
        end
        return #out
    end
    natives["VISE::_SMS_POLL_REPLY"]=function(sig,contact,choice)
        assert(sig=="u32,i32->i32,u32")
        local t,c=p.threads[contact],p.chat(contact)
        local unread=if t then t.unread else 0
        if choice==-2 then
            local opened=c and c.opened or false
            if opened then c.opened=nil if t then t.unread=0 end end
            return if opened then 1 else 0,unread
        end
        assert(choice==-3,"only the game's own Messages app is used")
        local picked=c and c.pending
        if c then c.pending=nil end
        return picked or -1,unread
    end
    local function clear(contact)
        if not p.threads[contact] then return false end
        p.threads[contact]=nil
        local c=p.chat(contact)
        if c then c.active=false c.pending=nil c.rows={} c.replies={} c.labels={} end
        return true
    end
    natives["VISE::_SMS_CLEAR_THREAD"]=function(sig,contact)
        assert(sig=="u32->b")
        assert(contact~=0,"0 clears every mod's texts")
        assert(not (p.open and p.reading==contact and not p.leaving),"cleared the conversation the player is reading")
        return clear(contact)
    end
    -- What VISE's phone library does when any script using it unloads.
    function p.wipe() for contact in pairs(table.clone(p.threads)) do clear(contact) end end
    natives["VISE::_PHONE_NOTIFY"]=function(sig,contact,sender,title,body,flags,picture,ms)
        assert(sig=="u32,buf,buf,buf,u32,u64,u32->u32" and flags==(if contact==0 then 0 else 1) and (picture==0 or p.shots[picture]) and ms>0 and ms<=60000)
        assert(plain(text(sender),63,true) and plain(text(title),255,true))
        local s=text(body)
        if not p.alerts or not plain(s,255) then error("VISE::_PHONE_NOTIFY: unavailable") end
        table.insert(p.notices,{contact=contact,title=text(title),text=s,picture=picture})
        return id()
    end
    local before=vise.native.call
    vise.native.call=function(name,sig,...)
        local f=natives[name]
        if not f then return before(name,sig,...) end
        if p.missing then error("unknown native "..name) end
        return f(sig,...)
    end
    return p
end
