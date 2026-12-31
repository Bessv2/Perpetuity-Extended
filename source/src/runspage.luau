local Theme=Theme or require("./theme")
-- The Runs tab. Product on the left, buyers on the right, the four steps of the
-- selected run and the ways to start it.
return function(v,k)
    local c=Theme.colors
    local rect,label,paragraph,face,width,kit=k.rect,k.label,k.paragraph,k.face,k.width,k.kit
    local white,body,muted,gold,red,mint,accent=c.white,c.body,c.muted,c.gold,c.red,c.mint,c.accent
    local small,sub=face(18),face(20)
    local r=v.runs
    if r.off then
        label("Runs are switched off",43,138,900,white,face(43,2))
        paragraph("Turn on Drug runs in Options, under Gameplay. Your product and heat are kept as they were.",43,200,760,body,face(23),31,4)
        return
    end
    local lit=not v.tabs
    label("Your product",43,138,320,white,face(29,2))
    local y=180
    for i,p in ipairs(r.rows) do
        local on=i==r.sel and not r.active
        local hot=on and lit and r.pane=="product"
        local title,text,quiet
        if on then k.mark("product",i,true,function() kit.card(43,k.glide("product",y,.1),320,91,if hot then "hot" else "on") end) end
        if hot then title,text,quiet=c.onMain,c.onMain,c.onMain
        else
            if not on then kit.card(43,y,320,91) end
            title,text,quiet=if p.cap==0 then muted else white,if p.cap==0 then muted else body,muted
        end
        local room=280-(if p.value~="" then width(p.value,small)+12 else 0)
        label(p.name,63,y+11,room,title,face(26,2))
        label(p.value,163,y+15,180,text,small,1)
        label(p.place..(if p.more then " + "..p.more.." more" else ""),63,y+43,280,quiet,small)
        if p.cap and p.cap>0 then
            rect(63,y+72,280,7,if hot then c.onMain else c.rule,3.5,if hot then .35 else 1)
            if p.have>0 then rect(63,y+72,math.max(7,280*math.min(1,p.have/p.cap)),7,if hot then c.onMain else accent,3.5) end
        end
        y+=103
    end
    y+=8
    label("Working for you",43,y,320,white,face(26,2)) y+=36
    local shown=0
    for _,p in ipairs(r.working) do
        if y>770 or shown==3 then break end
        shown+=1
        label(p.name,43,y,170,white,face(20,true)) label(p.time,203,y+1,160,muted,small,1)
        label(p.text,43,y+25,320,body,small)
        y+=57
    end
    if #r.working>shown and y<815 then label("and "..(#r.working-shown).." more",43,y,320,muted,small) y+=26 end
    if r.last and y<=770 then
        label(r.last.name,43,y,170,white,face(20,true))
        label(if r.last.lost then "Lost the load" else "Made "..r.lastPay,203,y+1,160,if r.last.lost then red else mint,small,1)
        label(r.last.text,43,y+25,320,body,small)
        y+=57
    elseif #r.working==0 and y<790 then
        y=paragraph("Nobody yet. Free recruits can drive for you, for about half the money.",43,y,320,muted,small,23,if y>760 then 2 else 3)+4
    end
    if r.owed>0 and y<818 then label("You owe the supplier "..r.debt,43,816,320,gold,small) end

    if r.road and not r.active then
        label("Nothing in your car",394,138,900,white,face(29,2))
        kit.card(394,180,1003,150)
        paragraph(r.note or "The people out selling for you are on the left, with how long until they're back.",422,208,940,body,face(23),31,3)
        return
    end
    if not r.steps then
        label("Choose a buyer",394,138,900,white,face(29,2))
        kit.card(394,180,1003,150)
        paragraph(r.note or "",422,208,940,body,face(23),31,4)
        return
    end
    if r.active or #r.buyers==0 then
        label(if r.active then "On the road" else "Rival shipment",394,138,900,white,face(29,2))
        kit.card(394,180,1003,130,"on")
        label(r.title,422,202,940,white,face(37,2))
        label(if r.active then (if r.now==1 then "Pick up the load first." else "The load is with you.") else r.rows[r.sel].place,422,256,940,body,face(23))
    else
        label("Choose a buyer",394,138,900,white,face(29,2))
        for i,b in ipairs(r.buyers) do
            local by=180+90*(i-1)
            local on=i==r.buyer
            local hot=on and lit and r.pane=="buyer"
            if on then k.mark("buyer",i,true,function() kit.card(394,k.glide("buyer",by,.1),1003,78,if hot then "hot" else "on") end) else kit.card(394,by,1003,78) end
            local title,text=if hot then c.onMain else white,if hot then c.onMain else body
            label(b.label,418,by+11,560,title,face(26,2))
            label(b.note,418,by+44,560,if hot then text else muted,small)
            label(string.format("%.1f km",b.km),990,by+27,100,text,sub,1)
            label(b.risk,1120,by+27,130,if hot then text elseif b.risk=="High risk" then red elseif b.risk=="Medium risk" then gold else body,sub)
            label(b.price,1250,by+20,123,if hot then title else gold,face(31,2),1)
        end
    end
    kit.steps(394,486,1003,r.strip,r.now or 1)
    local span=if #r.buttons==1 then 1003 else 491
    for i,t in ipairs(r.buttons) do
        local why=r.why[i]
        local hot=lit and r.pane=="act" and (r.act==i or #r.buttons==1)
        kit.button(394+512*(i-1),600,span,t,if hot and why then why else r.tell[i],if hot then "hot" else nil,why,t=="Call it off" or t=="Lose the load?")
    end
    label("What could go wrong",394,730,480,white,face(26,2))
    local extra=if r.error then r.error elseif r.loan then r.loan else r.crewText
    paragraph(r.wrong,394,764,if extra then 470 else 1003,muted,small,24,3)
    if extra then
        label(if r.error then "That didn't work" elseif r.loan then "On credit" else "If you send crew",906,730,480,if r.error then gold else white,face(26,2))
        paragraph(extra,906,764,491,if r.error then gold else muted,small,24,3)
    end
end
