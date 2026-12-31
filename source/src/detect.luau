-- The eye over somebody who can see you, or an arrow toward them when they are
-- off your screen. White: they see you. Yellow: suspicious. Red: about to act.
local Theme=Theme or require("./theme")
local D={}
local eye={{-9,0},{-5,-4.5},{0,-6},{5,-4.5},{9,0},{5,4.5},{0,6},{-5,4.5},{-9,0}}
local function tone(level)
    local c=Theme.colors
    return if level>=.72 then c.red elseif level>=.38 then c.gold else c.white
end
function D.draw(marks,k)
    local s=k.scale
    for _,m in ipairs(marks) do
        local c=tone(m.level)
        if m.x then
            local edge=22*s
            k.at(math.clamp(m.x*k.sw,edge,k.sw-edge),math.clamp(m.y*k.sh,edge,k.sh-edge),s,1)
            k.dot(0,0,16,Theme.colors.ink)
            for i=2,#eye do k.line(eye[i-1][1],eye[i-1][2],eye[i][1],eye[i][2],c,2) end
            k.dot(0,0,2.8,c)
            -- The ring closes as they make up their mind.
            local n=math.ceil(16*m.level)
            for i=1,n do
                local a,b=(i-1)*math.pi/8,i*math.pi/8
                k.line(18*math.sin(a),-18*math.cos(a),18*math.sin(b),-18*math.cos(b),c,3)
            end
        else
            k.at(k.sw/2,k.sh/2,s,1)
            local r=.27*k.sh/s
            local function at(a,d) return d*math.sin(m.angle+a),-d*math.cos(m.angle+a) end
            local wide=.1+.12*m.level
            for i=-3,2 do
                local x,y=at(i*wide/3,r) local u,z=at((i+1)*wide/3,r)
                k.line(x,y,u,z,Theme.colors.ink,9) k.line(x,y,u,z,c,5)
            end
            local tipX,tipY=at(0,r+20)
            for _,side in ipairs({-.035,.035}) do
                local x,y=at(side,r+9)
                k.line(x,y,tipX,tipY,c,4)
            end
        end
    end
end
return D
