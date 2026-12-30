-- A scene is data. This is everything that may happen to it.
local Talk=require("../src/talk")
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
local scene={id="t",first="open",nodes={
    open={say="Who sent you?",ask={
        {"John Dog did.",to="deal"},
        {"Tell me about {name}.",to="more",note="From his letter",once=true},
        {"I know about the clerk.",need="lead:clerk",to="deal"},
        {"My friend here is tired.",need="guard rep:5",to="deal"},
        {"Never mind.",act="leave"}}},
    more={say="Not much to tell.",lead="shop",ask={{"Go on.",to="open"},{"Who paid?",to="deal",lead="payer"}}},
    deal={say="I can offer {deal}.",ask={
        {"Go.",act="spare",note="No fee",to="bye"},{"Pay me.",act="bribe",note="Paid {deal}",tone="money",to="bye"},{"No.",act="finish"}}},
    bye={say="Thank you.",ask={{"Go home.",act="leave"}}},
}}
local function ctx(over)
    local c={fill={name="Len",deal="$900"},leads={},rep=0}
    c.has=function(kind,value)
        if kind=="lead" then return c.leads[value]==true elseif kind=="rep" then return c.rep>=tonumber(value)
        elseif kind=="guard" then return c.guard==true end
        return false
    end
    for k,v in pairs(over or {}) do c[k]=v end
    return c
end
local function labels(t) local out={} for i,x in ipairs(t.items) do out[i]=x[1] end return table.concat(out," / ") end
test("it opens with their line and only what you can say",function()
    local t=Talk.open(scene,ctx())
    assert(t.prompt=="Who sent you?" and t.row==1)
    assert(labels(t)=="John Dog did. / Tell me about Len. / Never mind.",labels(t))
    assert(t.items[2].note=="From his letter" and t.items[3].note=="Ends the talk")
end)
test("what you know, who you are and who is with you open more",function()
    local t=Talk.open(scene,ctx({leads={clerk=true}}))
    assert(#t.items==4 and t.items[3].note=="From a lead" and t.items[3].tone=="lead")
    t=Talk.open(scene,ctx({guard=true,rep=4})) assert(#t.items==3)
    t=Talk.open(scene,ctx({guard=true,rep=5})) assert(#t.items==4 and t.items[3].note=="Your bodyguard is here")
end)
test("a choice moves on, says your line and hands back what happened",function()
    local c=ctx()
    local t=Talk.open(scene,c)
    t.row=2
    local e=Talk.choose(t,c)
    assert(t.said=="Tell me about Len." and t.prompt=="Not much to tell." and t.row==1)
    assert(e.leads[1]=="shop" and #e.leads==1 and not e.act)
    assert(t.items[2].note=="New lead" and t.items[2].tone=="lead")
    Talk.choose(t,c)
    assert(labels(t)=="John Dog did. / Never mind.","asked once")
end)
test("endings carry an action and the words fill in",function()
    local c=ctx()
    local t=Talk.open(scene,c,"deal")
    assert(t.prompt=="I can offer $900." and t.items[2].note=="Paid $900" and t.items[2].tone=="money")
    local e=Talk.choose(t,c)
    assert(e.act=="spare" and t.node=="bye" and not e.over)
    e=Talk.choose(t,c) assert(e.act=="leave" and e.over)
    t=Talk.open(scene,c,"deal") t.row=3
    e=Talk.choose(t,c) assert(e.act=="finish" and e.over)
end)
test("a refused action keeps the talk where it was",function()
    local c=ctx()
    local t=Talk.open(scene,c,"deal")
    local e=Talk.choose(t,c,function() return false end)
    assert(e.refused and t.node=="deal" and t.said==nil)
end)
test("the checker finds every kind of mistake",function()
    assert(#Talk.check(scene,{clerk=true,shop=true,payer=true})==0,table.concat(Talk.check(scene,{clerk=true,shop=true,payer=true}),"; "))
    local function wrong(change,word)
        local s={id="x",first="a",nodes={a={say="Hi.",ask={{"Ok.",to="b"},{"Bye.",act="leave"}}},b={say="Yes.",ask={{"Bye.",act="leave"}}}}}
        change(s)
        local found=table.concat(Talk.check(s,{known=true}),"; ")
        assert(found:find(word,1,true),word.." / "..found)
    end
    wrong(function(s) s.first="zz" end,"no node zz")
    wrong(function(s) s.nodes.a.ask[1].to="zz" end,"no node zz")
    wrong(function(s) s.nodes.c={say="Lost.",ask={{"Bye.",act="leave"}}} end,"never reached")
    wrong(function(s) s.nodes.b.ask={{"Back.",to="b"}} end,"never ends")
    wrong(function(s) s.nodes.b.ask={{"Hm.",need="lead:known",act="leave"}} end,"can be empty")
    wrong(function(s) s.nodes.a.ask[1].need="lead:nobody" end,"unknown lead nobody")
    wrong(function(s) s.nodes.a.ask[1].need="magic" end,"unknown need magic")
    wrong(function(s) s.nodes.a.ask[1].act="dance" end,"unknown act dance")
    wrong(function(s) s.nodes.a.say="Hi {who}." end,"unknown word {who}")
    wrong(function(s) for i=3,7 do s.nodes.a.ask[i]={"More.",act="leave"} end end,"too many choices")
end)
print(n.." talk tests")
