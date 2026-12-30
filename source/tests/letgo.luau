-- Letting John's target go closes the job without a kill, and his letters go on.
local Systems,C,settings,_,_,Mail=table.unpack(require("../release/Extended/scripts/PerpetuityExtended"))
local Known=require("../release/Extended/scripts/lib/perpetuityextended_talks").known
local cases=require("../src/cases")
local cfg=table.clone(settings)
cfg.hunts=true
local S=Systems(C,cfg)
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
local function fresh() local w=S.new(4242) Mail.init(w) w.offerWorld=nil S.offer(w,0,0) assert(w.job and w.job.hunt) return w end
local function begin(w) if not w.job then w.world=w.offerWorld S.offer(w,0,0) end S.accept(w) w.job.hunt.found=true return w.job end
local function reload(w)
    local copy
    local function clone(v) if type(v)~="table" then return v end local t={} for k,x in pairs(v) do t[k]=clone(x) end return t end
    copy=clone(Mail.storage(w)) Mail.restore(copy) Mail.init(copy) assert(S.valid(copy)) return copy
end
test("no fee, no kill, and the next letter is the next target",function()
    local w=fresh()
    local j=begin(w)
    local jobs,rep,pending=w.jobs,w.rep,w.pending
    assert(not S.letGo(w,j.uid+1) and S.canLetGo(w,j.uid))
    assert(S.letGo(w,j.uid))
    assert(not w.job and w.jobs==jobs and w.rep==rep and w.pending==pending and not w.reply)
    assert(w.dogSent%2==0,"his letter for this chapter is closed")
    assert(w.feed[1].who==cfg.broker and Known.free(w,1)=="free")
    local r=Known.owed(w,j.uid) assert(r and r.name==j.name and r.amount>=100)
    w=reload(w)
    j=begin(w)
    assert(j.chapter==2 and j.name==cases[2].name and not S.canLetGo(w,1))
    assert(S.letGo(w,j.uid)) assert(begin(w).name==cases[3].name)
end)
test("an offer or an unseen target can't be let go",function()
    local w=fresh() assert(not S.letGo(w,w.job.uid))
    S.accept(w) assert(not S.letGo(w,w.job.uid))
end)
test("taking the money pays now and leaves no favor",function()
    local w=fresh() local j=begin(w)
    local deal=S.deal(j)
    assert(deal%50==0 and deal>=100 and deal<(S.value(j,true)))
    local before=w.pending
    assert(S.letGo(w,j.uid,S.deal(j)))
    assert(w.pending==before+deal and not Known.owed(w,j.uid) and Known.free(w,1)=="paid" and Known.patience(w)==1)
end)
test("John pays a quarter less after three, and says so",function()
    local w=fresh() local usual={}
    local other=fresh()
    for k=1,3 do begin(w) S.letGo(w,w.job.uid) local j=begin(other) S.completeHunt(other,j) end
    begin(w) begin(other)
    assert(w.job.cut and not other.job.cut and w.job.chapter==other.job.chapter)
    local rep=(other.rep-w.rep)*10
    assert(math.abs(w.job.fee-(other.job.fee-rep)*.75)<=30,w.job.fee.." / "..other.job.fee)
    local fee=w.job.fee
    S.pass(w) assert(not w.job)
end)
test("a put off job keeps the terms it was offered with",function()
    local w=fresh() local fee=w.job.fee
    S.pass(w)
    for k=11,13 do Known.letGo(w,k) end
    w.world=w.offerWorld S.offer(w,0,0)
    assert(w.job.fee==fee and not w.job.cut)
end)
test("two finished jobs in a row bring the usual fee back",function()
    local w=fresh()
    for _=1,3 do begin(w) S.letGo(w,w.job.uid) end
    for _=1,2 do local j=begin(w) assert(j.cut) assert(S.completeHunt(w,j)) end
    assert(not begin(w).cut)
end)
test("killing someone you let go breaks the promise",function()
    local w=fresh() local j=begin(w) S.letGo(w,j.uid)
    local rep=w.rep w.rep=5
    assert(S.breakPromise(w,j.uid,j.name) and not Known.owed(w,j.uid) and w.rep==4)
    assert(not S.breakPromise(w,j.uid,j.name) and w.rep==4)
end)
test("a favor is repaid after a day",function()
    local w=fresh() local j=begin(w) S.letGo(w,j.uid)
    local owed,before=Known.owed(w,j.uid).amount,w.pending
    S.favors(w) assert(w.pending==before)
    w.world+=Known.wait S.favors(w)
    assert(w.pending==before+owed and w.feed[1].who==j.name and w.feed[1].text:find("$"..owed,1,true))
    S.favors(w) assert(w.pending==before+owed)
end)
test("the same chapter played again starts clean",function()
    local w=fresh() local j=begin(w) S.letGo(w,j.uid)
    Known.kept(w,1) assert(not Known.free(w,1))
end)
test("answers depend on what they know, never on luck",function()
    local s=table.clone(cfg) s.wars=true
    local T=Systems(C,s)
    local w=T.new(645)
    local family=w.bases[1].owner
    local p=w.bases[1].head
    local r={}
    local seed,seq=w.rng,w.seq
    local site,why=T.knows(w,p,family,"locate",r)
    assert(site and not why and w.rng==seed and w.seq==seq and not next(r),"looking changes nothing")
    local got,tip,key=T.tell(w,p,family,"locate",r)
    assert(got==site and key=="name" and tip:find(w.bases[site].head.name,1,true) and T.informed(w,site) and w.rng==seed)
    local _,again=T.knows(w,p,family,"locate",r) assert(again=="told")
    local none,text,kind=T.tell(w,p,family,"locate",r) assert(not none and kind=="told" and type(text)=="string")
    local raid=T.tell(w,p,family,"orders",{}) assert(raid and w.plan.site==raid)
    -- Two people asked the same thing give the same answer.
    assert(T.tell(w,p,family,"orders",{})==raid)
end)
test("a refusal remembered by an older version no longer blocks anyone",function()
    local w=S.new(645) local p=w.bases[1].head
    assert(S.knows(w,p,w.bases[1].owner,"locate",{intel="0,85,20"}))
end)
test("he offers 65 percent, and the favor comes through the campaign itself",function()
    local w=fresh() local j=begin(w)
    assert(S.deal(j)==math.max(100,math.floor(S.value(j,true)*.65/50)*50))
    S.letGo(w,j.uid) local owed,before=Known.owed(w,j.uid).amount,w.pending
    S.update(w,1) assert(w.pending==before) w.world+=Known.wait S.update(w,1) assert(w.pending==before+owed)
end)
print(n.." let go tests")
