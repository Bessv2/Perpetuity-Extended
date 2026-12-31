-- Archive all distinct dispatches. Only a counter and compact job details need to be saved.
-- 0.1.2 story IDs start at 101. Retain them separately from the numbered sequence.
local Guests=Guests or require("./guestjobs")
local Twists=Twists or require("./twists")
local Mail={}
local function put(w)
    w.dogSent+=1
    if #w.letters>=100 then table.remove(w.letters) end
    table.insert(w.letters,1,(w.dogSent-1)%100+1)
end
function Mail.init(w)
    if w.dogVersion~=1 then
        local old={}
        if type(w.letters)=="table" then
            for _,id in ipairs(w.letters) do
                if type(id)=="number" and id>=101 and id<=1812 then table.insert(old,id) end
            end
        end
        w.oldMail=old
        w.dogVersion=1
        w.dogSent=0
        w.letters={}
    end
    if not w.letters then
        w.letters={}
        for n=1,math.min(w.dogSent,100) do
            w.letters[n]=(w.dogSent-n)%100+1
        end
    end
    w.oldMail=w.oldMail or {}
    if w.job and not w.job.chapter and not w.job.added then
        w.job.chapter=Mail.open(w)
        w.job.note=Mail.preview(2*w.job.chapter-1)
    end
end
function Mail.snapshot(w)
    local out=table.clone(w)
    out.news=nil
    out.letters=nil
    Guests.store(out)
    if out.oldMail and #out.oldMail==0 then out.oldMail=nil end
    -- History is stored independently. Keep a short fallback for 0.1.2 readers.
    if #w.feed>8 then
        out.feed={}
        table.move(w.feed,1,8,1,out.feed)
    end
    return out
end
-- VISE caps each saved value at 1024 nodes, regardless of the file size.
-- Compact only large snapshots. Keep money, jobs and officer identities readable
-- and commit all the optional records in the same atomic campaign write.
local function nodes(v)
    local n=1
    for _,a in pairs(v) do n+=if type(a)=="table" then nodes(a) else 1 end
    return n
end
local function pack(rows)
    if not rows then return end
    local result={}
    for _,r in ipairs(rows) do
        local fields={}
        for k,v in pairs(r) do
            local t=type(v)
            assert(t=="string" or t=="number" or t=="boolean")
            local s=tostring(v):gsub("[%%~|]",function(c) return string.format("%%%02X",string.byte(c)) end)
            table.insert(fields,k.."="..t:sub(1,1)..s)
        end
        table.insert(result,table.concat(fields,"|"))
    end
    return table.concat(result,"~")
end
local function unpackRows(s)
    if not s or s=="" then return end
    local rows={}
    for _,line in ipairs(string.split(s,"~")) do
        local row={}
        for _,entry in ipairs(string.split(line,"|")) do
            local k,t,v=entry:match("^(%w+)=([nsb])(.*)$")
            assert(k)
            row[k]=if t=="s" then v:gsub("%%(%x%x)",function(h) return string.char(tonumber(h,16)) end)
                elseif t=="b" then v=="true" else assert(tonumber(v))
        end
        table.insert(rows,row)
    end
    return rows
end
-- Runs keep several small lists. One string each keeps them far below the
-- node limit, whatever else the campaign holds.
local function packRuns(r)
    local main={}
    for k,v in pairs(r) do if type(v)~="table" then main[k]=v end end
    for _,k in ipairs({"stock","made"}) do for kind,n in pairs(r[k] or {}) do main[k..kind]=n end end
    local taken,buyers={},{}
    for label,n in pairs(r.taken or {}) do table.insert(taken,{label=label,n=n}) end
    for kind,b in pairs(r.buyers or {}) do table.insert(buyers,{kind=kind,from=b.from,untilTime=b.untilTime,a=b.list[1],b=b.list[2],c=b.list[3]}) end
    return {main=pack({main}),active=r.active and pack({r.active}),tip=r.tip and pack({r.tip}),last=r.last and pack({r.last}),
        crew=pack(r.crew or {}),taken=pack(taken),buyers=pack(buyers)}
end
local function unpackRuns(s)
    local r={stock={},made={},taken={},buyers={},crew=unpackRows(s.crew) or {}}
    for k,v in pairs(unpackRows(s.main)[1]) do
        local list,kind=k:match("^(stock)(%w+)$")
        if not list then list,kind=k:match("^(made)(%w+)$") end
        if list then r[list][kind]=v else r[k]=v end
    end
    for _,k in ipairs({"active","tip","last"}) do if s[k] then r[k]=unpackRows(s[k])[1] end end
    for _,t in ipairs(unpackRows(s.taken) or {}) do r.taken[t.label]=t.n end
    for _,b in ipairs(unpackRows(s.buyers) or {}) do r.buyers[b.kind]={from=b.from,untilTime=b.untilTime,list={b.a,b.b,b.c}} end
    return r
end
function Mail.storage(w)
    local out=Mail.snapshot(w)
    if type(w.runs)=="table" then
        local ok,s=pcall(packRuns,w.runs)
        out.runs=if ok then s else nil
    end
    -- Pack small groups so a long history stays below the per-value node
    -- limit and never needs a separate write or a separate reset key.
    if w.links then
        out.links=nil
        out.contacts={}
        for i=1,#w.links,12 do
            table.insert(out.contacts,pack(table.move(w.links,i,math.min(i+11,#w.links),1,{})))
        end
    end
    if nodes(out)<980 then return out end
    local mem={displaced=pack(w.displaced),locals=pack(w.locals)}
    out.displaced=nil out.locals=nil
    if w.claim and w.claim.guards then
        mem.guards=pack(w.claim.guards)
        out.claim=table.clone(w.claim)
        out.claim.guards=nil
    end
    out.bases={}
    for i,base in ipairs(w.bases) do
        local b=table.clone(base)
        out.bases[i]=b
        local rows={}
        for _,key in ipairs({"head","next"}) do
            local p=b[key]
            -- Preserve the row offsets used by the existing journal.
            if not p and key=="next" then table.insert(rows,{uid=0}) continue end
            b[key]={uid=p.uid,name=p.name,trait=p.trait,grudge=p.grudge,wins=p.wins}
            local extras={uid=p.uid}
            for k,v in pairs(p) do if b[key][k]==nil then extras[k]=v end end
            table.insert(rows,extras)
        end
        table.insert(rows,b.localMember or {uid=0})
        for _,p in ipairs(b.vets or {}) do table.insert(rows,p) end
        b.vets=nil b.localMember=nil
        mem["b"..i]=pack(rows)
    end
    out.memory18=mem
    return out
end
-- John tells a different story since RC22, and one target has a new name.
-- A save keeps its job, money and receipts, and drops his old words.
local function renamed(s) return if type(s)=="string" then (s:gsub("Owen Finch","Owen Frost")) else s end
function Mail.retell(w,rows)
    if w.tale==2 then return end
    for i=#rows,1,-1 do
        local r=rows[i]
        if type(r.who)=="string" and r.who:sub(1,8)=="John Dog" then table.remove(rows,i)
        else r.text=renamed(r.text) end
    end
end
function Mail.restore(w)
    Guests.restore(w)
    if w.tale~=2 then
        for _,j in ipairs({w.job or {},w.retired or {},w.reply or {}}) do
            if j.added then continue end
            j.name=renamed(j.name)
            if j.note and j.chapter then j.note=Mail.preview(2*j.chapter-1) end
            j.aside=nil
        end
        if w.reply and w.reply.chapter then w.reply.text=Mail.preview(w.reply.chapter*2) end
        w.dogLedger=renamed(w.dogLedger)
        w.dogNotes=nil w.echoPending=nil
        if w.retired and w.retired.said then w.retired.said=nil end
    end
    if type(w.runs)=="table" and w.runs.main then
        -- A damaged run must never keep the campaign from loading.
        local ok,r=pcall(unpackRuns,w.runs)
        w.runs=if ok then r else nil
    end
    if w.contacts then
        w.links={}
        for _,s in ipairs(w.contacts) do
            local rows=unpackRows(s)
            table.move(rows,1,#rows,#w.links+1,w.links)
        end
        w.contacts=nil
    end
    local mem=w.memory18
    if not mem then return end
    w.displaced=unpackRows(mem.displaced)
    w.locals=unpackRows(mem.locals)
    if mem.guards then w.claim.guards=unpackRows(mem.guards) end
    for i,b in ipairs(w.bases) do
        local rows=unpackRows(mem["b"..i])
        -- A rollback can have changed the roster since this snapshot.
        if rows[1].uid~=b.head.uid or rows[2].uid~=(if b.next then b.next.uid else 0) then continue end
        for k,v in pairs(rows[1]) do b.head[k]=v end
        if b.next then for k,v in pairs(rows[2]) do b.next[k]=v end end
        if rows[3].uid~=0 then b.localMember=rows[3] end
        if #rows>3 then b.vets=table.move(rows,4,#rows,1,{}) end
    end
    w.memory18=nil
end
function Mail.open(w)
    if not w.letters or w.dogVersion~=1 then Mail.init(w) end
    if w.dogSent%2==0 then put(w) end
    return math.ceil(w.letters[1]/2)
end
-- how: "saved" or "lost", when a job ended another way than John's letter expects.
function Mail.read(key,how)
    if key>100 then return Legacy.read(key) end
    local p=Dispatches[key]
    local t=how and key%2==0 and Twists[key/2]
    local last=t and (if how=="saved" then t.alive elseif how=="lost" then t.dead else nil)
    return if last then {p[1],p[2],last,p[4]} else p
end
function Mail.preview(key,how)
    local p=Mail.read(key,how)
    local text=p[1]
    if #text>77 then
        local first=text:match("^.-[%.%?!]")
        if first and #first<=77 then return first end
        return (text:sub(1,74):gsub("%s+%S*$","")).."..."
    end
    return text
end
local remarks={
    [0]={"Neither of the extras, I'm afraid. The fee's still yours.","It's done, and it was messy. I'll pay what I promised.","I won't pretend that was tidy. You'll get the fee."},
    [1]={"One of the two extras. I've added it on.","You got one of the extras, so that's in there with the fee.","Half the extras. That's better than I'd have managed."},
    [2]={"Both extras. I've paid the lot.","Everything I asked for, and both extras with it.","You did all of it. I had to go and find more money."}
}
function Mail.assessment(chapter,count)
    local options=remarks[count]
    return options[(chapter-1)%#options+1]
end
-- A clean exit amends the existing receipt without creating another letter.
function Mail.receipt(w,chapter,site,name,fee,count,street)
    local pattern="~"..chapter.."|[^~]*"
    local row=table.concat({chapter,site,fee,count,if street then 1 else 0,(name:gsub("[~|]"," "))},"|")
    w.dogLedger="~"..row..((w.dogLedger or ""):gsub(pattern,""))
end
function Mail.finish(w,j,fee,count,street)
    local chapter=j.chapter or Mail.open(w)
    local key=chapter*2
    if w.letters[1]~=key-1 then return end
    put(w)
    local notes=(w.dogNotes or ""):gsub("~"..chapter.."|[^~]*","")
    if j.aside then notes="~"..chapter.."|"..j.aside:gsub("~"," ")..notes end
    w.dogNotes=if notes~="" then notes else nil
    w.lastReceipt=w.world
    -- Keep the latest receipt for each story installment. No simulated money enters the bank here.
    Mail.receipt(w,chapter,if j.hunt then (if j.hunt.edition==2 then 200 else 100)+j.hunt.index else j.site,j.name,fee,count,street)
    return chapter
end
function Mail.details(w,chapter)
    local site,fee,count,street,name=(w.dogLedger or ""):match("~"..chapter.."|(%d+)|(%d+)|(%d+)|(%d+)|([^~]+)")
    if not site then return end
    return tonumber(site),fee,count,street=="1",name
end
function Mail.count(w)
    return #w.letters+#w.oldMail
end
function Mail.at(w,index)
    return w.letters[index] or w.oldMail[index-#w.letters]
end
-- One row per completed job, plus the current chapter. On a new cycle the
-- previous receipt remains readable until this chapter is completed again.
function Mail.rows(w)
    local n=w.dogSent
    return math.min(50,math.floor(n/2))+n%2+#w.oldMail+(if w.job and w.job.added then 1 else 0)
end
function Mail.thread(w,i)
    -- A job from another mod sits on top while it lasts. Its key is 0.
    if w.job and w.job.added then
        if i==1 then return 0,false end
        i-=1
    end
    local n=w.dogSent
    if n%2==1 and i==1 then return n%100,false end
    local k=i-n%2
    local count=math.floor(n/2)
    if k>math.min(count,50) then return w.oldMail[k-math.min(count,50)],false end
    return (count-k)%50*2+1,true
end
return Mail
