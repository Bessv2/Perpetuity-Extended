-- VISE 1.2.1's own rules for vise.storage (plugins/luau/src/storage.hpp and plugin.cpp).
-- A pretend storage that takes anything hid a check that could never pass in the game.
local V={string=16384,nodes=1024,depth=8,key=128}
local function text(s)
    local n=2
    for i=1,#s do
        local b=s:byte(i)
        n+=if b==34 or b==92 or b==8 or b==9 or b==10 or b==12 or b==13 then 2 elseif b<32 then 6 else 1
    end
    return n
end
local function measure(v,depth,count)
    count.n+=1
    if depth>V.depth then error("table nesting depth limit exceeded",0) end
    if count.n>V.nodes then error("value exceeds node limit",0) end
    local kind=type(v)
    if kind=="boolean" then return if v then 4 else 5 end
    if kind=="number" then
        if v~=v or math.abs(v)==math.huge then error("numbers must be finite",0) end
        return #tostring(v)
    end
    if kind=="string" then
        if #v>V.string then error("string exceeds size limit",0) end
        if v:find("\0",1,true) then error("strings in vise.storage cannot hold NUL bytes",0) end
        return text(v)
    end
    if kind~="table" then error("unsupported value type "..kind,0) end
    local bytes,items,names,top=2,0,0,0
    for k,x in pairs(v) do
        if type(k)=="number" and k%1==0 and k>=1 then items+=1 top=math.max(top,k)
        elseif type(k)=="string" then
            names+=1
            if #k>V.key then error("table key exceeds length limit",0) end
            bytes+=text(k)+1
        else error("table keys must be strings or 1..N array indices",0) end
        bytes+=measure(x,depth+1,count)+1
    end
    if items>0 and names>0 then error("table cannot mix string and numeric keys",0) end
    if top~=items then error("array table indices must be contiguous 1..N",0) end
    return bytes
end
-- The bytes a value takes up. Raises where the real vise.storage.set raises.
function V.check(k,v)
    assert(type(k)=="string" and #k>0 and #k<=V.key,"storage key must be 1..128 bytes without NUL")
    if v==nil then return 0 end
    local ok,n=pcall(measure,v,0,{n=0})
    if not ok then print("VISE REFUSED "..k..": "..n) error(n,0) end
    return text(k)+n+2
end
return V
