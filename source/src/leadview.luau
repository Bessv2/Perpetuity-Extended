-- People > Leads: what you learned by talking, newest first.
local Known=Known or require("./known")
local Book=Book or require("./leadbook")
local V={}
local total=0
for _ in pairs(Book) do total+=1 end
local function ago(seconds)
    if seconds<3600 then return "Just now" end
    local hours=math.floor(seconds/3600)
    if hours<24 then return hours..(if hours==1 then " hour ago" else " hours ago") end
    local days=math.floor(hours/24)
    return days..(if days==1 then " day ago" else " days ago")
end
function V.count(w) return #Known.leads(w) end
-- Six rows around the selected one.
function V.view(w,person)
    local list=Known.leads(w)
    local at=math.clamp(person,1,math.max(1,#list))
    local first=math.clamp(at-3,1,math.max(1,#list-5))
    local rows={}
    for i=first,math.min(#list,first+5) do
        local r=list[i]
        local b=Book[r.id]
        if b then table.insert(rows,{title=b.title,text=b.text,next=b.next,from=r.from,age=ago(math.max(0,w.world-(r.at or 0)))}) end
    end
    return {rows=rows,first=first,selected=at-first+1,total=#list,all=total}
end
function V.draw(v,k)
    local c=k.colors
    local label,paragraph,face=k.label,k.paragraph,k.face
    if #v.rows==0 then
        label("No leads yet",150,392,1140,c.white,face(39,2),.5)
        label("Walk up to one of John Dog's targets and talk before you decide.",150,452,1140,c.muted,face(23),.5)
        return
    end
    label(v.total.." of "..v.all,337,147,293,c.muted,face(20),1)
    k.rail(657,198,551,#v.rows,v.first,v.total)
    for i,r in ipairs(v.rows) do
        local y=198+(i-1)*94
        local active=k.listRow(i,v.selected,y,594,86,k.away)
        label(r.title,66,y+11,540,if active then c.white else c.body,face(26,true))
        label("From "..r.from,66,y+49,360,c.muted,face(20))
        label(r.age,436,y+49,172,c.muted,face(20),1)
    end
    k.plainInk()
    local r=v.rows[v.selected]
    if not r then return end
    label(r.title,710,206,678,c.white,face(39,2))
    label("From "..r.from.."   /   "..r.age,710,258,678,c.muted,face(20))
    local y=paragraph(r.text,710,306,660,c.body,face(26),36,6)+26
    label("Who might know more",710,y,660,c.mint,face(20,true))
    paragraph(r.next,710,y+32,660,c.white,face(26),36,3)
end
return V
