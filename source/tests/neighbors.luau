-- Extended shares VISE with other mods and says plainly what it is doing.
local Compat=require("../src/compat")
local heard,sent,offered={},{},{}
local vise={events={on=function(name,fn) heard[name]=fn end,emit=function(name,value) table.insert(sent,{name,value}) end},
    exports={provide=function(name,fn) assert(not offered[name]) offered[name]=fn end}}
local c=Compat(vise,"1.0.0 TEST")
-- A mod asking everyone to put the game back must be answered on a tick, once.
assert(not c.restore())
heard["vise.mods.restore_all"]()
assert(c.restore() and not c.restore(),"the shared reset is ignored or repeated")
print("PASS the shared reset is answered once")
c.menu(false) assert(#sent==0,"announced a menu that never opened")
c.menu(true) c.menu(true) c.menu(false) c.menu(false)
assert(#sent==2 and sent[1][1]=="perpetuityextended:menu" and sent[1][2].open==true and sent[2][2].open==false)
c.menu(true)
local status=offered["perpetuityextended.status"]()
assert(status.version=="1.0.0 TEST" and status.menu_open==true)
print("PASS other mods can tell when the menu is open")
-- Older VISE builds have neither, and a broken listener belongs to its own mod.
local old=Compat({},"x") old.menu(true) assert(not old.restore())
local bad=Compat({events={on=function() error("x") end,emit=function() error("x") end},exports={provide=function() error("taken") end}},"x")
bad.menu(true) assert(not bad.restore())
print("PASS works without the newer VISE features")
