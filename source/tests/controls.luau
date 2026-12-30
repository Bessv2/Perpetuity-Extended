-- Buttons, cards and pills. Nothing on a button may be cut short, however narrow it is.
local Controls=require("../src/controls")
local Theme=require("../src/theme")
local c=Theme.colors
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local function kit(key)
    local d={rects={},words={}}
    local function width(s,f) return #s*f.n*(if f.wide then .56 else .43) end
    local function label(s,x,y,w,ink,f)
        if not s then return end
        assert(width(s,f)<=w+.5,'"'..s..'" needs '..math.ceil(width(s,f))..", has "..math.floor(w))
        table.insert(d.words,{s,x,y,w,ink,f})
    end
    local k={rect=function(x,y,w,h,ink) table.insert(d.rects,{x,y,w,h,ink}) end,dot=function() end,line=function() end,label=label,width=width,
        face=function(n,kind) return {n=n,wide=kind~=2} end,glide=function(_,v) return v end,confirm=key or "Enter",
        keyWidth=function(s,f) return width(s,f) end,keyText=function(s,x,y,w,ink,f) table.insert(d.words,{s,x,y,w,ink,f}) end}
    function k.paragraph(s,x,y,w,ink,f,row,limit)
        local part,n="",1
        for word in s:gmatch("%S+") do
            local t=if part=="" then word else part.." "..word
            if part~="" and width(t,f)>w then label(part,x,y,w,ink,f) part=word y+=row n+=1 else part=t end
        end
        assert(n<=limit,'"'..s..'" needs '..n.." lines") label(part,x,y,w,ink,f)
        return y+row
    end
    d.k=Controls(k)
    return d
end
local pairsOf={{"GPS target","Sets the route and closes the menu."},{"GPS area","Sets the route and closes the menu."},{"Retry spawn","Look for a better spot nearby."},
    {"Confirm abandon","Press again to drop the job."},{"Abandon","Drop the job. You earn nothing."},{"Take the job","Sets your GPS to the search area."},{"Not now","John checks back in two hours."}}
test("three buttons fit their words on keyboard and controller",function()
    for _,key in ipairs({"Enter","A","Cross"}) do
        for _,b in ipairs(pairsOf) do
            for _,state in ipairs({"hot","plain"}) do
                local d=kit(key) d.k.button(394,727,320,b[1],b[2],state)
                for _,w in ipairs(d.words) do assert(w[2]>=394 and w[3]>=727 and w[3]+w[6].n<=727+107,w[1].." leaves the button") end
            end
        end
    end
end)
test("only the button Enter presses is solid",function()
    local function solid(state,why) local d=kit() d.k.button(0,0,480,"Send my crew","About half pay.",state,why) for _,r in ipairs(d.rects) do if r[5]==c.main then return true end end return false end
    assert(solid("hot") and not solid(nil) and not solid(nil,"Hire someone in Crew first."))
end)
test("a blocked button says why instead",function()
    local d=kit() d.k.button(0,0,480,"Send my crew","About half pay.",nil,"Hire someone in Crew first.")
    local said={} for _,w in ipairs(d.words) do said[w[1]]=true end
    assert(said["Hire someone in Crew first."] and not said["About half pay."])
end)
