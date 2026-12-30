-- Extended's own dialog: John's remarks and what your crew says out loud.
local L=require("../src/lines")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function each(t,f) for k,v in pairs(t) do if type(v)=="table" then each(v,f) else f(v,k) end end end
test("every line fits its place and is used once",function()
    local seen={}
    each(L.pools,function(s)
        assert(type(s)=="string" and #s<=96 and #s>4,s)
        assert(not seen[s],"twice: "..s) seen[s]=true
        assert(not s:find("—") and not s:find("  "),s)
    end)
end)
test("John comments on how the job went, worst thing first",function()
    local function r(flags,bonuses) return {uid=3,name="Len Massey",amount=1250,bonuses=bonuses or {"quiet","clean"},flags=flags} end
    local function from(kind,s) assert(table.find(L.pools.john[kind],s),kind.." / "..tostring(s)) end
    from("perfect",L.john(r({quiet=true,clean=true})))
    from("bystanders",L.john(r({})))
    from("seen",L.john(r({clean=true})))
    from("slow",L.john(r({quiet=true},{"quiet","fast"})))
    from("stars",L.john(r({quiet=true},{"quiet","cold"})))
    from("fair",L.john(r({quiet=true},{"quiet","study"})))
    assert(L.john(r({quiet=true,clean=true}),true)==nil,"he judged a clean exit before it happened")
    assert(L.john({uid=1,amount=5})==nil)
    from("passed",L.passed(4))
end)
test("two jobs in a row do not get the same remark",function()
    for uid=1,20 do
        local a={uid=uid,bonuses={"quiet"},flags={quiet=true}}
        assert(L.john(a)~=L.john({uid=uid+1,bonuses={"quiet"},flags={quiet=true}}))
    end
end)
test("the crew speaks for itself",function()
    for _,k in ipairs({"joined","follow","down","up","site","held","lost"}) do assert(L.crew(k,1) and L.crew(k,1)~=L.crew(k,2),k) end
    assert(L.crew("nothing",1)==nil)
end)
