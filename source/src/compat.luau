-- How Extended gets along with everything else VISE runs. Another mod can ask
-- all scripts to put the game back, see whether this menu is open, or ask which
-- version is installed. All of it is optional, and older VISE builds lack it.
return function(vise,version)
    local asked,open=false,false
    local events,exports=vise.events,vise.exports
    if events then
        -- Listeners can't call the game. The next tick does the work.
        pcall(events.on,"vise.mods.restore_all",function() asked=true end)
    end
    if exports then
        pcall(exports.provide,"perpetuityextended.status",function() return {version=version,menu_open=open} end)
    end
    local C={}
    function C.restore()
        local due=asked
        asked=false
        return due
    end
    function C.menu(value)
        value=value==true
        if value==open then return end
        open=value
        if events then pcall(events.emit,"perpetuityextended:menu",{open=open}) end
    end
    return C
end
