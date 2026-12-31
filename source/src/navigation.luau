-- The tab symbols and the row of tabs along the top.
local Theme=Theme or require("./theme")
local N={}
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
    elseif i==8 then
        stroke(-14,0,0,-13) stroke(0,-13,14,0) box(-10,-2,20,15,2) rect(x-3,y+4,6,9,c,1)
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
-- The tabs across the top, between the two buttons that change them.
function N.draw(v,tabs,order,k)
    local c=Theme.colors
    local rect,label,face,width=k.rect,k.label,k.face,k.width
    local y,h=-31,62
    local left,right=204,1351
    local pitch=(right-left)/#order
    local here=if v.tab==6 then 8 else v.tab
    local old=if v.previous==6 then 8 else v.previous or here
    local function column(i) return left+pitch*((table.find(order,i) or 1)-1) end
    local p=if v.previous then (1-(v.slide or 1))^3 else 0
    local x=column(here)+(column(old)-column(here))*p
    rect(x+3,y,pitch-6,h,c.tile,14)
    rect(x+22,y+h-6,pitch-44,5,c.accent,2.5)
    for _,s in ipairs({{k.keys[1],left-46},{k.keys[2],right+10}}) do
        rect(s[2],y+13,36,36,c.tile,9) label(s[1],s[2],y+20,36,c.white,face(18,true),.5)
    end
    for _,i in ipairs(order) do
        local on=i==here
        local info=v.rail and v.rail[i] or {}
        local f=face(29,2)
        local name=width(tabs[i],f)
        local badge=info.badge
        local bf=face(18,true)
        local bw=if badge then math.max(27,width(badge,bf)+16) else 0
        local all=34+name+(if badge then bw+8 else 0)
        local a=column(i)+(pitch-all)/2
        N.symbol(i,a+13,y+30,if on then c.accent else c.muted,if on then c.tile else c.ink,rect,k.dot,k.line)
        label(tabs[i],a+34,y+14,name+2,if on then c.white else c.body,f)
        if badge then
            rect(a+42+name,y+18,bw,27,if info.hot then c.scarlet else c.gold,13.5)
            label(badge,a+42+name,y+22,bw,if info.hot then c.cap else c.onGold,bf,.5)
        end
    end
end
return N
