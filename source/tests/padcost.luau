-- Reading the controller must not cost a dozen game calls on every frame.
local Controller=require("../src/controller")
local cfg=require("../src/config")
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local held,alias,calls,connected={},{},0,true
local input={is_down=function() return false end,just_pressed=function() return false end,
    pad_is_down=function(b) return held[b]==true end,pad_just_pressed=function() return false end,
    pad_type=function() return "xbox" end,pad_connected=function() return connected end,pad_axis=function() return 0 end}
local function call(name,_,_,id) calls+=1 if name=="0x6A8DA5B50C5DE432" then return alias[id]==true end return 0 end
local function new() table.clear(held) table.clear(alias) connected=true return Controller(input,cfg,call,function() end) end
local function second(c,menu) calls=0 for _=1,60 do c.sample(menu,false,1/60) end return calls end

local c=new()
held.A=true c.sample(true,false,1/60) held.A=nil c.sample(true,false,1/60)
same(second(c,false),0) same(second(c,true),0)
print("PASS a controller VISE can read needs no game calls")
connected=false assert(second(c,false)>0)
print("PASS the game is asked again when that controller goes away")

c=new()
local n=second(c,false) assert(n>0 and n<=13*32,n)
print("PASS without one, play asks the game about 30 times a second")
-- A short press between two of those reads still counts once.
c.sample(false,false,1/60) local up=0x911CB09E
alias[up]=true local edges=0
for i=1,6 do if i==5 then alias[up]=nil end c.sample(false,false,1/60) if c.pressed("DPAD_UP") then edges+=1 end end
same(edges,1)
for _=1,4 do c.sample(false,false,1/60) end same(c.down("DPAD_UP"),false)
-- The open menu reacts on the frame of the press.
c.sample(true,false,1/60) alias[up]=true c.sample(true,false,1/60) same(c.pressed("DPAD_UP"),true)
print("PASS presses are neither missed nor doubled")
