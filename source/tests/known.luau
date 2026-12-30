-- Leads, favors and what became of a conversation. All of it in short strings.
local Known=require("../src/known")
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
local function save(w) local t=table.clone(w) t.known=table.clone(w.known) return t end
test("a lead is learned once, newest first, and survives a save",function()
    local w={world=100}
    assert(not Known.has(w,"forger"))
    assert(Known.learn(w,"forger","Len Massey") and not Known.learn(w,"forger","Someone else"))
    w.world=200 assert(Known.learn(w,"clerk","Morris | ~Pike"))
    w=save(w)
    local list=Known.leads(w)
    assert(#list==2 and list[1].id=="clerk" and list[2].id=="forger" and list[2].from=="Len Massey" and list[2].at==100)
    assert(list[1].from=="Morris Pike",list[1].from)
end)
test("a favor comes due once, a broken promise never",function()
    local w={world=1000}
    Known.owe(w,7,"Len Massey",400) Known.owe(w,8,"Ned Pritchard",300)
    assert(Known.owed(w,7).amount==400 and Known.due(w)==nil)
    assert(Known.broke(w,8) and not Known.owed(w,8) and not Known.broke(w,8))
    w.world+=Known.wait
    local r=Known.due(w)
    assert(r.uid==7 and r.name=="Len Massey" and r.amount==400 and Known.due(w)==nil)
end)
test("John pays less after three, until two jobs in a row are finished",function()
    local w={world=1}
    assert(Known.rate(w)==1)
    Known.letGo(w,1) Known.letGo(w,2) assert(Known.rate(w)==1 and Known.patience(w)==1)
    Known.finished(w) assert(Known.patience(w)==1,"one finished job is not two in a row")
    Known.letGo(w,3) assert(Known.rate(w)==.75)
    Known.finished(w) assert(Known.rate(w)==.75)
    Known.letGo(w,4) Known.finished(w) assert(Known.rate(w)==.75,"the row starts again")
    Known.finished(w) assert(Known.rate(w)==1 and Known.patience(w)==3)
end)
test("taking the money counts twice, because John hears about it",function()
    local w={world=1}
    Known.letGo(w,1,true) assert(Known.patience(w)==1 and Known.rate(w)==1)
    assert(Known.free(w,1)=="paid" and Known.free(w,2)==nil)
    Known.letGo(w,2) assert(Known.free(w,2)=="free" and Known.rate(w)==.75)
    Known.kept(w,1) assert(Known.free(w,1)==nil,"the next round of letters starts over")
end)
test("scenes remember how far they got",function()
    local w={world=1}
    assert(Known.scene(w,"t1:9")==nil)
    Known.mark(w,"t1:9","left") Known.mark(w,"t1:9","sold") Known.mark(w,"t2:4","left")
    assert(Known.scene(w,"t1:9")=="sold" and Known.scene(w,"t2:4")=="left")
end)
test("ten years of play stays under 10 KiB",function()
    local w={world=1}
    for i=1,3000 do
        w.world+=500
        Known.learn(w,"lead"..i,"Bartholomew Montgomery") Known.owe(w,i,"Bartholomew Montgomery",500)
        Known.mark(w,"t"..i,"left") Known.letGo(w,i%50+1,i%2==0)
    end
    assert(Known.bytes(w)<=10240,Known.bytes(w))
    assert(Known.has(w,"lead3000") and Known.owed(w,3000) and Known.scene(w,"t3000"))
end)
test("damaged or missing data reads as nothing",function()
    for _,bad in ipairs({5,"x",{leads=4,owes={},scenes=false,free=1,gone="x",row={}}}) do
        local w={world=1,known=bad}
        assert(#Known.leads(w)==0 and Known.rate(w)==1 and Known.due(w)==nil and Known.free(w,1)==nil)
        assert(Known.learn(w,"a","B") and Known.has(w,"a"))
        Known.letGo(w,1) Known.finished(w)
    end
end)
print(n.." known tests")
