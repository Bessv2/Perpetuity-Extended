-- Targets 11 to 20. Same shape as scenetargets, which adds the endings.
-- J quotes John's letter, L teaches a lead, D asks what they would pay.
local function J(line,to) return {line,note="From John's letter",to=to} end
local function L(line,lead,to,need) return {line,lead=lead,to=to,need=need} end
local function D(line) return {line,note="Hear the offer",tone="money",to="deal"} end
return {
    {name="Gordon Lake",nodes={
        open={say="If you're family, the photographs are in the blue box. I never throw out a face.",ask={
            J("You're booked before they've sold.","price"),{"Whose house was this?",to="house"},{"I'm not family.",to="stranger"}}},
        stranger={say="No. Family looks at the box first. You looked at the door. What have I done?",ask={
            {"You were booked before anyone sold.",to="price"},D("Enough. What could you pay me?")}},
        house={say="A Mrs. Calloway. Forty years of birthdays in one drawer. I posted them to her niece. She's still alive, you know. Mrs. Calloway.",ask={
            L("Then why are you clearing her house?","early","week"),{"Who books you?",to="price"}}},
        price={say="An estate office. They send a picture, so I'll know which rooms. There's something in the background of this one they can't have meant me to see.",ask={
            L("What's in the background?","early","week"),
            L("A notary's stamp, by any chance?","early","stamp","lead:seal"),
            D("What would you pay to lose that picture?")}},
        week={say="A calendar, with my visit circled. The picture's two weeks older than the lady's decision to sell. They book me before anyone's decided. Can I finish the box?",ask="ending"},
        stamp={say="On the table, yes, beside her cake. She thought he'd come for the cake. They book me before the owner has decided. Can I finish the box?",ask="ending"},
        deal={say="{deal}. A man left it in a sideboard in 1974. I've been trying to find his daughter.",ask="ending"}},
        free="Take a photograph. Not of me. Just somebody who should be looked at now and then.",
        paid="I'll write to the daughter. I'll say there was a sideboard.",
        again="I kept on packing. It's fragile work, being interrupted."},
    {name="Marcel Henry",nodes={
        open={say="Mind the drawer, it's gluing. Did you come for a desk or to complain about one?",ask={
            J("You kept quiet about a biscuit tin.","tin"),{"What do people leave in desks?",to="notes"},{"I came for you.",to="you"}}},
        you={say="Oh. I'd rather it was the desk. Is it the tin? My sister always said it would be the tin.",ask={
            {"It's the tin.",to="tin"},D("How badly do you want to keep it?")}},
        notes={say="Love, mostly. Once a tooth. I save the letters in a biscuit tin, because somebody meant them. The last lot weren't love.",ask={
            {"What were they?",to="tin"}}},
        tin={say="They came out of an office desk. The same letter, over and over. The spaces were filled in later. I didn't take them to sell. I took them because I was afraid.",ask={
            L("What was in the spaces?","drafts","hands"),
            L("Was the desk from an office with no sign?","drafts","office","lead:voices"),
            D("What's the tin worth to you?")}},
        hands={say="Names. And here's what keeps me up: it was in four different hands, and every one had practiced till they matched. I'd like to go back to love letters.",ask="ending"},
        office={say="Second floor, one phone. You've been there? Then you know nobody works there. But four people had sat at that desk and practiced one handwriting. Let me go home.",ask="ending"},
        deal={say="{deal}. Someone taped it under a drawer. I was going to put it back when I found out who.",ask="ending"}},
        free="Write to someone. It doesn't have to be good. I'll look after it if they don't.",
        paid="It was never mine. I suppose it isn't yours either.",
        again="The glue's dry. That's how long you've been deciding."},
    {name="Howard Peale",nodes={
        open={say="Not on the wet bit, please. You've got about four minutes before that's forever.",ask={
            J("Somebody pays you to keep quiet.","monthly"),{"Whose initials are those?",to="names"},{"Four minutes is plenty.",to="four"}}},
        names={say="Got married an hour ago. I look away and they do it, and I say oh no. You're here about the other slab, aren't you?",ask={
            {"Tell me about the other slab.",to="monthly"},D("I could look away too.")}},
        four={say="I figured. I've poured one thing in my life I'm ashamed of, and it's had good drainage and no visitors till now.",ask={
            {"What's under it?",to="monthly"},D("What's it worth to leave it there?")}},
        monthly={say="I never asked him for money. It just comes, first of the month, like a pension for being a coward. It wasn't a body. I'd have called someone for a body.",ask={
            L("Then what did you cover?","slab","door"),
            L("Was it at Devon's shelter?","slab","shelter","lead:shelter"),
            {"You could have sent it back.",to="back"}}},
        back={say="To who? There's no name on it. I tried leaving it at a church and the next one was double.",ask={
            L("What did you cover, Howard?","slab","door"),D("So give me what's left of it.")}},
        door={say="A door. In a cellar floor, with a good brass handle, and it was unlocked. I asked was anyone down there and he said not yet. I'd like to be home before dark.",ask="ending"},
        shelter={say="In the cellar, yes. A door in the floor, brass handle, unlocked. I asked was anyone down there and he said not yet. Those people slept above it. Can I go?",ask="ending"},
        deal={say="{deal}. It's every payment since spring. I kept them in a cement bag. It seemed right.",ask="ending"}},
        free="When it's dry, put your hand on it. It'll still be warm. That's the only magic I know.",
        paid="Good. Now it's only the slab I carry about.",
        again="It's set. You can stand on it now. I'd take it as a kindness if you didn't."},
    {name="Oscar Leal",nodes={
        open={say="You walking or driving? Because if you're walking, I double the bag.",ask={
            J("You're spending a dead woman's benefits.","rosa"),{"Driving.",to="drive"},{"Who are all these bags for?",to="bags"}}},
        drive={say="Then one bag's fine. But you didn't buy anything. So it's about Rosa.",ask={
            {"Who's Rosa?",to="rosa"},D("It's about what you make off her.")}},
        bags={say="Seven families. They used to have kitchens. Now they've got one hot plate and a rota. You want to help carry, or are you the other kind?",ask={
            {"The other kind. It's about the dead woman.",to="rosa"},L("What happened to their kitchens?","seven","moved")}},
        rosa={say="Rosa ran this register for thirty years. She told me: Oscar, don't you report me till the kids have eaten. And there's always more kids.",ask={
            {"There's a fee, I'm told.",to="fee"},
            L("Whose kids are they?","seven","moved"),
            L("Did they all sell to the same buyer?","seven","buyer","lead:lunch")}},
        fee={say="Two dollars a household. It's for the bags. You try carrying soup nine blocks in a single bag.",ask={
            L("Why nine blocks?","seven","moved"),D("And how many bags could you do without?")}},
        moved={say="All seven sold up the same month, cheap, and all got sent to one building. Somebody planned where they'd go. The milk's sweating. Can I deliver it?",ask="ending"},
        buyer={say="Never met him, any of them. He sent flowers. Seven bunches, same card. They were all moved into one building, like he was filing them. Can I deliver this?",ask="ending"},
        deal={say="{deal}. It's next month. For all seven. You want it double bagged?",ask="ending"}},
        free="Here. Bread, eggs, the good coffee. You're walking home, I can tell.",
        paid="No, it's fine. I'll tell them the truck didn't come. Trucks don't come all the time.",
        again="Milk won't last forever, friend. Neither will I, I guess."},
    {name="Wilfred Moss",nodes={
        open={say="Good day. Have you given any thought to afterward? Also, does your dog like the round biscuits or the bone ones?",ask={
            J("You declared a living man dead.","dead"),{"I don't have a dog.",to="dog"},{"Have you thought about it?",to="own"}}},
        dog={say="Everybody nearly has a dog. I sell the worst product in the world, door to door. The biscuits help. What can I do for you?",ask={
            {"Explain how a living man is dead.",to="dead"},D("Sell me your own policy.")}},
        own={say="Mine's fully paid up. Pine, no hymns. I'd just rather not use it on a weekday. Is this about the gentleman who's upset?",ask={
            {"The one who's dead. He objects.",to="dead"},D("What would you pay to put it off?")}},
        dead={say="His papers were perfect. Certificate, seal, two witnesses. Then he telephoned. Very polite, for a dead man. He didn't want it corrected. That's what frightened me.",ask={
            L("Then what did he want?","declared","list"),
            L("Whose seal was on it?","declared","seal","lead:seal"),
            D("And what does a dead man's file cost?")}},
        list={say="More of them. A list of living people, with dates beside them. You see, a dead man can't refuse to sell his house. May I walk you to your car? I'd feel safer.",ask="ending"},
        seal={say="A. Marsh. I've met forty notaries and never him. Then came a list of living people with dates. A dead man can't refuse to sell his house. May I go?",ask="ending"},
        deal={say="{deal}. My own burial fund. I've told my wife I'll have to keep well.",ask="ending"}},
        free="Take the biscuits. You'll have a dog one day. You've the shoes for it.",
        paid="I'll simply have to last. My mother did it for ninety-one years.",
        again="I've had time to think about afterward. I still recommend later."},
    {name="Miles Darden",nodes={
        open={say="Hello, do you have a few minutes to tell me how satisfied you are? Sorry. It just comes out.",ask={
            J("You sold people's answers.","sold"),{"Not very satisfied.",to="score"},{"You've a kind voice for it.",to="kind"}}},
        score={say="Would you say somewhat dissatisfied or very? Sorry. You're not a survey. You're here because of the pauses.",ask={
            {"What about the pauses?",to="sold"},D("Very. Improve my day.")}},
        kind={say="Lonely people pick up on the first ring. I let them run on. Mr. Ortiz told me about his whole navy. I'm supposed to keep it under four minutes.",ask={
            {"Then you sold what he said.",to="sold"},{"And who else was listening?",to="sold"}}},
        sold={say="I sold the forms. Then a man wanted the recordings, and paid extra wherever somebody stopped to think. I didn't ask why you'd want a silence.",ask={
            L("What was the question?","survey","ask"),
            L("Was it about where they live?","survey","stops","lead:bus"),
            {"You should have asked.",to="should"}}},
        should={say="Yes. I ask strangers forty questions a day, and that's the one I skipped.",ask={
            L("What was he asking them, Miles?","survey","ask"),D("How much did the silences bring in?")}},
        ask={say="Question nine. If you were gone in the night, how long before anyone noticed? Whoever paused got a second call. Can I ring Mr. Ortiz before six?",ask="ending"},
        stops={say="Whether anyone would notice if they left. Whoever paused got a second call. The far stops, mostly. Can I ring Mr. Ortiz before six?",ask="ending"},
        deal={say="{deal}. It comes to nine cents a pause. I worked it out so I'd feel bad properly.",ask="ending"}},
        free="On a scale of one to five, you've been a five. I'm not supposed to tell people that.",
        paid="Thank you for your time. Sorry. Thank you anyway.",
        again="Welcome back. We were on the last question, I think."},
    {name="Victor Serrano",nodes={
        open={say="Mirrors first. You walked right past two mirrors. That's four points already.",ask={
            J("Same accident, six payouts.","six"),{"Do I still get a cake?",to="cake"},{"I'm not here for a lesson.",to="lesson"}}},
        cake={say="Everyone who passes. The score goes on in icing. Seventy looks best, it's got the curve. Who told you about the cake?",ask={
            {"Someone who counts your accidents.",to="six"},D("What would you bake to be left alone?")}},
        lesson={say="Everybody's here for a lesson. It's just that some of them have airbags. Go on. Which thing did I do?",ask={
            {"One crash, six checks.",to="six"},{"You tell me.",to="six"}}},
        six={say="There was one crash. I was in the passenger seat, I braked, nobody was hurt. Then they sent me five more forms and said sign, it helps the pupils.",ask={
            L("Who was the other driver?","crash","other"),
            L("Let me guess. Witnessed by A. Marsh?","crash","marsh","lead:seal"),
            {"And you signed.",to="signed"}}},
        signed={say="My car has two brakes, you know. One for them, one for me. I had my foot over it the whole time and I didn't press.",ask={
            L("Whose name was on the other car?","crash","other"),D("Then press it now. How much?")}},
        other={say="A different old lady every time. None of them had ever driven. They lost their houses to pay for a dent. I've a test at three, she's so nervous. May I?",ask="ending"},
        marsh={say="Every time! And a different old lady at the wheel, and none of them could drive. They lost houses over a dent. I've a test at three. May I?",ask="ending"},
        deal={say="{deal}. It's the new clutch. We'll do hills another year.",ask="ending"}},
        free="Signal when you pull out. Even if there's nobody. Especially then.",
        paid="Take it. She can learn on the old clutch. Builds character.",
        again="You came back. You checked your mirror, too. I saw that."},
    {name="Alvin March",nodes={
        open={say="Hush a moment. There. Did you hear it? That's a painted bunting. I'd put it in brackets.",ask={
            J("You sold a confession you made up.","made"),{"You caption the birds?",to="birds"},{"Put this in brackets.",to="threat"}}},
        birds={say="Everyone else writes birds singing. As if it were all one bird. My brother's deaf. He'd want to know which.",ask={
            {"Would he want to know about the confession?",to="made"},D("What would you pay to keep listening?")}},
        threat={say="Footsteps stop. Man breathes. Yes, all right. I know what scene this is. It's the one about the caption.",ask={
            {"It is. Did he confess?",to="made"},D("Then write me a better ending.")}},
        made={say="They sent me film with no sound and a page to type. I typed it. A man at a table, moving his mouth. It said he'd done it. I believed the page.",ask={
            L("What was he really saying?","captions","lips"),
            L("Whose voice did they add?","captions","voice","lead:voices"),
            {"You put words in his mouth.",to="mouth"}}},
        mouth={say="In white, along the bottom, in a very clear typeface. Yes. That's just what I did.",ask={
            L("What do you think he said?","captions","lips"),D("What did they pay by the word?")}},
        lips={say="I showed my brother. He reads lips. The man was asking for a glass of water, eleven times. I've been trying to find where to send a correction. Please.",ask="ending"},
        voice={say="A nice old gentleman's. Dead a year. My brother read the lips instead: the man was asking for water, eleven times. I need to send a correction. Please.",ask="ending"},
        deal={say="{deal}. A dollar a word. It was a long confession.",ask="ending"}},
        free="Door closes. Footsteps, unhurried. A mockingbird, being somebody else. Thank you.",
        paid="Silence. That's a caption too, you know. People forget.",
        again="Man returns. I wrote that one down before you did it."},
    {name="Tobias Kline",nodes={
        open={say="Kline, bookbinder. If it's a christening, I'll leave a page. If it's a will, I'm closed.",ask={
            J("You sell grandfathers.","sell"),{"Why leave a page?",to="page"},{"It's a funeral.",to="funeral"}}},
        page={say="For the next one. There's always a next one. A family book that's full is only a list of the dead. You've gone quiet.",ask={
            {"I heard you fill the pages yourself.",to="sell"},D("What's a clean page worth?")}},
        funeral={say="Mine, by your manner. Which book was it? I've bound two hundred and lied in only three.",ask={
            {"Tell me about the three.",to="sell"},D("Buy your way out of a fourth.")}},
        sell={say="Three times. A person with no grandfather has no claim, and I've a good hand for old ink. Two were for orphans. I'd do those again.",ask={
            L("And the third?","family","marsh"),
            L("The third was a notary, wasn't it?","family","notary","lead:seal"),
            {"A lie's a lie, Tobias.",to="lie"}}},
        lie={say="So my father said. And his father, who I'm almost sure I didn't make up.",ask={
            L("Who was the third book for?","family","marsh"),D("What did the third one pay?")}},
        marsh={say="A whole family. Marsh, four generations, weddings and all. No living soul among them, and he told me not to leave a blank page. That's what I didn't like.",ask="ending"},
        notary={say="You've met him? No, you can't have. I invented him. Marsh, four generations. And they told me: no blank page. As if he'd be the last. May I go?",ask="ending"},
        deal={say="{deal}. It's gold leaf, if you scrape it. I'd rather give you the cash.",ask="ending"}},
        free="I'll put you in a book. Just the one line. Came to the door, and went away again.",
        paid="It'll be a plain binding, then. Plain ones last longer.",
        again="I've been sewing. You've time to think, with sewing."},
    {name="Felix Navarro",nodes={
        open={say="Don't look at the lens. Walk like you're happy for them. No? All right. Who are you with, bride or groom?",ask={
            J("You've had him on film for a year.","angle"),{"Neither.",to="neither"},{"Which grandmother can dance?",to="dance"}}},
        dance={say="The one who says she can't. Always. You wait by her chair for the third song. You're not here to book me, are you?",ask={
            {"I'm here about something you filmed.",to="angle"},D("I'm here to be talked out of it.")}},
        neither={say="Then you're the third kind. I've got a lot of film of the third kind. That's the trouble, isn't it?",ask={
            {"Who's the third kind?",to="angle"},D("What's the film worth to you?")}},
        angle={say="I have. He wants to be cut out. I said no, and he offered double. He's the man by the cake. The bride thought he was with the groom.",ask={
            L("Who was he?","guest","nine"),
            L("Did he bring flowers?","guest","flowers","lead:lunch"),
            {"So cut him out and keep the money.",to="cut"}}},
        cut={say="I can't. He's standing next to her grandfather, laughing. It's the last time anybody filmed him laughing.",ask={
            L("Who's the man by the cake?","guest","nine"),D("Then match the offer.")}},
        nine={say="Nobody's guest. I went back through my reels. He's at nine weddings, and in every family somebody old sold a house by spring. He never eats. Can I go edit?",ask="ending"},
        flowers={say="Every time! Nine weddings, same flowers, nobody's guest. And in every family somebody old had sold a house by spring. He never eats the cake. Can I go?",ask="ending"},
        deal={say="{deal}. It's the deposit for a Saturday in June. They'll be lovely. I'll be sorry.",ask="ending"}},
        free="You'd film well, you know. You've got one good side, and you just used it.",
        paid="They can prop up a phone. People do.",
        again="Take two. Same light, same man. Go ahead."},
}
