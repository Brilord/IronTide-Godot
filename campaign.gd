extends Node2D

const BATTLE = preload("res://Main.tscn")
const SAVE = "user://campaign_v04.cfg"
const EXP = preload("res://expansion.gd")
const OBJ = preload("res://objectives.gd")
const UI = preload("res://ui_style.gd")
var bridge: TextureRect
var bridge_tex: Texture2D
var officer_card: Control
var briefing_label: Label
var skip_button: Button
var typing_clock=0.0
var drill=OBJ.SIEGE
var drill_fleet=false
var credits: int = 300
var research: Array[int] = [0,0,0,0,0,0,0,0,0]
var ship_levels: Array[int] = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var yard_page = 0
var officer_xp: Dictionary = {}
var bonds: Dictionary = {}
var equipment: Dictionary = {}
var claimed: Dictionary = {}
var survival_best: int = 0
var mode = "campaign"
var officer_page = 0
var muted = false
var music: AudioStreamPlayer
var notice = ""
var portrait_clock = 0.0
var lobby_portrait: TextureRect
const NAMES = ["Harbor Patrol","Iron Breakwater","Dreadnought Line","Silent Strait","Coastal Siege","Storm Channel","Submarine Hunt","North Sea Raid","Carrier Approach","Fortress Fleet","Midnight Convoy","Blackwater Gate","Frozen Passage","Red Horizon","Deep Ocean","Steel Tempest","Coral Strait","Operation Trident","Ghost Squadron","Crimson Armada","Polar Blockade","Thunder Bay","Broken Fleet","Twilight Siege","Abyssal Guard","Steel Dominion","Last Convoy","Phantom Carrier","Grand Armada","Final Horizon"]
const BOSSES = ["Ironclad","Dreadnought","Vanguard","Sea Wolf","Bulwark","Tempest","Leviathan","North Star","Sky Fortress","Iron Citadel","Night Raider","Black Admiral","Icebreaker","Red Crown","Abyss","Storm King","Coral Queen","Trident","Ghost Wing","Crimson Emperor","Polar Titan","Thunderhead","Broken Crown","Twilight Bastion","Deep Guardian","Dominion","Last Sentinel","Phantom","Grand Admiral","Obsidian Sovereign"]
const COMMANDERS = ["Rin", "Luna", "Akane", "Elise"]
const ROLES = ["Fleet admiral", "Logistics officer", "Chief engineer", "Operations officer"]
const ABILITIES = ["Full barrage: +60% fleet damage for 12s", "Supply drop: instant resource delivery", "Emergency repair: restore 25% base HP", "Rapid build: double production for 15s"]
const UNLOCKS = [1,4,9,16]
const DIFFICULTIES = ["Easy", "Normal", "Hard"]
var opened: Array[int] = [1,1,1]
var ratings: Dictionary = {}
var difficulty = 1
var commander = 0
var page = 0
var selected_stage = 1
var layer: CanvasLayer
var root: Control
var battle: Node2D
var bg: Texture2D = preload("res://assets/battlefield.png")
var faces: Array[Texture2D] = []

func _ready():
 for i in range(EXP.OFFICERS.size()):
  faces.append(load("res://assets/commander_%d.webp" % i))
 read_save()
 music=AudioStreamPlayer.new()
 music.stream=load("res://assets/theme.wav")
 music.volume_db=-18
 music.finished.connect(func():
  if not muted: music.play())
 add_child(music)
 if not muted: music.play()
 layer = CanvasLayer.new()
 layer.layer = 5
 add_child(layer)
 show_main()

func read_save():
 var cfg = ConfigFile.new()
 if cfg.load(SAVE) == OK:
  for i in range(3):
   opened[i] = clampi(int(cfg.get_value("campaign",str(i),1)),1,100)
  var saved: Variant = cfg.get_value("campaign","ratings",{})
  if saved is Dictionary: ratings = saved
  commander = clampi(int(cfg.get_value("settings","commander",0)),0,EXP.OFFICERS.size()-1)
  credits=maxi(0,int(cfg.get_value("meta","credits",300)))
  for i in range(research.size()): research[i]=clampi(int(cfg.get_value("research",str(i),0)),0,5)
  for i in range(ship_levels.size()): ship_levels[i]=clampi(int(cfg.get_value("shipyard",str(i),0)),0,5)
  officer_xp=cfg.get_value("meta","xp",{})
  bonds=cfg.get_value("meta","bonds",{})
  equipment=cfg.get_value("meta","equipment",{})
  claimed=cfg.get_value("meta","claimed",{})
  survival_best=int(cfg.get_value("meta","survival_best",0))
  muted=bool(cfg.get_value("settings","muted",false))
  difficulty = clampi(int(cfg.get_value("settings","difficulty",1)),0,2)
 else:
  # Migrate previous save without modifying it.
  if cfg.load("user://campaign_v03.cfg") == OK:
   for i in range(3): opened[i]=clampi(int(cfg.get_value("campaign",str(i),1)),1,100)
   ratings=cfg.get_value("campaign","ratings",{})
   commander=clampi(int(cfg.get_value("settings","commander",0)),0,3)
  elif cfg.load("user://campaign.cfg") == OK:
   opened[1] = clampi(int(cfg.get_value("campaign","unlocked",1)),1,100)
 if highest_unlock() < EXP.unlocked_at(commander): commander=0

func write_save():
 var cfg = ConfigFile.new()
 for i in range(3): cfg.set_value("campaign",str(i),opened[i])
 cfg.set_value("campaign","ratings",ratings)
 cfg.set_value("settings","commander",commander)
 cfg.set_value("settings","difficulty",difficulty)
 cfg.set_value("meta","credits",credits)
 cfg.set_value("meta","xp",officer_xp)
 cfg.set_value("meta","bonds",bonds)
 cfg.set_value("meta","equipment",equipment)
 cfg.set_value("meta","claimed",claimed)
 cfg.set_value("meta","survival_best",survival_best)
 cfg.set_value("settings","muted",muted)
 for i in range(research.size()): cfg.set_value("research",str(i),research[i])
 for i in range(ship_levels.size()): cfg.set_value("shipyard",str(i),ship_levels[i])
 cfg.save(SAVE)

func highest_unlock() -> int:
 return maxi(opened[0],maxi(opened[1],opened[2]))

func screen():
 lobby_portrait=null
 bridge=null
 officer_card=null
 briefing_label=null
 skip_button=null
 typing_clock=0.0
 if is_instance_valid(root):
  layer.remove_child(root)
  root.queue_free()
 root = Control.new()
 root.size = Vector2(1152,648)
 layer.add_child(root)
 var backdrop = TextureRect.new()
 if bridge_tex==null:
  bridge_tex=load("res://assets/bridge_v10.webp") if ResourceLoader.exists("res://assets/bridge_v10.webp") else bg
 backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 backdrop.texture=bridge_tex
 bridge=backdrop
 backdrop.size=root.size
 backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(backdrop)
 var shade=ColorRect.new()
 shade.size=root.size
 shade.color=Color(0.025,0.06,0.095,0.83)
 shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(shade)

func label_at(txt: String, x: float, y: float, width: float, font_size: int=20, tint: Color=Color.WHITE) -> Label:
 var l=Label.new()
 l.position=Vector2(x,y)
 l.size=Vector2(width,34)
 l.text=txt
 l.add_theme_font_size_override("font_size",font_size)
 l.add_theme_color_override("font_color",tint)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(l)
 return l

func btn(txt: String, x: float, y: float, w: float, h: float, cb: Callable, selected: bool=false) -> Button:
 var b=Button.new()
 b.text=txt
 b.position=Vector2(x,y)
 b.custom_minimum_size=Vector2(w,h)
 b.size=Vector2(w,h)
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",19)
 UI.action(b,selected)
 b.pressed.connect(cb)
 root.add_child(b)
 return b

func picture(tex: Texture2D,x: float,y: float,w: float,h: float) -> TextureRect:
 var t=TextureRect.new()
 t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
 t.texture=tex
 root.add_child(t)
 t.position=Vector2(x,y)
 t.size=Vector2(w,h)
 return t

func _process(delta: float):
 type_briefing(delta)
 portrait_clock+=delta
 if is_instance_valid(lobby_portrait):
  lobby_portrait.position.y=-5.0+sin(portrait_clock*1.45)*4.0
 if is_instance_valid(bridge):
  var target: Vector2=Vector2(-15.0+sin(portrait_clock*.27)*8.0,-12.0+cos(portrait_clock*.30)*4.0)
  if is_instance_valid(officer_card):
   bridge.position=target
   bridge.size=root.size+Vector2(34,28)

func show_main():
 screen()
 mode="campaign"
 # Artwork remains visible above and between the pinned interface panels.
 var overlay: ColorRect=root.get_child(1) as ColorRect
 overlay.color=Color(.018,.045,.07,.40)
 UI.slab(root,Rect2(34,32,614,582),Color(.035,.093,.137,.94),UI.LINE,11)
 UI.slab(root,Rect2(674,32,444,582),Color(.032,.086,.125,.94),UI.LINE,11)
 UI.slab(root,Rect2(50,48,34,29),Color("264f5d"),UI.TEAL,4)
 label_at("IT",59,44,26,16,UI.WHITE)
 label_at("FLEET COMMAND  /  OPERATIONS DECK",98,45,520,14,UI.GOLD)
 var title_card=label_at("IRON TIDE",49,68,595,67,UI.WHITE)
 title_card.add_theme_constant_override("outline_size",3)
 title_card.add_theme_color_override("font_outline_color",UI.INK)
 label_at("NAVAL STRATEGY  /  CAMPAIGN & FLEET OPERATIONS",54,144,576,14,UI.DIM)
 UI.slab(root,Rect2(49,186,582,54),Color("102837"),Color("2c4b5c"),5)
 label_at("CREDITS",64,188,100,11,UI.DIM)
 label_at(str(credits),64,206,160,20)
 label_at("CAMPAIGN RECORD",253,188,150,11,UI.DIM)
 label_at("STAGE %02d / 100"%highest_unlock(),253,206,168,17,UI.ICE)
 label_at("BEST SURVIVAL",469,188,160,11,UI.DIM)
 label_at("WAVE %02d"%survival_best,469,206,150,17,UI.ICE)
 btn("CAMPAIGN",49,257,283,66,show_difficulty,true)
 btn("ENDLESS SURVIVAL",348,257,283,66,launch_survival)
 btn("COMMANDERS",49,335,184,62,show_commanders)
 btn("SHIPYARD",249,335,184,62,show_shipyard)
 btn("RESEARCH LAB",449,335,182,62,show_research)
 btn("DORMITORY",49,409,184,62,show_dorm)
 btn("MISSIONS",249,409,184,62,show_missions)
 btn("HOW TO PLAY",449,409,182,62,show_help)
 btn("SOUND  OFF" if muted else "SOUND  ON",49,483,184,49,toggle_sound)
 btn("EXIT",249,483,184,49,quit_game)
 label_at("v1.1  •  FLEET HANDLING UPDATE",54,560,574,15,UI.DIM)
 label_at("ACTIVE OFFICER",694,44,300,16,UI.GOLD)
 var frame: Panel=UI.slab(root,Rect2(691,85,410,391),UI.INK,UI.LINE,8)
 var crop=Control.new()
 crop.position=Vector2(1,1)
 crop.size=Vector2(408,389)
 crop.clip_contents=true
 crop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(crop)
 officer_card=crop
 lobby_portrait=TextureRect.new()
 lobby_portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lobby_portrait.position=Vector2(-2,-5)
 lobby_portrait.size=Vector2(412,401)
 lobby_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 lobby_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 lobby_portrait.texture=faces[commander]
 crop.add_child(lobby_portrait)
 var band=UI.slab(root,Rect2(691,426,410,107),Color(.035,.091,.133,.96),UI.LINE,5)
 UI.label(band,EXP.OFFICERS[commander],Rect2(15,8,380,28),27,UI.WHITE)
 UI.label(band,ROLES[commander%4].to_upper(),Rect2(16,48,376,19),14,UI.GOLD)
 UI.label(band,ABILITIES[commander%4],Rect2(16,74,376,19),14,UI.DIM)
 btn("HACKED MODE  /  SANDBOX",691,550,410,47,show_sandbox)

func toggle_sound():
 muted=not muted
 if muted: music.stop()
 else: music.play()
 write_save()
 show_main()

func quit_game():
 get_tree().quit()

func show_difficulty():
 screen()
 label_at("SELECT DIFFICULTY",48,45,1000,42)
 var descriptions=["Relaxed enemy pressure","Standard campaign balance","Stronger enemy fleet"]
 for i in range(3):
  var x: float=48.0+i*355.0
  btn(DIFFICULTIES[i].to_upper()+"\n"+descriptions[i]+"\nStage %02d unlocked"%opened[i],x,170,340,185,choose_difficulty.bind(i),i==difficulty)
 label_at("Each difficulty tracks its own unlocked stages and star ratings.",48,402,1030,22,Color("aab9c8"))
 btn("BACK",48,558,200,58,show_main)

func choose_difficulty(i: int):
 mode="campaign"
 difficulty=i
 selected_stage=opened[i]
 page=floori(float(selected_stage-1)/10.0)
 write_save()
 show_stages()

func show_stages():
 screen()
 label_at("SELECT STAGE  /  "+DIFFICULTIES[difficulty].to_upper(),38,22,1080,34)
 label_at("Complete each operation’s objective to unlock the next stage.",38,67,1076,18,Color("aab9c8"))
 for i in range(10):
  var st: int=page*10+i+1
  var stars: int=int(ratings.get("%d:%d"%[difficulty,st],0))
  var locked: bool=st>opened[difficulty]
  var title: String=EXP.OPERATIONS[(st-1)%10] if OBJ.for_stage(st)==OBJ.SIEGE else OBJ.NAMES[OBJ.for_stage(st)]
  var display: String="%02d  %s\n%s"%[st,title,"LOCKED" if locked else ("★".repeat(stars)+"☆".repeat(3-stars))]
  var b=btn(display,38+(i%5)*216,125+floori(float(i)/5.0)*145,204,130,choose_stage.bind(st),st==selected_stage)
  b.add_theme_font_size_override("font_size",15)
  b.disabled=locked
 btn("PREV",38,467,150,50,change_page.bind(-1)).disabled=page==0
 label_at("CH %02d  %s"%[page+1,EXP.CHAPTERS[page]],205,474,260,18)
 btn("NEXT",478,467,150,50,change_page.bind(1)).disabled=page==9
 picture(faces[commander],725,461,76,76)
 label_at(EXP.OFFICERS[commander]+" / "+ROLES[commander%4],813,476,320,17,Color("c8ab6d"))
 btn("BACK",38,558,175,58,show_difficulty)
 btn("COMMANDERS",229,558,235,58,show_commanders_from_stages)
 btn("BRIEFING  %02d"%selected_stage,795,558,319,58,show_briefing,true)

func change_page(d: int):
 page=clampi(page+d,0,9)
 show_stages()

func choose_stage(st: int):
 if st>opened[difficulty]: return
 selected_stage=st
 show_stages()

func show_commanders():
 commander_screen(false)
func show_commanders_from_stages():
 commander_screen(true)

func commander_screen(from_stages: bool):
 screen()
 label_at("OFFICER ROSTER  /  %d–%d"%[officer_page*4+1,officer_page*4+4],38,24,1080,34)
 label_at("Recruit officers by advancing the campaign. Alternate commissions use variant portraits.",38,70,1080,18,Color("aab9c8"))
 for j in range(4):
  var i: int=officer_page*4+j
  var x: float=38.0+270.0*j
  var locked: bool=highest_unlock()<EXP.unlocked_at(i)
  picture(faces[i],x,115,250,250)
  label_at(EXP.OFFICERS[i],x,369,250,18,Color("c8ab6d"))
  label_at("Lv %d  |  Bond %d"%[officer_level(i),int(bonds.get(str(i),0))],x,402,250,17)
  label_at(EXP.SKILLS[i%4],x,433,250,16)
  btn(("Unlock at %d"%EXP.unlocked_at(i)) if locked else ("SELECTED" if i==commander else "SELECT"),x,473,250,55,choose_commander.bind(i,from_stages),i==commander).disabled=locked
 btn("PREV",250,558,160,58,roster_page.bind(-1,from_stages)).disabled=officer_page==0
 btn("NEXT",430,558,160,58,roster_page.bind(1,from_stages)).disabled=officer_page==4
 var back: Callable=show_stages if from_stages else show_main
 btn("BACK",38,558,175,58,back)

func roster_page(d: int, from_stages: bool):
 officer_page=clampi(officer_page+d,0,4)
 commander_screen(from_stages)

func choose_commander(i: int, from_stages: bool):
 if highest_unlock()<EXP.unlocked_at(i): return
 commander=i
 write_save()
 commander_screen(from_stages)

func officer_level(i: int) -> int:
 return mini(30,1+floori(float(officer_xp.get(str(i),0))/100.0))

func show_research():
 screen()
 label_at("RESEARCH LAB  /  %d credits"%credits,38,25,1080,34)
 label_at("Permanent combat bonuses. Advanced programs require Lv 3 in their parent branch.",38,70,1080,18)
 for i in range(9):
  var cost: int=100+research[i]*80+i*10
  var pre: int=EXP.prerequisite(i)
  var allowed: bool=pre<0 or research[pre]>=3
  var x: float=38+(i%3)*360
  var y: float=115+floori(float(i)/3)*135
  var text: String="%s  Lv %d/5\n%s"%[EXP.RESEARCH[i],research[i],"Requires "+EXP.RESEARCH[pre]+" Lv 3" if not allowed else ("MAX" if research[i]>=5 else "%d credits"%cost)]
  btn(text,x,y,344,116,buy_research.bind(i)).disabled=not allowed or research[i]>=5 or credits<cost
 btn("BACK",38,558,175,58,show_main)

func buy_research(i: int):
 var cost: int=100+research[i]*80+i*10
 var pre: int=EXP.prerequisite(i)
 if research[i]>=5 or credits<cost or (pre>=0 and research[pre]<3): return
 credits-=cost
 research[i]+=1
 write_save()
 show_research()

func show_shipyard():
 screen()
 label_at("SHIPYARD  /  %d credits"%credits,38,25,1080,34)
 label_at("Refit your ships for +8% hull and +5% damage per level. Construction uses credits.",38,68,1080,18)
 for slot in range(10):
  var i: int=slot+yard_page*10
  if i>=EXP.SHIP_CLASSES.size(): break
  var cost: int=90+ship_levels[i]*70+i*8
  var x: float=38+(slot%5)*216
  var y: float=115+floori(float(slot)/5)*170
  var unlocked_ship: bool=highest_unlock()>=EXP.SHIP_UNLOCK[i]
  btn("%s\nRefit %d/5\n%s"%[EXP.SHIP_CLASSES[i],ship_levels[i],"LOCKED" if not unlocked_ship else ("MAX" if ship_levels[i]>=5 else "%d credits"%cost)],x,y,204,150,refit.bind(i)).disabled=not unlocked_ship or ship_levels[i]>=5 or credits<cost
 btn("BACK",38,558,175,58,show_main)
 btn("NEW UNITS  ▶" if yard_page==0 else "◀  CORE FLEET",915,558,198,58,toggle_yard_page)

func toggle_yard_page():
 yard_page=1-yard_page
 show_shipyard()

func refit(i: int):
 var cost: int=90+ship_levels[i]*70+i*8
 if ship_levels[i]>=5 or credits<cost: return
 credits-=cost
 ship_levels[i]+=1
 write_save()
 show_shipyard()

func show_dorm():
 screen()
 var key: String=str(commander)
 picture(faces[commander],38,94,400,400)
 label_at("DORMITORY  /  OFFICER PROFILE",38,25,1080,34)
 label_at(EXP.OFFICERS[commander]+"  /  "+ROLES[commander%4],474,105,660,27,Color("c8ab6d"))
 label_at("Level %d  •  XP %d  •  Bond %d/100"%[officer_level(commander),int(officer_xp.get(key,0)),int(bonds.get(key,0))],474,155,660,23)
 label_at("Equipment Lv %d/5  •  Credits %d"%[int(equipment.get(key,0)),credits],474,198,660,21)
 var dialogue=label_at(notice if notice!="" else "Thank you for your support. Let's keep our fleet ready.",474,244,630,21)
 dialogue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 dialogue.size=Vector2(630,75)
 btn("GIFT  /  40 credits",474,340,300,58,gift).disabled=credits<40 or int(bonds.get(key,0))>=100
 btn("TRAIN  /  60 credits",788,340,300,58,train).disabled=credits<60 or officer_level(commander)>=30
 btn("EQUIP  /  100 credits",474,413,300,58,equip).disabled=credits<100 or int(equipment.get(key,0))>=5
 btn("PERSONAL STORY",788,413,300,58,personal_story).disabled=int(bonds.get(key,0))<10
 btn("BACK",38,558,175,58,show_main)

func gift():
 var k=str(commander)
 if credits<40 or int(bonds.get(k,0))>=100: return
 credits-=40
 bonds[k]=mini(100,int(bonds.get(k,0))+5)
 notice="A thoughtful gift. I'll treasure it."
 write_save()
 show_dorm()
func train():
 if credits<60 or officer_level(commander)>=30: return
 credits-=60
 var k=str(commander)
 officer_xp[k]=int(officer_xp.get(k,0))+100
 notice="Training complete. Ready for the next operation."
 write_save()
 show_dorm()
func equip():
 var k=str(commander)
 if credits<100 or int(equipment.get(k,0))>=5: return
 credits-=100
 equipment[k]=int(equipment.get(k,0))+1
 notice="Equipment refit complete. Fleet damage increased."
 write_save()
 show_dorm()
func personal_story():
 if int(bonds.get(str(commander),0))<10: return
 mode="story"
 selected_stage=mini(opened[difficulty],5+commander*3)
 show_briefing()

func show_missions():
 screen()
 label_at("MISSIONS & ACHIEVEMENTS",38,25,1080,34)
 var goals=[1,5,15,30,60,100]
 var completed: int=ratings.size()
 for i in range(goals.size()):
  var n: int=goals[i]
  var key: String="wins_"+str(n)
  var received: bool=bool(claimed.get(key,false))
  label_at("Clear %d operations  (%d/%d)  •  Reward %d"%[n,mini(completed,n),n,100+n*5],38,102+i*72,810,22)
  btn("CLAIMED" if received else "CLAIM",850,97+i*72,230,53,claim.bind(n)).disabled=received or completed<n
 btn("BACK",38,558,175,58,show_main)

func claim(n: int):
 var key: String="wins_"+str(n)
 if ratings.size()<n or bool(claimed.get(key,false)): return
 claimed[key]=true
 credits+=100+n*5
 write_save()
 show_missions()

func show_sandbox():
 screen()
 label_at("HACKED MODE",48,38,1050,48,Color("c8ab6d"))
 var summary=label_at("",50,117,1030,26)
 summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 summary.size=Vector2(1030,95)
 summary.text="All ships unlocked, free and instant to launch. Free upgrades, ready skills, and an invulnerable home base. Wins here never grant campaign rewards."
 label_at("Choose a practice battle:",50,234,1020,24)
 btn("HARBOR  /  01",50,287,325,72,launch_sandbox.bind(1),true)
 btn("AIR & SUB RAID  /  12",400,287,325,72,launch_sandbox.bind(12))
 btn("LATE FLEET  /  40",750,287,325,72,launch_sandbox.bind(40))
 label_at("Practice the new objectives:",50,382,1020,21)
 btn("CONVOY ESCORT",50,416,325,65,launch_drill.bind(2,OBJ.CONVOY))
 btn("NIGHT RAID",400,416,325,65,launch_drill.bind(6,OBJ.NIGHT))
 btn("HARBOR REPAIR",750,416,325,65,launch_drill.bind(7,OBJ.REPAIR))
 btn("BACK",50,530,170,58,show_main)
 btn("FLEET HANDLING DRILL",400,522,675,64,launch_fleet_drill,true)

func launch_fleet_drill():
 mode="hacked"
 drill=OBJ.SIEGE
 drill_fleet=true
 selected_stage=7
 start_battle()

func launch_drill(st: int,new_mission: int):
 mode="hacked"
 drill_fleet=false
 drill=new_mission
 selected_stage=st
 show_briefing()

func launch_sandbox(st: int):
 mode="hacked"
 drill_fleet=false
 drill=OBJ.SIEGE
 selected_stage=st
 start_battle()

func launch_survival():
 mode="survival"
 selected_stage=mini(highest_unlock(),30)
 start_battle()

func profile(st: int) -> Array:
 match (st-1)%5:
  0: return [0,1,2,3]
  1: return [6,6,7,2]
  2: return [8,14,9,5,15]
  3: return [3,4,4,1]
  _: return [5,2,7,9]

func boss_for(st: int) -> int:
 if st<=3: return 4
 if st%5==2 and st>=6: return 7
 if st%5==3: return 5
 if st%5==4: return 3
 return 4

func selected_mission() -> int:
 if mode=="campaign": return OBJ.for_stage(selected_stage)
 if mode=="hacked": return drill
 return OBJ.SIEGE

func show_briefing():
 screen()
 var st=selected_stage
 var objective: int=selected_mission()
 label_at("OPERATION %02d  /  %s"%[st,EXP.operation(st)],38,30,1080,38)
 UI.slab(root,Rect2(34,102,359,359),UI.PANEL,UI.LINE,7)
 picture(faces[commander],38,106,350,350)
 UI.slab(root,Rect2(410,103,704,416),Color(.035,.09,.13,.95),UI.LINE,8)
 label_at(EXP.OFFICERS[commander]+"  /  "+ROLES[commander%4],38,467,367,17,UI.GOLD).clip_text=true
 label_at("TARGET FLAGSHIP" if objective==OBJ.SIEGE else "MISSION OBJECTIVE",430,113,680,18,Color("aab9c8"))
 label_at(EXP.flagship(st) if objective==OBJ.SIEGE else OBJ.NAMES[objective],430,146,680,36,Color("c8ab6d"))
 label_at("Difficulty: "+DIFFICULTIES[difficulty]+("  /  Practice" if mode=="hacked" else ""),430,210,680,24)
 label_at("INCOMING BRIEFING",430,264,650,17,Color("aab9c8"))
 var briefing_text: String=OBJ.briefing(objective)+"\n\n"+ABILITIES[commander%4]
 briefing_label=label_at("",430,303,670,22)
 briefing_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 briefing_label.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
 briefing_label.size=Vector2(670,190)
 briefing_label.text=briefing_text
 briefing_label.visible_characters=0
 typing_clock=0.13
 briefing_label.mouse_filter=Control.MOUSE_FILTER_STOP
 briefing_label.gui_input.connect(briefing_tap)
 var back: Callable=show_stages
 if mode=="story": back=show_dorm
 elif mode=="hacked": back=show_sandbox
 btn("BACK",38,558,175,58,back)
 skip_button=btn("SHOW TEXT",552,558,223,58,skip_typing)
 btn("START BATTLE",795,558,319,58,start_battle,true)

func type_briefing(delta: float):
 if not is_instance_valid(briefing_label) or not briefing_label.is_visible_in_tree(): return
 if briefing_label.visible_characters<0: return
 typing_clock-=delta
 var text: String=briefing_label.text
 var chars: int=briefing_label.visible_characters
 while typing_clock<=0.0 and chars<text.length():
  var ch: String=text[chars]
  typing_clock+=0.024
  if ch in [".","!","?",":"]: typing_clock+=0.105
  elif ch in [",",";","\n"]: typing_clock+=0.047
  elif ch==" ": typing_clock-=0.012
  chars+=1
 briefing_label.visible_characters=chars
 if chars>=text.length(): skip_typing()

func briefing_tap(event: InputEvent):
 if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
  skip_typing()

func skip_typing():
 if is_instance_valid(briefing_label): briefing_label.visible_characters=-1
 if is_instance_valid(skip_button): skip_button.disabled=true

func start_battle():
 if mode=="campaign" and selected_stage>opened[difficulty]: return
 skip_typing()
 root.hide()
 battle=BATTLE.instantiate()
 battle.set("configured",true)
 battle.set("stage",selected_stage)
 battle.set("difficulty",difficulty)
 battle.set("commander",commander)
 battle.set("stage_title",EXP.operation(selected_stage))
 battle.set("boss_name",EXP.flagship(selected_stage))
 battle.set("boss_kind",boss_for(selected_stage))
 battle.set("enemy_bias",profile(selected_stage))
 battle.set("research",research.duplicate())
 battle.set("ship_levels",ship_levels.duplicate())
 battle.set("officer_bonus",0.02*(officer_level(commander)-1)+0.04*int(equipment.get(str(commander),0)))
 battle.set("survival",mode=="survival")
 battle.set("hacked_mode",mode=="hacked")
 battle.set("fleet_drill",mode=="hacked" and drill_fleet)
 battle.set("mission",selected_mission())
 battle.set("muted",muted)
 if mode!="hacked":
  battle.connect("survival_done",record_survival)
  battle.connect("battle_won",record_win)
 battle.connect("menu_requested",leave_battle)
 add_child(battle)

func record_survival(waves: int):
 survival_best=maxi(survival_best,waves)
 credits+=waves*20
 write_save()

func record_win(st: int, diff: int, stars: int):
 credits+=60+st*3+stars*15
 var officer_key: String=str(commander)
 officer_xp[officer_key]=int(officer_xp.get(officer_key,0))+40+stars*10
 bonds[officer_key]=mini(100,int(bonds.get(officer_key,0))+1)
 if mode=="story":
  notice="Personal mission complete. Thank you, Commander."
  write_save()
  return
 var key="%d:%d"%[diff,st]
 ratings[key]=maxi(int(ratings.get(key,0)),stars)
 opened[diff]=mini(100,maxi(opened[diff],st+1))
 write_save()

func leave_battle():
 # Defer removal because the request originates from the battle's own signal.
 call_deferred("finish_leave")

func finish_leave():
 if not is_instance_valid(battle): return
 remove_child(battle)
 battle.queue_free()
 battle=null
 if mode=="hacked":
  show_sandbox()
  return
 if mode=="survival":
  show_main()
  return
 if mode=="story":
  mode="campaign"
  show_dorm()
  return
 selected_stage=mini(opened[difficulty],selected_stage+1) if int(ratings.get("%d:%d"%[difficulty,selected_stage],0))>0 else selected_stage
 page=floori(float(selected_stage-1)/10.0)
 show_stages()

func show_help():
 screen()
 label_at("HOW TO PLAY",38,35,1080,40)
 var instructions=label_at("1. Select a difficulty and an unlocked operation.\n2. Tap ship buttons to spend resources and queue units.\n3. Upgrade income, production, storage, repairs and base defenses.\n4. Counter surface ships, submarines and aircraft with suitable units.\n5. Use your commander's skill when ready (45-second cooldown).\n6. Follow the briefing: sink the flagship, escort transports, or defend the harbor.\n7. Win to unlock the next stage. Preserve base HP to earn up to three stars.\n\nDrag the battlefield or use the slider to scroll. Pause and 2x speed are available.",38,107,1060,24)
 instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 instructions.size=Vector2(1060,420)
 btn("BACK",38,558,175,58,show_main)
