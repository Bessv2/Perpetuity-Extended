-- What each walkthrough shows and says. `at` is a place, `tab` a menu page.
--   city, job (this contract's search area), rival / own (nearest site), me, map
-- far and high place the camera, in meters from the spot it looks at.
return {
    {id="job",name="Your first job",offer="See how John Dog's jobs work, from the first text to the money.",shots={
        {at="city",far=260,high=130,title="John Dog has a name for you.",text="He watches people who hurt others and get away with it. He tells you who and why, and pays you himself. You never meet him. Jobs earn you your first money and reputation here."},
        {at="job",far=110,high=70,title="This is the search area.",text="Take a job and the route here is set for you. Your target is somewhere inside the circle, usually with guards. Text John and ask What now? to hear which corner to try first."},
        {at="job",far=55,high=30,title="Find the right person.",text="Get within 25 m and keep them in clear view for a second. The mod names and marks them. From farther away, use binoculars, a camera or a scope. Some will talk if you walk right up to them, and you can let them go."},
        {at="job",far=38,high=16,title="Expect a harder fight.",text="Targets and their own guards take more hits and aim better than anyone else. A bar at the top shows how much health your target has left once they're hurt."},
        {at="job",far=80,high=45,title="Bonuses are up to you.",text="Each job has two, such as staying unseen or hurting nobody else. Break one and you lose only that part of the pay."},
        {at="me",far=7,high=2.4,title="Get clear and get paid.",text="The money reaches BuckMe at 9 AM. With money you can fund a crew, and a crew can hold territory. You can do all of it from your phone and the map. If you don't like a job, answer Not now and John asks again later."},
    }},
    {id="menu",name="The menu",offer="Take a short look at what each page of the menu is for.",shots={
        {tab=8,title="Home: what needs you.",text="The menu opens here. Pick something on the left to see what you can do about it. LB and RB change the tab, LT and RT the section inside it. On a keyboard that's Q and E, then Z and C. News is the second section."},
        {tab=1,title="Jobs: John's files.",text="John texts you every job, so you never need this page to play one. Look here to read his letters again and see what past jobs paid."},
        {tab=3,title="Crew: the people you hire.",text="See who works for you, put them in charge of sites, call a bodyguard and set money aside for raids."},
        {tab=4,title="Map: who holds what.",text="Your sites, your rivals' sites and every site have a section each. Pick one to see its income, set a route or order a raid."},
        {tab=2,title="Runs: sell what your sites make.",text="Choose a product and a buyer, then drive it there or send a recruit. Rival shipments show up here too."},
        {tab=5,title="People: everyone you've met.",text="Rivals, crew, targets and bystanders keep their own history here, including who remembers you."},
        {tab=7,title="Options: make it yours.",text="Switch features off, change the colors, arrange the screen, pick your menu key and see these walkthroughs again."},
    }},
    {id="territory",name="Taking territory",offer="This site belongs to a gang. See how to take it from them.",shots={
        {at="rival",far=120,high=75,title="Every site belongs to someone.",text="Gangs earn money from places like this one. The crest on your map shows who holds each site."},
        {at="rival",far=60,high=32,title="One person runs it.",text="Take out the leader and the site is open. They're tougher than their people. Question a member of the gang to learn who and where the leader is."},
        {at="rival",far=45,high=20,title="Clear more guards for better odds.",text="With only the leader down, your crew has a 50% chance to take the site. Each guard you clear raises it, and clearing them all makes it certain. Down counts as cleared."},
        {at="rival",far=190,high=110,title="Then get 185 m away.",text="Leaving decides it. If the site falls to you, your crew moves in a day later and it starts to pay. Some sites also have GTA's own objectives to finish first."},
        {at="own",far=70,high=40,title="Hold on to it.",text="Rivals come for sites that pay. John texts you when he hears of it, and the map shows the time left. Go and fight, or leave it to the crew you put in charge."},
        {at="map",title="Send your own raids.",text="Once you hold a working site, open Map, choose a rival's site and order a raid. It costs money from your crew's reserves, and you can join in."},
    }},
    {id="runs",name="Drug runs",offer="Your site makes something you can sell. See how a run works.",shots={
        {at="own",far=95,high=60,title="Your sites make product.",text="Some sites fill up with weed, pills or contraband while you play, whether you're there or not. More sites and stash houses let you hold more."},
        {at="own",far=45,high=20,title="Pick it up in any car.",text="Drive to the site and stop for two seconds. The load goes in your car and stays there. To switch cars, stop the new one right beside it."},
        {at="city",far=230,high=110,title="Expect company.",text="Rivals may wait near the buyer, and their leader is tougher than the rest. Each run also raises your heat. High heat can bring the police, and it cools down with time."},
        {at="me",far=7,high=2.4,title="Hand it over.",text="Stop at the buyer with nobody chasing you, and the money reaches BuckMe at 9 AM. If the car is destroyed or you go down, you lose that load but never the site."},
        {at="map",title="Rivals move product too.",text="When you hear about a shipment, get there in time, clear the crew guarding it and take the load. It's marked on your map until it moves on."},
        {tab=2,title="Runs: pick a product and a buyer.",text="Buyers who are far away or on rival ground pay more. Drive it yourself for full pay, or send a free recruit for about half. No site yet? A supplier John knows may lend you a first load."},
    }},
    {id="crew",name="Your crew",offer="You have your first recruit. See what they can do for you.",shots={
        {at="me",far=7,high=2.4,title="You're not alone anymore.",text="Recruits wait in Crew, under People. They remember what happens to them, and they get better as they earn trust."},
        {at="own",far=70,high=38,title="Put someone in charge.",text="A site you hold runs under a local foreman until you send a manager. Managers earn trust while they run it, and you can move or recall them."},
        {at="me",far=9,high=3,title="Bring a bodyguard.",text="Choose a recruit under People, then Manage, then Bring as bodyguard. If they go down, stand next to them and give first aid from the same page."},
        {at="map",title="Money for a fight.",text="Under Money, set aside part of your BuckMe earnings. Raids are paid from these reserves, and a crew with more money sends help sooner."},
    }},
}
