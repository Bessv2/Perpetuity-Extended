local Theme=Theme or require("./theme")
local Incognito=Incognito or require("./incognito")
-- The page of John Dog's app, over GTA's phone. From the map there is no
-- phone, so the same page is a little larger. It hides the glass completely,
-- since VISE only knows roughly where the phone is.
local wide=336
return function(v,k)
    local c=Theme.colors
    local r=v.rect
    local pw,ph=r[3]*k.sw,r[4]*k.sh
    pw=math.min(pw,ph*.72)
    local px,py=r[1]*k.sw+(r[3]*k.sw-pw)/2,r[2]*k.sh
    if v.from~="phone" then
        local g=1.18
        px,py,pw,ph=px-(g-1)*pw,py-(g-1)*ph,pw*g,ph*g
    end
    local s=pw/wide
    local tall=ph/s
    k.at(px,py,s,1)
    local label,paragraph,face,rect,width,fill=k.label,k.paragraph,k.face,k.rect,k.width,k.fill
    fill(-9,-9,wide+18,tall+18,{.02,.018,.028},34)
    fill(0,0,wide,tall,c.ink,26)
    -- The head of the page, in the logo's sky.
    fill(0,0,wide,96,c.headB,26) fill(0,60,wide,36,c.headB,0)
    fill(0,96,wide,3,c.accent,0)
    Incognito.show(k.image,fill,16,18,62)
    label(v.name,92,24,wide-108,c.headText,face(28,true))
    fill(92,64,10,10,if v.waiting then c.gold elseif v.pay then c.mint else c.muted,5)
    label(v.status,110,57,wide-126,c.headText,face(20))
    local y=114
    label(v.title,16,y,wide-32,c.white,face(28,true)) y+=36
    if v.place then label(v.place,16,y,wide-32,c.body,face(20)) y+=26 end
    if v.client then label(v.client,16,y,wide-32,c.muted,face(18)) y+=24 end
    if v.pay then
        y+=6
        fill(16,y,wide-32,62,c.panel,10)
        label(v.pay,28,y+7,wide-56,c.gold,face(24,true))
        label(v.extra,28,y+35,wide-56,c.muted,face(18))
        y+=72
    end
    -- Buttons sit at the bottom, where a thumb would be.
    local rows=#v.actions
    local foot=tall-34
    local first=foot-rows*48-2
    local f=face(20)
    local room=math.max(1,math.floor((first-y-(if v.said then 26 else 12))/25))
    if v.said then
        local n,part=1,""
        for word in v.text:gmatch("%S+") do
            local t=if part=="" then word else part.." "..word
            if n<room and part~="" and width(t,f)>wide-56 then n+=1 part=word else part=t end
        end
        fill(16,y+2,wide-32,n*25+16,c.tile,12)
        paragraph(v.text,28,y+10,wide-56,c.white,f,25,room)
    else paragraph(v.text,16,y+6,wide-32,c.body,f,25,room) end
    for i,a in ipairs(v.actions) do
        local at=first+(i-1)*48
        local main=i==1
        fill(16,at,wide-32,42,if main then c.main else c.tile,10)
        fill(24,at+7,if #a.key>2 then 72 else 32,28,if main then c.onMain else c.ink,6)
        local span=if #a.key>2 then 72 else 32
        label(a.key,24,at+10,span,if main then c.main else c.white,face(18,true),.5)
        label(a.label,24+span+12,at+9,wide-60-span,if main then c.onMain else c.white,face(20,true))
    end
    label(v.back..(if v.from=="phone" then "   Back to your phone" else "   Close"),16,foot+7,wide-32,c.muted,face(18))
end
