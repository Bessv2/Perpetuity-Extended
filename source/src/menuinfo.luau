-- The live line under every tab and the band across every page.
-- Reads the campaign, never changes it, apart from remembering the last story read.
local about={
    {"Contracts","John Dog sends work here. Read his letter, then take the job or pass."},
    {"Runs","Turn product into cash. Pick what to sell, pick a buyer, then drive it or send crew."},
    {"Crew","Hire people, give them a site to run and choose who rides with you."},
    {"Map","See who holds every site in Leonida, then plan your next move."},
    {"People","Everyone you have met, hurt or lost. Open someone to see what happened."},
    {"News","What Leonida is saying about you and the families."},
    {"Options","Make Extended play and look the way you want. Changes save by themselves."},
}
local function count(n,one,many) return n.." "..(if n==1 then one else many) end
return function(v,o)
    local w,rt=o.w,o.rt
    local rail={}
    local hired=o.hired(w)
    local j=w.job
    rail[1]=if w.transfer then {line="A payment needs a look",badge="1"}
        elseif j and j.active then {line="Job in progress"}
        elseif not o.enabled(w,"contracts") then {line="Switched off"}
        elseif j then {line="A job is waiting",badge="1"} else {line="John is looking for work"}
    if not o.enabled(w,"runs") then rail[2]={line="Switched off"}
    elseif w.runs and w.runs.active then rail[2]={line="Run in progress"}
    else
        for _,p in ipairs(o.product(w)) do
            if p.have and p.have>0 then rail[2]={line=p.name.." ready to sell"} break end
        end
        rail[2]=rail[2] or {line=if o.supplier(w,rt) then "John's supplier is in" else "Nothing to sell yet"}
    end
    rail[3]={line=hired.." of "..o.limit.." hired"}
    local held=0
    for _,b in ipairs(w.bases) do if b.owner==o.crew then held+=1 end end
    rail[4]=if w.war then {line="Turf war on now",badge=if w.t>=w.war.ends then "Live" else o.clock(w.war.ends-w.t),hot=true}
        elseif w.plan then {line="A raid is coming",badge=o.raidTime(w),hot=true}
        else {line="You hold "..count(held,"site","sites")}
    rail[5]={line=count(o.people,"person","people").." on record"}
    local read,new=w.newsRead or -1,0
    -- Only what the page lists. The survey that fills an empty page is not news.
    local latest=read
    for _,e in ipairs(o.stories(w)) do
        if not e.standing and (e.time or 0)>read then new+=1 latest=math.max(latest,e.time or 0) end
    end
    if v.tab==6 then
        if new>0 then w.newsRead=latest rt.dirtyAt=w.t end
        new=0
    end
    rail[6]=if new>0 then {line=count(new,"new story","new stories"),badge=tostring(new)} else {line="You are up to date"}
    local on,all=o.features(w)
    rail[7]=if rt.noSave then {line="Saving is paused",badge="!",hot=true} else {line=on.." of "..all.." features on"}
    v.rail=rail

    local head={title=about[v.tab][1],about=about[v.tab][2]}
    if v.tab==1 then head.number,head.unit=o.dollars(w.pending).." on its way","BuckMe pays "..o.payTime(w)
    elseif v.tab==2 and o.enabled(w,"runs") then
        local heat=o.heat(w)
        head.number,head.unit="Heat is "..heat,if heat=="low" then "Fewer ambushes on the road" else "Expect ambushes on the road"
    elseif v.tab==3 then head.number,head.unit=hired.." of "..o.limit,"people hired"
    elseif v.tab==4 then head.number,head.unit=count(held,"site","sites").." held","of "..o.sites.." in Leonida"
    elseif v.tab==5 then head.number,head.unit=tostring(o.people),if o.people==1 then "person on record" else "people on record"
    elseif v.tab==7 then
        if v.featureGroups then
            head.title,head.about="Gameplay","Choose which parts of Extended run in this campaign. Your progress stays when one is off."
            head.number,head.unit=on.." of "..all.." on","Saved with this campaign"
        elseif v.page then head.title,head.about=v.pageTitle,v.pageAbout
        elseif v.version then head.number,head.unit="Extended "..v.version,v.slot end
    end
    local e=v.conflict
    if e and v.tab==4 then head.number,head.unit=(if e.kind=="War" then "Turf war  " else "Raid tip  ")..e.time,e.place end
    v.head=head
end
