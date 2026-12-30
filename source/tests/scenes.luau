-- Walk every path of every written scene.
local Talk=require("../src/talk")
local book=require("../src/leadbook")
local street=require("../src/scenestreet")
local targets=require("../src/scenetargets")
local cases=require("../src/cases")
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
local all={}
for _,s in pairs(street) do table.insert(all,s) end
for _,s in ipairs(targets) do table.insert(all,s) end
test("no scene has a loose end",function()
    for _,s in ipairs(all) do
        local bad=Talk.check(s,book)
        assert(#bad==0,table.concat(bad,"\n"))
    end
    for _,trait in ipairs({"Cautious","Loyal","Bold","Hotheaded","Resourceful"}) do assert(street[trait]) end
    assert(#targets==50,"scenes for "..#targets.." targets")
    for i,s in ipairs(targets) do assert(s.name==cases[i].name and s.id=="t"..i) end
end)
test("every target can be let go, sold out or killed, and the longest talk is six choices and a goodbye",function()
    for _,s in ipairs(targets) do
        local longest,found=0,{}
        local function walk(node,depth,seen)
            longest=math.max(longest,depth)
            for _,c in ipairs(s.nodes[node].ask) do
                if c.act then found[c.act]=true end
                if c.to and not seen[c.to] then
                    local next=table.clone(seen) next[c.to]=true
                    walk(c.to,depth+1,next)
                end
            end
        end
        walk("open",1,{open=true})
        assert(found.spare and found.bribe and found.finish and longest<=7,s.id.." / "..longest)
    end
end)
test("a lead can always be learned before anyone needs it",function()
    local from={}
    for i,s in ipairs(targets) do
        for _,node in pairs(s.nodes) do for _,c in ipairs(node.ask) do if c.lead then from[c.lead]=math.min(from[c.lead] or 99,i) end end end
    end
    local others={}
    for _,s in pairs(require("../src/scenecircle")) do for _,node in pairs(s.nodes) do for _,c in ipairs(node.ask) do if c.lead then others[c.lead]=true end end end end
    for id in pairs(book) do assert(from[id] or others[id],"nobody teaches "..id) end
    for i,s in ipairs(targets) do
        for name,node in pairs(s.nodes) do
            for _,c in ipairs(node.ask) do
                local id=(c.need or ""):match("lead:(%w+)")
                if id then assert(from[id]<i,s.id.." / "..name.." / "..id) end
            end
        end
    end
end)
test("without any lead, each target still teaches one",function()
    for _,s in ipairs(targets) do
        local ok=false
        local seen={}
        local function walk(k)
            if seen[k] then return end
            seen[k]=true
            for _,c in ipairs(s.nodes[k].ask) do if not c.need then if c.lead then ok=true end if c.to then walk(c.to) end end end
        end
        walk("open") assert(ok,s.id)
    end
end)
test("lines are short enough to read and never break the font",function()
    for _,s in ipairs(all) do
        for name,node in pairs(s.nodes) do
            local at=s.id.." / "..name
            assert(#node.say<=190,at.." / "..#node.say)
            for _,c in ipairs(node.ask) do assert(#c[1]<=46,at.." / "..c[1]) assert(#(c.note or "")<=26,at.." / "..(c.note or "")) end
            assert(not (node.say:find("[\128-\255]")),at)
        end
    end
    for id,l in pairs(book) do assert(#l.title<=34 and #l.text<=140 and #l.next<=70,id.." / "..#l.text) end
end)
test("nobody answers who John is",function()
    for _,s in ipairs(targets) do for name,node in pairs(s.nodes) do
        assert(not node.say:lower():find("john dog is"),s.id.." / "..name)
    end end
end)
print(n.." scene tests")
