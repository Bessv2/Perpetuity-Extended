-- John Dog watches people who hurt others. He has no clients, there is nothing
-- supernatural about him, and the old story must never come back.
local letters=require("../src/dispatches")
local cases=require("../src/cases")
local targets=require("../src/scenetargets")
local book=require("../src/leadbook")
local T=require("../src/smalltalk")
local lines=require("../src/lines")
local tours=require("../src/tourshots")
local legacy=require("../src/legacy")
local n=0
local function test(name,fn) fn() n+=1 print("PASS "..name) end
-- Every string anywhere inside a table, with a path to find it by.
local function each(v,at,fn,seen)
    if type(v)=="string" then fn(v,at) return end
    if type(v)~="table" or seen[v] then return end
    seen[v]=true
    for k,x in pairs(v) do each(x,at.."."..tostring(k),fn,seen) end
end
local all={letters=letters,cases=cases,targets=targets,clues=book,texts=T,john=lines.pools.john,tours=tours,half=require("../src/twists"),
    old={legacy.read(101),legacy.read(1812)}}
local function none(words,where)
    for name,v in pairs(where) do
        each(v,name,function(s,at)
            local low=" "..s:lower():gsub("[^%w']"," ").." "
            for _,w in ipairs(words) do assert(not low:find(" "..w.." ",1,true),at.." says \""..w.."\": "..s) end
        end,{})
    end
end
test("no gods, blood or birth, and nobody is a player in a game",function()
    none({"god","gods","goddess","elder","divine","deity","worship","altar","ritual","prophet","immortal","reborn","rebirth","womb","fetus","fetal",
        "umbilical","blood","bleed","flesh","hatred","feed me","feeds me","fed again","pixel","pixels","polygons","controller","rockstar","developer","developers",
        "niko","trevor","franklin","claude","vercetti","cj","tommy","los santos","liberty city"},all)
end)
test("John has no clients and picks every name himself",function()
    assert(letters[5][1]=="I have no clients. I should have said so at the start.")
    local rest=table.clone(letters) rest[5]={}
    none({"client","clients","my employer","my employers"},{letters=rest,cases=cases,texts=T,john=lines.pools.john,tours=tours,clues=book})
    none({"the client","the clients","a client of mine"},{targets=targets})
end)
test("nothing borrows names from the show",function()
    none({"finch","reese","harold","samaritan","person of interest","the machine"},all)
end)
test("there are 100 letters, each with three parts and his name, and none repeats",function()
    assert(#letters==100 and #cases==50)
    local seen={}
    for i,p in ipairs(letters) do
        assert(#p==4 and p[4]=="John Dog",i)
        for k=1,3 do assert(#p[k]>=8 and #p[k]<=330 and not p[k]:find("[\128-\255]") and not seen[p[k]],i.." / "..k.." / "..#p[k]) seen[p[k]]=true end
    end
end)
test("every reason says what the target did, in one breath",function()
    local seen={}
    for _,c in ipairs(cases) do
        assert(#c.lie>=40 and #c.lie<=110 and not seen[c.lie],c.name) seen[c.lie]=true
        assert(c.lie:find("^He ") or c.lie:find("^His "),c.name)
    end
end)
test("the story ends with Norman Voss, and John stays unknown",function()
    assert(letters[99][1] and cases[50].name=="Norman Voss" and letters[98][1]=="Norman Voss.")
    local last=table.concat(letters[100]," ")
    assert(last:find("never asked who I am",1,true) and last:find("always another name",1,true))
end)
print(n.." new John tests")
