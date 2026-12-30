-- VISE keeps a short tag inside each story save. Ours names the campaign that
-- belongs to the save, so no helper plugin has to identify save slots.
local NAME="Perpetuity Extended"
local messages={
    wait="Waiting for your story save to finish loading.",
    unread="VISE couldn't read this story save. Load it again to start your campaign.",
    unavailable="This VISE can't read story saves. Update VISE, then restart the game.",
    frozen="VISE can't open the mod's data file. Run Setup, then restart the game. If this message stays, the file may be damaged: restore scripts/.data/PerpetuityExtended.json from your backup.",
    full="There's no room for another campaign. Load a save that has one and turn on Options > About and restart > Use for every save.",
    storage="VISE's storage limit is too low. Run Setup, or set max_storage_bytes = 1048576 in vise.ini.",
}
local nearly=900000 -- bytes. VISE never allows more than 1 MB.
-- size(store): how much is stored already
return function(vise,size)
    local c={}
    local store=vise.storage
    local counted,roomy,open
    local function put(k,v)
        local ok,done=pcall(store.set,k,v)
        return ok and done==true
    end
    local function number(tag) return if type(tag)=="string" then tonumber(tag:match("^CAMP(%d%d%d%d+)$")) else nil end
    local function saves()
        local ok,n=pcall(function() return vise.native.call("VISE::_STORY_SAVE_WRITE_COUNT","->u64") end)
        return if ok then n else nil
    end
    -- A new campaign stays marked until the game writes a save carrying its tag.
    -- Without a counter, assume the next save has it.
    local function watch()
        counted=saves()
        if counted==nil then put("unsaved",nil) end
    end
    function c.saved()
        if counted~=nil and saves()~=counted then
            counted=nil
            put("unsaved",nil)
        end
    end
    function c.read()
        local ok,gen,tag,why=pcall(function() return vise.gameui.save_get(NAME) end)
        if not ok or type(gen)~="number" then return 0,nil,"unavailable" end
        return gen,tag,if why then "unread" else nil
    end
    -- Campaigns outgrow VISE's default 64 KB. Find out before one starts.
    -- VISE refuses any single string over 16 KB, whatever the limit is.
    local function room()
        if not roomy then
            roomy=put("room",table.create(5,string.rep("x",14000)))
            put("room",nil)
        end
        return roomy
    end
    -- VISE takes no writes at all while it can't open the file.
    local function works()
        if not open then open=put("room",1) put("room",nil) end
        return open
    end
    local function full()
        local n=size and size(store)
        return type(n)=="number" and n>=nearly
    end
    -- Three campaigns' worth of history can fill the store. The ones in it still play.
    local function start()
        if not room() then return nil,if full() then "full" else "storage" end
        local last=tonumber(store.get("campaigns")) or 0
        local tag=string.format("CAMP%04d",last+1)
        if not put("campaigns",last+1) or not put("unsaved",tag) then return nil,"storage" end
        return tag
    end
    -- One campaign can be played from every save. The saves keep their own tags.
    function c.shared()
        local tag=store.get("shared")
        return if number(tag) then tag else nil
    end
    function c.share(tag) return put("shared",tag) end
    function c.find()
        local gen,tag,why=c.read()
        if why then return nil,why end
        if gen==0 then return nil,"wait" end
        local n=number(tag)
        if tag~=nil and not n then return nil,"unread" end
        if not works() then return nil,"frozen" end
        if (n or c.shared()) and not room() and not full() then return nil,"storage" end
        c.saved()
        if c.shared() then return c.shared() end
        local last=tonumber(store.get("campaigns")) or 0
        if n then
            if n>last then put("campaigns",n) end
            if store.get("unsaved")==tag and counted==nil then watch() end
            return tag
        end
        -- Quitting before the game saved leaves a campaign without a save.
        -- Carry on with that one instead of starting over.
        tag=store.get("unsaved")
        if not number(tag) then
            tag,why=start()
            if not tag then return nil,why end
        end
        local ok,done=pcall(vise.gameui.save_set,NAME,gen,tag)
        if not ok or done~=true then return nil,"wait" end
        watch()
        return tag
    end
    -- A campaign of its own for the save that is loaded now. New Game in the pause
    -- menu keeps the old tag, because VISE only sees a save when one is loaded.
    function c.fresh()
        local gen,_,why=c.read()
        if why or gen==0 or c.shared() then return false end
        local tag
        tag,why=start()
        if not tag then return false,why end
        local ok,done=pcall(vise.gameui.save_set,NAME,gen,tag)
        if not ok or done~=true then return false,"wait" end
        watch()
        return true
    end
    function c.message(why) return messages[why] or messages.wait end
    return c
end
