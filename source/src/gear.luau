-- What a crew member owns: one bought weapon and the clothes they joined in.
-- Weapon ids are the four from VISE's own verified weapon kits.
local G={}
G.list={
    {id="pistol",name="Klose K17",kind="Pistol",item=0x5875B5DC,cost=400},
    {id="smg",name="Vom Feuer VF5",kind="Submachine gun",item=0x9B877501,cost=900},
    {id="shotgun",name="Girardi AZ1200",kind="Shotgun",item=0x2E40179C,cost=1200},
    {id="rifle",name="Duke 556",kind="Rifle",item=0x298D4E30,cost=2500},
}
local none=string.rep("\0",16)
local wait=6
function G.get(id)
    for _,s in ipairs(G.list) do if s.id==id then return s end end
    return nil
end
local function hash(n) return type(n)=="number" and n%1==0 and n>0 and n<=0xFFFFFFFF end
-- A damaged or edited save loses the item, never the person.
function G.check(p)
    if p.gear~=nil and not G.get(p.gear) then p.gear=nil end
    if p.outfit~=nil and not hash(p.outfit) then p.outfit=nil end
end
function G.buy(w,S,p,id)
    local s=G.get(id)
    if not s or not p or p.fallen or not S.crew.find(w,p.uid) then return false,"This weapon isn't available." end
    if p.gear==id then return false,"They already carry it." end
    local f=w.families.Crew
    if f.funds<s.cost then return false,"Short by $"..math.ceil(s.cost-f.funds)..". Add money in Crew > Money." end
    S.bank.post(f,-s.cost,"Crew weapon")
    p.gear=id
    return true,(if S.displayName then S.displayName(p) else p.name).." now carries a "..s.name.."."
end
function G.outfit(call,h)
    local n=call("PED::_GET_EQUIPPED_OUTFIT_FOR_PED","h->u32",h)
    return if hash(n) then n else nil
end
-- Both commands finish on a later frame. Hold one request and always let it go.
function G.kit(call,exists)
    local k={}
    local ped,request,age
    function k.clear()
        if request then call("MISC::_RELEASE_OUTFIT_REQUEST","h->",request) end
        ped,request=nil,nil
    end
    function k.start(h,p,model)
        k.clear()
        local s=G.get(p.gear)
        if s then call("VISE::_GIVE_ITEM_TO_PED","h,u32,i32->i32",h,s.item,1) end
        -- An outfit belongs to one model. A stand-in model keeps its own.
        if not p.outfit or type(p.guardModel)~="string" or p.guardModel:upper()~=tostring(model):upper() then return end
        local r=call("VISE::_REQUEST_MODEL_OUTFIT","u64,u32->h",model,p.outfit)
        if type(r)=="string" and #r==16 and r~=none then ped,request,age=h,r,0 end
    end
    function k.tick(dt)
        if not request then return end
        age+=dt
        if age>wait or not exists(ped) then k.clear() return end
        if call("MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",request)~=true then return end
        call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","h,h,b->b",ped,request,false)
        k.clear()
    end
    return k
end
return G
