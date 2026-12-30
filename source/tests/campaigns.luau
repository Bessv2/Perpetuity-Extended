-- Offline only. Copies VISE's save tag rules: a tag set now goes into every later
-- game save, and a load replaces it with whatever that save holds.
local Campaigns=require("../src/campaigns")
local Rules=require("./lib/vise-storage")
local function world(o)
    o=o or {}
    local g={gen=0,tag=nil,why=nil,writes=0,saves={},data=o.data or {},limit=o.limit or 1048576,busy=false}
    local function size() local n=2 for k,v in pairs(g.data) do n+=Rules.check(k,v) end return n end
    g.vise={
        gameui={
            save_get=function(name)
                assert(name=="Perpetuity Extended")
                if o.unavailable then return false,"unavailable" end
                return g.gen,g.tag,g.why
            end,
            save_set=function(_,gen,tag)
                if gen~=g.gen or g.busy or g.why then return false,"not_found" end
                g.tag=tag
                return true
            end,
        },
        storage={get=function(k) return g.data[k] end,set=function(k,v)
            Rules.check(k,v)
            local old=g.data[k]
            g.data[k]=v
            if size()>g.limit then g.data[k]=old return false end
            return true
        end},
        native={call=function(name,sig)
            assert(name=="VISE::_STORY_SAVE_WRITE_COUNT" and sig=="->u64")
            if o.uncounted then error("unavailable") end
            return tostring(g.writes)
        end},
    }
    function g.load(name) g.gen+=1 g.tag=g.saves[name] g.why=nil end
    function g.save(name) g.saves[name]=g.tag g.writes+=1 end
    function g.start() g.gen=0 g.tag=nil g.writes=0 return Campaigns(g.vise) end
    return g
end

do -- two saves, two campaigns, and each finds its own again
    local g=world()
    local c=g.start()
    g.load("A")
    local a=assert(c.find())
    assert(a:match("^CAMP%d%d%d%d$") and c.find()==a)
    g.save("A") c.saved()
    g.load("B")
    local b=assert(c.find())
    assert(b~=a)
    g.save("B") c.saved()
    c=g.start()
    g.load("A") assert(c.find()==a)
    g.load("B") assert(c.find()==b)
    g.save("copy of B") g.load("copy of B") assert(c.find()==b)
    print("PASS each story save keeps its own campaign, and a copied save keeps the same one")
end
do -- quitting without saving the game must not start over or fill the storage
    local g=world()
    local c=g.start()
    g.load("A")
    local a=c.find()
    for _=1,5 do c=g.start() g.load("A") assert(c.find()==a) end
    assert(g.data.campaigns==1)
    -- Reloading the script mid-session reads our own unsaved tag back.
    c=Campaigns(g.vise) assert(c.find()==a)
    c=g.start() g.load("A") assert(c.find()==a)
    g.save("A") c.saved()
    g.load("B") assert(c.find()~=a)
    print("PASS a campaign survives quitting before the game saved")
end
do -- the game saved within the last second, before the periodic check
    local g=world()
    local c=g.start()
    g.load("A") local a=c.find() g.save("A")
    g.load("B") assert(c.find()~=a)
    print("PASS a save just before a load still counts")
end
do -- without the save counter, never risk two saves sharing one campaign
    local g=world({uncounted=true})
    local c=g.start()
    g.load("A") local a=c.find()
    g.load("B") assert(c.find()~=a)
    print("PASS saves stay separate when VISE cannot count them")
end
do -- never guess
    local g=world()
    local c=g.start()
    local id,why=c.find() assert(not id and why=="wait" and next(g.data)==nil)
    g.load("A") g.why="not_read"
    id,why=c.find() assert(not id and why=="unread" and not g.data.campaigns)
    g.load("A") g.busy=true
    id,why=c.find() assert(not id and why=="wait")
    g.busy=false
    assert(c.find()=="CAMP0001" and g.data.campaigns==1)
    g.load("A") g.tag="something newer"
    id,why=c.find() assert(not id and why=="unread" and g.tag=="something newer")
    c=world({unavailable=true}).start()
    id,why=c.find() assert(not id and why=="unavailable")
    c=Campaigns({storage={get=function() end,set=function() end}})
    id,why=c.find() assert(not id and why=="unavailable")
    print("PASS an unreadable, busy or unknown save never gets a campaign")
end
do -- VISE allows 64 KB until vise.ini raises it, and campaigns outgrow that
    local g=world({limit=65536})
    local c=g.start()
    g.load("A")
    local id,why=c.find()
    assert(not id and why=="storage" and next(g.data)==nil and g.tag==nil)
    -- Mod managers leave the documents out, so the message has to stand alone.
    local text=c.message("storage") assert(text:find("max_storage_bytes = 1048576 in vise.ini",1,true) and not text:find("INSTALL",1,true))
    g.limit=1048576
    assert(c.find()=="CAMP0001" and g.data.room==nil)
    print("PASS a low storage limit is caught before a campaign starts")
end
do -- the storage file was lost but the saves still carry their tags
    local g=world()
    g.saves.A="CAMP0007"
    local c=g.start()
    g.load("A") assert(c.find()=="CAMP0007")
    g.load("B") assert(c.find()=="CAMP0008")
    print("PASS new campaigns never reuse a tag seen in a save")
end
for _,why in ipairs({"wait","unread","unavailable","storage","full"}) do
    local text=world().start().message(why)
    assert(type(text)=="string" and #text>20 and #text<=140,why)
end

do -- one campaign for every save, and back again
    local g=world()
    local c=g.start()
    g.load("A") local a=assert(c.find()) g.save("A") c.saved()
    g.load("B") local b=assert(c.find()) g.save("B") c.saved()
    assert(b~=a and not c.shared())
    assert(c.share(b) and c.shared()==b)
    c=g.start() g.load("A") assert(c.find()==b,"save A should open the shared campaign")
    g.load("new") assert(c.find()==b and g.data.campaigns==2,"a new save must not start another")
    assert(g.saves.A==a,"sharing must not rewrite the save's own campaign")
    assert(c.share(nil) and not c.shared())
    g.load("A") assert(c.find()==a) g.load("B") assert(c.find()==b)
    g.data.shared="nonsense" g.load("A") assert(c.find()==a)
    print("PASS one campaign can be shared by all saves, and each save gets its own back")
end
do -- a full store still opens the campaigns it holds
    local g=world()
    local size=function() local n=2 for k,v in pairs(g.data) do n+=Rules.check(k,v) end return n end
    local function open() g.gen=0 g.tag=nil g.writes=0 return Campaigns(g.vise,size) end
    local c=open() g.load("A") local a=assert(c.find()) g.save("A") c.saved()
    for i=1,60 do g.data["fill"..i]=string.rep("x",16300) end
    c=open() g.load("A") assert(c.find()==a,"a full store locked everyone out")
    g.load("B") local id,why=c.find() assert(not id and why=="full" and g.data.campaigns==1)
    assert(c.share(a)) g.load("B") assert(c.find()==a) c.share(nil)
    -- Far below 1 MB, a refused write means the limit itself is too low.
    for i=1,60 do g.data["fill"..i]=nil end g.limit=30000 g.data.fill=string.rep("x",15000)
    c=open() g.load("A") id,why=c.find() assert(not id and why=="storage")
    -- A file VISE can't open takes nothing at all.
    g.vise.storage.set=function() return false end
    c=open() g.load("A") id,why=c.find() assert(not id and why=="frozen" and c.message(why):find("backup",1,true))
    print("PASS a full or damaged data file says so, and a full one still plays")
end
do -- start over inside the story that is loaded
    local g=world()
    local c=g.start() assert(not c.fresh())
    g.load("A") local a=assert(c.find()) g.save("A") c.saved()
    assert(c.fresh()) local b=assert(c.find()) assert(b~=a and g.saves.A==a,"the old save must keep its campaign")
    g.save("B") c.saved() c=g.start() g.load("A") assert(c.find()==a) g.load("B") assert(c.find()==b)
    c.share(a) assert(not c.fresh(),"sharing decides for every save") c.share(nil)
    g.busy=true local ok,why=c.fresh() assert(not ok and why=="wait") g.busy=false
    assert(c.find()==b)
    print("PASS a new campaign can start in the loaded story, and older saves keep theirs")
end
