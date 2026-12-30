-- The mod must leave GTA's fights alone.
local ControlPass=require("../src/controlpass")
local Rivals=require("../src/rivals")
local lib=require("../release/Extended/scripts/lib/perpetuityextended_people")
local cfg=require("../src/config")
local names={}
local block,guard=ControlPass({native={call=function(name) names[name]=true end},
    input={is_down=function() return false end,just_pressed=function() return false end}},error)
block() guard(true,.1)
-- Nothing says when GTA hands a reserved button back, and B, X, Y and A are the fight buttons.
assert(names["PAD::DISABLE_CONTROL_ACTION"] and not names["PAD::SET_INPUT_EXCLUSIVE"],"the menu reserves fight buttons")
print("PASS the menu blocks buttons one frame at a time")

local on,row=true,nil
local function fresh() row={max=100,hp=100,writes=0} end
local function native(k,_,h,a)
    if k=="PED::IS_PED_HUMAN" then return true end
    if k=="PED::IS_PED_A_PLAYER" or k=="PED::IS_PED_INCAPACITATED" then return false end
    if k=="PED::GET_PED_MAX_HEALTH" then return row.max end
    if k=="ENTITY::GET_ENTITY_HEALTH" then return row.hp end
    if k:find("SET_",1,true) then row.writes+=1 end
    if k=="PED::SET_PED_MAX_HEALTH" then row.max=a end
end
local prepare,tier=Rivals(native,function() return true end,{},{me="me"},function() return on end)
local job={active=true,uid=7,rank="Boss"}
local target={h="len",identity={uid=7}}
fresh() on=false prepare(target,false,job)
assert(row.writes==0 and row.max==100,"a normal fight was changed")
assert(tier(job,target.identity)==nil,"Contracts still promises a tougher target")
on=true prepare(target,false,job)
assert(row.max==400 and tier(job,target.identity)==3)
print("PASS Tougher targets off leaves everyone as GTA made them")

local F=lib.features
local w={}
assert(F.on(w,"tough"))
w.features={only=true} assert(F.on(w,"tough"),"Contracts only turned it off")
local v={} F.view(v,{features=1},w)
local at for i,r in ipairs(v.settings) do if r[1]=="Tougher targets" then at=i end end
assert(at and v.settings[at][2]=="On" and not v.settings[at][4])
assert(F.change(w,at,cfg,function() return true end,"Crew") and not F.on(w,"tough"))
print("PASS the switch works, also with Contracts only")
