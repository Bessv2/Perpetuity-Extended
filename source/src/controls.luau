-- Buttons, cards, pills and steps. One rule holds on every page: solid accent
-- color marks what Enter or A will press, and nothing else is ever that color.
local Theme=Theme or require("./theme")
return function(k)
    local c=Theme.colors
    local rect,dot,line,label,paragraph,face,width=k.rect,k.dot,k.line,k.label,k.paragraph,k.face,k.width
    local K={}
    local function outline(x,y,w,h,r,edge,fill)
        rect(x,y,w,h,edge,r) rect(x+2,y+2,w-4,h-4,fill,r-2)
    end
    -- hot: Enter acts on it. on: chosen, but the focus is somewhere else.
    -- Returns the colors that read on it: title, text, quiet.
    function K.card(x,y,w,h,state,r)
        r=r or 16
        if state=="hot" then rect(x,y,w,h,c.main,r) return c.onMain,c.onMain,c.onMain
        elseif state=="on" then outline(x,y,w,h,r,c.rule,c.tile) return c.white,c.body,c.body
        elseif state=="off" then outline(x,y,w,h,r,c.tile,c.ink) return c.muted,c.muted,c.muted end
        rect(x,y,w,h,c.ink,r)
        return c.white,c.body,c.muted
    end
    -- The key on a hot control. Returns the room it took.
    function K.chip(right,middle)
        local f=face(20,true)
        local w=k.keyWidth(k.confirm,f)+32
        rect(right-w,middle-22,w,44,c.onMain,10)
        k.keyText(k.confirm,right-w,middle-12,w,c.main,f,c.onMain)
        return w+20
    end
    -- why: the reason a button cannot be used. It replaces the description.
    function K.button(x,y,w,name,about,state,why,danger)
        local h=107
        local title,text=K.card(x,y,w,h,if state~="hot" and why then "off" else state or "plain",18)
        if state~="hot" and not why then rect(x,y,w,h,c.tile,18) end
        if danger and state~="hot" then title=c.red end
        if why and state~="hot" then about,text=why,c.gold end
        about=about or ""
        -- A narrow button keeps its key beside the name and gives the description two lines.
        local tight=w<400
        local room=if tight then w-40 else w-52
        local pad=if tight then 20 else 26
        local chip=if state=="hot" then K.chip(x+w-pad,if tight then y+31 else y+h/2) else 0
        local f=face(37,2)
        if width(name,f)>room-chip then f=face(26,2) end
        label(name,x+pad,if tight then y+11 else y+17,room-chip,title,f)
        if tight then paragraph(about,x+pad,y+58,room,text,face(18),21,2) return end
        f=face(20)
        if width(about,f)>room-chip then f=face(18) end
        label(about,x+pad,y+62,room-chip,text,f)
    end
    -- Four steps across the page. at: the one you are on, counted from 1.
    function K.steps(x,y,w,list,at)
        local step=w/#list
        for i,s in ipairs(list) do
            local a=x+step*(i-1)
            if i<#list then line(a+11,y,a+step,y,if i<at then c.mint else c.rule,3) end
        end
        for i,s in ipairs(list) do
            local a=x+step*(i-1)
            dot(a+11,y,11,if i==at then c.accent elseif i<at then c.mint else c.rule)
            label(s[1],a,y+17,step-16,if i>at then c.body else c.white,face(22,true))
            paragraph(s[2] or "",a,y+45,step-24,c.muted,face(18),22,2)
        end
    end
    -- Groups across the top of a page. focus: Enter opens the chosen one.
    -- tight: smaller, for a row of pills over one column.
    function K.pills(x,y,list,at,focus,tight)
        local f,small=face(if tight then 20 else 22,true),face(18)
        local pad,h=if tight then 16 else 22,if tight then 48 else 52
        for i,s in ipairs(list) do
            local name,count=s,nil
            if type(s)=="table" then name,count=s[1],s[2] end
            local w=width(name,f)+pad*2+(if count then width(count,small)+12 else 0)
            local on=i==at
            rect(x,y,w,h,if on then (if focus then c.main else c.white) else c.ink,h/2)
            local ink=if on then (if focus then c.onMain else c.ink) else c.body
            label(name,x+pad,y+(if tight then 12 else 13),w-pad*2+2,ink,f)
            if count then label(count,x+w-22-width(count,small),y+16,60,if on then ink else c.muted,small) end
            x+=w+(if tight then 6 else 10)
        end
        return x
    end
    function K.switch(x,y,on,id,hot)
        local p=k.glide("switch"..id,if on then 1 else 0,.14)
        local off,lit=c.rule,if hot then c.onMain else c.mint
        if hot then off=c.onMain end
        rect(x,y,75,41,{off[1]+(lit[1]-off[1])*p,off[2]+(lit[2]-off[2])*p,off[3]+(lit[3]-off[3])*p},20.5,if hot then .55+.45*p else 1)
        dot(x+20.5+34*p,y+20.5,15.5,c.cap)
    end
    return K
end
