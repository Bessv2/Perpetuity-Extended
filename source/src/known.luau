-- What you learned, who owes you and how John takes it. One small table on the
-- campaign, every list packed into a string: VISE counts parts, not length.
local K={wait=86400}
local caps={leads=3600,owes=1500,scenes=3000,free=600}
local function text(s) return (tostring(s):gsub("[%c~|]+"," "):gsub("%s+"," "):sub(1,40)) end
local function state(w)
    local k=w.known
    if type(k)~="table" then k={} w.known=k end
    for key in pairs(caps) do if type(k[key])~="string" then k[key]="" end end
    for _,key in ipairs({"gone","row","crewAt"}) do if type(k[key])~="number" then k[key]=0 end end
    return k
end
-- Newest first. The oldest entries make room.
local function add(k,key,entry)
    local s="~"..entry..k[key]
    while #s>caps[key] do s=s:match("^(.*)~[^~]*$") end
    k[key]=s
end
local function drop(k,key,id)
    local s="~"..id.."|"
    local at=k[key]:find(s,1,true)
    if not at then return nil end
    local stop=k[key]:find("~",at+1,true) or #k[key]+1
    local row=k[key]:sub(at+1,stop-1)
    k[key]=k[key]:sub(1,at-1)..k[key]:sub(stop)
    return row
end
local function row(k,key,id)
    local at=k[key]:find("~"..id.."|",1,true)
    if not at then return nil end
    return k[key]:sub(at+1,(k[key]:find("~",at+1,true) or #k[key]+1)-1)
end

-- Leads
function K.has(w,id) return row(state(w),"leads",id)~=nil end
function K.learn(w,id,from)
    if K.has(w,id) then return false end
    add(state(w),"leads",id.."|"..math.floor(w.world or 0).."|"..text(from))
    return true
end
function K.leads(w)
    local list={}
    for id,at,from in state(w).leads:gmatch("~([^|~]+)|(%d+)|([^~]*)") do table.insert(list,{id=id,at=tonumber(at),from=from}) end
    return list
end

function K.at(w,id)
    local r=row(state(w),"leads",id)
    return r and tonumber(r:match("^[^|]+|(%d+)|"))
end

-- Your crew brings something up once a day. A family can leave the war: they
-- stop raiding you until you take something from them.
function K.crewReady(w) local at=state(w).crewAt return at==0 or (w.world or 0)+1-at>=K.wait end
function K.crewTalked(w) state(w).crewAt=math.floor(w.world or 0)+1 end
function K.family(w) local f=state(w).family return if type(f)=="string" then f else nil end
function K.setFamily(w,id) state(w).family=id end
function K.sworn(w,id) return type(w.known)=="table" and w.known.sworn==id and id~=nil end
function K.swear(w,id) state(w).sworn=id end
function K.breakPact(w,id)
    if not K.sworn(w,id) then return false end
    w.known.sworn=nil
    return true
end

-- Favors
local function favor(s)
    local uid,amount,at,name=(s or ""):match("^(%d+)|(%d+)|(%d+)|(.*)$")
    return uid and {uid=tonumber(uid),amount=tonumber(amount),at=tonumber(at),name=name} or nil
end
function K.owe(w,uid,name,amount)
    local k=state(w)
    drop(k,"owes",uid)
    add(k,"owes",string.format("%.0f|%d|%d|%s",uid,amount,math.floor(w.world)+K.wait,text(name)))
end
function K.owed(w,uid) return favor(row(state(w),"owes",uid)) end
function K.broke(w,uid) return drop(state(w),"owes",uid)~=nil end
function K.due(w)
    local k=state(w)
    if k.owes=="" then return nil end
    for s in k.owes:gmatch("~([^~]+)") do
        local r=favor(s)
        if r and w.world>=r.at then drop(k,"owes",r.uid) return r end
    end
end

-- John's patience
function K.free(w,chapter)
    local r=row(state(w),"free",chapter)
    return r and r:match("|(%a+)$")
end
function K.kept(w,chapter) drop(state(w),"free",chapter) end
-- saved: he lived because of you. lost: he died after John had warned you.
function K.closed(w,chapter,how) local k=state(w) drop(k,"free",chapter) add(k,"free",chapter.."|"..how) end
function K.letGo(w,chapter,paid)
    local k=state(w)
    drop(k,"free",chapter)
    add(k,"free",chapter.."|"..(if paid then "paid" else "free"))
    k.gone=math.min(3,k.gone+(if paid then 2 else 1))
    k.row=0
end
function K.finished(w)
    local k=state(w)
    if k.gone==0 then return end
    k.row+=1
    if k.row>=2 then k.gone,k.row=0,0 end
end
function K.patience(w) return 3-state(w).gone end
function K.rate(w) return if state(w).gone>=3 then .75 else 1 end

-- Scenes
function K.mark(w,id,how) local k=state(w) drop(k,"scenes",id) add(k,"scenes",id.."|"..how) end
function K.scene(w,id) local r=row(state(w),"scenes",id) return r and r:match("|(%a+)$") end
function K.bytes(w)
    local n=40
    for key in pairs(caps) do n+=#key+6+#state(w)[key] end
    return n
end
return K
