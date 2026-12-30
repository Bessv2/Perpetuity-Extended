-- Street encounters turn up near and far, and pick the gang that is around.
-- Rules and cases from Perpetuity 0.6.0 by wShimp.
local E=require("../src/encounters")
do
    local members={}
    local rt={x=0,y=0,z=0,candidates=function(...) return members end}
    local people={transient={},streetMember=function(h) return h end}
    assert(not E.streetOwner(rt,people))
    members={"PTT","PTT"}
    assert(E.streetOwner(rt,people)=="PTT")
    members={"PTT","Kolt"}
    assert(not E.streetOwner(rt,people))
    print("PASS one gang around is the gang you meet, a mixed or empty street stays open")
end
-- Exercise the placement helper without engine filters on every draw.
-- Live collision and camera checks can veto a spot or choose a fallback.
do
    local services=require("../src/services")
    local rt={x=0,y=0,z=0}
    local function point(x,y,z) return {x=x,y=y,z=z,t=0} end
    local function range(q) return math.sqrt(q.x^2+q.y^2) end
    local function clear() return true end
    local near,mid,far,distances=0,0,0,{}
    for seed=1,997 do
        local game={rng=seed,t=0}
        local spots=services.streetSpots(rt,game,false,false,point,clear,error)
        local d=math.round(range(spots[1]))
        assert(game.rng==seed and d>=30 and d<=100 and #spots>=2)
        if d<48 then near+=1 elseif d<72 then mid+=1 else far+=1 end
        distances[d]=true
        local close=services.streetSpots(rt,game,false,true,point,clear,error)
        for _,q in ipairs(close) do assert(range(q)<=60) end
    end
    for d=30,100 do assert(distances[d],"unused placement distance "..d) end
    assert(near==150 and mid==250 and far==597)
    local game={rng=2,t=0}
    rt.civilianSites={point(30,0,0),point(36,0,0),point(44,0,0),point(39,0,0)}
    local farSpot=services.streetSpots(rt,game,false,false,point,clear,error)
    assert(range(farSpot[1])>=70,"near civilian samples crowded out all farther placements")
    local function closeOnly(q) return range(q)<46 end
    local fallback=services.streetSpots(rt,game,false,false,point,closeOnly,error)
    assert(range(fallback[1])<46)
    local plan={ax=0,by=0}
    local field,actual=services.streetSpots(rt,game,true,false,point,clear,function() return plan end)
    assert(actual==plan and #field==3 and field[1].x==36 and game.rng==2)
    print("PASS off-camera placement / 997 unobstructed samples / 150 close, 250 medium, 597 far / contract route unchanged")
end
