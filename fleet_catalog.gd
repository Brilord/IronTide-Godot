extends RefCounted
## Canonical unit data, weapon IDs and mounts. No session or UI state.
const DATA = [
 {"name":"Patrol", "art":"patrol", "cost":60, "hp":85.0,"speed":90.0,"range":155.0,"dmg":15.0,"rate":0.85,"build":1.3,"lane":0,"mask":1,"width":65.0},
 {"name":"Frigate", "art":"frigate", "cost":110, "hp":145.0,"speed":68.0,"range":220.0,"dmg":23.0,"rate":1.0,"build":2.1,"lane":0,"mask":7,"width":87.0},
 {"name":"Destroyer", "art":"destroyer", "cost":180, "hp":235.0,"speed":57.0,"range":255.0,"dmg":36.0,"rate":1.3,"build":3.0,"lane":0,"mask":3,"width":110.0},
 {"name":"Cruiser", "art":"cruiser", "cost":260, "hp":340.0,"speed":48.0,"range":300.0,"dmg":45.0,"rate":1.3,"build":3.8,"lane":0,"mask":5,"width":135.0},
 {"name":"Battleship", "art":"battleship", "cost":430, "hp":620.0,"speed":36.0,"range":350.0,"dmg":83.0,"rate":2.1,"build":5.2,"lane":0,"mask":1,"width":170.0},
 {"name":"Carrier", "art":"carrier", "cost":550, "hp":520.0,"speed":31.0,"range":410.0,"dmg":58.0,"rate":1.65,"build":6.0,"lane":0,"mask":5,"width":195.0},
 {"name":"Submarine", "art":"submarine", "cost":160, "hp":160.0,"speed":56.0,"range":220.0,"dmg":48.0,"rate":1.8,"build":2.7,"lane":1,"mask":3,"width":95.0},
 {"name":"Deep sub", "art":"deep_submarine", "cost":280, "hp":245.0,"speed":48.0,"range":285.0,"dmg":73.0,"rate":2.2,"build":4.1,"lane":1,"mask":3,"width":120.0},
 {"name":"ASW helicopter", "art":"helicopter", "cost":130, "hp":100.0,"speed":115.0,"range":195.0,"dmg":26.0,"rate":0.9,"build":2.2,"lane":2,"mask":3,"width":70.0},
 {"name":"Fighter", "art":"fighter", "cost":210, "hp":135.0,"speed":155.0,"range":285.0,"dmg":42.0,"rate":1.1,"build":3.0,"lane":2,"mask":5,"width":85.0},
 {"name":"Corvette","art":"corvette","cost":85,"hp":110.0,"speed":80.0,"range":177.0,"dmg":18.0,"rate":0.85,"build":1.65,"lane":0,"mask":3,"width":82.0},
 {"name":"Torpedo boat","art":"torpedo_boat","cost":125,"hp":100.0,"speed":99.0,"range":167.0,"dmg":40.0,"rate":1.60,"build":2.15,"lane":0,"mask":1,"width":72.0},
 {"name":"Fleet tender","art":"fleet_tender","cost":190,"hp":210.0,"speed":55.0,"range":0.0,"dmg":0.0,"rate":1.0,"build":3.8,"lane":0,"mask":0,"width":112.0},
 {"name":"AA escort","art":"escort_cruiser","cost":245,"hp":290.0,"speed":52.0,"range":325.0,"dmg":34.0,"rate":0.95,"build":3.65,"lane":0,"mask":5,"width":122.0},
 {"name":"Bomber","art":"bomber","cost":275,"hp":150.0,"speed":123.0,"range":86.0,"dmg":108.0,"rate":2.6,"build":4.0,"lane":2,"mask":1,"width":112.0},
 {"name":"Dive bomber","art":"dive_bomber","cost":235,"hp":110.0,"speed":157.0,"range":114.0,"dmg":94.0,"rate":2.1,"build":3.3,"lane":2,"mask":1,"width":90.0},
 {"name":"Monitor","art":"monitor","cost":315,"hp":395.0,"speed":33.0,"range":242.0,"dmg":58.0,"rate":2.3,"build":4.1,"lane":0,"mask":1,"width":121.0},
 {"name":"Transport","art":"convoy","cost":0,"hp":244.0,"speed":37.0,"range":0.0,"dmg":0.0,"rate":1.0,"build":0.0,"lane":0,"mask":0,"width":119.0},
 {"name":"AA Boat","art":"aa_boat","cost":110,"hp":106.0,"speed":84.0,"range":212.0,"dmg":18.0,"rate":.84,"build":1.7,"lane":0,"mask":5,"width":80.0},
 {"name":"Hovercraft","art":"hovercraft","cost":131,"hp":114.0,"speed":112.0,"range":166.0,"dmg":22.0,"rate":.88,"build":1.95,"lane":0,"mask":1,"width":91.0},
 {"name":"Attack heli","art":"attack_heli","cost":158,"hp":112.0,"speed":104.0,"range":208.0,"dmg":26.0,"rate":.78,"build":2.35,"lane":2,"mask":5,"width":89.0},
 {"name":"Torpedo bomber","art":"torpedo_bomber","cost":242,"hp":124.0,"speed":142.0,"range":123.0,"dmg":102.0,"rate":2.5,"build":3.3,"lane":2,"mask":3,"width":106.0},
 {"name":"Fortress","art":"floating_fortress","cost":490,"hp":460.0,"speed":20.0,"range":298.0,"dmg":50.0,"rate":1.58,"build":3.8,"lane":0,"mask":7,"width":166.0},
 {"name":"Airship","art":"classic_airship","cost":0,"hp":430.0,"speed":44.0,"range":323.0,"dmg":73.0,"rate":1.58,"build":0.0,"lane":2,"mask":5,"width":146.0},
 {"name":"Sub-fortress","art":"sub_fortress","cost":420,"hp":335.0,"speed":0.0,"range":258.0,"dmg":32.0,"rate":1.7,"build":3.7,"lane":1,"mask":3,"width":158.0}]
const FX_SHELL = 0
const FX_TORPEDO = 1
const FX_BOMB = 2
const FX_TRACER = 3
const FX_FLAK = 4
const FX_DEPTH = 5
const FX_MACHINE_GUN = 6
const FX_SPLASH = 7
const FX_DECK_BLAST = 8
const FX_AIR_TORP=9
const FX_ROCKET=10
const AA_BOAT=18
const HOVERCRAFT=19
const ATTACK_HELI=20
const TORPEDO_BOMBER=21
const FORTRESS=22
const AIRSHIP=23
const SUB_FORTRESS=24
const LEVEL_BOMBER = 14
const DIVE_BOMBER = 15
const MONITOR = 16
const TRANSPORT = 17
const SUPPORT_KIND = 12
const SONAR_REACH = {1: 225.0, 2: 315.0, 8: 195.0, 10: 250.0, 22: 210.0, 24: 220.0}
const DEPLOY_IDS=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,18,19,20,21]
const HULL_CODE = ["PC","FF","DD","CG","BB","CV","SS","SS","HELO","JET","K","PT","AT","AA","LB","DB","BM","CT","AA","HV","AH","TB","FT","AS","SF"]
const ROLE = ["Screen","Escort","Sub hunter","Air cover","Heavy line","Sorties","Raider","Deep raider","Sub hunter","Interceptor","Fast sub screen","Heavy raider","Fleet repair","Air screen","Wide bombing run","Precision dive","Harbor siege","Transport","Light air screen","Fast skirmisher","Air support","Aerial torpedo run","Harbor stronghold","Airship flagship","Submerged outpost"]
const SHOT_SPEED = [610.0,420.0,520.0,1180.0,960.0,470.0,1760.0,1.0,1.0,385.0,660.0]
const MOUNTS = [Vector2(.25,.16),Vector2(.26,.15),Vector2(.25,.15),Vector2(.32,.15),Vector2(.27,.15),Vector2(.17,.15),Vector2(.44,.07),Vector2(.44,.07),Vector2(.28,.13),Vector2(.37,.15),Vector2(.17,.15),Vector2(.30,.09),Vector2.ZERO,Vector2(.23,.14),Vector2.ZERO,Vector2.ZERO,Vector2(.26,.20),Vector2.ZERO,Vector2(.29,.15),Vector2(.30,.17),Vector2(.32,.11),Vector2.ZERO,Vector2(.22,.14),Vector2(.26,.15),Vector2(.35,.07)]
const DEFENSES=[
 {"name":"AA battery","stage":2,"cost":130,"cap":2,"mask":4,"reach":430.0,"dmg":18.0,"rate":.87,"style":4,"icon":"aa_boat"},
 {"name":"Rocket battery","stage":4,"cost":182,"cap":2,"mask":5,"reach":545.0,"dmg":31.0,"rate":1.85,"style":10,"icon":"turret"},
 {"name":"Torpedo battery","stage":5,"cost":164,"cap":2,"mask":3,"reach":362.0,"dmg":38.0,"rate":1.75,"style":1,"icon":"torpedo_boat"},
 {"name":"Fortress","stage":8,"cost":490,"cap":1,"mask":0,"reach":0.0,"dmg":0.0,"rate":0.0,"style":0,"icon":"floating_fortress"},
 {"name":"Sub-fortress","stage":10,"cost":420,"cap":1,"mask":0,"reach":0.0,"dmg":0.0,"rate":0.0,"style":0,"icon":"sub_fortress"}]
const ROSTER_SIZE = 21
const SONAR_TICK = 0.10
