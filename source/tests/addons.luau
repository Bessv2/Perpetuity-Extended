-- Jobs and events for other mods. The campaign must stay safe whatever they do.
local campaign,C,settings,_,_,Mail=table.unpack(require("../release/Extended/scripts/PerpetuityExtended"))
local Own=require("../release/Extended/scripts/lib/perpetuityextended_extras")
local Addons,Guests=Own.addons,Own.guests
local Hunts=require("../release/Extended/scripts/lib/perpetuityextended_letters").hunts
local cfg=table.clone(settings)
cfg.hunts=true
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local function spec(t)
    local s={mod="Diner Jobs",id="dinerjobs.rosa",client="Rosa Quintero",target="Walt Avery",letter="He has eaten here for nine years and never once paid.",
        place="Rosa's Diner",x=-300.2,y=2298.9,z=3.5,guards=2,fee=1500,bonuses={"quiet","clean"}}
    for k,v in pairs(t or {}) do s[k]=v end
    return s
end
local function setup(seed)
    local f={sent={},offered={},log={}}
    f.S=campaign(C,cfg)
    f.w=f.S.new(seed or 41) f.w.options={} Mail.init(f.w)
    local names={}
    f.vise={events={emit=function(n,t) if f.broken then error("listener broke") end table.insert(f.sent,{n=n,t=t}) end},
        exports={provide=function(n,fn) names[n]=fn end}}
    f.call=function(n,...) return names["perpetuityextended."..n](...) end
    f.state=function() return f.w end
    f.addons=Addons({vise=f.vise,S=f.S,sites=C.sites,state=f.state,log=function(s) table.insert(f.log,s) end})
    function f.next() f.w.offerWorld=nil f.w.world+=8000 f.w.offerAt=0 f.S.offer(f.w,0,0) return f.w.job end
    function f.kill() local j=f.w.job if not j.active then assert(f.S.accept(f.w)) end j.hunt.found=true assert(f.S.completeHunt(f.w,j)) return j end
    function f.names() f.addons.flush() local s={} for i,e in ipairs(f.sent) do s[i]=e.n:gsub("^perpetuityextended:","")..(if e.t and e.t.reason then "/"..e.t.reason else "") end return table.concat(s," ") end
    return f,f.w
end
test("every broken rule gets a plain reason and nothing is added",function()
    local f=setup()
    local bad={{"mod",""},{"mod",string.rep("a",33)},{"mod","john"},{"id",nil},{"id","has spaces"},{"id",string.rep("x",65)},{"client",5},{"target",string.rep("W",27)},{"place",""},
        {"letter",string.rep("a",901)},{"letter",""},{"x",0/0},{"y",math.huge},{"z","3"},{"x",90000},{"guards",1},{"guards",5},{"guards",2.5},{"fee",99},{"fee",25001},{"fee","lots"},
        {"bonuses",{"quiet"}},{"bonuses",{"quiet","quiet"}},{"bonuses",{"quiet","public"}},{"bonuses","quiet"},{"again","yes"},{"place","Two\nlines"},{"target","A~B|C"}}
    for _,b in ipairs(bad) do
        local s=spec() s[b[1]]=b[2]
        local ok,why=f.call("add_job",s)
        assert(ok==false and type(why)=="string" and #why>8 and why:find(b[1],1,true),tostring(b[1]).." / "..tostring(why))
    end
    same(f.call("add_job",nil),false) same(f.call("add_job","job"),false)
    same(#f.addons.list(),0)
    same(f.call("add_job",spec()),true)
    local ok,why=f.call("add_job",spec({mod="Other"})) same(ok,false) assert(why:find("Diner Jobs",1,true))
    same(f.call("add_job",spec({fee=2000})),true) same(#f.addons.list(),1)
end)
test("twenty jobs from one mod, sixty in all",function()
    local f=setup()
    for m=1,3 do for n=1,20 do same(f.call("add_job",spec({mod="Mod"..m,id="m"..m.."."..n})),true) end
        same(f.call("add_job",spec({mod="Mod"..m,id="m"..m..".x"})),false) end
    same(f.call("add_job",spec({mod="Mod4",id="m4.1"})),false)
    same(f.call("remove_job","m1.1"),true) same(f.call("remove_job","m1.1"),false) same(f.call("add_job",spec({mod="Mod4",id="m4.1"})),true)
end)
test("John goes first, then they take turns, and none of his letters is used up",function()
    local f,w=setup()
    f.call("add_job",spec()) f.call("add_job",spec({id="dinerjobs.two",target="Bea Holt"}))
    local seen={}
    for i=1,5 do local j=f.next() seen[i]=if j.added then j.added.id else "john "..j.chapter f.kill() end
    same(table.concat(seen,", "),"john 1, dinerjobs.rosa, john 2, dinerjobs.two, john 3")
    same(f.next().chapter,4) -- both are finished, and neither comes back
end)
test("a job marked again comes back, and one that is passed is asked again later",function()
    local f,w=setup() f.call("add_job",spec({again=true})) f.next() f.kill()
    same(f.next().added.id,"dinerjobs.rosa") f.kill() f.next() f.kill() same(f.next().added.id,"dinerjobs.rosa")
    f,w=setup() f.call("add_job",spec()) f.next() f.kill() f.next() f.S.pass(w)
    same(f.next().chapter,2) f.kill() same(f.next().added.id,"dinerjobs.rosa")
end)
test("a John letter you put off is kept while another mod's job comes in between",function()
    local f,w=setup() f.next() f.kill()
    local j=f.next() same(j.chapter,2) f.S.pass(w)
    f.call("add_job",spec())
    same(f.next().added.id,"dinerjobs.rosa") f.kill()
    same(f.next(),j) same(j.chapter,2) same(w.dogSent,3)
    -- One you dropped still shows whose it was.
    f.S.accept(w) f.S.pass(w) f.call("add_job",spec({id="dinerjobs.c"})) f.next() same(w.added.john.name,j.name) same(w.added.john.status,"Abandoned") f.kill()
    same(f.next().chapter,2)
end)
test("the fee, bonuses and guards are what was asked, and it pays like any job",function()
    local f,w=setup() f.call("add_job",spec({guards=4,fee=3010,bonuses={"solo","fast"}})) f.next() f.kill()
    local before,jobs=w.pending,w.jobs
    local j=f.next()
    same(j.fee,3000) same(j.reward,1500) same(j.hunt.guards,4) same(j.name,"Walt Avery") same(j.hunt.label,"Rosa's Diner") same(f.S.live(w,j),true)
    same(table.concat(j.bonuses,","),"solo,fast") assert(j.hunt.x==-300.2 and j.hunt.radius>0 and j.hunt.limit>0 and type(j.model)=="string")
    f.kill() same(w.pending,before+6000) same(w.jobs,jobs+1) same(w.reply.uid,j.uid) same(w.reply.chapter,nil)
end)
test("saving in the middle and removing the add-on leaves a job you can finish",function()
    local f,w=setup() f.call("add_job",spec()) f.next() f.kill() f.next() f.S.accept(w) w.job.hunt.found=true
    local saved=Mail.storage(w)
    same(saved.job,nil) same(saved.added.job.added.id,"dinerjobs.rosa") assert(w.job,"saving took the job away")
    local g=setup() g.w=saved Mail.restore(saved) same(g.S.valid(saved),true) Mail.init(saved) g.S.resumeTarget(saved)
    same(saved.job.name,"Walt Avery") same(saved.job.active,true) same(saved.added.job,nil)
    local due=saved.pending g.kill() assert(saved.pending>due) same(g.next().chapter,2)
    g.call("add_job",spec()) g.kill() same(g.next().chapter,3) -- finished once, remembered after the reload
end)
test("the version before this one can still open the campaign",function()
    local f,w=setup() f.call("add_job",spec()) f.next() f.kill() f.next() f.S.accept(w)
    local out=Mail.storage(w)
    -- What it checks: a saved job must be one of John's, and it knows nothing about ours.
    same(out.job,nil) same(out.retired,nil) f.S.pass(w) f.next() f.S.pass(w)
    f.call("add_job",spec({id="dinerjobs.b"})) f.next() f.S.pass(w) out=Mail.storage(w)
    assert(not out.retired or not out.retired.bonuses or out.retired.chapter)
    same(f.S.valid(out),true)
end)
test("a damaged add-on job is dropped, never the campaign",function()
    for _,b in ipairs({"text",{},{name="A",fee=5},{added={id="x"},hunt={x="1"}}}) do
        local f,w=setup() local out=Mail.storage(w) out.added={job=b,done=4,john=7}
        Mail.restore(out) same(f.S.valid(out),true) same(out.job,nil) f.w=out Mail.init(out) f.S.resumeTarget(out) assert(f.next())
    end
end)
test("each change is announced once, in order",function()
    local f,w=setup() f.addons.ready() f.call("add_job",spec()) f.next() f.kill()
    same(f.names(),"ready job_offered job_accepted job_finished")
    local done=f.sent[4].t same(done.mod,"john") same(done.id,"john.1") assert(done.earned==w.pending and #done.bonuses_met<=2) same(done.target,w.reply.name)
    f.sent={} f.next() f.S.accept(w) f.S.jobEvent("target_found",w.job) f.S.pass(w)
    same(f.names(),"job_offered job_accepted target_found job_closed/abandoned")
    local t=f.sent[1].t same(t.mod,"Diner Jobs") same(t.id,"dinerjobs.rosa") same(t.place,"Rosa's Diner") same(t.x,-300.2) same(t.guards,2) same(t.fee,1500)
    f.sent={} f.next() f.S.pass(w) same(f.names(),"job_offered job_closed/passed")
    f.sent={} w.options.addedJobs=false f.next() f.S.accept(w) w.job.hunt.found=true f.S.letGo(w,w.job.uid,nil) same(f.names(),"job_offered job_accepted job_closed/let_go")
end)
test("asking about the current job gives a copy",function()
    local f,w=setup() same(f.call("job"),nil) f.next()
    local t=f.call("job") same(t.target,w.job.name) same(t.active,false) same(t.found,false) t.target="X" t.fee=1 assert(w.job.name~="X" and w.job.fee~=1)
    f.w=nil same(f.call("job"),nil)
end)
test("a listener that breaks, or a VISE without events, stops nothing",function()
    local f,w=setup() f.broken=true f.next() f.addons.flush() f.addons.flush() same(#f.log,1)
    local S=campaign(C,cfg) local a=Addons({vise={},S=S,sites=C.sites,state=function() end,log=function() end}) a.ready() a.flush() a.flush()
    a=Addons({vise={events={},exports={provide=function() error("taken") end}},S=S,sites=C.sites,state=function() end,log=function() end}) a.ready() a.flush()
end)
test("switched off, only John writes",function()
    local f,w=setup() f.call("add_job",spec()) w.options.addedJobs=false
    f.next() f.kill() same(f.next().chapter,2)
    w.options.addedJobs=true f.kill() same(f.next().added.id,"dinerjobs.rosa")
end)
test("the letter page shows it above John's, with its own words and directions",function()
    local f,w=setup() f.call("add_job",spec()) f.next() f.kill() local rows=Mail.rows(w)
    f.next() same(Mail.rows(w),rows+1) same(Mail.thread(w,1),0) same(Mail.thread(w,2),1)
    local p=Guests.letter(w.job) same(p[1],"He has eaten here for nine years and never once paid.") same(p[4],"Rosa Quintero")
    local s=Hunts.brief(w.job.hunt,nil,w.job) assert(s:find("^Walt Avery%. I'd start ") and s:find("Rosa's Diner",1,true) and s:find("two guards",1,true),s)
end)
test("the player can see who added what, and why something was refused",function()
    local f=setup() same(f.addons.status().value,"None")
    f.call("add_job",spec()) f.call("add_job",spec({mod="Taxi",id="taxi.1"})) f.call("add_job",spec({mod="Taxi",id="taxi.2",fee=5}))
    local s=f.addons.status() same(s.value,"2 mods") assert(s.about:find("Diner Jobs",1,true) and s.about:find("Taxi",1,true) and s.about:find("fee",1,true),s.about) same(s.good,false)
end)
test("a finished job makes room, and a corrected one clears its warning",function()
    local f=setup() for n=1,30 do assert(f.call("add_job",spec({id="d."..n})),n) for _=1,3 do local j=f.next() local mine=j.added f.kill() if mine then break end end end
    f=setup() assert(f.call("add_job",spec())) f.call("add_job",spec({fee=5})) same(f.addons.status().good,false) assert(f.call("add_job",spec())) same(f.addons.status().good,true)
end)
test("a job right beside an operation is refused, with the reason",function()
    local f=setup() local at for _,s in ipairs(C.sites) do if not s.retired then at=s break end end
    local ok,why=f.call("add_job",spec({x=at.x+100,y=at.y,z=at.z})) same(ok,false) assert(why:find("230 m",1,true) and why:find(at.label,1,true),why)
end)
test("remove_job says when it is too late",function()
    local f=setup() f.call("add_job",spec()) f.next() f.kill() local j=f.next() same(j.added.id,"dinerjobs.rosa")
    local ok,why=f.call("remove_job","dinerjobs.rosa") same(ok,false) assert(why:find("already been offered",1,true),why)
    f=setup() f.call("add_job",spec()) assert(f.call("remove_job","dinerjobs.rosa"))
end)
test("add-on text needs nothing VISE leaves out",function()
    local f=setup() assert(f.call("add_job",spec({target="José Núñez"}))) same((f.call("add_job",spec({id="x",target="\xFF\xFE"}))),false)
end)
print("add-on tests done")
