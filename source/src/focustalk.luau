-- Hold GTA's focus button on someone who has something to say, and talk for as
-- long as you hold it. An extra way in: the Talk prompt and the usual key never
-- depend on this, and if GTA won't say who you are focused on, nothing happens.
local settle=.3 -- a tap stays GTA's own
local slack=.1 -- a trigger that flickers has not been let go
local memory=8 -- seconds to focus again and carry on
-- o: call, log, pad() and key() say whether LT or the right mouse button is down
return function(o)
    local F={}
    local call=o.call
    local target=buffer.create(16)
    local wait,open,spent,told=0,0,false,false
    local paused
    -- GTA can report the mouse as a trigger, so the mouse counts first.
    local function button() return if o.key() then "RMB" elseif o.pad() then "LT" else nil end
    local function focused()
        buffer.fill(target,0,0)
        if call("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY","i32,buf,b,b->b",0,target,false,false)~=true then return end
        return buffer.readstring(target,0,16)
    end
    -- Every frame without a talk. Returns the held button once per hold, when a talk should open.
    function F.tick(w,rt,dt)
        local b=button()
        if not b then wait=0 spent=false return end
        local who=rt.talker
        if spent or not who or w.options.talkFocus==false then return end
        -- With a weapon out this button aims. That hold stays an aim.
        local armed=call("WEAPON::IS_PED_ARMED","h,i32->b",rt.me,6)
        local h=if armed==false then focused() else nil
        if h==who then
            wait+=dt
            if wait<settle then return end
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
