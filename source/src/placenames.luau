-- Real Florida Overhaul renames places and apps on the map and phone. Read its
-- own lists while it runs, so the mod calls them the same. Only words on their
-- way to the screen change. Saves and comparisons keep GTA's names.
local areas={"state_and_waters","counties","vice_city","keys_and_outer_islands","beaches_and_islands","towns",
    "parks_and_landmarks","venues_and_nightlife","streets_and_highways","extra_streets"}
return function(vise,running,log,lists,load)
    local N={}
    load=load or require
    local every=10 -- seconds between checks for the overhaul's scripts
    local wait=0
    local places,apps=false,false
    local names -- GTA's name = the player's
    local index -- first word = rows, longest name first
    local memo,size={},0
    local own=""
    local function read(name,user)
        local ok,c=pcall(load,name)
        if not ok or type(c)~="table" then return end
        local enabled={}
        local found,mine=pcall(load,user)
        for _,t in ipairs({c,found and mine or nil}) do
            if type(t)=="table" and type(t.enabled)=="table" then
                for k,v in pairs(t.enabled) do enabled[k]=v end
            end
        end
        return c,enabled
    end
    local function rows(list,enabled,key,word,fn)
        list=type(list)=="table" and enabled[key]~=false and list[key]
        if type(list)~="table" then return end
        for _,row in ipairs(list) do
            if type(row)=="table" and type(row.orig)=="string" and type(row[word])=="string" then fn(row.orig,row[word]) end
        end
    end
    local function reindex()
        index,memo,size=nil,{},0
        if not next(names) then return end
        index={}
        local function add(from,to)
            local first=from:match("^%w+")
            if not first then return end
            index[first]=index[first] or {}
            table.insert(index[first],{from=from,to=to,n=#from})
        end
        for from,to in pairs(names) do if from~=own then add(from,to) end end
        -- Text that already holds a new name, or the player's own crew, stays put.
        for _,to in pairs(names) do if not names[to] and to~=own then add(to,to) end end
        if own~="" then add(own,own) end
        for _,list in pairs(index) do table.sort(list,function(a,b) return a.n>b.n end) end
    end
    local function rebuild()
        names={}
        local c,enabled
        if places then c,enabled=read("real_south_florida_places","user_real_south_florida") end
        if c and type(c.categories)=="table" then
            for _,key in ipairs(areas) do
                rows(c.categories,enabled,key,"name",function(from,to) names[from]=names[from] or to end)
            end
            local whole={}
            for key in pairs(c.categories) do
                if key~="map_descriptions" then rows(c.categories,enabled,key,"name",function(from,to) whole[from]=whole[from] or to end) end
            end
            -- A job location has the map's exact label. An area name inside one the
            -- map leaves alone must stay too.
            if next(names) or next(whole) then
                for _,list in ipairs(lists) do
                    for _,v in ipairs(list) do names[v.label]=whole[v.label] or v.label end
                end
            end
        end
        c=nil
        if apps then c,enabled=read("real_apps_vi_config","user_real_apps_vi") end
        if c then
            rows(c.apps,enabled,"cashapp","text",function(from,to) if from=="BuckMe" then names[from]=names[from] or to end end)
        end
        reindex()
        if index then log("Using Real Florida Overhaul's place and app names.") end
    end
    function N.tick(dt)
        wait-=dt
        if wait>0 then return end
        wait=every
        local a,b=running(vise,"real_south_florida"),running(vise,"real_apps_vi")
        if a==places and b==apps then return end
        places,apps=a,b
        rebuild()
    end
    -- The crew's name is the player's. Never treat it as a place.
    function N.keep(text)
        if text==own then return end
        own=text
        if index then reindex() end
    end
    -- Which of the overhaul's scripts run is known here. Ask instead of looking again.
    function N.on() return places or apps end
    function N.remembered() return size end
    function N.show(s)
        if not index or type(s)~="string" then return s end
        local known=memo[s]
        if known then return known end
        local out,at,from={},1,1
        while true do
            local a,b=s:find("%w+",at)
            if not a then break end
            at=b+1
            for _,row in ipairs(index[s:sub(a,b)] or {}) do
                local stop=a+row.n
                if s:sub(a,stop-1)==row.from and not s:find("^%w",stop) then
                    table.insert(out,s:sub(from,a-1))
                    table.insert(out,row.to)
                    at,from=stop,stop
                    break
                end
            end
        end
        local text=if #out>0 then table.concat(out)..s:sub(from) else s
        if size>=500 then memo,size={},0 end
        memo[s]=text size+=1
        return text
    end
    return N
end
