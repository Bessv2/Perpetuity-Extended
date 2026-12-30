-- Moving around Options, and a short line under every setting that really is short.
local Features=require("../src/features")
local Options=require("../src/options")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function same(a,b) if a~=b then error("expected "..tostring(b)..", got "..tostring(a),2) end end
test("the first page is a grid of two",function()
    local function go(i,dx,dy) return Options.step(7,i,dx,dy) end
    same(go(1,1,0),2) same(go(2,-1,0),1) same(go(1,0,1),3) same(go(6,0,1),7) same(go(7,0,1),7) same(go(7,1,0),7) same(go(7,0,-1),5)
    same(go(1,-1,0),nil) same(go(3,-1,0),nil) same(go(2,0,-1),nil) same(go(2,1,0),2)
end)
test("gameplay jumps between groups and walks across them",function()
    same(Features.jump(1,1),3) same(Features.jump(5,1),10) same(Features.jump(5,-1),1) same(Features.jump(17,1),14) same(Features.jump(2,-1),1)
    same(Features.move(2,1),3) same(Features.move(17,1),17)
end)
test("every switch explains itself in one short line",function()
    local v={} Features.view(v,{features=1},{})
    for _,r in ipairs(v.settings) do assert(r.short and #r.short<=95,r[1]) assert(not r.short:find("[^%.]$"),r[1].." has no full stop") end
    local shown=0
    for id,s in pairs(Options.brief) do shown+=1 assert(#s<=66,id..": "..#s) assert(s:sub(-1)==".",id) end
    assert(shown>=30)
end)
test("what Enter does is named",function()
    local v={} Features.view(v,{features=1},{}) same(v.primary,"Turn on") v={} Features.view(v,{features=2},{}) same(v.primary,"Turn off")
end)
