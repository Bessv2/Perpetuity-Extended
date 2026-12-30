-- Where each on-screen item sits. A saved layout must work on any screen.
local Arrange=require("../src/arrange")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function near(a,b) assert(math.abs(a-b)<.51,tostring(a).." is not "..tostring(b)) end
local function setup(saved)
    local f={data={screen=saved},sets=0}
    f.store={get=function(k) return f.data[k] end,set=function(k,v) f.sets+=1 if f.full then return false end f.data[k]=v return true end}
    f.a=Arrange(f.store)
    return f
end
test("an item nobody moved stays where the mod puts it",function()
    local a=setup().a
    local l,t,s,o=a.place("site",1500,900,300,100,1920,1080,1)
    assert(l==1500 and t==900 and s==1 and o==1)
end)
test("a moved item is on the screen at every resolution",function()
    for _,pos in ipairs({{0,0},{1000,1000},{500,0},{-400,9000}}) do
        local a=setup({items={site={x=pos[1],y=pos[2],size=160}}}).a
        for _,sc in ipairs({{1280,720},{1920,1080},{3440,1440},{3840,2160}}) do
            local k=sc[2]/1080
            local l,t,s=a.place("site",10,10,300*1,100,sc[1],sc[2],k)
            assert(l>=0 and t>=0 and l+300*s<=sc[1]+.01 and t+100*s<=sc[2]+.01)
        end
    end
end)
test("resizing keeps the edge nearest the side of the screen",function()
    local a=setup({items={site={size=50},step={size=150}}}).a
    local l,t,s=a.place("site",1600,900,300,100,1920,1080,1)
    near(s,.6) near(l+300*s,1900) near(t+100*s,1000)
    l,t,s=a.place("step",20,300,300,100,1920,1080,1)
    near(s,1.5) near(l,20) near(t,300)
end)
test("hidden items are not drawn, except while arranging",function()
    local a=setup({items={boss={show=false}}}).a
    assert(a.place("boss",0,0,10,10,100,100,1)==nil and not a.shown("boss"))
    a.open() assert(a.place("boss",0,0,10,10,100,100,1)) a.cancel()
    assert(a.place("boss",0,0,10,10,100,100,1)==nil)
end)
test("bad saved values fall back",function()
    for _,bad in ipairs({5,"x",{items=7},{items={site="no",step={x="a",y={},size=0/0,alpha=-5,show="maybe"}},theme=3,accent={}}}) do
        local a=setup(bad).a
        local l,t,s,o=a.place("step",30,40,10,10,1000,1000,1)
        assert(l==30 and t==40 and s==1 and (o==1 or o==.2),tostring(o))
        assert(a.theme=="Sunset" and a.accent=="Theme")
    end
end)
test("moving starts from where the item is now",function()
    local f=setup() local a=f.a
    a.open() a.choose("site")
    a.place("site",1500,900,300,100,1920,1080,1)
    a.move(0,0) local l,t=a.place("site",0,0,300,100,1920,1080,1)
    near(l,1500) near(t,900)
    a.move(-100,0) l,t=a.place("site",0,0,300,100,1920,1080,1)
    near(l,1500-162) near(t,900)
    a.move(-5000,5000) l,t=a.place("site",0,0,300,100,1920,1080,1)
    near(l,0) near(t,980)
end)
test("save keeps it, cancel drops it, and a full store says so",function()
    local f=setup() local a=f.a
    a.open() a.choose("step") a.resize(20) a.fade(-30) a.toggle()
    a.cancel() assert(a.size("step")==100 and a.shown("step") and f.sets==0)
    a.open() a.choose("step") a.resize(20) a.fade(-30)
    f.full=true assert(not a.save() and a.editing and a.problem)
    f.full=nil assert(a.save() and not a.editing)
    local b=Arrange(f.store)
    assert(b.size("step")==120 and b.alpha("step")==70)
end)
test("size and opacity stop at their limits",function()
    local a=setup().a a.open() a.choose("step")
    for _=1,40 do a.resize(5) end assert(a.size("step")==160)
    for _=1,40 do a.resize(-5) end assert(a.size("step")==60)
    for _=1,40 do a.fade(-10) end assert(a.alpha("step")==20)
end)
test("reset one, then all",function()
    local a=setup({items={site={x=1,y=1},step={x=1,y=1}}}).a
    a.open() a.choose("site") a.reset()
    assert(not a.moved("site") and a.moved("step"))
    a.resetAll() assert(not a.moved("step"))
end)
test("the look is saved with the layout and can be tried first",function()
    local f=setup() local a=f.a
    assert(a.look("Dark","Mint") and f.data.screen.theme=="Dark" and f.data.screen.accent=="Mint")
    assert(Arrange(f.store).theme=="Dark")
    a.open() a.choose("site") a.resize(10) a.save() assert(f.data.screen.theme=="Dark")
    f.full=true assert(not a.look("Original","Theme") and a.theme=="Dark")
end)
