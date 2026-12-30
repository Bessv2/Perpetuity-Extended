-- Leaderless sites can be taken, at lower odds. Rules and most of these cases
-- come from Perpetuity 0.6.0 by wShimp. Direct fixtures only.
local UI=require("../src/siteview")
local C=require("../src/catalog")
local cfg=table.clone(require("../src/config"))
local S=require("../src/sim")(C,cfg)
local function countdown() return "2 days" end
local i
do local w=S.new(783) for k,b in ipairs(w.bases) do if b.owner~=C.player and #S.land(w,b.owner)>1 then i=k break end end end
local Mail=require("../src/mail")
local function vacancy(seed)
    local game=S.new(seed)
    game.offerAt=1e6
    local base=game.bases[i]
    assert(not S.vacantPost(game,i))
    S.successor(game,i,base.head.uid)
    assert(S.vacantPost(game,i))
    return game,base
end
local function hud(game)
    local base=game.bases[i]
    return UI.card(game,{scene={i=i,uid=base.head.uid,owner=base.owner,center=C.sites[i]},actors={}},C,S,cfg,10,countdown)
end
do
    local game,base=vacancy(400)
    local vacancyId=base.head.uid
    local function attempt(g)
        assert(not S.takedown(game,i,vacancyId,g) and not game.claim)
    end
    local dead={uid=game.serial+1,unnamed=true,dead=true}
    attempt(nil)
    attempt({})
    attempt({{uid=dead.uid,unnamed=true}})
    attempt({dead,{uid=dead.uid+1,unknown=true}})
    attempt({{uid=dead.uid,dead=true,unnamed=true,credit=false}})
    attempt({{uid=dead.uid,role="raider",dead=true}})
    attempt({{uid=dead.uid,owner=C.player,dead=true}})
    assert(S.odds({vacant=true,guards={}})==0)
    assert(not S.change(game,i,C.player,vacancyId,"Takeover"))
    base.tasks="1/2" attempt({dead}) base.tasks=nil
    game.features={claims=false} attempt({dead}) game.features=nil
    game.war={site=i} attempt({dead}) game.war=nil
    assert(S.takedown(game,i,vacancyId,{dead},"1/2"))
    assert(hud(game).action=="Takeover 28%")
    game.claim.roll=28
    local done,won=S.secure(game,i,1,cfg.exitRange)
    assert(done and won and base.tasks=="1/2" and not base.vacantUntil)
    assert(not S.vacantPost(game,i) and S.change(game,i,C.player,base.head.uid,"Takeover"))
    assert(not S.vacantPost(game,i) and base.vacantUntil)
end
do
    local wins=0
    for roll=1,100 do
        local game,base=vacancy(401)
        local due=base.head.due
        local def={{uid=901,unnamed=true,dead=true,credit=true},{uid=902,unnamed=true,dead=true},
            {uid=903,unnamed=true,dead=true,credit=false}}
        assert(S.takedown(game,i,base.head.uid,def))
        game.claim.roll=roll
        assert(S.valid(game))
        local odds,n,total=S.odds(game.claim)
        assert(odds==31 and n==3 and total==3 and hud(game).action=="Takeover 31%")
        assert(not S.secure(game,i,1,cfg.exitRange-1))
        local done,won=S.secure(game,i,1,cfg.exitRange)
        assert(done and won==(roll<=odds) and not game.claim and game.jobs==0 and game.pending==0)
        if won then
            assert(base.owner=="Vacant" and base.vacantUntil==game.world+cfg.vacancy)
            wins+=1
        else
            assert(base.head.due==due and S.vacantPost(game,i))
            game.world=due
            S.update(game,0,0,0)
            assert(base.head.uid>0 and not S.vacantPost(game,i))
        end
    end
    assert(wins==31)
    print("PASS vacancy uses real guards only, 31 wins / 100 at displayed 31%, no repeat award, failure keeps succession")
end
do
    local game,base=vacancy(402)
    local guards={{uid=701,dead=true},{uid=702,unnamed=true,dead=true,credit=true},
        {uid=703,unnamed=true,dead=true,credit=false}}
    assert(S.takedown(game,i,base.head.uid,guards) and S.odds(game.claim)==53)
    for k,q in ipairs(game.bases) do
        if not C.sites[k].retired then
            for _=1,3 do S.contact(game,k,S.identity(game,q.owner)) end
        end
    end
    local roll=game.claim.roll
    game=Mail.storage(game)
    assert(game.memory18 and game.memory18.guards)
    Mail.restore(game)
    assert(S.valid(game) and game.claim.roll==roll and S.odds(game.claim)==53)
    game.claim.roll=nil assert(not S.valid(game)) game.claim.roll=roll
    game.claim.vacant=nil assert(not S.valid(game)) game.claim.vacant=true
    game.world=game.bases[i].head.due
    S.update(game,0,0,0)
    assert(S.vacantPost(game,i) and S.valid(game) and hud(game).action=="Takeover 53%")
    for k=1,40 do table.insert(game.claim.guards,{uid=810+k,unnamed=true,dead=true}) end
    assert(S.odds(game.claim)==99 and hud(game).action=="Takeover 99%")
    print("PASS packed guard credit, vacancy roll, vacancy cap and appointment held during takeover")
end
do
    -- Putting them on the floor is as good as killing them.
    local game,base=vacancy(405)
    local g={{uid=801,unnamed=true,down=true,credit=true},{uid=802,unnamed=true,down=true,credit=true},{uid=803,unnamed=true,down=true,credit=false}}
    assert(S.takedown(game,i,base.head.uid,g) and S.odds(game.claim)==31,S.odds(game.claim))
    -- A site with a leader keeps the odds it always had here.
    game=S.new(406)
    g={{uid=801,unnamed=true},{uid=802,unnamed=true},{uid=803,unnamed=true}}
    assert(S.takedown(game,i,game.bases[i].head.uid,g) and S.odds(game.claim)==50)
    g[1].down=true assert(S.odds(game.claim)==67,S.odds(game.claim)) g[2].dead=true g[3].down=true assert(S.odds(game.claim)==100)
    print("PASS downed defenders count, and led sites keep their odds")
end
do
    -- An ally who gets the job drops you, and the news says so.
    local Connections=require("../src/connections")
    local game=S.new(919) game.news={} game.offerAt=1e8 game.features=nil
    local base=game.bases[i]
    local m=Connections(C,S,game,{})
    local member=S.identity(game,base.owner)
    member.grudge=0 m.peace(member) assert(m.peace(member))
    S.contact(game,i,member)
    assert(S.peaceful(member.uid)=="Ally") member.wins=10
    S.successor(game,i,base.head.uid) base.head.due=game.world
    S.update(game,.1,0,0,0,true,false,false)
    assert(base.head==member,"not promoted") assert(not S.peaceful(member.uid),"still an ally")
    local r=m.view(member.uid) assert(r and r.turn and r.turn:find("Used you to take command",1,true),r and r.turn)
    local told=false for _,e in ipairs(game.news) do if e.context and e.context:find("cut you loose",1,true) then told=true end end
    assert(told,"not in the news")
    print("PASS an ally you helped to the top turns on you")
end
