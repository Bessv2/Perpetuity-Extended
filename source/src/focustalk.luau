-- Hold GTA's focus button on someone who has something to say, and talk for as
-- long as you hold it. The one way to talk to anyone. The key never depends on
-- this, and if GTA won't say who you are focused on, nothing happens.
local settle=.3 -- a tap stays GTA's own
local patient=1.2 -- on a stranger, so GTA's own greeting still comes first
local gunpoint=.8 -- with a weapon out, long enough to shoot first
local lend=.4 -- to step in or help somebody on the street
local slack=.1 -- a trigger that flickers has not been let go
local memory=8 -- seconds to focus again and carry on
-- What the hint says. s: pad (its button), key (if holding is off), down, armed, ask
local function words(s)
    if s.ask and s.quick and not s.key then return "Press "..s.quick.." to ask them to join" end
    if s.ask then return (if s.key then "Press "..s.key else "Keep holding "..s.pad.." or right mouse").." to ask them to join" end
    local verb=if s.down then "question" else "talk"
    local first=if s.down then "They're down. " else ""
    if s.key then return first.."Press "..s.key.." to "..verb end
    if s.armed and s.down then return first.."Aim at them and hold to question" end
    return first..(if s.armed then "Put your weapon away, then hold " else "Hold ")..s.pad.." or right mouse to "..verb
end
-- o: call, log, pad() and key() say whether LT or the right mouse button is down
local function make(o)
    local F={}
    local lent,given=0,false
    local call=o.call
    local target=buffer.create(16)
    local wait,open,spent,told=0,0,false,false
    local paused,last
    -- GTA can report the mouse as a trigger, so the mouse counts first.
    local function button() return if o.key() then "RMB" elseif o.pad() then "LT" else nil end
    local function focused()
        buffer.fill(target,0,0)
        if call("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY","i32,buf,b,b->b",0,target,false,false)~=true then return end
        return buffer.readstring(target,0,16)
    end
    local function aimed()
        buffer.fill(target,0,0)
        if call("PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT","i32,buf->b",0,target)~=true then return end
        return buffer.readstring(target,0,16)
    end
    -- True once per hold, for a scene on the street where someone needs you.
    function F.help(dt)
        if not button() then lent=0 given=false return false end
        lent+=dt
        if given or lent<lend then return false end
        given=true
        return true
    end
    -- LT + Y, or right mouse + the question key: talk to whoever you look at.
    function F.combo(y,key)
        local b=button()
        return if (b=="LT" and y) or (b=="RMB" and key) then b else nil
    end
    -- Every frame without a talk. Returns the held button once per hold, when a talk should open.
    function F.tick(w,rt,dt)
        local b=button()
        rt.focusHeld=b~=nil
        if not b then wait=0 spent=false return end
        local who=rt.talker
        if spent or not who or w.options.talkFocus==false then return end
        -- With a weapon out this button aims. That hold stays an aim.
        local armed=call("WEAPON::IS_PED_ARMED","h,i32->b",rt.me,6)
        if armed==true and rt.talkerDown then
            -- Someone on the floor can be questioned at gunpoint.
            wait=if aimed()==who then wait+dt else 0
            if wait<gunpoint then return end
            spent=true
            return b
        end
        local h=if armed==false then focused() else nil
        if h==who then
            wait=if who==last then wait+dt else dt
            last=who
            if wait<(if rt.askWho==who then patient else settle) then return end
            spent=true
            return b
        end
        if armed~=false then spent=true end
        wait=0
        if not told then
            told=true
            o.log("Hold to talk / not yet / "..(if armed==nil then "GTA didn't say if you are armed" elseif armed then "weapon out" elseif h then "GTA's focus is on someone else" else "GTA has no focus on anyone"))
        end
    end
    -- True once the button that holds this talk open has been let go.
    function F.released(t,dt)
        if not t.hold then return false end
        if (if t.hold=="RMB" then o.key() else o.pad()) then open=0 return false end
        open+=dt
        if open<=slack then return false end
        open=0
        return true
    end
    function F.pause(w,t) paused={t=t,till=w.t+memory} end
    -- Who you let go of a moment ago. A talk that has started may offer nothing new.
    function F.waiting(w) return if paused and w.t<=paused.till then paused.t else nil end
    function F.resume(w,who)
        local p=paused
        if not p then return end
        if w.t>p.till then paused=nil return end
        if p.t.h~=who then return end
        paused=nil
        return p.t
    end
    return F
end
return setmetatable({words=words},{__call=function(_,o) return make(o) end})
