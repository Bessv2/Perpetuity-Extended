// Edit correspondence directly in src/dispatches.luau.
const fs=require("node:fs"),path=require("node:path");
// The original release this fork is based on, then our own version.
const buildVersion="0.5.16",extendedVersion="1.1.0";
const base=path.resolve(__dirname,'release/Extended');
const read=file=>fs.readFileSync(path.join(__dirname,'src',file+'.luau'),'utf8').replace(/^\uFEFF/,'').trim();
// Reuse the display strings of the local VISE menu (MIT, see NOTICES.txt).
// No trainer or trainer state is needed for this lookup at runtime.
const captions=require("./art/captions.json");
if(captions.length!==106) throw Error('Incomplete VISE display strings');
// Adjacent species entries share a model-hash annotation in the bundle.
// Keep the per-model references in the source for catalog maintenance.
// Keep the editable resident list in decimeters. Two printable bytes per
// signed offset leave room for raid logic under VISE's per-module limit.
function residentSource() {
  const encoded=read('residents').replace(/\{([0-9,-]+)\}/g,(_,list)=>{
    const xyz=list.split(',').map(Number);
    if (xyz.length%3 || xyz.some(n=>!Number.isInteger(n)||n< -800||n>=800)) throw Error("Invalid resident offsets");
    return 'offsets("'+xyz.map(n=>String.fromCharCode(40+Math.floor((n+800)/40),40+(n+800)%40)).join('')+'")';
  });
  return `local function offsets(text)
local xyz=table.create(#text/2)
for i=1,#text,2 do
local a,b=string.byte(text,i,i+1)
xyz[(i+1)/2]=(a-40)*40+b-840
end
return xyz
end
`+encoded;
}
const source=file=>file==='residents'?residentSource():file==='species'?read(file).replace(/, +-- [^\n]+-- vise-validate: model-hash\r?\n *(?=\[")/g,','):read(file);
const section=(name,file)=>'\nlocal '+name+' = (function()\n'+source(file)
  .replace('__PERPETUITY_VERSION__',buildVersion).replace('__EXTENDED_VERSION__',extendedVersion)
  // The VISE menu's first 50 entries are firearms, ending with the two MGs.
  .replace('-- PERPETUITY_FIREARMS',()=>captions.slice(0,50).map(row=>row.split('=')[0]+'=true').join(','))
  .replace('-- VISE_ITEM_CAPTIONS',()=>captions.join(',')+'\n')+'\nend)()\n';
const header='-- Perpetuity Extended '+extendedVersion+' | based on Perpetuity '+buildVersion+' by wShimp | GTA VI story mode | R3 + D-pad Up or Page Down (default)\n';
// The mod is many small files that load each other. VISE runs each file once
// per script and hands every caller the same table. One row per packaged file:
//   loads     packaged files it reads, as {local name: file}
//   names     locals taken from those files
//   sections  source files in order, as {local name: source file}
//   gives     what other files can read from it
// Rows go from the bottom up, so a file can only load rows above it.
const files=[
  {name:'look',sections:{Theme:'theme',Arrange:'arrange',Face:'johnface',Incognito:'incognito'},gives:{theme:'Theme',arrange:'Arrange',incognito:'Incognito'}},
  {name:'extras',loads:{Look:'look'},names:{Theme:'Look.theme',Arrange:'Look.arrange'},sections:{Extras:'extras',Arranging:'arranging',validText:'labeltext',Guests:'guestjobs',Addons:'addons'},gives:{extras:'Extras',arranging:'Arranging',guests:'Guests',addons:'Addons'}},
  // Everything Extended's people say, apart from the walkthroughs.
  {name:'dialog',sections:{Lines:'lines'},gives:{lines:'Lines'}},
  // Walkthroughs of the jobs, the menu, territory, runs and the crew.
  {name:'tours',loads:{Look:'look'},names:{Theme:'Look.theme'},sections:{Shots:'tourshots',Tours:'tours',TourView:'tourview'},gives:{tours:'Tours',tourView:'TourView'}},
  // Conversations: how a scene runs, what it teaches you and every written scene.
  {name:'talks',loads:{Look:'look'},names:{Theme:'Look.theme'},sections:{Known:'known',Recruit:'recruit',Talk:'talk',Book:'leadbook',Scenes:'scenestreet',Scenes2:'scenecircle',Asks:'scenerecruit',Circle:'talkcircle',Second:'scenetargets2',Third:'scenetargets3',Fourth:'scenetargets4',Fifth:'scenetargets5',Targets:'scenetargets',Street:'talkstreet',Field:'talkfield',View:'talkview',Leads:'leadview',Focus:'focustalk'},
    gives:{known:'Known',recruit:'Recruit',talk:'Talk',book:'Book',street:'Street',targets:'Targets',field:'Field',view:'View',leads:'Leads',focus:'Focus'}},
  {name:'figure',sections:{Figure:'figure'},gives:{figure:'Figure'}},
  {name:'crew',loads:{Drawn:'figure',Look:'look',Said:'dialog'},names:{Lines:'Said.lines',Figure:'Drawn.figure',Theme:'Look.theme'},
    sections:{Economy:'economy',World:'catalog',Districts:'districts',Tips:'tips',Venues:'venues',ScenePlay:'sceneplay',DriveBy:'driveby',Memorials:'memorials',
      Encounters:'encounters',Ownership:'ownership',Notices:'notices',Journal:'history',GivenNames:'givennames',Gear:'gear',Upgrades:'upgrades',Tactics:'tactics',Bodyguard:'bodyguard',CrewName:'crewname',Crew:'crew'},
    gives:{economy:'Economy',world:'World',venues:'Venues',districts:'Districts',tips:'Tips',encounters:'Encounters',ownership:'Ownership',notices:'Notices',
      figure:'Figure',journal:'Journal',given:'GivenNames',bodyguard:'Bodyguard',crewName:'CrewName',crew:'Crew',gear:'Gear',upgrades:'Upgrades',tactics:'Tactics'}},
  {name:'places',sections:{Species:'species',Ambient:'ambient',Anchors:'anchors',Residents:'residents',Deployment:'deployment',Workers:'workers',Kennels:'kennels',LocalSpawns:'localspawns',Neighborhoods:'neighborhoods'},
    gives:{species:'Species',ambient:'Ambient',deployment:'Deployment',localSpawns:'LocalSpawns',neighborhoods:'Neighborhoods',residents:'Residents',workers:'Workers'}},
  {name:'people',loads:{Drawn:'figure',Places:'places',Look:'look',Talks:'talks'},names:{StreetTalk:'Talks.street',Figure:'Drawn.figure',Theme:'Look.theme',Species:'Places.species',Ambient:'Places.ambient'},
    sections:{Features:'features',Options:'options',SiteView:'siteview',Funds:'funds',Orders:'orders',Reports:'reports',Standing:'standing',Anatomy:'anatomy',Injuries:'injuries',Connections:'connections',
      Replies:'replies',Voices:'voices',Reactions:'reactions',validLabel:'labeltext',Names:'names',Rivals:'rivals',People:'people'},
    gives:{features:'Features',options:'Options',neighborhoods:'Places.neighborhoods',siteView:'SiteView',funds:'Funds',orders:'Orders',injuries:'Injuries',figure:'Figure',
      people:'People',ambient:'Ambient',localSpawns:'Places.localSpawns',deployment:'Places.deployment',residents:'Places.residents',workers:'Places.workers'}},
  {name:'letters',loads:{LocationBook:'crew',Own:'extras'},names:{Guests:'Own.guests',Districts:'LocationBook.districts',Tips:'LocationBook.tips',Venues:'LocationBook.venues'},
    sections:{Cases:'cases',Twists:'twists',Hunts:'hunts',validLabel:'labeltext',LocalNews:'localnews',Chronicle:'chronicle',Activity:'activity',Contracts:'contracts',Dispatches:'dispatches',Legacy:'legacy',Mail:'mail'},
    gives:{localNews:'LocalNews',chronicle:'Chronicle',activity:'Activity',contracts:'Contracts',mail:'Mail',hunts:'Hunts'}},
  // Drug runs: the rules, what happens in the world and the menu tab's controls.
  {name:'runs',sections:{Footing:'footing',Runs:'runs',RunField:'runfield',RunsMenu:'runsmenu',Staff:'staff'},gives:{footing:'Footing',runs:'Runs',field:'RunField',menu:'RunsMenu',staff:'Staff'}},
  {name:'emblems',sections:{Emblems:'emblems'},gives:{emblems:'Emblems'}},
  {name:'content',loads:{Letters:'letters',Marks:'emblems',Look:'look'},names:{Emblems:'Marks.emblems',Incognito:'Look.incognito'},
    sections:{HuntParty:'huntparty',Departure:'departure',Routine:'routine',Tail:'tail',Natural:'natural',Watch:'watch',Search:'search',Assault:'assault',Optics:'optics',Sight:'sight',Raid:'raid',Team:'team',Controller:'controller',ControlPass:'controlpass',MapMarkers:'markers',Services:'services'},
    gives:{localNews:'Letters.localNews',chronicle:'Letters.chronicle',activity:'Letters.activity',contracts:'Letters.contracts',mail:'Letters.mail',hunts:'Letters.hunts',
      controller:'Controller',control:'ControlPass',huntParty:'HuntParty',departure:'Departure',natural:'Natural',watch:'Watch',search:'Search',assault:'Assault',optics:'Optics',sight:'Sight',raid:'Raid',team:'Team',mapMarkers:'MapMarkers',services:'Services'}},
  {name:'screen',loads:{personnel:'crew',components:'people',Marks:'emblems',Play:'content',Look:'look',Walk:'tours',Talks:'talks'},
    names:{Incognito:'Look.incognito',TourView:'Walk.tourView',TalkView:'Talks.view',LeadView:'Talks.leads',Theme:'Look.theme',Notices:'personnel.notices',Figure:'personnel.figure',Team:'Play.team',Emblems:'Marks.emblems'},
    sections:{FamilyView:'familyview',MapKey:'mapkey',Detect:'detect',Atlas:'atlas',Navigation:'navigation',Header:'header',Controls:'controls',Brand:'brand',Inbox:'inbox',CrewPanel:'crewpanel',Hud:'hud',SettingsPage:'settingspage',RunsPage:'runspage',HomePage:'homepage',Motion:'motion',JohnView:'johnview',Interface:'display'},
    gives:{display:'Interface'}},
  {name:'rules',loads:{personnel:'crew',components:'people',content:'content',Talks:'talks',Said:'dialog'},names:{Known:'Talks.known',Recruit:'Talks.recruit',Lines:'Said.lines',Mail:'content.mail',Neighborhoods:'components.neighborhoods'},
    sections:{Systems:'sim'},gives:{systems:'Systems'}},
  // Player guidance and the other hooks into the game.
  {name:'guide',loads:{Look:'look'},names:{Incognito:'Look.incognito'},sections:{Moods:'johnmoods',Steps:'steps',Original:'original',Campaigns:'campaigns',PlaceNames:'placenames',SmallTalk:'smalltalk',JohnApp:'johnapp',Chat:'chat',Phone:'phone',MenuKey:'menukey',Compat:'compat',MenuInfo:'menuinfo',MenuNav:'menunav',Home:'home',Doors:'doors'},
    gives:{steps:'Steps',original:'Original',campaigns:'Campaigns',names:'PlaceNames',phone:'Phone',menuKey:'MenuKey',compat:'Compat',menuInfo:'MenuInfo',menuNav:'MenuNav',home:'Home',doors:'Doors'}},
  {name:null,loads:{personnel:'crew',components:'people',content:'content',screen:'screen',rules:'rules',guide:'guide',Look:'look',Own:'extras',Walk:'tours',Said:'dialog',Deals:'runs',Talks:'talks'},
    names:{TalkField:'Talks.field',FocusTalk:'Talks.focus',Known:'Talks.known',LeadView:'Talks.leads',Runs:'Deals.runs',RunField:'Deals.field',Footing:'Deals.footing',RunsMenu:'Deals.menu',Staff:'Deals.staff',Lines:'Said.lines',Tours:'Walk.tours',Theme:'Look.theme',Arranging:'Own.arranging',World:'personnel.world',Notices:'personnel.notices',Controller:'content.controller',Mail:'content.mail',ControlPass:'content.control',Interface:'screen.display',Systems:'rules.systems',
      MapMarkers:'content.mapMarkers',Figure:'components.figure',People:'components.people',Team:'content.team',Journal:'personnel.journal',Ambient:'components.ambient'},
    sections:{Settings:'config',Start:'runtime'},
    ending:'if type(vise)~="table" then return {Systems,World,Settings,Start,Interface,Mail} end -- Luau CLI tests\nStart(vise, World, Settings, Systems(World, Settings), Interface, require("world_nav"), require("npc_director"), require("ui_kit_input"), require("ui_kit_game"))\n'},
];
// VISE limits each source file to 256 KiB. Stop well before it, so there is
// always room to fix something. Split a file that gets here.
const comfortable=230000;
// Keep the source, literals and validation comments intact. Only remove
// spaces adjoining delimiters in executable code.
function compact(text) {
  return text.replace(/--[^\n]*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\[\[[\s\S]*?\]\]| +(?=[(){}\[\],=+*\/<>#~%:])|(?<=[(){}\[\],=+*\/<>#~%:]) +/g,token=>token.trim()?token:'');
}
function packaged({name,loads={},names={},sections,gives,ending}) {
  const at=name?'./':'./lib/';
  const known=files.slice(0,files.findIndex(f=>f.name===name)).map(f=>f.name);
  let s=Object.keys(loads).length?'local cliModule=require\n':'';
  for(const [local,file] of Object.entries(loads)) {
    if(!known.includes(file)) throw Error((name||'main')+' loads '+file+' before it is built');
    s+=`local ${local}=if type(vise)=="table" then require("perpetuityextended_${file}") else cliModule("${at}perpetuityextended_${file}")\n`;
  }
  for(const [local,from] of Object.entries(names)) s+=`local ${local}=${from}\n`;
  for(const [local,file] of Object.entries(sections)) s+=section(local,file);
  s+='\n'+(ending||'return {'+Object.entries(gives).map(([key,from])=>key+'='+from).join(',')+'}\n');
  s=(name?'':header)+s.replace(/^[ \t]*--[^\n]*\n/gm,'').replace(/^[ \t]+/gm,'')
    .replace(/, +-- [\w-]+ +-- vise-validate: model-hash/g,', -- vise-validate: model-hash')
    .replace(/, -- vise-validate: model-hash\r?\n(?="0x[0-9A-F]{16}")/g,',')
    .replace(/}, -- \/place\/[^\n]*/g,'},')
    .replace(/(\["0x[0-9A-F]+"\]="\w+",) -- \w+$/gm,'$1');
  return compact(s);
}
fs.rmSync(path.join(base,'scripts'),{recursive:true,force:true});
fs.mkdirSync(path.join(base,'scripts/lib'),{recursive:true});
// VISE only opens Luau's base, math, string, table, bit32 and buffer libraries.
// The Luau command line has more, so a test would never notice.
for(const file of fs.readdirSync(path.join(__dirname,'src'))) {
  const code=fs.readFileSync(path.join(__dirname,'src',file),'utf8').replace(/--[^\n]*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\[\[[\s\S]*?\]\]/g,'""');
  const missing=code.match(/(?<![\w.:])(?:os|io|utf8|coroutine|debug|vector|integer)\s*(?:\.\s*\w+|\[)|(?<![\w.:])(?:loadstring|getfenv|setfenv|collectgarbage)\b/);
  if(missing) throw Error(file+' uses '+missing[0]+', which VISE does not have');
}
const sizes=[];
for(const file of files) {
  const text=packaged(file),bytes=Buffer.byteLength(text);
  sizes.push((file.name||'main')+' '+Math.ceil(bytes/1024));
  if(bytes>comfortable) throw Error((file.name||'main')+' is '+bytes+' bytes. Move some of it to another packaged file.');
  fs.writeFileSync(path.join(base,file.name?'scripts/lib/perpetuityextended_'+file.name+'.luau':'scripts/PerpetuityExtended.luau'),text);
}
console.log('KiB / '+sizes.join(', '));
fs.cpSync(path.join(__dirname,"art/InPerpetuityAudio"),path.join(base,"scripts/PerpetuityExtendedAudio"),{recursive:true});
fs.cpSync(path.join(__dirname,"art/PerpetuityExtendedArt"),path.join(base,"scripts/PerpetuityExtendedArt"),{recursive:true});
fs.cpSync(path.join(__dirname,"art/InPerpetuityFonts"),path.join(base,"scripts/PerpetuityExtendedFonts"),{recursive:true});
let tests=fs.readFileSync(path.join(__dirname,'tests/campaign.luau'),'utf8')
.replace('require("../src/sim")','Systems').replace('require("../src/catalog")','World').replace('require("../src/config")','Settings');
let full='local Systems,World,Settings,Start,Interface,Mail=table.unpack(require("../scripts/PerpetuityExtended"))\n'+tests;
const bridge=path.join(__dirname,'tests/bridge.luau');
if(!process.argv.includes('--release') && fs.existsSync(bridge)){
  let smoke=fs.readFileSync(bridge,'utf8');
  const dir=path.join(__dirname,'../vise-bundle/VISE-Runner-Bundle-0.9.7-windows-x64/scripts/lib');
  const lib=name=>fs.readFileSync(path.join(dir,name+'.luau'),'utf8').replace(/^\uFEFF/,'');
  const libs='local function getLibs(vise)\nlocal nav=(function()\n'+lib("world_nav")+'\nend)()\nlocal npc=(function()\n'+lib("npc_director").replace('require("world_nav")','nav')+'\nend)()\n'+
    'local input=(function()\n'+lib("ui_kit_input")+'\nend)()\nlocal gameKit=(function()\n'+lib("ui_kit_game").replace('require("ui_kit_input")','input').replace('require("ui_kit_draw").native_call','vise.native.call')+'\nend)()\nreturn nav,npc,input,gameKit end\n';
  fs.writeFileSync(path.join(__dirname,'tests/native-mock.luau'),full.split('\n')[0]+'\n'+libs+smoke);
  const testcode = fs.readFileSync(path.join(__dirname,'tests/native-mock.luau'),'utf8').replace('../scripts/PerpetuityExtended','../release/Extended/scripts/PerpetuityExtended');
  fs.writeFileSync(path.join(__dirname,'tests/native-mock.luau'),testcode);
  const field=fs.readFileSync(path.join(__dirname,'tests/field.luau'),'utf8');
  const prefix=testcode.slice(0,testcode.indexOf('-- Primary menu acceptance'));
  fs.writeFileSync(path.join(__dirname,"tests/startup-mock.luau"),prefix.slice(0,prefix.indexOf("advance(4)\nlocal function civilians")).replace("cfg.startupSeconds=0","cfg.startupSeconds=Settings.startupSeconds")+fs.readFileSync(path.join(__dirname,"tests/startup.luau"),"utf8"));
  for(const scenario of ['station','variety57','map55','opcrew55','visits54','navigation51','hunt5','question5','lens4','recruit4','hits4','loyalty4','crewvisit','nemeses','people3','integration3','dogs','loyalty','raid','farmfix','staffing','garage','warehouse','defense','turfs','objectives','questionpad','writes','escorts','reactions','names','nemesis','city','leonida','bodyguard','finale','reconcile','restart','proximity','fight','returnlook','boathouse']) {
    const input=path.join(__dirname,'tests',scenario+'.luau');
    if(fs.existsSync(input)) fs.writeFileSync(path.join(__dirname,'tests',scenario+'-mock.luau'),((scenario==='hunt5'||scenario==='navigation51')?prefix.replace('cfg.hunts=false','cfg.hunts=Settings.hunts'):prefix)+fs.readFileSync(input,'utf8'));
  }
  const huntTest=fs.readFileSync(path.join(__dirname,'tests/hunt5.luau'),'utf8');
  fs.writeFileSync(path.join(__dirname,'tests/recovery52-mock.luau'),'local recovery=true\n'+prefix.replace('cfg.hunts=false','cfg.hunts=Settings.hunts')+huntTest);
  fs.writeFileSync(path.join(__dirname,'tests/lethal5-mock.luau'),'local lethal=true\n'+prefix.replace('cfg.hunts=false','cfg.hunts=Settings.hunts')+huntTest);
  fs.writeFileSync(path.join(__dirname,'tests/yard-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/yard.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/instant-mock.luau'),'for _,mode in ipairs({"approach","accept","timeout"}) do\n'+prefix+fs.readFileSync(path.join(__dirname,'tests/instant.luau'),'utf8')+'\nend\n');
  fs.writeFileSync(path.join(__dirname,'tests/slots-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/slots.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/controller-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'controller-tests.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/cross-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/cross.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/markers-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/markers.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/pad023-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/pad023.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/shacks-mock.luau'),'for _,mode in ipairs({"auto","footpath","civilian","terrain","edge"}) do\nfor i=1,39 do\n'+prefix+fs.readFileSync(path.join(__dirname,'tests/shacks.luau'),'utf8')+'\nend\nprint("PASS all 38 contract sites, terrain and contact checks / "..mode)\nend\n');
  fs.writeFileSync(path.join(__dirname,'tests/returns-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/returns.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/find-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/find.luau'),'utf8'));
  const placements=JSON.parse(fs.readFileSync(path.join(__dirname,'read-only/anchors.json'),'utf8'));
  const coords=placements.map(a=>'{'+[a.site,a.x,a.y,a.z,'"0x'+a.model+'"'].join(',')+'}');
  fs.writeFileSync(path.join(__dirname,'tests/outside-mock.luau'),prefix+'\nlocal coords={'+coords.join(',\n')+'}\n'+fs.readFileSync(path.join(__dirname,'tests/outside.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/report-mock.luau'),prefix+fs.readFileSync(path.join(__dirname,'tests/report.luau'),'utf8'));
  fs.writeFileSync(path.join(__dirname,'tests/public-mock.luau'), 'for _,letGo in ipairs({true,false}) do\n'+testcode.slice(0,testcode.indexOf('-- Primary menu acceptance'))+field+'\nend\n');
}
fs.mkdirSync(path.join(base,'tests'),{recursive:true});
fs.writeFileSync(path.join(base,'tests/Run.luau'),full);
