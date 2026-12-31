-- Every switch you turn off must still be off after loading the campaign again.
local Options=require("../src/options")
local function test(name,f) local ok,e=pcall(f) assert(ok,name.." : "..tostring(e)) print("PASS "..name) end
local pad={bind=function(k) return k or "PAGEDOWN" end,bindPad=function(p) return p end}
local C={reserves={500000,1000000},nameRanges={75,100},nameSizes={80,90,100},nameHeights={1,2,3}}
local ids={"motion","talkFocus","talkCamera","routines","watchers","wages","searchTips","route","summary","texts","sounds","alerts","receipts"}
test("switches stay off after a reload",function()
    local w={options={labelVersion=3}} for _,k in ipairs(ids) do w.options[k]=false end
    Options.load(w,pad,C) Options.load(w,pad,C)
    for _,k in ipairs(ids) do assert(w.options[k]==false,k.." came back on") end
end)
test("GTA's own Talk button stays off until you ask for it, whatever an older version saved",function()
    local w={options={talkPrompts=true}} Options.load(w,pad,C) assert(w.options.gamePrompt==false)
    w.options.gamePrompt=true Options.load(w,pad,C) assert(w.options.gamePrompt==true)
end)
test("what John writes about is remembered, and starts with everything",function()
    local w={} Options.load(w,pad,C) assert(w.options.chat=="all")
    for _,v in ipairs({"useful","jobs"}) do w.options.chat=v Options.load(w,pad,C) assert(w.options.chat==v) end
    w.options.chat="nonsense" Options.load(w,pad,C) assert(w.options.chat=="all")
end)
test("a new campaign starts with them on",function()
    local w={} Options.load(w,pad,C) for _,k in ipairs(ids) do assert(w.options[k]==true,k) end
end)
