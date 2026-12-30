-- People who aren't targets: calm gang members, someone you have a past with,
-- and your bodyguard. Two stories run through them: someone is selling your
-- crew's hours, and a family wants out of the war.
local function A(line,topic) return {line,act="tell",topic=topic,need="topic:"..topic,to="told"} end
local function L(line,lead,to,need) return {line,lead=lead,to=to,need=need} end
local bye={"I'll leave you to it.",act="leave"}
local truce={"Your people and me. Can we leave it here?",act="truce",note="Truce with them",tone="lead",to="agreed"}
local list={}
local function add(id,nodes) list[id]={id=id,first="open",nodes=nodes} end
-- Five temperaments, one easy talk each. They tell you one thing if you ask right.
local function calm(trait,open,ask,told,agreed,extra)
    local nodes={
        open={say=open,ask={{ask[1],to="ask"},truce,{ask[2],to="cold"},bye}},
        ask={say=ask[3],ask={A("Is something planned?","orders"),A("Where would I find {officer}?","locate"),
            A("Which place has nobody in charge?","successor"),truce,bye}},
        cold={say=ask[4],ask={{"Fair enough.",act="leave"},{"Then remember me.",act="enemy",note="They'll hold a grudge"}}},
        told={say="{tip} "..told,ask={truce,{"I was never here.",act="leave"}}},
        agreed={say=agreed,ask={{"Good. Look after yourself.",act="leave"}}},
    }
    if extra then extra(nodes) end
    add("calm"..trait,nodes)
end
calm("Cautious","I don't want any trouble. I'm on a break. Is that all right? Am I allowed a break?",
    {"Take your time. I've a question.","Break's over.","If it's a quick one. And if you keep your voice down, and smile, like we're cousins.","Okay. I'm going. I'm walking slowly, so you can see me doing it."},
    "Now laugh, like I said something funny.","A truce. Yes. Can I tell people, or is it the quiet kind?")
calm("Loyal","I know who you are. My people know I'm here. That's not a threat, it's just true.",
    {"I respect that. Can I ask you something?","Your people aren't much.","You can ask. If it hurts my people I won't say it. If it saves one of them, I might.","You'd say that about somebody's family? I'll remember it. I remember everything about them."},
    "I told you so there's less blood. That's the only reason.","You and me, then. I'll put my name to it. That's worth more than you think.")
calm("Bold","You walked right up to me. Nobody walks right up to me. I like it. What do you want?",
    {"Something you know.","I wanted a closer look. Not much.","Straight question gets a straight answer. One. I've got a reputation.","Ha! Say it louder, there's people who missed it. I'll see you again."},
    "Tell them I said it. No, don't. No, tell them.","Deal. Shake. Harder than that. Good.")
calm("Hotheaded","What? What are you looking at? Is it my jacket? Because I'll take it off and we'll see.",
    {"It's a good jacket. Can I ask you something?","It's a bad jacket.","It is a good jacket. My girl picked it. Okay. Ask, before I get annoyed again.","I knew it. I KNEW it was the jacket. You're on my list. I've got an actual list."},
    "Why'd I tell you that? You're easy to talk to. It's annoying.","Fine. Truce. But if you say anything about the jacket, it's off.")
calm("Resourceful","I've been working out what you'd ask me since you crossed the road. I've got it down to three.",
    {"Then you'll have an answer ready.","Guess again.","I have. I'll give you one free, so you'll come back when it isn't.","Then I was wrong. I don't like being wrong. I'll be sure to be right next time."},
    "That one's free. Next time bring something I don't know.","That was my first guess, you know. I had it ready. Truce.")
-- What happened between you two, and how it ends.
add("past",{
    open={say="You. I still sleep on the one side because of you. I've thought about what I'd say, and now it's gone.",ask={
        {"Say it badly, then.",to="badly"},{"It was the job.",to="job"},{"I could finish it.",to="threat"},bye}},
    badly={say="You looked at me after. Everybody else just runs. I couldn't work out if that was better or worse.",ask={
        {"I'm sorry it was you.",act="truce",note="Truce with them",tone="lead",to="over"},{"It was worse.",to="job"}}},
    job={say="It was my job, too. I was meant to stand by a door. That's all I'd done, that day. I'd stood by a door.",ask={
        {"Then let's both be done with it.",act="truce",note="Truce with them",tone="lead",to="over"},
        {"Buy yourself a better mattress. {price}.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="bought"},
        {"Find another door.",act="enemy",note="They'll hold a grudge"}}},
    threat={say="There it is. I wondered if I'd be scared. I'm mostly tired. You go first, or walk away.",ask={
        {"I'm walking.",act="truce",note="Truce with them",tone="lead",to="over"},{"Another day.",act="enemy",note="They'll hold a grudge"}}},
    bought={say="You think that's what it costs? All right. It'll cost you that, then. I'll take it. And I'll take the other thing, too, if it's going.",ask={
        {"It's going. We're done.",act="truce",note="Truce with them",tone="lead",to="over"},bye}},
    over={say="Okay. That's it, then. I had a whole speech. It had a part about my mother.",ask={{"Tell her it's finished.",act="leave"}}},
})
add("friend",{
    open={say="Look who it is. I told them you'd walk past and not shoot anybody, and they bet me. So thank you. I'm up forty dollars.",ask={
        {"What are people saying?",to="ask"},{"Spend it on something stupid.",act="leave"}}},
    ask={say="For you? I'll say what I heard, and you'll say you heard it from a waiter.",ask={
        A("Is something planned?","orders"),A("Where would I find {officer}?","locate"),A("Which place has nobody in charge?","successor"),
        {"Just how you are.",to="fine"}}},
    fine={say="Nobody asks that. I'm all right. My feet hurt. You go on, you're ruining my reputation.",ask={bye}},
    told={say="{tip} That was the waiter, remember.",ask={{"Good waiter.",act="leave"}}},
})
-- Your crew's own trouble. Help with it, or don't.
add("crewCautious",{
    open={say="Can I say something, and you don't turn around? My landlord changed the locks. I've been sleeping at the site. I check the doors anyway, so.",ask={
        {"Here's {price}. Get your own door.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="paid2"},
        {"Then the site's yours. Pick a room.",act="trust",note="They'll trust you more",tone="lead",to="room"},
        {"Sort it out on your own time.",act="leave"}}},
    paid2={say="I'll pay it back. I'll write it down. I've already written it down, actually, in case.",ask={{"Tear it up.",act="trust",note="They'll trust you more",tone="lead"},{"Good.",act="leave"}}},
    room={say="The one with no windows. Thank you. That sounds sad. It isn't, I'd love that one.",ask={{"It's yours.",act="leave"}}},
})
add("crewLoyal",{
    open={say="My nephew asked me for a job. With us. He's sixteen, and he's got my walk. I said I'd ask you. I want you to say no.",ask={
        {"No. Tell him it came from me.",act="trust",note="They'll trust you more",tone="lead",to="no"},
        {"{price} for his school. And no.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="school"},
        {"We could use him.",to="use"}}},
    no={say="He'll hate you for a year. I'll love you for it longer than that.",ask={{"I can live with a year.",act="leave"}}},
    school={say="He'll think he won something. We'll let him. Boss, I don't have the words.",ask={{"You just had some.",act="trust",note="They'll trust you more",tone="lead"},{"Then don't.",act="leave"}}},
    use={say="I hear you. I'll tell him you're full up. I've never lied to you before, so I'm saying it out loud.",ask={{"You're right. We're full.",act="trust",note="They'll trust you more",tone="lead"},{"Fine.",act="leave"}}},
})
add("crewBold",{
    open={say="So I bet a guy I could eat eleven eggs. Then I bet him everything else. I'm telling you before he does, he's got a loud voice.",ask={
        {"How many did you eat?",to="ten"},
        {"Here. {price}. Never tell me what of.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="square"},
        {"You'll work it off.",act="leave"}}},
    ten={say="Ten. TEN. It was the tenth that got me, it looked at me. I owe him two hundred and an apology to his cat.",ask={
        {"Pay the man. {price}.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="square"},
        {"I'd have bet on you.",act="trust",note="They'll trust you more",tone="lead"},
        {"Go and say sorry to the cat.",act="leave"}}},
    square={say="You're a prince. I'd take a bullet for you. I was going to anyway, but now I'd do it with a smile.",ask={{"Take the bullet. Skip the eggs.",act="leave"}}},
})
add("crewHotheaded",{
    open={say="I hit a guy. It was before work, so it doesn't count. He parked across my mom's drive. Now he's got a lawyer. For a NOSE.",ask={
        {"How's your mom?",to="mom"},
        {"{price}. Give it to the nose.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="nose"},
        {"That one's yours.",act="leave"}}},
    mom={say="She made him soup. After! She's standing there with the soup, looking at me. I'd rather have the lawyer.",ask={
        {"Do what she'd do. Take him some.",act="trust",note="They'll trust you more",tone="lead",to="soup"},
        {"{price}. Give it to the nose.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="nose"},
        {"She's right, you know.",act="leave"}}},
    soup={say="Soup. To HIM. ...Okay. But I'm not blowing on it for him.",ask={{"That'd be going too far.",act="leave"}}},
    nose={say="It's not even a good nose. Thanks, boss. I'll say sorry. I'll say it once, fast.",ask={{"Once is fine.",act="leave"}}},
})
add("crewResourceful",{
    open={say="I've been offered another job. Same work, other side, better boots. I thought you'd want to hear it before I decided not to.",ask={
        {"Why aren't you taking it?",to="why"},
        {"Here's {price}. Buy the boots.",act="pay",need="money",note="From your BuckMe balance",tone="money",to="boots"},
        {"Then go.",to="go"}}},
    why={say="They asked me what I'd do for them. You've never asked. You just stand in front of me when it's loud. I noticed that. I notice things.",ask={
        {"I'll keep standing there.",act="trust",note="They'll trust you more",tone="lead"},{"Don't make it a speech.",act="leave"}}},
    boots={say="See, now I've got the boots and I don't have to learn all their names. That's what I call planning.",ask={{"Lace them up.",act="leave"}}},
    go={say="No. I already said no, I just wanted to see your face. It moved. A little bit, on the left.",ask={
        {"It's an old injury.",act="leave"},{"I'm glad you stayed.",act="trust",note="They'll trust you more",tone="lead"}}},
})
-- Someone is selling your crew's hours.
add("leak1",{
    open={say="Can I ask you something odd? Before we go anywhere, my phone rings. No voice. Then we get there, and they're ready for us.",ask={
        L("How long before?","leak","hour"),
        L("Is it a woman humming?","leak","hum","lead:tune"),
        {"You think it's one of us.",to="us"}}},
    hour={say="An hour. Every time. I started writing it down. I haven't shown anybody but you, because I don't know who I'd be showing.",ask={{"Keep writing. Tell nobody.",act="leave",note="Give it a day"}}},
    hum={say="How do you know that? Yes. It hums, and then we get there, and they're ready. I've been writing down the times. Only you know.",ask={{"Keep writing. Tell nobody.",act="leave",note="Give it a day"}}},
    us={say="I think it's somebody who knows what time we eat. That's a short list, and I like everyone on it.",ask={
        L("When does the phone ring?","leak","hour"),{"Leave it with me.",to="hour"}}},
})
add("leak2",{
    open={say="I did something. I told each of them a different hour. Ice man, laundry, the kid with the food. One of them was wrong in the right way.",ask={
        L("Which hour came back?","leaktwo","kid"),{"You should have asked me first.",to="asked"}}},
    asked={say="Then you'd have been on the list. You were on it. I took you off yesterday. I'm sorry, I was being thorough.",ask={
        L("Good. So who was it?","leaktwo","kid")}},
    kid={say="The food. The kid only carries it, though. Somebody asks him what we ordered, and for how many, and when. He thinks it's a survey.",ask={
        {"Who asks him?",to="who"}}},
    who={say="I know the voice he described. I know it really well. Give me a day before I say it. If I say it, it's true.",ask={{"One day.",act="leave",note="Give it a day"}}},
})
add("leak3",{
    open={say="It's my brother. He owes the wrong people. An office bought the debt, and all they want is when we eat. He cried. He's never cried in front of me.",ask={
        {"What do you want to do?",to="want"},{"What did they pay him?",to="cash"}}},
    want={say="I want you to be angry, so I can be the other thing. He's my little brother. I taught him to swim. I'd take him to my aunt's, tonight.",ask={
        L("Take him. Tonight. We never knew.","leakend","aunt"),{"And the money he took?",to="cash"}}},
    cash={say="Five hundred. He hasn't spent it. It's in a sock. He kept the sock where he could see it.",ask={
        L("Take him to your aunt's. Keep the sock.","leakend","aunt"),
        {"Then it's mine now.",lead="leakend",act="credit",note="You get $500",tone="money",to="sock"}}},
    aunt={say="I'll drive him. I'll be back by morning. I'll be back every morning, boss, for as long as you want me.",ask={
        {"Drive carefully.",act="trust",note="They'll trust you more",tone="lead"}}},
    sock={say="That's fair. It's fair. I'll bring it. He'll be at my aunt's, and nobody will know what we had for dinner ever again.",ask={
        {"Tell him to keep swimming.",act="trust",note="They'll trust you more",tone="lead"},{"Good.",act="leave"}}},
})
-- A family wants out.
add("out1",{
    open={say="Don't look at me. Look at the wall. My boss hasn't slept since spring. Last night, over dinner, there was a question: what would it take to stop?",ask={
        L("Stop what?","out","stop"),{"Why tell me?",to="me"},{"Tell your boss to ask me.",to="me"}}},
    me={say="Because you're the only one who hasn't got a cousin in it. And because I'm the one who drives the boss home, and I'm tired of the radio being off.",ask={
        L("Stop the raids, you mean?","out","stop")}},
    stop={say="All of it. The corners, the funerals. If it gets out that I said this, I'm the next funeral. Let me take it back to the boss. Give it a day.",ask={
        {"Take it back. I'll listen.",act="leave",note="Give it a day"}}},
})
add("out2",{
    open={say="I asked. You've got two questions to answer. Would you leave our dead alone? And would you come if we called? I'm to bring back exactly what you say.",ask={
        L("I've never bothered the dead.","outtwo","dead"),L("Depends who's calling.","outtwo","call"),{"What do I get?",to="get"}}},
    get={say="We stop coming for your places. All of us. You'd get a night's sleep. The boss said to say it like that: a night's sleep.",ask={
        L("Then the answer's yes to both.","outtwo","dead")}},
    dead={say="I'll say it in your voice. I've been practicing it. Tomorrow, or the day after. Find one of us standing around. It might be me.",ask={{"I'll look for you.",act="leave",note="Give it a day"}}},
    call={say="Ha. The boss will like that. That's almost word for word what the boss would say. Find one of us tomorrow. It might be me.",ask={{"I'll look for you.",act="leave",note="Give it a day"}}},
})
add("out3",{
    open={say="It's yes. If you'll say yes. {gang} won't raid you again. If you take one of our places, it's over, and nobody will ever ask twice. That's all of it.",ask={
        {"Then it's yes.",lead="outend",act="pact",note="No more raids from them",tone="lead",to="yes"},
        {"Why should I believe you?",to="why"},
        {"No. I'm not finished with you.",lead="outend",act="enemy",note="They'll hold a grudge",to="no"}}},
    why={say="You shouldn't. But the boss slept last night. I heard the snoring from the car. Nobody can fake that.",ask={
        {"Then it's yes.",lead="outend",act="pact",note="No more raids from them",tone="lead",to="yes"},
        {"Snoring's not enough.",lead="outend",act="enemy",note="They'll hold a grudge",to="no"}}},
    yes={say="I'm going to turn the radio on, driving home. I don't even care what's playing.",ask={{"Turn it up.",act="leave"}}},
    no={say="Then I'll leave it off. You know, I'd told my mother. I shouldn't have told her.",ask={{"No. You shouldn't.",act="leave"}}},
})
return list
