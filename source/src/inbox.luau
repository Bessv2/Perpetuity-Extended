-- Contracts: your jobs on the left, John's letter in the middle, what the job
-- pays on the right, and the two answers under it.
local Theme=Theme or require("./theme")
return function(v,k)
    local c=Theme.colors
    local rect,dot,line,label,paragraph,face,width,kit=k.rect,k.dot,k.line,k.label,k.paragraph,k.face,k.width,k.kit
    local white,body,muted,gold,red,mint,accent,rule=c.white,c.body,c.muted,c.gold,c.red,c.mint,c.accent,c.rule
    local pane=v.pane
    local small,sub=face(18),face(20)
    label("Your jobs",43,138,200,white,face(29,2))
    if v.row and v.total>#v.inbox then label((v.first+v.selected-1).." of "..v.total,243,144,120,muted,small,1) end
    local says={Offer="Waiting for your answer",Active="In progress"}
    local tone={Offer=accent,Active=mint,Completed=muted}
    for i,r in ipairs(v.inbox) do
        local y=180+(i-1)*110
        local on=i==v.selected
        local hot=on and pane=="list"
        local title,text,quiet=white,body,muted
        if on then k.mark("job",i,true,function() kit.card(43,k.glide("job",y,.1),320,100,if hot then "hot" else "on") end) else kit.card(43,y,320,100) end
        if hot then title,text,quiet=c.onMain,c.onMain,c.onMain end
        local pay=if r.pay then width(r.pay,face(26,2))+14 else 0
        label(r.name,63,y+13,280-pay,title,face(26,2))
        label(r.pay,243,y+13,100,if hot then title else gold,face(26,2),1)
        label(r.place or "Contract "..r.num,63,y+45,280,quiet,small)
        label(says[r.status] or r.status,63,y+69,280,if hot then title else tone[r.status] or gold,face(18,true))
    end
    local ny=180+#v.inbox*110+8
    if ny<800 then
        local lines=math.floor((838-ny-30)/22)
        if v.nextJob then label(v.nextJob,43,ny,320,body,face(20,true)) ny+=30 lines-=1 end
        local hint=v.jobHint or (if #v.inbox<4 then "Jobs you take, finish or miss stay here, newest first." else nil)
        if hint and lines>0 then ny=paragraph(hint,43,ny,320,muted,small,22,math.min(3,lines))+10 end
        if ny<800 then label(v.credit,43,ny,320,muted,small) end
        if ny<776 and v.review then label(v.review,43,ny+26,320,gold,face(20,true)) end
    end

    -- The letter gets whatever room the steps and buttons leave.
    local strip=v.primary and v.answer and v.answer.strip
    local bottom=if strip then 599 elseif v.primary then 706 else 832
    local paper=Theme.paper
    local onPaper,quiet,sign=body,muted,accent
    if paper then onPaper,quiet,sign=c.paperText,c.paperMuted,c.paperSign end
    rect(394,136,623,bottom-136,if paper then c.paper else c.ink,16)
    if not v.opening then paragraph(v.empty,422,166,567,onPaper,face(23),32,4)
    else
        k.contact(422,154)
        label(v.broker,486,152,300,if paper then onPaper else white,face(29,2))
        label(v.subject,486,184,390,quiet,small)
        local q=v.scroll
        local f,leading=sub,27
        local room=bottom-222-20
        local capacity=math.floor((room-30)/leading)
        if q.capacity~=capacity or q.scale~=k.scale or q.font~=f or q.text~=v.opening[1] or q.closed~=v.closing or q.aside~=v.aside or q.enclosure~=v.enclosure or q.pen~=onPaper then
            q.capacity,q.pen,q.enclosure,q.aside,q.scale,q.font,q.text,q.closed=capacity,onPaper,v.enclosure,v.aside,k.scale,f,v.opening[1],v.closing
            local rows={}
            local function push(s,tint,align,space) table.insert(rows,{s,tint,align,space=space}) end
            local function passage(text,tint,align,brief)
                local part=""
                if k.shown then text=k.shown(text) end
                for gap,word in text:gmatch("(%s*)(%S+)") do
                    local t=if part=="" then word else part..gap..word
                    -- Briefs separate the directions from the backstory with two spaces.
                    -- Preserve John's deliberate spacing and the stacked outgoing sign-off.
                    local split=gap:find("\n",1,true) or (brief and gap:find("  ",1,true))
                    if part~="" and (split or width(t,f)>559) then
                        push(part,tint,align,split and not align)
                        part=word
                    else part=t end
                end
                if part~="" then push(part,tint,align,true) end
            end
            local function letter(p)
                for i=1,3 do if p[i]~="" then passage(p[i],onPaper) end end
                if p==v.opening and v.aside then passage(v.aside,onPaper) end
                passage(p[4],sign,if p.outgoing then 1 else nil)
                if p==v.opening and v.enclosure then passage(v.enclosure,onPaper,nil,true) end
            end
            letter(v.opening)
            if v.closing then
                push("",rule)
                push("Completion",sign,nil,true)
                letter(v.closing)
            end
            -- Fit even the densest window. Keep the same rhythm as it scrolls.
            local breaks,peak=0,1
            for i=1,#rows-1 do
                if rows[i].space then breaks+=1 end
                if i>=capacity and rows[i-capacity+1].space then breaks-=1 end
                peak=math.max(peak,breaks)
            end
            q.gap=math.min(11,math.floor((room-leading*capacity)/peak))
            q.rows=rows q.last=math.max(0,#rows-capacity)
            q.at=math.clamp(q.at,0,q.last)
        end
        local y=222
        for i=q.at+1,math.min(#q.rows,q.at+capacity) do
            local row=q.rows[i]
            if row[2]==rule then line(422,y+12,989,y+12,quiet)
            else (k.plain or label)(row[1],422,y,567,row[2],f,if row[3] then 1 else nil) end
            y+=leading+(if row.space then q.gap else 0)
        end
        if q.last>0 then
            -- The bar turns bright while Up and Down scroll the letter.
            local tall=bottom-222-18
            local thumb=math.max(28,tall*capacity/#q.rows)
            rect(1002,222,5,tall,quiet,2.5,.25)
            rect(1002,222+(tall-thumb)*q.at/q.last,5,thumb,if pane=="text" then sign else quiet,2.5)
            label("Line "..(q.at+1).." of "..#q.rows,840,184,149,if pane=="text" then sign else quiet,small,1)
        end
    end

    local x,w=1045,352
    local j=v.contract
    local y=138
    if j then
        local f=face(43,2)
        if width(j.name,f)>w then f=face(31,2) end
        label(j.name,x,y,w,white,f)
        y+=54
        label(j.site,x,y,w,body,face(20,true)) y+=26
        label(j.group..", "..j.distance.." away",x,y,w,body,sub) y+=26
        if j.tier then label("Tougher than most: "..(j.tier+1).."x health, better aim",x,y,w,muted,if width("Tougher than most: "..(j.tier+1).."x health, better aim",sub)>w then small else sub) y+=26 end
        if j.memory then y=paragraph(j.memory,x,y,w,muted,small,21,2) end
        line(x,y+8,x+w,y+8,rule,2) y+=22
        local function item(name,amount,shade)
            label(name,x,y,amount and w-96 or w,body,if width(name,sub)>w-(if amount then 96 else 0) then small else sub)
            if amount then label(amount,x+w-120,y,120,shade,face(20,true),1) end
            y+=31
        end
        item("Fee",j.base,gold)
        for _,s in ipairs(j.extras) do
            local pay,name=s:match("^(%+%$[%d,]+)%s+([^%s].*)$")
            local lost=s:match("^Lost%s+/%s+(.*)$")
            if lost then item(lost,"Lost",red) elseif pay then item(name,pay,gold) else item(s) end
        end
        y+=10
        label(if v.primary then "You could earn" else "Earned",x,y+12,190,white,face(22,true))
        label(j.total,x+162,y,190,gold,face(43,2),1)
        y+=66
    elseif v.place then
        label(v.row.name,x,y,w,white,if width(v.row.name,face(43,2))>w then face(31,2) else face(43,2)) y+=54
        y=paragraph(v.place,x,y,w,body,sub,26,2)+6
        if v.amount then
            line(x,y+4,x+w,y+4,rule,2) y+=20
            label(v.outcome or (if v.row.hunt then "Paid" elseif v.street then "Street" else "Base"),x,y+12,if v.outcome then w else w-160,white,face(20,true))
            if not v.outcome then label("$"..v.amount,x+w-190,y,190,gold,face(43,2),1) end
            y+=56
            if not v.outcome then label(v.count.." of 2 bonuses",x,y,w,muted,sub) y+=36 end
        end
    end
    local free=math.floor((bottom-y-34)/24)
    if v.answer and free>0 then
        label(v.answer.title,x,y+2,w,accent,face(22,true))
        paragraph(v.answer.body,x,y+32,w,body,if free>3 then sub else small,24,math.min(free,6))
    elseif (v.assessment or (v.pending and not j)) and free>0 then
        paragraph(v.assessment or v.pending,x,y+6,w,if v.pending then gold else muted,sub,26,math.min(free,5))
    end
    if not v.primary then return end
    if strip then kit.steps(394,630,1002,strip,v.answer.at) end
    local picked=pane=="actions" and v.choice
    local tell=v.tell or {}
    local list=if v.retrySpawn then {{v.primary,tell[1]},{"Retry spawn",tell[2]},{v.secondary,tell[3],true}} else {{v.primary,tell[1]},{v.secondary,tell[3],true}}
    local gap=20
    local span=(1002-gap*(#list-1))/#list
    for i,b in ipairs(list) do
        kit.button(394+(span+gap)*(i-1),727,span,b[1],b[2],if picked==i-1 then "hot" else nil,nil,b[3] and b[1]~="Not now")
    end
end
