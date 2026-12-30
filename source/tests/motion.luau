-- The menu is laid out when something changes and repeated in between. Motion
-- is short, always ends exactly on the finished page and can be switched off.
local Motion=require("../src/motion")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b).."\n     got "..tostring(a),2) end end
local function setup()
    local f={t=1000,layouts=0,out={}}
    local function put(k) return function(...) table.insert(f.out,{k,...}) end end
    f.ui={viewport_size=function() return 1920,1080 end,measure_text=function(s) return #s*10,20 end,load_font=function() return 1 end,
        draw_rect=put("rect"),draw_line=put("line"),draw_text=put("text"),draw_rect_gradient=put("grad")}
    f.m=Motion(function(ui,v)
        f.layouts+=1
        if v.tour and not v.open then ui.part("words") ui.draw_text(5,5,v.tour.heading,1,1,1,1,1) return end
        if not v.open then if v.hud then ui.draw_text(9,9,"hud",1,1,1,1,1) end return end
        ui.part("back") ui.draw_rect(0,0,1920,1080,0,0,0,.5,0)
        ui.part("frame") ui.draw_rect_gradient(0,0,10,10,1,0,0,1,0,1,0,1,0) ui.draw_line(1,2,3,4,1,1,1,1,2)
        ui.part("body")
        local mark=ui.hold(1)
        ui.draw_text(100,200,v.text or "row",1,1,1,.8,1)
        local y=ui.glide("row",v.row or 0,.1)
        ui.fill(mark,function() ui.draw_rect(40,y,10,10,1,1,1,1,0) end)
    end)
    f.m.now=function() return f.t end
    function f.draw(v,ms) f.t+=ms or 16 f.out={} f.m.draw(f.ui,v) return f.out end
    function f.find(k,n) for _,o in ipairs(f.out) do if o[1]==k then n=(n or 1)-1 if n==0 then return o end end end end
    function f.rest(v) for _=1,60 do f.draw(v) end end
    return f
end
test("an unchanged page is laid out once",function()
    local f=setup() local v={open=true,tab=1}
    f.rest(v) same(f.layouts,1) same(#f.out,5)
    f.draw({open=true,tab=1}) same(f.layouts,2)
end)
test("repeating draws exactly what the page drew, in order",function()
    local f=setup() local v={open=true,tab=1} f.rest(v)
    same(f.out[1][1],"rect") same(f.out[1][9],.5) same(f.out[2][1],"grad") same(f.out[3][1],"line")
    -- The highlight sits under the text, though it was drawn after it.
    same(f.out[4][1],"rect") same(f.out[4][2],40) same(f.out[5][1],"text") same(f.out[5][2],100) same(f.out[5][3],200) same(f.out[5][8],.8)
end)
test("a picture is repeated, moves and fades with its page",function()
    local calls,there={},true
    local ui={viewport_size=function() return 1920,1080 end,measure_text=function() return 1,1 end,load_font=function() return 1 end,
        draw_rect=function() end,draw_line=function() end,draw_text=function() end,
        draw_image=function(...) table.insert(calls,{...}) return there end}
    local layouts,shown,t=0,nil,1000
    local m=Motion(function(u) layouts+=1 u.part("frame") shown=u.draw_image("a.png",10,20,30,40,1,1,1,.5) end)
    m.now=function() return t end
    local v={open=true,tab=1}
    local function draw() t+=16 table.clear(calls) m.draw(ui,v) return calls[#calls] end
    -- The page hears at once whether VISE has it. That first try can't be seen.
    draw() same(shown,true) same(#calls,2) same(calls[1][9],0)
    for _=1,60 do draw() end
    same(layouts,1) same(#calls,1)
    local c=calls[1] same(c[1],"a.png") same(c[2],10) same(c[3],20) same(c[4],30) same(c[5],40) same(c[9],.5)
    there=false v={open=true,tab=1} draw() same(shown,false) same(#calls,1)
end)
test("a VISE without pictures says so",function()
    local ui={viewport_size=function() return 1920,1080 end,measure_text=function() return 1,1 end,load_font=function() return 1 end,
        draw_rect=function() end,draw_line=function() end,draw_text=function() end}
    local shown=0
    local m=Motion(function(u) shown=u.draw_image end) m.now=function() return 1 end
    m.draw(ui,{open=true,tab=1}) same(shown,nil)
end)
test("the menu fades in and out",function()
    local f=setup() local v={open=true,tab=1}
    f.draw(v) local first=f.find("text")[8] f.draw(v,60) local second=f.find("text")[8] f.rest(v)
    assert(first<second and second<.8) same(f.find("text")[8],.8)
    local gone={open=false,hud=true}
    f.draw(gone) assert(f.find("text",2),"the page vanished at once") assert(f.find("text",2)[8]<=.8)
    f.draw(gone,60) local a=f.find("text",2)[8] assert(a<.6)
    f.rest(gone) same(#f.out,1) same(f.out[1][4],"hud")
end)
test("a new tab slides in from below or above, like the list of tabs",function()
    local f=setup() f.m.order={1,3,2} f.rest({open=true,tab=1})
    local v={open=true,tab=3} f.draw(v) assert(f.find("text")[3]>200) same(f.find("text")[2],100) same(f.find("line")[2],1) same(f.find("grad")[9],1)
    f.rest(v) same(f.find("text")[3],200)
    f.draw({open=true,tab=1}) assert(f.find("text")[3]<200)
end)
test("the highlight glides and settles",function()
    local f=setup() f.rest({open=true,tab=1,row=0})
    local v={open=true,tab=1,row=50} f.draw(v) f.draw(v,30)
    local y=f.find("rect",2)[3] assert(y>0 and y<50,y) f.rest(v) same(f.find("rect",2)[3],50)
    local n=f.layouts f.rest(v) same(f.layouts,n)
    -- It does not fly in from another page.
    v={open=true,tab=2,row=400} f.draw(v) f.draw(v) same(f.find("rect",2)[3]-f.find("text")[3],200)
end)
test("bars across the whole screen never move off it",function()
    local f=setup() f.rest({tour={index=1,heading="a"}}) f.draw({open=false}) f.draw({open=false},60) same(f.find("text")[3],5)
end)
test("switched off, everything lands at once",function()
    local f=setup() f.m.enabled=false
    f.draw({open=true,tab=1,row=0}) same(f.find("text")[8],.8)
    f.draw({open=true,tab=2,row=50}) same(f.find("text")[3],200) same(f.find("rect",2)[3],50)
    f.draw({open=false}) same(#f.out,0)
end)
test("without a clock it still draws the finished page",function()
    local f=setup() f.m.now=nil f.draw({open=true,tab=1}) same(f.find("text")[8],.8) f.draw({open=false}) same(#f.out,0)
end)
test("closing halfway through opening does not flash to full",function()
    local f=setup() local v={open=true,tab=1} f.draw(v) f.draw(v,20) local a=f.find("text")[8] assert(a<.7)
    f.draw({open=false},10) assert(f.find("text")[8]<=a)
end)
test("a page left behind by a pause does not flash back",function()
    local f=setup() f.rest({open=true,tab=1}) f.draw({open=false},5000) same(#f.out,0)
end)
test("a new resolution lays the page out again",function()
    local f=setup() local v={open=true,tab=1} f.rest(v) f.ui.viewport_size=function() return 1280,720 end f.draw(v) same(f.layouts,2)
end)
test("a fading page is dropped when the resolution changes",function()
    local f=setup() f.rest({open=true,tab=1}) f.ui.viewport_size=function() return 1280,720 end f.draw({open=false}) same(#f.out,0)
end)
test("walkthrough words fade when the shot changes",function()
    local f=setup() f.rest({tour={index=1,heading="a"}}) local v={tour={index=2,heading="b"}} f.draw(v)
    same(f.out[1][4],"b") assert(f.out[1][8]<.5) f.rest(v) same(f.out[1][8],1)
end)
test("an error in a page does not stick",function()
    local bad=true local f=setup() local m=Motion(function() if bad then error("no") end end)
    same((pcall(m.draw,f.ui,{open=true,tab=1})),false) bad=false m.draw(f.ui,{open=true,tab=1})
end)
