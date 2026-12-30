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
-- A picture unpacked: three bytes for each pixel. Only his own face is kept.
local kept
local function unpacked(Face)
    local colors={}
    for i=1,#Face.colors,6 do
        table.insert(colors,{tonumber(Face.colors:sub(i,i+1),16),tonumber(Face.colors:sub(i+2,i+3),16),tonumber(Face.colors:sub(i+4,i+5),16)})
    end
    local function number(i) local n=string.byte(Face.runs,i) return if n==99 then 57 else n-35 end
    local full=buffer.create(Face.size*Face.size*3)
    local at=0
    for i=1,#Face.runs,2 do
        local c=colors[number(i)+1]
        for _=0,number(i+1) do
            buffer.writeu8(full,at,c[1]) buffer.writeu8(full,at+1,c[2]) buffer.writeu8(full,at+2,c[3])
            at+=3
        end
    end
    assert(at==buffer.len(full),"John's picture is incomplete")
    return full
end
-- How much of a pixel is inside the square's rounded corners.
local function inside(px,py,size,r)
    local n=0
    for i=1,3,2 do for j=1,3,2 do
        local x,y=px+i/4,py+j/4
        local dx,dy=math.max(r-x,x-(size-r),0),math.max(r-y,y-(size-r),0)
        if dx*dx+dy*dy<=r*r then n+=1 end
    end end
    return n/4
end
-- RGBA bytes, top row first. A corner radius makes the outside see-through.
-- other: a picture from johnmoods in place of his own face.
function M.pixels(size,round,other)
    if not other and not kept then kept=unpacked(Face) end
    local from,wide=if other then unpacked(other) else kept,(other or Face).size
    local b=buffer.create(size*size*4)
    local r=(round or 0)*size/100
    for py=0,size-1 do
        local y0=math.floor(py*wide/size)
        local y1=math.max(y0,math.ceil((py+1)*wide/size)-1)
        for px=0,size-1 do
            local x0=math.floor(px*wide/size)
            local x1=math.max(x0,math.ceil((px+1)*wide/size)-1)
            -- A smaller picture mixes every pixel it covers.
            local c1,c2,c3,n=0,0,0,0
            for y=y0,y1 do for x=x0,x1 do
                local i=(y*wide+x)*3
                c1+=buffer.readu8(from,i) c2+=buffer.readu8(from,i+1) c3+=buffer.readu8(from,i+2) n+=1
            end end
            local i=(py*size+px)*4
            buffer.writeu8(b,i,c1//n) buffer.writeu8(b,i+1,c2//n) buffer.writeu8(b,i+2,c3//n)
            local corner=r>0 and (px<r or px>=size-r) and (py<r or py>=size-r)
            buffer.writeu8(b,i+3,if corner then math.floor(inside(px,py,size,r)*255+.5) else 255)
        end
    end
    return b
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
