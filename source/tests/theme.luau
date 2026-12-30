-- Every theme and accent must stay readable, and Original must look like it did.
local T=require("../src/theme")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function lum(c)
    local function f(v) return if v<=.03928 then v/12.92 else ((v+.055)/1.055)^2.4 end
    return .2126*f(c[1])+.7152*f(c[2])+.0722*f(c[3])
end
local function contrast(a,b)
    local x,y=lum(a),lum(b)
    if x<y then x,y=y,x end
    return (x+.05)/(y+.05)
end
local c=T.colors
local pairsToRead={
    {"white","ink"},{"body","ink"},{"muted","ink"},{"accent","ink"},{"gold","ink"},{"red","ink"},{"mint","ink"},{"lilac","ink"},
    {"white","panel"},{"body","panel"},{"muted","panel"},{"gold","panel"},{"red","panel"},{"mint","panel"},
    {"white","tile"},{"body","tile"},{"muted","tile"},{"white","focus"},{"onMain","main"},
    {"paperText","paper"},{"paperMuted","paper"},{"paperSign","paper"},{"headText","headA"},{"headText","headB"},{"headText","headC"},{"headEnd","headD"},
}
test("every theme and accent is readable",function()
    assert(#T.themes==4 and #T.accents==6)
    for _,name in ipairs(T.themes) do for _,accent in ipairs(T.accents) do
        T.apply(name,accent)
        for _,p in ipairs(pairsToRead) do
            local n=contrast(c[p[1]],c[p[2]])
            assert(n>=4.5,string.format("%s / %s: %s on %s is %.2f",name,accent,p[1],p[2],n))
        end
    end end
end)
test("themes change the shared tables in place",function()
    local ink,colors=c.ink,T.colors
    T.apply("Sunset","Theme") local a=ink[1]
    T.apply("Dark","Theme")
    assert(T.colors==colors and c.ink==ink and ink[1]~=a)
end)
test("Original has the colors it always had",function()
    T.apply("Original","Theme")
    local old={white={.985,.987,1},body={.862,.878,.91},muted={.659,.685,.737},ink={.058,.063,.08},panel={.105,.111,.139},tile={.166,.179,.216},
        rule={.216,.23,.26},mint={.30,.87,.70},gold={1,.76,.285},red={1,.409,.383},focus={.086,.427,.859},accent={.34,.692,1},lilac={.763,.79,.864}}
    for k,v in pairs(old) do for i=1,3 do assert(c[k][i]==v[i],k) end end
    assert(T.icons and not T.paper and not T.gradient)
end)
test("Sunset is the default and catches bad values",function()
    assert(T.apply(nil,nil)=="Sunset" and T.name=="Sunset" and T.accent=="Theme")
    assert(T.apply("Neon","Beige")=="Sunset" and T.accent=="Theme")
    assert(T.apply(7,{})=="Sunset")
    assert(T.paper and T.gradient and not T.icons)
end)
test("an accent changes the highlight and the main button, never money",function()
    T.apply("Sunset","Theme") local coral,gold=table.clone(c.accent),table.clone(c.gold)
    T.apply("Sunset","Cyan")
    assert(c.accent[1]~=coral[1] and c.main[1]==c.accent[1])
    for i=1,3 do assert(c.gold[i]==gold[i]) end
end)
