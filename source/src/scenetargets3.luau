-- Targets 21 to 30. Same shape as scenetargets, which adds the endings.
-- J quotes John's letter, L teaches a lead, D asks what they would pay.
local function J(line,to) return {line,note="From John's letter",to=to} end
local function L(line,lead,to,need) return {line,lead=lead,to=to,need=need} end
local function D(line) return {line,note="Hear the offer",tone="money",to="deal"} end
return {
    {name="Noel Baptiste",nodes={
        open={say="Two o'clock boat's full, but Gerald doesn't mind a quiet visit. He's the grouper. One eye. Very fair.",ask={
            J("Everyone looks left when you point.","wreck"),{"Tell me about Gerald.",to="gerald"},{"No boat today, Noel.",to="none"}}},
        gerald={say="He was here before me. I say good morning, he looks, he decides. He's never once been wrong about a passenger. What did you come to ask?",ask={
            {"What's down there besides Gerald?",to="wreck"},D("What does he think I'm worth?")}},
        none={say="Ah. Gerald went under the ledge this morning and wouldn't come out. I should have read that better.",ask={
            {"It's about the wreck.",to="wreck"},D("Read this better. What have you got?")}},
        wreck={say="There's no wreck. There's a tarp with a mast on it. They pay me to point at it, so people look left. On the right they lower boxes.",ask={
            L("What's in the boxes?","boxes","paper"),
            L("Paper, isn't it? From an office.","boxes","office","lead:drafts"),
            {"And you point.",to="point"}}},
        point={say="I'm very good at pointing. I get forty people to look the wrong way, and they thank me and buy a hat.",ask={
            L("What's in the boxes, Noel?","boxes","paper"),D("How much for a day of pointing?")}},
        paper={say="House deeds. Hundreds, wrapped in plastic. You don't sink a thing you want gone, you burn it. You sink it to fetch it back. Gerald's waiting on me.",ask="ending"},
        office={say="Deeds, and drafts of letters. You don't sink a thing you want gone, you burn it. You sink it to fetch it back. Gerald's waiting on me.",ask="ending"},
        deal={say="{deal}. Hat money. The hats do better than the fish, and I've never told Gerald.",ask="ending"}},
        free="He's come out from under the ledge. See? He's never wrong.",
        paid="We'll sell more hats. It's all right.",
        again="Gerald had a look at you while you were gone. He's undecided."},
    {name="Percy Trent",nodes={
        open={say="Shut the door gently, please. This room's so quiet you can hear people make up their minds.",ask={
            J("There's a fourth voice on a recording.","fourth"),{"Why leave the breath in?",to="breath"},{"Then listen to me decide.",to="hear"}}},
        breath={say="Because it's the only part they didn't plan. You take the breath out and it's still the song, but nobody's singing it. You held yours just now.",ask={
            {"One voice on a tape never breathes.",to="fourth"},D("What would you pay for a few more?")}},
        hear={say="Left foot, coat sleeve, something heavy in the pocket. Yes. I heard you on the stairs, I hoped you were the piano tuner.",ask={
            {"I'm here about a voice.",to="fourth"},D("Then make me an offer, quietly.")}},
        fourth={say="It was a meeting. Three people talk, and the fourth only says yes. They told me he was in the room. He wasn't. He never breathes in.",ask={
            L("So where did it come from?","fourth","machine"),
            L("Ernesto Gil's machines?","fourth","gil","lead:voices"),
            {"Did you tell him that?",to="told"}}},
        told={say="I did. He asked me to add a breath. I've left breaths in for thirty years. I'd never been asked to put one where there wasn't a person.",ask={
            L("Whose voice was it?","fourth","machine"),D("And what does one breath cost?")}},
        machine={say="Somebody dead, off an answering machine, agreeing to things. I kept the tape as it was. No breath. That's how anyone could prove it. May I lock up?",ask="ending"},
        gil={say="You know Ernesto? He'd weep. Yes. A dead man off a machine, agreeing to things. I kept the tape as it was, no breath. That's the proof. May I lock up?",ask="ending"},
        deal={say="{deal}. It was for a better microphone. I'd only have heard more.",ask="ending"}},
        free="There. You breathed out. Lovely. I'd have kept that.",
        paid="That's all right. I've heard enough, I think.",
        again="You stood outside a while. Eleven breaths. I wasn't counting, it's just a habit."},
    {name="Graham Teel",nodes={
        open={say="Vacancy, yes. Ice machine, no. If the hat's too small, it's not for you. They're for the hospital.",ask={
            J("One guest, two cities, same night.","guest"),{"Who wears a hat that small?",to="hats"},{"I don't need a room.",to="room"}}},
        hats={say="Babies who came early. Nobody makes them that size. Nights are long, and I've got wool. You'd be surprised who stops to feel one.",ask={
            {"Like the guest who's never here?",to="guest"},D("What's it worth to finish that one?")}},
        room={say="No. You looked at the register, not the keys. It's the man in nine, isn't it? The one I've never met.",ask={
            {"Tell me about the man in nine.",to="guest"},D("What would you pay to skip this part?")}},
        guest={say="They pay me to write him in. Every night, room nine. My cousin does the same up the coast. So he's always somewhere else, whatever happened.",ask={
            L("What name do you write?","register","name"),
            L("Marsh?","register","marsh","lead:family"),
            {"You're somebody's alibi.",to="alibi"}}},
        alibi={say="I'm nobody's alibi. That's what's odd. I clean that room. There's never a hair on the pillow. I've started to straighten it for him anyway.",ask={
            L("What's his name, Graham?","register","name"),D("What do they pay per night?")}},
        name={say="A. Marsh. Eight hundred nights, and he's never asked for a towel. I kept the real register under the wool. I've one hat left to do. May I?",ask="ending"},
        marsh={say="Yes! Do you know him? Is he all right? Eight hundred nights and he's never asked for a towel. I kept the real register. I've one hat left. May I?",ask="ending"},
        deal={say="{deal}. It's four hundred little hats, if you think of it as wool.",ask="ending"}},
        free="Take this one, it came out crooked. You might meet somebody it fits.",
        paid="I'll unpick an old sweater. They don't mind the color.",
        again="I kept nine free for you. Joke. Nine's never free."},
    {name="Edwin Cole",nodes={
        open={say="Would you walk to the window and back? You've got a wonderful heel. That's a man who's owed money, if I ever heard one.",ask={
            J("Your footsteps convicted a man.","steps"),{"What are the forks for?",to="forks"},{"It's a man who's here for you.",to="foryou"}}},
        forks={say="Sword fights. And rain, with the small ones. My wife counts them after every show. We've never lost a spoon. What did I do?",ask={
            {"You made footsteps for a trial.",to="steps"},D("What are the forks worth to her?")}},
        foryou={say="Then I'd do it with gloves on a leather chair. It's always softer than people think. Which one was it? The hallway?",ask={
            {"The hallway. The footsteps.",to="steps"},D("Make me the sound of a wallet.")}},
        steps={say="They told me it was a play. Man leaves by the back stairs at ten past nine. I did it in one take. Then I heard it on the news, and it was evidence.",ask={
            L("Who ordered the play?","footsteps","play"),
            L("Same people who faked the confession?","footsteps","film","lead:captions"),
            {"Did you come forward?",to="forward"}}},
        forward={say="I went to the station and did the footsteps on their floor. They said it was very good. They thought I'd come about a job.",ask={
            L("Who paid for it?","footsteps","play"),D("And what did they pay you?")}},
        play={say="An estate office. I wrote my name in it. Listen to the last step: there's a teaspoon. That's my wife's. That gets him out. Can I tell her?",ask="ending"},
        film={say="So they had the picture and wanted the sound! An estate office. But listen to the last step: there's a teaspoon. It's my wife's. Can I go and tell her?",ask="ending"},
        deal={say="{deal}. It would sound like more if I dropped it on the table.",ask="ending"}},
        free="Walk out slowly, would you? I'd like to have that one. The good news walk.",
        paid="Not a sound. That one's hard to do.",
        again="I knew you on the stairs. You've gone lighter on the left."},
    {name="Benny Soto",nodes={
        open={say="Red light's on, so come in quick or not at all. If your grandma's in it, the copy's free.",ask={
            J("The same party, in every window.","reels"),{"Why free for grandmothers?",to="gran"},{"Leave the light on, Benny.",to="light"}}},
        gran={say="They watch it. Everybody else puts it in a drawer. I got a lady wears hers out twice a year. So what'd I develop that I shouldn't have?",ask={
            {"One afternoon, thousands of times.",to="reels"},D("What do you keep in the other drawer?")}},
        light={say="You ever notice nobody looks guilty in red? It's why I like it in here. Say it, then.",ask={
            {"The same party on every street.",to="reels"},D("Say a number instead.")}},
        reels={say="It's a birthday party. Kids, a dog, a sprinkler. An office ordered two thousand prints. I thought, that's a big family.",ask={
            L("What did they need them for?","reels","homes"),
            L("Were they sent to empty houses?","reels","empty","lead:early"),
            {"You didn't ask the family?",to="family"}}},
        family={say="I did after. He cried. He's the kid with the hose. He doesn't want money, he wants people to stop having his birthday.",ask={
            L("Who's having it, Benny?","reels","homes"),D("And what did two thousand birthdays pay?")}},
        homes={say="They run it in the front window of a house that's for sale. From the street it's a happy family. It's the same family on every block. I can stop. Let me stop.",ask="ending"},
        empty={say="How'd you know? They run it in the window. From the street it's a happy family. Same one, every block, all of them empty. I can stop. Let me stop.",ask="ending"},
        deal={say="{deal}. Go on. I been meaning to give it to the kid with the hose.",ask="ending"}},
        free="You got a grandma? Bring me something. Anything with her walking.",
        paid="Then I'll owe him. I owe him a birthday, how do you like that.",
        again="You let the light in. It's all right. It was only a boat."},
    {name="Leonard Byrd",nodes={
        open={say="Shoes off if you're near the muslin. It's a six-pound sitter at four, and she'll know.",ask={
            J("Someone paid to be taken out twice.","twice"),{"You iron for a baby?",to="iron"},{"Your four o'clock will have to wait.",to="wait"}}},
        iron={say="It's the first thing they'll ever be seen lying on. You don't want it creased. Somebody did it for you once. What did you come about?",ask={
            {"A picture with a man missing.",to="twice"},D("What would you pay to make four o'clock?")}},
        wait={say="She won't. Nobody's ever been late to being born that I've met. Say what you've come to say, I'll keep ironing.",ask={
            {"Someone paid you to be removed.",to="twice"},D("Then make it worth being quick.")}},
        twice={say="He paid me to take him out of a photograph. A month later he paid again. Somebody had found another print. He was very calm about it.",ask={
            L("What kind of photograph?","portrait","gap"),
            L("Did he turn up at weddings, too?","portrait","guest","lead:guest"),
            {"So you charged him again.",to="again2"}}},
        again2={say="I offered it back. He said keep it, he'd rather have paid. I've had grieving people be less careful with me.",ask={
            L("Who's in the picture, Leonard?","portrait","gap"),D("Then I'll take what he left.")}},
        gap={say="A row of men on some office steps, thirty years back. He's in the middle, in a good coat. The rest have name cards. His is blank. I'd like to go wash my hands.",ask="ending"},
        guest={say="You've seen him as well? Oh, thank goodness. It's men on office steps, thirty years back. He's in the middle, in a good coat. His name card's blank. Let me go home.",ask="ending"},
        deal={say="{deal}. It's both times he paid. I haven't liked having it near the babies.",ask="ending"}},
        free="Stand there a moment. No, I won't take it. I just wanted to see you in good light.",
        paid="Good. It can be blank, where that was.",
        again="She slept through the whole sitting. You'd have liked her."},
    {name="Jules Mercer",nodes={
        open={say="Ever wonder where a tube goes? Nobody does. They put the money in, whoosh, and they trust me. Mind the mouse.",ask={
            J("You found out where a tube goes.","third"),{"What's the mouse for?",to="mouse"},{"I've stopped trusting you.",to="trust"}}},
        mouse={say="Tests the bends. Bernice. If she comes out facing forward, it's a good tube. She's never been lost. Well. Once.",ask={
            {"Down the third end?",to="third"},D("What would you pay to get her home?")}},
        trust={say="That's fair. I wouldn't have either, after the mouse went. She came back with a paper clip on her tail.",ask={
            {"Back from where?",to="third"},D("What's your trust going for?")}},
        third={say="I didn't build it. I was fixing a rattle, sent Bernice through, and she never landed. I followed the pipe two blocks. It goes up.",ask={
            L("Up to where?","tube","closet"),
            L("Second floor, no sign?","tube","floor","lead:voices"),
            {"And you kept quiet.",to="quiet"}}},
        quiet={say="They paid me the same day. I hadn't told a soul I'd found it. That's how I knew they could hear the mouse.",ask={
            L("Where does it end, Jules?","tube","closet"),D("How much was quiet worth?")}},
        closet={say="A closet in an estate office. Every deposit slip in the bank goes by there first. So they know who's nearly broke. Can I take Bernice home?",ask="ending"},
        floor={say="A closet on the second floor, that's it! Every deposit slip goes by there first. So they know who's nearly broke. Can I take Bernice home?",ask="ending"},
        deal={say="{deal}. It came down the tube. No note. Bernice was sitting on it.",ask="ending"}},
        free="Bernice says thank you. Facing forward, look at that.",
        paid="Whoosh. That's what it always feels like.",
        again="Bernice went round four times while you thought. She's not tired."},
    {name="Quentin Green",nodes={
        open={say="Don't squeeze it. Press by the stem. If it gives, it's ready. Works on people, I've found.",ask={
            J("Your fruit gets lighter on the road.","scales"),{"You used to sort for your father.",to="father"},{"I'm ready now.",to="ready"}}},
        father={say="Twelve years. He'd stand behind me and never say well done. He'd just take away the bad one I missed. I own it all now, and I still wait for his hand.",ask={
            {"What would he say about the scales?",to="scales"},D("What would he pay for you?")}},
        ready={say="You don't give at all. That's not ripe, that's wood. Is it about the short crates?",ask={
            {"It's about the short crates.",to="scales"},D("Offer me something softer.")}},
        scales={say="Every crate's four pounds light, and it leaves here honest. It gets light on the road. A truck stops nine minutes at a building with no fruit in it.",ask={
            L("What do they take out?","scales","put"),
            L("Do they put something in?","scales","deeds","lead:boxes"),
            {"You still sent the crates.",to="sent"}}},
        sent={say="I did. The orchard was going under. I thought, it's four pounds. My father would've known it was more than that.",ask={
            L("What goes on in those nine minutes?","scales","put"),D("What's four pounds worth, all told?")}},
        put={say="They take pears out and put paper in. Then it goes to the docks as fruit. I weighed one: four pounds is about sixty families. Let me pick before the rain.",ask="ending"},
        deeds={say="Deeds. So you've seen the boat end of it. I worked it out once: four pounds is about sixty families. Let me get the last of these in before the rain.",ask="ending"},
        deal={say="{deal}. It's what the light crates paid. I couldn't put it in the orchard. The trees would know.",ask="ending"}},
        free="Take that one. No, the ugly one. The ugly ones had to work for it.",
        paid="It's lighter without it. He'd have caught that, too.",
        again="You've softened a little. By the stem, anyhow."},
    {name="Rafael Paz",nodes={
        open={say="Cat's asleep in the sample. If you want the dark one, you'll have to wait for her to turn over.",ask={
            J("Someone behind your glass can see out.","glass"),{"You cut windows for cats?",to="cat"},{"I like it dark, too.",to="dark"}}},
        cat={say="A round hole, at cat height. People want privacy. Cats want to know. I respect both. Which one are you?",ask={
            {"The one who wants to know.",to="glass"},D("The one who wants paying.")}},
        dark={say="Everybody who says that is standing where I can see him. You're here about the office job. I knew that film was too good.",ask={
            {"What office job?",to="glass"},D("How much did it pay?")}},
        glass={say="An office wanted it backward. You look up, you see lamps on, people at desks. It's a picture in the film. Inside it's black, and there's one hole.",ask={
            L("What does the hole look at?","window","view"),
            L("Is it above the bus route?","window","bus","lead:bus"),
            {"At cat height?",to="height"}}},
        height={say="Lower. I asked, what kind of cat? He said, it's for someone sitting down who doesn't get up.",ask={
            L("And what can he see from there?","window","view"),D("What did he pay for that?")}},
        view={say="A telescope's worth of street. Everybody who comes to complain. He knows them before they ring. She's awake. Can I take her home?",ask="ending"},
        bus={say="The last stop! That's right. And everybody who comes up to complain. He knows them before they ring. She's awake. Can I take her home?",ask="ending"},
        deal={say="{deal}. She's been sleeping on it. It's warm.",ask="ending"}},
        free="She's looking at you. She doesn't do that for customers.",
        paid="It's only tuna money. She'll say something about it, though.",
        again="She turned over. Then she turned back. You took a while."},
    {name="Ellis Gant",nodes={
        open={say="That's the A. If you're here to sing, I'm no use to you. I only know the one note at a time.",ask={
            J("You're paid for a song nobody sang.","song"),{"Forty years, and not one song?",to="forty"},{"Here's your last note.",to="last"}}},
        forty={say="People ask me to play something when I'm done. I play an octave. They clap, out of pity. It's the best part of the job. What tune are you after?",ask={
            {"The one that pays you.",to="song"},D("Whatever pays best.")}},
        last={say="It'd be a B flat. You've got a B flat sort of a voice. Is it that tune? I never even wrote it. I only wrote it down.",ask={
            {"Tell me about the tune.",to="song"},D("What's it earned you?")}},
        song={say="A machine sent me it, to clean up. A woman humming. No words. They put my name on it by mistake, and now I get four cents whenever anyone's kept waiting.",ask={
            L("Waiting for what?","tune","hold"),
            L("She didn't know she was recorded?","tune","breath","lead:fourth"),
            {"Her son says she never sang.",to="son"}}},
        son={say="Then he never stood outside the kitchen. People don't sing for their children. They sing when they think there's nobody.",ask={
            L("Where do they play it?","tune","hold"),D("And your four cents a time?")}},
        hold={say="When you phone a certain estate office. It plays and plays, and nobody ever picks up. I've called just to hear her. I'd like to give him the tape. May I?",ask="ending"},
        breath={say="She didn't. You can hear a tap running. It's what plays when you phone a certain estate office, and nobody ever picks up. I'd like her son to have it. May I?",ask="ending"},
        deal={say="{deal}. Four cents at a time. That's a great deal of waiting.",ask="ending"}},
        free="Hum something as you go. Doesn't matter what. I'll tell you what key it was.",
        paid="It was always hers. I only kept it in tune.",
        again="It's drifted a little, while you were out. Everything does."},
}
