-- Targets 41 to 50. Same shape as scenetargets, which adds the endings.
-- J quotes John's letter, L teaches a lead, D asks what they would pay.
-- Norman Voss ends the story of the clients. Nobody ends the story of John.
local function J(line,to) return {line,note="From John's letter",to=to} end
local function L(line,lead,to,need) return {line,lead=lead,to=to,need=need} end
local function D(line) return {line,note="Hear the offer",tone="money",to="deal"} end
return {
    {name="Lucien Jean",nodes={
        open={say="Quietly, they're sleeping. The shirts. I know how it sounds. You fold a sleeve badly and it looks like somebody fell.",ask={
            J("You stole the warmth from a shirt.","heat"),{"What does a sleeping shirt look like?",to="fold"},{"I'm here to wake you.",to="wake"}}},
        fold={say="Like so. One arm over, as if it's got nothing to get up for. My wife's nightgown was the first I did that way. What did you bring me?",ask={
            {"A complaint about one square.",to="heat"},D("Nothing. What have you got for me?")}},
        wake={say="I'm up at four every day. If you wanted to surprise me, you should've come at noon. Which shirt is it?",ask={
            {"The one that came back cold.",to="heat"},D("The one with money in the pocket.")}},
        heat={say="Five white shirts, every Monday. I iron them and they won't hold it. They come off the board cold. In four years there's never been a crease or a hair.",ask={
            L("Whose shirts are they?","shirts","marsh"),
            L("They're for room nine, aren't they?","shirts","nine","lead:register"),
            {"So nobody wears them.",to="nobody"}}},
        nobody={say="Somebody sweats in a shirt. That's how you know they're a person. These only get dusty at the shoulders. Like they've hung on a chair.",ask={
            L("Whose name's on the ticket?","shirts","marsh"),D("What does he pay for clean and cold?")}},
        marsh={say="A. Marsh. I sewed a label in one, to see. It came back on a different man, on the news, being arrested. They're a uniform. Let me finish these.",ask="ending"},
        nine={say="How'd you know? I sewed a label in one. It came back on a man on the news, being arrested. Not a guest, you see. A uniform. Let me finish these.",ask="ending"},
        deal={say="{deal}. It's in a pocket. It's always in a pocket.",ask="ending"}},
        free="Leave your coat a minute. No? Then do up that button. You'll feel better.",
        paid="They won't notice. They're good sleepers.",
        again="Still asleep, all of them. You came in softly that time."},
    {name="Owen Finch",nodes={
        open={say="Sit, sit. Strong chin or a kind one? Same price. You'd be surprised how few people take their own.",ask={
            J("You sold him his face three times.","face"),{"I'll take my own.",to="own"},{"Draw your own, Owen.",to="yours"}}},
        own={say="Then you're the third this year. Hold still. You've been told something about me, it's right there, between the eyebrows.",ask={
            {"You sold a man his own face.",to="face"},D("Draw me a number.")}},
        yours={say="I can't. I've tried. I always give me my dad's. All right. I've stopped drawing. Who's cross?",ask={
            {"A man you drew three times.",to="face"},D("He'd settle, for a price.")}},
        face={say="He'd never sit. He sent people to describe him. The first said kind. The second said tall. The third told me what my father looked like.",ask={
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
            J("You take a drop every time it rings.","drop"),{"You know them all by ear?",to="ear"},{"It rings for you.",to="you"}}},
        ear={say="My father's shop had a '31. When he died I sold everything but the bell. What have I got that's worth coming out at this hour?",ask={
            {"A cent off every sale.",to="drop"},D("You tell me. Open the drawer.")}},
        you={say="Then it's flat. Nothing rings right for that. Go on. Is it the cent?",ask={
            {"It's the cent.",to="drop"},D("It's a lot of cents. How many?")}},
        drop={say="I didn't put it in. I took it out. There's a gear in every machine on this coast that keeps back one cent a sale. I've got a jar of those gears.",ask={
            L("Where did the cents go?","cent","account"),
            L("To the same single account?","cent","clock","lead:clock"),
            {"Then why does he blame you?",to="blame"}}},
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
            J("You've claimed miles of ocean floor.","miles"),{"You stop for every snail?",to="snail"},{"End of the road, Wesley.",to="road"}}},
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
            J("There's a town in your elevator shaft.","town"),{"The stool's a kind thought.",to="stool"},{"Going down, Raymond.",to="down"}}},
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
            J("You sold the gap between two cries.","gap"),{"What's the traffic light for?",to="light"},{"Sing for me, Grant.",to="sing"}}},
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
        words={say="'He says you're next, but he can wait.' All of them, word for word. A mother rang me to ask was it real. I'd like to ring them all and say no. May I?",ask="ending"},
        hum={say="Yes! And over it: 'He says you're next, but he can wait.' All of them, word for word. I'd like to ring the mothers and say it was a lesson. May I?",ask="ending"},
        deal={say="{deal}. An hour's an hour. I used to be proud of that.",ask="ending"}},
        free="From the stomach. 'Goodbye.' Oh, that's lovely. You've been wasting that.",
        paid="And rest. That's written in the music, too. It's called a rest.",
        again="The light's been green twice. You missed them both."},
    {name="Ira Cohen",nodes={
        open={say="Which is better, one or two? One. Or two. There's no wrong answer, everybody thinks there is.",ask={
            J("You ground away a man's reflection.","mirror"),{"Who are the needles for?",to="father"},{"I can see you fine.",to="see"}}},
        father={say="My father. He sewed for sixty years, he can't see the eye now, and he won't say so. So I thread twelve and leave them where he'd have left them. And you?",ask={
            {"A customer without a reflection.",to="mirror"},D("What would you pay to thread twelve more?")}},
        see={say="No, you're squinting. You're seeing what somebody told you to. Sit. What did they tell you?",ask={
            {"That you took a man's reflection.",to="mirror"},D("That you've got savings.")}},
        mirror={say="He asked for lenses that don't shine back. So people wouldn't see who was reading, only what was read. I ground five pairs. Five prescriptions, one name.",ask={
            L("Five people, one name?","glasses","five"),
            L("They take turns in one chair.","glasses","chair","lead:face"),
            {"Who picked them up?",to="who"}}},
        who={say="A different man each time, and each one signed the same. The signatures were perfect. I wish my father's hand were that steady.",ask={
            L("What do they read with them, Ira?","glasses","five"),D("What's a man with no reflection pay?")}},
        five={say="Small print. Names. One left his list in the case. I read it. Mine was on it, and everyone on it had made one little thing for that office. Can I go home?",ask="ending"},
        chair={say="That's it exactly. One left his list in the case. I was on it. Everyone on it had made one little thing for that office. My father's waiting. Can I go?",ask="ending"},
        deal={say="{deal}. Five pairs. I'd hidden it in the drawer with the wrong lenses.",ask="ending"}},
        free="Two. Two's better. You stopped squinting.",
        paid="It's a little blurry from here. That's all right. I know the way.",
        again="One, you go. Two, you came back. Interesting. Most people don't."},
    {name="Maurice Dean",nodes={
        open={say="Mind the chairs. The ushers are sixteen and they stack like they're angry. Show's over, friend. You missed it.",ask={
            J("You sold the last second of dark.","dark"),{"You stay to help them?",to="chairs"},{"One more scene.",to="scene"}}},
        chairs={say="Nobody ever claps for the chairs. So I do, a little, when they're done. You can take that end if you like. What're you after?",ask={
            {"One second of darkness.",to="dark"},D("The box office.")}},
        scene={say="I've lit a lot of men who stood where you're standing. You want it from the side. It makes them look like they thought about it.",ask={
            {"You sold the dark to both sides.",to="dark"},D("I could think about it. For money.")}},
        dark={say="It's one second. The whole street, not the stage. A phone rings, I drop the breaker, I bring it up. When it's light again, somebody's not there.",ask={
            L("And who else pays for it?","dark","both"),
            L("Is it the street they painted?","dark","street","lead:lane"),
            {"You never looked?",to="looked"}}},
        looked={say="I looked once. I left it a half second short. There was a man getting into a car, very polite, holding the door for somebody. I couldn't see who for.",ask={
            L("Who else pays for that second?","dark","both"),D("What's a second worth?")}},
        both={say="The one who's going pays, too. To be taken. They've had a letter, they're tired of waiting. I want to leave the lights on. I've got the breaker key. Let me.",ask="ending"},
        street={say="With the fresh lines, yes. And the one who's going pays, too. They've had a letter, they're tired of waiting. I want to leave the lights on. Let me.",ask="ending"},
        deal={say="{deal}. Half's from them that went. I never knew how to give it back.",ask="ending"}},
        free="Go out by the front. I'll bring the house lights up. You ought to have that once.",
        paid="Then that's the blackout. You wait for it. People always clap too early.",
        again="You didn't clap. Good. It isn't finished."},
    {name="Tomas Prado",nodes={
        open={say="Push down till it clicks. No, till you hear it. That's it. You've done it! Oh. Where's your baby?",ask={
            J("You billed for three. I hear one.","three"),{"You teach all the fathers?",to="fathers"},{"There's no baby, Tomas.",to="none"}}},
        fathers={say="They shake. Big men. I say, my car's a wreck, you can't make it worse. And then they laugh, and then it clicks. So who's having the baby?",ask={
            {"Nobody. It's about your passengers.",to="three"},D("I'm expecting money.")}},
        none={say="Then you're the other sort of nervous. You want to sit? The passenger seat's good. The back one I don't use now.",ask={
            {"Why not the back?",to="three"},D("I want you to buy me off.")}},
        three={say="I drove a man to an office. Lovely manners. He held the door, for nobody. And he said, there's three of us. Then I heard the belts click. Two of them.",ask={
            L("What did the man look like?","passenger","man"),
            L("Did all the streetlights go out?","passenger","dark","lead:dark"),
            {"You charged for all three?",to="charged"}}},
        charged={say="He insisted. He said they mind if they're left out. I've checked that seat a hundred times. It's just that it's always a bit warm.",ask={
            L("Who was he, Tomas?","passenger","man"),D("How well did he tip?")}},
        man={say="I can't say. I've tried. I remember his manners. He said he'd just come to see the training man about the job. I've a father due at six. May I?",ask="ending"},
        dark={say="All of them! For a second. And when they came on, he said he'd come to see the training man about the job. I've a father due at six. May I?",ask="ending"},
        deal={say="{deal}. Fare for three and a tip. He folded it like a little chair.",ask="ending"}},
        free="Belt on. I don't care how short the drive is. Wait. There. Click.",
        paid="All right. Could you shut that door? No, the back one. Thank you. I never like to.",
        again="You left the door open. I shut it. Then it was open. Never mind."},
    {name="Norman Voss",spare="Eat your lunch, Norman.",kill="First day's over, Norman.",
        nodes={
        open={say="You must be new. Sit down, I've ordered for two. I always do the first day. What have they told you?",ask={
            J("You tell them about their predecessors.","told"),{"I'm not new.",to="new"},
            {"You trained everybody on the list.",to="list",need="lead:glasses"}}},
        new={say="No? You've the look. Tired, polite, a letter in your pocket. That's all the application there is. Have the soup.",ask={
            {"What happened to the others?",to="told"},D("What's the pay like?")}},
        told={say="It's only fair to say. Each did one small job for the office. A seal, a wall, a song. Done well, too. And then somebody was sent, so nobody could join them up.",ask={
            {"Who are the clients, Norman?",to="client"},
            L("And if somebody did join them up?","training","joined","lead:clock"),
            {"I was sent. By letter.",to="sent"}}},
        list={say="Lunch with every one of them. Len paid for his own. They'd each made one small thing, and none of them knew about the rest. You've met them all, though.",ask={
            {"So who are the clients?",to="client"},L("I've joined them up. Now what?","training","joined")}},
        sent={say="Yes. The person who does the sending never comes to lunch. I've kept a chair. I asked once if he was real, and I was told to mind the soup.",ask={
            {"Then who are the clients?",to="client"},D("And what do I get for leaving?")}},
        client={say="There's one. There was only ever one. The office. Every angry letter was from the same desk, about its own people. It tidies up after itself.",ask={
            L("And what happens to me?","training","joined"),D("Then what's my silence worth to it?")}},
        joined={say="Then they offer you the chair. That's what became of the predecessors, the ones who finished. You can say no. Nobody's tried it. The soup's going cold.",ask="ending"},
        deal={say="{deal}. It's the lunch budget. I'd been saving it for somebody who said no.",ask="ending"}},
        free="Well. That's a first. Then I'll tell the next one there was somebody who got up and left.",
        paid="Expenses. Yes. They'll like you. I'm sorry about that.",
        again="I kept your place. Your soup, too. I think you'd better decide while it's warm."},
}
