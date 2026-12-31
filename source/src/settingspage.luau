local Theme=Theme or require("./theme")
-- The Options pages. The list is on the left. The right side explains the
-- chosen row and, where seeing helps more than reading, shows it.
return function(v,k)
    local c=Theme.colors
    local rect,line,dot,label,paragraph,face,width=k.rect,k.line,k.dot,k.label,k.paragraph,k.face,k.width
    local white,body,muted,rule,panel,tile=c.white,c.body,c.muted,c.rule,c.panel,c.tile
    local mint,gold,red,pink=c.mint,c.gold,c.red,c.accent
    local small=k.small
    local s,at=v.settings,v.selected
    local features=v.featureGroups
    local kit=k.kit
    local lit=not v.tabs
    local note,sub,name=face(18),face(20),face(26,2)
    local function chevron(x,y,ink) line(x-7,y-8,x,y,ink,2.4) line(x,y,x-7,y+8,ink,2.4) end
    if v.cards then
        -- One card for each page: what it is for and how it is set now.
        for i,r in ipairs(s) do
            local x,cy=43+687*((i-1)%2),138+148*math.floor((i-1)/2)
            local hot=i==at and lit
            local title,text,quiet=kit.card(x,cy,667,132,if hot then "hot" elseif i==at then "on" else nil,18)
            rect(x+22,cy+34,64,64,if hot then c.onMain elseif i==at then c.ink else c.panel,14)
            k.symbol(if r.id=="gameplay" then 7 else r.id,x+54,cy+66,if hot then c.main else pink,if hot then c.onMain elseif i==at then c.ink else c.panel)
            label(r.name,x+108,cy+16,300,title,face(31,2))
            label(r.now,x+400,cy+22,220,if hot then title elseif r.warn then gold else mint,face(18,true),1)
            paragraph(r.about,x+108,cy+60,500,text,note,24,2)
            chevron(x+640,cy+80,quiet)
        end
        return
    end
    if features then
        local list,group={},1
        for n,first in ipairs(v.featureStarts) do
            list[n]={features[first],tostring((v.featureStarts[n+1] or #s+1)-first)}
            if at>=first then group=n end
        end
        kit.pills(43,130,list,group)
        local first=v.featureStarts[group]
        for i=first,(v.featureStarts[group+1] or #s+1)-1 do
            local r=s[i]
            local fy=204+90*(i-first)
            local hot=i==at and lit
            local title,text=kit.card(43,fy,1354,80,if hot then "hot" elseif r[4] then "off" else nil)
            label(r[1],67,fy+8,900,title,name)
            if i==at then
                local said=v.featureNote or r[3]
                paragraph(said,67,fy+38,1180,text,note,20,2)
            else label(r.short,67,fy+43,1180,text,note) end
            kit.switch(1298,fy+20,r[2]=="On","f"..i,hot)
        end
        return
    end
    -- Seven rows at a time, with the chosen one kept near the middle.
    local rows=7
    local first=math.clamp(at-3,1,math.max(1,#s-rows+1))
    for i=first,math.min(#s,first+rows-1) do
        local r=s[i]
        local ry=134+100*(i-first)
        local hot=i==at and lit
        local title,text=kit.card(43,ry,770,90,if hot then "hot" elseif i==at then "on" else nil)
        if r.danger and not hot then title=red end
        label(r[1],67,ry+13,430,title,name)
        label(r.short,67,ry+50,430,text,note)
        local value=r[2]
        if r.kind~="info" and (value=="On" or value=="Off") then kit.switch(714,ry+25,value=="On",r.id,hot)
        elseif r.kind=="open" then chevron(786,ry+45,text)
        elseif r.kind=="info" and r.good~=nil then
            dot(780,ry+45,7,if r.good then mint else gold)
            label(value,512,ry+34,250,if r.good then body else gold,note,1)
        elseif i==at and v.editing then
            local span=width(value,sub)+40
            rect(738-span,ry+23,span,44,c.onMain,12)
            label(value,738-span,ry+34,span,c.main,sub,.5)
            line(724-span,ry+37,716-span,ry+45,title,2.4) line(716-span,ry+45,724-span,ry+53,title,2.4)
            chevron(762,ry+45,title)
        else label(value,512,ry+33,277,if hot then title elseif r.danger then red else body,sub,1) end
    end
    if #s>rows then
        rect(822,134,5,690,rule,2.5,.6)
        rect(822,134+690*(first-1)/#s,5,690*rows/#s,muted,2.5)
    end
    local opt=s[at]
    label(opt[1],852,138,536,white,if width(opt[1],face(43,2))>536 then face(31,2) else face(43,2))
    local nextY=paragraph(opt[3],853,200,534,body,small,29,7)
    local id=opt.id
    if v.lookProblem then paragraph(v.lookProblem,853,nextY+12,534,gold,small,29,2) return end
    if id=="theme" or id=="accent" then
        -- The whole menu is the preview. These are the colors to look for.
        local x=853
        local names=if id=="theme" then Theme.themes else Theme.accents
        for _,name in ipairs(names) do
            local f=face(21,true)
            local span=width(name,f)+30
            if x+span>1387 then x=853 nextY+=58 end
            local on=name==opt[2]
            rect(x,nextY+25,span,50,if on then c.main else tile,11)
            label(name,x,nextY+38,span,if on then c.onMain else body,f,.5)
            x+=span+9
        end
        for i,q in ipairs({{"Highlight",c.accent},{"Selected",c.focus},{"Money",c.gold},{"Good news",c.mint},{"Warning",c.red}}) do
            rect(853,nextY+106+38*(i-1),46,24,q[2],5)
            label(q[1],915,nextY+106+38*(i-1),400,body,small)
        end
        return
    end
    if id=="arrange" then
        -- A small screen with the usual places marked.
        local top=nextY+30
        rect(853,top,534,300,c.ink,6) rect(853,top,534,300,tile,6,.6)
        for _,q in ipairs({{12,80,118,34,"Next step"},{195,10,144,20,"Target health"},{208,40,118,24,"Takeover status"},{402,34,120,36,"Site status"},{378,78,144,40,"Messages"}}) do
            rect(853+q[1],top+q[2],q[3],q[4],panel,4) rect(853+q[1],top+q[2],3,q[4],pink)
            label(q[5],853+q[1]+8,top+q[2]+q[4]/2-11,q[3]-12,body,face(18))
        end
        rect(865,top+212,86,76,rule,4,.5)
        label("GTA map",865,top+240,86,muted,face(18),.5)
        return
    end
    if id=="menuKey" or id=="menuPad" then
        local x=853
        for _,key in ipairs(if id=="menuKey" then v.hotkeys else v.pads) do
            local span=if #key>12 then 256 elseif #key<=3 then 72 elseif #key<7 then 96 else 140
            if x+span>1387 then x=853 nextY+=58 end
            local on=key==opt[2]
            rect(x,nextY+25,span,50,if on then c.main else tile,11)
            label(key,x,nextY+37,span,if on then c.onMain else body,face(21,true),.5)
            x+=span+9
        end
        label(if id=="menuKey" then "Current key" else "Current shortcut",853,nextY+103,230,muted,small)
        label(if id=="menuKey" then v.activeKey else v.activePad,1089,nextY+103,297,white,small,1)
        return
    end
    if opt.kind=="open" or opt.kind=="info" or opt.kind=="restart" or opt.kind=="tour" or opt.kind=="offers" or id=="motion" then return end
    if id=="route" or id=="summary" then
        rect(853,nextY+30,534,112,c.ink,17) rect(853,nextY+30,5,112,pink)
        local a,b=if id=="route" then "GPS set" else "Len Massey is done",
            if id=="route" then "Search near Rusty Anchor" else "Fee $1,250. Unseen +$300. Missed $300: someone else got hurt."
        if opt[2]=="Off" then label("Off",853,nextY+72,534,muted,small,.5)
        else
            label(a,879,nextY+44,480,white,face(23,true))
            paragraph(b,879,nextY+76,490,body,face(20),25,2)
        end
        return
    end
    -- Preview follows the description, even for the one-line settings. A plain
    -- switch has nothing to show, and its own row already says On or Off.
    if not ({opacity=1,nameRange=1,nameSize=1,nameHeight=1,names=1,who=1,sites=1,easy=1,discovered=1,receipts=1,searchTips=1,texts=1,chat=1,sounds=1,diagnostics=1,alerts=1})[id] then return end
    k.shift(math.min(0,nextY+33-461))
    label("Preview",853,461,228,white,face(22,true))
    label(opt[2],1077,458,310,if opt[2]=="On" then mint elseif opt[2]=="Off" then muted else pink,face(24,true),1)
    line(853,498,1387,498,rule)
    local x=1120
    local by={}
    for _,r in ipairs(s) do by[r.id]=r end
    local slide=({opacity={(v.opacity-.2)/.8,"20%","100%"},nameRange={((tonumber(opt[2]:match("%d+")) or 15)-15)/45,"15 m","60 m"},
        nameSize={(v.nameSize-70)/60,"70%","130%"},nameHeight={(v.nameHeight+20)/80,"-20","+60"}})[id]
    if slide or id=="names" or id=="who" then
        rect(853,520,534,165,c.ink,17)
        if by.names[2]=="Off" and id~="nameSize" and id~="nameHeight" then
            label("Floating names are off",854,590,532,muted,small,.5)
        else
            local all,target=by.who[2]=="Everyone nearby",by.who[2]=="Contract targets"
            if id=="nameHeight" then for _,d in ipairs({-1,1}) do line(x+188*d,650,x+235*d,650,muted,2) end end
            k.names({{name=if all then "Maya Cruz" else "Noel Pierre",owner=if all then "Civilian" else "S4S",
                info=if all then "Civilian / Met" elseif target then "Under escort" else "San4San / Captain",
                job=target,disposition=if all then "Likes you" else "Hates you"}},x,650,v.opacity)
        end
        if slide then
            rect(874,707,492,7,rule,3.4)
            rect(874,707,492*slide[1],7,pink,3.4)
            dot(874+492*slide[1],711,12,white)
            label(slide[2],865,734,115,muted,face(18))
            label(slide[3],1262,734,115,muted,face(18),1)
        end
    elseif id=="sites" or id=="easy" or id=="discovered" then
        rect(853,522,534,211,c.ink,17)
        for _,d in ipairs({-174,-75,35,151}) do line(x+d,526,x+d+44,729,rule,8) end
        line(857,652,1383,573,rule,11)
        line(857,725,1383,646,rule,7)
        if id~="easy" then
            Emblems.mask(955,660,19,{.32,.87,1},c.ink,rect,dot,line)
            if id=="sites" then k.badge("Planned",x,610,20) end
            if opt[2]:find("^All") then
                Emblems.draw("M7",1034,569,19,k.colors.M7,rect,dot,line)
                Emblems.draw("Crew",1280,650,19,mint,rect,dot,line)
            end
        elseif opt[2]=="On" then Emblems.target(x,628,27,white,rect,dot,line)
        else
            rect(x-83,545,166,166,gold,83,.34)
            dot(x,628,19,gold)
            label("?",x-18,613,36,c.ink,face(28,true),.5)
        end
    else
        local sample=({receipts={"BuckMe","Last credit   +$120"},searchTips={"Search area","Look for the person in the letter."},
            texts={"John Dog","Neutralize Len Massey at Status Auto Imports.","I'll do it   /   Who are they?   /   Not now"},
            chat=({Everything={"John Dog","I have eleven screens on and I can't find my glasses.","On your head?   /   Check the cameras"},
                ["Jobs and tips"]={"John Dog","The police have taken an interest in your driving.","Thanks, John"}})[opt[2]] or {"John Dog","It's gone quiet out there. Is it done?","It's done"},
            sounds={"Menu open","New message from John Dog","Promotion, loss or revenge"},
            diagnostics={"Nova Auto Junkyard","GTA tasks 3   /   Regroup no","Defenders 8   /   Reassigned 0   /   Raiders 0"}})[id]
        if opt[2]=="Off" then label("Hidden during play",854,556,532,muted,small,.5)
        elseif id=="alerts" then k.siteCard(925,522)
        elseif sample then
            rect(853,522,534,if sample[3] then 140 else 104,c.ink,17)
            for i,t in ipairs(sample) do label(t,881,543+34*(i-1),480,if i==1 then white elseif id=="receipts" then gold else body,if i==1 then face(23,true) else face(20)) end
        end
    end
end
