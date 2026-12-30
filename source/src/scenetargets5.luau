-- Targets 41 to 50. Same shape as scenetargets, which adds the endings.
-- J quotes John's letter, L teaches a lead, D asks what they would pay.
-- Norman Voss runs it all. He never learns who John is, and nor do you.
local function J(line,to) return {line,note="From John's letter",to=to} end
local function L(line,lead,to,need) return {line,lead=lead,to=to,need=need} end
local function D(line) return {line,note="Hear the offer",tone="money",to="deal"} end
return {
    {name="Lucien Jean",nodes={
        open={say="Quietly, they're sleeping. The shirts. I know how it sounds. You fold a sleeve badly and it looks like somebody fell.",ask={
            J("Five sizes, one name, every Monday.","heat"),{"What does a sleeping shirt look like?",to="fold"},{"I'm here to wake you.",to="wake"}}},
        fold={say="Like so. One arm over, as if it's got nothing to get up for. My wife's nightgown was the first I did that way. What did you bring me?",ask={
            {"A question about five shirts.",to="heat"},D("Nothing. What have you got for me?")}},
        wake={say="I'm up at four every day. If you wanted to surprise me, you should've come at noon. Which shirt is it?",ask={
            {"All five of them. Every Monday.",to="heat"},D("The one with money in the pocket.")}},
        heat={say="Five white shirts, every Monday, in five sizes. One name on the ticket. Four years, and not once has he come in to say which one fits.",ask={
            L("Whose shirts are they?","shirts","marsh"),
            L("They're for room nine, aren't they?","shirts","nine","lead:register"),
            {"So it isn't one man.",to="nobody"}}},
        nobody={say="No. You learn a man by his collar. These are five men, and each one wears it for an hour. Long enough to sign something, I'd say.",ask={
            L("Whose name's on the ticket?","shirts","marsh"),D("What do they pay for clean?")}},
        marsh={say="A. Marsh. I sewed a label in one, to see. It came back on a different man, on the news, being arrested. They're a uniform. Let me finish these.",ask="ending"},
        nine={say="How'd you know? I sewed a label in one. It came back on a man on the news, being arrested. Not a guest, you see. A uniform. Let me finish these.",ask="ending"},
        deal={say="{deal}. It's in a pocket. It's always in a pocket.",ask="ending"}},
        free="Leave your coat a minute. No? Then do up that button. You'll feel better.",
        paid="They won't notice. They're good sleepers.",
        again="Still asleep, all of them. You came in softly that time."},
    {name="Owen Frost",nodes={
        open={say="Sit, sit. Strong chin or a kind one? Same price. You'd be surprised how few people take their own.",ask={
            J("You drew one man three ways.","face"),{"I'll take my own.",to="own"},{"Draw your own, Owen.",to="yours"}}},
        own={say="Then you're the third this year. Hold still. You've been told something about me, it's right there, between the eyebrows.",ask={
            {"The police got three faces for one man.",to="face"},D("Draw me a number.")}},
        yours={say="I can't. I've tried. I always give me my dad's. All right. I've stopped drawing. Who's cross?",ask={
            {"A man you drew three times.",to="face"},D("He'd settle, for a price.")}},
        face={say="The police sent me three people who'd seen him. One said tall. One said kind. The third drew the chin in the air, and it was a different chin.",ask={
            L("So who did you draw?","face","crowd"),
            L("Was he in a row of men on some steps?","face","steps","lead:portrait"),
            {"Then you drew three strangers.",to="three"}}},
        three={say="I drew whoever they were afraid of. You can tell. They all shut their eyes to describe him, and nobody does that for a stranger.",ask={
            L("What did the three have in common?","face","crowd"),D("And they paid you each time?")}},
        crowd={say="Lay them over each other and there's nobody. The lines cancel. I don't think there's a man. I think there's a chair, and they take turns. May I pack up?",ask="ending"},
        steps={say="In the middle! I lay the drawings over each other and there's nobody, the lines cancel. I think there's a chair, and they take turns. May I pack up?",ask="ending"},
        deal={say="{deal}. Three portraits. I never could spend it, it felt like it was watching.",ask="ending"}},
        free="Here. I gave you your own chin. It suits you, now.",
        paid="I'd have drawn you kinder than that. I did, look.",
        again="Your face has moved. That's good. They do, if you use them."},
    {name="Hector Blas",nodes={
        open={say="Hear that? That's a '48. Two rings and a cough. It's telling you good evening.",ask={
            J("You keep the proof in a jar.","drop"),{"You know them all by ear?",to="ear"},{"It rings for you.",to="you"}}},
        ear={say="My father's shop had a '31. When he died I sold everything but the bell. What have I got that's worth coming out at this hour?",ask={
            {"A cent off every sale.",to="drop"},D("You tell me. Open the drawer.")}},
        you={say="Then it's flat. Nothing rings right for that. Go on. Is it the cent?",ask={
            {"It's the cent.",to="drop"},D("It's a lot of cents. How many?")}},
        drop={say="I didn't put them in. I take them out. There's a gear in every machine on this coast that keeps back a cent a sale. I've got a jar of those gears.",ask={
            L("Where did the cents go?","cent","account"),
            L("To the same single account?","cent","clock","lead:clock"),
            {"Then why are you in trouble?",to="blame"}}},
        blame={say="Because it stopped. For two years nobody missed a cent coming in, only going out. That's how you find a thief. You fix the clock and see who's late.",ask={
            L("Who was late, Hector?","cent","account"),D("What's a jar like that worth?")}},
        account={say="An account in the name of an office. It doesn't sell houses. It keeps them. Six thousand, all empty. A cent at a time. Let me go and wind my bell.",ask="ending"},
        clock={say="You found the account! It doesn't sell the houses. It keeps them. Six thousand, all empty, a cent at a time. Let me go and wind my bell.",ask="ending"},
        deal={say="{deal}. It'll be heavy. It's how they come.",ask="ending"}},
        free="Listen on your way out. If it coughs, that's goodbye.",
        paid="No sale. That's a key, on the old ones. It says so on a little flag.",
        again="I heard the door. It's a good door. No bell, though."},
    {name="Wesley Banks",nodes={
        open={say="Hang on. Snail. There you go, buddy. All right, what can I do you for? You're standing on the center line.",ask={
            J("You painted a road into the sea.","miles"),{"You stop for every snail?",to="snail"},{"End of the road, Wesley.",to="road"}}},
        snail={say="Paint lasts six years. A snail gets about two. Doesn't seem right to leave him in it. You didn't pull over for that, though.",ask={
            {"I pulled over for your mileage.",to="miles"},D("What would you pay to keep moving?")}},
        road={say="Can't be. I haven't put the bar down. There's supposed to be a white bar. What's this about?",ask={
            {"You painted a road that isn't there.",to="miles"},D("Paint me an offer.")}},
        miles={say="I paint what's on the sheet. Eleven miles, straight, past the last house and down the boat ramp. I stopped at the water. They said bill for the rest.",ask={
            L("Why paint a road to nowhere?","lane","map"),
            L("Do the trucks from the orchard use it?","lane","trucks","lead:scales"),
            {"And you billed it.",to="billed"}}},
        billed={say="I did. I've got a boy in school. I put it down as marine. Nobody at the county ever asked me what marine meant.",ask={
            L("Who sent the sheet, Wes?","lane","map"),D("How much is eleven miles?")}},
        map={say="An estate office. Once it's painted it goes on the map, and once it's on the map, the houses are in the way. I'd like to go black it out. I've got the paint.",ask="ending"},
        trucks={say="Fruit trucks, two a night, no lights. Once it's painted it's on the map, and then the houses are in the way. I'd like to go black it out. I've got the paint.",ask="ending"},
        deal={say="{deal}. It's the wet part. The dry part I'd earned.",ask="ending"}},
        free="Watch your feet going back. He's by the cone. He's making good time.",
        paid="Okay. Okay. Wait till he's across, would you, before you pull out?",
        again="He made it. Took him the whole time you were gone."},
    {name="Raymond Abel",nodes={
        open={say="Sit down, there's a stool. Visiting hours are long and the news is slow. What floor is yours on?",ask={
            J("There's a floor that has no button.","town"),{"The stool's a kind thought.",to="stool"},{"Going down, Raymond.",to="down"}}},
        stool={say="People don't cry in the ward. They wait till the doors shut. Forty seconds, four floors. I slowed it down a bit. Who are you here for?",ask={
            {"You. It's about a floor.",to="town"},D("You. What's in your toolbox?")}},
        down={say="Everything I fix goes down. The trick's in the coming back up. All right. You've heard about the button.",ask={
            {"Tell me about the button.",to="town"},D("What does it cost to go back up?")}},
        town={say="They had me add a stop. Between two and three. I said there's nothing there. I opened the doors, and there were porches. Lights on. A street.",ask={
            L("Who lives there?","floor","people"),
            L("The people from the empty houses?","floor","suppers","lead:meals"),
            {"You put in the button.",to="button"}}},
        button={say="With no number. You have to hold it. I tell myself somebody'd have to want to. But I've seen them bring folks up in chairs, and hold it for them.",ask={
            L("Who, Raymond?","floor","people"),D("What did they pay for the button?")}},
        people={say="Old folks. They think they're home. It's their own porches, moved, every board. One asked me for the time and I didn't know. I've got the key. Let me go get them.",ask="ending"},
        suppers={say="So that's where they went. They think they're home. It's their own porches, moved, every board. I've got the key. Let me go and get them.",ask="ending"},
        deal={say="{deal}. I've been leaving it on the stool. Nobody'll take it.",ask="ending"}},
        free="I'll hold the doors. I've got a good long arm for it. Go on.",
        paid="Doors closing. That's what she says, the voice. She's always so sure.",
        again="You took the stairs. I don't blame you."},
    {name="Grant Carver",nodes={
        open={say="From the stomach, not the throat. Again. Oh, you're not my five o'clock. Pity. You've got a chest on you.",ask={
            J("You teach people to cry on the phone.","gap"),{"What's the traffic light for?",to="light"},{"Sing for me, Grant.",to="sing"}}},
        light={say="Red to green, one note. My best is the whole of the long red by the bridge. My pupils time me. They think it's for them. What did you come to learn?",ask={
            {"What you teach on the telephone.",to="gap"},D("How long you can hold onto money.")}},
        sing={say="I'd rather breathe. It's underrated. You've not come for the scales. Someone's told you about my telephone class.",ask={
            {"They have.",to="gap"},D("They've told me it pays well.")}},
        gap={say="An office sends me people. They want to cry on the phone and stop, and cry again, so a mother will send money in the quiet bit. I taught them the quiet bit.",ask={
            L("What do they say in between?","interval","words"),
            L("While the caller hears a woman hum?","interval","hum","lead:tune"),
            {"You knew what it was for.",to="knew"}}},
        knew={say="By the third pupil. They'd all learned the same line, and none of them ever sang it for pleasure. That's how you know it's a job.",ask={
            L("What was the line?","interval","words"),D("And your fee, by the hour?")}},
        words={say="'I'm all right, but they want it today.' All of them, word for word. A mother rang me to ask was it real. I'd like to ring them all and say no. May I?",ask="ending"},
        hum={say="Yes! And over it: 'I'm all right, but they want it today.' All of them, word for word. I'd like to ring the mothers and say it was a lesson. May I?",ask="ending"},
        deal={say="{deal}. An hour's an hour. I used to be proud of that.",ask="ending"}},
        free="From the stomach. 'Goodbye.' Oh, that's lovely. You've been wasting that.",
        paid="And rest. That's written in the music, too. It's called a rest.",
        again="The light's been green twice. You missed them both."},
    {name="Ira Cohen",nodes={
        open={say="Which is better, one or two? One. Or two. There's no wrong answer, everybody thinks there is.",ask={
            J("You made glasses that don't shine.","mirror"),{"Who are the needles for?",to="father"},{"I can see you fine.",to="see"}}},
        father={say="My father. He sewed for sixty years, he can't see the eye now, and he won't say so. So I thread twelve and leave them where he'd have left them. And you?",ask={
            {"Someone who doesn't want to be seen.",to="mirror"},D("What would you pay to thread twelve more?")}},
        see={say="No, you're squinting. You're seeing what somebody told you to. Sit. What did they tell you?",ask={
            {"That your lenses hide who's reading.",to="mirror"},D("That you've got savings.")}},
        mirror={say="He asked for lenses that don't shine back. So people wouldn't see who was reading, only what was read. I ground five pairs. Five prescriptions, one name.",ask={
            L("Five people, one name?","glasses","five"),
            L("They take turns in one chair.","glasses","chair","lead:face"),
            {"Who picked them up?",to="who"}}},
        who={say="A different man each time, and each one signed the same. The signatures were perfect. I wish my father's hand were that steady.",ask={
            L("What do they read with them, Ira?","glasses","five"),D("What did the five of them pay?")}},
        five={say="Small print. Names. One left his list in the case. I read it. Mine was on it, and everyone on it had made one little thing for that office. Can I go home?",ask="ending"},
        chair={say="That's it exactly. One left his list in the case. I was on it. Everyone on it had made one little thing for that office. My father's waiting. Can I go?",ask="ending"},
        deal={say="{deal}. Five pairs. I'd hidden it in the drawer with the wrong lenses.",ask="ending"}},
        free="Two. Two's better. You stopped squinting.",
        paid="It's a little blurry from here. That's all right. I know the way.",
        again="One, you go. Two, you came back. Interesting. Most people don't."},
    {name="Maurice Dean",nodes={
        open={say="Mind the chairs. The ushers are sixteen and they stack like they're angry. Show's over, friend. You missed it.",ask={
            J("You turn out the lights on a street.","dark"),{"You stay to help them?",to="chairs"},{"One more scene.",to="scene"}}},
        chairs={say="Nobody ever claps for the chairs. So I do, a little, when they're done. You can take that end if you like. What're you after?",ask={
            {"One minute of darkness.",to="dark"},D("The box office.")}},
        scene={say="I've lit a lot of men who stood where you're standing. You want it from the side. It makes them look like they thought about it.",ask={
            {"You sold somebody the dark.",to="dark"},D("I could think about it. For money.")}},
        dark={say="It's one minute. The whole street, not the stage. A phone rings, I drop the breaker, I bring it up. When it's light again, somebody's not there.",ask={
            L("Who comes for them?","dark","both"),
            L("Is it the street they painted?","dark","street","lead:lane"),
            {"You never looked?",to="looked"}}},
        looked={say="I looked once. I brought it up a bit early. There was a man getting into a car, very polite, holding the door for somebody. I couldn't see who for.",ask={
            L("Who was driving?","dark","both"),D("What's a minute worth?")}},
        both={say="A car, always the same one. The gangs keep the street clear for it. The one who's going has had a letter, saying wait outside. I want to leave the lights on. Let me.",ask="ending"},
        street={say="With the fresh lines, yes. The gangs keep it clear for the car. The one who's going has had a letter, saying wait outside. I want to leave the lights on. Let me.",ask="ending"},
        deal={say="{deal}. It's by the minute. I never knew who to give it back to.",ask="ending"}},
        free="Go out by the front. I'll bring the house lights up. You ought to have that once.",
        paid="Then that's the blackout. You wait for it. People always clap too early.",
        again="You didn't clap. Good. It isn't finished."},
    {name="Tomas Prado",nodes={
        open={say="Push down till it clicks. No, till you hear it. That's it. You've done it! Oh. Where's your baby?",ask={
            J("You drive people who don't come back.","three"),{"You teach all the fathers?",to="fathers"},{"There's no baby, Tomas.",to="none"}}},
        fathers={say="They shake. Big men. I say, my car's a wreck, you can't make it worse. And then they laugh, and then it clicks. So who's having the baby?",ask={
            {"Nobody. It's about your passengers.",to="three"},D("I'm expecting money.")}},
        none={say="Then you're the other sort of nervous. You want to sit? The passenger seat's good. The back one I don't use now.",ask={
            {"Why not the back?",to="three"},D("I want you to buy me off.")}},
        three={say="They told me it was vacations. Old folks, one bag each. A man rode up front every time. Lovely manners, he did their belts for them. I never drove one of them home.",ask={
            L("What did the man look like?","passenger","man"),
            L("Did all the streetlights go out?","passenger","dark","lead:dark"),
            {"You never asked?",to="asked"}}},
        asked={say="Once. He said they liked it so much there, they'd stopped writing letters. I wanted to believe that. I've cleaned that back seat a hundred times.",ask={
            L("Who was he, Tomas?","passenger","man"),D("How well did he tip?")}},
        man={say="A good coat, a soft voice. He trains people, he said. He buys them lunch on the first day. He bought me mine. I'll tell anyone who asks. I've a father due at six. May I?",ask="ending"},
        dark={say="All of them! For a minute. And there he was, holding the door. He trains people, he said. He buys them lunch on the first day. I've a father due at six. May I?",ask="ending"},
        deal={say="{deal}. Every fare, and a tip. He folded it so neatly.",ask="ending"}},
        free="Belt on. I don't care how short the drive is. Wait. There. Click.",
        paid="All right. Could you shut that door? No, the back one. Thank you. I never like to.",
        again="You left the door open. I shut it. I always check that one now."},
    {name="Norman Voss",spare="Eat your lunch, Norman.",kill="First day's over, Norman.",
        nodes={
        open={say="You must be new. Sit down, I've ordered for two. I always do the first day. What have they told you?",ask={
            J("You had lunch with every one of them.","told"),{"I'm not new.",to="new"},
            {"You trained everybody on the list.",to="list",need="lead:glasses"}}},
        new={say="No? You've the look. Tired, polite, a letter in your pocket. That's all the application there is. Have the soup.",ask={
            {"What happened to the others?",to="told"},D("What's the pay like?")}},
        told={say="It's only fair to say. Each did one small job for the office. A seal, a wall, a song. Done well, too. And then the name goes on a list, so nobody can join them up.",ask={
            {"Who's it all for, Norman?",to="client"},
            L("And if somebody did join them up?","training","joined","lead:clock"),
            {"You didn't send me. Somebody else did.",to="sent"}}},
        list={say="Lunch with every one of them. Len paid for his own. They'd each made one small thing, and none of them knew about the rest. You've met them all, though.",ask={
            {"So who is A. Marsh?",to="client"},L("I've joined them up. Now what?","training","joined")}},
        sent={say="Then there is somebody. We found a warm chair once, and a cup of tea. I'd have liked to buy him lunch. I'd have asked him how he picked you.",ask={
            {"And who is A. Marsh?",to="client"},D("And what do I get for leaving?")}},
        client={say="A. Marsh, and that's whoever's turn it is. I made him up over a sandwich. The gangs bring the money, he buys the houses, and you can't arrest a name.",ask={
            L("And what happens to me?","training","joined"),D("Then what's my silence worth to it?")}},
        joined={say="Then I offer them a job. I'd offer you one. You're good at this, you're tired, and I don't suppose anybody thanks you. You can say no. Nobody's tried it.",ask="ending"},
        deal={say="{deal}. It's the lunch budget. I'd been saving it for somebody who said no.",ask="ending"}},
        free="Well. That's a first. Then I'll tell the next one there was somebody who got up and left.",
        paid="Expenses. Yes. You'd have done well here. I'm sorry about that.",
        again="I kept your place. Your soup, too. I think you'd better decide while it's warm."},
}
