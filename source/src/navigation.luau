-- The tab rail: a symbol, a name and one live line for every tab, with one
-- moving selection. Narrow screens keep the symbols and put the names under them.
local Theme=Theme or require("./theme")
local N={wide=331,narrow=132}
-- Also used by the cards on the Options page, so x and y are the middle.
function N.symbol(i,x,y,c,bg,rect,dot,line)
    local function stroke(a,b,d,e) line(x+a,y+b,x+d,y+e,c,2.4) end
    local function box(a,b,w,h,r)
        rect(x+a,y+b,w,h,c,r)
        rect(x+a+2.4,y+b+2.4,w-4.8,h-4.8,bg,math.max(1,r-2))
    end
    local function person(a,b)
        dot(x+a,y+b-5,4.6,c)
        rect(x+a-8,y+b+1,16,9,c,5)
        rect(x+a-8,y+b+6,16,4,c,2)
    end
    if i==1 then
        box(-15,-10,30,21,4) stroke(-13,-7,0,2) stroke(0,2,13,-7)
    elseif i==2 then
        box(-16,-9,19,16,2) box(4,-4,12,11,3)
        for _,a in ipairs({-9,9}) do dot(x+a,y+9,4.6,c) dot(x+a,y+9,2,bg) end
    elseif i==3 then
        person(7,-1) dot(x-5,y-4,7,bg) rect(x-15,y,20,13,bg,6) person(-5,1)
    elseif i==4 then
        for k=-1,1 do
            local a,b=k*9-4.5,if k==0 then -12 else -8
            stroke(a,b,a,b+20) stroke(a,b,a+9,-20-b) stroke(a,b+20,a+9,-b)
        end
        stroke(13.5,-12,13.5,8)
    elseif i==5 then
        box(-11,-13,22,27,5) dot(x,y-4,3.6,c) rect(x-6,y+1,12,7,c,3)
        for k=-1,1 do stroke(-14,k*7,-8,k*7) end
    elseif i==6 then
        box(-13,-11,26,23,3) rect(x-9,y-7,9,8,c,1)
        stroke(3,-6,9,-6) stroke(3,-1,9,-1) stroke(-9,6,9,6)
    elseif i==7 then
        for k=-1,1 do
            local a=k*6
            stroke(-13,k*9,13,k*9)
            dot(x+a,y+k*9,4.5,c) dot(x+a,y+k*9,2,bg)
        end
    elseif i=="screen" then
        box(-15,-12,30,20,3) stroke(0,8,0,13) stroke(-7,13,7,13)
    elseif i=="jobs" then
        rect(x-9,y-11,18,18,c,8) rect(x-12,y+4,24,4,c,2) dot(x,y+11,3,c)
    elseif i=="controls" then
        box(-16,-9,32,20,7) stroke(-10,1,-4,1) stroke(-7,-2,-7,4) dot(x+6,y+3,2.4,c) dot(x+10,y-2,2.4,c)
    elseif i=="tours" then
        dot(x,y,14,c) dot(x,y,11.6,bg)
        for k=0,8 do line(x-4+k,y-6+k*.67,x-4+k,y+6-k*.67,c,1.6) end
    elseif i=="compat" then
        dot(x,y,14,c) dot(x,y,11.6,bg) stroke(-6,0,-1,5) stroke(-1,5,7,-5)
    else
        dot(x,y,14,c) dot(x,y,11.6,bg) dot(x,y-6,2,c) rect(x-1.6,y-2,3.2,10,c,1)
    end
end
function N.draw(v,tabs,order,k)
    local c=Theme.colors
    local rect,dot,line,label,face,width=k.rect,k.dot,k.line,k.label,k.face,k.width
    local span=k.rail
    local slim=span==N.narrow
    local x=-span
    local top,pitch,h=if slim then 74 else 77,if slim then 107 else 93,if slim then 100 else 87
    local function row(i) return top+pitch*((table.find(order,i) or 1)-1) end
    local old=v.previous or v.tab
    local p=if v.previous then (1-(v.slide or 1))^3 else 0
    local y=row(v.tab)+(row(old)-row(v.tab))*p
    -- The rail only turns coral while it is what Enter acts on.
    local fill=if v.tabs then c.main else c.tile
    rect(x+(if slim then 8 else 14),y,span-(if slim then 16 else 28),h,fill,16)
    if not v.tabs then rect(x+(if slim then 8 else 14),y+16,6,h-32,c.accent,3) end
    for _,i in ipairs(order) do
        local at,on=row(i),i==v.tab
        local info=v.rail and v.rail[i] or {}
        local name=if on and v.tabs then c.onMain else c.white
        local quiet=if on then (if v.tabs then c.onMain else c.body) else c.muted
        local back=if on then c.ink else c.panel
        local mark=if on then c.accent else c.muted
        if slim then
            N.symbol(i,x+span/2,at+34,if on and v.tabs then c.onMain else mark,if on then fill else c.ink,rect,dot,line)
            label(tabs[i],x+10,at+60,span-20,name,face(20,true),.5)
        else
            rect(x+30,at+18,51,51,back,12)
            N.symbol(i,x+55.5,at+43.5,mark,back,rect,dot,line)
        end
        local room=span-95-26
        if info.badge then
            local f=face(18,true)
            local w=math.max(31,width(info.badge,f)+20)
            local bx,by=x+span-26-w,at+28
            if slim then bx,by=x+span-14-w,at+6 end
            rect(bx,by,w,31,if info.hot then c.scarlet else c.gold,15.5)
            label(info.badge,bx,by+6,w,if info.hot then c.cap else c.onGold,f,.5)
            room-=w+8
        end
        if not slim then
            label(tabs[i],x+95,at+13,room,name,face(29,2))
            label(info.line,x+95,at+49,room,quiet,face(18))
        end
    end
end
return N
