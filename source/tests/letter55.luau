-- Standalone check of the live reading pane at three text widths.
local draw=require("../src/inbox")
local letters=require("../src/dispatches")
local hunts=require("../src/hunts")
local seed={rng=12345,t=1,dogSent=1,rep=12,serial=50}
local function noop() end
local function face(n) return n end
local function clean(s) return (s:gsub("%s+"," ")) end
local function check(v,expected,unit)
    local q=v.scroll
    -- The paper is shorter while the steps and the buttons are under it.
    local bottom=if v.answer then 599 elseif v.primary then 706 else 832
    local function width(s,n) return #s*n*unit end
    local function label(s,x,y,w,_,font)
        if x~=422 or y<222 or y>=bottom then return end
        assert(font==20 and width(s,font)<=w and y+font<=bottom-10,"Letter overlaps its bounds")
        local i=q.at+1
        if v.previous then
            i=v.previous+1
            if q.rows[i][1]=="" then i+=1 end
            if i==v.previous+1 then
                local step=y-v.y
                assert(if q.rows[v.previous].space then step>=31 else step==27,"Paragraph spacing lost")
            end
        elseif q.rows[i][1]=="" then i+=1 end
        assert(s==q.rows[i][1])
        v.seen[i]=s
        v.previous,v.y=i,y
    end
    repeat
        v.previous=nil
        draw(v,{rect=noop,dot=noop,line=noop,label=label,paragraph=function(_,_,y) return y end,face=face,width=width,
            kit={card=noop,steps=noop,button=noop},mark=noop,glide=noop,scale=1,contact=noop})
        assert(q.capacity>=10 and q.last==math.max(0,#q.rows-q.capacity))
        if q.at==q.last then break end
        q.at+=1
    until false
    local result={}
    for i,row in ipairs(q.rows) do
        if row[1]~="" then
            assert(v.seen[i],"Lost a row")
            table.insert(result,v.seen[i])
        end
    end
    assert(clean(table.concat(result," "))==clean(expected),"Changed correspondence")
    assert(q.gap>=4 and q.gap<=11)
    if v.closing and v.closing.outgoing then
        for i,s in ipairs({"I,","We,","John,","will be here waiting."}) do
            local row=q.rows[#q.rows-4+i]
            assert(row[1]==s and row[3]==1 and (i==4 or not row.space))
        end
    end
end
for chapter=1,50 do
    local opening,closing=letters[2*chapter-1],letters[2*chapter]
    local brief=hunts.brief(hunts.make(seed,chapter).hunt,chapter)
    for _,unit in ipairs({.47,.55,.63}) do
        local aside="One more thing."
        local v={opening=opening,enclosure=brief,aside=aside,inbox={},pane="text",
            first=1,total=1,scroll={at=0},seen={}}
        local original=table.concat(opening," ",1,3).." "..aside.." "..opening[4].." "..brief
        check(v,original,unit)
        v.primary,v.answer="Take the job",{title="What to do",body="Go.",at=1,strip={{"Go","Now"}}}
        v.seen={} v.scroll.at=0
        check(v,original,unit)
        v.primary,v.answer=nil,nil
        local breaks=0
        for _,row in ipairs(v.scroll.rows) do if row.space then breaks+=1 end end
        assert(breaks>=7,"Expected body, aside, signature, directions and backstory")
        v.closing=closing
        v.seen={} v.scroll.at=0
        check(v,original.." Completion "..table.concat(closing," ",1,4),unit)
    end
end
print("PASS 50 offers and replies, all scroll offsets at three widths, with and without the buttons, paragraphs, sign-off and brief")
