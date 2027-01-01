-- How the menu is laid out: the tabs, the sections in each and where they lead.
-- LB / RB change the tab, LT / RT the section. The D-pad never leaves the page.
return function(o)
    local N={order={8,1,4,3,2,5,7}}
    -- News keeps its own page number and shows as a section of Home.
    function N.main(tab) return if tab==6 then 8 else tab end
    local crew={2,1,3,5,4}
    local names={
        [8]={"Now","News"},[1]={"Current","Finished"},[4]={"Yours","Rivals","All sites","Gangs"},
        [3]={"People","Recruit","Sites","Money","Name"},[2]={"Products","On the road"},
        [5]={"All","Gangs","Civilians","Animals","Dead","Rivals","Leads"},
        [7]={"Gameplay","Screen","Jobs","Controls","Walkthroughs","Compatibility","About"},
    }
    local pages={"gameplay","screen","jobs","controls","tours","compat","about"}
    N.pages=pages
    function N.at(ui)
        local t=N.main(ui.tab)
        if t==8 then return if ui.tab==6 then 2 else 1 end
        if t==1 then return if ui.done then 2 else 1 end
        if t==4 then return ui.side or 3 end
        if t==3 then return ui.team and table.find(crew,ui.team.tab) or 1 end
        if t==2 then return if ui.road then 2 else 1 end
        if t==5 then return ui.filter or 1 end
        return if ui.features then 1 else table.find(pages,ui.page) or 1
    end
    function N.names(ui) return names[N.main(ui.tab)] end
    -- The open jobs come first in John's list, then the ones that are over.
    function N.jobs(ui,w)
        local all=o.mail.rows(w)
        local open=math.min(all,(if w.job and w.job.added then 1 else 0)+w.dogSent%2)
        if ui.done then return open+1,all end
        return 1,open
    end
    local function side(w,i)
        local owner=w.bases[i].owner
        return if owner==o.crew or owner=="Vacant" then 1 else 2
    end
    N.side=side
    -- Positions in the site list that belong to this section. Keeps the choice on one of them.
    function N.sites(ui,w)
        local list={}
        for k,i in ipairs(o.operations) do if (ui.side or 3)>=3 or side(w,i)==ui.side then table.insert(list,k) end end
        local at=table.find(list,ui.ops)
        if not at and #list>0 then
            at=1
            for n,k in ipairs(list) do if k<=ui.ops then at=n end end
            ui.ops=list[at]
        end
        return list,at
    end
    local function clearMap(ui)
        ui.siteAction=nil ui.timeline=nil ui.atlas=nil ui.fam=nil ui.team=nil ui.raidOrder=nil ui.branch=nil
        ui.treeFocus=nil ui.familySite=nil ui.routeWarning=nil ui.returnFam=nil
    end
    function N.set(ui,w,k)
        local t=N.main(ui.tab)
        ui.help=nil
        if t==8 then ui.tab=if k==2 then 6 else 8 ui.feed=1 ui.returnStory=nil ui.home=nil
        elseif t==1 then
            ui.done=k==2 ui.mail=N.jobs(ui,w) ui.scroll=nil ui.choice=0 ui.cancel=nil
            ui.pane=if ui.done then "list" else nil
        elseif t==4 then
            clearMap(ui)
            ui.side=k
            if k==4 then ui.atlas="owners" ui.owner=o.crew else N.sites(ui,w) end
        elseif t==3 then ui.naming=nil o.team(crew[k])
        elseif t==2 then ui.runs=nil ui.road=k==2
        elseif t==5 then
            ui.inspect=nil ui.pick=nil ui.findCol=nil ui.selectHit=nil
            if k~=ui.filter then
                ui.filterCursor=k
                local q=o.preview(ui)
                ui.filter,ui.person,ui.order,ui.family,ui.rank=q.filter,q.person,q.order,q.family,q.rank
                ui.filterCursor=nil ui.angle=.38
            end
        else
            o.leaveOptions(ui)
            ui.restartConfirm=nil ui.freshConfirm=nil ui.restartError=nil ui.freshError=nil ui.tourProblem=nil ui.legend=nil ui.featureError=nil
            ui.features=if k==1 then 1 else nil
            ui.page=if k==1 then nil else pages[k]
            ui.option=1
        end
    end
    function N.move(ui,w,delta)
        N.set(ui,w,(N.at(ui)-1+delta)%#N.names(ui)+1)
    end
    -- Every tab opens on the section that has something in it.
    function N.enter(ui,w)
        local k=1
        if ui.tab==6 then k=2
        elseif ui.tab==4 then
            local event=w.war or w.plan
            local held=false
            for _,i in ipairs(o.operations) do if side(w,i)==1 then held=true break end end
            k=if event then side(w,event.site) elseif held then 1 else 2
        elseif ui.tab==3 then k=N.at(ui)
        elseif ui.tab==2 then k=if w.runs and w.runs.active then 2 else 1
        elseif ui.tab==5 then ui.person=ui.person or 1 k=ui.filter or 1 end
        N.set(ui,w,k)
    end
    -- What X sets the GPS to: a site, the job, or the route of a run.
    function N.place(ui,w)
        if ui.help or ui.legend or ui.raidOrder or ui.naming then return end
        if ui.tab==8 then
            local r=o.home.current(ui,w)
            if r and (r.site or r.job or r.route) then return {site=r.site,job=r.job,route=r.route} end
        elseif ui.tab==1 then
            local j=w.job
            if j and j.active and ui.mail==1 and not ui.done and not (w.claim and w.claim.site==j.site) then return {job=j} end
        elseif ui.tab==4 then
            if ui.team then return end
            if ui.fam then return if ui.familySite and not ui.treeFocus then {site=ui.familySite} else nil end
            if ui.atlas or #N.sites(ui,w)==0 then return end
            return {site=o.operations[ui.ops]}
        elseif ui.tab==3 then
            local t=ui.team
            local r=t and t.rows and t.rows[t.at]
            if not t or t.posting or t.tab==1 or t.tab>3 then return end
            local site=t.manage or r and r.site
            if site and site>0 then return {site=site} end
        elseif ui.tab==2 and o.runsOn() then
            if ui.road then return if w.runs.active then {route=true} else nil end
            return if o.tip(ui) then {route=true} else nil
        end
    end
    local help={
        [8]={"Home","Everything that is waiting for you, most urgent first. Choose something on the left and press {A} to see what you can do about it. News is the next section."},
        [1]={"Jobs","The people John wants stopped. Current has the job he is offering or the one you took. Finished has his old letters and what each job paid. You can answer him on your phone too."},
        [4]={"Map","Every site in Leonida. Yours is what you hold, Rivals is what you can take. Press {A} on a site for its actions, such as ordering a raid or making it your Home. Gangs shows who is winning and who runs each one."},
        [3]={"Crew","People has everyone who works for you. Press {A} on someone to give them a site, buy them a weapon or take them along. Recruit has the people ready to join, Sites shows who runs what, and Money pays for raids, wages and upgrades for the whole crew."},
        [2]={"Runs","Pick what to sell, pick a buyer, then drive it there or send someone. On the road shows the load you are driving and the people out selling for you."},
        [5]={"People","Everyone you have met, hurt or lost. Press {A} on someone to look closer. Go up from the first person to sort or filter the list."},
        [7]={"Options","Each section is one group of settings. Press {A} to switch something or to change its value, then left and right to pick. Changes save by themselves."},
    }
    function N.help(ui,accept)
        local q=help[N.main(ui.tab)]
        return {title=q[1],text=(q[2]:gsub("{A}",accept)),tour=N.main(ui.tab)==2 and o.runsOn()}
    end
    return N
end
