-- "Any work?" brings John's next letter closer, once.
local Systems,World,cfg=table.unpack(require("../release/Extended/scripts/PerpetuityExtended"))
local S=Systems(World,cfg)
local w=S.new(5)
w.job=nil w.world=10000 w.offerWorld=10000+7000 w.dogSent=3
assert(S.askWork(w):find("fifteen minutes") and w.offerWorld==10900)
w.world=10100 assert(S.askWork(w):find("nearly have a name") and w.offerWorld==10900)
w.offerWorld=w.world+5000 assert(S.askWork(w):find("first time") and w.offerWorld==15100,"asking twice worked twice")
w.dogSent=5 assert(S.askWork(w):find("fifteen minutes") and w.offerWorld==11000)
w.offerWorld=nil assert(S.askWork(w):find("nearly have a name") and not w.offerWorld)
w.job={} assert(S.askWork(w):find("still have a name"))
w.job=nil w.features={contracts=false} w.offerWorld=w.world+5000 assert(S.askWork(w)=="Nothing right now." and w.offerWorld==w.world+5000)
print("PASS asking John for work shortens one wait")
