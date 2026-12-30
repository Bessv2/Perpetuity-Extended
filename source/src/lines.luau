-- Words that Extended adds. John's letters and the original replies stay as
-- wShimp wrote them.
local L={}
L.pools={
    john={
        perfect={
            "Not a witness, not a scratch on anyone else. I could frame it.",
            "Exactly as described. You would be surprised how seldom that happens.",
            "Clean work. I have moved your name a little higher on the page.",
            "Nothing to add. I so rarely get to say that.",
            "Tidy. The kind of thing people assume was an accident of birth.",
            "I went looking for a complaint. There isn't one.",
        },
        bystanders={
            "I asked for one person. I can count higher, but I prefer not to.",
            "Someone went home in place of somebody else. That comes out of the bonus.",
            "There was one name in the letter. I checked my copy.",
            "The others had no appointment with us. Mind that next time.",
            "Strangers cost extra, and it is you who pays.",
        },
        seen={
            "They will be describing you for weeks. I hope they get the nose wrong.",
            "You were noticed. It is a small sum, but I would have liked to pay it.",
            "A quieter approach was available. I had set money aside for it.",
            "Someone looked right at you. I would change the jacket.",
            "Word reached me before you did. That is the wrong order.",
        },
        stars={
            "Sirens. I could hear them from here, and I am nowhere near you.",
            "The police have started a file. I would rather they stayed with parking.",
            "I pay a little more when nobody has to call it in.",
            "Those lights are flattering on no one. Lose them sooner.",
        },
        slow={
            "It is done. I had begun to wonder about the traffic.",
            "You took your time. So did I, and I still finished first.",
            "Ninety seconds was generous. I practiced.",
            "Prompt is a word people use about you when you are.",
        },
        fair={
            "Good enough to pay for. Read the terms once more before the next one.",
            "The important part went well. One detail did not.",
            "Most of what I asked for. I will pay for most of it.",
            "The account is closed, if not quite balanced.",
        },
        free={
            "I hear our friend went home. I will tell the client the address was wrong.",
            "No fee, then. I had already set the money aside. It looks lonely.",
            "You listened to them. People do, once or twice.",
            "The client will be disappointed. I have a form for that.",
        },
        paid={
            "I understand you were paid today. It wasn't by me.",
            "A better offer. I do hope you counted it.",
            "You sold something of mine. I have written down the amount.",
        },
        passed={
            "As you like. They will keep for two hours.",
            "Then not today. I will ask again in two hours.",
            "No hard feelings. The offer comes back in two hours.",
            "I understand. Someone always has plans. Two hours, then.",
        },
    },
    crew={
        joined={
            "So this is it? Tell me where you need me.",
            "I'm in. Don't make me regret it.",
            "I've worked for worse. When do we start?",
            "You won't have to ask me twice.",
        },
        follow={
            "I'm right behind you.",
            "Lead the way. I'll watch the corners.",
            "Good. I was getting bored.",
            "You drive. I'll keep my eyes open.",
        },
        down={
            "I'm hit. I can't get up.",
            "Little help over here!",
            "I'm down. Don't leave me here.",
            "That one got me. Hurry.",
        },
        up={
            "Okay. I'm okay. Give me a second.",
            "I owe you for that.",
            "Remind me to duck next time.",
            "Still here. Let's go.",
        },
        site={
            "Place is ours. I've got the keys.",
            "We're moved in. Lights are on.",
            "New sign goes up tomorrow.",
            "Quiet so far. Money's coming in.",
        },
        held={
            "They came. They left with less.",
            "Still ours. We'll need more ammo, though.",
            "Nobody got past the door.",
            "They won't try that again this week.",
        },
        lost={
            "We couldn't hold it. I'm sorry.",
            "They had more people. We got out.",
            "It's gone. Say the word and we take it back.",
            "I counted on more help than that.",
        },
    },
}
local function pick(list,n) return list and list[(n or 0)%#list+1] end
-- The worst thing that happened decides what he mentions.
function L.kind(r,pending)
    if not r.bonuses or not r.flags or pending then return nil end
    local missed={}
    local any=false
    for _,k in ipairs(r.bonuses) do if not r.flags[k] then missed[k]=true any=true end end
    return if not any then "perfect" elseif missed.clean then "bystanders" elseif missed.quiet then "seen"
        elseif missed.cold then "stars" elseif missed.fast then "slow" else "fair"
end
function L.john(r,pending)
    local kind=L.kind(r,pending)
    return kind and pick(L.pools.john[kind],r.uid) or nil
end
function L.passed(uid) return pick(L.pools.john.passed,uid) end
-- After you let a target go. He always finds out.
function L.freed(paid,uid) return pick(if paid then L.pools.john.paid else L.pools.john.free,uid) end
function L.crew(event,n) return pick(L.pools.crew[event],n) end
return L
