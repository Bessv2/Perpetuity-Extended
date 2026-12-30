local Theme=Theme or require("./theme")
-- The walkthrough's caption. Over the camera it is two bars, like a cutscene.
-- Without one, the state map fills the middle. Over the menu it is one card.
return function(t,k)
    local c=Theme.colors
    local label,paragraph,face,rect=k.label,k.paragraph,k.face,k.rect
    local function keys(x,y)
        local function key(name,what)
            local f,g=face(20,true),face(20)
            local w=k.width(name,f)+24
            local all=w+10+k.width(what,g)
            x-=all
            rect(x,y,w,34,c.tile,6)
            label(name,x,y+6,w,c.white,f,.5)
            label(what,x+w+10,y+6,all-w,c.body,g)
            x-=28
        end
        key(if k.pad then k.back else "Backspace","End")
        key(if k.pad then k.accept else "Enter",if t.last then "Finish" else "Next")
    end
    local function steps(x,y,w)
        local gap=10
        local each=(w-gap*(t.count-1))/t.count
        for i=1,t.count do rect(x+(i-1)*(each+gap),y,each,4,if i<=t.index then c.accent else c.tile,2) end
    end
    if t.tab then
        rect(26,650,1388,226,c.ink,14)
        rect(26,650,1388,4,c.accent)
        k.part("words")
        label(t.title.."   /   "..t.index.." of "..t.count,58,672,600,c.muted,face(20))
        label(t.heading,58,704,1300,c.white,face(40,2))
        paragraph(t.text,58,762,850,c.body,face(24),32,3)
        k.part("card")
        keys(1382,822)
        return
    end
    local sw,sh,s,left,top=k.sw,k.sh,k.scale,k.left,k.top
    local function bar(y,h,a) k.fill(0,y,sw,h,c.ink,a) end
    local upper,lower=top+42*s,top+686*s
    -- The map clears slowly over the finished shot, and covers a cut quickly.
    local cover=k.glide("map",if t.map then 1 else 0,if t.map then .15 else .5)
    if cover>0 then
        bar(0,sh,cover)
        k.over(cover)
        local project=k.locator(330,58,780,612,1.56)
        local function pin(p,color,name)
            local x,y=project(p)
            k.dot(x,y,11,c.ink) k.dot(x,y,8,color)
            if name then
                local f=face(22,true)
                local w=k.width(name,f)+26
                local px=math.clamp(x-w/2,340,1100-w)
                rect(px,y-56,w,36,c.ink,8) label(name,px,y-49,w,c.white,f,.5)
            end
        end
        if t.meX and t.place then pin({x=t.meX,y=t.meY},c.mint) end
        pin({x=t.x or t.meX,y=t.y or t.meY},if t.place then c.accent else c.mint,t.place or "You are here")
        k.over(1)
    end
    bar(0,upper,1)
    bar(lower,sh-lower,1)
    label(t.title,40,-14,700,c.white,face(28,2))
    label(t.index.." of "..t.count,1100,-10,300,c.muted,face(20),1)
    steps(40,24,1360)
    k.part("words")
    label(t.heading,40,708,1360,c.white,face(43,2))
    paragraph(t.text,40,768,880,c.body,face(24),32,3)
    if t.place and not t.map then label(t.place,1000,722,400,c.muted,face(20),1) end
    k.part("frame")
    keys(1400,836)
end
