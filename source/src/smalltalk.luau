-- What John texts about besides the job itself. Extended's own words.
-- He is careful, polite and dry, and he takes no pleasure in the killing. He
-- has no clients, never says who he is and never sees everything.
-- A chat is {what he writes, {your answer, his reply, more answers...}, ...}.
-- when: only then. Nothing here may claim something about the game that the
-- game does not know. Those texts live in tips, and are only used when true.
local T={}
T.chats={
    {"I bought a plant for the office. It is plastic. I have been watering it for a week.",
        {"Does it know?","It hasn't complained. I'm taking that as a good sign."},
        {"Why?","I like to look after something that will be fine either way."}},
    {"I have eleven screens in front of me and I still can't find my glasses.",
        {"On your head?","...Thank you."},
        {"Check the cameras","I did. I saw a tired man looking for his glasses."}},
    {"A man on the bus told me everything about his life today. I hadn't asked. For once, I hadn't looked, either.",
        {"What did you do?","I listened. It's a different thing from listening in. I'd forgotten."},
        {"You take the bus?","Always. Nobody remembers the man by the window."}},
    {"Do you ever wonder what I know about you?",
        {"Sometimes","Less than you fear. More than your bank."},
        {"What do you know?","That you slow down for dogs. It counted in your favor."},
        {"Not really","Good. It would only make you walk strangely."}},
    {"If you had to leave town tonight, what would you take?",
        {"My car","They look for the car first. Take the bus."},
        {"Cash","Small bills. And a sweater. Everyone forgets the sweater."},
        {"Nothing","I said that once. I miss a photograph.",{"Whose?","Another time."}}},
    {"The bakery on my street has started putting olives in things.",
        {"Monsters","I thought so, too. I have written a letter. A polite one."},
        {"I like olives","I will pretend the signal dropped.",{"John","The signal dropped."}}},
    {when="night","You are awake. So am I. One of us should set an example.",
        {"Can't sleep?","I'm watching a street where nothing is happening. It's my favorite program."},
        {"Go to bed, John","In a minute. There is one light still on, and I'd like to see it go out."}},
    {when="morning","Good morning. Nothing happened last night to anyone on my list. I wanted to tell somebody.",
        {"That's good news","It is. It never makes the papers."},
        {"Morning, John","Have breakfast. That isn't surveillance, only advice."}},
    {"My dentist asked what I do. I said I work with cameras.",
        {"Did he buy it?","He asked me to photograph his daughter's wedding. I'm considering it."},
        {"It's true","That's the trouble with it. I dislike telling the truth by accident."}},
    {"I saw a boy find a wallet today. He looked around for a long time, and then he took it to a policeman.",
        {"That's nice","I watched it four times."},
        {"You're going soft","I hope so. It's a job that could make a man go the other way."}},
    {"Do you believe in coincidence?",
        {"Yes","I envy you. It must be very restful."},
        {"No","Nor do I. I used to. I have a drawer full of them."}},
    {"I have worn the same hat for nine years. I'm told it makes me look suspicious.",
        {"It does","Then it's working. People remember the hat, and never the man."},
        {"Who told you that?","A child, at a crossing. Children notice everything. Nobody asks them."}},
    {when="sites","I drove past one of your places. The sign is crooked.",
        {"I'll fix it","Leave it. A place that looks too neat gets looked at."},
        {"Which one?","The one with the crooked sign."}},
    {when="crew","One of your people held a door for me today. They had no idea who I was.",
        {"I'll thank them","Please don't. They'd start looking for me. But I was glad."},
        {"Which one?","I'd rather not say. They were being kind, and it shouldn't cost them anything."}},
    {when="rich","You have more than you need these days. I noticed because I notice everything.",
        {"Any suggestions?","Tip well. Waiters see more than I do, and nobody ever thanks them."},
        {"I earned it","You did. I only mean that it's a good time to be careful. Money makes a person easy to find."}},
    {"May I ask how I'm doing? As the person who sends you places.",
        {"You're all right","That's more than I expected. Thank you."},
        {"You worry too much","Yes. It's most of what I do."},
        {"Pay me more","I pay you out of my own pocket. It isn't a deep one."}},
    {"I don't have a machine that tells me things. People always imagine a machine.",
        {"What do you have?","Cameras, a radio, and a few people who owe me a favor. And a great deal of coffee."},
        {"You should build one","I've thought about it. I don't trust anything that never gets tired."}},
    {"There is a cat outside my window. It looks at me as if it knows.",
        {"Feed it","I did. Now there are two of them, and they both know."},
        {"Knows what?","That I'm the one who's being watched, for a change."}},
    {"Somebody carved JOHN WAS HERE into a bench by the beach. I wasn't.",
        {"Lots of Johns","So I tell myself. I've been back twice to look at it."},
        {"Is that your real name?","It's what I sign."}},
    {"What is your position on hats?",
        {"In favor","I would tip mine, but then you'd see my face."},
        {"Overrated","You've never had to cross a street with nine cameras on it."}},
    {when="evening","I'm having dinner alone. The waiter keeps asking whether somebody is joining me.",
        {"Want company?","That's kind. It's better for both of us if you never know which table."},
        {"Is somebody?","No. But I ask for the second chair. It's a habit."}},
    {"I tried one of those apps that count your steps. Do you know what they do with the steps?",
        {"What?","They sell them. I know, because I bought some."},
        {"Delete it","I did. Then I deleted yours. You're welcome."}},
    {"Somebody I was watching for a year has moved away. He never did anything wrong. I rather miss him.",
        {"Send him a card","And sign it how?"},
        {"You need a hobby","This was the hobby. The other part is the job."}},
    {when="veteran","You've done a good many of these with me now. I want you to know that I read every file twice before I write to you.",
        {"I believe you","Good. If you ever stop, tell me. That matters more than the job."},
        {"Ever been wrong?","Yes. That's why it's twice."}},
    {"Autocorrect changed a name in one of my letters today. I caught it.",
        {"Whose name?","A florist's. She'll never know. I had to go and sit down."},
        {"That's terrifying","It is. It's why I'd like you to look at a person before you decide."}},
    {"I passed a mirror today and didn't recognize the man in it.",
        {"In disguise?","In a cardigan."},
        {"Get some sleep","That's what he said."}},
    {"You never ask how I am.",
        {"How are you?","Fine. There. That wasn't so hard."},
        {"How are you really?","Tired. A little less so, since you asked."}},
    {"Somebody I know once told everybody that something bad was coming. She was right. Nobody did anything.",
        {"Did you?","I wrote a letter. I have written better ones since."},
        {"What happened?","Not today, if you don't mind."}},
    {"I taught myself to read lips. Most people talk about lunch.",
        {"Anything good?","A man told his dog that he was proud of it. I wrote it down."},
        {"Creepy","Yes. I try to remember that. It keeps me polite."}},
    {"There's a phone booth near the marina that still works. I call it now and then, to see who picks up.",
        {"Who picks up?","Yesterday, a woman who was lost. I could see where she was. I gave her directions."},
        {"Why?","Because when a phone rings, somebody ought to answer."}},
    {"I have been teaching myself chess. Against myself. I keep seeing it coming.",
        {"Who's winning?","The one who's had more sleep."},
        {"Play someone else","I'd have to tell them my name."}},
    {"They have put up a new camera on my corner. A very good one.",
        {"Is that bad?","Not at all. It has a much better view than mine. I'm using it already."},
        {"Smile","I waved. Old habit."}},
    {"I found out today that my neighbor has been worried about me. She thinks I'm lonely.",
        {"Are you?","I have four hundred cameras. ...That isn't an answer, is it?"},
        {"Say hello","I did. She gave me soup. I don't know what the next step is."}},
    {"Would you rather know something terrible, or not know it?",
        {"Know","Yes. I thought you'd say that. It's why I wrote to you."},
        {"Not know","Then I'm sorry about all the letters."}},
    {"I used to have an ordinary job. I had a mug with my name on it.",
        {"What did it say?","My name. That's why I can't show you the mug."},
        {"Do you miss it?","The mug, yes."}},
    {"A pigeon has been sitting on one of my cameras for three days. I have a street I can't see.",
        {"Move the pigeon","I sent a man. He says there's an egg."},
        {"What if you miss something?","Then I'll have missed it for a good reason. That's new for me."}},
    {when="night","If you're out, there's fog on the bridges tonight more often than not. Drive as if I were your mother.",
        {"Yes, mom","I asked for that."},
        {"I'm a good driver","I have footage."}},
}
-- When you write first, and too often.
T.enough={
    "I'm in the middle of something. A gray van. I'll be here later.",
    "Let me look at this screen for a while. Ask me again soon.",
    "I like that you ask. Give me a little time, though.",
}
T.since={"Since you ask.","That's kind of you.","I have a minute."}
-- He says good-bye when one sitting fills the conversation.
T.bye={
    "Put the phone away for a moment, then write to me again. I like to keep these short.",
    "That's enough for one sitting. Put the phone away and look where you're going.",
}
T.taken={"Thank you.","I hoped you would.","I'll be watching the roads.","Good. Be careful.","All right. Look at him before you decide anything."}
T.asking={
    "I've lost sight of you. Are you all right? Is it done?",
    "It has gone quiet out there. Is that you?",
    "I can't see that corner from here. Tell me how it went.",
    "I'd rather hear it from you than from the police radio. Is it done?",
}
T.heard={
    "It's all right. I heard it on the police radio.",
    "You needn't answer. I saw you leave.",
    "I'll take that as a yes. Get some rest.",
}
-- Your second way of saying it, and his answer. Which one fits is decided by
-- what happened.
T.report={
    perfect={"It's done. Nobody saw a thing.","I know. I was looking, and even I nearly missed you."},
    bystanders={"It's done. It got messy.","I saw. Those people weren't on any list of mine. Please don't let it happen again."},
    seen={"It's done. Somebody saw me.","I have the camera on that street. The witness is another matter. Stay away for a while."},
    stars={"It's done. The police showed up.","I heard every word of it on the radio. They have your car wrong, luckily."},
    slow={"It's done. It took a while.","I'd rather you were late than careless."},
    fair={"It's done. More or less.","Then it's done. We'll do the rest better next time."},
}
T.spared={{"They had a reason","Then I missed something. Thank you for looking closer than I did."},{"It won't happen again","I hope it does, if it's right. That's why I send a person."}}
T.sold={{"It was a good offer","I'm sure it was. They paid with somebody else's money. Remember that."},{"You'd have done the same","No. But I've never had to stand in front of one of them. I'll think about that."}}
T.waiting={
    "I'm still waiting to hear from you about {name}. If it's no, that's all right. I only need to know.",
    "{name} is going about the day as usual. So are the people being hurt by it. Yes or no?",
    "I don't like to push. But {name} won't stop unless somebody does something.",
}
T.stalled={
    "{name} is still out there. Is something wrong?",
    "I've been watching for you near {name}, and I can't see you. How is it going?",
    "No rush. I'd only like to know that you're all right. {name} hasn't gone anywhere.",
}
T.stalledAnswers={{"On my way","Good. I'll keep an eye on the road."},{"I got held up","These things happen. Take the time you need."}}
T.tips={
    raid={"Mind your door. I've been listening to {family}, and they are coming to {place} at {time}. That gives you {wait}.","I believe {family} are heading for {place} at {time}. You have {wait}. I would like to be wrong."},
    plan={"{family} have been talking on the radio. They plan to hit {place} at {time}. It isn't your place, but I thought you should know.","{family} have picked somewhere: {place}, {time}. I'd stay clear, or I'd be there. You decide."},
    war={"{family} are fighting at {place} right now. I can hear it on two radios. Go around, or go carefully.","There's shooting at {place}. It's {family}. Both sides will be tired afterward."},
    empty={"I can't find anyone giving orders at {place}. {family} haven't filled the gap yet.","{family} have nobody running {place} at the moment. I've checked twice. That won't last."},
    stock={"I looked in on {place}. There's no room left for more {what}. Look under Runs when you have a moment.","Your {what} at {place} is nearly up to the ceiling. Anyone looking through a window would see it. Look under Runs."},
    heat={"I heard your car described on a police radio. Quite accurately. Give the deliveries a rest.","The police are paying attention to your driving. Let the runs cool off for a while."},
    supplier={"A supplier I keep an eye on is at {place} with more than he can carry. He'd lend you a load. Look under Runs.","You have an empty trunk, and there's a man at {place} with a full one. He owes me a favor. Look under Runs."},
}
-- Somebody is at one of your places right now.
T.attack={"{family} are at {place}, and that one is yours. You have about {time}.","They've come for {place}. It's {family}. You have about {time}, by my count."}
-- What the radio says about the gangs. {news} is already a whole sentence.
T.radio={"From the police radio: {news}","I thought you should know. {news}","{news} I've changed it on my map."}
T.nothing={
    "Nothing that I can see. I don't see everything, so stay awake.",
    "Not a word. Either everyone is behaving, or they've changed the radio channel.",
    "All quiet. I've checked twice. I'll check again.",
}
T.thanks={"You're welcome. Be careful.","You would do the same for me. You already do.","I'd rather warn you than read about you."}
T.gps={"Done. Drive carefully.","It's on your map. I'll watch the road for you."}
T.nogps="The map won't have it just now. Try again in a minute."
T.coming={"{money} reaches BuckMe at nine. You've earned it.","Payday at nine. {money}. Try not to spend it anywhere with good cameras.","{money} at nine o'clock. I like to be on time."}
T.landed={"{money} has landed. Buy yourself something sensible. Or something nice.","{money} is in your account. The bank didn't ask why. They never do. That's half of what's wrong with banks.","{money}, as agreed. Thank you for coming back each time."}
T.payAnswers={{"Pleasure doing business","It isn't business. But thank you."},{"That's all?","It's what I have. I'd pay more if I had more."}}
T.payday={"{money}. 9 AM. I have never been late.","{money} at 9 AM. It's already on its way."}
T.broke={"There's nothing waiting for you. I'll write when I have a name.","You're paid up. If you need something before then, tell me."}
T.look="All right. I'll check the cameras again. Give it a minute, then walk the area once more."
T.there="He's there. I can see him. Keep looking."
T.drop="You'd earn nothing, and I'd have to find another way to stop him. Are you sure?"
T.dropped="Then I'll find another way. I'll write when I have another name."
T.kept="Thank you. Take the time you need."
return T
