local Face=Face or require("./johnface")
-- John Dog: hat down, collar up, against the window blinds. The phone and the
-- map take his picture as pixels. Our own screens show the picture file, or a
-- simple version made of rounded boxes when VISE can't draw files.
local M={}
local night,slat,low,hat,brim,band,skin,coat,edge,glass={29,11,58},{255,176,88},{244,88,132},{44,24,82},{27,14,54},{217,47,122},{44,20,56},{38,21,72},{224,64,127},{196,86,220}
-- x, y, width, height, corner radius, color. Back to front.
local shapes={
    {12,14,76,7,0,slat},{4,28,92,7,0,slat},{1,42,98,7,0,slat},{1,56,98,7,0,low},{4,70,92,7,0,low},{14,84,72,7,0,low},
    {31,44,38,30,8,skin},
    {21,68,58,31,12,edge},{23,68,54,31,11,coat},{49,72,2,27,0,brim},
    {28,4,44,36,11,hat},{28,30,44,8,0,band},{5,37,90,11,5.5,brim},
    {32,50,16,14,6,brim},{52,50,16,14,6,brim},{34,51,12,11,5,glass},{54,51,12,11,5,glass},
}
-- VISE stops a script that does too much in one frame, and a picture is a lot
-- of work. A painter does a slice each time it is called.
M.slice=4000
-- How much of a pixel is inside the square's rounded corners.
local function inside(px,py,size,r)
    local n=0
    for i=1,3,2 do for j=1,3,2 do
        local x,y=px+i/4,py+j/4
        local dx=if x<r then r-x elseif x>size-r then x-size+r else 0
        local dy=if y<r then r-y elseif y>size-r then y-size+r else 0
        if dx*dx+dy*dy<=r*r then n+=1 end
    end end
    return n/4
end
-- Call the result until it returns the picture: RGBA bytes, top row first. The
-- second value is the work that call did. A corner radius makes the outside
-- see-through. size fits a whole number of times into the picture.
-- other: a picture from johnmoods in place of his own face.
function M.painter(size,round,other)
    local from=other or Face
    local wide,runs=from.size,from.runs
    local k=wide/size
    assert(k%1==0,"a picture only shrinks by whole steps")
    local full=buffer.create(wide*wide*4)
    local out=if k==1 then full else buffer.create(size*size*4)
    local r=(round or 0)*size/100
    local edge=math.ceil(r)
    local colors
    local phase,at,i="unpack",0,1
    local function unpack(left)
        if not colors then
            colors={}
            for n=1,#from.colors,6 do
                local c=tonumber(from.colors:sub(n,n+5),16)
                table.insert(colors,0xFF000000+c%256*65536+c//256%256*256+c//65536)
                left-=1
            end
        end
        while left>0 and i<#runs do
            local c,n=string.byte(runs,i,i+1)
            c=colors[(if c==99 then 57 else c-35)+1]
            n=(if n==99 then 57 else n-35)*4
            for p=at,at+n,4 do buffer.writeu32(full,p,c) end
            at+=n+4 i+=2 left-=n/4+2
        end
        if i<#runs then return left end
        assert(at==buffer.len(full),"John's picture is incomplete")
        phase,i=if k>1 then "shrink" else "corners",0
        return left
    end
    -- A smaller picture mixes every pixel it covers.
    local function shrink(left)
        local last=size*size
        while left>0 and i<last do
            local first=(i//size*wide+i%size)*k*4
            local c1,c2,c3=0,0,0
            for y=0,k-1 do for p=first+y*wide*4,first+y*wide*4+(k-1)*4,4 do
                c1+=buffer.readu8(full,p) c2+=buffer.readu8(full,p+1) c3+=buffer.readu8(full,p+2)
            end end
            local n=k*k
            buffer.writeu32(out,i*4,0xFF000000+c3//n*65536+c2//n*256+c1//n)
            i+=1 left-=n+k+2
        end
        if i>=last then phase,i="corners",0 end
        return left
    end
    local function corners(left)
        local last=4*edge*edge
        while left>0 and i<last do
            local x,y=i%(2*edge),i//(2*edge)
            if x>=edge then x=size-1-(x-edge) end
            if y>=edge then y=size-1-(y-edge) end
            buffer.writeu8(out,(y*size+x)*4+3,math.floor(inside(x,y,size,r)*255+.5))
            i+=1 left-=9
        end
        if i>=last then phase=nil end
        return left
    end
    return function()
        local left=M.slice
        while phase and left>0 do
            left=if phase=="unpack" then unpack(left) elseif phase=="shrink" then shrink(left) else corners(left)
        end
        return if phase then nil else out,M.slice-left
    end
end
-- The simple version. fill(x, y, width, height, color, radius)
function M.draw(fill,x,y,size,round)
    local k=size/100
    local function c(t) return {t[1]/255,t[2]/255,t[3]/255} end
    fill(x,y,size,size,c(night),(round or 0)*k)
    for _,s in ipairs(shapes) do fill(x+s[1]*k,y+s[2]*k,s[3]*k,s[4]*k,c(s[6]),s[5]*k) end
end
-- The round picture file, or the simple version. image(path, x, y, width, height) says whether it was drawn.
function M.show(image,fill,x,y,size)
    if not (image and image("PerpetuityExtendedArt/john.png",x,y,size,size)) then M.draw(fill,x,y,size,50) end
end
return M
