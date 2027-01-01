-- What the whole crew is issued: weapons and armor, training, and places on the
-- roster. Bought once from reserves and kept when a site is lost.
-- Tiers and prices come from wShimp's Perpetuity 0.7.2 (MIT, see NOTICE.md).
local U={}
U.tracks={
    {key="crewGear",name="Crew weapons",base="Standard",about="Everyone who defends your sites, and any bodyguard without a weapon of their own.",
        {name="Security",price=10000,item=0x2E40179C,gun="Girardi AZ1200",armor=8},
        {name="FIB",price=45000,item=0x9B877501,gun="Vom Feuer VF5",armor=16},
        {name="SWAT",price=145000,item=0x298D4E30,gun="Duke 556",armor=24},
        {name="Military",price=500000,item=0x298D4E30,gun="Duke 556",armor=32}},
    {key="crewAim",name="Training",base="Untrained",about="How well your defenders and your bodyguard shoot.",
        {name="Range drills",price=5000,aim=60},
        {name="Marksmen",price=25000,aim=75},
        {name="Sharpshooters",price=100000,aim=90}},
    {key="crewSlots",name="Crew size",base="12 people",about="How many people you can have on the roster at once.",
        {name="20 people",price=15000,slots=20},
        {name="30 people",price=60000,slots=30},
        {name="40 people",price=200000,slots=40}},
}
local function tier(w,n) return w and U.tracks[n][w[U.tracks[n].key]] or nil end
-- A damaged or edited save loses the upgrade, never the campaign.
function U.check(w)
    for _,t in ipairs(U.tracks) do
        local v=w[t.key]
        if v~=nil and (type(v)~="number" or not t[v]) then w[t.key]=nil end
    end
end
function U.capacity(w) local t=tier(w,3) return if t then t.slots else 12 end
function U.aim(w,prior) local t=tier(w,2) return if t then math.max(prior,t.aim) else prior end
function U.damage(w) local t=tier(w,1) return if t then (100-t.armor)/100 else 1 end
-- Points in a raid you weren't at. One hired guard is worth three.
function U.power(w) return 2*((w.crewGear or 0)+(w.crewAim or 0)) end
function U.issue(w,call,h)
    local t=tier(w,1)
    if t then call("VISE::_GIVE_ITEM_TO_PED","h,u32,i32->i32",h,t.item,1) end
end
function U.outfit(w,call,h)
    if tier(w,2) then
        local old=call("PED::GET_PED_ACCURACY","h->i32",h)
        if type(old)=="number" and U.aim(w,old)>old then call("PED::SET_PED_ACCURACY","h,i32->",h,U.aim(w,old)) end
    end
    if tier(w,1) then call("PED::_SET_TOTAL_PED_DAMAGE_MODIFIER","h,f32->",h,U.damage(w)) end
end
function U.effect(n,t)
    if n==1 then return t.gun..", and they take "..t.armor.."% less damage."
    elseif n==2 then return "They shoot at "..t.aim.." out of 100 or better."
    else return "Room for "..t.slots.." people. Each one still earns a wage." end
end
function U.quote(w,n)
    local track=U.tracks[n]
    local level=w[track.key] or 0
    local item=track[level+1]
    local q={n=n,track=track,level=level,now=if level>0 then track[level].name else track.base,item=item,balance=w.families.Crew.funds}
    local short=item and item.price-q.balance or 0
    if not item then q.why="This is as good as it gets."
    elseif short>0 then q.why="Reserves are $"..math.ceil(short).." short. Add money above." end
    return q
end
function U.buy(w,S,n,save)
    local q=U.quote(w,n)
    if q.why then return false,q.why end
    local f=w.families.Crew
    local funds,change,reason,old=f.funds,f.change,f.reason,w[q.track.key]
    S.bank.post(f,-q.item.price,q.track.name)
    w[q.track.key]=q.level+1
    if not save(true) then
        f.funds,f.change,f.reason,w[q.track.key]=funds,change,reason,old
        return false,"Could not save. Nothing was paid."
    end
    return true,q.item.name..(if n==3 then " bought. You can hire more people now." else " bought. Your crew has it from your next visit.")
end
return U
