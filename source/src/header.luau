-- The band across every page: its name, what it is for and the number that
-- matters there. Below it, the keys that work right now.
local Theme=Theme or require("./theme")
local H={top=-38,height=146,bottom=846,foot=909}
function H.draw(v,k)
    local c=Theme.colors
    local rect,label,face,width,gradient=k.rect,k.label,k.face,k.width,k.gradient
    local y,h=H.top,H.height
    if Theme.gradient then
        rect(1392,y,48,h,c.headD,24) rect(1392,y+48,48,h-48,c.headD)
        gradient(0,y,360,h,c.headA,c.headB)
        gradient(360,y,600,h,c.headB,c.headC)
        gradient(960,y,456,h,c.headC,c.headD)
    else k.line(0,y+h,1440,y+h,c.rule) end
    local head=v.head
    if not head then return end
    local side=0
    if v.alert or v.conflict or head.number then
        local number,unit=head.number,head.unit
        local ink=c.headEnd
        if v.alert then number,unit=nil,nil end
        if v.alert then
            rect(1010,-10,387,88,c.ink,16)
            k.paragraph(v.alert,1030,6,350,c.red,face(20,true),27,2)
            side=400
        else
            local f=face(37,2)
            side=math.max(width(number or "",f),width(unit or "",face(20)))+30
            label(number,1397-460,0,460,ink,f,1)
            label(unit,1397-460,46,460,ink,face(20),1)
        end
    end
    label(head.title,43,-22,1354-side,c.headText,face(59,2))
    label(head.about,43,57,1354-math.min(side,460),c.headText,face(23))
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
