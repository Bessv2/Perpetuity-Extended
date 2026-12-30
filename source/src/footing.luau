-- Is this spot a roof? Roofs are flat, dry and open to the sky, so they pass
-- every other check. Two things give them away: another floor below, and a
-- drop wherever you walk.
--   p       a spot that is already known to have a floor at p.z
--   ground  (x,y,z) -> height of the first floor below z, or nil
--   street  (x,y,z) -> height where people walk nearby, or nil
local F={stride=1.5,near=18,far=60,step=1.1,storey=1.9,drops=3,most=5}
function F.roof(p,ground,street)
    local level=street and street(p.x,p.y,p.z)
    local under=ground(p.x,p.y,p.z-1.2)
    -- A street over a garage and a pier over the seabed also have a floor below.
    if level and under and p.z-under>=F.storey then return math.abs(p.z-level)>math.abs(under-level) end
    -- Level with the nearest street, one way off is enough. Higher up, a drop on
    -- most sides means a roof, however far the other sides reach.
    local raised=not level or p.z-level>=F.storey
    local reach=if raised then F.far else F.near
    local drops,open=0,0
    for k=0,7 do
        local u,v=math.cos(k*math.pi/4),math.sin(k*math.pi/4)
        local z,off=p.z,true
        for d=F.stride,reach,F.stride do
            local x,y=p.x+u*d,p.y+v*d
            local h=ground(x,y,z+F.step)
            if not h or z-h>F.step then
                off=false
                -- Nothing there can also mean the inside of a wall.
                local wall=not h and ground(x,y,z+25)
                if not wall or wall<=z then drops+=1 end
                break
            end
            z=h
        end
        if off then
            open+=1
            if not raised or open>8-F.most then return false end
        end
    end
    return drops>=(if open>0 then F.most else F.drops)
end
return F
