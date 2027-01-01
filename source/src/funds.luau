local Theme=Theme or require("./theme")
-- Move posted earnings between two ledgers in the same campaign save.
-- The normal BuckMe settlement is the only path to the story bank.
local M={}
local presets={25,50,100,250,500,1000,2500,5000,10000,25000,50000,100000,250000,500000}
local function money(n)
    local digits=tostring(math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return (if n<0 then "-$" else "$")..digits
end
local function limits(w,S,C,rt)
    local f=w.families[C.player]
    if rt.noSave then return 0,0,"Transfers paused until the campaign can save." end
    if w.transfer then return 0,0,"Wait for the current BuckMe payment to clear." end
    local available=w.pending
    for _,c in ipairs(w.johnCredits or {}) do available-=c.amount end
    return math.max(0,math.floor(math.min(available,S.bank.limit(w)-f.funds))),math.floor(f.funds)
end
local function quote(w,S,C,rt,add)
    local incoming,outgoing,why=limits(w,S,C,rt)
    if why then return 0,why end
    if add then
        if outgoing>=S.bank.limit(w) then return 0,if S.bank.limit(w)<1000000 then "Crew reserves are full. Raise the limit in Options > Jobs." else "Crew reserves are full." end
        if incoming<1 then return 0,"Earn money from a contract or operation before adding funds." end
        return incoming
    end
    if outgoing<1 then return 0,"There is no money in crew reserves." end
    return outgoing
end
function M.back(t)
    local q=t.funds
    if t.upgrade then t.upgrade=nil return true end
    if not q then return false end
    if q.confirm then q.confirm=nil else t.funds=nil end
    return true
end
local function receipt(t,w,msg,ok)
    t.funds=nil
    t.cashReceipt={text=msg,ok=ok,untilTime=w.t+7}
end
function M.input(t,w,S,C,rt,dy,enter,save)
    if not enter and dy==0 then return end
    t.cashReceipt=nil
    local q=t.funds
    if not q then
        t.at=math.clamp(t.at+dy,1,2+#S.upgrades.tracks)
        if dy~=0 then t.upgrade=nil end
        if not enter then return end
        if t.at>2 then
            local u=S.upgrades.quote(w,t.at-2)
            local held=t.upgrade
            t.upgrade=nil
            if u.why then return end
            if rt.noSave then receipt(t,w,"Upgrades paused until the campaign can save.",false) return end
            -- Payday or a raid can move the balance between the two presses.
            if not held or held.level~=u.level or held.balance~=u.balance then t.upgrade={level=u.level,balance=u.balance} return end
            local ok,text=S.upgrades.buy(w,S,u.n,save)
            receipt(t,w,text,ok)
            return
        end
        local add=t.at==1
        local limit,why=quote(w,S,C,rt,add)
        if why then return end
        local amounts={}
        for _,n in ipairs(presets) do
            if n>=limit then break end
            table.insert(amounts,n)
        end
        table.insert(amounts,limit)
        t.funds={add=add,amounts=amounts,index=math.min(3,#amounts)}
        return
    end
    if dy~=0 then
        q.confirm=nil
        q.index=math.clamp(q.index+dy,1,#q.amounts)
        return
    end
    local amount=q.amounts[q.index]
    local limit,why=quote(w,S,C,rt,q.add)
    if why or not amount or amount<=0 or amount>limit or amount%1~=0 or (t.at==1)~=q.add then
        receipt(t,w,why or "The balance changed. Choose a new amount.",false)
        return
    end
    local f=w.families[C.player]
    if not q.confirm then
        q.confirm={amount=amount,balance=f.funds,pending=w.pending}
        return
    end
    -- A payday, payroll or raid can change either balance while this menu is open.
    local approved=q.confirm
    if approved.amount~=amount or approved.balance~=f.funds or approved.pending~=w.pending then
        receipt(t,w,"The balance changed. Review the new totals.",false)
        return
    end
    local delta=if q.add then amount else -amount
    local change,reason=f.change,f.reason
    S.bank.post(f,delta,if q.add then "Added from BuckMe" else "Moved to BuckMe",S.bank.limit(w))
    w.pending-=delta
    if not save(true) then
        w.pending=approved.pending
        f.funds,f.change,f.reason=approved.balance,change,reason
        receipt(t,w,"Could not save. No money moved.",false)
        return
    end
    receipt(t,w,money(amount)..(if q.add then " added to crew reserves." else " added to your next BuckMe payout."),true)
end

function M.view(v,t,w,S,C,rt)
    local a=v.team
    local pick=t
    local q=pick.funds
    local f=w.families[C.player]
    local incoming,outgoing=limits(w,S,C,rt)
    local add=pick.at==1
    if q then add=q.add end
    local limit,why=quote(w,S,C,rt,add)
    local amount=q and q.amounts[q.index]
    local msg=pick.cashReceipt
    if msg and w.t>=msg.untilTime then msg=nil end
    if amount and amount>limit and not why then why="The balance changed. Choose a smaller amount." end
    local cash={
        incoming=incoming,outgoing=outgoing,cap=S.bank.limit(w),pending=w.pending,reserves=f.funds,
        reason=f.reason,change=f.change,pay=if rt.noClock then "Waiting for clock" else S.payTime(w),
        add=add,picking=q~=nil,confirm=q and q.confirm~=nil,amounts=q and q.amounts,index=q and q.index,
        delta=if amount and not why then (if add then amount else -amount) else 0,
        message=if msg then msg.text else why,success=msg and msg.ok,limit=limit
    }
    a.cash=cash
    cash.ups={}
    for n in ipairs(S.upgrades.tracks) do cash.ups[n]=S.upgrades.quote(w,n) end
    if pick.at>2 and not q then
        local u=cash.ups[pick.at-2]
        cash.up=u
        cash.add=nil
        u.sure=pick.upgrade~=nil
        u.text=u.item and S.upgrades.effect(u.n,u.item)
        u.has=u.level>0 and S.upgrades.effect(u.n,u.track[u.level]) or nil
        cash.message=if msg then msg.text else nil
        if u.sure then v.back="Cancel" end
        v.primary=if u.why then nil elseif u.sure then "Buy" else "Review"
        return
    end
    if q then v.back=if q.confirm then "Amount" else "Cancel" end
    v.primary=if why then nil elseif cash.confirm then "Confirm" elseif q then "Review" else "Choose amount"
end

local main,onMain,tile,fill,amber=Theme.colors.main,Theme.colors.onMain,Theme.colors.tile,Theme.colors.ink,Theme.colors.gold
function M.draw(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs)
    local c=a.cash
    local small,bold=face(20),face(22,true)
    local focused=true
    label("Transfer",60,219,350,muted,small)
    label("Available",424,219,202,muted,small,1)
    local function action(y,add,title,detail,amount)
        local active=c.add==add
        local focus=active and focused and not c.picking
        local color=if focus then onMain elseif add then mint else pink
        rect(40,y,610,88,if focus then main elseif active then tile else fill,15)
        dot(82,y+44,20,color)
        local sign=if focus then main else night
        line(73,y+44,91,y+44,sign,3)
        if add then line(82,y+35,82,y+53,sign,3) end
        label(title,122,y+13,346,if focus then onMain else white,face(24,true))
        label(detail,122,y+48,350,if focus then onMain else lilac,small)
        label(money(amount),472,y+30,154,color,bold,1)
    end
    action(259,true,"Add to reserves","From pending BuckMe earnings",c.incoming)
    action(357,false,"Withdraw","To your next BuckMe payout",c.outgoing)
    if c.picking then
        label(if c.confirm then "Selected amount" else "Amount",60,476,362,muted,small)
        label(c.index.." / "..#c.amounts,442,476,183,muted,small,1)
        local first=math.clamp(c.index-2,1,math.max(1,#c.amounts-4))
        for i=first,math.min(first+4,#c.amounts) do
            local y=514+(i-first)*49
            local selected=i==c.index
            if selected then rect(40,y,610,46,if c.confirm then tile else main,12) end
            local ink=if selected and not c.confirm then onMain elseif selected then white else lilac
            label(money(c.amounts[i]),64,y+10,352,ink,bold)
            if c.amounts[i]==c.limit then label("Max",464,y+11,160,if selected then ink else muted,small,1) end
        end
        rail(663,514,242,5,first,#c.amounts)
    else
        label("Upgrades for the whole crew",60,464,557,muted,small)
        for n,u in ipairs(c.ups) do
            local y=497+(n-1)*72
            local on=c.up==u
            rect(40,y,610,64,if on then main else fill,15)
            label(u.track.name,64,y+18,210,if on then onMain else white,bold)
            label(u.now,276,y+20,186,if on then onMain else lilac,small)
            label(if u.item then money(u.item.price) else "Done",472,y+18,154,if on then onMain elseif u.why then muted else mint,bold,1)
        end
        if c.reason and c.change then
            label("Last: "..c.reason,60,728,370,muted,small)
            label((if c.change>0 then "+" else "")..money(c.change),438,728,188,if c.change>0 then mint else lilac,small,1)
        end
    end

    label(a.name,722,132,665,mint,bold)
    local u=c.up
    if u then
        label(u.track.name,721,167,662,white,face(37,true))
        paragraph(u.track.about,723,226,665,lilac,small,28,2)
        rect(720,304,676,88,fill,18)
        label("Now",743,319,120,muted,small)
        label(u.now,870,317,500,white,bold,1)
        label(u.has or "Nothing extra yet.",743,353,630,lilac,small)
        if u.item then
            rect(720,404,676,88,tile,18)
            label("Next",743,419,120,muted,small)
            label(u.item.name,870,417,500,mint,bold,1)
            label(u.text,743,453,630,white,small)
            label("Price",723,524,200,muted,small)
            label(money(u.item.price),962,520,429,white,face(28,true),1)
            label("Reserves",723,566,200,muted,small)
            label(money(c.reserves),962,564,429,if u.why then amber else white,bold,1)
        end
        paragraph(c.message or u.why or (if u.sure then "Pay "..money(u.item.price).." from reserves for "..u.item.name.."?"
            else "Bought once and kept, even if you lose every site."),723,640,665,if c.message then (if c.success then mint else amber) elseif u.why then amber else white,bold,28,3)
        return
    end
    label(if c.confirm then "Review transfer" else "Crew funds",721,167,662,white,face(37,true))
    local projected=c.reserves+c.delta
    label("Reserves",723,239,320,muted,small)
    label("Limit "..money(c.cap),1043,239,350,muted,small,1)
    label(money(c.reserves),722,267,345,white,face(32,true))
    if c.delta~=0 then
        label((if c.delta>0 then "+" else "")..money(c.delta),1060,272,333,if c.add then mint else amber,face(28,true),1)
    end
    local full=math.max(c.cap,c.reserves)
    local filled=670*math.min(projected,c.reserves)/full
    local change=670*math.abs(c.delta)/full
    rect(723,321,670,11,rule,5)
    if filled>0 then rect(723,321,filled,11,mint,5) end
    if change>0 then rect(723+filled,321,change,11,if c.add then pink else amber,3) end
    rect(720,368,676,184,fill,18)
    local function row(y,key,now,after)
        label(key,743,y,248,lilac,small)
        if c.picking then label(money(now),1000,y,159,muted,small,1) end
        local value=money(after)
        label(value,1164,y-2,207,if after>now then mint else white,if width(value,bold)>207 then small else bold,1)
    end
    if c.picking then label("Now",1000,387,159,muted,small,1) end
    label(if c.picking then "After transfer" else "Balance",1164,387,207,muted,small,1)
    row(439,"Crew reserves",c.reserves,projected)
    line(743,481,1370,481,rule)
    row(502,"Pending BuckMe",c.pending,c.pending-c.delta)
    label("Next payout",723,584,234,muted,small)
    label(c.pay,962,582,429,white,bold,1)
    if c.message then
        paragraph(c.message,723,640,665,if c.success then mint else amber,bold,28,3)
    elseif c.confirm then
        paragraph((if c.add then "Move " else "Withdraw ")..money(math.abs(c.delta))..
            (if c.add then " from pending BuckMe earnings to crew reserves?" else " from crew reserves for your next BuckMe payout?"),
            723,640,665,white,bold,28,3)
    else
        paragraph(if c.add then "Set aside unpaid earnings for raids. Only money still waiting for a BuckMe payout can go into reserves."
            else "Withdrawals join your next BuckMe payout. Taking money out leaves less for raids.",
            723,640,665,lilac,face(22),29,4)
    end
end
return M

