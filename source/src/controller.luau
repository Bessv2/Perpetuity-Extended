-- GTA and VISE can report the same physical press on different ticks.
return function(input,cfg,call,log)
    local c={key=(cfg.key:upper():gsub(" ","")),keyName=cfg.key,hotkeys=cfg.menuKeys,pads=cfg.menuPads}
    local held,wait,neutral,first,age=nil,0,false,nil,0
    local directions={"DPAD_LEFT","DPAD_RIGHT","DPAD_UP","DPAD_DOWN"}
    local xbox={accept="A",back="B",tabs="LB / RB",sections="LT / RT",ask="X",stick="RS",mode="X",hide="Y",focus="LT"}
    local playstation={accept="Cross",back="Circle",tabs="L1 / R1",sections="L2 / R2",ask="Square",stick="R3",mode="Square",hide="Triangle",focus="L2"}
    local nintendo={accept="B",back="A",tabs="L / R",sections="ZL / ZR",ask="Y",stick="RS",mode="Y",hide="X",focus="ZL"}
    local generic={accept="A/Cross",back="B/Circle",tabs="L1/R1",sections="L2/R2",stick="R3",mode="X/Square",hide="Y/Triangle",focus="LT/L2"}
    -- VISE ui_kit_game menu, script pad and frontend bindings, plus the
    -- script/menu right-stick click and dedicated left-stick controls.
    local aliases={
        DPAD_UP={0x911CB09E,0x0DC15ADD,0x6319DB71,0x8CFFE0A1,0x9CA97399},
        DPAD_DOWN={0x4403F97F,0xB1DA5574,0x05CA7C52,0x78114AB3,0x63898D36},
        DPAD_LEFT={0xAD7FCC5B,0x1AF81D9E,0xA65EBAB4,0x06C089D4},
        DPAD_RIGHT={0x65F9EC5B,0x82A9B758,0xDEB34313,0x5BDBE841},
        A={0x43DBF61F,0x37933367,0xC7B5340A},
        B={0x308588E6,0x22A3B800,0x156F7119},
        X={0xFBD7B3E6,0xA4DB0458,0x6DB8C62F},
        Y={0xD596CFB0,0x771D6E13,0x7C0162C0},
        LB={0xCBD5B26E,0xE624C062,0xE885EF16},
        RB={0x110AD1D2,0x91E9231C,0x17BEC168},
        RS={0x89EA3FA5,0xD04E9FE2,0x9959A6F0},
        LT={0x2B314A1E,0xF84FA74F,0xF8982F00,0xC13A6564},
        RT={0x26E9CD17,0x07B8BEAF}, -- INPUT_SCRIPT_RT, INPUT_CONTEXT_RT
    }
    local down,edge,seen,keys,muted,pulse={},{},{},{},{},{}
    local mirrors={A="ENTER",B="BACKSPACE",DPAD_UP="UP",DPAD_DOWN="DOWN",DPAD_LEFT="LEFT",DPAD_RIGHT="RIGHT",RB="Q"}
    -- Driving can swap out the gameplay layer while the runner still has
    -- no raw pad. Read the mapped actions before falling back to script
    -- buttons. Frontend navigation and stick axes would also match steering.
    local driving={
        DPAD_DOWN={0x0F39B3D4,0x972F8D1E}, -- radar mode, character wheel
        RS={0xCAE9B017,0x7DA48D2A}, -- INPUT_VEH_LOOK_BEHIND, INPUT_FRONTEND_RS
    }
    -- Asking GTA about every alias costs a dozen calls a frame. Once VISE has
    -- shown a real press, its own reading covers the whole controller. Until
    -- then, ask 30 times a second in play and on every frame in the menu.
    local proven,direct,due,since=false,false,true,0
    local asked,origin={},{}
    local function sample(b,limit,car)
        local raw=input.pad_is_down(b)
        local state=raw
        local src=if car then "VISE vehicle" else "VISE"
        if raw then proven=true asked[b]=nil
        elseif direct then asked[b]=nil
        elseif not due then
            state=asked[b]==true src=origin[b] or src
        else
            for i,h in ipairs(aliases[b]) do
                if limit and i>limit then break end
                if call("0x6A8DA5B50C5DE432","i32,u32->b",0,h)==true then
                    state=true src=if car then "GTA vehicle "..i else "GTA" break
                end
            end
            if car and not state then
                for i,h in ipairs(driving[b] or {}) do
                    if call("0x6A8DA5B50C5DE432","i32,u32->b",0,h)==true then
                        state=true src="Vehicle action "..i break
                    end
                end
                if not state then
                    local value=call("0x13ADF63AA47B2F63","i32,u32->f32",0,aliases[b][2])
                    state=type(value)=="number" and value>.55
                    src="Vehicle script"
                end
            end
            asked[b],origin[b]=state,src
        end
        -- Vodka and TrueKeys can echo keyboard presses through different GTA aliases.
        local k=mirrors[b]
        local key=k and (input.is_down(k) or input.just_pressed(k))
        if b=="DPAD_RIGHT" or (b=="RB" and not raw) then key=key or input.is_down("E") or input.just_pressed("E") end
        if not raw then
            if b=="A" then key=key or input.is_down("SPACE") or input.just_pressed("SPACE") end
            if b=="LB" then key=key or input.is_down("Q") or input.just_pressed("Q") end
        end
        local tapped=input.pad_just_pressed(b)
        -- Use a single source per key. Delayed GTA actions must never repeat
        -- a physical press or carry an accept over to GPS.
        muted[b]=state and (key or keys[b] or muted[b] or (not raw and pulse[b]))
        edge[b]=(state or tapped) and not down[b] and not muted[b]
        pulse[b]=tapped and not state
        keys[b]=key
        down[b]=state
        if edge[b] and not seen[src..b] then
            seen[src..b]=true
            log("Pad "..src.." / "..b.." / "..tostring(input.pad_type and input.pad_type()))
        end
    end
    local x,y,vehicle=0,0,false
    function c.sample(menu,car,dt)
        vehicle=not not car
        direct=proven and input.pad_connected~=nil and input.pad_connected()==true
        since+=dt or 1
        due=menu or since>=.03
        if due then since=0 end
        if not menu then
            -- The wider map also follows D-pad Down.
            sample("DPAD_DOWN",3,car)
            if c.pad then
                sample("RS",nil,car)
                if c.pad~="DPAD_DOWN" then sample(c.pad,3,car) end
            end
            sample("LT")
            -- LT + Y talks. Y alone stays GTA's, and in a car both are.
            if down.LT and not car then sample("Y") else down.Y=false edge.Y=false end
            return
        end
        for b in pairs(aliases) do sample(b) end
        x=if input.pad_axis then input.pad_axis("LX") else 0
        y=if input.pad_axis then -input.pad_axis("LY") else 0
        if not direct and math.max(math.abs(x),math.abs(y))<=.30 then
            x=call("0xACD84A9C13C36472","i32,u32->f32",0,0x1F8EEF84) or 0
            y=call("0xACD84A9C13C36472","i32,u32->f32",0,0x5418D8AB) or 0
        end
    end
    -- A walkthrough offer: held, because a tap is GTA's own.
    local offered,taken=0,false
    function c.help(dt)
        if c.pad~="DPAD_LEFT" then sample("DPAD_LEFT",3) end
        if not down.DPAD_LEFT then offered=0 taken=false return false end
        offered+=dt or 0
        if taken or offered<.5 then return false end
        taken=true
        return true
    end
    -- The left stick or D-pad as a direction, for moving something smoothly.
    function c.steer()
        if math.max(math.abs(x),math.abs(y))>.22 then return x,y end
        return (if down.DPAD_RIGHT then 1 else 0)-(if down.DPAD_LEFT then 1 else 0),(if down.DPAD_DOWN then 1 else 0)-(if down.DPAD_UP then 1 else 0)
    end
    function c.pressed(b) return edge[b] end
    function c.down(b) return down[b] or input.pad_is_down(b) end
    function c.labels()
        local kind=if input.pad_type then input.pad_type() else nil
        if kind=="dualsense" or kind=="dualshock" then return playstation end
        if kind=="none" or kind=="unknown" or not kind then return generic end
        return if kind=="nintendo" then nintendo else xbox
    end
    function c.padLabel(name)
        name=name or c.padChoice
        return if name=="Off" then name else c.labels().stick.." + D-pad "..name
    end
    function c.bindPad(name)
        local pads=cfg.menuPads or {"Down"}
        c.padChoice=if table.find(pads,name) then name else pads[1]
        c.pad=if c.padChoice~="Off" and cfg.padOpen then "DPAD_"..c.padChoice:upper() else nil
        c.padName=c.padLabel()
        c.reset()
        return c.padChoice
    end
    function c.opener()
        if not c.pad then return c.keyName end
        local chord=c.padLabel()
        -- Vodka can send GTA controls without reporting a connected pad to VISE.
        if input.pad_connected and input.pad_connected() then return chord end
        return chord.."   /   "..c.keyName
    end
    function c.either() return (c.opener():gsub("   /   "," or ")) end
    function c.openHint()
        return "Press "..c.either().." to open."
    end
    -- Keep the readable key name in this campaign. VISE uses PAGEUP and
    -- PAGEDOWN without spaces. Never pass a raw save value to input.
    local waiting=false
    function c.bind(key,notices)
        c.keyName=if table.find(c.hotkeys,key) then key else cfg.key
        c.key=c.keyName:upper():gsub(" ","")
        waiting=input.is_down(c.key)
        for _,n in ipairs(notices or {}) do
            if n.title=="Perpetuity Extended loaded" then n.body=c.openHint()
            elseif n.title=="New message from "..cfg.broker then n.shortcut=c.opener() end
        end
        return c.keyName
    end
    function c.keyPressed()
        if waiting then waiting=input.is_down(c.key) return false end
        return input.just_pressed(c.key)
    end
    function c.reset()
        first=nil held=nil neutral=false
    end
    -- Prompt stick first. Input events can still reach the mod in either order.
    function c.open(dt)
        if not c.pad then return false end
        -- Other mods combine LB or RB with the same buttons.
        if input.pad_is_down("LB") or input.pad_is_down("RB") then c.reset() return false end
        local a,b=c.pad,"RS"
        local left,right=edge[a],edge[b]
        age+=dt
        if first and (age>(if first==b and not vehicle then .8 else .18) or not down[first]) then first=nil end
        if (left and right) or (first==a and right) or (first==b and left) then
            c.reset()
            return true
        end
        if left or right then first=if left then a else b age=0 end
        return false
    end
    function c.gate()
        held=nil
        neutral=false
        for _,b in ipairs(directions) do if down[b] then neutral=true end end
        if math.max(math.abs(x),math.abs(y))>.30 then neutral=true end
    end
    -- One axis per step, with a lower release threshold so a shaky thumb won't double-step.
    function c.move(dt,repeatX,repeatY)
        local dx,dy,fresh,turned=0,0,false,false
        for i,b in ipairs(directions) do
            if edge[b] then
                fresh=true
                dx=if i==1 then -1 elseif i==2 then 1 else 0
                dy=if i==3 then -1 elseif i==4 then 1 else 0
                break
            end
        end
        if not fresh then
            if down.DPAD_LEFT and not muted.DPAD_LEFT then dx=-1
            elseif down.DPAD_RIGHT and not muted.DPAD_RIGHT then dx=1
            elseif down.DPAD_UP and not muted.DPAD_UP then dy=-1
            elseif down.DPAD_DOWN and not muted.DPAD_DOWN then dy=1
            else
                local ax,ay=math.abs(x),math.abs(y)
                if math.max(ax,ay)>(if held or neutral then .30 else .58) then
                    if ax>ay then dx=math.sign(x) else dy=math.sign(y) end
                    turned=held and ((dx~=0 and math.abs(held)==2) or (dy~=0 and math.abs(held)==1))
                        and math.max(ax,ay)>.58 and math.abs(ax-ay)>.25
                end
            end
        end
        if dx==0 and dy==0 then held=nil neutral=false return 0,0 end
        if neutral and not fresh then return 0,0 end
        neutral=false
        local dir=2*dy+dx
        if fresh or not held or dir==-held or turned then
            held=dir wait=.36
            return dx,dy
        end
        if dir~=held then return 0,0 end
        wait-=dt
        if wait<=0 and ((dx~=0 and repeatX) or (dy~=0 and repeatY)) then
            wait=.115
            return dx,dy
        end
        return 0,0
    end
    c.bindPad()
    return c
end
