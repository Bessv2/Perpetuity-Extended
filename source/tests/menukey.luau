-- The key that opens the menu: from setup before launch, or from Options.
local MenuKey=require("../src/menukey")
local Controller=require("../src/controller")
local names={"Page Down","Page Up","Home","End","Insert","F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11"}
local function setup(file)
    local cfg={key="Page Down",menuKeys=names,broker="John Dog"}
    local keys=MenuKey(cfg,function(name)
        assert(name=="user_perpetuityextended")
        if file==nil then error("module not found") end
        return file
    end)
    return keys,cfg
end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end

-- Nothing chosen: the default. A campaign from before keeps any key but the old F3.
local keys,cfg=setup()
same(cfg.key,"Page Down")
local key,mark=keys.choose({}) same(key,"Page Down")
same(keys.choose({menuKey="F3"}),"Page Down")
same(keys.choose({menuKey="F1"}),"F1")
-- F3 picked in Options from now on is a real choice.
same(keys.choose({menuKey="F3",keyMark=mark}),"F3")
same(keys.choose({menuKey="nonsense",keyMark=mark}),"Page Down")
print("PASS the default moves off F3 and keeps real choices")

-- Setup's choice opens the menu from the first launch, in every campaign.
keys,cfg=setup({menuKey="f 8",set="1"})
same(cfg.key,"F8")
key,mark=keys.choose({menuKey="F1"}) same(key,"F8")
-- A later change in Options wins, until setup is used again.
same(keys.choose({menuKey="Home",keyMark=mark}),"Home")
same((setup({menuKey="F8",set="2"})).choose({menuKey="Home",keyMark=mark}),"F8")
same((setup()).choose({menuKey="Home",keyMark=mark}),"Home")
print("PASS the last choice wins, before launch or in Options")

for _,bad in ipairs({5,{},{menuKey=7},{menuKey="W"},{menuKey=""}}) do
    keys,cfg=setup(bad) same(cfg.key,"Page Down") same(keys.choose({menuKey="F1"}),"F1")
end
print("PASS a damaged file changes nothing")

-- VISE knows PAGEDOWN, not Page Down, even before a campaign loads.
local down
local input={is_down=function(k) return k==down end,just_pressed=function(k) return k==down end}
local _,plain=setup()
local pad=Controller(input,plain,function() end,function() end)
same(pad.key,"PAGEDOWN") same(pad.keyName,"Page Down") same(#pad.hotkeys,#names)
same(pad.bind("F7"),"F7") same(pad.key,"F7") same(pad.bind("W"),"Page Down")
print("PASS VISE gets key names it knows")
