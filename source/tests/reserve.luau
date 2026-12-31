-- The crew's own reserve limit: 500K or 1M. Rivals and combat strength stay as they were.
local C=require("../src/catalog")
local cfg=table.clone(require("../src/config"))
local S=require("../src/sim")(C,cfg)
local Funds=require("../src/funds")
local Options=require("../src/options")
local bank=S.bank
local n=0
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) n+=1 print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
local pad={bind=function(k) return k end}
local function world(o) local w=S.new(5) w.options=o Options.load(w,pad,C) return w,w.families[C.player] end
local function add(w,t,rt)
    for _=1,3 do if t.funds then t.funds.index=#t.funds.amounts end Funds.input(t,w,S,C,rt,0,true,function() return true end) end
end
test("the limit is 500K, or 1M if you choose it, and a bad value falls back",function()
    same(bank.limit((world({}))),500000) same(bank.limit((world({reserve=1000000}))),1000000) same(bank.limit((world({reserve=7}))),500000)
    same(bank.limit({}),500000)
end)
test("you can fill it, and no further",function()
    for _,cap in ipairs({500000,1000000}) do
        local w,f=world({reserve=cap}) f.funds=1000 w.pending=3000000
        local t={at=1} add(w,t,{}) same(f.funds,cap) same(w.pending,3000000-cap+1000)
        assert(t.cashReceipt.ok) t.cashReceipt=nil add(w,t,{}) same(f.funds,cap) same(t.funds,nil)
        t={at=2} add(w,t,{}) same(f.funds,0) same(w.pending,3001000)
    end
end)
test("lowering the limit or losing some never takes the rest away",function()
    local w,f=world({reserve=1000000}) f.funds=900000 w.options.reserve=500000 w.pending=5000
    bank.post(f,-260,"Lost operation") same(f.funds,899740)
    bank.post(f,95,"Takeover",bank.limit(w)) same(f.funds,899740)
    local t={at=1} add(w,t,{}) same(f.funds,899740) same(w.pending,5000)
    assert(S.valid(w))
end)
test("rivals still stop at 25K, and more money is not more strength",function()
    local w=world({reserve=1000000})
    local r=w.families[C.rivals[1]] r.funds=24990 bank.post(r,5000,"Takeover") same(r.funds,25000)
    same(bank.power({funds=1000000}),bank.power({funds=25000})) same(bank.raidCost({funds=1000000}),690)
    local t={id=C.player} w.families[C.player].funds=1000000 bank.summary(w,t) same(t.fundsText,"$1,000,000")
end)
print(n.." reserve tests")
