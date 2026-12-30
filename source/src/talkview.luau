local Theme=Theme or require("./theme")
-- A conversation on screen: who is talking and what they said on the left,
-- what you can say on the right. The middle stays clear for the two of you.
return function(t,k)
    local c=Theme.colors
    local label,face,rect,width=k.label,k.face,k.rect,k.width
    -- Edges of the real screen, measured in menu units.
    local screenL,screenR=-k.left/k.scale,(k.sw-k.left)/k.scale
    local l=math.max(screenL+32,-79)
    local r=math.min(screenR-32,1519)
    local gap=90
    local split=l+math.floor((r-l-gap)*.5)
    local x,w=split+gap,r-split-gap
    local row=61
    local n=#t.items
    local bottom=878
    local y=math.min(598,bottom-row*n)
    k.shade(y-150)

    k.part("words")
    local f=face(36,2)
    local name=math.min(width(t.name,f),(split-l)*.7)
    label(t.name,l,y,name+4,k.tone or c.accent,f)
    label(t.role..(if t.group then "   /   "..t.group else ""),l+name+16,y+13,split-l-name-16,c.muted,face(20))
    local big=face(32,true)
    local line='"'..t.prompt..'"'
    local below=k.paragraph(line,l,y+56,split-l,c.white,big,43,5)
    if t.revealed then label(t.revealed,l,below+12,split-l,c.mint,face(20,true)) end

    local own,notes=face(22),face(20,true)
    for i,item in ipairs(t.items) do
        local at=y+(i-1)*row
        local active=i==t.row
        k.mark("answer",i,active,function()
            local gy=k.glide("answer",at,.1)
            rect(x,gy,w,row,c.tile)
            rect(x,gy,5,row,c.accent)
        end)
        if not active and i<n and i+1~=t.row then k.line(x,at+row,r,at+row,c.rule) end
        local room=if item.note then width(item.note,notes)+24 else 0
        label('"'..item[1]..'"',x+22,at+16,w-44-room,if active then c.white else c.body,if active then face(22,true) else own)
        if item.note then
            label(item.note,x+w-22-room,at+18,room,if item.tone=="lead" then c.mint elseif item.tone=="money" then c.gold else c.muted,notes,1)
        end
    end

    k.part("frame")
    local g,h=face(20,true),face(20)
    local at=x
    local function key(what,does)
        local span=width(what,g)+24
        rect(at,898,span,32,c.tile,6)
        label(what,at,903,span,c.white,g,.5)
        label(does,at+span+10,903,200,c.muted,h)
        at+=span+width(does,h)+36
    end
    if t.hold=="RMB" then key("W / S","Choose") key("E","Say it") key("Let go","Walk away")
    elseif k.pad then key("D-pad","Choose") key(k.accept,"Say it") key(if t.hold and k.focus then "Let go of "..k.focus else k.back,"Walk away")
    else key("Up / Down","Choose") key("Enter","Say it") key("Backspace","Walk away") end
end
