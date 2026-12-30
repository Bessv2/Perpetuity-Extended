-- John's 50 targets, one scene per chapter: the first ten here, the rest in
-- scenetargets2 to 5. His letters say what they did. Here they answer. Each
-- did one small part of the same scheme, and none of them know who John is. "again" is where the talk picks up if you walked away.
local Second=Second or require("./scenetargets2")
local Third=Third or require("./scenetargets3")
local Fourth=Fourth or require("./scenetargets4")
local Fifth=Fifth or require("./scenetargets5")
local function finish(s)
    local n=s.nodes
    local ending={
        {s.spare or "Go. We never met.",act="spare",to="free",note="No fee. They owe you"},
        {s.sell or "{deal}, and I never found you.",act="bribe",to="paid",note="John will hear about it"},
        {s.kill or "I'm sorry. This is the job.",act="finish",note="Pays {fee}",tone="money"},
    }
    for _,node in pairs(n) do if node.ask=="ending" then node.ask=ending end end
    n.free={say=s.free,ask={{"Go on, then.",act="leave"}}}
    n.paid={say=s.paid,ask={{"Drive carefully.",act="leave"}}}
    -- Leaving early must not cost you what they know.
    local back=table.clone(ending)
    table.insert(back,1,{"Where were we?",to=s.first})
    n.again={say=s.again,ask=back}
    s.starts={"again"}
    return s
end
local list={
    {name="Len Massey",
        nodes={
            open={say="You're not here for day work. Not in those shoes.",ask={
                {"John Dog sent me.",to="sent"},
                {"I read you sell signatures.",note="From John's letter",to="sign"},
                {"Relax. I'm looking for work.",to="work"}}},
            work={say="Then you'd have come at six, like everybody else. Who sent you?",ask={
                {"John Dog.",to="sent"},{"Someone who reads signatures.",to="sign"}}},
            sent={say="I don't know a John Dog. I know a man who had me witness a signature that wasn't his. Is it him?",ask={
                {"What was he signing for?",lead="forger",to="copy"},
                {"How much is that worth to you?",note="Hear the offer",tone="money",to="deal"}}},
            sign={say="I pay them the same day, in cash. They sign for the hours. One man signed for a house, and it wasn't his name.",ask={
                {"Whose name was it?",lead="forger",to="copy"},
                {"Not my problem. What's it worth?",note="Hear the offer",tone="money",to="deal"}}},
            copy={say="A woman who'd been dead a month. There's a copy in the office, behind the shoe rack. Take it. Just let me get to my car.",ask="ending"},
            deal={say="I've got {deal} in the van. It's Friday's pay. I'd have to tell them something.",ask="ending"}},
        free="Thank you. If you ever need shoes for an interview, the rack's yours.",
        paid="That was eleven people's Friday. I'll think of something to tell them.",
        again="You came back. I was hoping you'd be someone looking for work."},
    {name="Ramon Vidal",spare="Go home, Ramon.",
        nodes={
            open={say="If it's about a tank, I've got two left on the truck. If it's not, I'm late.",ask={
                {"It's about the ones nobody breathes from.",note="From John's letter",to="late"},
                {"Who's waiting for you?",to="wait"},
                {"You're not going to make it.",to="threat"}}},
            wait={say="Mrs. Alder, fourth floor. She times me. You going to tell me what this is?",ask={
                {"Some of your patients are dead.",to="late"},{"Someone sent me to stop you.",to="threat"}}},
            threat={say="Me? I carry air up stairs. Who gets angry at that?",ask={
                {"Families who still pay for the dead.",to="late"},{"What would you pay to finish your round?",note="Hear the offer",tone="money",to="deal"}}},
            late={say="I tried to close those. An office called and said keep them open, they'd cover it. I've got a gap in my teeth, not in my head. I knew.",ask={
                {"Which office?",lead="breath",to="office"},
                {"You knew, and you kept driving.",to="guilt"}}},
            guilt={say="I did. Every week I thought, next week I'll stop.",ask={
                {"Tell me about the office.",lead="breath",to="office"},{"What's that worth to you now?",note="Hear the offer",tone="money",to="deal"}}},
            office={say="No name. Just a voice, and a voice I'd already buried. That's the part I can't sleep on. Let me finish Mrs. Alder, at least.",ask="ending"},
            deal={say="{deal}. It's what the office sent this month. I never spent it.",ask="ending"}},
        free="I'll close every one of them tonight. And I'll tell Mrs. Alder you said hello.",
        paid="Good. I didn't want it in the truck with me.",
        again="Still me. Still two tanks. Did you decide?"},
    {name="Ned Pritchard",
        nodes={
            open={say="If you're from the building, the bathroom glass is done. I left the dog his bit.",ask={
                {"You left the dog what?",to="dog"},
                {"You priced everyone's furniture.",note="From John's letter",to="price"},
                {"I'm not from the building.",to="who"}}},
            dog={say="A clear patch, low down. So he can see who's coming. Nobody asks me to. Who are you?",ask={
                {"Someone who heard about your lists.",to="price"},{"The one who's coming.",to="who"}}},
            who={say="Then it's the lists. I said to my wife, somebody's going to come about the lists.",ask={
                {"So tell me about them.",to="price"},{"What would it take to forget them?",note="Hear the offer",tone="money",to="deal"}}},
            price={say="They told me it was for insurance. A price for each room. Then the people started moving out, one after another, and nothing was ever stolen.",ask={
                {"Then who wanted the prices?",lead="rooms",to="buyer"},
                {"You could have asked sooner.",to="guilt"}}},
            guilt={say="I fit windows. People think that means I look in.",ask={
                {"Who did you give them to?",lead="rooms",to="buyer"},{"What's your silence worth?",note="Hear the offer",tone="money",to="deal"}}},
            buyer={say="Someone buying the building. If you know what a man owns, you know what he'll sell for. I've stopped. I'd like to be alive while I'm stopped.",ask="ending"},
            deal={say="{deal}. It's the new van. I can walk to work.",ask="ending"}},
        free="I'll put a clear patch in yours, if you ever need one. No charge.",
        paid="Right. Walking's good for me.",
        again="You've got the look of someone who's finished thinking."},
    {name="Basil Etienne",spare="Take your fish and go.",
        nodes={
            open={say="Please don't tap the glass. Oh. There's no glass out here. Habit.",ask={
                {"People had lunch near your tanks.",note="From John's letter",to="tape"},
                {"You take the ugly ones home, I hear.",to="fish"},
                {"You should have picked a quieter hobby.",to="scare"}}},
            fish={say="Unpopular. Not ugly. They're quite good company. Why do you know that?",ask={
                {"I also know about the tapes.",to="tape"},{"I was told to learn about you first.",to="scare"}}},
            scare={say="I see. Is this about the microphone? I did wonder when it would be about the microphone.",ask={
                {"Who put it there?",to="tape"},{"How much to forget about it?",note="Hear the offer",tone="money",to="deal"}}},
            tape={say="In the filter, yes. One restaurant, one table. I was told it was a health matter. The people at table nine all looked very healthy.",ask={
                {"What did they talk about?",lead="lunch",to="nine"},
                {"Did someone price their homes first?",need="lead:rooms",lead="lunch",to="link"}}},
            nine={say="Selling. Every week a different family, across from the same empty chair. The buyer never came. He sent flowers. My fish are waiting. May I?",ask="ending"},
            link={say="Room by room. They were astonished he knew about the piano. So you've met the window man. Then you know I'm the small end of this. May I go?",ask="ending"},
            deal={say="{deal}. It's for a bigger tank. They can share a little longer.",ask="ending"}},
        free="You've kind eyes. A bit far apart, but kind.",
        paid="I'll explain it to them. They don't hold grudges. It's a memory thing.",
        again="I hoped you'd forgotten me. It's what I like about fish."},
    {name="Morris Pike",
        nodes={
            open={say="Thirty years, and nobody visits an engraver in person. What have I misspelled?",ask={
                {"There's a notary who was never born.",note="From John's letter",to="wife"},
                {"Your own name, I heard.",to="own"},
                {"I know about Len Massey's copy.",need="lead:forger",to="copy"}}},
            own={say="Pyke, with a Y. On my own door. I kept it. It reminds me to look twice. I didn't, this time.",ask={
                {"You cut a seal for a man who isn't real.",to="wife"},{"Is that an apology or an offer?",note="Hear the offer",tone="money",to="deal"}}},
            wife={say="He doesn't have to be born. He has to have a seal. A signature's a scribble until there's a seal beside it, and yes, that one's mine.",ask={
                {"Whose seal did they order?",lead="seal",to="notary"},
                {"So it's your word that sold the house.",to="guilt"}}},
            copy={say="Then you've seen it on paper. I hoped nobody would ever put those two pages side by side.",ask={
                {"Whose seal is it?",lead="seal",to="notary"},{"How many pages are there?",lead="seal",to="notary"}}},
            guilt={say="My word, my wrist and a brass press. It's a strange thing, to be good at something.",ask={
                {"Who ordered it?",lead="seal",to="notary"},{"What's your wrist worth?",note="Hear the offer",tone="money",to="deal"}}},
            notary={say="A notary called A. Marsh. I looked. There isn't one. That seal's on eleven houses now. I kept the mold, if it buys me the afternoon.",ask="ending"},
            deal={say="{deal}. I was going to have the door redone. With an I.",ask="ending"}},
        free="I'll cut you something one day. I'll check the spelling twice.",
        paid="Leave the door as it is, then. It's still true.",
        again="Back again. I've been checking my work while I waited."},
    {name="Devon Rolle",sell="{deal}, and you were never here.",
        nodes={
            open={say="Can't stop, there's a lady on oxygen two streets over with no power. You need something fixed?",ask={
                {"The shelter's generator.",note="From John's letter",to="gen"},
                {"Is that one of Ramon Vidal's?",need="lead:breath",to="ramon"},
                {"She'll have to wait.",to="wait"}}},
            ramon={say="You know Ramon? Then you're all right. He gives me the addresses, and I keep the lights on. So what's this about?",ask={
                {"A generator that belonged to a shelter.",to="gen"}}},
            wait={say="She can't. That's sort of the point of oxygen. Say it quick.",ask={
                {"You sold a generator that wasn't yours.",to="gen"},{"You're in trouble. What have you got?",note="Hear the offer",tone="money",to="deal"}}},
            gen={say="They told me it was being replaced. Take it Thursday, not Friday, Thursday. Friday the storm came back and forty people sat in the dark.",ask={
                {"Who said Thursday?",lead="shelter",to="thursday"},
                {"And you kept the money.",to="kept"}}},
            kept={say="I bought parts with it. Nine houses' worth. Doesn't make it even. I've done the math.",ask={
                {"Who told you which day?",lead="shelter",to="thursday"},{"What's left of it?",note="Hear the offer",tone="money",to="deal"}}},
            thursday={say="Man on the phone. Polite. A week later the building was sold, cheap, on account of having no power. I can't fix that one. I can fix hers.",ask="ending"},
            deal={say="{deal}. That's parts for four houses. You choose which four.",ask="ending"}},
        free="Two streets over, blue door. Listen for it. You'll hear it start.",
        paid="Okay. Four houses. I'll tell them there's a shortage.",
        again="Lady's fine. Took me ten minutes. So, where were we?"},
    {name="Corbin Hale",kill="Get off the truck, Corbin.",
        nodes={
            open={say="You're parked fine. If I wanted your car, you'd be walking.",ask={
                {"You get paid twice for each one.",note="From John's letter",to="twice"},
                {"Nice step on that truck.",to="step"},
                {"I'm here about you, not a car.",to="you"}}},
            step={say="It's for my wife. Bad hip. Folds away so nobody sees. You didn't come to admire it.",ask={
                {"I came about the second envelope.",to="twice"},{"No. I came to end this.",to="you"}}},
            you={say="Huh. Usually they send a letter first. Which one's upset, the one who lost it or the one who bought it?",ask={
                {"Both, I think.",to="twice"},{"Neither. What have you got?",note="Hear the offer",tone="money",to="deal"}}},
            twice={say="Once from each end, sure. Everybody does that. It's the other envelope you want to ask about.",ask={
                {"Then I'm asking.",lead="cars",to="addr"},
                {"Is it about where they live?",need="lead:rooms",lead="cars",to="addr"},
                {"There's always another envelope.",note="Hear the offer",tone="money",to="deal"}}},
            addr={say="A fellow pays me for where I found it. Not the car. The street, the hour, how often. I figured divorce. It's a lot of divorces. Can I take my wife home?",ask="ending"},
            deal={say="{deal}. In the ashtray. My wife thinks I quit, so it's a good spot.",ask="ending"}},
        free="You ever break down, you call me. I'll come. I won't even charge you once.",
        paid="And there goes the ashtray. She'll be pleased, anyway.",
        again="You're still parked fine."},
    {name="Joel Hatcher",
        nodes={
            open={say="Last one's gone. I only stay for Mr. Abbott, and he's not coming tonight. You're not Mr. Abbott.",ask={
                {"You sell your passengers.",note="From John's letter",to="lists"},
                {"Why do you wait for him?",to="abbott"},
                {"He's lucky. Nobody waited for the others.",to="others"}}},
            abbott={say="He rides to the end and back. His wife used to drive this route. Somebody should wait for him.",ask={
                {"And the ones you wrote down?",to="lists"},{"You're a kind man with a bad side job.",to="others"}}},
            others={say="No. Nobody did. I found one of their gloves under a seat, after. I've still got it.",ask={
                {"Who did you give the names to?",to="lists"},{"What do you want for the glove?",note="Hear the offer",tone="money",to="deal"}}},
            lists={say="It was where they got off, mostly. I told myself a bus stop isn't a secret.",ask={
                {"Who needs to know that?",lead="bus",to="stops"},
                {"The same man who pays for cars?",need="lead:cars",lead="bus",to="cars"}}},
            stops={say="A fellow who never rides. He circles the far stops. Old houses, people alone. I'm giving my notice tomorrow. I'd like there to be a tomorrow.",ask="ending"},
            cars={say="Him, I think. He had a tow slip for a bookmark. Cars, stops, houses. He knows when everybody's out. Let me give my notice. Please.",ask="ending"},
            deal={say="{deal}. He pays by the page. I never knew what to do with it, so it's all there.",ask="ending"}},
        free="Front seat's yours, any night. I'll wait for you, too.",
        paid="Take it. It never bought anything I wanted.",
        again="Still no Mr. Abbott. Sit down, if you want. Or don't."},
    {name="Ernesto Gil",spare="Go home, Ernesto. Keep the voices.",
        nodes={
            open={say="Careful with that bag. There's a husband in it. On tape, I mean. She plays him on Sundays.",ask={
                {"Three widows were robbed by a voice.",note="From John's letter",to="money"},
                {"Can you make him say anything new?",to="new"},
                {"Ramon Vidal heard one of yours.",need="lead:breath",to="ramon"}}},
            new={say="Why would you ask me that? Only one other person ever asked me that.",ask={
                {"And what did you tell them?",to="money"},{"What did they pay for it?",note="Hear the offer",tone="money",to="deal"}}},
            ramon={say="The oxygen man? They played it to him? I made that for a daughter. They told me it was for a daughter.",ask={
                {"Who told you?",lead="voices",to="office"}}},
            money={say="An estate office wanted three voices cleaned. Yes, no, my name is. Little words. I thought, what harm is there in little words?",ask={
                {"Where is this office?",lead="voices",to="office"},
                {"Enough to empty an account.",to="guilt"}}},
            guilt={say="I know. A widow rang to thank me for his voice, and in the same breath she said the savings were gone.",ask={
                {"Which office was it?",lead="voices",to="office"},{"And what was your share?",note="Hear the offer",tone="money",to="deal"}}},
            office={say="Second floor, no sign, one phone. They paid with a check from the same place that buys the houses. I wrote it down. Let me take him home to her.",ask="ending"},
            deal={say="{deal}. It's the office's money. I kept it separate, like something that might leak.",ask="ending"}},
        free="Say something. Anything. I'd like to have your voice, in case someone misses you.",
        paid="It's lighter without it. The bag, I mean.",
        again="She called. I let it ring. I didn't know what you'd decide."},
    {name="Conrad Yuen",
        nodes={
            open={say="You've been standing very still. I notice that. I build little people who stand very still.",ask={
                {"There's a camera in one of your clocks.",note="From John's letter",to="cam"},
                {"Your wife's on every platform.",to="wife"},
                {"Table nine. The tanks. That's your work.",need="lead:lunch",to="nine"}}},
            wife={say="She missed a train once, and I was late to meet her. So now she's always early, and she's always there.",ask={
                {"Who has you putting cameras in clocks?",to="cam"},{"She'd want you to come home.",note="Hear the offer",tone="money",to="deal"}}},
            nine={say="The fish. Yes. That was the best one, nobody looks at a filter. You're the first person to join any two of them together.",ask={
                {"Join the rest for me.",lead="clock",to="one"},{"And the clock?",to="cam"}}},
            cam={say="The size of a pea. I was so pleased with it. Then I saw what they pointed it at. A bench where people wait to be told something.",ask={
                {"Who paid for it?",lead="clock",to="one"},
                {"The one who used the notary's seal?",need="lead:seal",lead="clock",to="seal"}}},
            one={say="Always the same account. Clocks, tanks, windows. I thought I had many clients. I had one, with a great many worries. May I go home to my trains?",ask="ending"},
            seal={say="A. Marsh, yes, that's whose name was on the checks. I thought it was a person. I sent a card at Christmas. May I go home to my trains?",ask="ending"},
            deal={say="{deal}. It's a very small locomotive's worth. It isn't running yet.",ask="ending"}},
        free="I'll make you a figure. Somewhere near the platform. Not too near.",
        paid="It would have been a lovely locomotive.",
        again="You moved. Good. I was starting to think I'd made you."},
}
for _,part in ipairs({Second,Third,Fourth,Fifth}) do table.move(part,1,#part,#list+1,list) end
for i,s in ipairs(list) do s.id="t"..i s.first="open" list[i]=finish(s) end
return list
