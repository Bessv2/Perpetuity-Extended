-- Jobs that other mods bring. John passes them on, and his own letters stay
-- in order. A campaign keeps its own copy of a job it has started, so the
-- mod that brought it can be removed at any time.
local validText=validText or require("./labeltext")
local G={mods=32,ids=64,names=26,letters=900}
local extras={quiet=true,clean=true,cold=true,fast=true,study=true,identify=true,solo=true}
G.extras="quiet, clean, cold, fast, study, identify or solo"
local function number(n,low,high) return type(n)=="number" and n==n and n>=low and n<=high end
local function text(s,most) return type(s)=="string" and #s<=most and s:find("%S")~=nil and not s:find("[%c~|]") and validText(s) end
-- A clean copy of what the other mod sent, or nothing and the reason.
function G.check(t)
    if type(t)~="table" then return nil,"A job must be a table." end
    if not text(t.mod,G.mods) or t.mod:lower()=="john" then return nil,"mod must be your mod's name, up to "..G.mods.." characters." end
    if type(t.id)~="string" or #t.id>G.ids or not t.id:find("^[%w%._%-]+$") then return nil,"id must be up to "..G.ids.." letters, numbers, dots or dashes." end
    for _,k in ipairs({"client","target","place"}) do
        local most=if k=="target" then G.names else G.mods
        if not text(t[k],most) then return nil,k.." must be text of up to "..most.." characters on one line." end
    end
    if not text(type(t.letter)=="string" and t.letter:gsub("\n"," ") or nil,G.letters) then return nil,"letter must be text of up to "..G.letters.." characters." end
    for _,k in ipairs({"x","y"}) do if not number(t[k],-20000,20000) then return nil,k.." must be a map position." end end
    if not number(t.z,-200,2000) then return nil,"z must be a map height." end
    local guards=if t.guards==nil then 2 else t.guards
    if not number(guards,2,4) or guards%1~=0 then return nil,"guards must be 2, 3 or 4." end
    if not number(t.fee,100,25000) then return nil,"fee must be from 100 to 25000." end
    local b=if t.bonuses==nil then {"quiet","clean"} else t.bonuses
    if type(b)~="table" or #b~=2 or not extras[b[1]] or not extras[b[2]] or b[1]==b[2] then return nil,"bonuses must be two different ones out of "..G.extras.."." end
    if t.again~=nil and type(t.again)~="boolean" then return nil,"again must be true or false." end
    return {mod=t.mod,id=t.id,client=t.client,target=t.target,place=t.place,letter=t.letter,x=t.x,y=t.y,z=t.z,
        guards=guards,fee=math.floor(t.fee/25)*25,bonuses={b[1],b[2]},again=t.again==true}
end
function G.make(w,s,looks)
    w.serial+=1
    local seed=((w.searchSeed or w.rng)+w.serial*7919)%2147483646+1
    local j={site=0,uid=w.serial,owner="Civilian",name=s.target,model=looks[seed%#looks+1],fee=s.fee,reward=math.floor(s.fee/50+.5)*25,
        rank=if s.guards==4 then "Boss" elseif s.guards==3 then "Captain" else "Member",issued=w.t,active=false,bonuses=table.clone(s.bonuses),
        hunt={edition=3,label=s.place,x=s.x,y=s.y,z=s.z,radius=150,limit=44,seed=seed,found=false,guards=s.guards},
        flags={quiet=true,cold=true,clean=true,fast=true},
        added={mod=s.mod,id=s.id,client=s.client,letter=s.letter,again=s.again or nil}}
    for _,k in ipairs(j.bonuses) do j.flags[k]=true end
    return j
end
function G.valid(j)
    local a,h=j.added,j.hunt
    if type(a)~="table" or type(h)~="table" or type(j.bonuses)~="table" or type(j.flags)~="table" then return false end
    for _,k in ipairs({"mod","id","client","letter"}) do if type(a[k])~="string" then return false end end
    for _,k in ipairs({"x","y","z","radius","limit","seed","guards"}) do if type(h[k])~="number" then return false end end
    return j.site==0 and j.owner=="Civilian" and type(j.uid)=="number" and type(j.name)=="string" and type(j.model)=="string" and type(h.label)=="string"
        and type(j.fee)=="number" and type(j.reward)=="number" and extras[j.bonuses[1]]==true and extras[j.bonuses[2]]==true
end
function G.letter(j) return {j.added.letter,"","",j.added.client} end
function G.done(w,id) return type(w.added)=="table" and type(w.added.done)=="string" and w.added.done:find("~"..id.."~",1,true)~=nil end
function G.finish(w,j)
    if j.added.again or G.done(w,j.added.id) then return end
    w.added=w.added or {}
    -- Oldest first out. Sixty jobs can wait at once, and this remembers far more.
    local list=(w.added.done or "~")..j.added.id.."~"
    while #list>6000 do list=list:gsub("^~[^~]*","",1) end
    w.added.done=list
end
-- Older versions only accept one of John's jobs, so ours travels beside them.
function G.store(out)
    local a=type(out.added)=="table" and table.clone(out.added) or {}
    a.job=nil
    if out.job and out.job.added then a.job=out.job out.job=nil end
    local r=out.retired
    if r and r.added then out.retired={name=r.name,site=r.site,hunt=r.hunt,status=r.status} end
    out.added=if next(a) then a else nil
end
function G.restore(w)
    local a=w.added
    if a==nil then return end
    if type(a)~="table" then w.added=nil return end
    if type(a.done)~="string" then a.done=nil end
    if type(a.john)~="table" then a.john=nil end
    if a.turn~="john" then a.turn=nil end
    local j=a.job
    a.job=nil
    if not w.job and type(j)=="table" and G.valid(j) then w.job=j end
    if not next(a) then w.added=nil end
end
return G
