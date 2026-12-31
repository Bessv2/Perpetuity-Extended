local M={}
local installed,extended="__PERPETUITY_VERSION__","__EXTENDED_VERSION__"

function M.load(w,padInput,C)
    local o=if type(w.options)=="table" then w.options else {}
    -- Upgrade the old label experiment once. Preserve an explicit Off and all later preferences.
    local prev=tonumber(o.names) or 2
    local names=if o.labelVersion==3 then prev elseif prev==1 then 1 elseif o.labelVersion==2 and prev>2 then 3 else 2
    local who=if o.labelVersion==3 then tonumber(o.who) or 1 elseif o.labelVersion~=2 then 1 elseif prev==3 then 4 elseif prev==4 then 3 else 1
    w.options={sites=o.sites~=false,names=math.clamp(math.floor(names),1,3),who=math.clamp(math.floor(who),1,4),labelVersion=3,alerts=o.alerts~=false,receipts=o.receipts~=false}
    w.options.opacity=math.clamp(math.floor((tonumber(o.opacity) or 100)/10+.5)*10,20,100)
    w.options.nameRange=C.nameRanges[table.find(C.nameRanges,o.nameRange) or 1]
    w.options.nameSize=C.nameSizes[table.find(C.nameSizes,o.nameSize) or 3]
    w.options.nameHeight=C.nameHeights[table.find(C.nameHeights,o.nameHeight) or 3]
    w.options.discovered=o.discovered==true
    w.options.searchTips=o.searchTips~=false
    w.options.easy=o.easy==true
    w.options.messages=if o.messages=="top" or o.messages=="phone" then o.messages else "right"
    w.options.texts=o.texts~=false
    w.options.chat=if o.chat=="useful" or o.chat=="jobs" then o.chat else "all"
    w.options.route=o.route~=false
    w.options.summary=o.summary~=false
    w.options.diagnostics=o.diagnostics==true
    w.options.sounds=o.sounds~=false
    w.options.light=o.light==true
    w.options.quick=o.quick==true
    w.options.gamePrompt=o.gamePrompt==true
    -- Anything missing here is forgotten on the next load.
    for _,k in ipairs({"motion","talkFocus","talkCamera","routines","watchers","wages","addedJobs","recruit"}) do w.options[k]=o[k]~=false end
    local key,mark=o.menuKey,nil
    if padInput.choose then key,mark=padInput.choose(o) end
    if padInput.bindPad then w.options.menuPad=padInput.bindPad(o.menuPad) end
    w.options.menuKey,w.options.keyMark=padInput.bind(key),mark
end
-- Options is a list of short pages. A row has an id, never a number, so adding
-- one cannot make another do the wrong thing.
local function on(b) return if b then "On" else "Off" end
local function cycle(list,value,by) return list[((table.find(list,value) or 1)-1+by)%#list+1] end
local function find(rows,id) for _,r in ipairs(rows) do if r.id==id then return r end end end
local pages={}
local spots={"right","top","phone"}
local places={right="Right side",top="Top center",phone="Phone notification"}
local topics={"all","useful","jobs"}
local topicNames={all="Everything",useful="Jobs and tips",jobs="Jobs only"}
local index={
    {id="gameplay",name="Gameplay",about="Choose Contracts only or switch features on and off for this campaign."},
    {id="screen",name="Look and screen",about="Pick a theme, arrange what stays on screen and set up floating names."},
    {id="jobs",name="Jobs and alerts",about="Choose how John's jobs guide you and which alerts and sounds you get."},
    {id="controls",name="Controls",about="Choose the key and the controller buttons that open this menu."},
    {id="tours",name="Walkthroughs",about="Watch short tours of the jobs, the menu, territory and your crew, as often as you like."},
    {id="compat",name="Compatibility",about="Check VISE, its limits and the other mods that are running."},
    {id="about",name="About and restart",about="See your version and campaign, or restart the mod without leaving GTA."},
}
M.index=index
-- The line under each setting. The right side of the page has the whole story.
M.brief={
    theme="The colors of the menu and the screen.",accent="The color that marks what you have selected.",
    arrange="Move, resize, fade or hide what stays on screen.",messages="Where the mod's own messages show up.",
    light="Do less work each second.",motion="Pages fade and slide instead of snapping.",names="Names above people's heads.",who="Whose names you see.",
    opacity="How solid the names look.",nameRange="How close someone has to be.",nameSize="How big the names are.",
    nameHeight="How far above the head they sit.",sites="Gang sites on GTA's map.",legend="What every crest and marker means.",
    searchTips="Your next step, on screen and in Contracts.",route="Sets the way as soon as you say yes.",
    summary="What you earned, and which bonus you missed.",easy="Marks the search area, then the target.",
    texts="Get and answer jobs on GTA's phone.",chat="Jobs, tips, or whatever is on his mind.",gamePrompt="Adds GTA's own Talk button beside people.",addedJobs="Jobs that other mods bring along.",
    quick="More raids, jobs, encounters and messages.",
    routines="Targets move around, and guards warn you first.",watchers="Shows who can see you.",
    recruit="Keep holding aim on a stranger to ask.",
    talkFocus="Hold aim on someone, without a weapon, to talk.",talkCamera="Looks over your shoulder while you talk.",
    alerts="Jobs, disputes and takeovers.",receipts="Every BuckMe deposit as it arrives.",sounds="Short sounds for the menu, conversations and big news.",
    diagnostics="Extra numbers for tracking down a problem.",discovered="Which places John can send you to.",
    menuKey="Opens and closes this menu.",menuPad="The buttons that open this menu.",
    offers="Offer each tour once, when it's useful.",version="What you are running.",shared="One campaign for all your story saves.",wages="Whether hired crew cost money.",campaign="This story save's own campaign.",
    restart="Start the mod again without leaving GTA.",fresh="Begin again in this story.",
}
-- The first page has two cards to a row. Nil means the move leaves the page.
function M.step(n,i,dx,dy)
    local column=(i-1)%2
    if dx<0 then return if column==0 then nil else i-1 end
    if dx>0 then return if column==0 and i<n then i+1 else i end
    if dy<0 then return if i<=2 then nil else i-2 end
    if dy>0 then return if i+2<=n then i+2 elseif math.ceil(i/2)<math.ceil(n/2) then n else i end
    return i
end
-- choose: pick a value, then apply it. open: go somewhere. toggle: flip it now.
function pages.screen(c)
    local o,a=c.o,c.x.arrange
    local rows={
        {id="theme",kind="choose",name="Theme",value=if c.draft then c.draft.theme else a.theme,about="Change the colors of the menu and everything on screen. Original is Perpetuity's own look. The choice applies to every campaign."},
        {id="accent",kind="choose",name="Accent color",value=if c.draft then c.draft.accent else a.accent,about="Change the highlight color. Theme uses the one that belongs to the theme you picked."},
        {id="arrange",kind="open",name="Arrange your screen",value="Open",about="Move, resize, fade or hide each item the mod keeps on screen. One layout is shared by all campaigns."},
        {id="messages",kind="choose",name="Where messages appear",value=places[o.messages] or places.right,about=if a.moved("notices") then "You moved messages in Arrange your screen, and they stay there. Pick a place here to move them back."
            else "Right side and Top center both stay clear of GTA's button prompts, texts and calls. Phone notification uses GTA's own phone alerts instead."},
        {id="motion",kind="toggle",name="Menu motion",value=on(o.motion~=false),about="Pages fade and slide, and the highlight glides from row to row. Turn it off to have everything change at once."},
        {id="light",kind="toggle",name="Lighter updates",value=on(o.light),about="Check people and places five times a second instead of ten. Try it if your frame rate drops. Alerts and enemies react slightly later."},
        {id="names",kind="choose",name="Floating names",value=({"Off","During Focus","Constant"})[o.names],about="Hold binoculars, a camera or a rifle scope steady to record a person in People. Their name stays visible within your normal range. Off hides labels and stops new sightings."},
        {id="who",kind="choose",name="Show names for",value=({"Everyone nearby","Gang members","Nearby leaders","Contract targets"})[o.who],about="Choose whose names you see. Gang members includes your crew. Everyone nearby also includes civilians and animals you interact with."},
        {id="opacity",kind="choose",name="Name opacity",value=o.opacity.."%",about="Adjust names, roles and disposition together. Lower values make the text more transparent."},
        {id="nameRange",kind="choose",name="Name distance",value=o.nameRange.." m",about="Applies without a lens. Binoculars, cameras and rifle scopes start at 150 m and reach 300 m as you zoom in. Both need a clear view."},
        {id="nameSize",kind="choose",name="Name size",value=o.nameSize.."%",about="Resize floating names and details, including through a lens. The default is 90%. Choose 100% for the original size."},
        {id="nameHeight",kind="choose",name="Name height",value=if o.nameHeight==0 then "0" else string.format("%+d",o.nameHeight),about="Raise or lower the whole label above each head. Positive values move it up. Zero restores the usual position."},
        {id="sites",kind="toggle",name="Operation icons",value=if o.sites then "All locations" else "Tracked only",about="Tracked sites and disputes always stay on the game map."},
        {id="legend",kind="open",name="Map Key",value="Open",about="See which gang owns each crest and how to recognize raids, encounters and contract markers."},
    }
    if Features.on(c.w,"only") then find(rows,"who").about="Contracts only limits labels to targets. Turn it off in Gameplay to use this selection." end
    if not Features.on(c.w,"sites") then find(rows,"sites").about="Operations are paused. Your choice takes effect when you turn them back on in Gameplay." end
    return rows
end
function pages.jobs(c)
    local o,S,w,cfg=c.o,c.S,c.w,c.cfg
    local rows={
        {id="searchTips",kind="toggle",name="Job guidance",value=on(o.searchTips~=false),about="Show what to do next in Contracts and on screen, with a reminder when you enter a contract area."},
        {id="route",kind="toggle",name="GPS when you take a job",value=on(o.route~=false),about="Set the route as soon as you accept a contract, and again after you die during one."},
        {id="summary",kind="toggle",name="Job summary",value=on(o.summary~=false),about="After a job, show what you earned and why you missed a bonus."},
        {id="easy",kind="toggle",name="Easy contract mode",value=on(o.easy),about="Show the crosshair as soon as you accept a contract. It points to the search area from a distance and follows the target once they appear."},
        {id="texts",kind="toggle",name=cfg.broker.."'s texts and app",value=on(o.texts~=false),about="Get jobs from "..cfg.broker.." in GTA's Messages app, or open his own app on your phone. You can play every job from there. Ask \"What now?\" for your step and directions. Jobs always stay in Contracts too."},
        {id="chat",kind="choose",name="What John writes about",value=topicNames[o.chat] or topicNames.all,about="Everything: jobs, gang news, payday and whatever is on his mind. Jobs and tips leaves out the small talk. With Jobs only he sends jobs, reminders and what follows from them. You can always write to him between jobs."},
        {id="addedJobs",kind="toggle",name="Jobs from other mods",value=on(o.addedJobs~=false),about="Let other installed mods bring jobs for "..cfg.broker.." to pass on. They take turns with his letters, and never use one up. Compatibility lists who brings them."},
        {id="gamePrompt",kind="toggle",name="GTA's Talk button",value=on(o.gamePrompt==true),about="Add GTA's own button prompt beside people who have something to say. Off shows a small hint that says what to hold."},
        {id="routines",kind="toggle",name="Target routines",value=on(o.routines~=false),about="Targets sit, take calls and move between a few spots. Their guards look, step in and warn you before a fight. Off: they stay near one spot."},
        {id="watchers",kind="toggle",name="Detection markers",value=on(o.watchers~=false),about="An eye appears over anyone who can see you: white when they see you, yellow when they get suspicious, red just before they act. If they are off screen, an arrow points at them."},
        {id="talkFocus",kind="toggle",name="Hold to talk",value=on(o.talkFocus~=false),about="Hold L2 / LT, or the right mouse button, on someone who has something to say. Let go to walk away. A drawn weapon still aims, unless they are down."},
        {id="recruit",kind="toggle",name="Ask people to join",value=on(o.recruit~=false),about="Without a weapon, keep holding L2 / LT or the right mouse button on anyone in the street for about a second. You can ask them to join your crew. Your reputation sets the odds. Off leaves that hold to GTA."},
        {id="talkCamera",kind="toggle",name="Conversation camera",value=on(o.talkCamera~=false),about="Look over your shoulder while you talk. Off keeps the camera where you left it."},
        {id="wages",kind="toggle",name="Crew wages",value=on(o.wages~=false),about="Hired crew cost a signing fee and wages, paid from what your operations earn. Off: everyone works for free. Your own money is never used."},
        {id="alerts",kind="toggle",name="Brief alerts",value=on(o.alerts),about="Show jobs, disputes and takeovers. At hostile sites, see whether the place can be taken and who is still in the way."},
        {id="receipts",kind="toggle",name="Last credit",value=on(o.receipts),about="Show each BuckMe deposit when it arrives, and the latest one in the corner of Contracts."},
        {id="sounds",kind="toggle",name="Menu and event sounds",value=on(o.sounds~=false),about="Play a short sound when you open the menu, receive a contract or hear major news."},
        {id="diagnostics",kind="toggle",name="Site diagnostics",value=on(o.diagnostics),about="Show nearby ownership, GTA objectives, regrouping and guard counts. Leave it off unless you are looking for a problem."},
    }
    if not cfg.hunts then
        local seen=0
        for _,i in ipairs(c.x.operations) do if S.discovered(w,i) then seen+=1 end end
        rows[1]={id="discovered",kind="toggle",name="Contract sites",value=if o.discovered then "Discovered only" else "All "..#c.x.operations,about=seen.." of "..#c.x.operations.." discovered. Visit a site in free roam and let its local gang appear. Existing offers and jobs stay open."}
    end
    table.insert(rows,1,{id="quick",kind="toggle",name="Quick mode",value=on(o.quick),about="Off is the calm pace: raids, street encounters, jobs and "..cfg.broker.."'s texts leave you more time, and minor gang news stays in News. On brings everything back at the faster pace. You can switch at any time."})
    if not Features.on(w,"sites") then find(rows,"diagnostics").about="Operations are paused. Your choice takes effect when you turn them back on in Gameplay." end
    return rows
end
function pages.controls(c)
    return {
        {id="menuKey",kind="choose",name="Menu hotkey",value=c.o.menuKey,about="Choose the key that opens and closes the menu in this campaign. To set it before you start the game, use the setup file."},
        {id="menuPad",kind="choose",name="Controller shortcut",value=c.pad.padLabel(c.o.menuPad),about="Choose the buttons that open the menu in this campaign. Driver's HUD uses D-pad Down. Off leaves only the menu hotkey."},
    }
end
function pages.tours(c)
    local rows={}
    for i,t in ipairs(c.x.tours.list) do
        rows[i]={id=t.id,kind="tour",name=t.name,value=if c.x.tours.done(t.id) then "Watched" else "New",
            about=(if c.ui.tourProblem then c.ui.tourProblem.." " else "")..#t.shots.." steps. "..t.offer}
    end
    table.insert(rows,{id="offers",kind="offers",name="Offer walkthroughs",value=on(c.x.tours.offering()),about="Offer each one once, when it first becomes useful. Press H or D-pad Left while an offer is on screen to start it, or ignore it."})
    return rows
end
function pages.compat(c)
    local rows={}
    for i,r in ipairs(c.x.checks()) do rows[i]={id=r.id,kind="info",name=r.name,value=r.value,about=r.about,good=r.good} end
    return rows
end
function pages.about(c)
    local ui=c.ui
    return {
        {id="version",kind="info",name="Version",value=extended,about="Perpetuity Extended "..extended.." is built on Perpetuity "..installed.." by wShimp under the MIT license."},
        {id="campaign",kind="info",name="Playing",value=c.x.campaign,about="Each story save remembers its own campaign. Copies of a save share one."},
        {id="shared",kind="toggle",name="Use for every save",value=on(c.x.shared and c.x.shared()),about="Play this same campaign from every story save. Each save keeps its own as well, and gets it back when you turn this off. Takes effect the next time you load a save."},
        {id="fresh",kind="fresh",name="Start a new campaign",value=if ui.freshConfirm then "Confirm" else "",danger=true,
            about=ui.freshError or (if ui.freshConfirm then "Start over in this story? The campaign you play now is saved and stays with the saves you made before. Go back to cancel."
                else "Begin again with nothing, in the story you have loaded. Use this after choosing New Game in the pause menu, which otherwise keeps your old campaign. Save the game afterwards.")},
        {id="restart",kind="restart",name="Restart mod",value=if ui.restartConfirm then "Confirm restart" else "",danger=true,
            about=ui.restartError or (if ui.restartConfirm then "Restart now? Your campaign will be saved. Nearby characters may return in new positions. Go back to cancel."
                else "Save and restart Extended without leaving GTA. Contracts, territory and earnings carry over. Nearby encounters can restart.")},
    }
end
M.pages=pages
local function build(ui,w,S,cfg,padInput,x)
    local rows
    if ui.page and pages[ui.page] then
        rows=pages[ui.page]({ui=ui,w=w,S=S,cfg=cfg,o=ui.setting or w.options,pad=padInput,x=x,draft=ui.lookDraft})
    else
        rows={}
        for i,r in ipairs(index) do rows[i]={id=r.id,kind="open",name=r.name,value="Open",about=r.about} end
        local o=w.options
        local seen,bad=0,0
        for _,t in ipairs(x.tours.list) do if x.tours.done(t.id) then seen+=1 end end
        for _,r in ipairs(x.checks()) do if r.good==false then bad+=1 end end
        local live,all=Features.count(w)
        for id,s in pairs({gameplay=live.." of "..all.." features on",screen=x.arrange.theme.." theme",
            jobs=if o.texts~=false then cfg.broker.." texts you" else "Texts are off",controls=tostring(padInput.keyName),
            tours=seen.." of "..#x.tours.list.." watched",compat=if bad==0 then "Nothing to fix" elseif bad==1 then "1 thing to check" else bad.." things to check",
            about="Version "..extended}) do find(rows,id).now=s end
        find(rows,"compat").warn=bad>0
    end
    -- Older callers read a row as name, value, description.
    for _,r in ipairs(rows) do
        r[1],r[2],r[3]=r.name,r.value,r.about
        r.short=M.brief[r.id] or r.about:match("^.-%.") or r.about
    end
    return rows
end
function M.title(page)
    for _,r in ipairs(index) do if r.id==page then return r.name end end
    return "Options"
end
function M.view(v,w,S,cfg,ui,padInput,x)
    v.arrange=x.arrange
    if ui.features then Features.view(v,ui,w) return end
    local rows=build(ui,w,S,cfg,padInput,x)
    v.settings=rows
    v.page,v.pageTitle=ui.page,M.title(ui.page)
    for _,r in ipairs(index) do if r.id==ui.page then v.pageAbout=r.about end end
    v.cards=not ui.page
    v.editing=ui.setting~=nil or ui.lookDraft~=nil
    v.title="Options" v.slot=x.campaign v.version=extended
    v.hotkeys,v.activeKey=padInput.hotkeys,padInput.keyName
    v.pads,v.activePad={},padInput.padLabel()
    for i,name in ipairs(cfg.menuPads) do v.pads[i]=padInput.padLabel(name) end
    ui.option=math.clamp(ui.option,1,#rows)
    v.selected=ui.option
    local r=rows[ui.option]
    v.nav=if ui.page then "Setting" else "Page"
    v.primary=if r.kind=="fresh" then (if ui.freshConfirm then "Confirm" else "Start over") elseif r.kind=="restart" then (if ui.restartConfirm then "Confirm" else "Restart") elseif r.kind=="open" then "Open"
        elseif r.kind=="choose" then "Choose" elseif r.kind=="toggle" or r.kind=="offers" then (if r.value=="On" then "Turn off" elseif r.value=="Off" then "Turn on" else "Change") elseif r.kind=="tour" then "Start" else nil
    if ui.page then v.back="Options" end
    if v.editing then v.nav="Value" v.primary="Apply" v.back="Cancel" end
    if ui.restartConfirm or ui.freshConfirm then v.back="Cancel" end
    v.lookProblem=ui.lookProblem
end
local shared={theme="themes",accent="accents"}
-- True when Back was used here instead of closing the menu.
function M.back(ui,x)
    if ui.lookDraft then
        ui.lookDraft=nil
        x.theme.apply(x.arrange.theme,x.arrange.accent)
    elseif ui.setting then ui.setting=nil
    elseif ui.restartConfirm or ui.freshConfirm then ui.restartConfirm=nil ui.freshConfirm=nil
    elseif ui.page and not ui.tabs then ui.option=ui.pageRow or 1 ui.page=nil ui.restartError=nil ui.freshError=nil
    else return false end
    ui.lookProblem=nil
    return true
end
function M.apply(ui,w,S,cfg,map,save,padInput,rt,x)
    local r=build(ui,w,S,cfg,padInput,x)[ui.option]
    local o=w.options
    local id=r and r.id
    if not id then return end
    if shared[id] then
        if not ui.lookDraft then ui.lookDraft={theme=x.arrange.theme,accent=x.arrange.accent} return end
        if x.arrange.look(ui.lookDraft.theme,ui.lookDraft.accent) then ui.lookDraft=nil ui.lookProblem=nil
        else ui.lookProblem="Could not save the look. Try again." end
        return
    end
    if r.kind=="choose" then
        if not ui.setting then ui.setting=table.clone(o) return end
        w.options=ui.setting
        if id=="menuKey" or id=="menuPad" then
            if not save() then w.options=o return end
            padInput.bindPad(w.options.menuPad)
            padInput.bind(w.options.menuKey,rt.notices)
            ui.setting=nil
            return
        end
        ui.setting=nil
        if id=="messages" then x.arrange.release("notices") end
    elseif id=="sites" then o.sites=not o.sites map.resetSites(w.job and w.job.active and w.job.site)
    elseif id=="shared" then x.share() return
    elseif id=="discovered" then S.filterOffers(w,not o.discovered)
    elseif r.kind=="toggle" then
        -- Most of these start on, so a missing value means on.
        o[id]=if id=="easy" or id=="diagnostics" or id=="light" or id=="quick" then o[id]~=true else o[id]==false
        if id=="alerts" then rt.notices=nil end
        if id=="quick" then S.retime(w) end
    else return end
    save()
end
function M.input(ui,w,S,cfg,dy,dx,enter,padInput,C,action,x)
    if dy~=0 then ui.restartConfirm=nil ui.restartError=nil ui.freshConfirm=nil ui.freshError=nil ui.tourProblem=nil end
    local rows=build(ui,w,S,cfg,padInput,x)
    local r=rows[math.clamp(ui.option,1,#rows)]
    if ui.lookDraft then
        if enter then action(true)
        elseif dx~=0 then
            local d=ui.lookDraft
            d[r.id]=cycle(x.theme[shared[r.id]],d[r.id],dx)
            x.theme.apply(d.theme,d.accent)
        end
    elseif ui.setting then
        local t=ui.setting
        if enter then action(true)
        elseif dx~=0 then
            if r.id=="names" then t.names=(t.names-1+dx)%3+1
            elseif r.id=="messages" then t.messages=cycle(spots,t.messages,dx)
            elseif r.id=="chat" then t.chat=cycle(topics,t.chat or "all",dx)
            elseif r.id=="who" then t.who=(t.who-1+dx)%4+1
            elseif r.id=="opacity" then t.opacity=20+(t.opacity-20+dx*10)%90
            elseif r.id=="menuKey" then t.menuKey=cycle(padInput.hotkeys,t.menuKey,dx)
            elseif r.id=="menuPad" then t.menuPad=cycle(padInput.pads,t.menuPad,dx)
            else t[r.id]=cycle(C[r.id.."s"],t[r.id],dx) end
        end
    elseif not ui.page and (dx~=0 or dy~=0) then
        local to=M.step(#rows,ui.option,dx,dy)
        if to then ui.option=to else ui.tabs=true padInput.gate() end
    elseif dy<0 and ui.option==1 or dx<0 then ui.tabs=true padInput.gate()
    elseif dy~=0 then ui.option=math.clamp(ui.option+dy,1,#rows)
    elseif not enter then return
    elseif not ui.page then
        if r.id=="gameplay" then ui.features=1 else ui.pageRow=ui.option ui.page=r.id ui.option=1 end
        padInput.gate()
    elseif r.id=="arrange" then x.arrange.open() padInput.gate()
    elseif r.id=="legend" then ui.legend=true padInput.gate()
    elseif r.kind=="offers" then x.tours.offers(not x.tours.offering())
    elseif r.kind=="tour" then
        local ok,why=x.play(r.id)
        ui.tourProblem=if ok then nil else why
        padInput.gate()
    elseif r.kind=="fresh" then
        ui.freshError=nil
        if ui.freshConfirm then ui.freshConfirm=nil ui.freshError=x.fresh()
        else ui.freshConfirm=true end
    elseif r.kind=="restart" then
        ui.restartError=nil
        if ui.restartConfirm then ui.restartConfirm=nil ui.restart=true
        else ui.restartConfirm=true end
    elseif r.kind~="info" then action(true) end
end
return M
