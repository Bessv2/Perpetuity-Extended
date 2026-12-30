-- Letters numbered over 100 came with version 0.1.2 of the original mod. A
-- save that still holds one shows this in its place.
local Mail={}
function Mail.read()
    return {"This is an old letter. I have cleared out what I wrote back then.",
        "I was less careful with words, and I hadn't made up my mind about what I was doing. I have now.",
        "Anything that matters is in the newer ones.","John Dog"}
end
return Mail
