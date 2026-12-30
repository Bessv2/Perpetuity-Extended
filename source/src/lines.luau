-- What John says about how a job went, and what your crew says.
local L={}
L.pools={
    john={
        perfect={
            "Nobody else was hurt, and nobody saw you. That's all I ever hope for.",
            "I had the police radio on the whole time. It never said a word.",
            "Clean. I can close the file and leave it closed.",
            "Nothing to add. I so rarely get to say that.",
            "I watched the street afterward. People just went on with their day.",
            "That went the way I hoped. It doesn't often.",
        },
        bystanders={
            "I sent you for one person. Somebody else got hurt. We can't do that.",
            "There was one name in my message. I'd like it to stay that way.",
            "Those people had nothing to do with it. I've written down their names.",
            "I won't pay the bonus. You know why, I think.",
            "We're meant to be better than the people we go after.",
        },
        seen={
            "Somebody saw you. I'd stay off that street for a week.",
            "You were noticed. I worry about that more than you do.",
            "There was a quieter way in. I should have told you about it.",
            "Somebody looked right at you. Change your jacket.",
            "A witness is describing you. They have your height wrong, at least.",
        },
        stars={
            "I heard the sirens on the radio before you did. Get somewhere quiet.",
            "The police have started a file. I'd rather they never needed one.",
            "It pays a little more when nobody has to call it in.",
            "They're still looking. Stay off the main roads.",
        },
        slow={
            "It's done. I had begun to worry about you.",
            "You took your time. I counted every minute of it.",
            "Longer than I like. The longer you stand there, the more people see you.",
            "I'd rather you were late than hurt. But it was late.",
        },
        fair={
            "Good enough. Read my message once more before the next one.",
            "The important part went well. One detail didn't.",
            "Most of what I asked for. I'll pay for most of it.",
            "It's finished, if not quite the way I'd hoped.",
        },
        free={
            "You let them go. You were there and I wasn't, so I'll trust you.",
            "No fee, then. I'll keep watching them, in case we're both wrong.",
            "You listened to them. I've only ever listened in. It's not the same.",
            "All right. I'll put the file away, but not very far away.",
        },
        paid={
            "You were paid today, and not by me. I do see these things.",
            "They bought you off. That money came from the people they cheated.",
            "I'd rather you had let them go for nothing. I've made a note of it.",
        },
        passed={
            "That's all right. I'll ask again in two hours.",
            "Not today, then. I'll keep an eye on them and write in two hours.",
            "You can always say no. I'll ask once more in two hours.",
            "I understand. Two hours, then. I'm not going anywhere.",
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
