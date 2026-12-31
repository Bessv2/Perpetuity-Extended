-- Letters numbered over 100 came with version 0.1.2 of the original mod. A
-- save that still holds one shows this in its place.
local Mail={}
function Mail.read()
    return {"This is an old one. I've thrown out what I wrote back then.",
        "I read it again last week and I didn't sound like myself. I'd been awake for a couple of days, I think.",
        "You're not missing anything. The newer ones make more sense.","John Dog"}
end
return Mail
