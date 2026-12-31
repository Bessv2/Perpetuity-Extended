-- The band across every page: its sections and the number that matters there.
-- Below the page, the keys that work right now.
local Theme=Theme or require("./theme")
local H={top=-38,band=38,height=146,bottom=846,foot=909}
function H.draw(v,k)
    local c=Theme.colors
    local rect,label,face,width,gradient=k.rect,k.label,k.face,k.width,k.gradient
    local y,h=H.band,H.top+H.height-H.band
    if Theme.gradient then
        rect(1392,y,48,h,c.headD)
        gradient(0,y,360,h,c.headA,c.headB)
        gradient(360,y,600,h,c.headB,c.headC)
        gradient(960,y,456,h,c.headC,c.headD)
    else k.line(0,y+h,1440,y+h,c.rule) end
    local head=v.head
    if not head then return end
    local x=40
    if v.sections then
        local f=face(18,true)
        local function key(name)
            local w=math.max(36,width(name,f)+18)
            rect(x,y+17,w,36,c.tile,9) label(name,x,y+24,w,c.white,f,.5)
            return w
        end
        x+=key(k.sections[1])+10
        x=k.kit.pills(x,y+11,v.sections,v.section,false,true)+4
        x+=key(k.sections[2])
    end
    local room=1397-x-24
    if v.alert then
        local f=if width(v.alert,face(20,true))<=room-32 then face(20,true) else face(18)
        local w=math.min(room,width(v.alert,f)+32)
        rect(1397-w,y+13,w,44,c.ink,14) label(v.alert,1397-w+16,y+24,w-32,c.red,f)
        return
    end
    if not head.number then return end
    local f,g=face(26,2),face(18)
    local n=width(head.number,f)
    if n>room then f=face(23,2) n=math.min(room,width(head.number,f)) end
    local u=head.unit and width(head.unit,g) or 0
    if n+12+u<=room and u>0 then
        label(head.unit,1397-u-2,y+27,u+2,c.headEnd,g)
        label(head.number,1397-u-14-n-2,y+20,n+2,c.headEnd,f)
    else label(head.number,1397-n-2,y+20,n+2,c.headEnd,f) end
end
-- hints: {key, verb}. primary: {key, verb, hot}, drawn from the right.
function H.keys(hints,primary,note,k)
    local c=Theme.colors
    local rect,label,face,width=k.rect,k.label,k.face,k.width
    local f,vf=face(18,true),face(20)
    local function key(x,name,fill,ink)
        local arrows=k.pad and (name=="Up" or name=="Down" or name=="Left" or name=="Right" or name=="Left / Right" or name=="Up / Down" or name=="D-pad")
        local w=if arrows then 36 else math.max(36,k.keyWidth(name,f)+20)
        rect(x,859,w,36,fill,9)
        if arrows then
            local function arm(s,a,b,p,q) rect(x+a,859+b,p,q,if name=="D-pad" or name:find(s,1,true) then ink else c.muted,1) end
            arm("Up",13,4,10,9) arm("Down",13,23,10,9) arm("Left",4,13,9,10) arm("Right",23,13,9,10)
            rect(x+13,872,10,10,if name=="D-pad" then ink else c.muted)
        else k.keyText(name,x,866,w,ink,f,fill) end
        return w
    end
    local right=1397
    for i=#primary,1,-1 do
        local p=primary[i]
        local bold=face(22,true)
        local kw=math.max(36,k.keyWidth(p[1],f)+20)
        local w=kw+width(p[2],bold)+34
        right-=w
        if p[3] then rect(right,853,w,48,c.main,14) else rect(right,853,w,48,c.tile,14) end
        key(right+6,p[1],if p[3] then c.onMain else c.ink,if p[3] then c.main else c.white)
        label(p[2],right+kw+18,864,w,if p[3] then c.onMain else c.white,bold)
        right-=14
    end
    if note then
        local w=math.min(width(note,vf),560)
        right-=w
        label(note,right,866,w,c.muted,vf)
        right-=20
    end
    local x=43
    for _,q in ipairs(hints) do
        local w=(if k.pad then 36 else math.max(36,k.keyWidth(q[1],f)+20))+12+width(q[2],vf)
        if x+w>right then break end
        local kw=key(x,q[1],c.tile,c.white)
        label(q[2],x+kw+12,866,right-x-kw-12,c.body,vf)
        x+=kw+12+width(q[2],vf)+34
    end
end
return H
