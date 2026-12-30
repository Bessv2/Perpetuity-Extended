-- One palette for every page. Pages keep a reference to these tables, so a
-- theme rewrites them in place and the next frame is already in the new colors.
local T={themes={"Sunset","Original","Dark","High contrast"},accents={"Theme","Coral","Cyan","Mint","Violet","Rose"},colors={}}
local function hex(s)
    return {tonumber(s:sub(1,2),16)/255,tonumber(s:sub(3,4),16)/255,tonumber(s:sub(5,6),16)/255}
end
local shared={paper=hex"EADFE9",paperText=hex"2A1B38",paperMuted=hex"6A5674",paperSign=hex"97283F",scarlet={.84,.15,.23},
    water={.078,.12,.134},cap={.985,.987,1},onGold=hex"1B1428"}
local looks={
    -- The logo's own sky: aubergine at the top, dusk red, then orange.
    Sunset={paper=true,gradient=true,white=hex"FCF8FF",body=hex"E5DCEB",muted=hex"B9A9C4",ink=hex"1B1428",panel=hex"261C37",tile=hex"3A2B4C",rule=hex"49395C",
        mint=hex"5FE0B8",gold=hex"FFC45C",red=hex"FF8A8F",lilac=hex"D3C4EE",focus=hex"8A3358",accent=hex"FF7A4D",main=hex"FF7A4D",onMain=hex"1B1428",
        headA=hex"1B1428",headB=hex"4A1F45",headC=hex"A83A4E",headD=hex"F0803C",headText=hex"FFF6F2",headEnd=hex"1B1428",water=hex"17182E"},
    -- Perpetuity as wShimp drew it.
    Original={icons=true,white={.985,.987,1},body={.862,.878,.91},muted={.659,.685,.737},ink={.058,.063,.08},panel={.105,.111,.139},tile={.166,.179,.216},rule={.216,.23,.26},
        mint={.30,.87,.70},gold={1,.76,.285},red={1,.409,.383},lilac={.763,.79,.864},focus={.086,.427,.859},accent={.34,.692,1},main={.086,.427,.859},onMain={.985,.987,1}},
    Dark={white=hex"F5F5F7",body=hex"DADADF",muted=hex"A6A6AF",ink=hex"121214",panel=hex"1B1B1F",tile=hex"2B2B31",rule=hex"3A3A42",
        mint=hex"5FD9A8",gold=hex"F2BE5C",red=hex"FF8080",lilac=hex"C5C5D6",focus=hex"3B4C6E",accent=hex"A9C3F0",main=hex"A9C3F0",onMain=hex"121214"},
    ["High contrast"]={white={1,1,1},body={1,1,1},muted=hex"DADADA",ink={0,0,0},panel=hex"0D0D0D",tile=hex"262626",rule=hex"8C8C8C",
        mint=hex"5CFFC0",gold=hex"FFD24A",red=hex"FF9A9A",lilac=hex"E8DEFF",focus=hex"0B3C91",accent=hex"7FE3FF",main=hex"7FE3FF",onMain={0,0,0},
        paper=true,paperTone=hex"FFFFFF",paperText={0,0,0},paperMuted=hex"3A3A3A",paperSign=hex"8A0F2A"},
}
local accents={Coral=hex"FF7A4D",Cyan=hex"4FD0F5",Mint=hex"5FE0B8",Violet=hex"BFA2FF",Rose=hex"FF8FB3"}
local function put(key,c)
    local t=T.colors[key] or {}
    T.colors[key]=t
    t[1],t[2],t[3]=c[1],c[2],c[3]
end
function T.apply(name,accent)
    T.name=if type(name)=="string" and looks[name] then name else "Sunset"
    T.accent=if type(accent)=="string" and accents[accent] then accent else "Theme"
    local look=looks[T.name]
    T.paper,T.gradient,T.icons=look.paper==true,look.gradient==true,look.icons==true
    for k,c in pairs(shared) do put(k,c) end
    for k,c in pairs(look) do if type(c)=="table" and k~="paperTone" then put(k,c) end end
    if look.paperTone then put("paper",look.paperTone) end
    if not look.gradient then
        for _,k in ipairs({"headA","headB","headC","headD"}) do put(k,look.ink) end
        put("headText",look.white) put("headEnd",look.white)
    end
    local c=accents[T.accent]
    if c then put("accent",c) put("main",c) put("onMain",looks.Sunset.ink) end
    return T.name
end
T.apply()
return T
