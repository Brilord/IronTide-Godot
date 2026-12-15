extends Node2D

const BATTLE = preload("res://Main.tscn")
const SAVE = "user://campaign_v03.cfg"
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
 for i in range(4):
  faces.append(load("res://assets/commander_%d.webp" % i))
 read_save()
 layer = CanvasLayer.new()
 layer.layer = 5
 add_child(layer)
 show_main()

func read_save():
 var cfg = ConfigFile.new()
 if cfg.load(SAVE) == OK:
  for i in range(3):
   opened[i] = clampi(int(cfg.get_value("campaign",str(i),1)),1,NAMES.size())
  var saved: Variant = cfg.get_value("campaign","ratings",{})
  if saved is Dictionary: ratings = saved
  commander = clampi(int(cfg.get_value("settings","commander",0)),0,3)
  difficulty = clampi(int(cfg.get_value("settings","difficulty",1)),0,2)
 else:
  # Preserve the previous normal-mode unlock if there is a v0.2 save.
  if cfg.load("user://campaign.cfg") == OK:
   opened[1] = clampi(int(cfg.get_value("campaign","unlocked",1)),1,NAMES.size())
 if highest_unlock() < UNLOCKS[commander]: commander=0

func write_save():
 var cfg = ConfigFile.new()
 for i in range(3): cfg.set_value("campaign",str(i),opened[i])
 cfg.set_value("campaign","ratings",ratings)
 cfg.set_value("settings","commander",commander)
 cfg.set_value("settings","difficulty",difficulty)
 cfg.save(SAVE)

func highest_unlock() -> int:
 return maxi(opened[0],maxi(opened[1],opened[2]))

func screen():
 if is_instance_valid(root):
  layer.remove_child(root)
  root.queue_free()
 root = Control.new()
 root.size = Vector2(1152,648)
 layer.add_child(root)
 var backdrop = TextureRect.new()
 backdrop.texture=bg
 backdrop.size=root.size
 backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 backdrop.stretch_mode=TextureRect.STRETCH_SCALE
 backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(backdrop)
 var shade=ColorRect.new()
 shade.size=root.size
 shade.color=Color(0.035,0.05,0.075,0.94)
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
 b.add_theme_color_override("font_color",Color("e5e9ed"))
 b.add_theme_color_override("font_disabled_color",Color("707981"))
 for state in ["normal","hover","pressed","disabled"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("354c60") if selected else Color("202e3c")
  if state=="hover": style.bg_color=Color("476078")
  if state=="pressed": style.bg_color=Color("526c82")
  if state=="disabled": style.bg_color=Color("151e27")
  style.border_color=Color("c8ab6d") if selected else Color("607283")
  style.set_border_width_all(2 if selected else 1)
  style.set_corner_radius_all(3)
  b.add_theme_stylebox_override(state,style)
 b.pressed.connect(cb)
 root.add_child(b)
 return b

func picture(tex: Texture2D,x: float,y: float,w: float,h: float):
 var t=TextureRect.new()
 t.texture=tex
 t.position=Vector2(x,y)
 t.size=Vector2(w,h)
 t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(t)

func show_main():
 screen()
 label_at("F L E E T   C O M M A N D",48,40,650,17,Color("c8ab6d"))
 label_at("IRON TIDE",48,73,650,65)
 label_at("NAVAL COMMAND  /  CAMPAIGN v0.3",50,151,640,22,Color("aab9c8"))
 btn("PLAY CAMPAIGN",50,231,480,78,show_difficulty,true)
 btn("COMMANDERS",50,324,480,66,show_commanders)
 btn("HOW TO PLAY",50,402,480,66,show_help)
 btn("EXIT",50,480,480,60,quit_game)
 picture(faces[commander],634,70,460,460)
 label_at(COMMANDERS[commander]+"  /  "+ROLES[commander],634,536,480,24,Color("c8ab6d"))
 label_at("30 stages  •  3 difficulties  •  4 officers",50,590,710,19,Color("aab9c8"))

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
 difficulty=i
 selected_stage=opened[i]
 page=floori(float(selected_stage-1)/15.0)
 write_save()
 show_stages()

func show_stages():
 screen()
 label_at("SELECT STAGE  /  "+DIFFICULTIES[difficulty].to_upper(),38,22,1080,34)
 label_at("Choose an operation. Defeat its flagship to unlock the next stage.",38,67,1076,18,Color("aab9c8"))
 for i in range(15):
  var st: int=page*15+i+1
  var stars: int=int(ratings.get("%d:%d"%[difficulty,st],0))
  var locked: bool=st>opened[difficulty]
  var display: String="%02d  %s\n%s"%[st,NAMES[st-1],"LOCKED" if locked else ("★".repeat(stars)+"☆".repeat(3-stars))]
  var b=btn(display,38+(i%5)*216,112+floori(float(i)/5.0)*112,204,99,choose_stage.bind(st),st==selected_stage)
  b.add_theme_font_size_override("font_size",15)
  b.disabled=locked
 btn("PREV",38,467,150,50,change_page.bind(-1)).disabled=page==0
 label_at("OPERATIONS %02d–%02d"%[page*15+1,page*15+15],205,474,260,19)
 btn("NEXT",478,467,150,50,change_page.bind(1)).disabled=page==1
 picture(faces[commander],725,461,76,76)
 label_at(COMMANDERS[commander]+" / "+ROLES[commander],813,476,320,17,Color("c8ab6d"))
 btn("BACK",38,558,175,58,show_difficulty)
 btn("COMMANDERS",229,558,235,58,show_commanders_from_stages)
 btn("BRIEFING  %02d"%selected_stage,795,558,319,58,show_briefing,true)

func change_page(d: int):
 page=clampi(page+d,0,1)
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
 label_at("SELECT COMMANDER",38,28,1080,36)
 label_at("Each officer has one active skill with a 45-second cooldown.",38,72,1080,20,Color("aab9c8"))
 for i in range(4):
  var x: float=38.0+270.0*i
  var locked: bool=highest_unlock()<UNLOCKS[i]
  picture(faces[i],x,122,250,250)
  label_at(COMMANDERS[i]+"  /  "+ROLES[i],x,380,250,17,Color("c8ab6d"))
  var info=label_at(ABILITIES[i],x,414,250,16)
  info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  info.size=Vector2(250,68)
  btn(("Unlock at stage %d"%UNLOCKS[i]) if locked else ("SELECTED" if i==commander else "SELECT"),x,491,250,48,choose_commander.bind(i,from_stages),i==commander).disabled=locked
 var back: Callable=show_stages if from_stages else show_main
 btn("BACK",38,558,175,58,back)

func choose_commander(i: int, from_stages: bool):
 if highest_unlock()<UNLOCKS[i]: return
 commander=i
 write_save()
 commander_screen(from_stages)

func profile(st: int) -> Array:
 match (st-1)%5:
  0: return [0,1,2,3]
  1: return [6,6,7,2]
  2: return [8,8,9,5]
  3: return [3,4,4,1]
  _: return [5,2,7,9]

func boss_for(st: int) -> int:
 if st<=3: return 4
 if st%5==2 and st>=6: return 7
 if st%5==3: return 5
 if st%5==4: return 3
 return 4

func show_briefing():
 screen()
 var st=selected_stage
 label_at("OPERATION %02d  /  %s"%[st,NAMES[st-1]],38,30,1080,38)
 picture(faces[commander],38,106,350,350)
 label_at(COMMANDERS[commander]+"  /  "+ROLES[commander],38,467,370,22,Color("c8ab6d"))
 label_at("TARGET FLAGSHIP",430,113,680,18,Color("aab9c8"))
 label_at(BOSSES[st-1],430,146,680,36,Color("c8ab6d"))
 label_at("Difficulty: "+DIFFICULTIES[difficulty],430,210,680,24)
 label_at("Enemy emphasis: "+["Surface fleet","Submarines","Naval aviation","Heavy artillery","Combined fleet"][(st-1)%5],430,252,680,24)
 var briefing=label_at("Our fleet is standing by. Build your economy, deploy counter-units, and destroy the flagship before attacking the base.\n\n"+ABILITIES[commander],430,303,670,22)
 briefing.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 briefing.size=Vector2(670,160)
 btn("BACK",38,558,175,58,show_stages)
 btn("START BATTLE",795,558,319,58,start_battle,true)

func start_battle():
 if selected_stage>opened[difficulty]: return
 root.hide()
 battle=BATTLE.instantiate()
 battle.set("configured",true)
 battle.set("stage",selected_stage)
 battle.set("difficulty",difficulty)
 battle.set("commander",commander)
 battle.set("stage_title",NAMES[selected_stage-1])
 battle.set("boss_name",BOSSES[selected_stage-1])
 battle.set("boss_kind",boss_for(selected_stage))
 battle.set("enemy_bias",profile(selected_stage))
 battle.connect("battle_won",record_win)
 battle.connect("menu_requested",leave_battle)
 add_child(battle)

func record_win(st: int, diff: int, stars: int):
 var key="%d:%d"%[diff,st]
 ratings[key]=maxi(int(ratings.get(key,0)),stars)
 opened[diff]=mini(NAMES.size(),maxi(opened[diff],st+1))
 write_save()

func leave_battle():
 # Defer removal because the request originates from the battle's own signal.
 call_deferred("finish_leave")

func finish_leave():
 if not is_instance_valid(battle): return
 remove_child(battle)
 battle.queue_free()
 battle=null
 selected_stage=mini(opened[difficulty],selected_stage+1) if int(ratings.get("%d:%d"%[difficulty,selected_stage],0))>0 else selected_stage
 page=floori(float(selected_stage-1)/15.0)
 show_stages()

func show_help():
 screen()
 label_at("HOW TO PLAY",38,35,1080,40)
 var instructions=label_at("1. Select a difficulty and an unlocked operation.\n2. Tap ship buttons to spend resources and queue units.\n3. Upgrade income, production, storage, repairs and base defenses.\n4. Counter surface ships, submarines and aircraft with suitable units.\n5. Use your commander's skill when ready (45-second cooldown).\n6. Sink the enemy flagship, then destroy the enemy base.\n7. Win to unlock the next stage. Preserve base HP to earn up to three stars.\n\nDrag the battlefield or use the slider to scroll. Pause and 2x speed are available.",38,107,1060,24)
 instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 instructions.size=Vector2(1060,420)
 btn("BACK",38,558,175,58,show_main)
