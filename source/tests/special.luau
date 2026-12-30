-- Only contract targets, their own bodyguards and gang bosses fight above GTA's normal level.
local Rivals=require("../src/rivals")
local row
local function native(k,_,h,a)
    if k=="PED::IS_PED_HUMAN" then return true end
    if k=="PED::IS_PED_A_PLAYER" or k=="PED::IS_PED_INCAPACITATED" then return false end
    if k=="PED::GET_PED_MAX_HEALTH" then return row.max end
    if k=="ENTITY::GET_ENTITY_HEALTH" then return row.hp end
    if k:find("SET_",1,true) then row.writes+=1 end
    if k=="PED::SET_PED_MAX_HEALTH" then row.max=a end
    if k=="PED::SET_PED_ACCURACY" then row.aim=a end
end
local on=true
local prepare=Rivals(native,function() return true end,{},{me="me"},function() return on end)
local count=0
local function meet(p,job,special,hurt)
    row={max=100,hp=100,writes=0}
    count+=1
    p.uid=p.uid or count
    local a={h="h"..count,identity=p}
    prepare(a,hurt,job,special)
    return row,a
end
-- A long history alone makes nobody stronger.
assert(meet({tier=3}).writes==0,"an ordinary rival was made tougher")
assert(meet({}).writes==0,"an ordinary member was made tougher")
print("PASS rivals, officers and members keep GTA's own strength")
local boss=meet({},nil,"Boss")
assert(boss.max==400 and boss.aim==70,"a gang boss is not special")
local guard=meet({},nil,"Bodyguard")
assert(guard.max==200 and guard.aim==42,"a target's bodyguard is not special")
print("PASS gang bosses get 4x health and a target's bodyguards 2x")
local job={active=true,uid=900,rank="Captain"}
assert(meet({uid=900},job).max==300)
assert(meet({uid=901},job).writes==0)
assert(meet({uid=900,tier=3},job).max==400,"a target with a history lost the edge")
job.active=false
assert(meet({uid=900},job).writes==0,"an offer made someone tougher")
print("PASS a target's strength still follows their rank")
assert(meet({},nil,"Boss",true).writes==0,"someone already hurt was healed")
on=false
assert(meet({},nil,"Boss").writes==0 and meet({},nil,"Bodyguard").writes==0)
on=true
print("PASS nobody is healed mid-fight, and the switch covers bosses and bodyguards")
row={max=100,hp=100,writes=0} local ability
local plain=native
local prepare2=Rivals(function(k,s,h,a) if k=="PED::SET_PED_COMBAT_ABILITY" then ability=a end return plain(k,s,h,a) end,function() return true end,{},{me="me"},function() return true end)
prepare2({h="skill",identity={uid=77001}},nil,nil,"Bodyguard") assert(ability==2,"a bodyguard fights worse than GTA's own guards")
print("PASS a bodyguard never loses the skill he came with")
