-- Keys and buttons while arranging the screen.
return function(a,input,pad,pressed,dt)
    if pressed("BACKSPACE","B") then a.cancel() pad.gate() return end
    if pressed("ENTER","A") then a.save() pad.gate() return end
    if pressed("TAB","RB") then a.next(1) return end
    if pressed(nil,"LB") then a.next(-1) return end
    if pressed("SPACE","X") then a.mode=if a.mode=="Move" then "Size" elseif a.mode=="Size" then "Opacity" else "Move" return end
    if pressed("H","Y") then a.toggle() return end
    if pressed("R","LT") then a.reset() return end
    -- Cancel still brings everything back.
    if pressed("DELETE","RS") then a.resetAll() return end
    if a.mode~="Move" then
        local dx,dy=pad.move(dt,true,true)
        if dx==0 and dy==0 then
            dx=if pressed("LEFT") then -1 elseif pressed("RIGHT") then 1 else 0
            dy=if pressed("UP") then -1 elseif pressed("DOWN") then 1 else 0
        end
        local n=if dx~=0 then dx else -dy
        if n~=0 then if a.mode=="Size" then a.resize(5*n) else a.fade(10*n) end end
        return
    end
    -- A tap nudges. Holding speeds up.
    local x,y=pad.steer()
    local function key(k) return if input.is_down(k) or input.just_pressed(k) then 1 else 0 end
    if x==0 and y==0 then x,y=key("RIGHT")-key("LEFT"),key("DOWN")-key("UP") end
    if x==0 and y==0 then a.held=nil return end
    a.held=(a.held or 0)+dt
    local n=if a.held<=dt then 2 else math.min(dt,.1)*math.min(420,60+260*a.held)
    a.move(x*n,y*n)
end
