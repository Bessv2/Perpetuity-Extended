-- What a wounded gang member says first, without repeating the same few lines.
return function(w)
    local R={}
    local cursors={}
    local seed=w.rng
    local nextReplies={
        "I say where, you go straight there.",
        "You looking for work all of a sudden?",
        "I'm not giving you a street.",
        "We'll manage till they fill the job.",
        "Do I look like I'm hiring?",
        "You'll have to find it yourself.",
        "You'd show up before I got back.",
        "My friends still work there.",
        "I can't tell you which place. I promised.",
        "You want directions? Keep walking.",
        "I'm keeping that place out of this.",
        "They'd know who gave you the address.",
        "Who says we need a boss?",
        "Try asking the night shift.",
        "What would you do if I told you?",
        "Ask me once the job's filled.",
    }
    function R.line(key,owner)
        local pool=if key=="successor" then nextReplies else Replies[key]
        local group=Voices and Voices[owner]
        if group and group[key] then
            -- Space the four local lines across one complete rotation.
            local id=owner.."/"..key
            local n=cursors[id] or 0
            cursors[id]=n+1
            local step=#pool/4+1
            if n%step==0 then return group[key][(math.floor(n/step)+seed)%4+1] end
            key=id.."/shared"
        end
        local index=((cursors[key] or seed)+7)%#pool
        cursors[key]=index
        return pool[index+1]
    end

    return R
end
