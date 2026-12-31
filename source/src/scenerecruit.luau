-- Asking someone on the street to join. One short talk for each temperament.
local list={}
local function add(trait,open,work,yes,no)
    local function asks(more)
        local a={
            {"I run a crew. Come and work for me.",act="join",note="{odds} chance",tone="lead",to="yes"},
            {"Here's {price} either way. Join us.",act="join",paid=true,need="money",note="{better} chance",tone="money",to="yes"},
        }
        if more then table.insert(a,{"What if I said it pays?",to="work",once=true}) end
        table.insert(a,{"Never mind.",act="leave"})
        return a
    end
    local bye={{"Take care.",act="leave"}}
    list[trait]={id="recruit"..trait,first="open",starts={"no"},nodes={
        open={say=open,ask=asks(true)},work={say=work,ask=asks()},
        yes={say=yes,ask={{"Good. I'll be in touch.",act="leave"}}},no={say=no,ask=bye}}}
end
add("Cautious","Hi. Do I know you? I don't think I know you. I'm just waiting for someone.",
    "Pays how? Weekly? In writing? No, don't put it in writing.",
    "All right. Yes. I've read the news, I know what this is. I'd like to stand near the back.",
    "I can't. I'd be up all night. I'm up most of it as it is.")
add("Loyal","You look like you've got something to say. Go on. I've got time for people who say it.",
    "It isn't about that. Do you look after your people? That's what I'd want to know.",
    "Then I'm in. You look after me and I'll be there when it's raining and everybody else has gone home.",
    "I've already got people. You wouldn't want me if I dropped them that easy.")
add("Bold","You've been looking at me like I owe you money. I don't. What is it?",
    "Everything pays. My cousin gets paid to dress as a crab. What else is there?",
    "Finally. I've been bored since about March. Where do I stand?",
    "Nah. I don't work for people. I tried it once and I ended up in charge, and I hated that too.")
add("Hotheaded","What? Is it the way I'm standing? I'm allowed to stand. It's a sidewalk.",
    "Pays more than being told to smile? Because I got fired for my face. Not what I said. My face.",
    "Yeah. Yeah, okay. I'm already angry, I might as well get paid for it.",
    "No. And don't follow me. I'm going the same way you are, so go another way.")
add("Resourceful","Let me guess. You're lost, you're selling something, or you're hiring. It's the shoes.",
    "I fix boats, phones and one guy's divorce. What you're really asking is what I cost.",
    "I'd have said yes for less, but we'll talk about that when I'm in charge of the money.",
    "It's a good offer. I've just got three better ones and a boat. Ask me when the boat sinks.")
return list
