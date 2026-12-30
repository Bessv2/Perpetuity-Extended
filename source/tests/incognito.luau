-- John's picture: the same shapes on the phone, the map and our own screens.
local Incognito=require("../src/incognito")
-- Never much work in one go, and the same picture as in one piece.
local calls
local function pixels(size,round,other)
    local step=Incognito.painter(size,round,other)
    for n=1,60 do
        local b,work=step()
        assert(work<=Incognito.slice+80,"a slice did too much: "..work)
        if b then calls=n assert(step()==b,"a finished picture stays finished") return b end
    end
    error("the picture never got ready")
end
local function at(b,size,x,y)
    local i=(math.floor(y*size/100)*size+math.floor(x*size/100))*4
    return buffer.readu8(b,i),buffer.readu8(b,i+1),buffer.readu8(b,i+2),buffer.readu8(b,i+3)
end
for _,size in ipairs({32,64,128}) do
    local b=pixels(size)
    assert(buffer.len(b)==size*size*4)
    for i=3,buffer.len(b)-1,4 do assert(buffer.readu8(b,i)==255,"a contact picture has no holes") end
end
-- Collar up: a dark hat with a pink band, bright glasses, no mouth, blinds behind him.
for _,size in ipairs({128,64}) do
    local b=pixels(size)
    local r,g,bl=at(b,size,50,22) assert(bl>60 and bl<120 and r<70,"a dark hat "..r.." "..g.." "..bl)
    r,g,bl=at(b,size,50,35) assert(r>190 and g<90 and bl>90,"a pink band "..r.." "..g.." "..bl)
    r,g,bl=at(b,size,60,60) assert(r>150 and bl>150,"bright glasses "..r.." "..g.." "..bl)
    r,g,bl=at(b,size,40,85) assert(r<70 and g<50 and bl>50,"the collar hides his mouth "..r.." "..g.." "..bl)
end
-- One picture for each kind of text and one for his app, all different.
local Moods=require("../src/johnmoods")
local seen={}
for _,name in ipairs({"letter","go","paid","later","closed","call","hush","peek","app"}) do
    local b=pixels(128,nil,assert(Moods[name],"no picture for "..name))
    assert(buffer.len(b)==128*128*4)
    local s=buffer.tostring(b) assert(not seen[s] and s~=buffer.tostring(pixels(128)),name.." looks like another") seen[s]=true
end
assert(buffer.tostring(pixels(64))==buffer.tostring(pixels(64)),"another picture must not replace his own")
pixels(128) assert(calls>=4 and calls<=10,"his face took "..calls.." slices") pixels(64) assert(calls<=20,calls)
-- An app tile has round, see-through corners.
local tile=pixels(128,22)
local _,_,_,a=at(tile,128,1,1) assert(a==0) _,_,_,a=at(tile,128,99,99) assert(a==0)
_,_,_,a=at(tile,128,50,50) assert(a==255) _,_,_,a=at(tile,128,50,1) assert(a==255)
-- Edges are smooth.
local soft=false
for i=3,buffer.len(tile)-1,4 do local v=buffer.readu8(tile,i) if v>0 and v<255 then soft=true end end
assert(soft,"jagged corners")
-- On screen: a few shapes, all inside the square they were asked for.
local n=0
Incognito.draw(function(x,y,w,h,c,radius) n+=1 assert(#c==3 and radius>=0) assert(x>=9.99 and y>=19.99 and x+w<=90.01 and y+h<=100.01) end,10,20,80)
assert(n>5 and n<25)
local t=os.clock() for _=1,20 do pixels(128) end
local ms=(os.clock()-t)*50 assert(ms<25,ms)
-- A picture file when VISE can draw it, the shapes when it can't.
do
    local asked,shapes={},0
    local function fill() shapes+=1 end
    local function image(path,x,y,w,h) table.insert(asked,{path,x,y,w,h}) return true end
    Incognito.show(image,fill,10,20,80)
    assert(#asked==1 and shapes==0 and asked[1][1]=="PerpetuityExtendedArt/john.png" and asked[1][2]==10 and asked[1][3]==20 and asked[1][4]==80 and asked[1][5]==80)
    Incognito.show(function() return false end,fill,10,20,80) assert(shapes>5)
    shapes=0 Incognito.show(nil,fill,10,20,80) assert(shapes>5)
end
print("incognito picture / "..string.format("%.1f",ms).." ms")
