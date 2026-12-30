-- The menu's corner: the finished logo, or the drawn one when VISE can't show pictures.
local Brand=require("../src/brand")
local function kit(there)
    local f={images={},lines=0,labels={}}
    local function count() f.lines+=1 end
    f.k={rect=count,dot=count,line=count,night={0,0,0},white={1,1,1},label=function(s) table.insert(f.labels,s) end,face=function() return 1 end}
    if there~=nil then f.k.image=function(...) table.insert(f.images,{...}) return there end end
    return f
end
-- The first tab starts 116 below the top of the wide rail. The narrow rail draws at 58 percent.
for _,small in ipairs({false,true}) do
    local f=kit(true) Brand(f.k,small)
    assert(#f.images==1 and f.lines==0 and #f.labels==0,"only the logo")
    local path,x,y,w,h=table.unpack(f.images[1])
    assert(path=="PerpetuityExtendedArt/logo.png","John's face belongs to his app")
    assert(math.abs(w/h-538/228)<.01,"stretched")
    local q=if small then .58 else 1
    assert(x>=0 and (x+w)*q<=(if small then 128 else 323) and y>=0 and (y+h)*q<=(if small then 80 else 112),"does not fit")
end
for _,there in ipairs({false,"none"}) do
    local f=kit(if there=="none" then nil else there) Brand(f.k,false)
    assert(f.lines>40 and f.labels[1]=="Extended","the drawn logo is missing")
    f=kit(false) Brand(f.k,true) assert(f.lines>40 and #f.labels==0)
end
print("PASS the logo, with and without pictures")
