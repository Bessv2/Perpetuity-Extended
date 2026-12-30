-- What John texts about besides the job itself. Extended's own words.
-- A chat is {what he writes, {your answer, his reply, more answers...}, ...}.
-- when: only then. Nothing here may claim something about the game that the
-- game does not know. Those texts live in tips, and are only used when true.
local T={}
T.chats={
    {"I bought a plant for the office. It is plastic. I have been watering it for a week.",
        {"Does it know?","It hasn't complained. That puts it ahead of my last three assistants."},
        {"Why?","Routine. People notice when a man stops watering things."}},
    {"Do you keep a diary?",
        {"No","Good. That was the right answer."},
        {"Yes","Then leave me out of Thursday.",{"What happened Thursday?","Exactly."}}},
    {"A man sat next to me on the bus and told me everything. Everything. I didn't even ask.",
        {"What did you do?","I gave him my seat. He will need the rest."},
        {"You take the bus?","Nobody remembers a man on a bus. And you wouldn't believe what I save on parking."}},
    {"I have been told that I text like a lawyer.",
        {"You do","I charge less, and I only send one letter."},
        {"Who told you that?","A lawyer."}},
    {"If you had to leave town tonight, what would you take?",
        {"My car","They look for the car first. Take someone else's."},
        {"Cash","Sensible. Small bills. Large ones make people sentimental."},
        {"Nothing","I knew I hired you for a reason.",{"Are we leaving town?","You aren't."}}},
    {"The bakery on my street has started putting olives in things.",
        {"Monsters","I have their names. Say the word."},
        {"I like olives","I will pretend the signal dropped.",{"John","The signal dropped."}}},
    {when="night","You are awake. So am I. Only one of us gets paid for it.",
        {"Can't sleep?","I sleep very well. It's other people who stopped."},
        {"Go to bed, John","You first. I like to see the lights go out."}},
    {when="morning","Good morning. I have had two coffees and one regret.",
        {"What regret?","The second coffee."},
        {"Morning, John","See? Manners. They cost nothing, and still I keep a list.",{"What list?","You are on the good one."}}},
    {"My dentist asked what I do. I told him I work in vacancies.",
        {"Did he buy it?","He asked if I was hiring. I looked at his hands. No."},
        {"Smooth","He finished very quickly after that."}},
    {"Somebody returned a coat to me today. It wasn't my coat. There was a very good sandwich in it.",
        {"Did you eat it?","I am a professional. Yes."},
        {"Whose coat was it?","A man with excellent taste in sandwiches and terrible taste in pockets."}},
    {"Do you believe in luck?",
        {"Yes","Keep believing. It steadies the hand."},
        {"No","Good. I have billed for it several times."}},
    {"I am naming the new letter opener. Suggestions?",
        {"Kevin","Kevin it is.",{"How is Kevin?","Sharp. Quiet. A model employee."}},
        {"You name them?","One grows attached. Not to people."}},
    {when="sites","I drove past one of your places. The sign is crooked.",
        {"I'll fix it","Don't. Crooked is honest advertising."},
        {"Which one?","If I told you, you would only fix the one."}},
    {when="crew","One of your people called me sir. I was across the street, in a hat.",
        {"How did they spot you?","The hat."},
        {"I'll have a word","Please do. Thank them for me."}},
    {when="rich","You have been doing well. Have you considered a hobby?",
        {"This is my hobby","Then I have been overpaying you."},
        {"Like what?","Fishing. You sit still, say nothing, and something dies. You'd be a natural."}},
    {"An honest question. How am I as an employer?",
        {"Best I've had","I have seen your references. That isn't the compliment you think it is."},
        {"You're terrifying","Thank you. I have been working on it."},
        {"Pay me more","There it is. I had ten dollars on that."}},
    {"The weatherman promised sunshine again. The last one did that too. He has moved since.",
        {"Moved where?","Away."},
        {"John...","He is fine. He does traffic now."}},
    {"I have given up exclamation marks. My doctor says it's helping.",
        {"Good for you","It is. Thank you."},
        {"Good for you!!!","Please. My heart."}},
    {"There is a cat outside my window. It looks at me as if it knows.",
        {"Feed it","I did. Now there are two of them, and they both know."},
        {"It does know","Then it's the only witness I have ever liked."}},
    {"Somebody carved JOHN WAS HERE into a bench by the beach. I wasn't.",
        {"Suspicious","I agree. I have bought the bench."},
        {"There are lots of Johns","Fewer than there were."}},
    {"Do you read the terms and conditions?",
        {"Never","That explains a great deal."},
        {"Always","A lie, but you had it ready. I respect that."}},
    {"I had my fortune told. She gave me my money back.",
        {"Bad news?","For someone."},
        {"Ask her again","She has closed the shop."}},
    {"What is your position on hats?",
        {"In favor","You have risen in my estimation. I would tip mine, but I need it."},
        {"Overrated","Then you have never had to leave a restaurant quickly."}},
    {when="evening","I am having dinner alone. The waiter keeps asking whether someone is joining me.",
        {"Is someone?","He was. He has been held up. Permanently, I'm told."},
        {"Want company?","Kind of you. No. Order something nice, and sit where I can't see you."}},
    {"My nephew wants to be an influencer. I told him I have been one for years.",
        {"What did he say?","He asked how many followers I have. I said none that I haven't noticed."},
        {"You have a nephew?","Everyone has a nephew. It explains the van."}},
    {"I tried one of those apps that count your steps. It asked if I was all right.",
        {"Were you?","Eleven flights of stairs. I was fine. The man ahead of me wasn't."},
        {"Walk more","I pay you to walk."}},
    {"Settle something for me. Is it rude to leave a funeral early?",
        {"Yes","Then I was rude. The guest of honor didn't object."},
        {"Depends whose","I knew you would understand."}},
    {"I have two tickets to the opera, and I need one seat to stay empty. Do you follow?",
        {"Not really","Good. Then neither will he."},
        {"I can be an empty seat","That's the nicest thing anyone has offered me all week."}},
    {when="veteran","I counted. You have now closed more of my files than the man before you.",
        {"What happened to him?","He asked what happened to the man before him."},
        {"Do I get a raise?","You get a better pen. It's in the mail."}},
    {"Autocorrect changed a name in one of my letters today. I caught it in time.",
        {"Whose name?","Nobody you know. A very lucky dentist."},
        {"That's terrifying","It is. Always proofread."}},
    {"If anyone asks, I was with you on Tuesday.",
        {"Doing what?","Bowling. You lost.",{"I never lose","You dropped the ball on your foot. It was painful to watch. Learn the story."}},
        {"Which Tuesday?","All of them, to be safe."}},
    {"They have raised the price of stamps again. This is how wars start.",
        {"Use email","And let strangers read it? I use good paper. It burns."},
        {"I can steal you some","I don't condone theft. The ones with the birds, if you can."}},
    {"I passed a mirror today and didn't recognize the man in it. Excellent.",
        {"Were you in disguise?","I was in a cardigan."},
        {"Get some sleep","That's what he said."}},
    {"You never ask how I am.",
        {"How are you?","Fine. There. That wasn't so hard."},
        {"How are you really?","...Fine. Don't do that again."}},
    {"A young man tried to sell me life insurance on the street. I let him finish.",
        {"Did you buy it?","No. I gave him three names. He should be quick."},
        {"Leave him alone","I did. He looked like somebody's favorite."}},
    {"Someone has left a review of me online. Two stars.",
        {"What did it say?","Punctual, but left without saying good-bye."},
        {"Out of how many?","That's what keeps me up at night."}},
}
-- When you write first, and too often.
T.enough={
    "I have used up my conversation for today. Ask me something useful.",
    "I am counting something. Later.",
    "You are chatty when you're bored. Go and be bored near someone else.",
}
T.since={"Since you ask.","How thoughtful.","Bored, are we? Very well."}
-- He says good-bye when one sitting fills the conversation.
T.bye={
    "My thumb hurts. Put the phone away, then write to me again.",
    "That's enough for one sitting. Put the phone away and look where you are going.",
}
T.taken={"Good.","I hoped you would say that.","Then we have an arrangement.","Splendid.","I'll tell the client."}
T.asking={
    "I have my coat on and one hand on the filing cabinet. Is it done?",
    "It has gone quiet out there. Is that you?",
    "I am holding a very expensive pen over a very short list. Well?",
    "The client has called twice. What do I tell them?",
}
T.heard={
    "Never mind. I heard it from a man who heard it from a waiter.",
    "You needn't answer. It's already in the papers.",
    "I'll take that as a yes. The silence is very convincing.",
}
-- Your second way of saying it, and his answer. Which one fits is decided by
-- what happened.
T.report={
    perfect={"It's done. Nobody saw a thing.","I know. That's how I know it was you."},
    bystanders={"It's done. It got messy.","So I gather. Thank you for saying it before I had to."},
    seen={"It's done. Somebody saw me.","Then we will both be hoping for a bad memory."},
    stars={"It's done. The police showed up.","They do that. Next time, leave them nothing to do."},
    slow={"It's done. It took a while.","I noticed. I have read a whole newspaper."},
    fair={"It's done. More or less.","I'll be reading the \"less\" part closely."},
}
T.spared={{"They had a reason","They always do. I keep the reasons in a separate drawer."},{"It won't happen again","It will. You are kinder than you look. Don't let it get around."}}
T.sold={{"It was a good offer","I'm sure it was. I'll remember what you cost."},{"You'd have done the same","I would have asked for more."}}
T.waiting={
    "I am still waiting for your answer about {name}. {name} doesn't know that yet.",
    "A letter with your name on it is getting cold. {name}. Yes or no will do.",
    "I don't like to push. {name}. I am pushing.",
}
T.stalled={
    "{name} is having a lovely, uninterrupted day. I find that upsetting.",
    "I looked out of the window, and {name} was still alive. Metaphorically. How is it going?",
    "No rush. But {name} has started making plans for next week.",
}
T.stalledAnswers={{"On my way","I'll put the kettle on."},{"I got held up","By whom? Never mind. Don't tell me in writing."}}
T.tips={
    raid={"Mind your door. {family} are coming to {place} at {time}. That gives you {wait}.","A man ordered bolt cutters and dinner for eight. {family}, headed for {place} at {time}. You have {wait}."},
    plan={"You didn't hear it from me. {family} plan to visit {place} at {time}. Not your place, not your problem. Possibly your opportunity.","{family} have picked a target: {place}, {time}. I would bring popcorn."},
    war={"{family} are at {place} right now, settling something loudly. Both sides will be tired afterward.","Avoid {place}, unless you enjoy noise. {family} are redecorating."},
    empty={"{family} have nobody running {place} at the moment. An empty chair is such an invitation.","There is a vacancy at {place}. {family} haven't filled it yet. You know how I feel about vacancies."},
    stock={"Your {what} at {place} is nearly up to the ceiling. It won't sell itself. Look under Runs.","I don't judge, but there is no room left for {what} at {place}. Someone should take a drive."},
    heat={"I heard your car described on a police radio. Quite accurately. Give the deliveries a rest.","The police have opinions about your driving. Let the runs cool off for a while."},
    supplier={"My supplier is at {place} with more than he can carry. He'll lend you a load. Look under Runs.","You strike me as someone with an empty trunk. My supplier is at {place}. Look under Runs."},
}
T.nothing={
    "Nothing worth a stamp. It's almost peaceful. I don't care for it.",
    "Not a word. Either everyone is behaving, or everyone is hiding.",
    "All quiet. I checked twice, the second time with binoculars.",
}
T.thanks={"Don't mention it. I mean that.","You would do the same. I hope.","It's in my interest that you keep breathing."}
T.gps={"Done. Drive like a citizen.","It's on your map. Try to arrive as if by accident."}
T.nogps="The map won't have it just now. Try again in a minute."
T.coming={"{money} reaches BuckMe at nine. Act surprised.","Payday at nine. {money}. Don't spend it anywhere with cameras.","{money} at nine o'clock. I do love a punctual sum."}
T.landed={"{money} has landed. Buy something sensible. Or don't. I'm not your mother.","The bank says you're {money} better off. The bank didn't ask why. I like the bank.","{money}, as agreed. It's a pleasure doing business with someone who's still around."}
T.payAnswers={{"Pleasure doing business","It is, isn't it? Most people only say so once."},{"That's all?","There's a line for complaints. It goes around the block, and nobody in it is moving."}}
T.payday={"{money}. 9 AM. I have never been late, and I have never been thanked.","{money} at 9 AM. It's in the envelope. The envelope is a metaphor."}
T.broke={"Pay for what? Do something first.","There's nothing waiting for you. That's easily fixed."}
return T
