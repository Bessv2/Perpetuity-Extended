-- Doors at every site. GTA can leave them locked once a site has been fought
-- over. At your own sites, and at any site GTA has shut, the door you walk up
-- to is unlocked. If it stays locked, you can go through it instead.
local reach,step=4,2.5
local locked,sealed=0x1,0x1000001
-- o: call, log, notify, player (your crew's id), shut (is GTA holding site i closed)
return function(o)
    local D={}
    local call=o.call
    local seen,nextAt,last={},0,0
    -- VISE looks through every door in the game for one search, which can take
    -- long enough to see. One search at a time, only once you have stopped (a
    -- locked door stops you), and not again where nothing was locked a minute ago.
    local turn,sx,sy,known,slowest=1,nil,nil,nil,0
    local lx,ly,here,spots=nil,nil,nil,{}
    local now=o.now or function() return 0 end
    local way,wayUntil,toldAt=nil,0,nil
    local around={{0,0},{step,0},{-step,0},{0,step},{0,-step}}
    local function flagsOf(id)
        local ok,flags=call("VISE::_DOOR_GET_INFO","u64->b,u32,f32,f32",id)
        return if ok==true and type(flags)=="number" then flags else nil
    end
    -- A place to stand on the far side: on the navmesh, on this floor, past the
    -- door and, if it is a room, one that GTA has loaded.
    local function beyond(id,rt)
        local ok,x,y,z=call("VISE::_DOOR_GET_POS","u64->b,v3",id)
        if ok~=true or type(z)~="number" then return end
        local dx,dy=x-rt.x,y-rt.y
        local d=math.sqrt(dx*dx+dy*dy)
        if d<.2 or d>reach or math.abs(z-rt.z)>3 then return end
        dx,dy=dx/d,dy/d
        for _,far in ipairs({1.2,1.8,2.5}) do
            local a,b,c=call("PATH::_FIND_CLOSEST_NAVMESH_POINT","v3,f32,i32->v3",x+dx*far,y+dy*far,rt.z-1,1.2,0)
            if type(c)~="number" or (a==0 and b==0 and c==0) or math.abs(c+1-rt.z)>1.2 then continue end
            if (a-x)*dx+(b-y)*dy<.5 or (a-x)^2+(b-y)^2>9 then continue end
            local room=call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",a,b,c+.85)
            if type(room)~="number" or (room>0 and call("INTERIOR::IS_INTERIOR_READY","i32->b",room)~=true) then continue end
            return {x=a,y=b,z=c,fx=rt.x,fy=rt.y,id=id}
        end
    end
    function D.offered(w) return way~=nil and w.t<wayUntil end
    function D.pass(w,rt)
        local p=way
        way=nil
        if not p or w.t>=wayUntil or rt.car or not rt.me or (rt.x-p.fx)^2+(rt.y-p.fy)^2>4 then return false end
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",rt.me,p.x,p.y,p.z+1,false,false,false,0)
        o.log("Went through a locked door / "..p.id)
        toldAt=nil
        return true
    end
    function D.tick(w,rt,radius)
        if w.t<last then seen,nextAt,way,toldAt={},0,nil,nil end
        last=w.t
        if w.t<nextAt then return end
        nextAt=w.t+.5
        local s=rt.scene
        if not s or rt.car or not rt.z then way=nil return end
        local b=w.bases[s.i]
        if not b or s.center.retired then way=nil return end
        if (rt.x-s.center.x)^2+(rt.y-s.center.y)^2>radius^2 then way=nil return end
        if here~=s then here=s sx=nil table.clear(spots) end
        local still=lx~=nil and (rt.x-lx)^2+(rt.y-ly)^2<=.3^2
        lx,ly=rt.x,rt.y
        -- A rival's own locks are part of the place, unless GTA has shut it.
        if not (b.owner==o.player or b.vacantUntil or s.handoff) and not (o.shut and o.shut(s.i)) then way=nil return end
        if way and (rt.x-way.fx)^2+(rt.y-way.fy)^2>4 then way=nil end
        local began=now()
        local id
        if known and ((seen[known] and seen[known].asks or 0)<3 or turn>#around) then
            -- Stay with the door you are at. Asking about one door is cheap.
            local ok,x,y=call("VISE::_DOOR_GET_POS","u64->b,v3",known)
            if ok==true and type(y)=="number" and (x-rt.x)^2+(y-rt.y)^2<=reach^2 then id=known else known=nil end
        end
        if not id then
            if not still then return end
            if not sx or (rt.x-sx)^2+(rt.y-sy)^2>1 then
                turn=1 sx,sy=rt.x,rt.y
                for n=#spots,1,-1 do
                    local p=spots[n]
                    if w.t>=p.ends then table.remove(spots,n)
                    elseif (rt.x-p.x)^2+(rt.y-p.y)^2<=1 then turn=#around+1 end
                end
            end
            local q=around[turn]
            if not q then return end
            turn+=1
            id=call("VISE::_DOOR_FIND_NEAREST","f32,f32,f32,f32->u64",rt.x+q[1],rt.y+q[2],rt.z,reach)
            -- No door at all within reach of you, so none behind it either.
            if turn==2 and not (type(id)=="string" and id:find("[1-9a-fA-F]",3)) then turn=#around+1 end
        end
        if type(id)=="string" and id:find("[1-9a-fA-F]",3) then
            local flags=flagsOf(id)
            if not flags or bit32.band(flags,locked)==0 then
                if way and way.id==id then way=nil end
                seen[id]=nil
                if known==id then known=nil end
            else
                known=id
                local row=seen[id]
                if not row then
                    row={asks=0,at=0}
                    seen[id]=row
                    o.log((if flags==sealed then "Door sealed by GTA / " else "Door locked / ")..s.center.label.." / "..id)
                end
                if w.t>=row.at then
                    -- GTA can lock it again, or take a moment. Then ask less often.
                    row.asks+=1
                    row.at=w.t+(if row.asks<3 then 1 else 10)
                    call("OBJECT::_REQUEST_SET_DOOR_FLAGS","u64,b,i32,i32,i32->",id,true,if flags==sealed then sealed else 1,0,0)
                end
                if row.asks>=3 and not way then
                    way=beyond(id,rt)
                    if way then
                        wayUntil=w.t+8
                        if not toldAt or w.t-toldAt>20 then
                            toldAt=w.t
                            o.notify("This door is jammed","Press H or hold D-pad Left to go through it.",6)
                        end
                    elseif not row.told then
                        row.told=true
                        o.log("No way through / "..s.center.label.." / "..id)
                    end
                elseif way and way.id==id then wayUntil=w.t+8 end
            end
        end
        if turn>#around and not known and sx then
            local last=spots[#spots]
            if not last or last.x~=sx or last.y~=sy then table.insert(spots,{x=sx,y=sy,ends=w.t+60}) end
        end
        -- Never more than about one part in a hundred of your time.
        local cost=now()-began
        nextAt=w.t+math.clamp(cost*.1,.5,3)
        if cost>=5 and cost>slowest*1.5 then slowest=cost o.log(string.format("Door search took %.0f ms",cost)) end
    end
    return D
end
