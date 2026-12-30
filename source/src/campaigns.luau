-- VISE keeps a short tag inside each story save. Ours names the campaign that
-- belongs to the save, so no helper plugin has to identify save slots.
local NAME="Perpetuity Extended"
local messages={
    wait="Waiting for your story save to finish loading.",
    unread="VISE couldn't read this story save. Load it again to start your campaign.",
    unavailable="This VISE can't read story saves. Update VISE, then restart the game.",
    storage="VISE's storage limit is too low. Run Setup, or set max_storage_bytes = 1048576 in vise.ini.",
}
return function(vise)
    local c={}
    local store=vise.storage
    local counted,roomy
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
        if not room() then return nil,"storage" end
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
            tag=string.format("CAMP%04d",last+1)
            if not put("campaigns",last+1) or not put("unsaved",tag) then return nil,"storage" end
        end
        local ok,done=pcall(vise.gameui.save_set,NAME,gen,tag)
        if not ok or done~=true then return nil,"wait" end
        watch()
        return tag
    end
    function c.message(why) return messages[why] or messages.wait end
    return c
end
