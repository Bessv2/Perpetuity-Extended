-- John and the menu use the names Real Florida Overhaul puts on the map.
local PlaceNames=require("../src/placenames")
local running=require("../src/original")
local venues=require("../src/venues")
local districts=require("../src/districts")
local passed=0
local function test(name,fn)
    fn()
    passed+=1
    print("PASS "..name)
end
local function same(got,want)
    if got~=want then error("expected "..tostring(want).."\n     got "..tostring(got),2) end
end
-- The overhaul's lists in its own layout, cut down to what the tests need.
local function places()
    return {
        enabled={state_and_waters=true,vice_city=true,towns=true,map_store_pois=true,streets_and_highways=true},
        categories={
            map_descriptions={{orig="Bar at the arena",name="Fashionable bar at the Kaseya Center.",hashes={1}}},
            state_and_waters={{orig="Leonida",name="Florida",hashes={2}},{orig="Leonida Keys",name="Florida Keys",hashes={3}}},
            vice_city={{orig="Vice City",name="Miami",hashes={4}},{orig="Downtown",name="Brickell",hashes={5}},
                {orig="Bayside",name="Edgewater",hashes={6}},{orig="Shoreline Market",name="Bayside Marketplace",hashes={7}}},
            towns={{orig="Hamlet",name="Homestead",hashes={8}},{orig="Draper Island",name="Marco Island",hashes={9}}},
            streets_and_highways={{orig="SW 8th St",name="Calle Ocho (SW 8th St)",hashes={10}}},
            map_store_pois={{orig="Vice City Pawn",name="Miami Pawn",hashes={11}},{orig="Marbles",name="Checkers",hashes={12}},
                {orig="Dynamix Fitness",name="Crunch Fitness",hashes={13}}},
        },
    }
end
local function apps()
    return {enabled={cashapp=true},apps={cashapp={{hash=1,text="Cash App",orig="BuckMe"},{hash=2,text="Cash App",orig="BuckMe"}},
        maps={{hash=3,text="Google Maps",orig="Map"}}}}
end
local function setup(scripts,modules)
    local f={scripts=scripts or {"PerpetuityExtended","real_south_florida","real_apps_vi"},loads={},logs={}}
    f.modules=modules or {real_south_florida_places=places(),real_apps_vi_config=apps()}
    f.vise={perf={stats=function()
        local rows={}
        for _,name in ipairs(f.scripts) do table.insert(rows,{name=name}) end
        return {scripts=rows}
    end}}
    f.names=PlaceNames(f.vise,running,function(s) table.insert(f.logs,s) end,{venues,districts},function(name)
        table.insert(f.loads,name)
        return f.modules[name] or error("module not found: "..name)
    end)
    f.names.tick(0)
    f.show=f.names.show
    return f
end

test("without the overhaul every name is GTA's and nothing is loaded",function()
    local f=setup({"PerpetuityExtended"})
    same(f.show("Go to Vice City Pawn. $1,250 arrives in BuckMe."),"Go to Vice City Pawn. $1,250 arrives in BuckMe.")
    same(#f.loads,0)
    same(f.show(nil),nil) same(f.show(12),12)
end)

test("a job location takes the map's whole name or keeps its own",function()
    local f=setup()
    same(f.show("Vice City Pawn"),"Miami Pawn")
    same(f.show("Go to Dynamix Fitness and search the area."),"Go to Crunch Fitness and search the area.")
    same(f.show("Draper Island"),"Marco Island")
    -- The map keeps these, whatever their neighborhood is called.
    same(f.show("Crust Fund - Downtown"),"Crust Fund - Downtown")
    same(f.show("Go to RON Car Wash - Bayside and search the area."),"Go to RON Car Wash - Bayside and search the area.")
    same(f.show("Leonida Truck Stop"),"Leonida Truck Stop")
end)

test("areas change inside sentences, longest name first",function()
    local f=setup()
    same(f.show("He left Vice City for the Leonida Keys."),"He left Miami for the Florida Keys.")
    same(f.show("Vice City's best. Leonida, Downtown/Hamlet"),"Miami's best. Florida, Brickell/Homestead")
    same(f.show("Leonidas went downtown to Hamletville"),"Leonidas went downtown to Hamletville")
    -- A shop's name is only safe as a whole label. "Marbles" is also a word.
    same(f.show("He plays Marbles near a Bar at the arena"),"He plays Marbles near a Bar at the arena")
end)

test("a new name is never changed again",function()
    local f=setup()
    same(f.show("Shoreline Market"),"Bayside Marketplace")
    same(f.show("Bayside Marketplace"),"Bayside Marketplace")
    same(f.show("SW 8th St"),"Calle Ocho (SW 8th St)")
    same(f.show("near Calle Ocho (SW 8th St)."),"near Calle Ocho (SW 8th St).")
end)

test("the player's switches count",function()
    local own=places()
    own.enabled.towns=false
    local f=setup(nil,{real_south_florida_places=own,real_apps_vi_config=apps(),
        user_real_south_florida={enabled={state_and_waters=false}},user_real_apps_vi={enabled={cashapp=false}}})
    same(f.show("Hamlet, Leonida, Vice City, BuckMe"),"Hamlet, Leonida, Miami, BuckMe")
end)

test("each overhaul script only changes its own names",function()
    local f=setup({"scripts/real_apps_vi.luau"})
    same(f.show("Vice City, BuckMe. Check the Map."),"Vice City, Cash App. Check the Map.")
    f=setup({"real_south_florida"})
    same(f.show("Vice City, BuckMe"),"Miami, BuckMe")
end)

test("a name the player typed stays as typed",function()
    local f=setup()
    f.names.keep("Hamlet Kings")
    same(f.show("Hamlet Kings hold Hamlet"),"Hamlet Kings hold Homestead")
    f.names.keep("Leonida Kings")
    same(f.show("Leonida Kings, Hamlet Kings"),"Leonida Kings, Homestead Kings")
    f.names.keep("")
    same(f.show("Leonida Kings"),"Florida Kings")
end)

test("turning the overhaul on or off while playing is noticed",function()
    local f=setup({"PerpetuityExtended"})
    f.scripts={"PerpetuityExtended","real_south_florida"}
    f.names.tick(5) same(f.show("Vice City"),"Vice City")
    f.names.tick(5) same(f.show("Vice City"),"Miami")
    f.scripts={"PerpetuityExtended"}
    f.names.tick(10) same(f.show("Vice City"),"Vice City")
end)

test("a broken or unknown list leaves every name alone",function()
    for _,bad in ipairs({false,"text",{},{categories="none"},{categories={towns={{orig=4,name=5},{orig="Hamlet"},"x"},vice_city=3}}}) do
        local f=setup(nil,{real_south_florida_places=bad,real_apps_vi_config={apps={cashapp="?"}}})
        same(f.show("Hamlet, Vice City, BuckMe"),"Hamlet, Vice City, BuckMe")
    end
end)

test("many different lines do not pile up in memory",function()
    local f=setup()
    for n=1,5000 do f.show("Vice City "..n) end
    assert(f.names.remembered()<=500)
    same(f.show("Vice City 5000"),"Miami 5000")
end)
print(passed.." place name tests")
