-- The Runs tab: what is selected, what each press does and what the page says.
return function(o)
    local M={}
    local runs=o.runs
    -- Which section is open. Before one was chosen, a run underway comes first.
    local function onRoad(ui,w) if ui.road==nil then return w.runs.active~=nil end return ui.road end
    local function state(ui)
        local s=ui.runs
        if not s then s={pane="product",buyer=1,act=1} ui.runs=s end
        return s
    end
    local function rows(w,rt)
        local list={}
        for _,r in ipairs(runs.lines(w)) do table.insert(list,r) end
        local s=runs.supplier(w,rt)
        if s then table.insert(list,{name="John's supplier",loan=s,place=s.place,have=s.n,unit=runs.units.goods}) end
        local t=w.runs.tip
        if t and not w.runs.active then table.insert(list,{name="Shipment",tip=t,place=t.at}) end
        return list
    end
    local function current(ui,w,rt)
        local s,list=state(ui),rows(w,rt)
        if not s.sel then
            -- Open on something that can be sold.
            s.sel=1
            for i,r in ipairs(list) do if r.loan or r.have and r.have>0 then s.sel=i break end end
        end
        if s.sel>#list then s.sel=#list s.pane="product" end
        local row=list[s.sel]
        local buyers=if row.loan then row.loan.buyers elseif row.kind and row.have>0 then runs.buyers(w,row.kind) else {}
        if s.pane~="product" and #buyers==0 and not row.tip then s.pane="product" end
        s.buyer=math.clamp(s.buyer,1,math.max(1,#buyers))
        return s,list,row,buyers
    end
    local function why(row)
        if row.cap==0 then
            return "You don't hold a site that makes this. "..({weed="Look for a gang's weed grow on the Map tab.",pills="Look for a gang's trap house or lab on the Map tab.",
                goods="Look for a gang's shipping yard, boatworks or fishing site on the Map tab."})[row.kind]
        end
        return "Nothing to sell yet. "..row.place.." makes about "..math.floor((row.rate or 4)/math.max(1,row.sites or 1)+.5).." "..row.unit.." every 10 minutes you play."
    end
    local function close(ui) ui.open=false ui.runs=nil end

    -- A rival shipment has a place to drive to before you choose anything.
    function M.tip(ui,w,rt)
        local _,_,row=current(ui,w,rt)
        return row and row.tip~=nil
    end
    function M.back(ui)
        local s=state(ui)
        if s.confirm then s.confirm=nil return true end
        if s.pane=="act" and not s.short then s.pane="buyer" return true end
        if s.pane~="product" then s.pane="product" return true end
        return false
    end
    function M.input(ui,w,rt,dx,dy,enter)
        if not o.on() then return end
        local s,list,row,buyers=current(ui,w,rt)
        s.error=nil
        if onRoad(ui,w) and not w.runs.active then return end
        if onRoad(ui,w) then
            if dx~=0 then s.act=if dx>0 then 2 else 1 s.confirm=nil
            elseif enter and s.act==1 then o.field.route() close(ui)
            elseif enter then
                if w.runs.active.stage=="deliver" and not s.confirm then s.confirm=true return end
                runs.cancel(w)
                ui.runs=nil if ui.road then ui.road=false end
                o.save()
            end
            return
        end
        s.confirm=nil
        if s.pane=="product" then
            if dy~=0 then s.sel=math.clamp(s.sel+dy,1,#list) s.buyer=1
            elseif enter or dx>0 then
                if row.tip then s.pane="act" s.act=1 s.short=true
                elseif #buyers>0 then s.pane="buyer" s.short=nil end
            end
        elseif s.pane=="buyer" then
            if dx<0 then s.pane="product"
            elseif dy~=0 then s.buyer=math.clamp(s.buyer+dy,1,#buyers)
            elseif enter or dx>0 then s.pane="act" s.act=1 end
        elseif row.tip then
            if enter then o.field.route() close(ui) elseif dx<0 or dy<0 then s.pane="product" end
        else
            if dy<0 then s.pane="buyer"
            elseif dx<0 and s.act==1 then s.pane="buyer"
            elseif dx~=0 then s.act=if dx>0 and not row.loan then 2 else 1
            elseif enter then
                local ok,reason
                if row.loan then ok,reason=runs.borrow(w,s.buyer,rt)
                elseif s.act==1 then ok,reason=runs.start(w,row.kind,s.buyer)
                else ok,reason=runs.send(w,row.kind,s.buyer) end
                if not ok then s.error=reason return end
                o.save()
                if s.act==1 then o.field.route() close(ui) else ui.runs=nil end
            end
        end
    end

    local function risk(w,b,n,unit)
        local text=if b.owner and b.owner~="Independent" then o.groups[b.owner].label.." control the area and may ambush you."
            elseif b.owner then "Small crews work this area and may ambush you." else "Nobody controls this area, but word can still get out."
        if w.runs.heat>=40 then text..=" Police may be looking for you too." end
        return text.." If the car is destroyed, the "..unit.." are gone."
    end
    local function ground(b)
        if b.owner and b.owner~="Independent" then return o.groups[b.owner].label.." control the area." end
        return if b.owner then "Small crews work this area." else "Nobody controls this area."
    end
    local function minutes(s) return math.max(1,math.ceil(s/60)).." min" end
    function M.view(v,ui,w,rt)
        v.back="Close"
        if not o.on() then v.runs={off=true} return end
        local s,list,row,buyers=current(ui,w,rt)
        local a=w.runs.active
        local r={rows={},sel=s.sel,pane=s.pane,buyer=s.buyer,act=s.act,buyers=buyers,working={},heat=runs.heat(w),owed=w.runs.owed,last=w.runs.last}
        v.runs=r
        r.debt=o.dollars(math.floor(r.owed)) r.lastPay=r.last and o.dollars(r.last.pay or 0)
        for _,b in ipairs(buyers) do b.price=o.dollars(b.pay) b.note=ground(b) end
        for _,x in ipairs(list) do
            table.insert(r.rows,{name=x.name,place=if x.kind then (x.place or "No site yet") else x.place,kind=x.kind,have=x.have,cap=x.cap,
                more=x.sites and x.sites>1 and x.sites-1 or nil,
                value=if x.loan then "On credit" elseif x.tip then minutes(x.tip.ends-w.t).." left" elseif x.cap==0 then "" else x.have.." of "..x.cap})
        end
        for _,c in ipairs(runs.working(w)) do
            table.insert(r.working,{name=c.name,text=runs.names[c.kind].." to "..c.to,time="Back in "..minutes(c.back-w.t)})
        end
        if onRoad(ui,w) and not a then
            r.road=true r.pane="road"
            r.note=if #r.working>0 then nil else "Nobody is out selling for you. Choose a product and a buyer in Products, then drive it yourself or send someone."
            return
        end
        if onRoad(ui,w) then
            local unit=runs.units[a.kind]
            r.active,r.pane=true,"act"
            r.title=runs.names[a.kind].." to "..a.to
            r.now=if a.stage=="collect" then 1 else 2
            r.steps={"Collect "..a.n.." "..unit.." from "..a.from..".","Drive them to "..a.to..".","Lose anyone who follows you.","Stop to hand over. "..o.dollars(runs.net(w,a.pay,a.loan and a.stage=="collect")).." goes to BuckMe."}
            r.strip={{"Collect "..a.n.." "..unit,a.from},{"Drive them over",a.to},{"Lose any tail","Shake them before you stop"},
                {"Hand it over",o.dollars(runs.net(w,a.pay,a.loan and a.stage=="collect")).." to BuckMe"}}
            r.tell={"Sets the GPS and closes the menu.",if s.confirm then "Press again to dump the load." elseif a.stage=="collect" then "Costs you nothing. It's free to back out."
                else "You lose the load you're carrying."}
            r.why={}
            r.wrong=risk(w,a,a.n,unit)
            r.buttons={"Set route",if s.confirm then "Lose the load?" else "Call it off"}
            v.back=if s.confirm then "Keep it" else "Close"
            v.nav="Choose" v.across=true
            v.primary=if s.confirm then "Confirm" else r.buttons[s.act]
            return
        end
        if row.tip then
            local t=row.tip
            r.title="Stop this shipment"
            r.steps={"Go to "..t.at.." within "..minutes(t.ends-w.t)..".","Clear "..o.groups[t.owner].label.."'s people. Their leader is tougher.","Walk up and take the "..runs.names[t.kind]:lower()..".","Get in a car and sell it to the buyer you're given."}
            r.wrong="They are armed and waiting. If you don't show up, the shipment moves on and you lose nothing."
            r.strip={{"Get there","Within "..minutes(t.ends-w.t)},{"Clear the guards","Their leader is tougher"},{"Take the load","Walk up to it"},{"Sell it","You're given a buyer"}}
            r.buttons,r.tell,r.why={"Set route"},{"Sets the GPS and closes the menu."},{}
            v.nav=if s.pane=="product" then "Product" else nil
            v.primary=if s.pane=="product" then "Choose" else "Set route"
            v.back=if s.pane=="product" then "Close" else "Products"
            return
        end
        local b=buyers[s.buyer]
        if not b then
            r.note=why(row)
            v.nav="Product"
            return
        end
        local n,unit=b.n,row.unit
        r.title="The run"
        r.steps={"Collect "..n.." "..unit.." from "..row.place..".","Drive them to "..b.label..". Any car will do.","Lose anyone who follows you.","Stop to hand over. "..o.dollars(runs.net(w,b.pay,row.loan)).." goes to BuckMe."}
        r.wrong=risk(w,b,n,unit)
        r.buttons=if row.loan then {"Drive it myself"} else {"Drive it myself","Send my crew"}
        local keep=o.dollars(runs.net(w,b.pay,row.loan))
        r.strip={{"Collect "..n.." "..unit,row.place},{"Drive them over",b.label},{"Lose any tail","Shake them before you stop"},{"Hand it over",keep.." to BuckMe"}}
        r.tell,r.why={if keep==o.dollars(b.pay) then "You keep all of the "..keep.."." else "You keep "..keep.." of the "..o.dollars(b.pay).."."},{}
        if row.loan then r.loan="The supplier takes "..o.dollars(row.loan.cost).." from the sale."
        else
            local free=runs.idle(w)[1]
            local t=runs.crewTerms(b)
            r.crewText=if free then o.name(free).." would earn you "..o.dollars(t.pay).." in about "..minutes(t.time)..", with a "..t.odds.."% chance of losing the load."
                else "Nobody is free to send. Hire a recruit under Crew."
            if free then r.tell[2]=o.name(free).." brings back "..o.dollars(t.pay).." in "..minutes(t.time).."."
            else r.tell[2]="Crew bring back about half." r.why[2]=if #(w.crew or {})==0 then "Hire someone in Crew first." else "Everyone is busy right now." end
        end
        if s.error then r.error=s.error end
        v.nav=if s.pane=="product" then "Product" elseif s.pane=="buyer" then "Buyer" elseif row.loan then nil else "Choose"
        v.across=s.pane=="act"
        v.back=if s.pane=="product" then "Close" elseif s.pane=="buyer" then "Products" else "Buyers"
        v.primary=if s.pane=="product" then "Choose buyer" elseif s.pane=="buyer" then "Choose" else r.buttons[s.act]
    end
    return M
end
