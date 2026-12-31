-- Who can see you, where that person is on your screen, and what guards say.
local Watch=require("../src/watch")
local Detect=require("../src/detect")
local Lines=require("../src/lines")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function setup()
    local f={e={a={0,10,0}},on=true,cam={0,-4,1},rt={me="me",x=0,y=0,z=0},w={t=10,options={}}}
    f.watch=Watch({exists=function(h) return f.e[h]~=nil end,dead=function() return false end,pos=function(h) return table.unpack(f.e[h]) end,
        screen=function(x,y,z) if f.on then return .5,.4 end end,
        call=function(n) if n:find("CAM_COORD",1,true) then return table.unpack(f.cam) elseif n:find("FORWARD",1,true) then return 0,1,0 end end})
    function f.marks() local v={} f.watch.view(v,f.w,f.rt) return v.marks end
    return f
end
test("nobody watching, nothing on screen",function() same(setup().marks(),nil) end)
test("a mark sits over whoever sees you and leaves when they lose you",function()
    local f=setup() f.watch.see("a",.4,f.w.t) local m=f.marks() same(#m,1) same(m[1].x,.5) same(m[1].level,.4)
    f.w.t+=2 same(f.marks(),nil)
end)
test("someone out of view gets a direction instead",function()
    local f=setup() f.on=false
    local function angle(x,y) f.e.a={x,y,0} f.watch.see("a",1,f.w.t) local m=f.marks()[1] same(m.x,nil) return m.angle end
    assert(math.abs(angle(0,10))<.01) assert(math.abs(angle(10,0)-math.pi/2)<.01,"right") assert(math.abs(angle(-10,0)+math.pi/2)<.01,"left") assert(math.abs(math.abs(angle(0,-10))-math.pi)<.01,"behind")
end)
test("in first person your own heading decides",function() local f=setup() f.on=false f.cam={0,0,1} f.e.a={10,0,0} f.watch.see("a",1,f.w.t) assert(math.abs(f.marks()[1].angle-math.pi/2)<.01) end)
test("people who are gone and the off switch show nothing, and a crowd shows four",function()
    local f=setup() f.watch.see("a",1,f.w.t) f.e.a=nil same(f.marks(),nil)
    for n=1,9 do f.e[tostring(n)]={n,10,0} f.watch.see(tostring(n),n/10,f.w.t) end local m=f.marks() same(#m,4) same(m[1].level,.9)
    f.w.options.watchers=false same(f.marks(),nil)
end)
test("both kinds are drawn on every screen",function()
    for _,s in ipairs({{1280,720},{1920,1080},{3440,1440}}) do
        local ox,oy,sc=0,0,1 local n=0
        local function inside(x,y) n+=1 x,y=ox+x*sc,oy+y*sc assert(x>=0 and x<=s[1] and y>=0 and y<=s[2],x.." "..y) end
        Detect.draw({{x=.5,y=.4,level=.2},{x=.999,y=.001,level=.6},{angle=0,level=1},{angle=math.pi/2,level=.5},{angle=math.pi,level=.1}},
            {sw=s[1],sh=s[2],scale=s[2]/1080,at=function(x,y,k) ox,oy,sc=x,y,k end,line=function(x,y,u,z) inside(x,y) inside(u,z) end,dot=function(x,y) inside(x,y) end,rect=function(x,y,w,h) inside(x,y) inside(x+w,y+h) end})
        assert(n>40)
    end
end)
test("spoken lines name the person and their role",function()
    same(Lines.said("Ray Cole","Private security"),"[Ray Cole - Private security] Said:") same(Lines.quote("Back off."),'"Back off."')
    same(Lines.said("Ray Cole"),"[Ray Cole - Guard] Said:")
end)
