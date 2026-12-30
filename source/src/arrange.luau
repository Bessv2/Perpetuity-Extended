-- Where each on-screen item sits, how big and how solid it is. One layout and
-- one look for every campaign. Positions are thousandths of the free space, so
-- the same layout stays on screen at any resolution.
local items={
    {"notices","Messages","John's letters, news about your crew and other alerts."},
    {"step","Next step","What to do next on the job you took."},
    {"site","Site status","Who runs the place you are at and how many defenders are left."},
    {"takeover","Takeover timer","How long until a site changes hands."},
    {"boss","Target health","The health of a contract target or boss you are fighting."},
    {"run","Shipment","What you are carrying and where it goes."},
    {"tail","Following","How suspicious the person you are following is."},
    {"heat","Heat","How much attention your deliveries have drawn."},
    {"credit","Last credit","The latest money to reach BuckMe."},
    {"ask","Button prompts","The prompt for questioning someone."},
    {"contact","Person nearby","The name of the person in front of you."},
    {"diagnostic","Site diagnostics","Details for finding problems. Turn it on in Options first."},
}
local index={}
for i,r in ipairs(items) do index[r[1]]=i end
return function(store)
    local A={items=items,index=1,boxes={}}
    local saved,draft={},nil
    local function whole(n,lo,hi)
        if type(n)~="number" or n~=n then return nil end
        return math.clamp(math.floor(n+.5),lo,hi)
    end
    local function clean(all)
        local out={}
        if type(all)~="table" then return out end
        for _,r in ipairs(items) do
            local t=all[r[1]]
            if type(t)=="table" then
                local x,y=whole(t.x,0,1000),whole(t.y,0,1000)
                if not x or not y then x,y=nil,nil end
                out[r[1]]={x=x,y=y,size=whole(t.size,60,160),alpha=whole(t.alpha,20,100),show=if t.show==false then false else nil}
            end
        end
        return out
    end
    function A.load()
        local ok,data=pcall(store.get,"screen")
        data=if ok and type(data)=="table" then data else {}
        saved=clean(data.items)
        A.theme=if type(data.theme)=="string" then data.theme else "Sunset"
        A.accent=if type(data.accent)=="string" then data.accent else "Theme"
        draft=nil A.editing=false A.problem=nil
    end
    local function write(all,theme,accent)
        local ok,done=pcall(store.set,"screen",{v=1,items=all,theme=theme,accent=accent})
        return ok and done==true
    end
    local function entry(id) return (draft or saved)[id] end
    local function change()
        local id=items[A.index][1]
        draft[id]=draft[id] or {}
        A.problem=nil
        return draft[id],id
    end
    function A.shown(id) local t=entry(id) return not t or t.show~=false end
    function A.moved(id) local t=entry(id) return t~=nil and t.x~=nil end
    function A.size(id) local t=entry(id) return t and t.size or 100 end
    function A.alpha(id) local t=entry(id) return t and t.alpha or 100 end
    -- Takes the item's usual corner in pixels and its size in design units.
    -- Returns where to draw it, or nothing when the player hid it.
    function A.place(id,left,top,w,h,sw,sh,scale)
        if not A.shown(id) and not A.editing then return nil end
        local s=scale*A.size(id)/100
        -- A small screen and a big size still have to fit.
        s=math.min(s,sw/w,sh/h)
        local t=entry(id)
        if t and t.x then
            left,top=t.x/1000*(sw-w*s),t.y/1000*(sh-h*s)
        elseif s~=scale then
            if left+w*scale/2>sw/2 then left+=w*(scale-s) end
            if top+h*scale/2>sh/2 then top+=h*(scale-s) end
            left,top=math.clamp(left,0,sw-w*s),math.clamp(top,0,sh-h*s)
        end
        A.boxes[id]={left,top,w*s,h*s,sw,sh}
        return left,top,s,A.alpha(id)/100
    end
    function A.open()
        draft={}
        for id,t in pairs(saved) do draft[id]=table.clone(t) end
        A.editing=true A.problem=nil A.mode="Move" A.index=1 table.clear(A.boxes)
    end
    function A.cancel() draft=nil A.editing=false A.problem=nil end
    function A.save()
        if not write(draft,A.theme,A.accent) then
            A.problem="Could not save the layout. Try again."
            return false
        end
        saved=draft draft=nil A.editing=false
        return true
    end
    function A.choose(id) A.index=index[id] end
    function A.next(n) A.index=(A.index-1+n)%#items+1 end
    -- Thousandths of the free space. The first nudge starts from what is on screen.
    function A.move(dx,dy)
        local t,id=change()
        local b=A.boxes[id]
        if not t.x then
            if not b then return end
            t.x=b[1]/math.max(1,b[5]-b[3])*1000
            t.y=b[2]/math.max(1,b[6]-b[4])*1000
        end
        t.x,t.y=math.clamp(t.x+dx,0,1000),math.clamp(t.y+dy,0,1000)
    end
    function A.resize(n) local t=change() t.size=math.clamp((t.size or 100)+n,60,160) end
    function A.fade(n) local t=change() t.alpha=math.clamp((t.alpha or 100)+n,20,100) end
    -- Back to the usual place, keeping its size. For a setting outside the editor.
    function A.release(id)
        local t=saved[id]
        if not t or not t.x then return end
        t.x,t.y=nil,nil
        write(saved,A.theme,A.accent)
    end
    function A.toggle() local t=change() if t.show==false then t.show=nil else t.show=false end end
    function A.reset() draft[items[A.index][1]]=nil A.problem=nil end
    function A.resetAll() table.clear(draft) A.problem=nil end
    function A.look(theme,accent)
        if not write(saved,theme,accent) then return false end
        A.theme,A.accent=theme,accent
        return true
    end
    A.load()
    return A
end
