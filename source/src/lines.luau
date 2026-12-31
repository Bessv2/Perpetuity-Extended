-- What John says about how a job went, and what your crew says.
local L={}
L.pools={
    john={
        perfect={
            "That's over, and nobody else gets hurt by it. I've just let my shoulders down.",
            "I had the police radio on the whole time. They spent it on a stolen jet ski.",
            "I've got nothing to add. That's rare, so I'm mentioning it.",
            "I watched the street afterward. A man walked his dog straight past.",
            "That was very neat. I'd have knocked something over.",
            "The right person was stopped and nobody else was touched. I'd packed a bag, just in case.",
        },
        bystanders={
            "I gave you one name. Other people got hurt tonight. Please don't do that to them again.",
            "Those people weren't on any list of mine. I'm looking up who they were.",
            "Somebody who was only standing there got hurt. I can't pay extra for that.",
            "I keep going back over the ones who were in the way. I hope you do, too.",
            "I know it was quick. There were still people in the way.",
        },
        seen={
            "Somebody saw you. I'd stay off that street for a week.",
            "You were noticed. I've been pacing about it.",
            "There was a quieter way in. I should have told you, and I didn't.",
            "Somebody got a good look at you. Change your jacket.",
            "There's a description of you going around. They have your height wrong, at least.",
        },
        stars={
            "I heard the sirens on the radio before you did. Get indoors.",
            "The police have a file open on tonight. I'll see what I can lose.",
            "I pay a bit more when nobody has to call it in. Next time.",
            "They're still out looking. Stay off the main roads.",
        },
        slow={
            "It's stopped, then. I'd started to worry.",
            "You were a while in there. I've cleaned the whole kitchen.",
            "The longer you stand around, the more people see you. Quicker next time, please.",
            "I'd rather you were late than hurt. But you were late.",
        },
        fair={
            "Good enough. Have another look at what I wrote before the next one.",
            "The main thing went well. One of the small things didn't.",
            "That's most of what I asked for, so I'll pay most of it.",
            "The harm's stopped. It got a little untidy, but it's stopped.",
        },
        free={
            "You let them go. You were there and I was in a chair, so I'll take your word.",
            "No fee, then. I'll be watching. If anybody else gets hurt, I'll tell you.",
            "You heard them out. I've only ever listened in. I'll put the file away.",
            "All right. I'm leaving the file on the desk for a week, though.",
        },
        paid={
            "Somebody else paid you today. I do see these things, you know.",
            "They bought you off, and nobody has stopped them hurting people.",
            "I'd have minded less if you'd let them go for nothing.",
        },
        passed={
            "That's all right. I'll ask you again later.",
            "Not today, then. I'll keep an eye on them and write later.",
            "Fair enough. Somebody has to stop this, so I'll try you again later.",
            "I understand. It'll keep until later. I'll be here.",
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
-- [Ray Cole - Private security] Said: "That's close enough."
function L.said(name,role) return "["..name.." - "..(role or "Guard").."] Said:" end
function L.quote(words) return '"'..words..'"' end
function L.crew(event,n) return pick(L.pools.crew[event],n) end
return L
