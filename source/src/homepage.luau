-- Home: what needs you on the left, what it means and what you can do on the right.
local Theme=Theme or require("./theme")
return function(v,k)
    local c=Theme.colors
    local rect,label,paragraph,face,width,kit=k.rect,k.label,k.paragraph,k.face,k.width,k.kit
    local h=v.home
    local small=face(18)
    label(if h.rows[1].id=="quiet" then "Right now" else "What needs you",43,138,460,c.white,face(29,2))
    for i,r in ipairs(h.rows) do
        local y=180+108*(i-1)
        local on=i==h.at
        local hot=on and not h.act
        local title,text=c.white,c.body
        if on then k.mark("home",i,true,function() kit.card(43,k.glide("home",y,.1),480,98,if hot then "hot" else "on") end) else kit.card(43,y,480,98) end
        if hot then title,text=c.onMain,c.onMain end
        rect(61,y+23,52,52,if hot then c.onMain else c.panel,13)
        k.symbol(r.tab,87,y+49,if hot then c.main elseif r.hot then c.red else c.accent,if hot then c.onMain else c.panel)
        local room=374
        if r.time then
            local f=face(20,true)
            local w=width(r.time,f)
            label(r.time,505-w-2,y+18,w+2,if hot then title elseif r.hot then c.red else c.gold,f)
            room-=w+14
        end
        local f=face(26,2)
        label(r.name,131,y+15,room,title,if width(r.name,f)>room then face(23,2) else f)
        label(r.line,131,y+53,374,text,small)
    end
    local r=h.rows[h.at]
    local x,w=563,834
    label(r.name,x,136,w,c.white,face(43,2))
    label(r.line,x,190,w,if r.hot then c.red else c.gold,face(22,true))
    paragraph(r.text,x,226,w,c.body,face(23),31,3)
    for i,a in ipairs(r.acts) do
        kit.button(x,334+121*(i-1),w,a.name,a.about,if h.act==i then "hot" else nil)
    end
    label("Where you stand",x,690,w,c.white,face(26,2))
    for i,q in ipairs(h.facts) do
        local a=x+212*(i-1)
        rect(a,730,198,98,c.ink,14)
        label(q[1],a+16,742,170,c.white,if width(q[1],face(31,2))>170 then face(26,2) else face(31,2))
        label(q[2],a+16,788,172,c.muted,small)
    end
end
