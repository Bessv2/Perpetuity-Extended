-- Between the pages and the screen. A page is laid out when something changed
-- and repeated on the frames in between, which costs far less than measuring
-- every line of text again. The same recording lets a page fade, slide or
-- linger for a moment without the page knowing.
local travel=26 -- how far a new tab moves, at 1080p. The tabs are a list, so pages move up and down.
local times={enter=.18,leave=.13,turn=.22,words=.32}
local function ease(p) return 1-(1-math.clamp(p,0,1))^3 end
return function(paint)
    local M={enabled=true,now=nil,order=nil}
    local front,back={n=0,ops={}},{n=0,ops={}}
    local proxies=setmetatable({},{__mode="k"})
    local glides={}
    local now,moving,last=0,false,nil
    local part,at="frame",nil
    local scene,since,page,tab,turned,from,ghost,words,spoke
    local level,faint,sink=1,1,0 -- how solid the page is, was when it left, and how far it drops
    local drawn,seen={},nil
    local busy=false

    local function op(kind)
        local i=at
        if i then at=i+1 else i=front.n+1 front.n=i end
        local o=front.ops[i]
        if not o then o={} front.ops[i]=o end
        o.kind=kind o.part=part
        return o
    end
    local function recorder(ui)
        local r=proxies[ui]
        if r then return r end
        r={viewport_size=ui.viewport_size,measure_text=ui.measure_text,load_font=ui.load_font}
        function r.draw_rect(x,y,w,h,a,b,c,d,q) local o=op(1) o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8],o[9]=x,y,w,h,a,b,c,d,q end
        function r.draw_line(x,y,u,v,a,b,c,d,q) local o=op(2) o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8],o[9]=x,y,u,v,a,b,c,d,q end
        function r.draw_text(x,y,s,a,b,c,d,f) local o=op(3) o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8]=x,y,s,a,b,c,d,f end
        if ui.draw_rect_gradient then
            function r.draw_rect_gradient(x,y,w,h,a,b,c,d,e,f,g,i,q)
                local o=op(4) o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8]=x,y,w,h,a,b,c,d
                o[9],o[10],o[11],o[12],o[13]=e,f,g,i,q
            end
        end
        if ui.draw_image then
            -- A page needs to know at once whether VISE has the picture, so try it unseen first.
            function r.draw_image(path,x,y,w,h,a,b,c,d)
                if not ui.draw_image(path,x,y,w,h,1,1,1,0) then return false end
                local o=op(5) o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8],o[9]=path,x,y,w,h,a,b,c,d
                return true
            end
        end
        -- What moves together: back, frame, body, card or words.
        function r.part(name) part=name end
        -- Keep room for a highlight, so it can be drawn later and still sit under the text.
        function r.hold(n) local i=front.n+1 for _=1,n do op(0) end return i end
        function r.fill(i,f) at=i f() at=nil end
        -- A value on its way to where it belongs.
        function r.glide(id,to,secs)
            local g=glides[id]
            if not g or not moving then glides[id]={from=to,to=to,at=now,secs=secs} return to end
            local function value() return g.from+(g.to-g.from)*ease((now-g.at)/1000/g.secs) end
            if g.to~=to then g.from=value() g.to=to g.at=now g.secs=secs end
            if now-g.at>=1000*g.secs then return to end
            busy=true
            return value()
        end
        proxies[ui]=r
        return r
    end
    local shift={back={0,0,1},frame={0,0,1},body={0,0,1},card={0,0,1},words={0,0,1}}
    local function set(name,x,y,a) local s=shift[name] s[1],s[2],s[3]=x,y,a end
    local function play(ui,list)
        local rect,line,text,gradient=ui.draw_rect,ui.draw_line,ui.draw_text,ui.draw_rect_gradient
        local ops=list.ops
        for i=1,list.n do
            local o=ops[i]
            local s=shift[o.part]
            local x,y,a,k=s[1],s[2],s[3],o.kind
            if k==1 then rect(o[1]+x,o[2]+y,o[3],o[4],o[5],o[6],o[7],o[8]*a,o[9])
            elseif k==2 then line(o[1]+x,o[2]+y,o[3]+x,o[4]+y,o[5],o[6],o[7],o[8]*a,o[9])
            elseif k==3 then text(o[1]+x,o[2]+y,o[3],o[4],o[5],o[6],o[7]*a,o[8])
            elseif k==4 then gradient(o[1]+x,o[2]+y,o[3],o[4],o[5],o[6],o[7],o[8]*a,o[9],o[10],o[11],o[12]*a,o[13])
            elseif k==5 then ui.draw_image(o[1],o[2]+x,o[3]+y,o[4],o[5],o[6],o[7],o[8],o[9]*a) end
        end
    end
    local function sheet(v)
        local t=v.team
        return table.concat({tostring(v.tab),tostring(v.page),tostring(t and t.tab),tostring(v.section),if v.help then "h" else "",
            if v.naming then "n" else "",if v.order then "o" else "",if v.legend then "l" else "",if v.tree then "t" else "",if v.atlas then "a" else "",
            if v.ops then "s" else "",if v.inspect then "i" else "",if v.featureGroups then "f" else "",if t and t.cash then "c" else "",
            if t and t.posting then "p" else "",if t and t.manage then "m" else ""},"/")
    end
    local function forget() scene=nil ghost=nil drawn.view=nil part="frame" at=nil busy=false end
    local function place(n) return M.order and table.find(M.order,n) or n or 0 end

    function M.draw(ui,v,angle)
        local clock=M.now and M.now()
        moving=M.enabled and clock~=nil
        now=clock or 0
        local gap=if last then now-last else 0
        last=now
        local kind=if v.open then (if v.arranging then nil else "menu") elseif v.talk then "talk" elseif v.app then "app" elseif v.tour then "tour" else nil
        if kind~=scene then
            ghost=nil
            if scene and moving and gap<300 then front,back=back,front ghost,faint,sink=now,level,if scene=="menu" then 8 else 0 end
            scene,since,page,turned,words,spoke=kind,now,nil,nil,nil,nil
            drawn.view=nil
            table.clear(glides)
        end
        local sw,sh=ui.viewport_size()
        if seen~=sw*10000+sh then seen=sw*10000+sh ghost=nil end
        local unit=sh/1080
        if not kind then paint(ui,v,angle)
        else
            local p=if kind=="menu" then sheet(v) else kind
            if p~=page then
                if page then
                    turned=now
                    from=if v.tab~=tab then (if place(v.tab)<place(tab) then -1 else 1) else 0
                end
                page,tab=p,v.tab
                table.clear(glides)
                drawn.view=nil
            end
            if v.tour or v.talk then
                local w=if v.tour then tostring(v.tour.title)..tostring(v.tour.index) else v.talk.prompt
                if w~=words then if words then spoke=now end words=w end
            end
            local spin=if v.people or v.inspect then angle else nil
            if busy or drawn.view~=v or drawn.sw~=sw or drawn.sh~=sh or drawn.slide~=v.slide or drawn.filter~=v.filterSlide or drawn.spin~=spin then
                busy=false part="frame" at=nil front.n=0
                local r=recorder(ui)
                local ok,why=pcall(function()
                    paint(r,v,angle)
                    -- A walkthrough of the menu is a card on top of the finished page.
                    if v.tour and v.open then part="card" paint(r,{tour=v.tour,buttons=v.buttons,pad=v.pad},angle) end
                end)
                if not ok then front.n=0 forget() error(why,0) end
                drawn.view,drawn.sw,drawn.sh,drawn.slide,drawn.filter,drawn.spin=v,sw,sh,v.slide,v.filterSlide,spin
            end
            local a,y=1,0
            if moving then
                local e=ease((now-since)/1000/times.enter)
                a=.12+.88*e
                if kind=="menu" then y=math.floor(16*unit*(1-e)+.5) end
            end
            level=a
            set("back",0,0,a) set("frame",0,y,a) set("body",0,y,a) set("card",0,y,a) set("words",0,y,a)
            if turned and moving then
                local e=ease((now-turned)/1000/times.turn)
                local far=1-e
                set("body",0,y+math.floor((if from==0 then 12 else from*travel)*unit*far+.5),a*(.1+.9*e))
                if e>=1 then turned=nil end
            end
            if spoke and moving then
                local e=ease((now-spoke)/1000/times.words)
                set("words",0,y,a*(.08+.92*e))
                if e>=1 then spoke=nil end
            end
            play(ui,front)
        end
        if ghost then
            local e=(now-ghost)/1000/times.leave
            if e>=1 or not moving then ghost=nil return end
            local y=math.floor(sink*unit*e+.5)
            for name in pairs(shift) do set(name,0,if name=="back" then 0 else y,(1-e)*faint) end
            play(ui,back)
        end
    end
    return M
end
