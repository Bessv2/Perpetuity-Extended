-- What other mods can do with Extended: hear about jobs, ask about the current
-- one and bring their own. They get copies, so a running job stays ours.
local Guests=Guests or require("./guestjobs")
local each,all,prefix=20,60,"perpetuityextended"
return function(o)
    local A={}
    local S=o.S
    local list,refused,queue={},{},{}
    local events,exports=o.vise.events,o.vise.exports
    local function find(id) for i,s in ipairs(list) do if s.id==id then return i,s end end end
    local function add(t)
        local s,why=Guests.check(t)
        if s then
            local i,old=find(s.id)
            if old and old.mod~=s.mod then why="This id is already used by "..old.mod.."."
            elseif old then list[i]=s return true
            else
                local n=0
                for _,x in ipairs(list) do if x.mod==s.mod then n+=1 end end
                if n>=each then why="One mod can have "..each.." jobs waiting."
                elseif #list>=all then why="There are already "..all.." jobs waiting."
                else table.insert(list,s) refused[s.mod]=nil return true end
            end
        end
        local name=type(t)=="table" and type(t.mod)=="string" and #t.mod<=Guests.mods and t.mod or "Unnamed mod"
        if not refused[name] then o.log("Job refused / "..name.." / "..why) end
        refused[name]=why
        return false,why
    end
    local function remove(id)
        local i=find(id)
        if not i then return false,"No waiting job has this id." end
        table.remove(list,i)
        return true
    end
    local function details(j)
        local h,a=j.hunt,j.added
        local p=h or o.sites[j.site]
        return {id=if a then a.id else "john."..tostring(j.chapter),mod=if a then a.mod else "john",target=j.name,place=p.label,x=p.x,y=p.y,z=p.z,
            guards=h and h.guards or nil,fee=j.fee,active=j.active==true,found=h~=nil and h.found==true}
    end
    function A.list() return list end
    -- The next job another mod has for this campaign. Whoever was asked last goes to the back.
    function S.nextAdded(w)
        if w.options and w.options.addedJobs==false then return end
        for i,s in ipairs(list) do
            if not Guests.done(w,s.id) then
                table.remove(list,i) table.insert(list,s)
                return s
            end
        end
    end
    local function push(name,t) if #queue<64 then table.insert(queue,{prefix..":"..name,t}) end end
    function S.jobEvent(name,j,extra)
        local t=details(j)
        for k,v in pairs(extra or {}) do t[k]=v end
        push(name,t)
    end
    function A.ready() push("ready",{version=o.version}) end
    local warned=false
    -- Sent between two frames of our own work, never in the middle of a change.
    function A.flush()
        if not queue[1] then return end
        local now=queue
        queue={}
        if not events or not events.emit then return end
        for _,e in ipairs(now) do
            local ok,why=pcall(events.emit,e[1],e[2])
            if not ok and not warned then warned=true o.log("Add-on event not delivered / "..tostring(why)) end
        end
    end
    function A.status()
        local jobs,names,n={},{},0
        for _,s in ipairs(list) do
            if not jobs[s.mod] then jobs[s.mod]=0 n+=1 table.insert(names,s.mod) end
            jobs[s.mod]+=1
        end
        table.sort(names)
        local parts={}
        for _,m in ipairs(names) do table.insert(parts,m.." ("..jobs[m]..(if jobs[m]==1 then " job)" else " jobs)")) end
        local wrong={}
        for m,why in pairs(refused) do table.insert(wrong,m.." had a job refused: "..why) end
        table.sort(wrong)
        local about=if n>0 then "Bringing jobs: "..table.concat(parts,", ").."." else "Other mods can bring their own jobs for John to pass on. None have."
        if wrong[1] then about=wrong[1].." "..about end
        return {value=if n==0 then "None" elseif n==1 then "1 mod" else n.." mods",about=about,good=not wrong[1]}
    end
    if exports and exports.provide then
        for name,fn in pairs({add_job=add,remove_job=remove,job=function()
            local w=o.state()
            return if w and w.job then details(w.job) else nil
        end}) do pcall(exports.provide,prefix.."."..name,fn) end
    end
    return A
end
