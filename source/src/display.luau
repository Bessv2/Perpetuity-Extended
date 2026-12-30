-- All open screens share a 1440 x 900 design area centered in the live viewport.
-- Rendering is read-only. Only the game tick talks to native game functions.
local Display={}
local palette=Theme.colors
local white,body,muted=palette.white,palette.body,palette.muted
local ink,panel,tile,rule=palette.ink,palette.panel,palette.tile,palette.rule
local mint,gold,red=palette.mint,palette.gold,palette.red
local focusBlue,main,onMain=palette.focus,palette.main,palette.onMain
local pink,lilac=palette.accent,palette.lilac
-- Family colors are made for dark pages. Leave them out of text on paper or a button.
local plainInk={[ink]=true,[onMain]=true,[palette.paperText]=true,[palette.paperMuted]=true,[palette.paperSign]=true,[palette.headEnd]=true}
local night,slate,highlight,hairline=ink,panel,tile,rule
local signalColor={War=red,Planned=red,Takeover=mint,Down=gold,Objectives={1,.57,.24},Contract=gold,Pinned={.32,.87,1},Intel={.91,.89,.79}}
local officerPerk={Cautious="Spots threats from farther away",Hotheaded="Spots threats sooner",
    Loyal="Stronger on defense",Bold="Stronger in turf wars",Resourceful="Brings in extra family funds"}
local questioning={Cautious="Wants a way out",Hotheaded="Talks when you stay calm",
    Loyal="Protects their own first",Bold="Respects a straight question",Resourceful="Everything has a price"}
local scarlet=palette.scarlet
local symbolPrefix={Cross="",Circle="",["A/Cross"]="A/",["B/Circle"]="B/"}
local colors={Crew=mint,S4S={1,.46,.73},M7={.99,.62,.26},Kingfishers={.27,.77,1},
    FinalChapter={.74,.60,1},Kolt={.93,.87,.37},Polilla={.26,.85,.86},PTT={.64,.86,.33},
    Guardia={.54,.62,1},Independent={.87,.86,.84},Vacant={.45,.52,.59}}
-- Preserve family colors in mixed sentences, including both sides of disputes.
local names={}
function Display.useGroups(groups)
    table.clear(names) names.s4s=colors.S4S
    for id,g in pairs(groups) do
        if id~="Vacant" and colors[id] then names[g.label:lower()]=colors[id] end
    end
end
local function mentions(s)
    local lower=s:lower()
    local hits
    for name,color in pairs(names) do
        local at=1
        while true do
            local a,b=lower:find(name,at,true)
            if not a then break end
            at=b+1
            if (a==1 or not lower:sub(a-1,a-1):match("%w")) and not lower:sub(at,at):match("%w") then
                hits=hits or {}
                table.insert(hits,{a,b,color})
            end
        end
    end
    if hits and #hits>1 then table.sort(hits,function(a,b) return a[1]<b[1] end) end
    return hits
end
local tabs={[1]="Contracts",[2]="Runs",[3]="Crew",[4]="Map",[5]="People",[6]="News",[7]="Options"}
local categories={"All","Gangs","Civilians","Animals","Dead","Rivals","Leads"}
local categoryWidths={60,92,113,106,82,92,94}
Display.order={1,3,4,2,5,6,7}
Display.tabCount=#Display.order
Display.noticeCount=4
local sites=components.siteView
local shore,landColor,coastline,landBands=sites.shore,sites.land,sites.coastline,sites.bands
local fontCache={}
local function font(ui,px,bold)
    if not ui.load_font then return nil end
    local key=if bold==2 then 1000+px elseif bold then -px else px
    if fontCache[key]==nil then
        local file=if bold==2 then "BarlowCondensed-Bold.ttf" elseif bold then "Inter-SemiBold.ttf" else "Inter-Regular.ttf"
        local ok,id=pcall(ui.load_font,"PerpetuityExtendedFonts/"..file,px)
        fontCache[key]=if ok and id then id else false
        -- VISE has 32 font places. Resized screen items can use them up, so
        -- take the closest size already loaded instead of the default font.
        if not fontCache[key] then
            local gap
            for k,v in pairs(fontCache) do
                if v and (k>1000)==(key>1000) and (k<0)==(key<0) and (not gap or math.abs(k-key)<gap) then
                    gap=math.abs(k-key) fontCache[key]=v
                end
            end
        end
    end
    local id=fontCache[key]
    if id and ui.measure_text("M",id)>0 then return id end
    return nil
end

local function still(_,to) return to end
local function nothing() end
local function paint(ui,v,angle)
    if not v.open and not v.toast and not v.notices and not v.tags and not v.contact and not v.talk and not v.ask and not v.siteCard and not v.diagnostic and not v.tour and not v.app and not Hud.any(v) then return end
    local sw,sh=ui.viewport_size()
    if sw<320 or sh<200 then return end
    local scale=math.min(sw*.90/1440,sh*.845/900)
    local left,top=(sw-1440*scale)/2,(sh-900*scale)/2
    -- The menu adds a rail beside the page. Squarer screens get the narrow one.
    local menu=v.open and not v.arranging
    local railSpan=if sw/sh<1.5 then Navigation.narrow else Navigation.wide
    if menu then
        scale=math.min(sw*(if railSpan==Navigation.narrow then .97 else .9354)/(1440+railSpan),sh*.889/947)
        left=(sw-(1440+railSpan)*scale)/2+railSpan*scale
        top=(sh-947*scale)/2-Header.top*scale
    end
    local alpha=if v.open or v.talk then 1 else v.opacity or 1
    local soft=Theme.icons and not menu
    -- Set by the recorder in motion.luau. What stays on screen in play is drawn without it.
    local glide,part=ui.glide or still,ui.part or nothing
    local marks={}
    -- A highlight that glides from row to row, under the text of every row.
    local function mark(id,i,active,draw)
        if i==1 and ui.hold then marks[id]=ui.hold(2) end
        if not active then return end
        if marks[id] then ui.fill(marks[id],draw) else draw() end
    end
    local function rect(x,y,w,h,c,r,a)
        -- The new looks have crisp corners. Circles and pills stay round.
        if r and not soft and not menu and r>5 and r*2<math.min(w,h)-.5 then r=5 end
        ui.draw_rect(left+x*scale,top+y*scale,w*scale,h*scale,c[1],c[2],c[3],(a or 1)*alpha,(r or 0)*scale)
    end
    -- Says whether VISE drew the picture file.
    local function image(path,x,y,w,h)
        return ui.draw_image~=nil and ui.draw_image(path,left+x*scale,top+y*scale,w*scale,h*scale,1,1,1,alpha)==true
    end
    local function dot(x,y,r,c) rect(x-r,y-r,r*2,r*2,c,r) end
    local function line(x,y,u,z,c,thick)
        ui.draw_line(left+x*scale,top+y*scale,left+u*scale,top+z*scale,c[1],c[2],c[3],alpha,math.max(1,(thick or 1)*scale))
    end
    -- Limit near-identical sizes across tabs. VISE has 32 custom font slots.
    local function face(n,bold)
        if bold==2 then
            n=if n<=24 then 23 elseif n<=27 then 26 elseif n<=30 then 29 elseif n<=34 then 31 elseif n<=40 then 37 elseif n<=50 then 43 else 59
        elseif bold then
            n=if n<20 then 18 elseif n<=21 then 20 elseif n<=23 then 22 elseif n<=26 then 24 elseif n<=30 then 28 elseif n<=36 then 32 elseif n<=40 then 37 else 42
        else
            n=if n<=19 then 18 elseif n<=21 then 20 elseif n<=24 then 23 else 26
        end
        return font(ui,math.clamp(math.floor(n*scale+.5),10,128),bold)
    end
    local small,normal,strong,big=face(23),face(26),if soft then face(28,true) else face(31,2),if soft then face(39,true) else face(43,2)
    local function heading(n) return if soft then face(n,true) else face(n*1.12,2) end
    local function gradient(x,y,w,h,a,b)
        -- Whole pixels, so two blends side by side meet without a seam.
        local from,to=math.floor(left+x*scale+.5),math.floor(left+(x+w)*scale+.5)
        if ui.draw_rect_gradient then ui.draw_rect_gradient(from,top+y*scale,to-from,h*scale,a[1],a[2],a[3],alpha,b[1],b[2],b[3],alpha,0)
        else rect(x,y,w,h,a) end
    end
    local function width(s,f) return ui.measure_text(s,f)/scale end
    local function fit(s,span,f)
        if width(s,f)<=span then return s end
        local function shorten(n)
            while n>0 and n<#s and math.floor(string.byte(s,n+1)/64)==2 do n-=1 end
            return s:sub(1,n).."..."
        end
        local lo,hi=0,#s
        while lo<hi do
            local n=math.ceil((lo+hi)/2)
            if width(shorten(n),f)<=span then lo=n else hi=n-1 end
        end
        return shorten(lo)
    end
    -- Small, texture-free silhouettes sized for the radar key, headers and alerts.
    local function badge(kind,x,y,r,owner)
        local c=signalColor[kind] or owner or white
        local u=r/16
        dot(x,y,r+2,night)
        dot(x,y,r,if kind=="War" or kind=="Planned" then scarlet else c)
        if kind=="War" then
            for sign=-1,1,2 do
                local d=sign*u
                line(x-6*d,y+9*u,x+5*d,y-9*u,white,2.6*u)
                line(x+4*d,y-7*u,x+10*d,y-3*u,white,4*u)
                line(x+2*d,y-4*u,x+8*d,y,white,3*u)
            end
        elseif kind=="Planned" then
            rect(x-2*u,y-10*u,4*u,12*u,white,u)
            dot(x,y+7*u,2.4*u,white)
        elseif kind=="Intel" then
            dot(x,y-5*u,4.5*u,night)
            rect(x-8*u,y+u,16*u,7*u,night,3*u)
        elseif kind=="Takeover" then
            dot(x,y,13*u,night)
            line(x,y+u,x,y-6*u,c,2.5*u)
            line(x-u,y-u,x+5*u,y+3*u,c,2.5*u)
        elseif kind=="Objectives" then
            line(x,y-9*u,x,y+2*u,night,3*u)
            dot(x,y+8*u,2*u,night)
        elseif kind=="Down" then
            rect(x-6*u,y-10*u,2.6*u,20*u,night)
            rect(x-4*u,y-9*u,12*u,9*u,night)
        elseif kind=="Pinned" then
            dot(x,y-3*u,8*u,night)
            line(x-4*u,y+2*u,x+u,y+10*u,night,3*u)
            line(x+4*u,y+2*u,x-u,y+10*u,night,3*u)
            dot(x,y-3*u,3*u,c)
        elseif kind=="Contract" then
            rect(x-10*u,y-7*u,20*u,14*u,night,1)
            line(x-10*u,y-6*u,x,y+u,c,2*u) line(x,y+u,x+10*u,y-6*u,c,2*u)
        else
            rect(x-8*u,y-4*u,16*u,12*u,night)
            line(x-9*u,y-3*u,x+u,y-9*u,night,3*u) line(x-u,y-9*u,x+9*u,y-3*u,night,3*u)
            rect(x-5*u,y,10*u,8*u,c)
            rect(x-5*u,y+3*u,10*u,1.6*u,night)
        end
    end
    local onBlue=false
    -- Change names once, on whole text. A line cut from it is already changed.
    local function shown(s)
        return if Display.show and not v.naming then Display.show(s) else s
    end
    local bare=false -- descriptions of settings: no family colors
    local function plain(s,x,y,w,c,f,align)
        if not s or s=="" then return end
        -- Keep family-colored names legible on white selections in both palettes.
        local hits=if plainInk[c] or bare or onBlue and menu then nil else mentions(s)
        s=fit(s,w,f)
        if align then x+=(w-width(s,f))*align end
        local function draw(a,b,tone)
            if b<a then return end
            local px=x+(if a==1 then 0 else width(s:sub(1,a-1),f))
            local r,g,bv=tone[1],tone[2],tone[3]
            if onBlue and menu then r,g,bv=onMain[1],onMain[2],onMain[3]
            elseif onBlue then
                if tone==white or tone==ink or tone==night then r,g,bv=1,1,1
                elseif tone==muted or tone==body or tone==lilac then r,g,bv=.87,.93,1
                else r,g,bv=.68+.32*r,.68+.32*g,.68+.32*bv end

            end
            ui.draw_text(math.floor(left+px*scale),math.floor(top+y*scale),s:sub(a,b),r,g,bv,alpha,f)
        end
        local start=1
        if hits then
            for _,h in ipairs(hits) do
                if h[1]>#s then break end
                draw(start,h[1]-1,c)
                draw(h[1],h[2],h[3])
                start=h[2]+1
            end
        end
        draw(start,#s,c)
    end
    local function label(s,x,y,w,c,f,align) plain(shown(s),x,y,w,c,f,align) end
    local function paragraph(s,x,y,w,c,f,row,limit,align)
        s=shown(s)
        local n,part=1,""
        local hits=mentions(s)
        if hits then
            for _,h in ipairs(hits) do
                s=s:sub(1,h[1]-1)..s:sub(h[1],h[2]):gsub(" ","\1")..s:sub(h[2]+1)
            end
        end
        for gap,word in s:gmatch("(%s*)(%S+)") do
            if hits then word=word:gsub("\1"," ") end
            local t=if part=="" then word else part..gap..word
            if n<limit and part~="" and width(t,f)>w then
                plain(part,x,y,w,c,f,align)
                y+=row n+=1 part=word
            else part=t end
        end
        plain(part,x,y,w,c,f,align)
        return y+row
    end
    local function attitude(d)
        if d=="Hates you" or d=="Dislikes you" or d=="Rival" then return red end
        if d=="Likes you" or d=="Respects you" then return mint end
        return body
    end
    -- The overlay font may lack PlayStation glyphs. Reserve the same space for either shape.
    local function keyWidth(key,f)
        local prefix=symbolPrefix[key]
        if prefix then return if prefix=="" then 24 else width(prefix,f)+27 end
        return width(key,f)
    end
    local function keyText(key,x,y,w,c,f,bg)
        local prefix=symbolPrefix[key]
        if not prefix then label(key,x,y,w,c,f,.5) return end
        local span=keyWidth(key,f)
        x+=(w-span)/2
        if prefix~="" then label(prefix,x,y,span-24,c,f) end
        x+=span-12 y+=12
        if key=="Cross" or key=="A/Cross" then
            line(x-8,y-8,x+8,y+8,c,3.5)
            line(x-8,y+8,x+8,y-8,c,3.5)
        else
            dot(x,y,11,c)
            dot(x,y,7.5,bg)
        end
    end
    if v.app then
        return JohnView(v.app,{sw=sw,sh=sh,rect=rect,label=label,paragraph=paragraph,face=face,width=width,image=image,
            at=function(x,y,s,a) left,top,scale,alpha=x,y,s,a end,
            fill=function(x,y,w,h,c,r) ui.draw_rect(left+x*scale,top+y*scale,w*scale,h*scale,c[1],c[2],c[3],alpha,(r or 0)*scale) end})
    end
    if v.talk then
        return TalkView(v.talk,{glide=glide,part=part,mark=mark,sw=sw,left=left,scale=scale,rect=rect,line=line,label=label,paragraph=paragraph,face=face,width=width,
            tone=colors[v.talk.owner],pad=v.buttons~=nil,accept=v.buttons and v.buttons.accept,back=v.buttons and v.buttons.back,focus=v.buttons and v.buttons.focus,
            shade=function(y)
                local a=math.max(0,top+y*scale)
                if ui.draw_rect_gradient then
                    local m=a+(sh-a)*.42
                    ui.draw_rect_gradient(0,a,sw,m-a,night[1],night[2],night[3],0,night[1],night[2],night[3],.9,1)
                    ui.draw_rect(0,m,sw,sh-m,night[1],night[2],night[3],.9,0)
                else
                    for i=1,20 do ui.draw_rect(0,a+i*6*scale,sw,6*scale,night[1],night[2],night[3],.044*i,0) end
                    ui.draw_rect(0,a+126*scale,sw,sh-a-126*scale,night[1],night[2],night[3],.88,0)
                end
            end})
    end
    -- Placement uses pixel coordinates so a crowded group stays readable at low resolutions.
    local function tagText(s,x,y,c,f)
        x=math.floor(x+.5) y=math.floor(y+.5)
        local d=math.max(1,math.floor(scale+.5))
        ui.draw_text(x-d,y-d,s,0,0,0,alpha*.72,f)
        ui.draw_text(x+d,y+d,s,0,0,0,alpha*.97,f)
        ui.draw_text(x,y,s,c[1],c[2],c[3],alpha,f)
    end
    -- Keep a name out of the alert column and the interaction controls.
    local occupied={}
    local function reserve(x,y,h)
        table.insert(occupied,{left=x-6,top=y-4,bottom=y+h+4})
    end
    local function nameplates(tags)
        -- Size and offset are screen-space controls. Keep the lens, line of
        -- sight, distance checks and subject coordinates independent.
        local size=(v.nameSize or 90)/100
        local lift=(v.nameHeight or 0)*scale
        local title=font(ui,math.max(10,math.floor(math.max(13,18*scale)*size+.5)),true)
        local caption=font(ui,math.max(10,math.floor(math.max(11,14*scale)*size+.5)),false)
        local row=math.max(12,math.ceil(math.max(16,21*scale)*size))
        local height=row*2+3
        local used={}
        local function free(x,y,r)
            if x-r<4 or x+r>sw-4 or y<4 or y+height>sh-4 then return false end
            for _,u in ipairs(used) do
                if math.abs(x-u.x)<r+u.half and math.abs(y-u.y)<height then return false end
            end
            return true
        end
        for _,t in ipairs(tags) do
            if not (t.x and t.y and t.x>0 and t.x<1 and t.y>0 and t.y<1) then continue end
            local name=t.name
            local info=(if t.job then "Target / " else "")..t.info
            local tone=if t.job then gold else colors[t.owner] or body
            local attitudeText=t.disposition
            local wa=ui.measure_text(name,title)
            local wb=ui.measure_text(info,caption)
            local wc=if attitudeText then ui.measure_text(attitudeText,caption)+math.ceil(14*scale*size) else 0
            local half=math.min((sw-16)/2,math.ceil(math.max(wa,wb+wc)/2)+6)
            local x,y=t.x*sw,t.y*sh-lift
            local origin=math.clamp(y-height-5,5,sh-height-5)
            local mid=math.clamp(x,half+5,sw-half-5)
            local px,py
            -- First try the same height beside a neighbor. Raise only as far as necessary.
            local step=(half+6)*(if mid<sw/2 then -1 else 1)
            for _,dir in ipairs({-1,1}) do
                for n=0,#used do
                    local a=origin+dir*n*height
                    if a<4 or a+height>sh-4 then break end
                    local limit=sw-4-half
                    for _,b in ipairs(occupied) do
                        if a+height>b.top and a<b.bottom then limit=math.min(limit,b.left-half) end
                    end
                    local anchor=math.min(mid,limit)
                    if free(anchor,a,half) then px=anchor
                    elseif anchor+step<=limit and free(anchor+step,a,half) then px=anchor+step
                    elseif anchor-step<=limit and free(anchor-step,a,half) then px=anchor-step end
                    if px then py=a break end
                end
                if px then break end
            end
            if not py then continue end
            table.insert(used,{x=px,y=py,half=half})
            if px~=mid or py~=origin then
                local tip=if py>origin then py-3 else py+height-3
                local edge=math.clamp(x,px-half+9,px+half-9)
                local dist=math.min(1,row/math.max(1,math.abs(y-tip),math.abs(x-edge)))
                ui.draw_line(edge,tip,edge+(x-edge)*dist,tip+(y-tip)*dist,tone[1],tone[2],tone[3],alpha*.76,1)
            end
            tagText(name,px-wa/2,py,if t.job then gold else white,title)
            tagText(info,px-(wb+wc)/2,py+row,tone,caption)
            if attitudeText then tagText(attitudeText,px+(wb+wc)/2-ui.measure_text(attitudeText,caption),py+row,attitude(attitudeText),caption) end
            if t.job and t.focus and x>15 and x<sw-15 and y>2 and y<sh-10 then
                for _,d in ipairs({-1,1}) do ui.draw_line(x+7*d*size,y,x,y+5*size,gold[1],gold[2],gold[3],alpha,2*size) end
            end
        end
    end
    if v.tour and not v.open then
        alpha=1
        return TourView(v.tour,{glide=glide,part=part,over=function(a) alpha=a end,sw=sw,sh=sh,scale=scale,left=left,top=top,rect=rect,dot=dot,label=label,paragraph=paragraph,face=face,width=width,
            pad=v.pad,accept=v.buttons and v.buttons.accept,back=v.buttons and v.buttons.back,
            fill=function(x,y,w,h,c,a) ui.draw_rect(x,y,w,h,c[1],c[2],c[3],a,0) end,
            locator=function(x,y,w,h,z) return sites.locator(rect,line,label,face,muted,x,y,w,h,z) end})
    end
    if not v.open or v.arranging then
        alpha=1
        local kit
        kit={arrange=Display.arrange,sw=sw,sh=sh,scale=scale,rect=rect,line=line,dot=dot,label=label,paragraph=paragraph,face=face,width=width,
            reserve=reserve,tag=tagText,attitude=attitude,badge=badge,
            at=function(x,y,s,a) left,top,scale,alpha=x,y,s,a end,
            site=function(info) sites.draw(info,face,width,rect,dot,line,label,Emblems,colors,night,white,body,mint,red,gold) end,
            notices=function(list,bottom,anchor,limit) Display.noticeFit=Notices.draw(list,Display.noticeCount,bottom,face,width,rect,line,label,paragraph,badge,anchor,limit) end}
        if v.arranging then
            ui.draw_rect(0,0,sw,sh,.008,.012,.028,.42,0)
            Hud.draw(setmetatable({arranging=true},{__index=Hud.sample}),kit)
            Hud.edit(v,kit)
            return
        end
        Hud.draw(v,kit)
        alpha=v.opacity or 1
        if v.tags then nameplates(v.tags) end
        return
    end
    part("back")
    ui.draw_rect(0,0,sw,sh,.008,.012,.028,.52,0)
    part("frame")
    local section=heading(29)
    local function headingFit(text,x,y,span,fg,size,align)
        local f=heading(size)
        text=shown(text)
        if width(text,f)>span then f=heading(math.max(17,math.floor(size*span/width(text,f)))) end
        plain(text,x,y,span,fg,f,align)
    end
    -- The window: the rail on the left, then the page in the space the pages have always used.
    rect(-railSpan-1,Header.top-1,1442+railSpan,Header.foot-Header.top+2,rule,25,.78)
    rect(-railSpan,Header.top,1440+railSpan,Header.foot-Header.top,night,24)
    rect(0,Header.top+Header.height,1440,Header.foot-Header.top-Header.height,panel,24)
    rect(0,Header.top+Header.height,1440,48,panel) rect(0,Header.foot-48,48,48,panel)
    do
        local a,b,q=left,top,if railSpan==Navigation.narrow then .58 else 1
        left-=(railSpan-(if q<1 then 4 else 8))*scale top+=(Header.top+(if q<1 then 8 else 0))*scale
        scale*=q
        Brand({rect=rect,dot=dot,line=line,night=night,white=white,label=label,face=face,image=image},q<1)
        scale/=q left,top=a,b
    end
    local pad=v.buttons
    local find=v.people and v.find
    local confirm=if pad then pad.accept else "Enter"
    local back=if pad then pad.back elseif v.naming then "Esc" else "Backspace"
    local parts={rail=railSpan,rect=rect,dot=dot,line=line,label=label,paragraph=paragraph,face=face,width=width,gradient=gradient,glide=glide,
        keyWidth=keyWidth,keyText=keyText,pad=pad~=nil,confirm=confirm}
    local kit=Controls(parts)
    Navigation.draw(v,tabs,Display.order,parts)
    do
        local prev,nextTab=(if pad then pad.tabs else "Q / E"):match("(%w+)%s*/%s*(%w+)")
        local x=-railSpan+(if railSpan==Navigation.narrow then 24 else 22)
        for _,s in ipairs({prev or "Q",nextTab or "E"}) do
            rect(x,859,36,36,tile,9) label(s,x,866,36,white,face(18,true),.5) x+=46
        end
        if railSpan~=Navigation.narrow then label("Change tab",x,867,180,muted,face(18)) end
    end
    Header.draw(v,parts)
    -- Say which keys work. Whatever Enter presses is the one in the accent color.
    local hints,primary,note={},{},nil
    local function keycap(key,verb,hot)
        if not verb then return end
        table.insert(if hot==nil then hints else primary,{key,verb,hot})
    end
    if v.tabs then
        keycap("Up / Down","Change tab") keycap(confirm,"Open "..tabs[v.tab],true)
    elseif v.inbox then
        if v.pane=="payment" then keycap(confirm,"Review payment",true)
        elseif v.pane=="review" then
            keycap(if v.secondarySelected then "Left" else confirm,v.paid,not v.secondarySelected)
            keycap(if v.secondarySelected then confirm else "Right",v.retry,v.secondarySelected==true)
        elseif v.pane=="text" then
            keycap("Up / Down",if v.scroll.last>0 then "Scroll" else "Move") keycap("Left","Jobs")
            if v.primary then keycap(confirm,"Answer",true) end
        elseif v.pane=="actions" then
            keycap("Left / Right","Choose") keycap("Up",if v.scroll.last>0 then "Read the letter" else "Tabs")
        elseif v.pane=="list" then keycap("Up / Down","Job") keycap("Right",if v.primary then "Answer" else "Read the letter")
        elseif v.total>0 then keycap("Up","Jobs") end
        if v.review and v.pane~="payment" and v.pane~="review" then keycap("Down",v.review) end
    else
        if v.atlas then
            if v.atlas.selectedSite then keycap("Up / Down","Site") keycap("Right","Owners")
            else keycap("Up / Down","Owner") keycap("Left","Sites") end
        elseif v.tree then
            if v.tree.focus then keycap("Up / Down",v.nav) keycap("Left","Sites")
            elseif v.tree.operation then
                keycap("Up / Down",v.nav)
                if not v.tree.crew then keycap("Left","Raid") end
                keycap("Right","Officers")
            end
        elseif v.runs then
            if v.nav then keycap(if v.across then "Left / Right" else "Up / Down",v.nav) end
            if not pad and not v.runs.off then keycap("H","How runs work") end
        elseif v.naming then
            if pad then keycap("D-pad","Move") else keycap("Backspace","Erase") end
        elseif v.team then
            if v.team.cash and v.team.cash.picking then
                if not v.team.cash.confirm then keycap("Up / Down","Amount") end
            elseif v.team.cursor then keycap("Down","Open") else keycap("Up / Down","Move") end
            if not v.team.posting and not v.team.manage and not (v.team.cash and v.team.cash.picking) then keycap("Left / Right","Section") end
        elseif v.inspect then
            if v.selectHit then keycap("Up / Down","Choose hit") else keycap("Left / Right","Rotate") keycap("Up / Down","Zoom") end
        elseif v.nav then
            local across=v.editing or v.filterCursor or (find and find.col and find.enabled and not find.choices)
            keycap(if across then "Left / Right" elseif v.cards then (if pad then "D-pad" else "Arrows") else "Up / Down",v.nav)
            if v.featureGroups then keycap("Left / Right","Group") end
            if v.people and v.filterCursor then keycap("Down","Results")
            elseif v.people and not (find and find.col) then keycap("Left / Right","Category") end
            if find and not v.filterCursor and not find.col and v.first==1 and v.selected==1 then keycap("Up","Sort and filter") end
        elseif v.secondary then keycap("Left / Right","Choose") end
        if v.runs and #(v.runs.buttons or {})>0 and v.runs.pane=="act" then -- the button on the page shows the key
        elseif v.primary and v.secondary then
            keycap(if v.secondarySelected then "Left" else confirm,v.primary,not v.secondarySelected)
            keycap(if v.secondarySelected then confirm else "Right",v.secondary,v.secondarySelected==true)
        elseif v.primary then keycap(confirm,v.primary,true)
        elseif not v.primary then note=v.foot end
    end
    keycap(back,v.back)
    Header.keys(hints,primary,note,parts)

    part("body")
    local function rail(x,y,h,n,start,total)
        if not total or total<=n then return end
        local thumb=math.max(28,h*n/total)
        rect(x-1,glide("rail"..x,y+(h-thumb)*(start-1)/(total-n),.14),5,thumb,muted,3,.65)
    end
    local function listRow(i,selected,y,w,h,inactive)
        local active=selected==i
        onBlue=active and not v.tabs and not inactive
        local lit=onBlue
        if menu then
            if active then mark("row",i,true,function() kit.card(40,glide("row",y,.1),w,h,if lit then "hot" else "on") end)
            else
                if i==1 then mark("row",1,false) end
                kit.card(40,y,w,h)
            end
            return active
        end
        mark("row",i,active,function()
            local y=glide("row",y,.1)
            rect(40,y,w,h,if lit then (if soft then focusBlue else tile) else if soft then tile else panel,13)
            if lit and not soft then rect(40,y,6,h,pink) end
        end)
        if active then
            if not soft then onBlue=false end
        elseif i+1~=selected then rect(59,y+h+2,w-33,1,muted,0,.22) end
        return active
    end
    local function pages(x,w,n)
        local unit=if v.ops then "sites" elseif v.people then (if n==1 then "person" else "people") else (if n==1 then "story" else "stories")
        label(if n==v.total then n.." "..unit else v.first.." - "..(v.first+n-1).." of "..v.total.." "..unit,x,140,w,white,face(29,2))
    end
    local function locator(x,y,w,h,z)
        return sites.locator(rect,line,label,face,muted,x,y,w,h,z)
    end
    if v.order then return components.orders.draw(v.order,rect,line,dot,label,paragraph,face,headingFit,colors,locator,ink,white,muted,body,rule,mint,gold,red) end
    if v.legend then return MapKey(v.legend,rect,dot,line,label,face,colors,night,white,body,muted,rule,badge) end
    if v.atlas or v.ops then return Atlas(v,rect,dot,line,label,face,heading,colors,landBands,coastline,shore,landColor,night,rule,white,muted,pink,badge,paragraph,width,rail,listRow,signalColor,mint,gold,body,locator) end
    if v.naming then return personnel.crewName.draw(v.naming,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac) end
    if v.team then return CrewPanel(v.team,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,v.tabs,locator,components.funds,kit) end
    if v.inbox then
        return Inbox(v,{rect=rect,dot=dot,line=line,label=label,paragraph=paragraph,face=face,width=width,kit=kit,mark=mark,glide=glide,scale=scale,contact=function(x,y) Incognito.show(image,rect,x,y,50) end,shown=shown,plain=plain})
    end
    local function affiliation(p)
        return if p.role=="Police officer" then p.role else p.group.."    /    "..p.role
    end
    local function condition(t)
        return if t=="Dead" then red elseif t=="Wounded" or t=="Incapacitated" then gold else mint
    end
    local function health(p)
        return if p.status=="Dead" then "Dead" else (p.report and p.report.outcome) or p.status
    end
    local function hitCaption(item)
        if item.caption then return (if item.equipped then "Equipped   /   " else "Weapon   /   ")..item.caption end
        return nil
    end
    local function lastSeen(p,x,y,w)
        local state=health(p)
        headingFit(state,x,y,w*.48,condition(state),31)
        local age="Last seen  /  "..p.age
        label(if width(age,face(20))>w*.52 then p.age else age,x+w*.48,y+7,w*.52,muted,face(20),1)
        label(p.where,x,y+37,w,body,small)
    end
    local function contact(p,x,y)
        dot(x,y,35,tile)
        local c=colors[p.owner] or muted
        rect(x-35,y-35,70,70,c,35,.23)
        if p.owner=="Animal" then
            for _,a in ipairs({-1.1,-.36,.36,1.1}) do dot(x+20*math.sin(a),y-17*math.cos(a),5,white) end
            rect(x-13,y+2,26,18,white,9)
        else
            -- Keep UTF-8 continuation bytes with accented initials.
            local first=p.name:match("^.[\128-\191]*") or ""
            local last=p.name:match("%s(.[\128-\191]*)%S*$") or ""
            label((first..last):upper(),x-33,y-16,66,white,strong,.5)
        end
    end
    if v.inspect then
        local p=v.inspect
        local r=p.report or {}
        local state=health(p)
        local tint=condition(state)
        local frames=r.frames
        local multi=frames and #frames>1
        local hit=if frames then frames[v.frame] or r else r
        local offset=if multi then 278 else 0
        if multi then
            label("Hit history",45,143,175,white,face(26,true))
            label((#frames+1-v.frame).." / "..#frames,219,146,73,body,small,1)
            local slot=260/#frames
            for i=1,#frames do rect(40+(i-1)*slot,186,slot-4,4,if i==v.frame then pink else rule) end
            for i,item in ipairs(frames) do
                local top=207+(i-1)*96
                local on=i==v.frame
                local active=on and v.selectHit
                if on then rect(40,top,260,88,if active then focusBlue else tile,12) else line(99,top+91,299,top+91,rule) end
                label(tostring(#frames+1-i),55,top+27,32,if active then white elseif on then pink else muted,strong,.5)
                label(item.part or "Unknown",99,top+15,194,if on then white else body,face(21,true))
                label(if i==1 then "Latest" elseif frames[1].t==item.t then "Same second" else (frames[1].t-item.t).."s earlier",99,top+48,191,if active then white else muted,face(20))
            end
        end
        local mode,direction,located,estimated=Figure.draw(line,dot,rect,41+offset,139,782-offset,650,hit,Figure.subject(p),state=="Dead",angle or .38,v.zoom)
        label(mode or "Pose unavailable",45+offset,806,356,muted,small)
        label(string.format("%.2fx",v.zoom),692,805,130,white,face(22,true),1)
        label("Encounter journal",873,141,359,muted,face(22,true))
        label("#"..p.uid,1234,145,154,muted,small,1)
        headingFit(p.name,873,176,515,white,43)
        label(affiliation(p),873,227,515,colors[p.owner] or body,small)
        line(873,267,1388,267,rule)
        lastSeen(p,873,277,515)
        line(873,357,1388,357,rule)
        local which=if multi then "Hit "..(#frames+1-v.frame).." of "..#frames else "Hit"
        label(if hit.region then which.."    /    "..(hit.part or hit.region) elseif r.outcome then "Impact location unknown" else "No injury recorded",873,373,515,if hit.region then white else muted,if hit.region then strong else small)
        local caption=hitCaption(hit)
        if caption then label(caption,873,411,515,body,face(21)) end
        if hit.injury then
            label(if hit.path then "Simulated path" else "Estimated injury",873,457,280,muted,face(22,true))
            if hit.severity then
                label(({"Minor","Moderate","Severe","Critical"})[hit.severity],1176,456,210,if hit.severity==4 then red elseif hit.severity==3 then gold else body,face(22,true),1)
            end
            paragraph(hit.path or hit.injury,873,488,515,white,face(24,true),26,2)
        end
        if direction then
            for i=0,4 do line(873+i*10,562,879+i*10,562,tint,2.5) end
            label(if estimated then "Estimated point and direction" else "Estimated direction",940,549,433,muted,face(21))
        elseif hit.region then
            label(if located then "Direction unavailable" else "Region only   /   No exact impact point",873,549,515,muted,face(21))
        end
        local y=if hit.region then 608 elseif caption then 478 else 447
        local lines=math.floor((832-y-36)/24)
        line(873,y-16,1388,y-16,rule)
        if r.answer and r.answer~="Refused to talk" then
            label("Questioning",873,y,512,muted,face(22,true))
            y+=35
            for tip in r.answer:gmatch("[^\n]+") do
                y=paragraph(tip,873,y,515,body,face(18),19,2)+2
            end
        elseif p.life then
            label("John Dog's file",873,y,512,white,face(24,true))
            paragraph(p.life..(if p.sighting then "  "..p.sighting.text else ""),873,y+34,512,body,face(21),24,lines)
        elseif p.sighting then
            label("Seen from a distance",873,y,512,white,face(24,true))
            paragraph(p.sighting.where..". "..p.sighting.text,873,y+34,512,body,small,27,3)
        else
            if v.selectHit then
                label("Select a hit to rotate and zoom.",873,661,515,body,normal)
            elseif multi then
                label("Back returns to hit history.",873,661,515,body,normal)
            end
        end
        return
    end
    if v.news then
        local stories=v.news
        local p=stories[v.history]
        if not p then
            label("Nothing to report yet",43,150,900,white,face(43,2))
            paragraph("Stories appear when gangs fight, when someone important dies and when you make a name for yourself.",43,214,760,body,face(23),31,3)
            return
        end
        pages(43,590,#stories)
        rail(657,193,619,#stories,v.first,v.total)
        for i,r in ipairs(stories) do
            local y=193+(i-1)*105
            listRow(i,v.history,y,604,95,true)
            y+=2
            local title=r.headline or r.place or r.who
            local span=width(title,face(24,true))
            local single=span<=552
            local top=y+(if single then 14 else 6)
            label(r.topic or r.who,61,top,411,signalColor[r.signal] or muted,face(20,true))
            label(r.age,479,top,134,muted,face(20),1)
            paragraph(title,61,top+(if single then 30 else 26),552,white,face(if span>925 then 20 elseif single then 24 else 22,true),25,2)
        end
        onBlue=false
        local title=p.headline or p.place or p.who
        local x=717
        if p.signal then badge(p.signal,733,155,16) x=760 end
        label(p.topic or p.who,x,140,476,signalColor[p.signal] or pink,face(24,true))
        label(p.age,1243,141,143,muted,small,1)
        local long=width(title,heading(42))>1200
        local y=paragraph(title,715,178,672,white,if long then big else heading(42),if long then 43 else 49,3)+14
        if p.place and not title:find(p.place,1,true) then
            label(p.place,717,y,669,lilac,face(22,true))
            y+=35
        end
        line(717,y,1386,y,rule)
        y+=18
        local bottom=if v.earlier then 715 else 832
        local reserve=if p.context then 106 else 0
        local rows=math.floor((bottom-y-reserve)/35)
        local compact=width(p.body,normal)>rows*585
        local step=if compact then 27 else 32
        y=paragraph(p.body,717,y,669,white,if compact then small else normal,step,math.max(1,math.floor((bottom-y-reserve)/step)))
        if p.context then y=paragraph(p.context,717,y+14,669,muted,small,28,math.max(1,math.floor((bottom-y-14)/28))) end
        if v.earlier then
            local topY=math.min(y+23,722)
            rect(708,topY,684,108,ink,16)
            label("Earlier report",730,topY+12,599,pink,face(20,true))
            paragraph(v.earlier,730,topY+41,608,white,face(22,true),25,2)
            line(1356,topY+46,1364,topY+54,pink,2) line(1364,topY+54,1356,topY+62,pink,2)
        end
        return
    end
    if v.people then
        local items,sel=v.people,v.selected
        do
            local x=707
            local cursor=v.filterCursor or v.filter
            rect(707,130,681,51,ink,25.5)
            for i=1,cursor-1 do x+=categoryWidths[i]+7 end
            rect(glide("category",x,.14),131,categoryWidths[cursor],49,if v.filterCursor then palette.main else white,24.5)
            x=707
            for i,name in ipairs(categories) do
                local w=categoryWidths[i]
                local selected=i==v.filter
                local focused=i==v.filterCursor
                label(name,x,144,w,if focused then onMain elseif selected and not v.filterCursor then ink else body,face(20,true),.5)
                x+=w+7
            end
        end
        if v.leads then
            return LeadView.draw(v.leads,{colors=palette,label=label,paragraph=paragraph,face=face,rail=rail,listRow=listRow,away=v.filterCursor,plainInk=function() onBlue=false end})
        end
        local choices=find and find.choices
        if find then
            local x=40
            for i,w in ipairs({158,242,178}) do
                local focused=find.col==i
                local enabled=i==1 or find.enabled
                local tone=if focused then onMain elseif not enabled then muted elseif i==2 then colors[find.color] or pink else pink
                rect(x,187,w,45,if focused then palette.main else ink,22.5)
                label(find.labels[i],x+14,198,w-49,tone,face(20,true))
                if enabled then
                    local d=if focused and choices then -3 else 3
                    local cx=x+w-21
                    line(cx-7,210-d,cx,210+d,tone,2.5)
                    line(cx,210+d,cx+7,210-d,tone,2.5)
                end
                x+=w+8
            end
            -- The menu replaces the result rows while open. Keep the count and preview in place.
            if choices then
                rect(40,241,604,#choices*47+8,ink,14)
                for i,s in ipairs(choices) do
                    local y=245+(i-1)*47
                    local on=i==find.choice
                    if on then
                        rect(44,y,596,46,palette.main,10)
                    end
                    label(s,66,y+10,502,if on then onMain else body,face(22,true))
                    if i==find.committed then
                        local c=if on then onMain else pink
                        line(590,y+22,597,y+29,c,3) line(597,y+29,612,y+14,c,3)
                    end
                end
            end
        end
        if find and (#items==0 or find.loading) then
            if not find.loading then label("0 results",337,147,293,muted,small,1) end
            label(if find.loading then "Sorting..." elseif find.active then "No matches" elseif v.filter==6 then "No active rivals" else "Nobody here yet",710,405,672,white,big,.5)
            if v.filter==6 and not find.active and not find.loading then
                label("A rival must beat you once or survive two fights with you.",708,465,678,muted,small,.5)
            elseif find.active and not find.loading then
                label("Try a different family or rank.",710,466,672,muted,normal,.5)
            elseif not find.loading then
                label("Look at people through binoculars, a camera or a scope, talk to them or fight them.",708,465,678,muted,small,.5)
            end
            return
        elseif #items==0 then
            label("Nobody here yet",43,150,900,white,face(43,2))
            paragraph("Look at people through binoculars, a camera or a scope, talk to them or fight them. Everyone you meet is kept here.",43,214,760,body,face(23),31,3)
            return
        end
        pages(43,590,#items)
        if not choices then rail(657,if find then 244 else 198,if find then 566 else 616,#items,v.first,v.total) end
        for i,r in ipairs(items) do
            if choices then break end
            local y=if find then 244+(i-1)*96 else 198+(i-1)*104
            local active=listRow(i,sel,y,604,if find then 86 else 94,v.filterCursor or (find and find.col))
            if not find then y+=4 end
            label(r.name,66,y+10,if find then 383 else 448,if active then white else body,if width(r.name,strong)>383 then face(20,true) else strong)
            label(r.age,if find then 455 else 518,y+14,if find then 154 else 91,muted,face(20),1)
            local police=r.role=="Police officer"
            local who=if police then r.role elseif colors[r.owner] then r.group.."  /  "..r.role else r.group
            label(who,66,y+49,350,if police then {.53,.78,1} else colors[r.owner] or muted,if width(who,small)>350 then face(20) else small)
            local state=health(r)
            label(state,427,y+49,181,condition(state),face(20,true),1)
        end
        onBlue=false
        local p=items[sel]
        do
            local tone=colors[p.owner] or body
            local m=v.memory
            if v.formerGang then m=m or {} end
            contact(p,743,233)
            headingFit(p.name,795,195,592,white,43)
            label(affiliation(p),796,246,387,tone,small)
            label("Journal ID   #"..p.uid,1189,248,199,muted,face(20),1)
            -- Keep the person's name and last encounter anchored when
            -- moving between short records and long-running rivalries.
            local notes,rows={},0
            if m then
                local function note(title,text)
                    if not text then return end
                    local lines=if width(text,face(20))>513 then 2 else 1
                    rows+=lines
                    table.insert(notes,{title,text,lines})
                end
                note("First meeting",m.first)
                note("Former gang",v.formerGang)
                note("Turning point",m.change or m.turn)
                if m.read then note(m.read.tag,m.read.cue)
                elseif m.arc and m.arc~=m.trait then note("Personality",m.arc) else note("Latest",m.latest) end
                local hint=if p.owner=="Crew" then Team.management[m.trait] else questioning[m.trait]
                if hint then note("Trait",m.trait.."   /   "..hint) end
                note(if m.rival then "Rival" else "Relationship",m.detail or m.bond)
                note("Nickname",m.earned)
            end
            for k=#notes,1,-1 do
                if rows<=9 then break end
                if notes[k][3]==2 then rows-=1 notes[k][3]=1 end
            end
            local r=p.report or {}
            local beside=rows>0 and #notes<=3 and not (p.life or p.sighting or r.outcome or r.region or r.answer or r.joined or r.personal)
            local step=math.min(32,math.floor(200/math.max(1,rows)))
            local bottom=if rows==0 or beside then 790 else 782-rows*step
            local y=bottom+13
            if rows>0 and not beside then
                line(707,bottom,1388,bottom,rule)
                for _,note in ipairs(notes) do
                    label(note[1],710,y,155,muted,face(18,true))
                    paragraph(note[2],872,y,515,body,face(20),step,note[3])
                    y+=step*note[3]
                end
            end
            local state=health(p)
            line(707,284,1387,284,rule)
            local mode=Figure.draw(line,dot,rect,707,301,244,bottom-316,r,Figure.subject(p),state=="Dead",angle or .38,1)
            local x=975
            lastSeen(p,x,301,412)
            line(x,379,1387,379,rule)
            y=393
            local spacing=math.min(30,math.floor((bottom-y-5)/5))
            local function detail(t,c)
                if t then label(t,x,y,412,c or body,face(20)) y+=spacing end
            end
            if r.region then
                local hits=if r.frames and #r.frames>1 then #r.frames.." hits" else "Hit"
                detail(hits.."    /    "..(r.part or r.region),if state=="Dead" then red else gold)
            elseif r.outcome then detail("Impact location unknown",muted)
            elseif not p.life and not p.sighting then detail("No injury recorded",muted) end
            detail(hitCaption(r),white)
            if r.personal and p.status~="Dead" then detail(if p.waiting then "Outcome pending" else "Remembers you",gold) end
            if r.joined then detail("Recruited by "..r.joined,tone) end
            if r.answer then
                local tips=string.split(r.answer,"\n")
                detail(if #tips>1 then #tips.." answers   /   Inspect for details" else tips[1],body)
            end
            if beside then
                for _,note in ipairs(notes) do
                    line(x,y+7,1387,y+7,rule)
                    label(note[1],x,y+17,412,muted,face(20))
                    y=paragraph(note[2],x,y+44,412,white,small,25,2)+3
                end
            elseif (p.life or p.sighting) and y+80<=bottom then
                label(if p.life then "John Dog's file" else "From a distance",x,y,412,white,face(24,true))
                paragraph(p.life or p.sighting.text,x,y+32,412,body,face(21),24,math.floor((bottom-y-32)/24))
            end
            label(mode or "Pose unavailable",710,809,273,muted,small)
        end
        return
    end

    if v.runs then
        return RunsPage(v,{kit=kit,mark=mark,glide=glide,rect=rect,line=line,label=label,paragraph=paragraph,face=face,width=width,heading=heading,small=small})
    end
    if v.settings then
        bare=true
        return SettingsPage(v,{kit=kit,mark=mark,symbol=function(i,x,y,c,bg) Navigation.symbol(i,x,y,c,bg,rect,dot,line) end,glide=glide,rect=rect,line=line,dot=dot,label=label,paragraph=paragraph,face=face,width=width,heading=heading,badge=badge,colors=colors,
            small=small,strong=strong,big=big,listRow=listRow,
            lit=function() return onBlue end,unlit=function() onBlue=false end,
            shift=function(y) top+=y*scale end,
            names=function(list,x,y,opacity)
                for _,t in ipairs(list) do t.x,t.y=(left+x*scale)/sw,(top+y*scale)/sh end
                bare=false alpha=opacity nameplates(list) alpha=1 bare=true
            end,
            siteCard=function(x,y)
                left+=x*scale top+=y*scale
                sites.draw(Hud.sample.siteCard,face,width,rect,dot,line,label,Emblems,colors,night,white,body,mint,red,gold)
                left-=x*scale top-=y*scale
            end})
    end
    if v.tree then
        return FamilyView(v,rect,line,dot,label,paragraph,headingFit,face,width,badge,colors,ink,panel,rule,white,body,muted,
            focusBlue,mint,red,gold,pink,lilac,officerPerk,Team.management,locator)
    end
    label(v.kicker,55,162,1300,mint,normal)
    label(v.title,55,216,1312,white,big)
    local y=304
    for i,s in ipairs(v.lines) do
            local active=not v.tabs and i==v.history
            rect(50,y,1338,72,if active then tile elseif i%2==1 then panel else ink,0)
            paragraph(s,71,y+12,1290,body,normal,28,2)
            y+=78
    end
end

local moving=Motion(paint)
moving.order=Display.order
-- clock: milliseconds. Without one, or with motion off, every page lands at once.
function Display.pace(clock,on) moving.now=clock moving.enabled=on end
function Display.draw(ui,v,angle) moving.draw(ui,v,angle) end

return Display

