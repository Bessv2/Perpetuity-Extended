-- Everything the mod keeps on screen while the menu is closed. Each item asks
-- the player's layout where it goes. The ones nobody moved stack on the right,
-- above everything GTA shows there: button prompts, texts, calls and the phone.
local Theme=Theme or require("./theme")
local H={}
-- VISE puts the top of a phone in the player's hand at 44.5% of the height.
local clear,ceiling=.42,.04
-- Stand-ins for the editor, so every item can be seen without waiting for it.
H.sample={
    notices={{title="New message from John Dog",body="Len Massey   /   Rusty Anchor",shortcut="Page Down",pay="$1,250 base   /   Up to $600 in bonuses",offer=true,signal="Contract"}},
    step={title="Rusty Anchor",text="Find Len Massey. Look from within 25 m or use binoculars."},
    siteCard={id="M7",owner="M7",title="Nova Auto Junkyard",action="Alerted",status="Leader active",remaining=8},
    takeover={title="Turf war",text="Fishing Shacks",time="2:54",kind="War"},
    boss={name="Len Massey",role="Contract target",health=.62},
    run={title="Crates to Ocean Beach Lab",text="1.4 km   /   Worth $1,400"},
    tail={title="Following Len Massey",level=.45,text="Stay out of sight for two stops."},
    heat={level=2,of=5,text="Rivals are watching the roads."},
    credit={amount="+$1,250"},
    ask="U",
    contact={name="Maya Cruz",disposition="Likes you"},
    diagnostic={"Nova Auto Junkyard","GTA tasks 3   /   Regroup no","Defenders 8   /   Reassigned 0   /   Raiders 0"},
}
function H.any(v)
    return v.step or v.takeover or v.boss or v.run or v.tail or v.heat or v.credit
end
function H.draw(v,k)
    local c=Theme.colors
    local rect,line,dot,label,paragraph,face,width=k.rect,k.line,k.dot,k.label,k.paragraph,k.face,k.width
    local arrange,sw,sh,base=k.arrange,k.sw,k.sh,k.scale
    -- Left and top are pixels on this screen. w and h are design units.
    local function at(id,left,top,w,h)
        if not arrange then k.at(left,top,base,1) return base,left,top end
        local l,t,s,a=arrange.place(id,left,top,w,h,sw,sh,base)
        if not l then return nil end
        k.at(l,t,s,a)
        return s,l,t,a
    end
    local function flows(id) return not arrange or (arrange.shown(id) or arrange.editing) and not arrange.moved(id) end
    local function card(w,h) rect(0,0,w,h,c.ink,14,.88) rect(0,0,4,h,c.accent) end
    local bottom=sh*(1-clear)/base
    local function stacked(id,w,h,draw)
        local free=flows(id)
        local s,l,t=at(id,sw-(w+29)*base,sh-(bottom+h)*base,w,h)
        if not s then return end
        k.reserve(l,t,h*s)
        draw(s,l,t)
        if free then bottom+=h*s/base+9 end
    end
    if v.contact then
        local p=v.contact
        local w=math.max(width(p.name,face(20,true)),width(p.disposition or "",face(18)))
        local h=if p.disposition then 46 else 22
        stacked("contact",w,h,function(s,l,t)
            local f=face(20,true)
            k.tag(p.name,l+w*s-width(p.name,f)*s,t,c.white,f)
            if p.disposition then
                local g=face(18)
                k.tag(p.disposition,l+w*s-width(p.disposition,g)*s,t+24*s,k.attitude(p.disposition),g)
            end
        end)
    end
    if v.ask then
        local prompt="Talk     "..v.ask.." or LT/L2 + D-pad Right"
        local span=width(prompt,face(21,true))+36
        stacked("ask",span,46,function()
            rect(0,0,span,46,c.ink,23,.82)
            label(prompt,0,11,span,c.white,face(21,true),.5)
        end)
    end
    if v.siteCard and (not v.diagnostic or v.arranging) then
        stacked("site",378,if v.siteCard.attackers then 145 else 119,function() k.site(v.siteCard) end)
    end
    if v.credit then
        stacked("credit",250,62,function()
            card(250,62)
            label("Last credit",20,10,210,c.muted,face(18))
            label(v.credit.amount,20,31,210,c.gold,face(22,true))
        end)
    end
    local mid=function(w) return (sw-w*base)/2 end
    if v.boss then
        local b=v.boss
        if at("boss",mid(460),26*base,460,58) then
            label(b.name,0,0,300,c.white,face(26,2))
            label(b.role,300,5,160,c.muted,face(18),1)
            rect(0,36,460,14,c.ink,7,.82)
            rect(2,38,math.max(2,456*math.clamp(b.health,0,1)),10,if b.health<.3 then c.red else c.accent,5)
        end
    end
    if v.takeover then
        local t=v.takeover
        if at("takeover",mid(380),104*base,380,68) then
            card(380,68)
            k.badge(t.kind,30,34,14)
            label(t.title,56,11,210,c.white,face(20,true))
            label(t.text,56,37,if t.time then 230 else 310,c.body,face(18))
            if t.time then label(t.time,280,20,84,c.white,face(26,2),1) end
        end
    end
    -- GTA keeps its help text in the top left. Start below it.
    if v.step then
        local s=v.step
        if at("step",29*base,sh*.27,372,104) then
            card(372,104)
            label(s.title,20,11,334,c.white,face(24,2))
            paragraph(s.text,20,44,336,c.body,face(18),23,2)
        end
    end
    if v.run then
        local r=v.run
        if at("run",29*base,sh*.27+114*base,372,72) then
            card(372,72)
            label(r.title,20,10,336,c.white,face(20,true))
            label(r.text,20,39,336,if r.warn then c.red else c.body,face(18))
        end
    end
    if v.tail then
        local q=v.tail
        if at("tail",29*base,sh*.27+278*base,372,86) then
            card(372,86)
            label(q.title,20,10,336,c.white,face(20,true))
            label(q.text,20,37,336,if q.level>=.6 then c.red else c.body,face(18))
            rect(20,68,332,6,c.rule,3)
            if q.level>0 then rect(20,68,math.max(6,332*q.level),6,if q.level>=.6 then c.red else c.accent,3) end
        end
    end
    if v.heat then
        local q=v.heat
        if at("heat",29*base,sh*.27+196*base,372,72) then
            card(372,72)
            label("Heat",20,10,90,c.white,face(20,true))
            for i=1,q.of do rect(110+48*(i-1),18,42,8,if i<=q.level then (if q.level>=4 then c.red else c.accent) else c.rule,4) end
            label(q.text,20,39,336,c.body,face(18))
        end
    end
    -- Only for finding problems, so it stays out of the messages' way.
    if v.diagnostic and at("diagnostic",29*base,sh*.27+374*base,464,140) then
        rect(0,0,464,140,c.ink,15,.91)
        for n,t in ipairs(v.diagnostic) do
            label(t,15,10+(n-1)*24,433,if n==1 then c.mint else c.body,face(if n==1 then 21 else 18,n==1))
        end
    end
    local list=v.notices or (v.toast and {v.toast})
    if list then
        local free,middle=flows("notices"),v.messages=="top"
        local under=(if v.takeover and flows("takeover") then 184 elseif v.boss and flows("boss") then 96 else 26)*base
        local s,l,t,a=at("notices",if middle then mid(470) else sw-(470+29)*base,if middle then under else sh-(bottom+114)*base,470,114)
        if s and free and middle then
            k.notices(list,0,function(w,offset,h,opacity,dx)
                k.at((sw-w*s)/2,under+(offset-h)*s-dx*s,s,opacity*a)
            end,(sh*clear-under)/s)
        elseif s then
            local right=free or l+235*s>sw/2
            local up=free or t+57*s>sh/2
            if free and s>base then
                -- Bigger cards may use the room above the other items, never more.
                s=math.max(base,math.min(s,(sh-8*base-bottom*base)/114))
                if arrange and arrange.boxes then arrange.boxes.notices={sw-29*base-470*s,sh-bottom*base-114*s,470*s,114*s} end
            end
            local first=bottom*base/s
            k.notices(list,first,function(w,offset,h,opacity,dx)
                local x,y
                if free then x,y=sw-29*base-(w-dx)*s,sh-offset*s
                else
                    -- Offset counts up from the first card, wherever the player put it.
                    x=if right then l+(470-w+dx)*s else l-dx*s
                    y=if up then t+114*s-(offset-first)*s else t+(offset-h-first)*s
                end
                k.at(x,y,s,opacity*a)
                k.reserve(x,y,h*s)
            end,if free then sh*(1-ceiling)/s else nil)
        end
    end
    k.at(0,0,base,1)
end
-- The editor: outlines, the chosen item and the keys. It keeps clear of what is being moved.
function H.edit(v,k)
    local a,c=k.arrange,Theme.colors
    local base,sw,sh=k.scale,k.sw,k.sh
    local item=a.items[a.index]
    local id=item[1]
    for i,r in ipairs(a.items) do
        local b=a.boxes[r[1]]
        if not b then continue end
        local on=i==a.index
        k.at(b[1],b[2],1,if a.shown(r[1]) then 1 else .45)
        local g,t=if on then 6*base else 2*base,if on then 3 else 1
        local tone=if on then c.accent else c.muted
        k.line(-g,-g,b[3]+g,-g,tone,t) k.line(-g,b[4]+g,b[3]+g,b[4]+g,tone,t)
        k.line(-g,-g,-g,b[4]+g,tone,t) k.line(b[3]+g,-g,b[3]+g,b[4]+g,tone,t)
    end
    local b=a.boxes[id]
    local low=not b or b[2]+b[4]/2<sh/2
    local w,h=1150,190
    k.at((sw-w*base)/2,if low then sh-(h+40)*base else 40*base,base,1)
    k.rect(0,0,w,h,c.ink,12,.97) k.rect(0,0,w,5,c.accent)
    k.label("Arrange your screen",28,20,520,c.muted,k.face(20,true))
    k.label(a.index.." of "..#a.items,900,20,222,c.muted,k.face(20),1)
    k.label(item[2],28,46,480,c.white,k.face(37,2))
    k.label(if a.problem then a.problem else item[3],28,94,1094,if a.problem then c.red else c.body,k.face(20))
    local x=520
    for _,m in ipairs({{"Move",nil},{"Size",a.size(id).."%"},{"Opacity",a.alpha(id).."%"}}) do
        local on=a.mode==m[1]
        local text=m[1]..(if m[2] then "  "..m[2] else "")
        local span=k.width(text,k.face(20,true))+28
        k.rect(x,52,span,34,if on then c.main else c.tile,8)
        k.label(text,x,59,span,if on then c.onMain else c.white,k.face(20,true),.5)
        x+=span+8
    end
    k.label(if a.shown(id) then "Shown" else "Hidden",x+6,59,1122-x-6,if a.shown(id) then c.mint else c.muted,k.face(20,true),1)
    local keys=if v.buttons then {{"D-pad",a.mode},{v.buttons.tabs,"Item"},{v.buttons.mode,"Mode"},{v.buttons.hide,"Hide"},{v.buttons.focus,"Reset"},{v.buttons.stick,"Reset all"},{v.buttons.accept,"Save"},{v.buttons.back,"Cancel"}}
        else {{"Arrows",a.mode},{"Tab","Next item"},{"Space","Mode"},{"H","Hide"},{"R","Reset"},{"Delete","Reset all"},{"Enter","Save"},{"Backspace","Cancel"}}
    x=28
    for _,q in ipairs(keys) do
        local f,g=k.face(18,true),k.face(18)
        local n=k.width(q[1],f)+18
        k.rect(x,136,n,32,c.tile,7)
        k.label(q[1],x,142,n,c.white,f,.5)
        k.label(q[2],x+n+8,142,150,c.body,g)
        x+=n+8+k.width(q[2],g)+20
    end
    k.at(0,0,base,1)
end
return H
