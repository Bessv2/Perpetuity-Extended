-- GTA keeps its button prompts, texts and calls in the bottom right, and a phone
-- in the player's hand covers that side from 44% of the height down.
Theme=require("../src/theme")
local Arrange=require("../src/arrange")
local Hud=require("../src/hud")
local Notices=require("../src/notices")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function screen(sw,sh,v,arrange)
    local base=math.min(sw*.90/1440,sh*.845/900)
    local x,y,s=0,0,base
    local boxes,shown={},0
    local function put(a,b,w,h) table.insert(boxes,{x+a*s,y+b*s,x+(a+w)*s,y+(b+h)*s}) end
    local kit
    kit={arrange=arrange,sw=sw,sh=sh,scale=base,rect=put,line=function() end,dot=function() end,badge=function() end,
        label=function(t,a,b,w) if t and t~="" then put(a,b,math.min(w,#tostring(t)*9),20) end end,
        paragraph=function(t,a,b,w,_,_,row) put(a,b,w,row) return b+row end,
        face=function() return 1 end,width=function(t) return #t*9 end,
        reserve=function() end,tag=function(t,a,b) table.insert(boxes,{a,b,a+#t*9*s,b+20*s}) end,attitude=function() return {1,1,1} end,
        at=function(a,b,c) x,y,s=a,b,c end,site=function() put(0,0,378,119) end,
        notices=function(list,bottom,anchor,limit) shown=Notices.draw(list,3,bottom,kit.face,kit.width,kit.rect,kit.line,kit.label,kit.paragraph,kit.badge,anchor,limit) return shown end}
    Hud.draw(v,kit)
    return boxes,shown
end
local function store() return {get=function() return nil end,set=function() return true end} end
local function busy(n)
    local list={}
    for i=1,n do list[i]={title="Turf war",body="Fishing Shacks are under attack tonight",arrival=1,signal="War",pay="$1,250 base"} end
    return {notices=list,siteCard={attackers=nil},credit={amount="+$1,250"},ask="U",contact={name="Maya Cruz",disposition="Likes you"}}
end
local sizes={{1920,1080},{1280,960},{1280,720},{2560,1080},{3840,2160}}
test("nothing sits over GTA's prompts, texts, calls or phone",function()
    for _,mode in ipairs({"right","top"}) do for _,q in ipairs(sizes) do
        local v=busy(6) v.messages=mode
        local boxes=screen(q[1],q[2],v,Arrange(store()))
        assert(#boxes>5)
        for _,b in ipairs(boxes) do
            assert(b[4]<=q[2]*.43+1 or b[3]<q[1]*.5,string.format("%s %dx%d: %d is too low",mode,q[1],q[2],b[4]))
            assert(b[2]>=-1 and b[1]>=-1 and b[3]<=q[1]+1,string.format("%s %dx%d: off screen",mode,q[1],q[2]))
        end
    end end
end)
test("only as many messages as fit, and always at least one",function()
    local _,many=screen(1920,1080,busy(6),Arrange(store()))
    assert(many>=1 and many<=3,many)
    local _,alone=screen(1920,1080,{notices=busy(6).notices},Arrange(store()))
    assert(alone==3,alone)
end)
test("top center keeps clear of the health bar and the timer",function()
    local v={notices=busy(2).notices,messages="top"}
    local a=screen(1920,1080,v,Arrange(store()))
    for _,b in ipairs(a) do assert(b[1]>1920*.3 and b[3]<1920*.7,"not in the middle") end
    local lowest=0
    for _,b in ipairs(screen(1920,1080,{boss={name="Len",role="Boss",health=.5},takeover={kind="War",title="Turf war",text="Shacks",time="1:00"}},Arrange(store()))) do lowest=math.max(lowest,b[4]) end
    local w={notices=busy(2).notices,messages="top",takeover={kind="War",title="Turf war",text="Shacks",time="1:00"}}
    local first=#screen(1920,1080,{takeover=w.takeover},Arrange(store()))
    for i,b in ipairs(screen(1920,1080,w,Arrange(store()))) do if i>first then assert(b[2]>=lowest-1,"a message covers the timer") end end
end)
test("a place the player chose still wins",function()
    local s=store() s.get=function() return {items={notices={x=100,y=900}}} end
    local v={notices=busy(1).notices,messages="top"}
    for _,b in ipairs(screen(1920,1080,v,Arrange(s))) do assert(b[1]<900 and b[2]>700) end
end)
test("bigger messages stay on the screen and can be moved where they are drawn",function()
    for _,q in ipairs(sizes) do
        local s=store() s.get=function() return {items={notices={size=160}}} end
        local a=Arrange(s) local v={notices=busy(1).notices}
        local top,low,left=math.huge,0,math.huge
        for _,b in ipairs(screen(q[1],q[2],v,a)) do top=math.min(top,b[2]) low=math.max(low,b[4]) left=math.min(left,b[1]) assert(b[1]>=-1 and b[2]>=-1 and b[3]<=q[1]+1 and b[4]<=q[2]*.43+1,q[1].."x"..q[2]) end
        local box=a.boxes.notices assert(box[1]<=left+1 and box[2]<=top+1 and box[2]+box[4]>=low-q[2]*.012,string.format("%dx%d: the frame is at %d, the card at %d to %d",q[1],q[2],box[2],top,low))
    end
end)
