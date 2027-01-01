# Perpetuity Extended changelog

Newest first. Extended is built on [Perpetuity](https://github.com/wShimp/Perpetuity) 0.5.16 by wShimp.

## 1.1.0: Upgrades and a full check-up

January 1, 2027

This version puts everything since RC28 in one download. It comes with upgrades for your whole crew, a full check of the code, and fixes for what turned up.

### Upgrades for your whole crew
- New under **Crew → Money**. You pay once from crew reserves and keep them, even if you lose every site.
- **Crew weapons:** four steps, from $10,000 to $500,000. Everyone who defends your sites gets a better gun and takes less damage.
- **Training:** three steps, from $5,000 to $100,000. Your defenders and your bodyguard shoot better.
- **Crew size:** up to 20, 30 or 40 people instead of 12.
- The steps and prices come from wShimp's Perpetuity 0.7.2, used under its MIT license. Thank you, wShimp.

### Fewer stutters
- Looking for a locked door took the game 16 to 25 ms each time, which you could feel as a stutter. The mod now looks only when you stop, and doesn't search the same spot again for a minute.
- If an update is ever slow, the log now names the GTA call that took longest.

### Fixed
- Backup you paid for could arrive one or more people short. You now get all three.
- Someone out on a delivery could be let go, given a site or taken along, and the delivery was quietly called off. They now finish it first.

### Known problems
- 1.1.0 passes our simulated tests but hasn't been played yet. The same goes for RC31's raid changes.
- One freeze of about 1.7 seconds showed up in an RC29 log, and its cause isn't known. The new log line should name it if it happens again.
- Where there is no open ground outside a site, raiders can still start closer.
- Some players find the text small at 1440p. There is no setting for the size of the whole menu yet.

## 1.0.0 RC31: Defend your sites

December 31, 2026

In RC30, a raid could take a site from you in under a minute. The raiders started inside it, and defenders ran without guns. RC31 gives you a fair fight and ways to prepare for it.

### Raids come from outside
- At a site you hold, raiders start beyond its last guard post and walk in. They could start 26 m from the middle before, which is inside a large compound like Farm Fix.
- Groups come further apart, so you get more time between them.
- Having more defenders no longer brings more raiders.

### Your crew fights
- The mod now checks that each defender really has a gun, and tries again if GTA didn't hand one over.
- Defenders are told to stand and fight. If one runs anyway, they are called back.
- Workers used to run when a raid started. Now they pick up a gun, join the defense and go back to work afterwards.
- If a gang raids a site it used to hold, its people who were already standing there are still removed. Only the raiders themselves stay.

### Set up a defense
- **Hire a guard:** $400 from crew reserves, up to four per site. Use **Map → Yours**, or **Home** when a raid is planned. They stay until they fall.
- **Call backup:** $600 from reserves, once per raid. Three armed people join the fight. It is the first choice under the raid on **Home**.
- Both also improve your odds in a raid you can't get to. Each raid you miss costs you one hired guard.

### Confirmed in the game
- With RC30, most of the old gang was gone from Farm Fix.

### Known problems
- These changes pass our simulated tests but haven't been used in the game yet.
- Where there is no open ground outside a site, raiders can still start closer.

## 1.0.0 RC30: The old gang leaves

December 31, 2026

RC29 brought your crew to your sites, but the site's first gang was still standing there with them. RC30 takes that gang away.

### The old gang leaves your sites
- GTA places that gang itself, without asking the mod, so RC29 couldn't stop them from appearing. RC30 removes them once they are there.
- Most should be gone before you arrive. Anyone you are looking at stays until you look away, so nobody vanishes in front of you.
- Lab and shop workers who belong to that gang leave too. Your own workers take over.
- If GTA won't let go of someone, the mod hides them until you leave the area.
- Story characters, dogs, strangers and your own crew are left alone. The gang can still attack the site, and still fills the sites it holds.

### Confirmed in the game
- With RC29, guards, workers and the foreman arrived at an owned site.

### Known problems
- Removing the old gang passes our simulated tests but hasn't been used in the game yet. Please report anyone who stays or comes back.
- A site has up to three guards, three workers and its foreman, so a large one can look quieter than it did with the gang in it.

## 1.0.0 RC29: Your sites stay yours

December 31, 2026

GTA was putting a site's first gang back in it after a restart, even when the site was yours. RC29 keeps them out.

### Your sites stay yours after a restart
- The gang a site started with no longer comes back while your crew holds it. They can still attack it, and they still fill sites they hold themselves.
- If GTA has already put some of them there, they stay neutral and change into your crew's clothes once one of your people is there to copy.
- You never lost the site when this happened. It stayed yours in your campaign, but the wrong people were standing in it.
- GTA's own map card still names the first gang. That text belongs to the game, and the mod can't change it.

### Also fixed
- Guards and workers could stay away for a whole visit while they waited for the foreman's own people. They now wait 12 seconds at most.
- After a story mission or loading another save, your sites could follow different rules until you restarted the game. They now work the same all session.
- Sites that GTA shuts after a fight now reopen all session too. Until now this only happened after a story mission or loading another save.

### Known problems
- RC29 passes our simulated tests but hasn't been used in the game yet. Please report anything that feels wrong.
- In the first RC28 session we have a log for, slow updates fell from 525 to about 20. That's a good sign for RC26's stutter, but the sessions differ in length and it's only one.

## 1.0.0 RC28: A menu made for the controller

December 31, 2026

The menu is rebuilt around the controller. Every page now uses the same buttons, and it opens on a list of what needs you.

### The same buttons on every page
- LB / RB change the tab, LT / RT change the section, the D-pad or left stick moves, A opens the actions and B goes back one step.
- X sets your GPS to the site, job or run you have selected. Y explains the page you are on.
- The D-pad never throws you out to the tabs or into another section.
- On a keyboard: Q / E for tabs, Z / C for sections, the arrow keys, Enter, Backspace, X for the GPS and H for help.
- PlayStation controllers use the matching buttons: L1 / R1, L2 / R2, Cross, Circle, Square and Triangle.

### Home, a new first page
- Home lists what is waiting for you, most urgent first: turf wars, planned raids, a bodyguard who is down, a run in progress, John's job, sites with nobody in charge, stores that are nearly full, John's prospects and choosing your first Home.
- You can take John's job there, or go straight to the page that deals with the rest.
- News is Home's second section.

### Pages that moved
- The tabs run along the top, with each tab's sections below them.
- Contracts is now Jobs, split into Current and Finished.
- Map is split into Yours, Rivals, All sites and Gangs. A site's actions now include Make this Home.
- Crew is split into People, Recruit, Sites, Money and Name. These were Roster, Recruit, Assignments, Funds and Name.
- Runs has a section for what is on the road. Options opens on Gameplay, and its cards are now sections.

Your campaign, colors, fonts, themes and the way you open the menu haven't changed.

### Known problems
- The new menu passes our simulated tests but hasn't been used in the game yet. Please report anything that feels wrong.
- RC27's changes, including the fix for RC26's stutter, haven't been played in the game yet either.

## 1.0.0 RC27: Talk to anyone you look at

December 31, 2026

The sites you hold now have guards and workers in them, starting a conversation is one button press, and people on the street vary from terrible to very good. The door search behind a stutter in RC26 runs far less often.

### Your sites have people in them
- Guards and workers now come to every site you hold: up to three workers, and guards at its posts. They come even if the foreman can't be brought in.
- Workers check stock, take notes and move around while someone is in charge. Without a foreman or manager they stand about. They carry no weapon, don't count in a raid and run when one starts. One who dies is replaced after 30 minutes.
- A foreman or manager has a site make product 15% to 75% faster, and Trust adds a little more. Rarity decides how much.
- When a product's store is three quarters full, a manager sends up to 10 units to the safest buyer and leaves you at least half. It pays what sending crew pays, and a load can be lost. At most one load leaves every 20 minutes, or every 10 in Quick mode.
- Work lights hang over your workers after dark and indoors, because GTA leaves cleared sites dark.
- To turn all of this off, use **Options → Jobs and alerts → Site crew**.

### Talk to anyone you look at
- Hold L2 / LT and press Triangle / Y, or hold the right mouse button and press U, to talk to the person nearest the middle of your screen within 10 m. It no longer depends on who GTA has focused.
- It works on people in the street, calm gang members, your bodyguard and John's targets. You can let go of the trigger once the talk is open.
- If someone can't talk, a message says why, such as a weapon in your hand or a full crew.
- Holding L2 / LT alone now reaches people on the street up to 10 m away. It was 3.5 m.

### People off the street
- Everyone you ask on the street is now Common, Uncommon, Rare or Elite. You see which before you ask.
- Most are Common, and they're bad at the job: normal health, poor aim, and as a manager they usually cost more than they bring in. Only 3 in 100 are Elite, who are better than anyone you could hire before.
- Far fewer say yes. At reputation 2 it's 19% for a Common person and 5% for an Elite one. Paying $100 adds 10 points.
- Common and Uncommon people don't get the strength of their temperament until Trust 5.
- John's prospects are always Rare, with the same odds as before. People already in your crew keep their stats.

### Crew reserves
- Your crew can now set aside up to $500,000. It was $25,000. For $1,000,000, change **Options → Jobs and alerts → Crew reserve limit**.
- Lowering the limit never takes money away. Rival families still hold up to $25,000, and more than that doesn't make your crew stronger in raids.

### Fixed
- People at your own sites were there but invisible and motionless. GTA creates them unseen, and the mod refused the ones GTA had marked as script characters before it showed them.
- Guards at your sites carried no weapon.
- A talk could close at once when something passed between you and the other person.
- You couldn't talk to anyone while a takeover was waiting to be decided.
- The game stuttered at sites the mod was keeping open. RC26 searched every door in the game several times a second. It now searches far less often. This fix hasn't been confirmed in the game yet.

### Known problems
- RC27 passes our simulated tests but hasn't been played in the game yet. Please report what you see.
- GTA's own lights and furniture inside a site can't be switched by the mod. The work lights are the mod's own.
- Shipments your managers send are not driven through the world. You see them under **Working for you** on the Runs page.
- GTA's own greeting also uses L2 / LT, so the person may answer both of you.

## 1.0.0 RC26: John Dog, rewritten, and sites that stay open

December 30, 2026

John Dog has been rewritten, and sites no longer lock you out after a fight.

### A John Dog who sounds like a person
- All 100 letters, his texts, small talk, place hints and remarks after a job are rewritten, along with what he says about each of the 50 targets.
- He's private, a bit fussy and worried about you. He also loses his glasses.

### Where the names come from
- John helped write a state program that was meant to find people who couldn't get out before a hurricane. It got good at spotting anyone in trouble. The state threw the ordinary names away, and he kept them.
- The list never says whether a person will cause trouble or get hurt by it. That's why he checks, why he wants you to look for yourself, and why he sometimes gets it wrong.
- The story still runs across all 50 jobs, with the same targets and the same ending.

### Every job is about stopping someone
- John's letters say who is being hurt and who's next, and ask you to stop the person doing it. His order is now "Neutralize".
- The step on screen still says "Kill", because a wounded target doesn't finish the job.

### Sites stay open
- Any site you could go into stays that way after a fight: yours, a rival's, empty or waiting for your crew. GTA's closed period ends once you're about 215 m away and it's quiet.
- Locked doors at your sites, and at any site GTA has shut, unlock when you walk up. If one won't, press H or hold D-pad Left to go through it.
- Fixed: a site you had just taken could stay shut for a game day or longer, and shut again after another fight.

### At home in Leonida
- He talks about Little Cuba, the Grassrivers, Port Gellhorn, hurricanes and falling iguanas.
- With Real Florida Overhaul, his places change to the real names. His hints no longer mention shops by name, so they fit either way.

### Your save
- Campaigns carry over. Letters you already have show their new text.

## 1.0.0 RC25: Takeovers you can follow, and easier recruiting

December 30, 2026

You can now see at a glance whether a site can be taken, and the mod gives you more room to breathe.

### Takeovers you can follow
- A line at the top of the screen says whether the site you are in can be taken, who is still in the way and what to do next.
- Defenders who are badly hurt and have stopped moving no longer count, whoever shot them. Neither do guards who ran.
- A leader who is down but alive opens the site too, once the guards are out.
- Fixed: a site without a leader could stay closed for good after everyone was cleared, because one person had vanished, run off or been shot by another gang.

### Hire anyone
- Ask people on the street to join your crew. Put your weapon away and keep holding L2 / LT or the right mouse button on someone for about a second. You see your odds first, and your reputation raises them.
- John texts you prospects. Tap **Ask them** or find the name in **Crew → Recruit**. Your reputation sets those odds too.

### Your buildings open
- At a site you own, a locked door unlocks when you walk up to it. Doors that GTA had sealed stayed shut until RC26.

### Calmer by default
- Turf wars, street encounters, jobs and John's texts come about half as often or less. Minor gang news stays in News.
- **Options → Jobs and alerts → Quick mode** brings the old pace back.

### Who can see you
- An eye appears over anyone who can see you: white, then yellow, then red just before they act. An arrow points to them if they are off screen.

### Known problems
- If a building at your site stays locked, send your `vise.log`. It says whether GTA sealed that door.
- If a takeover doesn't open, send your `vise.log`. It now lists who was still in the way.

## 1.0.0 RC24: Sometimes John has half the story

December 30, 2026

In five of John Dog's 50 jobs, the person he names turns out to be the one in danger.

### Sometimes John has half the story
- The men around the target aren't his bodyguards. They came to kill him.
- Watch for a few seconds and John texts you that he got it wrong. Your step, the map and the health bar change to protecting the target.
- Stop the attackers and you get the full fee, a new lead and a different closing letter.
- If you take too long, one of them goes for him. If he dies, there is no fee and the story goes on.
- If you kill him before John knows, he pays you and owns the mistake.
- John doesn't say which five jobs. He doesn't know either.

### For mod makers
- `job_finished` now carries `saved` when the player protected the target.

### Known problems
- You can't talk to those five targets or lure them away.
- GTA's phone keeps 16 of his texts readable at a time. After a long chat he says good-bye until you put the phone away.

## 1.0.0 RC23: Every job from the phone and map

December 30, 2026

This release lets you play every one of John Dog's jobs from GTA's phone and map. You never have to open the menu for a job.

### Jobs by phone
- John's letters arrive as texts. The last one always says who, why, where and how much.
- **What now?** gives your next step and where to look first.
- **I can't find them** checks for a better spot when a target doesn't appear.
- **I can't do this one** drops a job, after asking you to confirm.
- When you tell him it's done, he writes back with your pay and how the story goes on.
- His app has the same choices under **More**. His picture on the map opens a waiting job, as before.
- Contracts in the menu keeps every letter and what each job paid.

### Gang news from John
- He texts you when somebody attacks one of your places, with the time you have left. Reply **Set my GPS** to go there.
- He also passes on fights, new leaders and sites that change hands. Routine news comes at least a minute apart.
- If you choose **Jobs only**, or turn his texts off, you get the usual alerts instead.

### A clearer screen
- The site panel only shows during a fight or when a site is alerted.

### Known problems
- GTA's phone keeps 16 of his texts readable at a time. After a long chat he says good-bye until you put the phone away.
- John's conversation can show as unread again after a longer chat.

## 1.0.0 RC22: A new John Dog and one story

December 30, 2026

This release gives John Dog a new character and tells one new story across all 50 of his jobs.

### A new John Dog
- He is an anonymous man who watches people in Leonida who hurt others and get away with it. He has no clients, and he pays you himself. You never learn who he is.
- All 100 letters are new. The 50 jobs now tell one story, from a small-time crook to the person behind all of them.
- Every target has a new reason that says plainly what they did.
- The conversations with all 50 targets and the clues you collect fit the new story.
- His texts, tip-offs and remarks about your work are new too. He cares whether bystanders get hurt, and he admits it when he isn't sure.

### Your saves
- Your campaign continues where it was, with the same job, money, crew and sites.
- Letters you already have show their new text. John's old messages are removed from News.
- One target has a new name. Owen Finch is now Owen Frost.

### Known problems
- John's conversation can show as unread again after a longer chat.

## 1.0.0 RC21: Fixes from the first long play session

December 30, 2026

This release fixes what the first long play session found, and brings in the first features from wShimp's Perpetuity 0.6.0.

### Fixed
- Enemies who are down now count as out of the fight. You no longer have to finish everyone to take or hold a site.
- A turf war ends when one side has nobody standing. When its time runs out, one last minute starts and then it is over.
- The site panel shows who is standing, down and dead on both sides.
- Targets no longer steal your car while you follow them. They stay on foot.
- If BuckMe can't confirm a payment, answering that you didn't get it can no longer pay you twice.

### Changed
- One talk button everywhere: hold LT / L2 or the right mouse button, or press U. D-pad Right and H no longer start conversations.
- A tip explains what to do with someone who is down. One more hit or a kick finishes them.
- Events no longer pile up. After a fight or a job, nothing new starts for about two and a half minutes, and random street encounters are about four times rarer.
- Following a target is more forgiving. Being seen only counts within 20 m, and you have 45 seconds to catch up if you lose them.

### Added from Perpetuity 0.6.0
- Sites without a leader can be taken, at a lower chance.
- An ally who gets promoted to lead a rival site turns on you.
- Guards and raiders arrive at better, separate places at all 38 sites.
- Street encounters appear at varied distances and use the gang that is really nearby.
- 123 story characters have their real names.

### Known problems
- John's conversation can show as unread again after a longer chat.

## 1.0.0 RC20: Repairs

December 30, 2026

A repair release. A full review of everything Extended adds found problems in RC19, some of them serious. If you have RC19, please update.

### Added
- **Options > About and restart > Start a new campaign.** It begins a fresh campaign for the story you have loaded. Save the game afterwards. The old campaign stays with the saves you made before.
- More than 50 new tests for the features Extended adds.

### Changed
- John's pictures are prepared a little at a time, so they no longer use too much of VISE's time in one go.
- Walkthroughs wait until you are out of danger, and messages that arrive during one are shown afterwards.
- The guides now say exactly when rivals post extra guards and which crew members keep their clothes.

### Fixed
- Opening the Options tab could stop the mod.
- John's pictures could stop the mod when it started.
- Ordering a raid on a family that was on alert could leave a campaign that wouldn't load again.
- When VISE's storage was nearly full, campaigns could be refused at the next start.
- John's targets could no longer be talked to after loading a save.
- Jobs from other mods never worked.
- Conversations with your crew and gang leaders can be picked up again after you walk away.
- Drug runs: you can hand over a load when the ambushers haven't noticed you, a cleared ambush stays cleared, and dying before pickup no longer locks John's supplier.
- The Compatibility page finds Real Florida Overhaul.
- Setup no longer reports a failure when a file it replaces is write-protected.

### Known problems
- John's conversation can show as unread again after a longer chat.

## 1.0.0 RC19: Texting with John

December 30, 2026

### Added
- Real conversations with John in GTA's Messages. Ask who the target is, what pays extra or what to do next. Only **I'll do it** takes a job.
- After a kill, tell him **It's done** or give an answer that fits how it went. Your money never waits for it.
- Between jobs, ask for work, your payday or news.
- True tip-offs about raids, turf wars, families without a leader, full stockrooms, police interest and John's supplier. **Set my GPS** takes you to a gang site.
- Payday texts, one reminder when a job sits too long, and small talk you can answer.
- **What John writes about**: Everything, Jobs and tips, or Jobs only.

### Changed
- John never calls. If you call him, he texts back.

## 1.0.0 RC18: A new look for John

December 30, 2026

### Changed
- John is now a hat, mirrored glasses and a turned-up collar. His picture changes with each text: a letter for a new job, cash when you are paid, a watch when you pass.

## 1.0.0 RC17: One cartoon style

December 30, 2026

### Changed
- The logo and John's picture share one cartoon style.

## 1.0.0 RC16: John's app and map picture

December 30, 2026

### Added
- John Dog's own app on GTA's phone. It shows the job, place, pay and current step, and lets you take the job, set the GPS or read his letter.
- John's picture marks his jobs on the map: a white ring for one that is waiting, a gold ring for the area you are searching. Drive to a waiting job to take it there.
- A disguised portrait of John on his texts, app and map marker.

## 1.0.0 RC15: Targets that move, and jobs from other mods

December 30, 2026

### Added
- Targets follow a routine. They sit, lean, smoke or take a call, and move between stops with their guards.
- Guards warn you before they fight. A weapon in your hand makes them nervous faster.
- Follow a target for two stops to learn their routine, then have John get them alone.
- Conversations for all 50 targets, your bodyguard and gang leaders in the street, plus two longer stories told over several game days.
- Buy crew members a pistol, submachine gun, shotgun or rifle. They keep it, and they keep their clothes.
- A switch for crew wages.
- Families you keep hitting post up to three more guards, and may send scouts before a raid.
- Other mods can bring jobs for John to pass on. The add-on guide explains how.
- **Lighter updates**, for when your frame rate drops.

## 1.0.0 RC14: Leaving after a talk

December 29, 2026

### Added
- Sounds for opening a conversation, moving between lines and each kind of answer.

### Fixed
- A target you let go walks off with their guards and is gone once out of sight.
- Targets and guards no longer wait on roofs.

## 1.0.0 RC13: A new menu

December 29, 2026

### Added
- **Where messages appear**: right side, top center or as texts on GTA's phone.

### Changed
- The menu is redesigned. Tabs run down the left with a live line under each, every page says what it is for, and Options opens on seven cards.
- Messages moved to the right side, clear of GTA's prompts, texts and calls.
- Jobs show as four steps, with your next step in plain words.

## 1.0.0 RC12: Hold to talk

December 29, 2026

### Added
- Hold L2 / LT or the right mouse button to talk, and let go to walk away. **Hold to talk** switches it off.

## 1.0.0 RC11: Conversations

December 29, 2026

### Added
- Talk to John's first ten targets, then let them go, take their money or do the job.
- Question gang members who are down. They may know about a planned raid, an officer or a site with nobody in charge.
- **People > Leads** keeps what you learned and who told you. A lead can open new lines later.
- Switches for the talk prompt and the conversation camera.

### Changed
- Questioning no longer depends on chance. What you can say depends on what you know.

## 1.0.0 RC10: Menu motion

December 29, 2026

### Added
- Menu pages fade and slide. **Menu motion** switches it off.

## 1.0.0 RC9: Drug runs

December 29, 2026

### Added
- The **Runs** tab. Your sites make weed, pills and contraband to sell to one of three buyers.
- Drive a load yourself, or send a crew member for about half the pay.
- Heat from every run, ambushes, and rival shipments you can take.
- A first load on credit from John's supplier if you have no site.

## 1.0.0 RC8: Walkthroughs

December 29, 2026

### Added
- Optional walkthroughs of your first job, the menu, taking territory and your crew. They cut between the real places, with captions.

## 1.0.0 RC7: Themes and a screen you arrange

December 29, 2026

### Added
- Four themes (Sunset, Original, Dark and High contrast) and a choice of accent color.
- **Arrange your screen** moves, resizes, fades or hides everything the mod shows.
- A Compatibility page that checks VISE, saving, the original mod, Real Florida Overhaul and shared keys.
- A summary after each job, and a health bar for wounded targets and gang bosses.
- Reply **Any work?** to bring John's next letter closer.

### Changed
- Options is split into short pages.
- Taking a job sets the GPS. If you die, the job stays open and the route comes back.

## 1.0.0 RC6: Fairer fights and new shortcuts

December 29, 2026

### Changed
- Only contract targets, their bodyguards and gang bosses are tougher than GTA made them. Everyone else fights normally.
- The menu opens with **Page Down** instead of F3, and with **R3 + D-pad Up** on a controller, to stay clear of other mods. You can change both.

## 1.0.0 RC5: The oldest build on file

December 29, 2026

The earliest build with a saved copy, so there is nothing to compare it with. It already had John's contracts and his texts, raids and turf wars, crew bosses, bodyguards, rivals, street encounters, the journal and support for Real Florida Overhaul. RC1 to RC4 have no saved copies.
