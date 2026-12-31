-- Walks a written scene. A scene is data only:
--   {id, first, nodes={name={say, lead, ask={{"your line", ...}}}}}
-- A choice may have:
--   to     the next node. Without it the talk ends.
--   need   what opens it, such as "lead:forger", "rep:5", "guard" or "not lead:x"
--   note, tone   words beside it, and "lead", "money" or "plain" for their color
--   lead   what you learn by asking
--   act    what happens in the campaign (see acts)
--   topic  a question about their gang, answered by the campaign
--   once   can only be asked once in this talk
local T={most=6}
local acts={leave=true,spare=true,bribe=true,finish=true,mercy=true,tell=true,warn=true,rob=true,favor=true,enemy=true,pay=true,lure=true,truce=true,trust=true,credit=true,pact=true,join=true}
local needs={lead=true,rep=true,guard=true,trait=true,known=true,owed=true,topic=true,money=true,mercy=true,pocket=true,tail=true}
local reasons={tail="You know the routine",lead="From a lead",guard="Your bodyguard is here",rep="They know your name",owed="They owe you",known="You two have met"}
local words={name=true,deal=true,fee=true,officer=true,tip=true,gang=true,price=true,pocket=true,place=true,odds=true,better=true}
local function conditions(need)
    local list,no={},false
    for word in (need or ""):gmatch("%S+") do
        if word=="not" then no=true
        else
            local kind,value=word:match("^(%a+):?(.*)$")
            table.insert(list,{kind=kind or word,value=value or "",no=no})
            no=false
        end
    end
    return list
end
local function fill(s,ctx) return (s:gsub("{(%a+)}",function(k) return ctx.fill[k] end)) end
local function items(t,ctx)
    local out={}
    for i,c in ipairs(t.scene.nodes[t.node].ask) do
        local open=not (c.once and t.asked[c]) and not (c.way and c.way==t.skip)
        local why
        for _,q in ipairs(conditions(c.need)) do
            if (ctx.has(q.kind,q.value)==true)==q.no then open=false break end
            if not q.no then why=why or reasons[q.kind] end
        end
        if open then
            local note,tone=c.note and fill(c.note,ctx),c.tone
            if not note and c.lead and not ctx.has("lead",c.lead) then note,tone="New lead","lead" end
            if not note and c.act=="tell" then note,tone="Goes on your map","lead" end
            if not note and why then note,tone=why,"lead" end
            if not note and c.act=="leave" and not c.to then note="Ends the talk" end
            table.insert(out,{fill(c[1],ctx),note=note,tone=tone or "plain",choice=c})
        end
    end
    return out
end
local function enter(t,ctx,name)
    t.node=name
    t.prompt=fill(t.scene.nodes[name].say,ctx)
    t.items=items(t,ctx)
    t.row=1
end
T.go=enter
function T.open(scene,ctx,node)
    local t={scene=scene,asked={},row=1}
    enter(t,ctx,node or scene.first)
    return t
end
-- Things around you can change while you read. Keep the highlighted line.
function T.refresh(t,ctx)
    local at=t.items[t.row] and t.items[t.row].choice
    t.items=items(t,ctx)
    t.row=math.clamp(t.row,1,math.max(1,#t.items))
    for i,x in ipairs(t.items) do if x.choice==at then t.row=i end end
end
-- apply(act, choice) does the deed first. If it can't, the talk stays put.
function T.choose(t,ctx,apply)
    local item=t.items[t.row]
    local c=item.choice
    local e={act=c.act,leads={},choice=c}
    if c.act and apply and apply(c.act,c)==false then
        e.refused=true
        T.refresh(t,ctx)
        return e
    end
    if c.lead then table.insert(e.leads,c.lead) end
    t.asked[c]=true
    t.said=item[1]
    if not c.to then e.over=true return e end
    enter(t,ctx,c.to)
    local node=t.scene.nodes[c.to]
    if node.lead then table.insert(e.leads,node.lead) end
    return e
end
-- For the tests: walk everything and list what is wrong.
function T.check(scene,book)
    local bad={}
    local function add(...) table.insert(bad,(scene.id or "?").." / "..string.format(...)) end
    local function check(s,where)
        for k in s:gmatch("{(%a*)}") do if not words[k] then add("%s: unknown word {%s}",where,k) end end
    end
    local nodes=scene.nodes
    if not nodes[scene.first] then add("no node %s",scene.first) return bad end
    local ends={}
    for name,node in pairs(nodes) do
        check(node.say,name)
        if node.lead and not book[node.lead] then add("%s: unknown lead %s",name,node.lead) end
        if #node.ask>T.most then add("%s: too many choices",name) end
        local always=false
        for _,c in ipairs(node.ask) do
            check(c[1],name) if c.note then check(c.note,name) end
            if c.to and not nodes[c.to] then add("%s: no node %s",name,c.to) end
            if not c.to then ends[name]=true end
            if c.act and not acts[c.act] then add("%s: unknown act %s",name,c.act) end
            if not c.to and not c.act then add("%s: ends without a reason",name) end
            if c.lead and not book[c.lead] then add("%s: unknown lead %s",name,c.lead) end
            for _,q in ipairs(conditions(c.need)) do
                if not needs[q.kind] then add("%s: unknown need %s",name,q.kind) end
                if q.kind=="lead" and not book[q.value] then add("%s: unknown lead %s",name,q.value) end
            end
            if not c.need and not c.once then always=true end
        end
        if not always then add("%s: can be empty",name) end
    end
    local seen,queue={},{scene.first}
    for _,k in ipairs(scene.starts or {}) do if nodes[k] then table.insert(queue,k) else add("no node %s",k) end end
    while #queue>0 do
        local k=table.remove(queue)
        if not seen[k] then
            seen[k]=true
            for _,c in ipairs(nodes[k].ask) do if c.to and nodes[c.to] then table.insert(queue,c.to) end end
        end
    end
    -- Without any condition met, an ending must still be within reach.
    repeat
        local more=false
        for name,node in pairs(nodes) do
            if not ends[name] then
                for _,c in ipairs(node.ask) do if c.to and ends[c.to] and not c.need then ends[name]=true more=true end end
            end
        end
    until not more
    for name in pairs(nodes) do
        if not seen[name] then add("%s: never reached",name) end
        if not ends[name] then add("%s: never ends",name) end
    end
    return bad
end
return T
