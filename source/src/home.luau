-- Home: what needs you now, most urgent first, and what you can do about it.
-- It only reads the campaign. Every button goes through the page or rule that owns it.
return function(o)
    local H={}
    local C,S=o.C,o.S
    local function label(i) return C.sites[i].label end
    local function open(name,about,tab,k,after) return {name=name,about=about,run=function(ui,w) o.go(tab,k,after and function() after(ui,w) end) end} end
    local function pick(site,action)
        return function(ui) ui.ops=table.find(o.operations,site) or ui.ops ui.siteAction=action end
    end
    function H.items(w)
        local list={}
        local function add(r) table.insert(list,r) end
        local function mine(i) return w.bases[i].owner==o.crew end
        local function see(site) return open("Open the site","Its leader, income and history.",4,if mine(site) then 1 else 2,pick(site,1)) end
        -- Guards before a raid, backup during one. The reason it can't be done shows on the button.
        local function defend(site)
            local q=S.tactics.offer(w,S,site)
            return {name=q.name,about=q.why or q.about,run=function(ui,c) S.tactics.pay(c,S,site,o.save) end}
        end
        if w.war then
            local e=w.war
            local own=mine(e.site)
            add({id="war",tab=4,hot=true,site=e.site,name=if own then "Your site is under attack" else "Turf war",line=label(e.site),
                time=if w.t>=e.ends then "Live" else o.clock(e.ends-w.t),
                text=if own then C.groups[e.attacker].label.." are trying to take "..label(e.site)..". Get there and help, or call backup."
                    else C.groups[e.attacker].label.." are fighting "..C.groups[w.bases[e.site].owner].label.." for "..label(e.site)..".",
                acts=if own then {defend(e.site),see(e.site)} else {see(e.site)}})
        elseif w.plan then
            local e=w.plan
            local own=mine(e.site)
            add({id="plan",tab=4,hot=own,site=e.site,name=if own then "They're coming for your site" else "A raid is planned",line=label(e.site),time=S.raidTime(w),
                text=C.groups[e.attacker].label.." plan to hit "..label(e.site)..(if own then ". Hire guards now and be there when it starts." else "."),
                acts=if own then {defend(e.site),see(e.site),open("Check the money","Reserves pay for raids and wages.",3,4)} else {see(e.site)}})
        end
        if S.guard and S.guard.active and S.guard.active() and S.guard.condition and S.guard.condition()=="down" then
            add({id="guard",tab=3,hot=true,name="Your bodyguard is down",line="They need first aid",text="Stand within 3.5 m of them, then give first aid from their page.",
                acts={open("Open their page","First aid is the first button there.",3,1)}})
        end
        local a=o.runsOn() and w.runs and w.runs.active
        if a then
            add({id="run",tab=2,route=true,name="You're on a run",line="To "..a.to,text=if a.stage=="collect" then "Collect the load from "..a.from..", then drive it to "..a.to.."." else "The load is in your car. Drive it to "..a.to.." and lose anyone who follows you.",
                acts={open("Open the run","See the steps or call it off.",2,2)}})
        end
        local j=w.job
        if j and S.live(w,j) and (j.active or o.enabled(w,"contracts")) then
            local place=if j.hunt then j.hunt.label else label(j.site)
            local who=S.displayName(j)
            if j.active then
                add({id="job",tab=1,job=j,name=who,line="Job in progress",text="You said yes to this one. Look around "..place..".",
                    acts={open("Open the job","John's letter and what it pays.",1,1)}})
            else
                add({id="job",tab=1,name=who,line="John has a job for you",time=o.dollars(j.fee or j.base or 0),text="John wants "..who.." stopped. Look around "..place..". There is no deadline.",
                    acts={{name="Take the job",about="Sets your GPS to the search area.",run=function(ui,c) o.accept(c) ui.home=nil end},open("Read his letter","Who it is and why.",1,1)}})
            end
        end
        for _,i in ipairs(o.operations) do
            local b=w.bases[i]
            if b.owner==o.crew and b.head.due and #list<6 then
                add({id="post"..i,tab=3,site=i,name="Nobody runs this site",line=label(i),text="Put someone in charge of "..label(i)..". A manager earns more and defends it better.",
                    acts={open("Choose a manager","Compare income and defense first.",4,1,pick(i,4))}})
            end
        end
        if o.runsOn() and not a then
            for n,p in ipairs(o.product(w)) do
                if p.cap and p.cap>0 and p.have>=p.cap*.75 and #list<6 then
                    add({id="store"..p.kind,tab=2,name=p.name.." is nearly full",line=p.have.." of "..p.cap.." "..p.unit,text="Once the store is full your sites stop making more. Sell some yourself, or send someone.",
                        acts={open("Choose a buyer","Farther away pays more.",2,1,function(ui) ui.runs={pane="buyer",buyer=1,act=1,sel=n} end)}})
                end
            end
        end
        local q,r=S.recruit.prospect(w)
        if q and r and S.crew.offer(w,r) and #S.crew.list(w)<S.crew.capacity(w) and #list<6 then
            add({id="prospect",tab=3,name="John knows someone",line=S.displayName(r).." might join you",text="John passed on a name. Prospects are always Rare, and they say yes more often than strangers do.",
                acts={open("See who it is","Their price and your odds.",3,2)}})
        end
        local held
        for _,i in ipairs(o.operations) do if mine(i) then held=i break end end
        if held and not w.hq and #list<6 then
            add({id="hq",tab=4,site=held,name="Choose a Home",line="You don't have one yet",text="Rivals can't raid your Home for at least a day, and managers there earn trust twice as fast.",
                acts={open("Pick one of your sites","Press "..o.accept0().." on a site, then Make this Home.",4,1)}})
        end
        H.urgent=#list
        if #list==0 then
            add({id="quiet",tab=8,name="Nothing needs you",line="All quiet for now",text=if held then "Your sites run themselves. Sell something, or go after a rival's site." else "Take a job from John, or pick a rival's site to take. Out in the street, some people will join you if you ask.",
                acts={open("See the rivals","Every site you could take.",4,2),open("Look for people","Who could join your crew.",3,2)}})
        end
        return list
    end
    local function state(ui,w)
        local h=ui.home
        if not h then h={at=1} ui.home=h end
        local list=H.items(w)
        -- Stay on the same item when something more urgent moves the list.
        local found
        for n,r in ipairs(list) do if r.id==h.id then found=n break end end
        if found then h.at=found else if h.id then h.act=nil end h.at=math.clamp(h.at,1,#list) end
        h.id=list[h.at].id
        if h.act then h.act=math.clamp(h.act,1,#list[h.at].acts) end
        return h,list
    end
    function H.current(ui,w) local h,list=state(ui,w) return list[h.at] end
    function H.back(ui)
        if ui.home and ui.home.act then ui.home.act=nil return true end
        return false
    end
    function H.input(ui,w,dx,dy,enter)
        local h,list=state(ui,w)
        local r=list[h.at]
        if h.act then
            if enter then r.acts[h.act].run(ui,w)
            elseif dx<0 then h.act=nil
            elseif dy~=0 then h.act=math.clamp(h.act+dy,1,#r.acts) end
        elseif enter or dx>0 then h.act=1
        elseif dy~=0 then h.at=math.clamp(h.at+dy,1,#list) h.id=list[h.at].id end
    end
    function H.view(v,ui,w)
        local h,list=state(ui,w)
        v.home={rows=list,at=h.at,act=h.act}
        local held=0
        for _,b in ipairs(w.bases) do if b.owner==o.crew then held+=1 end end
        v.home.facts={{o.dollars(w.pending),"on its way to BuckMe"},{tostring(held),if held==1 then "site is yours" else "sites are yours"},
            {#S.crew.list(w).." of "..S.crew.capacity(w),"people hired"},{o.dollars(math.floor(w.families[o.crew].funds)),"in crew reserves"}}
        v.back=if h.act then "Back" else "Close"
        v.nav=if h.act then "Choose" else "Move"
        v.primary=if h.act then list[h.at].acts[h.act].name else "Actions"
    end
    return H
end
