-- Targets 31 to 40. Same shape as scenetargets, which adds the endings.
-- J quotes John's letter, L teaches a lead, D asks what they would pay.
local function J(line,to) return {line,note="From John's letter",to=to} end
local function L(line,lead,to,need) return {line,lead=lead,to=to,need=need} end
local function D(line) return {line,note="Hear the offer",tone="money",to="deal"} end
return {
    {name="Bernard Bell",nodes={
        open={say="Hold that end, would you? Lovely. No, higher. You've done this before, or you've done something with your arms up.",ask={
            J("You sell news of what I'm about to do.","advance"),{"Why hide a penny?",to="penny"},{"Put the paste down.",to="paste"}}},
        penny={say="So whoever strips it knows when we were here. I've found one from 1911. I said good morning to it. You've not come about pennies.",ask={
            {"Someone says you sell tomorrow.",to="advance"},D("I might have. How many have you got?")}},
        paste={say="Then it'll dry crooked, and that'll be the last thing I did. All right. What does it say I've done?",ask={
            {"That you sell what hasn't happened.",to="advance"},D("What would you pay to finish the wall?")}},
        advance={say="I line rooms with old newspaper first. This office sends its own. I read it as I go, everyone does. Some of it's dated next month.",ask={
            L("What did next month say?","wallpaper","notices"),
            L("Was it about Marsh?","wallpaper","marsh","lead:declared"),
            {"And you sold it.",to="sold"}}},
        sold={say="I showed it to a fellow in a cafe. He bought my lunch. If that's selling, I've sold it, and it was soup.",ask={
            L("What did it say, Bernard?","wallpaper","notices"),D("And what else have they bought you?")}},
        notices={say="Funeral notices. Set, printed and pasted up, with the names in and a gap for the day. One of them was mine. I'd like to see how this wall comes out.",ask="ending"},
        marsh={say="Funeral notices, for people on a list. With a gap for the day. You've seen the list? One of the notices was mine. I'd like to see how this wall comes out.",ask="ending"},
        deal={say="{deal}. Mostly not pennies. I've kept back one of this year's.",ask="ending"}},
        free="You keep the penny. This year's. Put it behind something.",
        paid="Somebody'll strip it one day and wonder who stopped halfway.",
        again="It's dried. A bit crooked. You can see where I was talking to you."},
    {name="Amir Saad",nodes={
        open={say="Stand away from the tray. If you knock over the lowercase e, neither of us will ever be home for dinner.",ask={
            J("You priced a man's fear.","fear"),{"You know people by their writing?",to="hand"},{"There's no dinner tonight.",to="dinner"}}},
        hand={say="My daughters, yes. Leila crosses a t as if she's closing a door. I'd know yours. You press too hard. What did you come to read?",ask={
            {"A proof that went to the wrong firm.",to="fear"},D("A check, ideally.")}},
        dinner={say="Then they'll set a place anyway. They're like that. You speak like something I've set in type before. Say it, and I'll tell you the page.",ask={
            {"You set a price on my fear.",to="fear"},D("Set me a number instead.")}},
        fear={say="Page two. I know that line. I set it. I set all of them. They come to me as forms, with a space where the name goes.",ask={
            L("Forms? The letters are forms?","proofs","forms"),
            L("Written in four hands first?","proofs","hands","lead:drafts"),
            {"You're lying to stay alive.",to="lying"}}},
        lying={say="I am trying to stay alive. I'm not lying to do it. Yours has a drop of ink on the second line. They all do. It's a crack in my capital J.",ask={
            L("Then who sends you the words?","proofs","forms"),D("What did they pay you to set it?")}},
        forms={say="They come by messenger. A person, a kindness, an accusation, a space. I thought it was a novel. I've been waiting to see how it ends. Let me go home.",ask="ending"},
        hands={say="You've seen the drafts! Then they gave up on handwriting and came to me. A person, a kindness, an accusation, a space. I thought it was a novel. Let me go home.",ask="ending"},
        deal={say="{deal}. It's by the word. The kindnesses are the same price as the rest.",ask="ending"}},
        free="Leila will ask who you were. I'll say you had a heavy hand and lifted it.",
        paid="Then I'll set something for nothing tonight. A menu. We'll have a menu.",
        again="You pressed less hard on the door that time."},
    {name="Aaron Croft",nodes={
        open={say="If it's got a sticker with somebody's name on it, I keep that. Kids forget who they were. What've you got?",ask={
            J("Someone's paid for more than one turn.","turns"),{"You keep the stickers?",to="stickers"},{"Game over, Aaron.",to="over"}}},
        stickers={say="Got a wall of them. DANNY, do not touch. Danny's about forty now. He came in once and just stood there. So who's mad at me?",ask={
            {"A customer still paying for one turn.",to="turns"},D("What would you trade for the wall?")}},
        over={say="Ha. You know it always asks you if you want to continue. There's a little countdown and everything. What'd I do?",ask={
            {"You sold a turn that won't end.",to="turns"},D("Put a coin in, then.")}},
        turns={say="That's not me, that's the cartridge. An office had me copy it. Free game for kids. It asks stuff between levels, and it won't let you quit till you tell it.",ask={
            L("What does it ask?","turns","asks"),
            L("How long before anyone would notice?","turns","notice","lead:survey"),
            {"You copied it anyway.",to="copied"}}},
        copied={say="Two hundred of them. I play-tested it. I got to level nine and it asked me when my mom goes to bed. I turned it off at the wall.",ask={
            L("What else did it want to know?","turns","asks"),D("What'd they pay you for two hundred?")}},
        asks={say="Who lives with you. Who's sick. Do grown-ups cry about money. It's a survey with a jump button. I've got a patch that lets them quit. Let me mail it.",ask="ending"},
        notice={say="Yeah! Who'd notice, who's sick, do grown-ups cry about money. It's a survey with a jump button. I've got a patch that lets them quit. Let me mail it.",ask="ending"},
        deal={say="{deal}. It's got a level nine kind of feeling. Take it.",ask="ending"}},
        free="Got you a sticker. I wrote your thing on it. It says DO NOT TOUCH.",
        paid="No continues, huh. That's all right. That's how the old ones were.",
        again="The countdown got to one. You pressed something, though."},
    {name="Douglas Fenn",nodes={
        open={say="Say 'fifty-five.' Go on. Good, they're yours. You'd be amazed who lies about it.",ask={
            J("A second mouth is making claims.","mouth"),{"You sign them on the inside?",to="sign"},{"I came to shut one.",to="shut"}}},
        sign={say="Where the tongue goes. D.F., very small. My patients say it's rough for a week, and then they'd miss it. Nobody else knows that. Who told you?",ask={
            {"The insurer who's paying twice.",to="mouth"},D("Somebody with a price.")}},
        shut={say="They all come to do that, in a manner of speaking. I've always tried to make it comfortable. Is this about the duplicate set?",ask={
            {"Tell me about the duplicate.",to="mouth"},D("What would you pay to keep talking?")}},
        mouth={say="I was asked for a second set. Same man, same bite. I said, has he lost them? They said, no, he'll need to be found with them.",ask={
            L("Found where?","teeth","found"),
            L("As A. Marsh?","teeth","marsh","lead:register"),
            {"And you made them.",to="made"}}},
        made={say="I made them. I also moved my initials to the wrong side. If anybody ever looks properly, they'll know that mouth isn't his.",ask={
            L("Who were they for, Douglas?","teeth","found"),D("And what does a spare mouth cost?")}},
        found={say="In whoever they burn. So one man can be dead, and paid for, and still sign things on Monday. I'd like to tell somebody with a badge. May I?",ask="ending"},
        marsh={say="So he's got a name. They're for whoever they burn. Then he's dead, and paid for, and still signing things on Monday. I'd like to tell a policeman. May I?",ask="ending"},
        deal={say="{deal}. It's the price of the second set. I never could enjoy a meal on it.",ask="ending"}},
        free="Say 'thank you.' No, properly, I'm listening to the th. There. Perfect.",
        paid="Say 'nothing.' Yes. That one's always clear.",
        again="Fifty-five. You said it on the way in. I heard you."},
    {name="Stefan Ruiz",nodes={
        open={say="Do you have your receipt? I'm legally required to ask, and then I'm legally allowed to sigh.",ask={
            J("You turn a cancellation into an order.","cancel"),{"Best insult this week?",to="insult"},{"I'm returning you.",to="return"}}},
        insult={say="A lady called me a drawer that won't shut. I had it framed. You've got a good face for one. Go ahead, I collect them.",ask={
            {"You can't even cancel properly.",to="cancel"},D("How about a refund, then?")}},
        ["return"]={say="Is there anything wrong with me, or did you just change your mind? Sorry. It's a dropdown.",ask={
            {"You cancel things that come back.",to="cancel"},D("Store credit. How much?")}},
        cancel={say="I do weekends for a mail house. A card came in: please cancel this name. I'm good at that, so I canceled it. Monday the system sent it out as two.",ask={
            L("Two of what?","cancel","two"),
            L("Two letters? The printed ones?","cancel","forms","lead:proofs"),
            {"Then cancel those.",to="cancelall"}}},
        cancelall={say="I tried! Four. It's the only order I've ever seen that takes no personally. So I stopped touching it, and now I'm the one who did it.",ask={
            L("What was being ordered, Stefan?","cancel","two"),D("And what's my processing fee?")}},
        two={say="Two people. It was a name and an address and a date. I'd gotten somebody else put on it by trying to help. I'd like to go and warn them. Please.",ask="ending"},
        forms={say="With the ink spot, yes. I got somebody else put on it by trying to help. I still have both addresses. I'd like to go and warn them. Please.",ask="ending"},
        deal={say="{deal}. It's exact change. I'm good at exact change.",ask="ending"}},
        free="Your request has been approved. I've never once got to say that and mean it.",
        paid="No returns on that. Sorry. Policy.",
        again="You're next. You're also the only one in line."},
    {name="Caleb Warren",nodes={
        open={say="You're not Mrs. Dunn. It's fish pie, if you're hungry. I always do one over in case somebody's got company.",ask={
            J("You leave meals nobody eats.","meals"),{"You loosen all the lids?",to="lids"},{"I'm the company.",to="company"}}},
        lids={say="Half a turn. If you do it all the way, they know. They'd rather think they did it. What brings you to the back of my van?",ask={
            {"Meals signed for by nobody.",to="meals"},D("What's the round worth to you?")}},
        company={say="Then you'll want the pie hot. You don't look like you've eaten since something happened. Go on. What have I done?",ask={
            {"You deliver to a closed mouth.",to="meals"},D("You could pay me to skip it.")}},
        meals={say="Nine stops, nobody answers. I leave it on the step, and next day it's still there. I told the office. They said keep going, and could I do Sundays.",ask={
            L("Why feed an empty house?","meals","smoke"),
            L("Do those houses have a film playing?","meals","film","lead:reels"),
            {"So you're paid to pretend.",to="pretend"}}},
        pretend={say="I guess so. I still wave at the window. I'd feel stupid if somebody was there and I hadn't.",ask={
            L("What are the meals for, Caleb?","meals","smoke"),D("What do Sundays pay?")}},
        smoke={say="So the street sees somebody's being looked after. Then nobody asks where the old man went. I kept the nine names. I've four hot ones left. Can I go?",ask="ending"},
        film={say="The birthday one! I thought they had a lot of kids. It's so nobody asks where the old man went. I kept the nine names. I've four hot ones left. Can I go?",ask="ending"},
        deal={say="{deal}. It's Sundays. I'd been putting it toward a warmer.",ask="ending"}},
        free="Take the spare. I've done the lid. You won't even notice.",
        paid="It's okay. I'll wrap them in a blanket. They hold heat, blankets.",
        again="It's still warm. I checked. I had a feeling."},
    {name="Isaac Moore",nodes={
        open={say="Shh. Put your ear there. Hear anything? No? That's three nights' work, that nothing.",ask={
            J("The room gets smaller while he sleeps.","room"),{"You sleep beside the cradles?",to="sleep"},{"I heard a squeak.",to="squeak"}}},
        sleep={say="On the floor. If it's going to complain, it'll do it about four in the morning, same as anybody. What are you up for?",ask={
            {"A room that shrinks.",to="room"},D("What would you pay to get back to sleep?")}},
        squeak={say="You did not. That was your shoe. A man with loud shoes who came quietly. This'll be about the wall.",ask={
            {"Tell me about the wall.",to="room"},D("How much to not hear about it?")}},
        room={say="He's right. It does. I built the wall on a track, and somebody moves it an inch a night. I was told it was so a sick man could reach things.",ask={
            L("What's behind the wall?","room","behind"),
            L("Is this the office with the painted lamps?","room","lamps","lead:window"),
            {"And you billed by the inch.",to="inch"}}},
        inch={say="I billed for the wood. I went back to stop it, and the track was greased. That's not somebody helping. That's somebody in no hurry.",ask={
            L("What's on the other side, Isaac?","room","behind"),D("And what does an inch pay?")}},
        behind={say="Another room, just the same. A bed, a desk, a letter half written. As if they're getting the next one ready. I took the pin out of the track. Let me go.",ask="ending"},
        lamps={say="Behind them, yes. And behind his wall is another room, just the same: bed, desk, a letter half written. For the next one. I took the pin out. Let me go.",ask="ending"},
        deal={say="{deal}. It's lumber money. I was going to build her something with drawers.",ask="ending"}},
        free="Walk out on the left side. The left boards don't talk.",
        paid="It'll be a plain one, then. Babies don't look at the drawers.",
        again="Quarter past four. Told you. That's when everything complains."},
    {name="Dario Acosta",nodes={
        open={say="Don't drink that one. That one's fine, actually. It's just that it's tomorrow's, and I'm particular.",ask={
            J("You forced a man to take his sample back.","sample"),{"What are the blue jars for?",to="jars"},{"I'm not thirsty.",to="dry"}}},
        jars={say="My wife roots cuttings in them. The whole kitchen goes blue at five o'clock. I'm not supposed to take them. Is that what this is?",ask={
            {"No. It's a sample you gave back.",to="sample"},D("It could be. What would you pay?")}},
        dry={say="People always say that right before they tell me something about a well. Go on.",ask={
            {"You poured one down a man's throat.",to="sample"},D("Yours has run out. Make an offer.")}},
        sample={say="I put it in his hand and said, then you drink it. He'd dirtied it himself. Clean well, and he wanted a paper saying poison.",ask={
            L("Why fail a clean well?","well","price"),
            L("So the house would sell cheap?","well","cheap","lead:rooms"),
            {"You made him drink it?",to="drink"}}},
        drink={say="No. He looked at it, and he put it down, very gently. That's when I knew what was in it, and that he'd have let a family have it.",ask={
            L("What was the paper for, Dario?","well","price"),D("What did he offer you to sign?")}},
        price={say="A bad well takes a third off a house. Forty wells on that road failed last year. I retested. All sweet. I've got the numbers at home, on the blue jars.",ask="ending"},
        cheap={say="A third off. That's right. Forty wells on that road failed, and I retested, and they're all sweet. I've got the numbers at home, on the blue jars.",ask="ending"},
        deal={say="{deal}. He left it on the table under the glass. I dried it on the line.",ask="ending"}},
        free="Next time you're by, I'll give you a cutting. You just need a window.",
        paid="Good. It never did smell right.",
        again="You look thirsty now. That's all right. That one there. It's a good one."},
    {name="Terrence Shaw",nodes={
        open={say="B4 sticks. You've got to hit it here, like you're sorry. There. And check the return, there's usually a dime.",ask={
            J("You get paid when a mourner hits back.","second"),{"You leave the dimes?",to="dimes"},{"I'm the one hitting back.",to="hit"}}},
        dimes={say="It's four dollars a week, and people walk off thinking today's the day. Cheapest thing I do. What do you need, somebody lose something?",ask={
            {"Somebody lost someone. You got paid.",to="second"},D("I need more than a dime.")}},
        hit={say="Oh. Okay. Then you got an envelope out of one of mine. I'm sorry for your loss. I mean it, I say it every time, and I never got to say it to anyone.",ask={
            {"What envelopes?",to="second"},D("How much is in them?")}},
        second={say="I stock what they send. Hospital machines, funeral homes. Behind D7 there's an envelope with a name in it: who did it. It's not always who did it.",ask={
            L("Then why give them a name?","commission","loop"),
            L("Did one say he'd confessed?","commission","film","lead:captions"),
            {"And they go after him.",to="after"}}},
        after={say="Some do. Then I get a second check with a thank-you note. I thought it was for restocking. I thought I was really good at restocking.",ask={
            L("Who gains when they do?","commission","loop"),D("How big is the second check?")}},
        loop={say="Somebody dies, somebody goes to jail, that's two houses for one envelope. I pulled forty of them. They're in the truck, with the pretzels. Let me burn them.",ask="ending"},
        film={say="It had a picture from it! Then one's dead, one's in jail, and that's two houses for one envelope. I pulled forty. They're in the truck. Let me burn them.",ask="ending"},
        deal={say="{deal}. A lot of it's dimes. I'm sorry. I can get you a bag.",ask="ending"}},
        free="Check the return on your way out. Go on. I didn't, but check.",
        paid="Then I'm out of dimes for a bit. People'll think it's them.",
        again="It gave you two. It does that when it likes somebody."},
    {name="Dennis Lowe",nodes={
        open={say="Tell me if this is too loud. TELL ME IF. Oh, good, you flinched. Your ears are lovely. Sit down.",ask={
            J("You put a wire in an unborn child.","wire"),{"What do couples whisper?",to="whisper"},{"I'll stand.",to="stand"}}},
        whisper={say="Filth. I tell them to. Forty years married, he hasn't heard her in ten, and that's the first thing he gets back. You ought to see his face.",ask={
            {"Someone else is listening too.",to="wire"},D("What would you pay to hear it again?")}},
        stand={say="You've got your weight on the back foot. People do that when they don't want to hear something. Neither do I. Go on.",ask={
            {"It's about a listening device.",to="wire"},D("Then let's talk about money, softly.")}},
        wire={say="It was a heartbeat monitor. For her belly, so he could hear it at work. I built it. Then I noticed it was sending to two places.",ask={
            L("Where was the second?","listening","second"),
            L("To a closet with a pipe in it?","listening","closet","lead:tube"),
            {"You could have switched it off.",to="off"}}},
        off={say="It's the only thing he had of the child. So I left it on, and I sat up nights and talked over it. Weather, mostly. I gave them weather.",ask={
            L("Who was listening, Dennis?","listening","second"),D("What did they pay for a heartbeat?")}},
        second={say="An office. They wanted to know if there'd be an heir. It's a girl. I haven't told a soul but you. I'd like to go switch it off now. I know how to do it kindly.",ask="ending"},
        closet={say="A closet! That's the echo. They wanted to know if there'd be an heir. It's a girl. I haven't told a soul but you. I'd like to go switch it off, kindly.",ask="ending"},
        deal={say="{deal}. It's in the box the monitor came in. It ticks. That's only the box.",ask="ending"}},
        free="Whisper something on your way out. Go on. I'll hear it.",
        paid="PARDON? No. I heard you. It's just a thing I say.",
        again="I heard the car. Then I heard you sit in it."},
}
