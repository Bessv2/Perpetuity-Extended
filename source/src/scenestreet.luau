-- Wounded gang members, one scene for each temperament. The same words work
-- the same way every time. "way" is what you tried: 1 pressure, 2 a way out,
-- 3 a bluff. Someone you fought before remembers it.
local function questions(last)
    return {
        {"What is your crew planning?",act="tell",topic="orders",need="topic:orders",to=last},
        {"Where do I find {officer}?",act="tell",topic="locate",need="topic:locate",to=last},
        {"Which of your places has nobody in charge?",act="tell",topic="successor",need="topic:successor",to=last},
        {"Then empty your pockets.",act="rob",need="not topic:any pocket",once=true,note="Takes {pocket}",tone="money",to="robbed"},
        {"That's all I need.",act="leave"},
    }
end
local more={{"One more question.",need="topic:any",to="ask"},{"Stay awake. Someone's coming.",act="leave"}}
local mercy={"You live. Your people and mine have a truce.",act="mercy",need="mercy",note="Truce. No fee from John",tone="money"}
local function scene(id,nodes)
    nodes.open.ask[#nodes.open.ask+1]=mercy
    nodes.open.ask[#nodes.open.ask+1]={"Forget it.",act="leave"}
    nodes.stale={say="You said the same thing last time. I've had a while to think of an answer.",ask=nodes.open.ask}
    for _,node in pairs(nodes) do
        for _,c in ipairs(node.ask) do
            if c.to=="robbed" then
                nodes.robbed={say="Take it. It was a bad week anyway.",ask={{"Buy yourself a better one.",act="leave"}}}
                return {id=id,first="open",starts={"stale"},nodes=nodes}
            end
        end
    end
    return {id=id,first="open",starts={"stale"},nodes=nodes}
end
return {
    Cautious=scene("Cautious",{
        open={say="Okay. I'm not moving. See? What do you want?",ask={
            {"Answer me and I'll call you an ambulance.",way=2,to="calm"},
            {"Talk, or this gets worse.",way=1,to="scared"},
            {"Your friend already told me everything.",way=3,to="doubt"}}},
        doubt={say="Then why are you asking me?",ask={
            {"Fair. Help me and you go home tonight.",to="calm"},
            {"Because I want to hear you say it.",to="scared"}}},
        calm={say="You'd really call one? All right. Quietly. What do you need?",ask=questions("told")},
        scared={say="Please don't. I'll say it. I'll say it.",ask={
            {"Your crew's next move. Now.",act="tell",topic="orders",need="topic:orders",to="shaken"},
            {"{officer}. Where?",act="tell",topic="locate",need="topic:locate",to="shaken"},
            {"Then empty your pockets.",act="rob",need="not topic:orders not topic:locate pocket",once=true,note="Takes {pocket}",tone="money",to="robbed"},
            {"Relax. I'll get you help first.",to="calm"},
            {"Forget it.",act="leave"}}},
        shaken={say="{tip} That's all of it. I swear.",ask={{"See? That wasn't hard.",act="warn",note="They'll warn their boss"},{"I'll call you that ambulance.",act="leave"}}},
        ask={say="You said one. All right. One more.",ask=questions("told")},
        told={say="{tip} You didn't get that from me.",ask=more},
    }),
    Bold=scene("Bold",{
        open={say="That's it? I've been hit harder by a parking ticket. What do you want?",ask={
            {"Talk and I'll call you an ambulance.",way=2,to="offer"},
            {"Talk, or I finish this.",way=1,to="price"},
            {"Your friend already sold you out.",way=3,to="proud"}}},
        offer={say="An ambulance costs more than I make. Bring a better offer.",ask={
            {"How much better?",to="price"},{"It's the only one you get.",to="cheap"}}},
        proud={say="For how much? I want to know if I'm cheaper.",ask={
            {"Name your number.",to="price"},{"You're not worth a number.",to="cheap"}}},
        price={say="{price}. Then I'll pretend you scared me.",ask={
            {"Fine. {price}.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="ask"},
            {"I'm not paying you.",to="cheap"},
            {"Keep bleeding, then.",act="leave"}}},
        cheap={say="Then you get the cheap answer. One. Pick.",ask={
            {"Where do I find {officer}?",act="tell",topic="locate",need="topic:locate",to="once"},
            {"Which of your places has nobody in charge?",act="tell",topic="successor",need="topic:successor",to="once"},
            {"Your pockets, then.",act="rob",need="not topic:locate not topic:successor pocket",once=true,note="Takes {pocket}",tone="money",to="robbed"},
            {"Never mind.",act="leave"}}},
        once={say="{tip} Now get out of my light.",ask={{"Pleasure.",act="leave"}}},
        ask={say="Nice doing business. Ask.",ask=questions("told")},
        told={say="{tip} Worth every dollar, right?",ask=more},
    }),
    Loyal=scene("Loyal",{
        open={say="I've got nothing for you. They're my people.",ask={
            {"I'm calling you an ambulance. No questions.",way=2,act="favor",note="They'll owe you",tone="lead",to="thanks"},
            {"Your people aren't here. I am.",way=1,act="enemy",to="stone"},
            {"One of yours already gave me a name.",way=3,act="tell",topic="locate",need="topic:locate",to="slip"},
            {"One of yours already talked.",way=3,need="not topic:locate",to="caught"}}},
        thanks={say="Why would you do that? I still can't tell you anything. But I won't forget it.",ask={
            {"Just stay awake.",act="leave"}}},
        stone={say="Do it, then. They'll know who. I got a good look at you.",ask={
            {"Remember it.",act="leave",note="They'll hold a grudge"},
            {"I'm not here to kill you.",to="soft"}}},
        soft={say="Funny way of showing it. Then leave me be, and leave them be.",ask={{"Tonight, I can do that.",act="leave"}}},
        slip={say="Nobody would. {tip} ...You didn't know that. Damn it.",ask={{"I do now.",act="leave"},{"I never heard it from you.",act="favor",note="They'll owe you",tone="lead"}}},
        caught={say="No, they didn't. I know every one of them. Try that on somebody new.",ask={
            {"Worth a try. I'll get you some help.",act="favor",note="They'll owe you",tone="lead",to="thanks"},
            {"Then lie there.",act="leave"}}},
    }),
    Hotheaded=scene("Hotheaded",{
        open={say="The second I can stand, you're done! You hear me?",ask={
            {"Easy. I can get you help.",way=2,to="insult"},
            {"You and who else?",way=1,act="tell",topic="orders",need="topic:orders",to="blurt"},
            {"You and who else?",way=1,need="not topic:orders",to="empty"},
            {"Your boss sent you out here to lose.",way=3,act="tell",topic="locate",need="topic:locate",to="boss"},
            }},
        insult={say="I don't want help! I want you down here, and me up there!",ask={
            {"With what crew?",act="tell",topic="orders",need="topic:orders",to="blurt"},
            {"Your boss won't come for you.",act="tell",topic="locate",need="topic:locate",to="boss"},
            {"Yell a little louder. It helps.",act="leave"}}},
        blurt={say="All of us! {tip} Write it down!",ask={{"I did.",act="leave"},{"And your boss is fine with that?",act="tell",topic="locate",need="topic:locate",to="boss"}}},
        boss={say="Say that to them! {tip} Go on, say it there!",ask={{"I might.",act="leave"},{"What are they planning, a party?",act="tell",topic="orders",need="topic:orders",to="blurt"}}},
        empty={say="All of them! Every one! You'll see!",ask={{"Then I'll take your wallet while I wait.",act="rob",need="pocket",once=true,note="Takes {pocket}",tone="money",to="robbed"},{"Looking forward to it.",act="leave"}}},
    }),
    Resourceful=scene("Resourceful",{
        open={say="Let's skip the shouting. You need something, and I'm bleeding. What's the trade?",ask={
            {"An ambulance and a head start.",way=2,to="ask"},
            {"There's no trade. Talk.",way=1,to="careful"},
            {"Your friend gave it to me for free.",way=3,to="nice"}}},
        careful={say="Then I talk, and I also mention your name to my boss. That's the free version.",ask={
            {"I'll take the free version.",act="warn",note="They'll warn their boss",to="ask"},
            {"Fine. Ambulance and a head start.",to="ask"},
            {"Keep it.",act="leave"}}},
        nice={say="No, they didn't. I'm the only one who knew. Nice try, though. It's {price} now.",ask={
            {"{price}. Done.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="ask"},
            {"How about the ambulance instead?",to="ask"},
            {"Too much.",act="leave"}}},
        ask={say="Good. That's a language I speak. What do you want to know?",ask=questions("told")},
        told={say="{tip} It's good. I don't sell bad ones.",ask=more},
    }),
}
