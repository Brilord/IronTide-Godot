extends RefCounted
const L10N=preload("res://localization.gd")

const CHAPTERS = ["Coastal Dawn","Northern Waters","Silent Depths","Crimson Tide","Frozen Front","Carrier War","Storm Seas","Black Fleet","Abyssal War","Final Dominion"]
const OPERATIONS = ["Patrol","Convoy","Intercept","Blockade","Counterattack","Reconnaissance","Siege","Breakthrough","Fleet Action","Flagship Assault"]
const OFFICERS = ["Rin","Luna","Akane","Elise","Mio","Vera","Nao","Hana","Skye","Yuki","Rei","Sofia","Iris","Faye","Clara","Kuro","Rin — Winter","Luna — Night","Akane — Reserve","Elise — Honor"]
const SKILLS = ["Full barrage","Supply drop","Emergency repair","Rapid build"]
const RESEARCH = ["Gunnery","Armor","Sonar","Aviation","Industry","Logistics","Dreadnought program","Deep fleet program","Carrier program"]
const SHIP_CLASSES = ["Patrol","Frigate","Destroyer","Cruiser","Battleship","Carrier","Submarine","Deep submarine","Helicopter","Fighter","Corvette","Torpedo boat","Fleet tender","AA escort","Bomber","Dive bomber","Monitor","Transport","AA Boat","Hovercraft","Attack Helicopter","Torpedo Bomber","Fortress","Airship","Sub-fortress"]
static func chapter(st: int) -> int:
 return clampi(floori(float(st-1)/10.0),0,9)
static func operation(st: int) -> String:
 return L10N.t(CHAPTERS[chapter(st)])+" / "+L10N.t(OPERATIONS[(st-1)%10])
static func flagship(st: int) -> String:
 return L10N.t(CHAPTERS[chapter(st)])+" — "+L10N.t(["Sentinel","Vanguard","Leviathan","Citadel","Tempest","Sovereign","Phantom","Titan","Dreadnought","Imperator"][(st-1)%10])
static func unlocked_at(i: int) -> int:
 return 1 if i==0 else (4 if i==1 else (9 if i==2 else (16 if i==3 else 18+(i-4)*5)))
static func skill_type(i: int) -> int:
 return i%4
static func prerequisite(i: int) -> int:
 return -1 if i<6 else [0,2,3][i-6]

const SHIP_UNLOCK = [1,1,2,3,4,5,1,6,2,3,1,2,3,4,5,6,7,0,2,3,4,6,8,0,10]
