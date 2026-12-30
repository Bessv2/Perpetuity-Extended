-- John's jobs on GTA's map: his picture on a waiting job and on the area you search.
local Markers=require("../src/markers")
local Incognito=require("../src/incognito")
local slice=Incognito.slice
Incognito.slice=math.huge -- his picture at once, except in the last test
local passed=0
local function test(name,fn) fn() passed+=1 print("PASS "..name) end
local function same(got,want) if got~=want then error("expected "..tostring(want).."\n     got "..tostring(got),2) end end
local function setup(art)
    local f={blips={},words={},styles={},sprites={},selected=nil,custom=false,logs={}}
    local seq=100 local function id() seq+=1 return seq end
    local C={player="Crew",sites={{label="Base",x=9000,y=0,z=0}},groups={M7={label="M7"},Crew={label="Our crew"}}}
    f.w={t=0,world=0,options={sites=true},bases={{owner="M7",head={name="Officer",uid=1}}}}
    f.job={uid=7,name="Len Massey",fee=1250,reward=300,active=false,bonuses={},flags={},hunt={label="Rusty Anchor",x=500,y=600,z=7,radius=140,found=false}}
    f.w.job=f.job
    local tracker={}
    function tracker:add_coord_blip(x,y,z,o) if f.full then return nil end local n=id() f.blips[n]={x=x,y=y,z=z,opts=o} return n end
    function tracker:add_radius_blip(x,y,z,r,o) local n=id() f.blips[n]={x=x,y=y,z=z,radius=r,opts=o} return n end
    function tracker:set_blip_coords(n,x,y,z) local b=f.blips[n] b.x,b.y,b.z=x,y,z return true end
    function tracker:remove_blip(n) f.blips[n]=nil if f.selected==n then f.selected=nil end end
    function tracker:clear_waypoint() f.custom=false return true end
    function tracker:start_gps_route() return true end
    function tracker:stop_gps_route() end
    function tracker:tick() end
    function tracker:cleanup() assert(not next(f.blips),"marker left on shutdown") end
    local map={style_add=function(_,o) local n=id() f.styles[n]=o return n end,style_remove=function(n) f.styles[n]=nil return true end}
    if art~=false then
        map.sprite_add=function(name,o)
            if art=="refused" then return false,"out_of_memory" end
            assert(#o.rgba==o.width*o.height*4 and o.shape=="circle") local n=id() f.sprites[n]=o o.name=name return n
        end
        map.sprite_remove=function(n) f.sprites[n]=nil return true end
    end
    local vise={joaat=function(s) return #s*1000+s:byte(#s) end,gameui={map=map,
        text_set=function(k,v) f.words[k]=v return true end,text_clear=function(k) f.words[k]=nil return true end},
        native={call=function(name,_,a,b)
            if name=="MAP::_BLIP_SET_TEXT_BY_HASH" then f.blips[a].key=b return end
            if name=="MAP::GET_BLIP_COORDS" then local p=f.blips[a] if p then return p.x,p.y,p.z end return 0,0,0 end
            if name=="MAP::DOES_BLIP_EXIST" then return f.blips[a]~=nil end
            if name=="MAP::IS_WAYPOINT_ACTIVE" then return f.custom end
            if name=="PLAYER::GET_PLAYER_INDEX" then return 1 end
            if name=="MAP::_IS_STORED_ROUTE_TO_BLIP" then return f.selected==b end
            if name=="PATH::GET_GPS_BLIP_ROUTE_FOUND" then return true end
            if name=="MAP::_PLAYER_ADD_ROUTE_TO_BLIP" then f.selected=b return end
        end}}
    f.map=Markers(vise,{COLORS={RED=5,YELLOW=6},BlipTracker={new=function() return tracker end}},C,function(s) table.insert(f.logs,s) end,
        {informed=function() return false end,located=function() return true end,displayName=function(p) return p.name end},{radius=90})
    function f.run(seconds) local hits=0 for _=1,math.floor((seconds or .25)*8+.5) do f.w.t+=.125 f.map.update(f.w,nil,0,0) f.map.navigate(f.w) if f.map.offered(f.w) then hits+=1 end end return hits end
    -- The one marker at a place, with its picture and words.
    function f.at(x)
        local n,b for k,v in pairs(f.blips) do if v.x==x and not v.radius then assert(not b,"two markers") n,b=k,v end end
        if not b then return nil end
        local st=f.styles[b.opts.style]
        return {id=n,text=f.words[b.key],sprite=st and st.sprite,art=st and f.sprites[st.sprite]}
    end
    function f.rings() local n=0 for _,v in pairs(f.blips) do if v.radius then n+=1 end end return n end
    return f
end
test("a waiting job shows his picture, its name and its pay, and no search area",function()
    local f=setup() f.run()
    local m=assert(f.at(500),"no marker") same(m.text,"Job offer - Len Massey / $1,250")
    assert(m.art,"no picture") same(m.art.rim_color,0xFFFFFF) same(f.rings(),0)
    assert(not f.map.destination(f.w),"GPS must not treat an offer as a job")
end)
test("taking it swaps to the search area with a gold ring, and GPS follows",function()
    local f=setup() f.run() f.job.active=true f.run()
    local m=f.at(500) assert(m.text:find("Search area - Rusty Anchor",1,true)) same(m.art.rim_color,0xFFC94A) same(f.rings(),1)
    assert(f.map.navigate(f.w,f.job)) same(f.selected,m.id)
end)
test("a found target keeps the red reticle",function()
    local f=setup() f.job.active=true f.job.hunt.found=true f.run()
    same(f.at(500).sprite,0xBC57CCC5) assert(not f.at(500).art)
end)
test("setting GPS to a waiting job is reported once each time",function()
    local f=setup() same(f.run(2),0) f.selected=f.at(500).id same(f.run(3),1) same(f.run(3),0)
    f.selected=nil same(f.run(2),0) f.selected=f.at(500).id same(f.run(2),1)
    local _,still=f.map.offered(f.w) same(still,true) f.selected=nil f.run(1) _,still=f.map.offered(f.w) same(still,false)
    f.job.active=true same(f.run(2),0)
end)
test("the marker goes with the offer, and with the switch",function()
    local f=setup() f.run() f.w.job=nil f.run() assert(not f.at(500))
    f.w.job=f.job f.run() assert(f.at(500)) f.map.offers=false f.run() assert(not f.at(500)) f.map.offers=nil f.run() assert(f.at(500))
    f.w.job={uid=8,name="Ramon Vidal",fee=2000,active=false,bonuses={},flags={},hunt={label="Pier",x=700,y=0,z=1,radius=90}} f.run()
    assert(not f.at(500) and f.at(700))
    f.w.job={uid=9,name="Officer",fee=500,site=1,active=false,bonuses={},flags={}} f.run() assert(not f.at(700))
    f.w.job=f.job f.run() f.map.stop() assert(not next(f.blips) and not next(f.words) and not next(f.styles) and not next(f.sprites))
end)
test("no pictures, no problem",function()
    for _,art in ipairs({false,"refused"}) do
        local f=setup(art) f.run() same(f.at(500).sprite,0x84BA40CC) f.job.active=true f.run() same(f.at(500).sprite,0x84BA40CC)
    end
    local f=setup() f.full=true f.run(4) assert(not f.at(500)) f.full=nil f.run(4) assert(f.at(500))
    f.blips[f.at(500).id]=nil f.run(4) assert(f.at(500),"a lost marker never came back")
end)
test("his marker waits for the picture instead of holding up a frame",function()
    Incognito.slice=slice
    local f=setup() f.run(.125) assert(not f.at(500),"the marker came before its picture")
    f.run(4) assert(f.at(500).art,"no picture") f.job.active=true f.run() assert(f.at(500).art)
    -- Maps without pictures of our own never wait.
    f=setup(false) f.run(.125) assert(f.at(500))
    Incognito.slice=math.huge
end)
print(passed.." map tests")
