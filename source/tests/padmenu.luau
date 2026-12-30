-- The controller shortcut that opens the menu can be changed in Options.
local Controller=require("../src/controller")
local cfg=require("../src/config")
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local held,now,alias={},{},{}
local input={is_down=function() return false end,just_pressed=function() return false end,
    pad_is_down=function(b) return held[b]==true end,pad_just_pressed=function(b) return now[b]==true end,
    pad_type=function() return "xbox" end,pad_connected=function() return true end}
local function call(name,_,_,id) if name=="0x6A8DA5B50C5DE432" then return alias[id]==true end return 0 end
local function new(choice)
    local c=Controller(input,cfg,call,function() end)
    c.bindPad(choice)
    return c
end
local function chord(c,direction,car)
    table.clear(held) table.clear(now)
    c.sample(false,car) c.open(.1)
    held.RS=true now.RS=true c.sample(false,car)
    local opened=c.open(.05)
    now.RS=nil held[direction]=true now[direction]=true c.sample(false,car)
    opened=c.open(.05) or opened
    table.clear(held) table.clear(now) c.sample(false,car) c.open(1)
    return opened
end

-- Driver's HUD already answers to R3 + D-pad Down, so that is no longer the default.
local c=new()
same(c.padName,"RS + D-pad Up") same(c.opener(),"RS + D-pad Up")
assert(chord(c,"DPAD_UP") and not chord(c,"DPAD_DOWN"))
print("PASS the default no longer clashes with Driver's HUD")

for choice,button in pairs({Up="DPAD_UP",Left="DPAD_LEFT",Right="DPAD_RIGHT",Down="DPAD_DOWN"}) do
    c=new(choice)
    for _,car in ipairs({false,true}) do
        for _,b in ipairs({"DPAD_UP","DPAD_LEFT","DPAD_RIGHT","DPAD_DOWN"}) do
            same(chord(c,b,car),b==button)
        end
    end
end
print("PASS each choice opens the menu on foot and in a vehicle, and only that one")

c=new("Off")
same(c.opener(),cfg.key)
for _,b in ipairs({"DPAD_UP","DPAD_LEFT","DPAD_RIGHT","DPAD_DOWN"}) do assert(not chord(c,b)) end
same(new("nonsense").padName,"RS + D-pad Up")
print("PASS the shortcut can be off, and a damaged choice falls back")

-- The other controller actions still work whichever direction is chosen.
c=new("Right")
held.LT=true c.sample(false) held.DPAD_RIGHT=true now.DPAD_RIGHT=true c.sample(false)
assert(c.question() and not c.open(.05),"questioning lost")
table.clear(held) table.clear(now)
c=new("Left") c.sample(false) held.DPAD_LEFT=true now.DPAD_LEFT=true c.sample(false)
assert(c.help(),"help lost")
table.clear(held) table.clear(now)
c=new("Up") held.DPAD_DOWN=true c.sample(false) assert(c.down("DPAD_DOWN"))
held.DPAD_DOWN=nil c.sample(false) assert(not c.down("DPAD_DOWN"),"map reads D-pad Down as held")
print("PASS questioning, help and the wider map keep their buttons")

-- Other mods use RB and LB with the stick and D-pad. Holding one means the press is theirs.
for _,b in ipairs({"LB","RB"}) do
    c=new("Up")
    c.sample(false) c.open(.1)
    held[b]=true held.RS=true now.RS=true c.sample(false) local opened=c.open(.05)
    now.RS=nil held.DPAD_UP=true now.DPAD_UP=true c.sample(false)
    assert(not (c.open(.05) or opened),b.." combination opened the menu")
    table.clear(held) table.clear(now) c.sample(false) c.open(1)
    assert(chord(c,"DPAD_UP"),"the shortcut stopped working afterwards")
end
print("PASS combinations with LB or RB are left to other mods")
