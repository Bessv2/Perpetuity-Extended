-- The key that opens the menu. Setup can choose it before the game starts, and
-- Options can change it in each campaign. Whichever was used last wins.
return function(cfg,load)
    local K={}
    local function known(key)
        if type(key)~="string" then return end
        key=key:lower():gsub("%s","")
        for _,name in ipairs(cfg.menuKeys) do
            if name:lower():gsub("%s","")==key then return name end
        end
    end
    -- Setup writes this file. Updates leave it alone.
    local ok,file=pcall(load or require,"user_perpetuityextended")
    local chosen=ok and type(file)=="table" and known(file.menuKey) or nil
    if chosen then cfg.key=chosen end
    local mark=if chosen then chosen.."/"..tostring(file.set) else "default"
    function K.choose(o)
        local key=known(o.menuKey)
        if chosen and o.keyMark~=mark then key=chosen
        -- F3 was the old default, and many mods use it.
        elseif o.keyMark==nil and key=="F3" then key=nil end
        return key or cfg.key,mark
    end
    return K
end
