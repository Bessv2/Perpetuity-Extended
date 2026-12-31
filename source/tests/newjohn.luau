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
local venues=require("../src/venues")
local hints=require("../src/tips")
local n=0
local function tipsOf() local out={} for i,v in ipairs(venues) do out[i]=v.tip end return out end
local function test(name,fn) fn() n+=1 print("PASS "..name) end
-- Every string anywhere inside a table, with a path to find it by.
local function each(v,at,fn,seen)
    if type(v)=="string" then fn(v,at) return end
    if type(v)~="table" or seen[v] then return end
    seen[v]=true
    for k,x in pairs(v) do each(x,at.."."..tostring(k),fn,seen) end
end
local all={letters=letters,cases=cases,targets=targets,clues=book,texts=T,john=lines.pools.john,tours=tours,half=require("../src/twists"),places=tipsOf(),hints=hints,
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
        assert(c.lie:find("^He[ ']") or c.lie:find("^His "),c.name)
    end
end)
test("the story ends with Norman Voss, and John stays unknown",function()
    assert(letters[99][1] and cases[50].name=="Norman Voss" and letters[98][1]=="Norman Voss.")
    local last=table.concat(letters[100]," ")
    assert(last:find("never asked who I am",1,true) and last:find("always another name",1,true))
end)
test("John's list gives a name and no more, and his history holds together",function()
    local story={}
    for i,p in ipairs(letters) do story[i]=table.concat(p," ",1,3) end
    local function says(i,words) assert(story[i]:find(words,1,true),i.." / "..words) end
    says(3,"on a list I keep") says(5,"it won't say which end") says(27,"All the list ever gives me is a name")
    says(29,"dead for eleven years") says(60,"Eleven years") says(75,"She was on my list")
    each({texts=T,letters=letters},"john",function(s,at) assert(not s:find("I don't have a machine",1,true) and not s:find("no list",1,true),at) end,{})
end)
-- GTA's names on the left. Real Florida Overhaul's on the right, as in its
-- own list. A line may only name a place that is in here.
local florida={["Leonida Keys"]="Florida Keys",["Leonida"]="Florida",["Grassrivers"]="Everglades",["Vice City"]="Miami",["Little Cuba"]="Little Havana",
    ["Peacock Bay"]="Coconut Grove",["Key Lento"]="Key Largo",["Port Gellhorn"]="Panama City",["Balsero"]="Hialeah",["Rockridge"]="Allapattah",["Crosstown"]="Overtown",
    ["Vice-Dale County"]="Miami-Dade County",["Waning Sands"]="Fort Lauderdale",["Ambrosia"]="Clewiston",["Hamlet"]="Homestead",["Ocean Beach"]="South Beach",
    ["Draper Island"]="Marco Island"}
test("every place John names is Leonida's, and reads right with Real Florida Overhaul",function()
    local rows={}
    for from,to in pairs(florida) do table.insert(rows,{orig=from,name=to}) end
    local show=require("../src/placenames")({},function(_,name) return name=="real_south_florida" end,function() end,{},function(name)
        if name=="real_south_florida_places" then return {enabled={},categories={towns=rows}} end
        error("module not found: "..name)
    end)
    show.tick(20)
    local said={texts=T,letters=letters,cases=cases,john=lines.pools.john,half=require("../src/twists"),hints=hints}
    said.venues=tipsOf()
    local used,count={},0
    each(said,"john",function(s,at)
        local out=show.show(s)
        for from in pairs(florida) do
            if s:find(from,1,true) then used[from]=true end
            assert(not out:find(from,1,true),at.." keeps "..from..": "..out)
        end
        for _,real in ipairs({"Florida","Miami","Everglades","Key West","Orlando","Tampa","Little Havana","Key Largo"}) do assert(not s:find(real,1,true),at.." says "..real) end
        if out~=s then count+=1 assert(#out<=330,at) if at:find("^john%.texts") then assert(#out<=240,at) end end
    end,{})
    for from in pairs(florida) do assert(used[from],from.." is never used") end
    assert(count>=20,count)
end)
test("John writes like a person",function()
    each({texts=T,letters=letters,cases=cases,john=lines.pools.john,half=require("../src/twists"),hints=hints},"john",function(s,at)
        assert(not s:find("[\128-\255]") and not s:find("  ",1,true) and not s:find(" - ",1,true),at..": "..s)
        local low=s:lower()
        for _,w in ipairs({"not just","not only","isn't just","i hope this helps","at its core","the real question","testament to","let that sink in","that's the point"}) do assert(not low:find(w,1,true),at.." says "..w) end
    end,{})
end)
test("John sends you to stop somebody doing harm",function()
    local asks,plain=0,{}
    local words={"stop","neutraliz","end it","ends","to end","last one","no more","get to him","gets to","before","shut him down","he goes next","he's next","he can't be left","out of the business","isn't listening","don't let him","doesn't finish","never gets to"}
    for i=1,99,2 do
        local all,hit=table.concat(letters[i]," ",1,3):lower(),false
        for _,w in ipairs(words) do if all:find(w,1,true) then hit=true break end end
        if hit then asks+=1 else table.insert(plain,i) end
    end
    assert(asks>=48,"no call to stop him in letters "..table.concat(plain,", "))
    local said=table.concat(letters[5]," ") assert(said:find("neutralize them",1,true))
end)
print(n.." new John tests")
