-- What John texts about besides the job itself. Extended's own words.
-- He is private, precise and a little fussy. He worries and changes the subject.
-- He has no clients, never says who he is and never sees everything. His list
-- gives him a name and nothing else. His history is in docs/CLAUDE_PROJECT_MAP.md.
-- A chat is {what he writes, {your answer, his reply, more answers...}, ...}.
-- when: only then. Nothing here may claim something about the game that the
-- game does not know. Those texts live in tips, and are only used when true.
-- Places need GTA's exact names, so that Real Florida Overhaul can rename them.
local T={}
T.chats={
    {"I bought a plant for the office. I've been watering it for a week. It's plastic.",
        {"How did you find out?","I read the label to see how much sun it wanted."},
        {"Keep watering it","I have been. I don't like to stop now, in front of it."}},
    {"I have eleven screens on and I can't find my glasses.",
        {"On your head?","Thank you. Please don't tell anyone."},
        {"Check the cameras","I did. There's footage of me putting them in the refrigerator."}},
    {"A man on the bus told me his whole life today. Two divorces and a boat.",
        {"What did you do?","I said I was sorry about the boat. He got quite emotional."},
        {"You take the bus?","Always. I've never had to give a bus driver my name."}},
    {"People seem to think there's a room full of blinking lights somewhere. It's one computer. It's on top of the refrigerator.",
        {"What does it do?","It reads toll cameras and phone bills and it gives me a name. I do the rest with a pencil."},
        {"Who built it?","The state did. For about four years I was on the payroll, so some of it's my fault.",
            {"What was it for?","Hurricanes. It was meant to find the people who couldn't get out in time, so somebody could send a bus."}}},
    {"I should explain about the list, if you have a minute.",
        {"Go on","The state's program was built for hurricanes. It got good at spotting anybody in trouble. They kept the bombs and threw the ordinary names away every night.",
            {"And you?","I kept a copy. Then I read it, which was worse."}},
        {"Not now","No, you're right. It's a sitting-down sort of story."}},
    {"Do you ever wonder what I know about you?",
        {"Sometimes","Less than your bank does. I at least feel bad about it."},
        {"What do you know?","Your name came up on my list once. I spent a month finding out why, and by then I'd got used to you."},
        {"Not really","Good. You'd only start walking oddly."}},
    {"If you had to leave Leonida tonight, what would you take?",
        {"My car","They look for the car first. There's a bus from Port Gellhorn at ten past six."},
        {"Cash","Small bills. And a sweater. Nobody down here ever thinks of a sweater."},
        {"Nothing","I said that once. There was a photograph I should have gone back for.",{"Whose?","A friend's. Ask me another time."}}},
    {"The bakery near me has started putting olives in things.",
        {"Monsters","I wrote to them. Two pages. I think I went on a bit about the bread."},
        {"I like olives","I'm going to pretend the signal dropped.",{"John","It's dropping again."}}},
    {when="night","You're up late. So am I, but I've got an excuse. I'm old.",
        {"Can't sleep?","I'm watching a street where nothing's happening. There's a raccoon. He's doing very well."},
        {"Go to bed, John","In a minute. Somebody's still got a light on and I'd like to see it go out."}},
    {when="morning","Good morning. Nobody on my list got hurt last night. I wanted to tell someone.",
        {"That's good news","It is. I made pancakes. They're terrible, but I made them."},
        {"Morning, John","Have some breakfast. A cafecito isn't breakfast, whatever they tell you in Little Cuba."}},
    {"My dentist asked what I do for a living. I panicked and said I work with cameras.",
        {"Did he buy it?","He wants me to photograph his daughter's wedding. It's in June. I've bought a tripod."},
        {"It's sort of true","That's the trouble. Now I have to remember it."}},
    {"I saw a boy find a wallet today. He looked up and down the street for ages, and then he took it to a policeman.",
        {"That's nice","I watched it four times. The policeman gave him a sticker."},
        {"You're going soft","I was never very hard. I just type in a serious way."}},
    {"I've had the same hat for nine years. I'm told it makes me look suspicious.",
        {"It does","Oh. I'd hoped you'd argue."},
        {"Who told you that?","A child in the checkout line, very loudly. I put back the melon and left."}},
    {when="sites","I went past one of your places today. The sign's crooked.",
        {"I'll fix it","Leave it, if you don't mind. I've got used to it, and it helps me find the place."},
        {"Which one?","The one with the crooked sign. I'm sorry. I couldn't resist."}},
    {when="crew","One of your people held a door for me today. They had no idea.",
        {"I'll thank them","Please don't, they'll start looking for me. It was a heavy door, too."},
        {"Which one?","I'd rather not say. I did go back and check they got home."}},
    {when="rich","You've got more in the bank than you need these days. I wasn't prying. All right, I was.",
        {"Any suggestions?","Tip your waiters. They see more than I do, and they're on their feet all day."},
        {"I earned it","You did. I'd just spread it around a bit. One big number makes people curious."}},
    {"Can I ask how I'm doing? At this, I mean. Sending you places.",
        {"Are we doing any good?","I count the people who weren't hurt. It's hard, because nothing happened to them. I keep a tally on the refrigerator."},
        {"You worry too much","Yes. I made a chart of it once, and that didn't help."},
        {"Pay me more","It comes out of my own pocket. I sold a company a long time ago and I've been living on soup since."}},
    {"There's a cat outside my window. It looks at me as if it knows.",
        {"Feed it","I did. There are two of them now, and they've both got the same look."},
        {"Knows what?","I don't know. I went through everything I've done since Tuesday."}},
    {"Somebody's carved JOHN WAS HERE into a bench at Ocean Beach. I wasn't.",
        {"Lots of Johns","That's what I keep telling myself. I've been back twice to look at it."},
        {"Is that your real name?","It's the one on the electric bill. No, wait. That one says Mr. Pointer."}},
    {when="evening","I'm out for dinner. The waiter keeps asking if somebody's joining me.",
        {"Want company?","That's kind. Better not, for your sake. But I've ordered two desserts now, so he'll stop asking."},
        {"Is somebody?","No. I booked for two as Mr. Setter and his wife. I think he feels sorry for me."}},
    {"I tried one of those apps that count your steps. Do you know what they do with the steps?",
        {"What?","They sell them. I know because I bought some."},
        {"Delete it","I have. I'd done three hundred and six, and that was a busy day."}},
    {"Somebody I'd been watching for a year has moved away. He never did a thing wrong. I miss him.",
        {"Send him a card","I got as far as choosing one. Then I couldn't think who to say it was from."},
        {"You need a hobby","I had one. It was him. He was building a deck."}},
    {when="veteran","You've done a lot of these for me now. I read every file twice before I write to you. I wanted you to know that.",
        {"I believe you","Thank you. If it ever looks like I've stopped, say so. I mean it."},
        {"Ever been wrong?","Yes. That's why it's twice. It used to be once."}},
    {"Autocorrect changed a name in one of my letters today. I caught it just in time.",
        {"Whose name?","A florist in Hamlet. She'll never know. I've ordered some flowers."},
        {"That's terrifying","I had to go and sit in the bathtub. This is why I like you to look at a person first."}},
    {"You never ask how I am.",
        {"How are you?","Fine, thank you. My back hurts. It's always hurt. That was all I had."},
        {"How are you really?","Tired. The frogs here start at two and they don't let up. It was nice of you to ask."}},
    {"Somebody I knew once told everybody that something bad was coming. She was right, and nobody did anything.",
        {"Did you?","I wrote a letter. One. I think about how short it was."},
        {"What happened?","Not today, if you don't mind. I'd started on the dishes."}},
    {"I've taught myself to read lips. Most people are talking about lunch.",
        {"Anything good?","A man on Ocean Beach told his dog he was proud of it. I don't know what the dog had done."},
        {"That's creepy","It is. I look away when it's private. I'm getting faster at telling."}},
    {"There's a pay phone by the marina that still works. I call it now and then to see who picks up.",
        {"Who picks up?","A lady yesterday, who was lost. I had her on a camera, so I gave her directions. She thought I was the phone company."},
        {"Why?","Somebody used to do it to me. I found it reassuring, once I'd stopped shaking."}},
    {"I've been playing chess against myself. I keep seeing it coming.",
        {"Who's winning?","Me. The other one's been sulking since Sunday."},
        {"Play someone else","I tried it online. A child in Ambrosia beat me in nine moves and called me sir."}},
    {"They've put up a new camera on my corner. It's a very good one.",
        {"Is that bad?","Not really. It's a lot better than mine, so I've been using it."},
        {"Smile","I waved at it. Then I had to go in and delete myself waving."}},
    {"My neighbor's worried about me. She thinks I'm lonely.",
        {"Are you?","I have four hundred cameras. I did say that to her out loud, and I don't think it helped."},
        {"Say hello","I did. She gave me soup. I have her bowl, and now I don't know what happens."}},
    {"I used to have a proper job. There was a mug with my name on it.",
        {"What did it say?","My name. So I can't show you the mug."},
        {"Do you miss it?","I miss the mug. I had a whole drawer of teaspoons, as well."}},
    {"There's a pigeon sitting on one of my cameras. It's been three days. I've got a street I can't see.",
        {"Move the pigeon","I sent a man up there. He says there's an egg."},
        {"What if you miss something?","I know. I've got somebody standing on that corner until it hatches. He's on twelve dollars an hour."}},
    {when="night","If you're out in this, mind the bridges. People drive on them at night as if they were by themselves.",
        {"Yes, mom","I walked into that one."},
        {"I'm a good driver","I have footage. We can go through it some time."}},
    {"An iguana fell out of a tree this morning and landed next to me. They do that when it's cold. I screamed.",
        {"Is it all right?","It warmed up and walked off. I stayed where I was for a bit."},
        {"Are you all right?","A man offered me his water. I've been thinking about moving north."}},
    {"Do you follow hurricanes at all? I've got nine of them in a binder.",
        {"Why a binder?","It was my job, a long time ago. I still can't throw out a good map."},
        {"I just board up","Good. And fill the bathtub. Everybody forgets about the bathtub."}},
    {"I had a boat once. I got rid of it off Key Lento one night, in a hurry.",
        {"What happened to it?","It sank. As far as the state knows, so did I. I got very wet and I lost a good shoe."},
        {"You fish?","No. I'd have been a lot more convincing if I had."}},
    {"I rented a storage unit today as a Mr. Whippet. The girl said it suited me.",
        {"Why always dogs?","You need a name you can remember when you're frightened. I grew up with dogs."},
        {"It does suit you","I wanted Mastiff. I don't think I could carry it off."}},
    {"I looked at the Grassrivers from above for an hour today. I was supposed to be checking an airstrip.",
        {"See anything?","Birds, mostly. And one man in an airboat, going around in circles and having a lovely time."},
        {"Find the airstrip?","Oh. No. I'll go back and do that now."}},
    {"If I got one of these wrong, would you tell me?",
        {"Yes","Good. The list gives me a name. It never tells me if they're the one who's going to get hurt, and I can only see so much from here."},
        {"Would you want to know?","I'd hate it. Tell me anyway, please."}},
    {"It's ninety-four degrees and the air conditioning has gone. I'm wearing a tie. I don't know why I'm wearing a tie.",
        {"Take it off","I've loosened it. Let's not go mad."},
        {"Call somebody","He's coming between eight and Thursday."}},
}
-- When you write first, and too often.
T.enough={
    "I'm in the middle of something. There's a gray van. Write to me in a bit.",
    "Let me look at this screen for a while. I'll be here later.",
    "I do like it when you write. I've just got soup on the stove. Give me a little while.",
}
T.since={"Since you ask.","Oh, hello.","I've got a minute.","I was just thinking about something."}
-- He says good-bye when one sitting fills the conversation.
T.bye={
    "I'd better stop, I've got something on the stove. Put the phone away for a moment and then write to me again.",
    "That's a lot of typing for me. Put the phone away for a bit. You're probably standing in a road.",
}
T.taken={"Thank you. I want this stopped.","I hoped you'd say that. There are people waiting for it to be over.","Good. The sooner it's stopped, the better. Be careful.","All right. Have a proper look at him before you decide anything.","Thanks. I'll have the radio on."}
T.asking={
    "I've lost sight of you. Are you all right? Is it done?",
    "It's gone quiet out there and I don't like it. Is it done?",
    "I can't see that corner from here. How did it go?",
    "I'd rather hear it from you than off the police radio. Is it done?",
}
T.heard={
    "No need to answer. I heard it on the police radio.",
    "It's all right, I saw you leave. I'll stop hovering.",
    "I'm taking that as a yes. Get some rest.",
}
-- Your second way of saying it, and his answer. Which one fits is decided by
-- what happened.
T.report={
    perfect={"It's done. Nobody saw a thing.","I know. I was looking for you, and I missed you."},
    bystanders={"It's done. It got messy.","I saw. Those people had nothing to do with it. Please, not again."},
    seen={"It's done. Somebody saw me.","I can do something about the camera on that street. I can't do anything about a person. Stay away for a while."},
    stars={"It's done. The police showed up.","I heard all of it. They've put out the wrong color for your car, so that's something."},
    slow={"It's done. It took a while.","I noticed. I'm not cross. I just had the kettle on and off about six times."},
    fair={"It's done. More or less.","I'll take it. We can talk about the less part another day."},
}
T.spared={{"They had a reason","Then I missed it. Thank you for looking closer than I did."},{"It won't happen again","I don't mind if it does. I send you because you can see their face and I can't."}}
T.sold={{"It was a good offer","I'm sure it was. It wasn't their money, though. I could tell you whose."},{"You'd have done the same","I'd like to think not. Then again, nobody's ever offered me anything. I'm hard to find."}}
T.waiting={
    "I haven't heard from you about {name}. If it's a no, that's fine. I'd have to find another way to stop it.",
    "{name} is having an ordinary day. The people on the other end of it aren't. Yes or no?",
    "I don't want to nag about {name}. This is me nagging.",
}
T.stalled={
    "{name} is still out there, and I'd like this over before anybody else gets hurt. Has something gone wrong?",
    "I've been looking for you near {name}, and I can't see you. How's it going?",
    "There's no rush with {name}. I only want to know that you're in one piece.",
}
T.stalledAnswers={{"On my way","Good. I'll stop refreshing the map."},{"I got held up","It happens. Take whatever time you need."}}
T.tips={
    raid={"I've been listening to {family}. They're coming to {place} at {time}, which gives you {wait}. Mind your door.","I think {family} are going to try {place} at {time}. You've got {wait}. I'd love to be wrong about this."},
    plan={"{family} won't stop talking on the radio. They're going to hit {place} at {time}. It isn't yours, but I thought you should know.","{family} have picked somewhere: {place}, {time}. I'd stay well clear. You might feel differently."},
    war={"{family} are fighting at {place} right now. I've got it on two radios and it's very loud. Go around, if you can.","There's shooting at {place}. {family} started it, or say they did. I'd stay off that road."},
    empty={"I can't find anybody giving orders at {place}. {family} haven't sorted out who's next.","{family} have nobody in charge at {place} just now. I listened for an hour, and it was mostly arguing."},
    stock={"I looked in on {place}. There's hardly any room left for {what}. Have a look under Runs when you can.","Your {what} at {place} is nearly up to the ceiling. You can see it from the street. Look under Runs, would you?"},
    heat={"I've just heard your car described on the police radio, and they got it right. I'd leave the deliveries alone for a while.","The police have taken an interest in your driving. Let the runs cool off for a bit."},
    supplier={"There's a man at {place} with more stock than he can carry. He'd lend you a load. It's under Runs.","Your trunk's empty, and I know a man at {place} whose isn't. He owes me a favor. Look under Runs."},
}
-- Somebody is at one of your places right now.
T.attack={"{family} are at {place}. That one's yours. You've got about {time}.","It's {family}, and they're at {place} now. I make it about {time} before you lose it."}
-- What the radio says about the gangs. {news} is already a whole sentence.
T.prospect={"I've got somebody for you, maybe. {name} is looking for work and didn't ask me what kind.","I came across {name} today. Out of work, turns up on time, doesn't owe anybody money. You don't get many of those.",
    "{name} has applied for nine jobs this month, and two of them were real. I thought of you."}
T.prospectNone={"Nobody I'd put my name to. It's not even my name, and I still wouldn't.","Not today. I'll write if somebody turns up."}
T.prospectYes={"{name} said yes. You'll find them in your crew.","{name} is in. They asked about dental. I changed the subject."}
T.prospectNo={"{name} said no. They'd never heard of you, I'm afraid.","{name} thought it over and took a job at a car wash. I'll keep looking."}
T.good={Cautious="Careful. Takes half the damage beside you, and keeps a site steady.",Loyal="Loyal. Hard to put down, and I couldn't find anyone who'd managed to buy them.",Bold="Bold. A good shot, and good at holding a site.",
    Hotheaded="Bit of a temper. Hits twice as hard.",Resourceful="Resourceful. Never runs out of ammo, and earns the most at a site."}
T.radio={"This was on the police radio. {news}","I thought you'd want to know. {news}","{news} I've just redrawn my map."}
T.nothing={
    "Nothing that I can see. I can't see everything, so don't take my word for it.",
    "Not a word. Either they're all behaving or they've changed the channel on me.",
    "All quiet. There was a long talk about sandwiches, and that was it.",
}
T.thanks={"You're welcome. Mind how you go.","You'd do the same for me. I'd have to tell you where I live first.","Any time. I'm always up."}
T.gps={"Done. Drive carefully.","It's on your map. I'll keep an eye on the traffic."}
T.nogps="The map won't take it just now. Try again in a minute."
T.coming={"{money} goes into BuckMe at nine. You've earned it.","Payday's at nine. {money}. Try not to spend it all in one place, especially if the place has cameras.","{money}, nine o'clock. I've set an alarm."}
T.landed={"{money} has landed. Buy yourself something sensible. Or something nice.","{money} is in your account. The bank never asked what it was for, and that bothers me every time.","{money}, as promised. Thank you for coming back each time."}
T.payAnswers={{"Pleasure doing business","I never know what to say to that. You, too."},{"That's all?","It's what I have. If the couch turns up any more, it's yours."}}
T.payday={"{money}, at 9 AM. I've never been late yet.","{money}, at 9 AM. It's already on its way."}
T.broke={"There's nothing owed to you just now. I'll write when I have a name.","You're all paid up. If you're short before the next one, tell me."}
T.look="All right, I'm going back through the cameras. Give me a minute and then walk around once more."
T.there="He's there. I'm looking right at him. Keep going."
T.drop="He'd still be out there, and I'd have to think of another way to stop him. There'd be no fee. Are you sure?"
T.dropped="All right. I'll think of something else. I'll write when I have another name."
T.kept="Thank you. Take whatever time you need."
return T
