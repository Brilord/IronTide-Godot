extends Node2D

# Independent reconstruction: values are deliberately tunable, not extracted Flash data.
const W = 1152.0
const FIELD = 2600.0
const SEA = 330.0
# Source horizons measured in the original 2172×724 art.
const STORM_HORIZON := 534.0/724.0
const NIGHT_HORIZON := 555.0/724.0
const STORM_SEA = preload("res://assets/sea_storm_v21.webp")
const NIGHT_SEA = preload("res://assets/sea_night_v21.webp")
const ATMOSPHERE = preload("res://battle_atmosphere.gd")
const SHOT_ART = preload("res://ordnance_art.gd")
var shot_art = SHOT_ART.new()
const SHIP_ART = preload("res://ship_art.gd")
var surface_skins: Dictionary = {}
var atmosphere = ATMOSPHERE.new()
const MAX_STAGE = 100
const EXP = preload("res://expansion.gd")
const OBJ = preload("res://objectives.gd")
const AUDIO = preload("res://battle_audio.gd")
const UI = preload("res://ui_style.gd")
const MOBILE=preload("res://mobile_fit.gd")
var ui_layer: CanvasLayer
var pointer_scrolling=false
var pointer_origin=Vector2.ZERO
var pointer_dx=0.0
var pointer_dragged=false
var aim_drawer: Panel
var aim_toggle: Button
var aim_note: Label
var guide_cover: ColorRect
var guide_was_paused=false
var result_cover: ColorRect
var low_power=false
const RADIO = preload("res://officer_radio.gd")
const NAV = preload("res://fleet_motion.gd")
const ENCOUNTER=preload("res://encounters.gd")
const CLASSIC=preload("res://classic_roster.gd")
var classic_index=-1
var classic_drill=false
var defense_counts=[0,0,0,0,0]
var defense_cool=[0.0,0.0,0.0,0.0,0.0]
var defense_buttons: Array[Button]=[]
const EFFECT_LIMIT=9
const FAST_KEYS=["rapid","cannon","flak"]
var mix: Array=[.72,.90,.85]
var ambience: AudioStreamPlayer
var engines: AudioStreamPlayer
var voice: AudioStreamPlayer
var effect_slots: Array[AudioStreamPlayer2D]=[]
var effect_priority: Array[int]=[]
var last_cues: Dictionary={}
var mix_duck=0.0
var engine_gain=-60.0
var encounter=ENCOUNTER.STOCK
var flagship_phase=0
var sinking: Dictionary={}
var fog_timer=0.0
var boss_drill=false
const DOCK_RADIUS=325.0
var formation_serial=[0,0]
var auto_return=true
var auto_button: Button
var repaired_ships=0
var fleet_drill=false
var projectile_drill=false
var radio_card: Panel
var order_cover: ColorRect
var more_cover: ColorRect
var training=false
var training_step=0
var training_last_style=-1
var next_unit_id=0
var training_banner: Panel
var training_title: Label
var training_hint: Label
var order_toggle: Button
var more_toggle: Button
var fleet_tab: Button
var harbor_tab: Button
var harbor_page_button: Button
var dock_caption: Label
var queue_caption: Label
var fleet_notice := ""
var fleet_notice_time := 0.0
var wave_button: Button
var dock_harbor=false
var harbor_defenses=false
var radio_text: Label
var radio_time=0.0
var radio_cool=0.0
var radio_enabled=true
var radio_button: Button
var debrief: Panel
var debrief_header: Label
var debrief_stats: Label
var debrief_line: Label
var debrief_medal: Label
var battle_ships=0
var battle_sinks=0
var home_meter: ProgressBar
var enemy_meter: ProgressBar
var warn_base=false
var warn_air=false
var air_seen_at=-99.0
const HARBOR = preload("res://harbor.gd")
const HULL_CODE = ["PC","FF","DD","CG","BB","CV","SS","SS","HELO","JET","K","PT","AT","AA","LB","DB","BM","CT","AA","HV","AH","TB","FT","AS","SF"]
const ROLE = ["Screen","Escort","Sub hunter","Air cover","Heavy line","Sorties","Raider","Deep raider","Sub hunter","Interceptor","Fast sub screen","Heavy raider","Fleet repair","Air screen","Wide bombing run","Precision dive","Harbor siege","Transport","Light air screen","Fast skirmisher","Air support","Aerial torpedo run","Harbor stronghold","Airship flagship","Submerged outpost"]
const SQUADRONS = [[0,10],[19,2,6],[18,3,9],[2,4,7,12],[13,14,20],[3,16,11],[13,5,21]]
signal survival_done(waves: int)
var survival = false
var wave_number = 1
var research: Array = [0,0,0,0,0,0,0,0,0]
var ship_levels: Array = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var officer_bonus = 0.0
var muted = false
var sound_index = 0
var wrecks: Array[Dictionary] = []
var flights: Array[Dictionary] = []
var weather = 0
var hud_timer = 0.0
signal battle_won(stage_number: int, difficulty_index: int, stars: int)
signal menu_requested
var configured = false
var commander = 0
var commander_names = ["Rin", "Luna", "Akane", "Elise"]
var skill_cd = 0.0
var skill_timer = 0.0
var skill_button: Button
var portrait: TextureRect
var boss_name = ""
var boss_kind = 4
var enemy_bias: Array = []
var stage_title = ""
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
const DEPLOY_IDS=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,18,19,20,21]
const DEFENSES=[
 {"name":"AA battery","stage":2,"cost":130,"cap":2,"mask":4,"reach":430.0,"dmg":18.0,"rate":.87,"style":4,"icon":"aa_boat"},
 {"name":"Rocket battery","stage":4,"cost":182,"cap":2,"mask":5,"reach":545.0,"dmg":31.0,"rate":1.85,"style":10,"icon":"turret"},
 {"name":"Torpedo battery","stage":5,"cost":164,"cap":2,"mask":3,"reach":362.0,"dmg":38.0,"rate":1.75,"style":1,"icon":"torpedo_boat"},
 {"name":"Fortress","stage":8,"cost":490,"cap":1,"mask":0,"reach":0.0,"dmg":0.0,"rate":0.0,"style":0,"icon":"floating_fortress"},
 {"name":"Sub-fortress","stage":10,"cost":420,"cap":1,"mask":0,"reach":0.0,"dmg":0.0,"rate":0.0,"style":0,"icon":"sub_fortress"}]
const UPGRADE_NAMES = ["Supply line","Recycler","Factory","Repairman","Warehouse","Base"]
const UNLOCK = EXP.SHIP_UNLOCK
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
const ROSTER_SIZE = 21
const ADVANCE=0
const HOLD=1
const FALL_BACK=2
const RALLY_X=290.0
var command=ADVANCE
var command_buttons: Array[Button]=[]
var mission=OBJ.SIEGE
var convoy_arrived=0
var convoy_lost=0
var repair_work=0.0
var repair_blocked=false
var last_ping=-10.0
const MAX_UNITS = 140
var last_blast_sound = -10.0
const SONAR_REACH = {1: 225.0, 2: 315.0, 8: 195.0, 10: 250.0, 22: 210.0, 24: 220.0}
const SONAR_TICK = 0.10
# Sprite-space mounts (x toward the bow, y up from the waterline).
const MOUNTS = [Vector2(.25,.16),Vector2(.26,.15),Vector2(.25,.15),Vector2(.32,.15),Vector2(.27,.15),Vector2(.17,.15),Vector2(.44,.07),Vector2(.44,.07),Vector2(.28,.13),Vector2(.37,.15),Vector2(.17,.15),Vector2(.30,.09),Vector2.ZERO,Vector2(.23,.14),Vector2.ZERO,Vector2.ZERO,Vector2(.26,.20),Vector2.ZERO,Vector2(.29,.15),Vector2(.30,.17),Vector2(.32,.11),Vector2.ZERO,Vector2(.22,.14),Vector2(.26,.15),Vector2(.35,.07)]
var hacked_mode = false
var sonar_timer = 0.0
var muzzle_glows: Array[Dictionary] = []
const MAX_PROJECTILES = 520
const MAX_DRAW_IMPACTS = 140
const SHOT_SPEED = [610.0,420.0,520.0,1180.0,960.0,470.0,1760.0,1.0,1.0,385.0,660.0]
const SUPPORT_KIND = 12
const FLEET_WINDOW := Rect2(12,528,1128,100)
const SHIP_CARD := Vector2(184,100)
const SHIP_PITCH := 194.0
const FLEET_RAIL := Rect2(12,635,1128,5)
var fleet_window: Control
var fleet_strip: Control
var fleet_thumb: Panel
var fleet_rail: Panel
var fleet_offset := 0.0
var fleet_press := false
var fleet_drag := false
var fleet_origin := Vector2.ZERO
var fleet_start := 0.0
var fleet_pressed_card := -1
var textures: Dictionary = {}
var units: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var lv: Array[int] = [0,0,0,0,0,0]
var cash = 350.0
var home_hp = 3000.0
var enemy_hp = 3000.0
var stage = 1
var unlocked = 1
var difficulty = 1
var difficulty_button: Button
var elapsed = 0.0
var enemy_timer = 4.0
var boss_state = 0 # 0 not triggered, 1 alive, 2 defeated
var harbor_progress: Array[float] = [0,0,0,0,0,0]
var turret_progress = 0.0
var squadron: Array[int] = []
var squadron_number = 0
var harbor_notice = ""
var harbor_notice_time = 0.0
var turrets = 0
var turret_timer = 0.0
var artillery_angle = 35.0
var artillery_on = true
var result = ""
var speed = 1.0
var paused = false
var camera_x = 0.0
var hud: Label
var message: Label
var unit_buttons: Array[Button] = []
var upgrade_buttons: Array[Button] = []
var progress_bars: Array[ProgressBar] = []
var turret_button: Button
var next_button: Button
var pause_button: Button
var speed_button: Button
var artillery_button: Button
var scroll_slider: HSlider
var rng = RandomNumberGenerator.new()

func _ready():
 rng.randomize()
 weather=EXP.chapter(stage)%4
 init_audio()
 if encounter==ENCOUNTER.STORMGLASS: weather=3
 elif encounter==ENCOUNTER.SOUNDLESS: weather=2
 for d in DATA:
  load_art(d.art, "svg" if DATA.find(d)>=10 else "png",d.lane==0)
 load_art("base")
 load_art("turret")
 var sea_asset: String="res://assets/sea_v10.webp"
 textures["background"] = load(sea_asset if ResourceLoader.exists(sea_asset) else "res://assets/battlefield.png")
 if not configured: load_save()
 make_ui()
 restart(false)

func load_art(key: String, ext: String="png", on_water: bool=false):
 textures[key] = load("res://assets/%s.%s" % [key,ext])
 textures[key+"_enemy"] = textures[key] if key=="convoy" else load("res://assets/%s_enemy.%s" % [key,ext])
 if on_water:
  for art_key in [key,key+"_enemy"]:
   var source: Texture2D=textures[art_key]
   var skin: Dictionary=SHIP_ART.prepare(source.resource_path,source,art_key.ends_with("_enemy"))
   surface_skins[art_key]=skin
   textures[art_key]=skin.tex

func make_ui():
 var layer = CanvasLayer.new()
 add_child(layer)
 ui_layer=layer
 get_tree().root.size_changed.connect(fit_ui)
 fit_ui.call_deferred()
 var field_drag=Control.new()
 field_drag.name="BattlefieldDrag"
 field_drag.position=Vector2(13,78)
 field_drag.size=Vector2(W-26,325)
 field_drag.mouse_filter=Control.MOUSE_FILTER_STOP
 field_drag.gui_input.connect(battlefield_pointer)
 layer.add_child(field_drag)
 UI.slab(layer,Rect2(0,0,W,76),UI.INK,UI.LINE,0)
 UI.slab(layer,Rect2(12,8,66,60),Color("183445"),UI.TEAL,4)
 hud=UI.label(layer,"",Rect2(90,6,637,25),18,UI.WHITE)
 hud.clip_text=true
 message=UI.label(layer,"",Rect2(90,31,652,20),14,UI.DIM)
 message.clip_text=true
 home_meter=ProgressBar.new()
 enemy_meter=ProgressBar.new()
 for i in range(2):
  var meter: ProgressBar=home_meter if i==0 else enemy_meter
  meter.show_percentage=false
  meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
  UI.progress(meter,UI.TEAL if i==0 else Color("cf786f"))
  layer.add_child(meter)
  meter.position=Vector2(90+i*325,60)
  meter.size=Vector2(316,5)
 portrait = TextureRect.new()
 portrait.position = Vector2(14,10)
 portrait.size = Vector2(62,55)
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 portrait.texture = load("res://assets/commander_%d.webp" % commander)
 portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
 layer.add_child(portrait)
 radio_button=button(layer,Vector2(12,8),Vector2(66,60),"",toggle_radio)
 radio_button.add_theme_stylebox_override("normal",UI.frame(Color(0,0,0,0),UI.TEAL,4))
 radio_button.add_theme_stylebox_override("hover",UI.frame(Color(.14,.34,.40,.18),UI.TEAL,4))
 radio_button.add_theme_stylebox_override("pressed",UI.frame(Color(.14,.34,.40,.30),UI.GOLD,4))
 var comms=UI.label(layer,"COMMS",Rect2(18,48,56,18),10,UI.WHITE)
 comms.add_theme_constant_override("outline_size",4)
 comms.add_theme_color_override("font_outline_color",UI.INK)
 radio_button.add_theme_font_size_override("font_size",10)
 radio_button.tooltip_text="Show or hide commander messages"
 skill_button=button(layer,Vector2(745,8),Vector2(125,60),"Skill",use_skill)
 UI.action(skill_button,true,true)
 order_toggle=button(layer,Vector2(878,8),Vector2(94,60),"Orders",open_orders)
 pause_button=button(layer,Vector2(980,8),Vector2(77,60),"Pause",toggle_pause)
 more_toggle=button(layer,Vector2(1065,8),Vector2(75,60),"More",open_more)
 UI.slab(layer,Rect2(0,462,W,186),Color("0c1d2b"),UI.LINE,0)
 fleet_tab=button(layer,Vector2(12,469),Vector2(146,51),"Fleet",set_dock.bind(false))
 harbor_tab=button(layer,Vector2(166,469),Vector2(146,51),"Harbor",set_dock.bind(true))
 for tab in [fleet_tab,harbor_tab]: tab.toggle_mode=true
 dock_caption=UI.label(layer,"",Rect2(336,480,480,29),15,UI.DIM)
 dock_caption.clip_text=true
 queue_caption=UI.label(layer,"",Rect2(824,480,316,29),15,UI.ICE)
 queue_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 queue_caption.clip_text=true
 harbor_page_button=button(layer,Vector2(959,469),Vector2(181,51),"Defenses",swap_harbor_page)
 scroll_slider = HSlider.new()
 scroll_slider.position = Vector2(121,410)
 scroll_slider.size = Vector2(910,45)
 scroll_slider.max_value = FIELD-W
 scroll_slider.step = 1
 scroll_slider.value_changed.connect(set_camera)
 UI.touch_slider(scroll_slider)
 layer.add_child(scroll_slider)
 var home_button: Button=button(layer,Vector2(12,405),Vector2(101,54),"Home",jump_home)
 var enemy_button: Button=button(layer,Vector2(1039,405),Vector2(101,54),"Enemy",jump_enemy)
 if training:
  home_button.hide()
  enemy_button.hide()
  scroll_slider.hide()
 fleet_window=Control.new()
 fleet_window.position=FLEET_WINDOW.position
 fleet_window.size=FLEET_WINDOW.size
 fleet_window.clip_contents=true
 fleet_window.mouse_filter=Control.MOUSE_FILTER_STOP
 layer.add_child(fleet_window)
 fleet_strip=Control.new()
 fleet_strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
 fleet_window.add_child(fleet_strip)
 fleet_rail=UI.slab(layer,FLEET_RAIL,Color("182f3f"),UI.LINE,2)
 fleet_thumb=UI.slab(fleet_rail,Rect2(0,0,190,FLEET_RAIL.size.y),UI.TEAL,UI.TEAL,2)
 for index in range(ROSTER_SIZE):
  var i: int=DEPLOY_IDS[index]
  var x: float=0.0 if training else index*SHIP_PITCH
  var b = button(fleet_strip,Vector2(x,0),SHIP_CARD,"",deploy.bind(i))
  # The strip resolves taps after the gesture, not the button under the finger.
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE
  b.icon = textures[DATA[i].art]
  b.expand_icon = true
  b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
  b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
  b.alignment = HORIZONTAL_ALIGNMENT_CENTER
  b.add_theme_constant_override("icon_max_width",108)
  b.add_theme_font_size_override("font_size",14)
  unit_buttons.append(b)
  var bar = ProgressBar.new()
  bar.position = Vector2(x+5,92)
  bar.size = Vector2(SHIP_CARD.x-10,4)
  bar.show_percentage = false
  bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
  UI.progress(bar,UI.TEAL)
  fleet_strip.add_child(bar)
  progress_bars.append(bar)
 for k in range(DEFENSES.size()):
  var b=button(layer,Vector2(12+k*189,528),Vector2(181,110),"",build_defense.bind(k))
  b.icon=textures[DEFENSES[k].icon]
  b.expand_icon=true
  b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
  b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
  b.add_theme_constant_override("icon_max_width",94)
  b.add_theme_font_size_override("font_size",12)
  b.tooltip_text="Fixed harbor defense"
  defense_buttons.append(b)
 for i in range(6):
  upgrade_buttons.append(button(layer,Vector2(12+i*189,528),Vector2(181,110),"",upgrade.bind(i)))
 turret_button=button(layer,Vector2(957,528),Vector2(181,110),"",buy_turret)
 turret_button.icon=textures.turret
 turret_button.expand_icon=true
 turret_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
 turret_button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
 turret_button.add_theme_constant_override("icon_max_width",91)
 aim_toggle=button(layer,Vector2(786,469),Vector2(165,51),"Artillery aim",toggle_aim)
 make_aim(layer)
 make_radio(layer)
 make_orders(layer)
 make_more(layer)
 if training: make_training_hints(layer)
 make_guide(layer)
 make_debrief(layer)
 set_dock(false)

func set_dock(show_harbor: bool):
 dock_harbor=show_harbor
 if not show_harbor: aim_drawer.hide()
 refresh_dock()
 if training: training_copy()

func swap_harbor_page():
 harbor_defenses=not harbor_defenses
 refresh_dock()

func make_training_hints(layer: CanvasLayer):
 training_banner=UI.slab(layer,Rect2(14,88,1125,101),Color(.025,.084,.114,.95),UI.GOLD,8)
 training_title=UI.label(training_banner,"",Rect2(22,12,1077,40),27,UI.WHITE)
 training_hint=UI.label(training_banner,"",Rect2(23,57,1072,28),19,UI.ICE)
 order_toggle.hide()
 skill_button.hide()

func training_copy():
 if not training: return
 if training_step!=training_last_style:
  training_last_style=training_step
  for b in [fleet_tab,harbor_tab,unit_buttons[0],unit_buttons[2],upgrade_buttons[0]]:
   UI.action(b,false,true)
  if training_step==0: UI.action(unit_buttons[0],true,true)
  elif training_step==1:
   UI.action(harbor_tab,true,true)
   UI.action(upgrade_buttons[0],true,true)
  elif training_step==2:
   UI.action(fleet_tab,true,true)
   UI.action(unit_buttons[2],true,true)
 if result!="":
  training_banner.hide()
  return
 match training_step:
  0:
   training_title.text="1. Send out a Patrol boat"
   training_hint.text="Tap the gold Patrol card. Your boat will sail by itself." if not dock_harbor else "Tap Fleet to see your boats."
  1:
   training_title.text="2. Get more coins"
   training_hint.text="Tap Income to make coins come in faster." if dock_harbor else "Tap Harbor to see your base upgrades."
  2:
   training_title.text="3. Find the hidden submarine"
   training_hint.text="Tap Fleet to go back to your boats." if dock_harbor else "Tap Destroyer. It can spot the submarine under the water."
  _:
   training_title.text="Watch your ships!"
   training_hint.text="They do the rest. You can send another Destroyer if you want."
 training_banner.show()

func set_training_step(step: int):
 training_step=step
 refresh_dock()
 training_copy()
 update_hud()

func seed_training_targets():
 for pair in [[0,520.0,39.0],[6,663.0,58.0]]:
  spawn(pair[0],-1)
  var u: Dictionary=units[-1]
  u.x=pair[1]
  u.last_x=u.x
  u.max_hp=pair[2]
  u.hp=pair[2]

func open_orders():
 if training or result!="": return
 aim_drawer.hide()
 more_cover.hide()
 order_cover.show()

func open_more():
 if result!="": return
 aim_drawer.hide()
 order_cover.hide()
 more_cover.show()

func make_orders(layer: CanvasLayer):
 order_cover=blocker(layer)
 var card=UI.slab(order_cover,Rect2(146,151,860,350),Color("102733"),UI.TEAL,11)
 UI.label(card,"FLEET ORDERS",Rect2(26,21,808,45),33,UI.WHITE)
 UI.label(card,"Set the movement of your surface ships.",Rect2(27,77,808,31),19,UI.DIM)
 var names=["ADVANCE","HOLD","FALL BACK"]
 var notes=["Push forward","Stop and keep firing","Return toward port"]
 for i in range(3):
  var b=button(card,Vector2(25+i*274,134),Vector2(260,106),names[i],set_order.bind(i))
  b.toggle_mode=true
  b.add_theme_font_size_override("font_size",19)
  command_buttons.append(b)
  UI.label(card,notes[i],Rect2(27+i*274,248,260,27),16,UI.DIM)
 button(card,Vector2(611,280),Vector2(222,55),"Close",order_cover.hide)

func make_more(layer: CanvasLayer):
 more_cover=blocker(layer)
 var card=UI.slab(more_cover,Rect2(146,114,860,420),Color("102733"),UI.TEAL,11)
 UI.label(card,"BATTLE MENU",Rect2(26,20,808,44),33,UI.WHITE)
 UI.label(card,"Battle settings and navigation.",Rect2(28,74,808,28),19,UI.DIM)
 speed_button=button(card,Vector2(25,123),Vector2(260,87),"Speed 1x",toggle_speed)
 auto_button=button(card,Vector2(299,123),Vector2(260,87),"Auto repair",toggle_auto_return)
 auto_button.toggle_mode=true
 button(card,Vector2(573,123),Vector2(260,87),"Fleet guide",show_fleet_guide)
 next_button=button(card,Vector2(25,226),Vector2(260,87),"Restart battle",next_stage)
 difficulty_button=button(card,Vector2(299,226),Vector2(260,87),"Leave battle",request_menu)
 if hacked_mode:
  wave_button=button(card,Vector2(573,226),Vector2(260,87),"Enemy wave",practice_wave)
 button(card,Vector2(611,344),Vector2(222,57),"Close",more_cover.hide)
 if training:
  speed_button.hide()
  auto_button.hide()
  difficulty_button.text="Back to Play"

func practice_wave():
 if not active(): return
 sandbox_wave()
 more_cover.hide()

func _notification(what: int):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  pointer_scrolling=false
  fleet_press=false
  if OS.has_feature("mobile") and is_instance_valid(hud) and active():
   paused=true
   update_hud()

func fit_ui():
 MOBILE.apply_to(ui_layer,get_tree().root)

func battlefield_pointer(event: InputEvent):
 if training: return
 # Use only Godot's mouse stream: Android touches already generate that stream.
 # A press must begin on the water, so taps and drags on controls never pan.
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  pointer_scrolling=event.pressed
  pointer_origin=event.position
  pointer_dx=0.0
  pointer_dragged=false
  get_viewport().set_input_as_handled()
 elif event is InputEventMouseMotion and pointer_scrolling:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   pointer_scrolling=false
   return
  if not pointer_dragged:
   pointer_dx+=event.relative.x
   if absf(event.position.x-pointer_origin.x)<8.0: return
   pointer_dragged=true
   scroll_slider.value-=pointer_dx
  else: scroll_slider.value-=event.relative.x
  get_viewport().set_input_as_handled()

func toggle_aim():
 if training or result!="" or guide_cover.visible: return
 aim_drawer.visible=not aim_drawer.visible

func make_aim(layer: CanvasLayer):
 aim_drawer=UI.slab(layer,Rect2(320,226,512,163),Color(.024,.065,.095,.98),UI.TEAL,9)
 aim_drawer.mouse_filter=Control.MOUSE_FILTER_STOP
 aim_note=UI.label(aim_drawer,"",Rect2(16,10,360,37),20,UI.GOLD)
 button(aim_drawer,Vector2(399,8),Vector2(100,57),"Close",toggle_aim)
 artillery_button=button(aim_drawer,Vector2(15,76),Vector2(174,73),"Fire: ON",toggle_artillery)
 button(aim_drawer,Vector2(200,76),Vector2(142,73),"−  Angle",change_angle.bind(-5.0))
 button(aim_drawer,Vector2(352,76),Vector2(145,73),"+  Angle",change_angle.bind(5.0))
 aim_drawer.hide()

func blocker(layer: CanvasLayer) -> ColorRect:
 var overlay=ColorRect.new()
 overlay.color=Color(.01,.025,.04,.66)
 overlay.size=Vector2(W,648)
 overlay.mouse_filter=Control.MOUSE_FILTER_STOP
 layer.add_child(overlay)
 overlay.hide()
 return overlay

func make_guide(layer: CanvasLayer):
 guide_cover=blocker(layer)
 var card=UI.slab(guide_cover,Rect2(160,102,832,445),Color("102733"),UI.TEAL,12)
 UI.label(card,"FLEET & TOUCH GUIDE",Rect2(27,18,778,45),28,UI.GOLD)
 var copy: Label=UI.label(card,"",Rect2(27,79,778,260),19,UI.WHITE)
 copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 copy.size=Vector2(778,270)
 copy.text="Swipe open water or drag the map bar to move the camera. Tap Home or Enemy to jump.\n\nFleet is for deploying ships. Tap Next to see more. Harbor holds upgrades, defenses, and artillery aim. Locked units show their unlock stage.\n\nUse Artillery Aim for the firing switch and angle. Sonar reveals submerged contacts, AA protects against aircraft, and tenders help damaged ships rejoin the fleet. Fleet orders only move your surface ships."
 var close: Button=button(card,Vector2(563,361),Vector2(242,66),"BACK TO BATTLE",close_guide)
 UI.action(close,true,true)

func close_guide():
 paused=guide_was_paused
 guide_cover.hide()


func fleet_extent() -> float:
 return (ROSTER_SIZE-1)*SHIP_PITCH+SHIP_CARD.x

func fleet_max_offset() -> float:
 return 0.0 if training else maxf(0.0,fleet_extent()-FLEET_WINDOW.size.x)

func scroll_fleet(offset: float):
 fleet_offset=clampf(offset,0.0,fleet_max_offset())
 fleet_strip.position.x=-fleet_offset
 var ratio: float=FLEET_WINDOW.size.x/fleet_extent()
 fleet_thumb.size.x=maxf(80.0,FLEET_RAIL.size.x*ratio)
 fleet_thumb.position.x=(FLEET_RAIL.size.x-fleet_thumb.size.x)*fleet_offset/maxf(1.0,fleet_max_offset())

func fleet_card_at(local: Vector2) -> int:
 if not Rect2(Vector2.ZERO,FLEET_WINDOW.size).has_point(local): return -1
 for i in range(unit_buttons.size()):
  var b: Button=unit_buttons[i]
  if b.visible and b.get_rect().has_point(local-fleet_strip.position): return i
 return -1

func fleet_accepts_pointer() -> bool:
 return fleet_window.visible and result=="" and not guide_cover.visible and not more_cover.visible and not order_cover.visible and not aim_drawer.visible

func _input(event: InputEvent):
 if not is_instance_valid(fleet_window): return
 # Android's emulated mouse stream uses the same safe-area mapping as desktop.
 if event is InputEventMouseButton:
  var local: Vector2=fleet_window.get_global_transform_with_canvas().affine_inverse()*event.position
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed and fleet_accepts_pointer() and Rect2(Vector2.ZERO,FLEET_WINDOW.size).has_point(local):
    fleet_press=true
    fleet_drag=false
    fleet_origin=local
    fleet_start=fleet_offset
    fleet_pressed_card=fleet_card_at(local)
    get_viewport().set_input_as_handled()
   elif not event.pressed and fleet_press:
    fleet_press=false
    get_viewport().set_input_as_handled()
    if not fleet_drag and local.distance_to(fleet_origin)<12.0 and fleet_accepts_pointer():
     var card: int=fleet_card_at(local)
     if card>=0 and card==fleet_pressed_card:
      var kind: int=DEPLOY_IDS[card]
      if can_deploy(kind): unit_buttons[card].pressed.emit()
      elif not training: show_fleet_notice(deploy_block(kind))
      update_hud()
  elif event.pressed and not training and event.button_index in [MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT,MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   if fleet_accepts_pointer() and Rect2(Vector2.ZERO,FLEET_WINDOW.size).has_point(local):
    var direction: float=-1.0 if event.button_index in [MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_UP] else 1.0
    scroll_fleet(fleet_offset+direction*SHIP_PITCH)
    get_viewport().set_input_as_handled()
 elif event is InputEventMouseMotion and fleet_press:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   fleet_press=false
   return
  var local: Vector2=fleet_window.get_global_transform_with_canvas().affine_inverse()*event.position
  var delta: Vector2=local-fleet_origin
  if delta.length()>=12.0: fleet_drag=true
  if fleet_drag and fleet_accepts_pointer(): scroll_fleet(fleet_start-delta.x)
  get_viewport().set_input_as_handled()

func refresh_dock():
 fleet_tab.set_pressed_no_signal(not dock_harbor)
 harbor_tab.set_pressed_no_signal(dock_harbor)
 fleet_window.visible=not dock_harbor
 fleet_rail.visible=not dock_harbor and not training
 harbor_page_button.visible=dock_harbor and not training
 aim_toggle.visible=dock_harbor and not training
 UI.touch_text(harbor_page_button,("Upgrades" if harbor_defenses else "Defenses")+"  ▶")
 refresh_dock_copy()
 for b in defense_buttons: b.visible=dock_harbor and harbor_defenses
 for b in upgrade_buttons: b.visible=dock_harbor and not harbor_defenses
 turret_button.visible=dock_harbor and harbor_defenses
 for i in range(unit_buttons.size()):
  var on_page: bool=not dock_harbor
  unit_buttons[i].visible=on_page
  if training:
   on_page=not dock_harbor and ((i==0 and training_step<=1) or (i==2 and training_step>=2))
   unit_buttons[i].visible=on_page
  progress_bars[i].visible=on_page and progress_bars[i].value>0
 if training:
  for i in range(upgrade_buttons.size()): upgrade_buttons[i].visible=dock_harbor and i==0
  for b in defense_buttons: b.hide()
  turret_button.hide()

func refresh_dock_copy():
 queue_caption.visible=not dock_harbor and not training
 dock_caption.add_theme_color_override("font_color",UI.GOLD if not dock_harbor and not training and fleet_notice_time>0.0 else UI.DIM)
 if training: dock_caption.text="PRACTICE ONLY  ·  YOUR SAVE IS SAFE"
 elif dock_harbor: dock_caption.text="HARBOR DEFENSES" if harbor_defenses else "HARBOR UPGRADES"
 elif fleet_notice_time>0.0: dock_caption.text=fleet_notice
 else: dock_caption.text="Swipe for more ships   ·   Tap to send"
 if hacked_mode: queue_caption.text="Free and instant"
 elif orders.is_empty(): queue_caption.text="Shipyard idle"
 else:
  var next: Dictionary=orders[0]
  queue_caption.text="%s: %ds%s"%[DATA[next.kind].name,ship_seconds(next),"  ·  +%d waiting"%(orders.size()-1) if orders.size()>1 else ""]

func shipyard_rate() -> float:
 return (1.0+lv[2]*0.3+research[4]*0.08)*(2.0 if commander%4==3 and skill_timer>0.0 else 1.0)

func ship_seconds(order: Dictionary) -> int:
 # A temporary boost may end before this order is complete.
 var rate: float=1.0+lv[2]*0.3+research[4]*0.08
 var boost: float=maxf(0.0,skill_timer) if commander%4==3 else 0.0
 var time: float=order.left/(2.0*rate) if order.left<=boost*2.0*rate else boost+(order.left-boost*2.0*rate)/rate
 return maxi(1,ceili(time/speed))

func show_fleet_notice(hint: String):
 fleet_notice=hint
 fleet_notice_time=3.25 if hint!="" else 0.0

func deploy_block(i: int) -> String:
 if paused: return "Resume the battle to build ships."
 if hacked_mode and units.size()>=MAX_UNITS: return "The battlefield is full."
 if stage<UNLOCK[i]: return "%s unlocks at Stage %d."%[DATA[i].name,UNLOCK[i]]
 if orders.size()>=18: return "Shipyard full. Wait for a ship to launch."
 if cash<DATA[i].cost: return "Need %d more coins for %s."%[ceili(DATA[i].cost-cash),DATA[i].name]
 return ""

func button(parent: Node, p: Vector2, s: Vector2, label: String, action: Callable) -> Button:
 var b = Button.new()
 b.focus_mode = Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",15)
 UI.action(b,false,true)
 b.pressed.connect(action)
 parent.add_child(b)
 UI.touch_box(b,p,s)
 UI.touch_text(b,label)
 return b

func make_radio(layer: CanvasLayer):
 radio_card=UI.slab(layer,Rect2(787,149,350,86),Color(.039,.107,.155,.95),UI.TEAL,7)
 var face=TextureRect.new()
 face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 face.mouse_filter=Control.MOUSE_FILTER_IGNORE
 face.texture=portrait.texture
 radio_card.add_child(face)
 face.position=Vector2(7,7)
 face.size=Vector2(72,72)
 UI.label(radio_card,EXP.OFFICERS[commander].to_upper()+"  ·  FLEET COMMS",Rect2(88,6,248,22),12,UI.GOLD)
 radio_text=UI.label(radio_card,"",Rect2(88,28,250,44),15,UI.WHITE)
 radio_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 radio_card.hide()

func radio(event: String,priority: bool=false):
 if not radio_enabled or not is_instance_valid(radio_card): return
 if radio_cool>0.0 and not priority: return
 radio_text.text=RADIO.line(event,commander)
 radio_time=3.6
 radio_cool=4.6
 radio_card.position.x=787.0
 radio_card.modulate.a=1.0
 radio_card.show()
 play_voice(event)

func tick_radio(delta: float):
 if radio_cool>0.0: radio_cool=maxf(0.0,radio_cool-delta)
 if not radio_card.visible: return
 radio_time=maxf(0.0,radio_time-delta)
 var enter: float=clampf((3.6-radio_time)/.20,0,1)
 var opacity: float=minf(enter,radio_time*2.8)
 radio_card.modulate.a=opacity
 radio_card.position.x=787.0+14.0*(1.0-enter)
 if radio_time<=0.0: radio_card.hide()

func toggle_radio():
 radio_enabled=not radio_enabled
 radio_button.modulate=Color.WHITE if radio_enabled else Color(.65,.68,.70)
 if not radio_enabled: radio_card.hide()
 elif active(): if not training: radio("launch",true)

func make_debrief(layer: CanvasLayer):
 result_cover=blocker(layer)
 debrief=UI.slab(result_cover,Rect2(294,121,564,304),Color(.025,.074,.108,.98),UI.TEAL,12)
 debrief.mouse_filter=Control.MOUSE_FILTER_STOP
 UI.label(debrief,"AFTER ACTION  /  FLEET COMMAND",Rect2(24,14,510,24),14,UI.GOLD)
 debrief_header=UI.label(debrief,"",Rect2(24,37,516,55),39,UI.WHITE)
 debrief_medal=UI.label(debrief,"",Rect2(24,99,516,30),24,UI.GOLD)
 debrief_stats=UI.label(debrief,"",Rect2(24,149,516,24),18,UI.ICE)
 debrief_line=UI.label(debrief,"",Rect2(24,182,516,26),16,UI.DIM)
 debrief_line.clip_text=true
 button(debrief,Vector2(24,223),Vector2(236,62),"REPLAY",restart.bind(false))
 var exit_button: Button=button(debrief,Vector2(279,223),Vector2(261,62),"RETURN TO MENU",request_menu)
 UI.action(exit_button,true)
 debrief.hide()

func show_debrief():
 if not is_instance_valid(debrief) or debrief.visible: return
 radio_card.hide()
 debrief_header.text="NICE WORK!" if training else ("OPERATION CLEAR" if result=="Victory" else "MISSION LOST")
 debrief_header.modulate=UI.WHITE if result=="Victory" else Color("efa39a")
 var stars: int=1+int(home_hp>=max_home()*.50)+int(home_hp>=max_home()*.80)
 debrief_medal.text=("★".repeat(stars)+"☆".repeat(3-stars)) if result=="Victory" and not hacked_mode else ("PRACTICE COMPLETE" if hacked_mode and result=="Victory" else "FLEET STATUS")
 if survival: debrief_medal.text="WAVE %02d"%wave_number
 if training: debrief_medal.text="FIRST BATTLE COMPLETE"
 var clock: String="%02d:%02d"%[floori(elapsed/60.0),int(elapsed)%60]
 debrief_stats.text="%s  ·  DEPLOYED %d  ·  SANK %d  ·  SAVED %d"%[clock,battle_ships,battle_sinks,repaired_ships]
 debrief_line.text="Try Campaign on Easy for your next battle." if training else RADIO.line("victory" if result=="Victory" else "defeat",commander)
 result_cover.show()
 debrief.show()
 aim_drawer.hide()
 guide_cover.hide()
 order_cover.hide()
 more_cover.hide()
 if training: training_banner.hide()
 if result=="Victory": play_voice("victory")

func max_home() -> float:
 return 3000.0+lv[5]*600.0+research[1]*120.0
func max_enemy() -> float:
 return (3000.0+(stage-1)*330.0)*[0.85,1.0,1.25][difficulty]
func capacity() -> float:
 return 1000.0+lv[4]*650.0
func up_cost(i: int) -> int:
 return [130,150,190,140,120,250][i]+lv[i]*[105,120,145,110,90,200][i]
func turret_cost() -> int:
 return 220+turrets*120
func active() -> bool:
 return result == "" and not paused

func can_deploy(i: int) -> bool:
 if i not in DEPLOY_IDS or not active(): return false
 if training:
  if orders.size()>=3: return false
  return (i==0 and training_step==0) or (i==2 and training_step>=2 and cash>=DATA[i].cost)
 if hacked_mode: return units.size()<MAX_UNITS
 return stage>=UNLOCK[i] and cash>=DATA[i].cost and orders.size()<18

func sandbox_wave():
 if not hacked_mode or not active(): return
 # Cycle a balanced practice wave with a submerged target and sonar escort.
 for kind in [6,10,0,9,LEVEL_BOMBER,DIVE_BOMBER]:
  if units.size()<MAX_UNITS:
   spawn(kind,-1)
   units[-1].x-=float(units.size()%4)*36.0

func deploy(i: int):
 if not can_deploy(i): return
 if hacked_mode:
  spawn(i,1)
  show_fleet_notice("%s sent!"%DATA[i].name)
  return
 cash -= DATA[i].cost
 var build_time: float=.95 if training else DATA[i].build
 orders.append({"kind":i,"left":build_time,"total":build_time})
 if not training: show_fleet_notice("%s queued. It sails when ready."%DATA[i].name)
 if training and training_step==0: set_training_step(1)
 elif training and training_step==2:
  seed_training_targets()
  set_training_step(3)

func build_defense(index: int):
 if not can_build_defense(index): return
 var d: Dictionary=DEFENSES[index]
 if not hacked_mode: cash-=defense_price(index)
 defense_counts[index]+=1
 if index>=3:
  spawn(FORTRESS if index==3 else SUB_FORTRESS,1)
  units[-1].fixed=true
  units[-1].x=237.0 if index==3 else 245.0
  units[-1].last_x=units[-1].x
  units[-1].depth=.88 if index==4 else 0.0
  if index==4: units[-1].visual_y=SEA+64
 harbor_notice=d.name+" deployed"
 harbor_notice_time=2.1

func defense_price(index: int) -> int:
 return DEFENSES[index].cost+defense_counts[index]*75

func can_build_defense(index: int) -> bool:
 if training or not active() or index<0 or index>=DEFENSES.size(): return false
 if defense_counts[index]>=DEFENSES[index].cap: return false
 if index>=3 and units.size()>=MAX_UNITS: return false
 return hacked_mode or (stage>=DEFENSES[index].stage and cash>=defense_price(index))

func tick_defenses(dt: float):
 for k in range(3):
  if defense_counts[k]<=0: continue
  defense_cool[k]=maxf(0.0,defense_cool[k]-dt)
  if defense_cool[k]>0.0: continue
  var d: Dictionary=DEFENSES[k]
  var pos: Vector2=Vector2(100+k*32,SEA-32 if k<2 else SEA+11)
  var target: Dictionary=nearest_target({"side":1,"x":pos.x},d.mask,d.reach)
  if target.is_empty(): continue
  var aim=Vector2(target.x,target.visual_y-8)
  if k==2: aim.y=maxf(SEA+4,aim.y)
  fire_burst(pos,aim,1,d.dmg*defense_counts[k],target,4.0 if k==1 else 0.0,d.style,2 if k==0 else 1)
  play_effect(weapon_cue(-1,d.style),pos.x)
  defense_cool[k]=d.rate

func set_order(value: int):
 if result!="":
  refresh_orders()
  return
 command=clampi(value,ADVANCE,FALL_BACK)
 order_cover.hide()
 refresh_orders()
 harbor_notice=["Fleet advancing","Fleet holding position","Fleet falling back to the harbor"][command]
 harbor_notice_time=1.6

func refresh_orders():
 for i in range(command_buttons.size()):
  command_buttons[i].set_pressed_no_signal(i==command)
  command_buttons[i].disabled=result!=""
 auto_button.set_pressed_no_signal(auto_return)
 auto_button.disabled=result!=""
 UI.touch_text(auto_button,"Auto repair: ON" if auto_return else "Auto repair: OFF",17)
 UI.touch_text(order_toggle,["Orders","Orders\nHold","Orders\nFall back"][command],14)
 auto_button.add_theme_font_size_override("font_size",13)

func toggle_auto_return():
 if result!="":
  refresh_orders()
  return
 auto_return=not auto_return
 refresh_orders()
 harbor_notice="Critical ships will return for repairs" if auto_return else "Automatic return disabled"
 harbor_notice_time=2.0

func should_return(u: Dictionary) -> bool:
 return u.side==1 and DATA[u.kind].lane==0 and u.kind!=TRANSPORT and not u.fixed and (command==FALL_BACK or u.returning)

func maintain_fleet(dt: float):
 var files: Array=[[],[],[],[],[],[],[],[]]
 for u in units:
  if u.hp<=0 or DATA[u.kind].lane!=0 or u.kind==TRANSPORT or u.fixed: continue
  NAV.recover(u,dt)
  u.path_cap=INF
  if u.side==1 and not u.boss:
   if not auto_return: u.returning=false
   elif not u.returning and NAV.ratio(u)<=NAV.WITHDRAW_AT:
    u.returning=true
    radio("repair")
   if command==FALL_BACK or u.returning:
    if u.x<=DOCK_RADIUS and u.quiet>1.55:
     NAV.fix_hull(u,dt,u.max_hp*(.035+lv[3]*.008),.34)
   if u.returning and NAV.ratio(u)>=NAV.REJOIN_AT and u.condition<.25:
    u.returning=false
    if not u.recovered:
     repaired_ships+=1
     u.recovered=true
  var group: int=0 if u.side==1 else 4
  var reversing: bool=should_return(u)
  var channel: int=3 if reversing else u.file
  var heading: int=-1 if reversing else u.side
  u.motion_dir=heading
  var row: float=float(u.file-1)*10.0 if not reversing else 19.0
  u.y=move_toward(u.y,SEA+row,dt*26.0)
  files[group+channel].append(u)
 for index in range(files.size()):
  var file: Array=files[index]
  file.sort_custom(func(a,b):
   if is_equal_approx(a.x,b.x): return a.serial<b.serial
   return a.x*a.motion_dir>b.x*b.motion_dir)
  for i in range(1,file.size()):
   var ahead: Dictionary=file[i-1]
   var behind: Dictionary=file[i]
   behind.path_cap=ahead.x*behind.motion_dir-clampf((hull_width(ahead)+hull_width(behind))*.23,29.0,76.0)

func surface_step(u: Dictionary,dt: float,goal: float,go: bool):
 var dir: float=float(u.motion_dir)
 var pace: float=DATA[u.kind].speed*(.70 if u.boss else 1.0)*(0.85 if weather==3 else 1.0)
 if go:
  NAV.step(u,dt,pace,dir,goal,u.path_cap)
 else:
  NAV.step(u,dt,0.0,dir,u.x)

func retreat_surface(u: Dictionary,dt: float) -> bool:
 if not should_return(u): return false
 var rally: float=RALLY_X-58.0 if u.kind==SUPPORT_KIND else RALLY_X
 surface_step(u,dt,minf(rally,u.x),true)
 return true

func upgrade(i: int):
 if training and (i!=0 or training_step!=1): return
 if not active() or lv[i]>=5 or (not hacked_mode and cash<up_cost(i)): return
 if not hacked_mode: cash -= up_cost(i)
 lv[i]+=1
 if i==5: home_hp+=600.0
 harbor_notice = "%s expanded to level %d" % [UPGRADE_NAMES[i],lv[i]]
 harbor_notice_time = 2.4
 if training: set_training_step(2)

func buy_turret():
 if not active() or turrets>=1+lv[5] or (not hacked_mode and cash<turret_cost()): return
 if not hacked_mode: cash-=turret_cost()
 turrets+=1
 harbor_notice = "New harbor battery is online"
 harbor_notice_time = 2.4

func toggle_artillery():
 artillery_on = not artillery_on
func change_angle(amount: float):
 artillery_angle=clampf(artillery_angle+amount,10.0,70.0)
func show_fleet_guide():
 aim_drawer.hide()
 more_cover.hide()
 order_cover.hide()
 guide_was_paused=paused
 paused=true
 guide_cover.show()

func request_menu():
 menu_requested.emit()

func use_skill():
 if not active() or skill_cd>0.0: return
 skill_cd=0.0 if hacked_mode else 45.0
 play_sound("skill")
 radio("skill",true)
 match commander%4:
  0: skill_timer=12.0
  1: cash=minf(capacity(),cash+350.0+stage*12.0)
  2:
   home_hp=minf(max_home(),home_hp+max_home()*0.25)
   for u in units:
    if u.side==1 and DATA[u.kind].lane==0 and u.hp>0.0 and u.kind!=TRANSPORT:
     NAV.fix_hull(u,1.0,u.max_hp*.06,.24)
  3: skill_timer=15.0

func toggle_pause():
 paused = not paused
func toggle_speed():
 speed = 2.0 if speed==1.0 else 1.0
func set_camera(v: float):
 camera_x=0.0 if training else v
func jump_home():
 scroll_slider.value=0
func jump_enemy():
 scroll_slider.value=FIELD-W
func next_stage():
 if result=="Victory" and not hacked_mode:
  menu_requested.emit()
 else:
  restart(false)

func restart(_unused: bool):
 training_step=0
 training_last_style=-1
 order_cover.hide()
 more_cover.hide()
 harbor_defenses=false
 fleet_press=false
 scroll_fleet(0.0)
 set_dock(false)
 debrief.hide()
 result_cover.hide()
 aim_drawer.hide()
 guide_cover.hide()
 pointer_scrolling=false
 radio_card.hide()
 radio_cool=0.0
 radio_time=0.0
 battle_ships=0
 battle_sinks=0
 repaired_ships=0
 flagship_phase=0
 sinking.clear()
 fog_timer=0.0
 last_cues.clear()
 if is_instance_valid(voice): voice.stop()
 formation_serial=[0,0]
 next_unit_id=0
 warn_base=false
 warn_air=false
 air_seen_at=-99.0
 units.clear()
 wrecks.clear()
 flights.clear()
 wave_number=1
 command=ADVANCE
 convoy_arrived=0
 convoy_lost=0
 repair_work=0.0
 repair_blocked=false
 last_ping=-10.0
 hud_timer=0.0
 squadron.clear()
 squadron_number=0
 harbor_progress=[0,0,0,0,0,0]
 turret_progress=0.0
 harbor_notice=""
 harbor_notice_time=0.0
 show_fleet_notice("")
 projectiles.clear()
 muzzle_glows.clear()
 sonar_timer=0.0
 effects.clear()
 orders.clear()
 lv=[0,0,0,0,0,0]
 cash=minf(capacity(),620.0 if training else 350.0+stage*8.0+research[5]*50.0+(125.0 if difficulty==0 and stage<=10 and not hacked_mode else 0.0))
 skill_cd=0.0
 skill_timer=0.0
 home_hp=max_home()*(0.56 if mission==OBJ.REPAIR else 1.0)
 enemy_hp=max_enemy()
 if mission==OBJ.NIGHT: weather=1
 atmosphere.reset(SEA,weather,stage,low_power)
 shot_art.reset(SEA,low_power)
 if mission==OBJ.CONVOY:
  for i in range(OBJ.CONVOY_TOTAL):
   spawn(TRANSPORT,1)
   units[-1].x=195.0-i*65.0
   units[-1].last_x=units[-1].x
 elapsed=0
 enemy_timer=7.5 if difficulty==0 and stage<=10 and not hacked_mode else 4.0
 boss_state=0
 turrets=0
 defense_counts=[0,0,0,0,0]
 defense_cool=[0.0,0.0,0.0,0.0,0.0]
 turret_timer=0
 artillery_on=true
 artillery_angle=35
 result=""
 paused=false
 speed=1.0
 jump_home()
 if fleet_drill: seed_fleet_drill()
 if projectile_drill: seed_projectile_drill()
 if boss_drill or classic_drill:
  damage_base(1,enemy_hp)
  var flag: Dictionary=units.front()
  flag.x=1115.0
  flag.last_x=1115.0
  if classic_drill and boss_kind==SUB_FORTRESS: flag.depth=.88
  for u in units:
   if not u.boss:
    u.x=1280.0
    u.last_x=1280.0
 start_ambience()
 update_hud()
 if not training: radio("repair" if fleet_drill else "launch",true)
 if training: training_copy()

func seed_fleet_drill():
 # Starts with a crippled flagship substitute, an escort, and a tender.
 for entry in [[4,570.0],[12,405.0],[2,655.0],[10,727.0]]:
  spawn(entry[0],1)
  units[-1].x=entry[1]
  units[-1].last_x=entry[1]
  if entry[0]==4:
   units[-1].hp=units[-1].max_hp*.23
   units[-1].condition=.58
   units[-1].quiet=1.0
 harbor_notice="Watch the damaged battleship return to the tender."
 harbor_notice_time=7.0
 enemy_timer=13.0

func seed_projectile_drill():
 for entry in [[2,1,480.0],[6,-1,675.0],[MONITOR,-1,870.0],[TORPEDO_BOMBER,1,748.0],[LEVEL_BOMBER,1,698.0]]:
  spawn(entry[0],entry[1])
  var u: Dictionary=units.back()
  u.x=entry[2]
  u.last_x=entry[2]
  if u.kind==6:
   u.depth=.87
   u.age=2.0
 harbor_notice="Watch the destroyer reveal the sub. Follow the bubbles."
 harbor_notice_time=8.0
 enemy_timer=16.0

func save_progress():
 var cfg=ConfigFile.new()
 cfg.set_value("campaign","unlocked",unlocked)
 cfg.save("user://campaign.cfg")
func load_save():
 var cfg=ConfigFile.new()
 if cfg.load("user://campaign.cfg")==OK:
  unlocked=clampi(int(cfg.get_value("campaign","unlocked",1)),1,MAX_STAGE)
 stage=unlocked

func refit_level(i: int) -> int:
 return int(ship_levels[i]) if i>=0 and i<ship_levels.size() else 0

func spawn(i: int, side: int, boss: bool=false):
 next_unit_id+=1
 if side==1 and i!=TRANSPORT: battle_ships+=1
 var d: Dictionary=DATA[i]
 var scale_hp: float=(1.0+0.025*(stage-1)) if side==1 else (1.0+0.045*(stage-1))*[0.85,1.0,1.25][difficulty]
 if boss:
  scale_hp*=5.5+float(stage)/15.0
  if classic_index>=0: scale_hp*=CLASSIC.BOSSES[classic_index].hp
 if side==1: scale_hp*=1.0+refit_level(i)*0.08+research[1]*0.06
 var hp: float=d.hp*scale_hp
 var member: int=0 if side==1 else 1
 var serial: int=formation_serial[member]
 if d.lane==0 and i!=TRANSPORT: formation_serial[member]+=1
 var row: int=serial%3
 var y: float=SEA+float(row-1)*10.0 if d.lane==0 else (SEA+43.0+(i%2)*18.0 if d.lane==1 else 195.0+(i%2)*35.0)
 if i==TRANSPORT: y=SEA+17.0
 var visual_y: float=surface_anchor(i,side,boss,155.0 if side==1 else FIELD-155.0,0.0) if d.lane==0 else y
 units.append({"kind":i,"side":side,"x":155.0 if side==1 else FIELD-155.0,"y":y,"hp":hp,"max_hp":hp,"cool":0.5,"boss":boss,"age":0.0,"aim":0.0,"depth":0.0,"sortie_cd":0.0,"detected":false,"visual_y":visual_y,"run":0,"turn_x":0.0,"run_age":0.0,"wake":0.0,"last_x":155.0 if side==1 else FIELD-155.0,"velocity":0.0,"heading":side,"motion_dir":side,"file":row,"serial":serial,"path_cap":INF,"returning":false,"condition":0.0,"quiet":99.0,"recovered":false,"visual_contact":weather!=2 or side==1,"fixed":false,"uid":next_unit_id,"service_at":-1.0,"next_smoke":0.0})

func is_submerged(u: Dictionary) -> bool:
 return DATA[u.kind].lane==1 and u.depth>=0.42

func contact_visible(u: Dictionary) -> bool:
 if u.side==1: return true
 if is_submerged(u): return u.get("detected",false)
 return weather!=2 or u.get("visual_contact",false)

func update_fog():
 if weather!=2: return
 for u in units:
  if u.side!=-1 or u.hp<=0.0: continue
  var limit: float=460.0 if DATA[u.kind].lane==2 else 350.0
  u.visual_contact=u.x<limit
  if u.visual_contact: continue
  for scout in units:
   if scout.side==1 and scout.hp>0.0 and (not is_submerged(scout) or scout.detected):
    if absf(scout.x-u.x)<=limit:
     u.visual_contact=true
     break

func update_contacts():
 var ping=false
 for sub in units:
  if DATA[sub.kind].lane!=1: continue
  var previous: bool=sub.detected
  sub.detected=false
  if not is_submerged(sub) or sub.hp<=0: continue
  for scout in units:
   if scout.side==sub.side or scout.hp<=0 or not SONAR_REACH.has(scout.kind): continue
   var reach: float=SONAR_REACH[scout.kind]*(0.78 if sub.kind==7 else 1.0)
   if absf(scout.x-sub.x)<=reach:
    sub.detected=true
    if not previous and sub.side==-1: ping=true
    break
 if ping and elapsed-last_ping>1.25:
  play_sound("ping",1.0,-2.0)
  radio("sonar")
  last_ping=elapsed

func nearest_target(u: Dictionary, mask: int, reach: float) -> Dictionary:
 var best: Dictionary={}
 var dist=INF
 var hunter: int=int(u.get("kind",-1))
 for v in units:
  if v.side==u.side or v.hp<=0: continue
  if (mask & (1 << int(DATA[v.kind].lane)))==0: continue
  if is_submerged(v) and not v.detected: continue
  if weather==2 and u.side==1 and not contact_visible(v): continue
  var dd: float=absf(v.x-u.x)
  if dd>=reach or (weather==2 and not is_submerged(v) and dd>365.0): continue
  if (is_bomber(v.kind) or v.kind==AIRSHIP) and hunter in [9,13,AA_BOAT]: dd*=0.63
  if dd<dist:
   best=v
   dist=dd
 return best

func fire(a: Vector2,b: Vector2,side: int,damage: float,target: Dictionary,arc: float,kind: int,delay: float=0.0,blast: float=0.0,pattern: Dictionary={}):
 if projectiles.size()>=MAX_PROJECTILES: return
 var flight=clampf(a.distance_to(b)/SHOT_SPEED[kind],0.09,1.6)
 projectiles.append({"a":a,"b":b,"side":side,"damage":damage,"target":target,"arc":arc,"time":-delay,"flight":flight,"kind":kind,"blast":blast,"pattern":pattern,"offset":Vector2.ZERO if target.is_empty() else b-Vector2(target.x,target.visual_y-8)})

func projectile_endpoint(p: Dictionary, blend: float) -> Vector2:
 var t: Dictionary=p.target
 if t.is_empty() or t.hp<=0 or (is_submerged(t) and not t.detected): return p.b
 var aim: Vector2=Vector2(t.x,t.visual_y-8)+p.offset
 if p.kind in [FX_TORPEDO,FX_AIR_TORP]: aim.y=maxf(SEA+4,aim.y)
 return p.b.lerp(aim,blend)

func fire_burst(a: Vector2,b: Vector2,side: int,damage: float,target: Dictionary,arc: float,kind: int,count: int):
 var shots: int=mini(count,MAX_PROJECTILES-projectiles.size())
 if shots<=0: return
 for i in range(shots):
  var offset: float=(float(i)-(shots-1)*0.5)*(2.0 if kind==FX_MACHINE_GUN else 5.0)
  var stagger: float=0.038 if kind==FX_MACHINE_GUN else 0.075
  fire(a,b+Vector2(0,offset),side,damage/shots,target,arc+(0.0 if kind==FX_MACHINE_GUN else absf(offset)),kind,float(i)*stagger)

func projectile_style(attacker: int, target_lane: int) -> int:
 if target_lane==2 and attacker in [1,3,9,13,AA_BOAT,ATTACK_HELI,AIRSHIP,FORTRESS]: return FX_FLAK
 if target_lane==1 and attacker in [1,2,8,10,FORTRESS]: return FX_DEPTH
 if attacker in [6,7,11,SUB_FORTRESS]: return FX_TORPEDO
 if attacker in [0,9,10,AA_BOAT,HOVERCRAFT,ATTACK_HELI]: return FX_MACHINE_GUN
 if attacker in [8,13]: return FX_TRACER
 return FX_SHELL

func projectile_burst_size(attacker: int, style: int) -> int:
 if style==FX_MACHINE_GUN: return 6
 if style==FX_TRACER or style==FX_FLAK: return 3
 if attacker in [3,4,7,11]: return 2
 return 1

func add_impact(p: Vector2, kind: int, size: float, duration: float):
 if effects.size()<MAX_DRAW_IMPACTS:
  effects.append({"p":p,"life":duration,"max":duration,"size":size,"kind":kind})
 if p.x<camera_x-250.0 or p.x>camera_x+W+250.0: return
 if kind==FX_SPLASH:
  atmosphere.waterburst(p.x,clampf(size/15.0,.55,2.15))
 elif kind in [FX_DECK_BLAST,FX_SHELL,FX_BOMB,FX_ROCKET]:
  var scale: float=clampf(size/21.0,.52,2.0)
  atmosphere.plume(Vector2(p.x,minf(p.y,SEA-4.0)),scale,0.0,true,3 if kind==FX_DECK_BLAST and not low_power else 1)

func damage_base(side: int, amount: float):
 if training: return
 if (survival or mission!=OBJ.SIEGE) and side==1: return
 if side==1:
  var threshold=max_enemy()*0.2
  if boss_state==0 and enemy_hp-amount<=threshold:
   enemy_hp=threshold
   boss_state=1
   spawn(boss_kind,-1,true)
   flagship_phase=1
   spawn_boss_guards(0)
   radio("flag",true)
  elif boss_state==1:
   enemy_hp=maxf(threshold,enemy_hp-amount)
  else: enemy_hp-=amount
 elif not hacked_mode: home_hp-=amount

func spawn_boss_guards(wave: int,nearby: float=INF):
 if encounter==ENCOUNTER.STOCK and classic_index<0: return
 var positions: int=0
 var group: Array
 if classic_index>=0:
  var record: Dictionary=CLASSIC.BOSSES[classic_index]
  group=record.escorts if wave==0 else [record.escorts.back()]
 else: group=ENCOUNTER.GUARDS[encounter][wave]
 for kind in group:
  if units.size()>=MAX_UNITS: break
  spawn(kind,-1)
  if is_finite(nearby): units[-1].x=clampf(nearby+95.0+positions*53,150.0,FIELD-118.0)
  else: units[-1].x-=positions*38
  units[-1].last_x=units[-1].x
  positions+=1

func advance_flagship(t: Dictionary):
 if flagship_phase!=1 or (encounter==ENCOUNTER.STOCK and classic_index<0) or t.hp<=0 or t.hp/t.max_hp>.50: return
 flagship_phase=2
 spawn_boss_guards(1,t.x)
 harbor_notice=(boss_name+" calls in a second escort.") if classic_index>=0 else ["","Breakwater sheds its armor; escorts inbound.","Stormglass launches the second air wave.","Soundless has submerged. Bring up sonar."][encounter]
 harbor_notice_time=4.5
 if encounter==ENCOUNTER.STORMGLASS: radio("air",true)
 elif encounter==ENCOUNTER.SOUNDLESS: radio("sonar",true)
 else: radio("flag",true)

func tick_sinking(dt: float):
 if sinking.is_empty(): return
 var before: float=sinking.age
 sinking.age+=dt
 var x: float=sinking.x
 var y: float=sinking.y
 for moment in [.24,.65,1.14,1.72]:
  if before<moment and sinking.age>=moment:
   add_impact(Vector2(x+(moment-.8)*33,y-13+moment*4),FX_DECK_BLAST if moment<1.1 else FX_SPLASH,28+moment*12,1.1)
 if sinking.age>=2.8: sinking.clear()

func game_counter(attacker: int, target: int) -> float:
 # Deliberately abstract arcade counters, not real-world platform behavior.
 if target<0: return .64 if attacker==AA_BOAT else 1.0
 var lane: int=DATA[target].lane
 if attacker==AA_BOAT: return 1.31 if lane==2 else .64
 if lane==1 and attacker in [2,8,10]: return 1.45
 if lane==2 and attacker in [3,9,13]: return 1.4
 if target==MONITOR and is_bomber(attacker): return 1.22
 if target in [3,4,5,13,MONITOR] and attacker==11: return 1.55
 if target in [3,4,5,13,MONITOR] and attacker in [6,7]: return 1.28
 if target in [3,4,5] and attacker==0: return 0.55
 return 1.0

func form_enemy_squadron() -> void:
 squadron_number += 1
 var pattern: Array = SQUADRONS[(squadron_number-1+int((stage-1)/10)) % SQUADRONS.size()]
 if mission==OBJ.NIGHT:
  var raids: Array=[[9,13,14],[2,6,0],[14,9,15],[13,3,14]]
  pattern=raids[(squadron_number-1)%raids.size()]
 elif mission==OBJ.CONVOY:
  var raiders: Array=[[0,10],[0,11,0],[0,10,11]]
  pattern=raiders[(squadron_number-1)%raiders.size()]
 for kind in pattern:
  if stage>=UNLOCK[kind] and (kind<2 or elapsed>=UNLOCK[kind]*9):
   squadron.append(kind)
 if squadron.is_empty(): squadron.append(0)
 if boss_state==1 and squadron.size()<4:
  squadron.append(1 if stage>=2 else 0)

func tender_tick(tender: Dictionary, dt: float) -> void:
 # Repairs one nearby, damaged surface ship. Tenders cannot repair each other.
 var patient: Dictionary={}
 var front: Dictionary={}
 for ally in units:
  if ally.side!=tender.side or ally.hp<=0 or ally.kind==SUPPORT_KIND or DATA[ally.kind].lane!=0: continue
  var gap: float = (ally.x-tender.x)*float(tender.side)
  if gap>=0.0 and (front.is_empty() or absf(ally.x-tender.x)<absf(front.x-tender.x)): front=ally
  if absf(gap)<=145.0 and ally.service_at!=elapsed and (ally.hp<ally.max_hp or ally.condition>.10) and (patient.is_empty() or NAV.ratio(ally)<NAV.ratio(patient)): patient=ally
 if not patient.is_empty():
  patient.service_at=elapsed
  NAV.fix_hull(patient,dt,19.0+refit_level(SUPPORT_KIND)*2.0 if tender.side==1 else 19.0,.40)
  tender.repair_target=Vector2(patient.x,patient.y-10)
 else:
  tender.repair_target=null
 if retreat_surface(tender,dt): return
 if tender.side==1 and command==HOLD:
  surface_step(tender,dt,tender.x,false)
  return
 var hold: float=260.0 if tender.side==1 else FIELD-260.0
 if not front.is_empty():
  hold=float(front.x)-87.0*tender.side
 surface_step(tender,dt,hold,(hold-tender.x)*tender.side>4.0)

func is_bomber(kind: int) -> bool:
 return kind in [LEVEL_BOMBER,DIVE_BOMBER,TORPEDO_BOMBER]

func strike_power(u: Dictionary) -> float:
 var bonus: float=1.0+(wave_number-1)*0.05
 if u.side==1:
  bonus=1.0+0.012*(stage-1)+officer_bonus+research[0]*0.05+research[3]*0.05+refit_level(u.kind)*0.05
  if commander%4==0 and skill_timer>0.0: bonus*=1.6
 return DATA[u.kind].dmg*bonus

func bomber_tick(u: Dictionary,dt: float):
 # Side-view arcade sortie: approach, drop, pull through, and rearm.
 var d: Dictionary=DATA[u.kind]
 var side: int=u.side
 var dive: bool=u.kind==DIVE_BOMBER
 var edge: float=FIELD-35.0 if side==1 else 35.0
 var can_hit_base: bool=side==-1 or (not survival and mission==OBJ.SIEGE and boss_state!=1)
 u.run_age+=dt
 if u.run==2:
  var retreat: float=clampf(u.turn_x-side*(280.0 if dive else 320.0),138.0,FIELD-138.0)
  u.x=move_toward(u.x,retreat,d.speed*dt*1.10)
  if is_equal_approx(u.x,retreat) and u.run_age>=d.rate:
   u.run=0
   u.run_age=0.0
  return
 if u.run==1:
  u.x=move_toward(u.x,u.turn_x,d.speed*dt)
  if is_equal_approx(u.x,u.turn_x):
   u.run=2
   u.run_age=0.0
  return
 var target: Dictionary=nearest_target(u,3 if u.kind==TORPEDO_BOMBER else 1,d.range)
 var base_x: float=FIELD-90.0 if side==1 else 90.0
 var goal: float=float(target.x) if not target.is_empty() else base_x
 var has_pass: bool=not target.is_empty() or (can_hit_base and absf(goal-u.x)<=d.range)
 var gap: float=(goal-u.x)*side
 if has_pass and (not dive or gap<47.0):
  if u.kind==TORPEDO_BOMBER:
   var end: Vector2=Vector2(goal,SEA+6 if target.is_empty() else maxf(SEA+6,target.visual_y-8))
   fire(Vector2(u.x,u.visual_y-5),end,side,strike_power(u),target,0,FX_AIR_TORP)
  else:
   var payload: int=1 if dive else 3
   var power: float=strike_power(u)/payload
   var pattern: Dictionary={"cap":power if dive else power*payload*.66,"hits":{},"single":dive}
   for i in range(payload):
    var x: float=clampf(goal+side*(float(i)-(payload-1)*0.5)*38.0,35.0,FIELD-35.0)
    fire(Vector2(u.x+side*i*9,u.visual_y-6),Vector2(x,SEA-5),side,power,{},-8.0,FX_BOMB,i*0.105,31.0 if dive else 46.0,pattern)
  u.turn_x=clampf(u.x+side*(125.0 if dive else 165.0),35.0,FIELD-35.0)
  u.run=1
  u.run_age=0.0
  play_effect("drop",u.x,1)
 elif has_pass or can_hit_base:
  u.x=move_toward(u.x,edge,d.speed*dt)
 else:
  # Stay on station when the flagship blocks the harbor or in survival.
  var hold: float=clampf(base_x-side*145.0,100.0,FIELD-100.0)
  u.x=move_toward(u.x,hold,d.speed*dt)

func hit_unit(t: Dictionary, damage: float, style: int):
 var armor: float=0.18 if t.kind in [3,4,5,MONITOR] and style in [FX_SHELL,FX_TRACER,FX_FLAK,FX_MACHINE_GUN] else 0.0
 if t.boss and encounter==ENCOUNTER.BREAKWATER and flagship_phase==1: armor+=.20
 var applied: float=damage*(1.0-armor)
 t.hp-=applied
 if DATA[t.kind].lane==0 and t.kind!=TRANSPORT:
  NAV.record_damage(t,applied)
 if t.hp>0:
  if t.boss: advance_flagship(t)
  return
 if DATA[t.kind].lane==0 and contact_visible(t) and t.x>=camera_x-200.0 and t.x<=camera_x+W+200.0:
  var scale: float=clampf(hull_width(t)/88.0,.85,2.15)
  atmosphere.fragments(Vector2(t.x,t.visual_y-13.0),scale,17 if t.boss else 8)
  atmosphere.waterburst(t.x,scale)
 if t.boss:
  sinking={"kind":t.kind,"x":t.x,"y":t.visual_y,"age":0.0}
  play_effect("sink",t.x,3)
 elif contact_visible(t):
  wrecks.append({"kind":t.kind,"side":t.side,"x":t.x,"y":t.visual_y,"life":1.5})
  play_effect("impact",t.x,2)
 if t.kind==TRANSPORT: convoy_lost+=1
 if t.side==1 and t.kind==FORTRESS: defense_counts[3]=0
 if t.side==1 and t.kind==SUB_FORTRESS: defense_counts[4]=0
 if t.side==-1:
  battle_sinks+=1
  cash=minf(capacity(),cash+DATA[t.kind].cost*(0.15+0.12*lv[1]))
 if t.boss: boss_state=2
 add_impact(Vector2(t.x,t.y-12),FX_DECK_BLAST,26.0 if not t.boss else 58.0,0.95 if not t.boss else 1.25)

func resolve_bomb(p: Dictionary):
 # Bombs are committed to a patch of water. Ships can move clear before impact.
 var hit: bool=false
 var impacted: Array[Dictionary]=[]
 var pattern: Dictionary=p.get("pattern",{})
 for u in units:
  if u.side==p.side or u.hp<=0 or DATA[u.kind].lane!=0: continue
  var distance: float=maxf(0.0,absf(u.x-p.b.x)-hull_width(u)*.16)
  if distance>=p.blast: continue
  impacted.append({"distance":distance,"center":absf(u.x-p.b.x),"unit":u})
 impacted.sort_custom(func(one,two):return one.center<two.center)
 var max_hits: int=1 if pattern.get("single",false) else 4
 for rank in range(mini(impacted.size(),max_hits)):
  var overlap: Dictionary=impacted[rank]
  var u: Dictionary=overlap.unit
  var falloff: float=1.0-.68*overlap.distance/p.blast
  var heavy: float=1.22 if u.kind==MONITOR else 1.0
  var damage: float=p.damage*falloff*heavy*[1.0,.48,.26,.12][rank]
  if not pattern.is_empty():
   var taken: float=float(pattern.hits.get(u.uid,0.0))
   damage=minf(damage,maxf(0.0,pattern.cap*heavy-taken))
   pattern.hits[u.uid]=taken+damage
  if damage>0.0:
   hit_unit(u,damage,FX_BOMB)
   hit=true
 var base_x: float=FIELD-90.0 if p.side==1 else 90.0
 if absf(p.b.x-base_x)<65.0 and (p.side==-1 or (not survival and mission==OBJ.SIEGE and boss_state!=1)):
  damage_base(p.side,p.damage*0.82)
  hit=true
 add_impact(p.b,FX_DECK_BLAST if hit else FX_SPLASH,19.0 if hit else 15.0,0.64 if hit else 0.72)
 if not hit and shot_in_view(p.b.x): shot_art.missed_bomb(p.b.x,p.side)
 play_effect("impact" if hit else "splash",p.b.x,2 if hit else 1)

func shot_in_view(x: float) -> bool:
 return x>=camera_x-170.0 and x<=camera_x+W+170.0

func shot_entry(p: Dictionary) -> Vector2:
 # The splash is tied to the fixed opening path, not the ship being tracked.
 if p.kind==FX_DEPTH: return SHOT_ART.dive_entry(p.a,p.b,SEA)
 return Vector2(lerpf(p.a.x,p.b.x,.24),SEA+1.8)

func tick_shot_entry(p: Dictionary,before: float):
 if p.kind not in [FX_DEPTH,FX_AIR_TORP]: return
 var threshold: float=(SHOT_ART.DROP_ENTRY if p.kind==FX_DEPTH else SHOT_ART.AIR_ENTRY)*p.flight
 if not SHOT_ART.splash_crossed(before,p.time,threshold): return
 var entry: Vector2=shot_entry(p)
 if shot_in_view(entry.x):
  atmosphere.waterburst(entry.x,.60 if p.kind==FX_DEPTH else .76)
  cue_at("splash",entry.x)

func cue_at(key: String,x: float):
 play_effect(key,x,2 if key=="impact" else 1)

func tick_objective(dt: float) -> String:
 if training:
  if training_step>=3 and not units.any(func(u):return u.side==-1 and u.hp>0.0): return "Victory"
  return ""
 if home_hp<=0.0: return "Defeat"
 match mission:
  OBJ.CONVOY:
   if convoy_arrived>=OBJ.CONVOY_GOAL: return "Victory"
   if convoy_lost>OBJ.CONVOY_TOTAL-OBJ.CONVOY_GOAL: return "Defeat"
  OBJ.NIGHT:
   if elapsed>=OBJ.NIGHT_TIME: return "Victory"
  OBJ.REPAIR:
   repair_blocked=false
   for u in units:
    if u.hp>0.0 and u.side==-1 and DATA[u.kind].lane!=2 and u.x<=OBJ.REPAIR_LINE:
     repair_blocked=true
     break
   if not repair_blocked:
    repair_work=minf(OBJ.REPAIR_TIME,repair_work+dt)
    home_hp=minf(max_home(),home_hp+max_home()*0.008*dt)
   if repair_work>=OBJ.REPAIR_TIME: return "Victory"
  _:
   if enemy_hp<=0.0 and boss_state==2: return "Victory"
 return ""

func _process(delta: float):
 tick_radio(delta)
 fleet_notice_time=maxf(0.0,fleet_notice_time-delta)
 var visual_dt: float=minf(delta,.05)*(1.0 if result!="" else speed) if not paused else 0.0
 if visual_dt>0.0:
  var steps: int=ceili(visual_dt/.033)
  for i in range(steps): atmosphere.step(visual_dt/steps)
  shot_art.step(visual_dt)
 tick_sinking(visual_dt)
 update_audio(delta)
 if result!="":
  for e in effects: e.life-=delta
  effects=effects.filter(func(e):return e.life>0.0)
 if active():
  var dt=minf(delta,0.05)*speed
  elapsed+=dt
  HARBOR.advance(harbor_progress,lv,dt)
  turret_progress=move_toward(turret_progress,float(turrets),dt*2.2)
  harbor_notice_time=maxf(0.0,harbor_notice_time-dt)
  if survival:
   wave_number=1+floori(elapsed/30.0)
   if wave_number>1 and int(elapsed)%30==0 and units.size()<100 and enemy_timer>1.0: enemy_timer=0.5
  skill_cd=maxf(0.0,skill_cd-dt)
  skill_timer=maxf(0.0,skill_timer-dt)
  cash=minf(capacity(),cash+dt*(19.0+stage*0.55+lv[0]*9.0+research[5]*2.0))
  home_hp=minf(max_home(),home_hp+dt*lv[3]*3.0)
  if not orders.is_empty() and units.size()<MAX_UNITS:
   orders[0].left-=dt*shipyard_rate()
   if orders[0].left<=0:
    spawn(orders[0].kind,1)
    orders.pop_front()
  enemy_timer-=dt
  if not training and enemy_timer<=0 and units.size()<MAX_UNITS:
   if squadron.is_empty(): form_enemy_squadron()
   var next_kind: int = squadron.pop_front()
   if not enemy_bias.is_empty() and squadron_number%3==0 and squadron.is_empty():
    var favored: int = enemy_bias[squadron_number % enemy_bias.size()]
    if stage>=UNLOCK[favored] and elapsed>=UNLOCK[favored]*9: next_kind=favored
   spawn(next_kind,-1)
   if mission==OBJ.CONVOY:
    units[-1].x=1970.0+squadron.size()*45
    units[-1].last_x=units[-1].x
   elif mission==OBJ.NIGHT or mission==OBJ.REPAIR:
    units[-1].x=1720.0+squadron.size()*90
    units[-1].last_x=units[-1].x
   var break_time=maxf(3.4,7.8-stage*0.045-(wave_number-1)*0.2)
   enemy_timer=(break_time if squadron.is_empty() else 1.15)*[1.25,1.0,0.8][difficulty]*(0.77 if mission==OBJ.NIGHT else 1.0)
  maintain_fleet(dt)
  for u in units:
   var actual_speed: float=absf(u.x-u.last_x)/maxf(dt,0.001)
   u.wake=lerpf(u.wake,clampf(actual_speed/67.0,0.0,1.25),minf(1.0,dt*6.0))
   u.last_x=u.x
   u.age+=dt
   if DATA[u.kind].lane==1:
    u.depth=clampf(0.5+sin(u.age*0.64)*0.48,0.0,1.0)
    if u.kind==SUB_FORTRESS: u.depth=.88
    if u.boss and (encounter==ENCOUNTER.SOUNDLESS or (classic_index>=0 and u.kind==7)):
     u.depth=minf(u.depth,.36) if flagship_phase==1 else maxf(u.depth,.54)
    u.y=SEA+15+u.depth*57.0
   elif is_bomber(u.kind):
    var cruising_y: float=187.0 if u.kind==TORPEDO_BOMBER else (143.0 if u.kind==LEVEL_BOMBER else 151.0)
    var target_y: float=cruising_y+sin(u.age*1.85)*6.0
    if u.kind==DIVE_BOMBER and (u.run==1 or (u.run==0 and not nearest_target(u,1,136.0).is_empty())):
     target_y+=78.0
    u.y=move_toward(u.y,target_y,dt*127.0)
   elif DATA[u.kind].lane==2:
    u.y=195.0+sin(u.age*1.7)*18.0+(u.kind%2)*35.0
   if DATA[u.kind].lane==0: u.visual_y=surface_anchor(u.kind,u.side,u.boss,u.x,elapsed)
   else: u.visual_y=u.y+sin(u.age*2.0)*1.5
   if DATA[u.kind].lane==0 and u.hp>0.0 and u.x>=camera_x-165.0 and u.x<=camera_x+W+165.0 and elapsed>=u.next_smoke:
    var severity: float=maxf(1.0-u.hp/u.max_hp,u.condition)
    if severity>=.47 and contact_visible(u):
     var width: float=hull_width(u)
     var hot: bool=severity>.76
     var drift: float=u.velocity
     atmosphere.plume(Vector2(u.x-float(u.heading)*width*.16,u.visual_y-width*.26),clampf(width/120.0,.67,1.43),drift,hot)
     u.next_smoke=elapsed+lerpf(.48,.20,severity)*(1.8 if low_power else 1.0)
  fog_timer-=dt
  if fog_timer<=0.0:
   update_fog()
   fog_timer=.20
  sonar_timer-=dt
  if sonar_timer<=0.0:
   sonar_timer=SONAR_TICK
   update_contacts()
  var engine_distance: float=INF
  var engine_x: float=INF
  for u in units:
   if u.hp<=0: continue
   if u.kind==TRANSPORT:
    u.x=move_toward(u.x,OBJ.CONVOY_EXIT,DATA[TRANSPORT].speed*dt)
    if u.x>=OBJ.CONVOY_EXIT:
     convoy_arrived+=1
     u.hp=0.0
     play_sound("ping",1.38,-2.0)
    continue
   var d: Dictionary=DATA[u.kind]
   if u.kind==SUPPORT_KIND:
    tender_tick(u,dt)
    continue
   if is_bomber(u.kind):
    var gap: float=absf(u.x-camera_x-W*.5)
    if gap<engine_distance and u.age>.15:
     engine_distance=gap
     engine_x=u.x
    bomber_tick(u,dt)
    continue
   if retreat_surface(u,dt): continue
   u.cool=maxf(0,u.cool-dt*(NAV.action_rate(u) if d.lane==0 else 1.0))
   var reach: float=d.range*(1.2 if u.boss else 1.0)*(1.0+research[2]*0.05 if u.side==1 and (int(d.mask) & 2)!=0 else 1.0)
   var target=nearest_target(u,d.mask,reach)
   var bx: float=FIELD-90 if u.side==1 else 90.0
   var bd: float=absf(bx-u.x)
   var can_base: bool=bd<=reach and (u.side==-1 or (mission==OBJ.SIEGE and boss_state!=1 and not survival))
   if not target.is_empty() or can_base:
    if d.lane==0 and not u.fixed: surface_step(u,dt,u.x,false)
    if u.cool<=0:
     var dest=Vector2(bx,SEA-10) if target.is_empty() else Vector2(target.x,target.visual_y-8)
     var target_lane: int=0 if target.is_empty() else DATA[target.kind].lane
     var style: int=projectile_style(u.kind,target_lane)
     var arc: float=[40.0,0.0,0.0,1.0,12.0,22.0,0.0][style]
     var pivot: Vector2=weapon_mount(u)
     if style==FX_DEPTH: pivot=Vector2(u.x-u.side*d.width*0.30,(SEA-6.0 if d.lane==0 else u.visual_y-3.0))
     var direction: Vector2=pivot.direction_to(dest)
     if direction.is_zero_approx(): direction=Vector2(u.side,0)
     u.aim=direction.angle()
     var bonus: float=(1.0+0.012*(stage-1)+officer_bonus+research[0]*0.05+refit_level(u.kind)*0.05) if u.side==1 else (1.0+(wave_number-1)*0.05)
     if u.side==1 and d.lane==2: bonus+=research[3]*0.05
     if u.side==1 and u.kind in [4,5,7]: bonus+=research[{4:6,5:8,7:7}[u.kind]]*0.09
     if u.side==1 and commander%4==0 and skill_timer>0.0: bonus*=1.6
     if not target.is_empty(): bonus*=game_counter(u.kind,target.kind)
     elif u.kind==MONITOR: bonus*=1.55
     elif u.kind==AA_BOAT: bonus*=game_counter(u.kind,-1)
     if rng.randf()<0.09: bonus*=1.5
     if u.kind==5 and style!=FX_TORPEDO and flights.size()<48:
      flights.append({"origin":Vector2(u.x,u.y-25),"target_pos":dest,"target":target,"side":u.side,"time":0.0,"damage":d.dmg*bonus,"dropped":false})
     else:
      var start: Vector2=pivot+direction*barrel_length(u,style)
      if style==FX_MACHINE_GUN and muzzle_glows.size()<70:
       muzzle_glows.append({"p":start,"dir":direction,"life":0.24})
      if style==FX_TORPEDO:
       start.y=maxf(SEA+5.0,start.y)
       dest.y=maxf(SEA+4.0,dest.y)
      fire_burst(start,dest,u.side,d.dmg*(2.3 if u.boss else 1.0)*bonus,target,arc,style,projectile_burst_size(u.kind,style))
     if u.kind!=5: play_effect(weapon_cue(u.kind,style),u.x,2 if u.kind in [4,MONITOR] else 1)
     u.cool=d.rate
   elif not u.fixed:
    var stop: float=(330.0 if training and training_step<3 else FIELD-115) if u.side==1 else 115.0
    if d.lane==0:
     surface_step(u,dt,stop,not (command==HOLD and u.side==1))
    else:
     u.x=move_toward(u.x,stop,d.speed*dt*(0.65 if u.boss else 1.0))
  if engine_distance<W*0.82 and units.any(func(u):return u.side==-1 and is_bomber(u.kind) and absf(u.x-camera_x-W*.5)<W*.82):
   air_seen_at=elapsed
   if not warn_air and radio_cool<=0.0:
    radio("air")
    warn_air=true
  elif elapsed-air_seen_at>9.0: warn_air=false
  if home_hp<max_home()*.30 and not warn_base:
   radio("danger",true)
   warn_base=true
  elif home_hp>max_home()*.48: warn_base=false
  set_engines(engine_x,engine_distance,dt)
  tick_defenses(dt)
  turret_timer-=dt
  if turrets>0 and artillery_on and turret_timer<=0:
   var range_art: float=350.0+artillery_angle*14.0
   var t=nearest_target({"side":1,"x":100.0},5,range_art)
   if not t.is_empty():
    fire_burst(Vector2(110,SEA-70),Vector2(t.x,t.y-7),1,48.0*turrets,t,artillery_angle*2.2,FX_SHELL,mini(4,turrets+1))
    play_effect("heavy",110.0,2)
    turret_timer=2.4
  for f in flights:
   f.time+=dt
   if f.time>=1.5 and not f.dropped:
    f.dropped=true
    var dest: Vector2=f.target_pos
    var target: Dictionary=f.target
    if not target.is_empty() and target.hp>0: dest=Vector2(target.x,target.y-8)
    fire_burst(Vector2(dest.x,SEA-145),dest,f.side,f.damage,target,0.0,FX_BOMB,2)
    play_effect("drop",dest.x,1)
  flights=flights.filter(func(f):return f.time<3.0)
  for p in projectiles:
   var before: float=p.time
   p.time+=dt
   tick_shot_entry(p,before)
   if p.time>=p.flight:
    if p.blast>0.0:
     resolve_bomb(p)
     continue
    var t: Dictionary=p.target
    var center: Vector2=projectile_endpoint(p,1.0)
    var hit: bool=t.is_empty() or (t.hp>0 and (not is_submerged(t) or t.detected))
    if t.is_empty(): damage_base(p.side,p.damage)
    elif hit:
     hit_unit(t,p.damage,p.kind)
    var wet: bool=(p.kind in [FX_TORPEDO,FX_DEPTH,FX_AIR_TORP] or (not hit and p.kind in [FX_SHELL,FX_BOMB]))
    if p.kind in [FX_BOMB,FX_TORPEDO,FX_DEPTH,FX_AIR_TORP,FX_SHELL,FX_ROCKET]:
     cue_at("splash" if wet else "impact",center.x)
    if p.kind in [FX_DEPTH,FX_TORPEDO,FX_AIR_TORP]:
     if shot_in_view(center.x):
      shot_art.water_pulse(center,p.kind==FX_DEPTH)
      atmosphere.ring(Vector2(center.x,SEA),.82 if p.kind==FX_DEPTH else .55)
    else:
     add_impact(center,FX_SPLASH if wet else p.kind,5.0 if p.kind==FX_MACHINE_GUN else 11.0,0.18 if p.kind==FX_MACHINE_GUN else 0.39)
     if not hit and p.kind==FX_BOMB and shot_in_view(center.x): shot_art.missed_bomb(center.x,p.side)
  projectiles=projectiles.filter(func(p):return p.time<p.flight)
  units=units.filter(func(u):return u.hp>0)
  for glow in muzzle_glows: glow.life-=dt
  muzzle_glows=muzzle_glows.filter(func(glow):return glow.life>0)
  for e in effects: e.life-=dt
  effects=effects.filter(func(e):return e.life>0)
  for wreck in wrecks: wreck.life-=dt
  wrecks=wrecks.filter(func(w):return w.life>0)
  result=tick_objective(dt)
  if result=="Defeat":
   if survival: survival_done.emit(wave_number-1)
  elif result=="Victory":
   if not hacked_mode and not training:
    unlocked=mini(MAX_STAGE,maxi(unlocked,stage+1))
    var stars: int=1+int(home_hp>=max_home()*0.50)+int(home_hp>=max_home()*0.80)
    if configured: battle_won.emit(stage,difficulty,stars)
    else: save_progress()
  if result!="": show_debrief()
 hud_timer+=delta
 var hud_due: bool=hud_timer>=0.10
 if hud_due:
  update_hud()
  hud_timer=0.0
 if active() or hud_due or not sinking.is_empty() or atmosphere.busy() or shot_art.busy(): queue_redraw()

func update_hud():
 refresh_orders()
 refresh_dock_copy()
 home_meter.value=maxf(0.0,home_hp)/max_home()*100.0
 enemy_meter.visible=not survival and not training
 if mission==OBJ.CONVOY: enemy_meter.value=float(convoy_arrived)/OBJ.CONVOY_GOAL*100.0
 elif mission==OBJ.NIGHT: enemy_meter.value=clampf(elapsed/OBJ.NIGHT_TIME,0.0,1.0)*100.0
 elif mission==OBJ.REPAIR: enemy_meter.value=clampf(repair_work/OBJ.REPAIR_TIME,0.0,1.0)*100.0
 else: enemy_meter.value=maxf(0.0,enemy_hp)/max_enemy()*100.0
 hud.text="STAGE %02d  |  COINS %d/%d  |  BASE %d%%  |  ENEMY %d%%" % [stage,int(cash),int(capacity()),int(maxf(0,home_hp)/max_home()*100),int(maxf(0,enemy_hp)/max_enemy()*100)]
 if training: hud.text="LEARN TO PLAY    |    COINS %d"%int(cash)
 if hacked_mode: hud.text="HACKED MODE  |  FREE FLEET  |  ENEMY %d%%"%int(maxf(0,enemy_hp)/max_enemy()*100)
 if survival: hud.text="SURVIVAL WAVE %d  |  COINS %d  |  BASE %d%%"%[wave_number,int(cash),int(maxf(0,home_hp)/max_home()*100)]
 if mission!=OBJ.SIEGE:
  var status: String=""
  match mission:
   OBJ.CONVOY: status="ESCORTED %d/%d  |  LOST %d"%[convoy_arrived,OBJ.CONVOY_GOAL,convoy_lost]
   OBJ.NIGHT: status="DAWN IN %ds"%ceili(maxf(0.0,OBJ.NIGHT_TIME-elapsed))
   OBJ.REPAIR: status="REPAIR %d%%  |  %s"%[int(repair_work/OBJ.REPAIR_TIME*100), "BLOCKED" if repair_blocked else "CLEAR"]
  hud.text="%s  |  %s  |  BASE %d%%  |  $%d"%[OBJ.NAMES[mission].to_upper(),status,int(maxf(0.0,home_hp)/max_home()*100),int(cash)]
 if weather==2: hud.text+="  •  FOG"
 elif weather==3: hud.text+="  •  STORM"
 if boss_state==1 and (encounter!=ENCOUNTER.STOCK or classic_index>=0): hud.text+="  /  P%d"%flagship_phase
 var msg="Goal: Sink the flagship, then defeat the enemy base."
 if projectile_drill: msg="Projectile drill: watch the splash, bubbles and underwater burst."
 if survival: msg="Goal: Survive as many waves as you can."
 elif boss_state==1: msg="Goal: Sink the flagship (%s)."%boss_name
 elif boss_state==2: msg="Goal: Defeat the enemy base."
 if mission!=OBJ.SIEGE: msg=["","Goal: Get two transports to the green marker.","Goal: Protect your harbor until dawn.","Goal: Keep the orange zone clear while your harbor repairs."][mission]
 if paused: msg="PAUSED"
 if result!="": msg=result.to_upper()+(" — sector complete" if result=="Victory" else " — restart to try again")
 if harbor_notice_time>0.0 and result=="" and not paused: msg=harbor_notice
 message.text="Practice battle  ·  Tap the highlighted button" if training else msg
 for index in range(ROSTER_SIZE):
  var i: int=DEPLOY_IDS[index]
  var n=0
  var progress=0.0
  for order in orders:
   if order.kind==i: n+=1
  if not orders.is_empty() and orders[0].kind==i: progress=100.0*(1.0-orders[0].left/orders[0].total)
  var price: String="$%d  ·  Ready"%DATA[i].cost
  if hacked_mode: price="Free · Instant"
  elif training and n==0: price="%d coins"%DATA[i].cost
  elif stage<UNLOCK[i] and not training: price="Locked · Stage %d"%UNLOCK[i]
  elif not orders.is_empty() and orders[0].kind==i:
   price="Building %ds"%ship_seconds(orders[0])
   if n>1: price+=" · +%d"%(n-1)
  elif n>0: price="Waiting ×%d"%n
  elif cash<DATA[i].cost: price="Short %d coins"%ceili(DATA[i].cost-cash)
  elif orders.size()>=18: price="Shipyard full"
  if paused: price="Paused"
  UI.touch_text(unit_buttons[index],DATA[i].name+"\n"+price,15)
  unit_buttons[index].disabled=not can_deploy(i)
  progress_bars[index].value=progress
  progress_bars[index].visible=unit_buttons[index].visible and progress>0
 for k in range(DEFENSES.size()):
  var d: Dictionary=DEFENSES[k]
  var cost_label: String="FREE" if hacked_mode else ("STAGE %d"%d.stage if stage<d.stage else "$%d"%defense_price(k))
  UI.touch_text(defense_buttons[k],"%s\n%d/%d  %s"%[d.name,defense_counts[k],d.cap,cost_label],14)
  defense_buttons[k].disabled=not can_build_defense(k)
 for i in range(6):
  upgrade_buttons[i].text=UPGRADE_NAMES[i]+"\nLv %d  %s"%[lv[i],"MAX" if lv[i]>=5 else "$%d"%up_cost(i)]
  if hacked_mode and lv[i]<5: upgrade_buttons[i].text=UPGRADE_NAMES[i]+"\nLv %d  FREE"%lv[i]
  upgrade_buttons[i].disabled=not active() or lv[i]>=5 or (not hacked_mode and cash<up_cost(i))
  if training and i==0:
   upgrade_buttons[i].text="Income\n%d coins"%up_cost(i) if training_step==1 else ("Income\nSend your boat first" if training_step==0 else "Income upgraded")
   upgrade_buttons[i].disabled=training_step!=1
 turret_button.text="Artillery %d/%d\n$%d"%[turrets,1+lv[5],turret_cost()]
 if hacked_mode: turret_button.text="Artillery %d/%d\nFREE"%[turrets,1+lv[5]]
 turret_button.disabled=not active() or turrets>=1+lv[5] or (not hacked_mode and cash<turret_cost())
 UI.touch_text(artillery_button,"FIRE: ON" if artillery_on else "FIRE: OFF")
 aim_note.text="ARTILLERY   %d°"%int(artillery_angle)
 UI.touch_text(aim_toggle,"Aim %d°\n%s"%[int(artillery_angle),"FIRE ON" if artillery_on else "FIRE OFF"])
 UI.touch_text(next_button,"Stages" if result=="Victory" and not hacked_mode else "Restart battle",17)
 UI.touch_text(pause_button,"Resume" if paused else "Pause")
 UI.touch_text(speed_button,"Speed %dx"%int(speed),17)
 if is_instance_valid(wave_button): wave_button.disabled=not active()
 var skill_names=["Full barrage","Supply drop","Emergency repair","Rapid build"]
 skill_button.tooltip_text=skill_names[commander%4]
 UI.touch_text(skill_button,("Skill  %ds"%ceili(skill_cd)) if skill_cd>0 else "Skill ready")
 skill_button.disabled=not active() or skill_cd>0.0

func _unhandled_input(event: InputEvent):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  if guide_cover.visible: close_guide()
  elif aim_drawer.visible: aim_drawer.hide()
  elif order_cover.visible: order_cover.hide()
  elif more_cover.visible: more_cover.hide()
  elif result=="": open_more()
  else: request_menu()
  return
 if event is InputEventKey and event.pressed and not event.echo:
  if guide_cover.visible or more_cover.visible or order_cover.visible or result_cover.visible: return
  if event.keycode==KEY_LEFT: scroll_slider.value-=90
  elif event.keycode==KEY_RIGHT: scroll_slider.value+=90
  elif event.keycode==KEY_UP: change_angle(5)
  elif event.keycode==KEY_DOWN: change_angle(-5)
  elif event.keycode==KEY_SPACE: toggle_artillery()
  elif event.keycode==KEY_TAB and not training:
   if dock_harbor: swap_harbor_page()
   else:
    var end: float=fleet_max_offset()
    scroll_fleet(0.0 if is_equal_approx(fleet_offset,end) else fleet_offset+SHIP_PITCH*5.0)
  elif event.keycode>=KEY_1 and event.keycode<=KEY_6:
   var ordinal: int=event.keycode-KEY_1
   if not dock_harbor:
    if training:
     if ordinal==0: deploy(0 if training_step<2 else 2)
    else:
     var first: int=maxi(0,ceili((fleet_offset-SHIP_CARD.x*.5)/SHIP_PITCH))
     var index: int=first+ordinal
     if index<ROSTER_SIZE and index*SHIP_PITCH+SHIP_CARD.x*.5-fleet_offset<FLEET_WINDOW.size.x:
      deploy(DEPLOY_IDS[index])
   elif not harbor_defenses: upgrade(ordinal)
   elif ordinal<DEFENSES.size(): build_defense(ordinal)
   else: buy_turret()

func init_audio():
 AUDIO.set_mix(mix)
 for i in range(EFFECT_LIMIT):
  var p=AudioStreamPlayer2D.new()
  p.bus="IronEffects"
  p.attenuation=0.0
  p.max_distance=1800.0
  add_child(p)
  effect_slots.append(p)
  effect_priority.append(0)
 ambience=AudioStreamPlayer.new()
 ambience.bus="IronEffects"
 add_child(ambience)
 engines=AudioStreamPlayer.new()
 engines.bus="IronEffects"
 add_child(engines)
 voice=AudioStreamPlayer.new()
 voice.bus="IronComms"
 voice.volume_db=-3.0
 add_child(voice)

func start_ambience():
 if muted: return
 ambience.stream=AUDIO.get_cue("storm" if weather==3 else "sea")
 ambience.volume_db=-19.0 if weather==3 else -24.0
 ambience.play()
 engines.stream=AUDIO.get_cue("engine")
 engines.volume_db=-60.0
 engine_gain=-60.0
 engines.play()

func weapon_cue(kind: int,style: int) -> String:
 match style:
  FX_TORPEDO,FX_DEPTH,FX_AIR_TORP: return "torpedo"
  FX_ROCKET: return "drop"
  FX_MACHINE_GUN,FX_TRACER: return "rapid"
  FX_FLAK: return "flak"
  FX_BOMB: return "drop"
  _: return "heavy" if kind in [4,MONITOR] else "cannon"

func play_effect(key: String,x: float,priority: int=1,pitch: float=1.0,gain: float=0.0) -> bool:
 if muted or effect_slots.is_empty(): return false
 var pan_x: float=x-camera_x
 var distance: float=absf(pan_x-W*.50)/W
 if distance>1.50 and priority<3: return false
 var cooldown: float=.105 if key in FAST_KEYS else (.13 if key in ["impact","splash"] else .19)
 if elapsed-float(last_cues.get(key,-99.0))<cooldown: return false
 var pick: int=-1
 for i in range(EFFECT_LIMIT):
  var j: int=(i+sound_index)%EFFECT_LIMIT
  if not effect_slots[j].playing:
   pick=j
   break
  if pick==-1 and effect_priority[j]<priority: pick=j
 if pick==-1: return false
 last_cues[key]=elapsed
 sound_index=(pick+1)%EFFECT_LIMIT
 var player: AudioStreamPlayer2D=effect_slots[pick]
 if player.playing: player.stop()
 player.position=Vector2(clampf(pan_x,24.0,W-24.0),242.0)
 player.panning_strength=.58
 player.pitch_scale=pitch
 player.volume_db=(-7.5 if key=="sink" else -10.0)+gain-minf(23.0,distance*17.0)
 var variant: int=(sound_index+floori(elapsed*13.0))%3
 player.stream=AUDIO.get_cue(key,variant) if AUDIO.DURATIONS.has(key) else load("res://assets/"+key+".wav")
 effect_priority[pick]=priority
 player.play()
 return true

func play_sound(key: String,pitch: float=1.0,gain: float=0.0) -> bool:
 return play_effect(key,camera_x+W*.5,2,pitch,gain)

func set_engines(x: float,gap: float,dt: float):
 if muted or not engines.playing: return
 var desired: float=-60.0
 if is_finite(x) and gap<W*.93:
  desired=-14.5-clampf(gap/W,0,1)*26.0
  engines.pitch_scale=move_toward(engines.pitch_scale,1.09-gap/W*.28,dt*.46)
 engine_gain=move_toward(engine_gain,desired,dt*37.0)
 engines.volume_db=engine_gain

func play_voice(event: String):
 if muted or not radio_enabled or not is_instance_valid(voice): return
 if event not in ["air","repair","victory"]: return
 var path: String="res://assets/comms/%s_%d.ogg"%[event,commander%4]
 if not ResourceLoader.exists(path): return
 voice.stream=load(path)
 voice.play()

func update_audio(dt: float):
 if not is_instance_valid(voice): return
 var duck: float=9.0 if voice.playing else (3.0 if elapsed-float(last_cues.get("ping",-10.0))<.22 and active() else 0.0)
 mix_duck=move_toward(mix_duck,duck,dt*(72.0 if duck>mix_duck else 19.0))
 AUDIO.duck(mix_duck)
 if is_instance_valid(engines) and (paused or result!=""):
  engine_gain=move_toward(engine_gain,-60.0,dt*53.0)
  engines.volume_db=engine_gain

func _exit_tree():
 AUDIO.duck(0.0)

func hull_width(u: Dictionary) -> float:
 return DATA[u.kind].width*(1.9 if u.boss else 1.0)

func skin_for(kind: int, side: int) -> Dictionary:
 return surface_skins[DATA[kind].art+("_enemy" if side==-1 else "")]

func surface_anchor(kind: int, side: int, boss: bool, x: float, time: float) -> float:
 var width: float=DATA[kind].width*(1.9 if boss else 1.0)
 return SHIP_ART.anchor(skin_for(kind,side),width,SEA,SHIP_ART.motion(x,time,weather==3),kind==HOVERCRAFT)

func weapon_mount(u: Dictionary) -> Vector2:
 var mount: Vector2=MOUNTS[u.kind]*hull_width(u)
 return Vector2(u.x+mount.x*u.side,u.visual_y-mount.y)

func barrel_length(u: Dictionary, style: int) -> float:
 if style in [FX_TORPEDO,FX_DEPTH]: return 0.0
 return clampf(hull_width(u)*0.10,4.5,16.0)

func sprite(key: String,side: int,x: float,y: float,width: float,tint: Color=Color.WHITE,reverse: bool=false):
 var tex: Texture2D=textures[key+("_enemy" if side==-1 else "")]
 var h: float=width*float(tex.get_height())/float(tex.get_width())
 if reverse:
  draw_set_transform(Vector2(x-camera_x,y),0.0,Vector2(-1,1))
  draw_texture_rect(tex,Rect2(-width/2,-h,width,h),false,tint)
  draw_set_transform(Vector2(-camera_x,0))
 else:
  draw_texture_rect(tex,Rect2(x-width/2,y-h,width,h),false,tint)

func hp_bar(x: float,y: float,w: float,ratio: float,side: int):
 draw_rect(Rect2(x-w/2-1,y-1,w+2,5),Color(.035,.09,.125,.87))
 draw_rect(Rect2(x-w/2,y,w*clampf(ratio,0,1),3),UI.TEAL if side==1 else Color("db8d7b"))

func draw_foundering(kind: int, side: int, x: float, water_y: float, width: float, progress: float):
 var tex: Texture2D=textures[DATA[kind].art+("_enemy" if side==-1 else "")]
 var h: float=width*float(tex.get_height())/float(tex.get_width())
 var t: float=clampf(progress,0.0,1.0)
 var roll: float=float(side)*(.35*t*t+sin(t*8.0)*.045*t)
 var drop: float=(h*.87+12.0)*pow(t,1.7)
 draw_set_transform(Vector2(x-camera_x+float(side)*t*9.0,water_y+drop),roll)
 draw_texture_rect(tex,Rect2(-width*.5,-h,width,h),false,Color(.93,.95,.96,1.0-smoothstep(.34,1.0,t)))
 draw_set_transform(Vector2(-camera_x,0))

func sea_plate_rect(horizon: float, pan: float) -> Rect2:
 return Rect2(-5.0-pan*.037,64,W+66,(SEA-64.0)/horizon)

func dawn_progress(at: float) -> float:
 return smoothstep(OBJ.NIGHT_TIME-12.0,OBJ.NIGHT_TIME,at) if mission==OBJ.NIGHT else 0.0

func draw_seascape():
 var regular:=Rect2(-5-camera_x*.037,64,W+66,390)
 match weather:
  1:
   draw_texture_rect(NIGHT_SEA,sea_plate_rect(NIGHT_HORIZON,camera_x),false)
   var dawn: float=dawn_progress(elapsed)
   if dawn>0.0: draw_texture_rect(textures.background,regular,false,Color(1,1,1,dawn))
  3:
   draw_texture_rect(STORM_SEA,sea_plate_rect(STORM_HORIZON,camera_x),false)
  _:
   draw_texture_rect(textures.background,regular,false)

func _draw():
 if not textures.has("background"): return
 draw_rect(Rect2(0,0,W,648),UI.INK)
 draw_seascape()
 if weather==2:
  draw_rect(Rect2(0,64,W,390),Color(.68,.80,.83,.46))
  draw_rect(Rect2(0,250,W,82),Color(.81,.90,.89,.15))
 if weather==3:
  for i in range(26 if low_power else 55):
   var rx=fposmod(i*91.0+elapsed*85,W)
   var ry=64+fposmod(i*71.0+elapsed*180,322)
   draw_line(Vector2(rx,ry),Vector2(rx-7,ry+17),Color(0.8,0.87,1.0,0.22),1)
 draw_sea()
 draw_set_transform(Vector2(-camera_x,0))
 atmosphere.draw_water(self,camera_x-120.0,camera_x+W+120.0)
 # Battlefield tracers sit behind opaque hull pixels, never over their artwork.
 shot_art.draw(self,camera_x-105.0,camera_x+W+105.0)
 draw_projectiles()
 for k in range(3):
  for j in range(defense_counts[k]):
   sprite("turret",1,105+k*32+j*14,SEA+(22 if k==2 else -12-k*4),30)
 if mission==OBJ.CONVOY and absf(OBJ.CONVOY_EXIT-camera_x-W*.5)<W*.72:
  draw_line(Vector2(OBJ.CONVOY_EXIT,SEA-37),Vector2(OBJ.CONVOY_EXIT,SEA+24),Color(.53,.94,.66,.71),2)
  draw_string(ThemeDB.fallback_font,Vector2(OBJ.CONVOY_EXIT-42,SEA-43),"EXTRACT",HORIZONTAL_ALIGNMENT_CENTER,84,13,Color("c4f6cd"))
 if mission==OBJ.REPAIR and camera_x<OBJ.REPAIR_LINE+160:
  draw_line(Vector2(0,SEA+23),Vector2(OBJ.REPAIR_LINE,SEA+23),Color(.95,.64,.31,.64),1.8,true)
  draw_line(Vector2(OBJ.REPAIR_LINE,SEA-20),Vector2(OBJ.REPAIR_LINE,SEA+23),Color(.95,.64,.31,.78),2)
  draw_string(ThemeDB.fallback_font,Vector2(OBJ.REPAIR_LINE-75,SEA-26),"REPAIR ZONE",HORIZONTAL_ALIGNMENT_CENTER,150,13,Color("f8ce83"))
 for side in [1,-1]:
  var x: float=90.0 if side==1 else FIELD-90.0
  draw_rect(Rect2(x-90,SEA-6,180,34),Color("263f4b") if side==1 else Color("5e424a"))
  sprite("base",side,x,SEA-5,175)
  if side==1: HARBOR.draw(self,SEA,harbor_progress,1.0-home_hp/max_home(),elapsed)
  hp_bar(x,SEA-122,145,home_hp/max_home() if side==1 else enemy_hp/max_enemy(),side)
 for i in range(turrets):
  var build=clampf(turret_progress-i,0.0,1.0)
  if build>0: sprite("turret",1,46+i*22,SEA-13-14*build,38+7*build)
 for u in units:
  if u.x<camera_x-250 or u.x>camera_x+W+250: continue
  var d: Dictionary=DATA[u.kind]
  if not contact_visible(u): continue
  var width: float=hull_width(u)
  var y: float=u.visual_y
  var reversed_surface: bool=d.lane==0 and u.heading!=u.side and u.kind!=TRANSPORT
  if is_bomber(u.kind):
   var facing: int=u.side if u.run!=2 else -u.side
   var trail_start=Vector2(u.x-width*0.28*facing,y-width*.12)
   for i in range(2):
    var trail_end: Vector2=trail_start-Vector2(facing*(29+i*18),i*4+3)
    draw_line(trail_start+Vector2(0,i*3),trail_end,Color(.81,.91,.97,.23-i*.06),1.2,true)
  var tint=Color.WHITE
  if is_submerged(u):
   tint=Color(0.53,0.82,1.0,0.68 if u.detected else 0.40)
   if u.side==-1:
    # Enemy silhouettes approach the water's hue; sonar brackets remain legible.
    draw_arc(Vector2(u.x,y-9),width*0.50+3,PI*0.07,PI*0.25,10,Color(0.45,0.90,1.0,0.76),1.4,true)
    draw_arc(Vector2(u.x,y-9),width*0.50+3,PI*0.75,PI*0.93,10,Color(0.45,0.90,1.0,0.76),1.4,true)
  if d.lane==0:
   SHIP_ART.draw_surface(self,skin_for(u.kind,u.side),Vector2(u.x,y),width,SEA,u.heading,reversed_surface,u.wake,elapsed,low_power,tint)
  else:
   sprite(d.art,u.side,u.x,y,width,tint,is_bomber(u.kind) and u.run==2)
  if d.lane==0 and u.side==1 and u.kind!=TRANSPORT:
   if u.returning or (should_return(u) and u.x<=DOCK_RADIUS and NAV.ratio(u)<.85):
    var report: String="REPAIRING" if u.x<=DOCK_RADIUS and u.quiet>1.55 else "RETURNING"
    draw_string(ThemeDB.fallback_font,Vector2(u.x-39,y+17),report,HORIZONTAL_ALIGNMENT_CENTER,78,10,Color("f4ce88"))
   elif u.condition>.49:
    draw_circle(Vector2(u.x+width*.32,y-8),2.65,Color("fbc172"))
  if is_bomber(u.kind):
   var marker: Color=Color("f2b273") if u.side==-1 else Color("a8d6ef")
   var tag: String="EGRESS" if u.run==2 else ("AWAY" if u.run==1 else HULL_CODE[u.kind])
   draw_string(ThemeDB.fallback_font,Vector2(u.x-24,y+15),tag,HORIZONTAL_ALIGNMENT_CENTER,48,10,marker)
  if d.lane==0 and width>=85.0:
   var hull_label: String = HULL_CODE[u.kind]
   var label_pos=Vector2(u.x+u.side*width*0.24-8,SEA-5)
   draw_string(ThemeDB.fallback_font,label_pos,hull_label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("c7d5dc") if u.side==1 else Color("ffc0ad"))
  if u.kind==SUPPORT_KIND and u.get("repair_target") is Vector2:
   var end: Vector2=u.repair_target
   var pulse: Vector2=Vector2(u.x,y-13).lerp(end,fposmod(elapsed*3.2,1.0))
   draw_circle(pulse,3.0,Color("8febbd"))
  if d.lane==0 and not reversed_surface and u.kind not in [5,SUPPORT_KIND,11,TRANSPORT]:
   var pivot: Vector2=weapon_mount(u)
   draw_circle(pivot,clampf(width*0.028,2.0,4.5),Color("515c63"))
   draw_line(pivot,pivot+Vector2.from_angle(u.aim)*barrel_length(u,FX_SHELL),Color("333b42"),2.5,true)
  var tex: Texture2D=textures[d.art]
  var h: float=width*tex.get_height()/float(tex.get_width())
  hp_bar(u.x,y-h-7,width*0.75,u.hp/u.max_hp,u.side)
  if u.boss:
   var pennant: Color=Color(CLASSIC.BOSSES[classic_index].theme) if classic_index>=0 else Color("ef9c8c")
   draw_string(ThemeDB.fallback_font,Vector2(u.x-90,y-h-13),boss_name.to_upper() if classic_index>=0 else "FLAGSHIP",HORIZONTAL_ALIGNMENT_CENTER,180,14,pennant)
 if not sinking.is_empty():
  var sink_age: float=sinking.age
  var sink_width: float=DATA[sinking.kind].width*1.9
  draw_foundering(sinking.kind,-1,sinking.x,sinking.y,sink_width,sink_age/2.8)
  draw_arc(Vector2(sinking.x,SEA+6),sink_width*.40+sink_age*17.0,0,PI,24,Color(.76,.9,.95,maxf(0.0,.65-sink_age*.21)),1.4,true)
 for wreck in wrecks:
  var d: Dictionary=DATA[wreck.kind]
  draw_foundering(wreck.kind,wreck.side,wreck.x,wreck.y,d.width,1.0-wreck.life/1.5)
 for f in flights:
  var t: float=clampf(f.time/1.5,0,1)
  if f.time>1.5: t=1.0-clampf((f.time-1.5)/1.5,0,1)
  var pos: Vector2=f.origin.lerp(Vector2(f.target_pos.x,SEA-145),t)-Vector2(0,sin(t*PI)*40)
  sprite("fighter",f.side if f.time<1.5 else -f.side,pos.x,pos.y,46)
 for glow in muzzle_glows:
  if glow.p.x<camera_x-30 or glow.p.x>camera_x+W+30: continue
  var pulse: float=fposmod(glow.life,0.038)/0.038
  if pulse>0.55:
   draw_line(glow.p,glow.p+glow.dir*(2+4*pulse),Color(1.0,0.73,0.30,pulse),2,true)
 atmosphere.draw_air(self,camera_x-100.0,camera_x+W+100.0)
 for e in effects:
  if e.p.x<camera_x-100 or e.p.x>camera_x+W+100: continue
  var f: float=e.life/e.max
  if e.kind==FX_SPLASH:
   var radius: float=e.size*(.2+(1.0-f)*.3)
   draw_line(Vector2(e.p.x-radius,SEA),Vector2(e.p.x+radius,SEA),Color(.90,.97,1.0,f*.32),1.0,true)
  elif e.kind==FX_DECK_BLAST:
   draw_circle(e.p,e.size*sqrt(f)*.6,Color(1.0,.43,.10,pow(f,1.8)*.83))
   draw_circle(e.p,e.size*f*.27,Color(1.0,.82,.47,f*f))
  elif e.kind==FX_MACHINE_GUN:
   draw_line(e.p-Vector2(e.size,3)*f,e.p+Vector2(e.size,3)*f,Color(1.0,0.86,0.48,f),1.25,true)
  elif e.kind in [FX_TORPEDO, FX_DEPTH]:
   draw_arc(e.p,e.size*(1.0-f*0.65),0.0,TAU,12,Color(0.61,0.89,1.0,f),1.6)
   draw_line(e.p,e.p-Vector2(-4,(1-f)*15),Color(0.63,0.9,1.0,f),2)
  elif e.kind==FX_FLAK:
   for k in range(5):
    var ray=Vector2.from_angle(k*TAU/5.0)*e.size
    draw_line(e.p+ray*(1.0-f),e.p+ray*(1.3-f),Color(0.82,0.93,1.0,f),1.2)
  else:
   draw_circle(e.p,e.size*(1.0-f*0.4),Color(0.19,0.19,0.19,f*0.45))
   draw_circle(e.p,e.size*f*0.6,Color(1.0,0.43,0.08,f))
 draw_set_transform(Vector2.ZERO)
 # Tactical overview, fixed to screen, independent of battlefield scrolling.
 draw_rect(Rect2(0,400,W,60),Color(.025,.075,.115,.90))
 draw_rect(Rect2(121,400,910,9),Color("243e4e"))
 if mission==OBJ.CONVOY:
  draw_rect(Rect2(121+OBJ.CONVOY_EXIT/FIELD*910,400,3,10),Color("a1eda8"))
 elif mission==OBJ.REPAIR:
  draw_rect(Rect2(121,400,OBJ.REPAIR_LINE/FIELD*910,10),Color(.86,.55,.23,.42))
 for u in units:
  if not contact_visible(u): continue
  var dot_color: Color=UI.TEAL if u.side==1 else Color("f49c85")
  if u.kind==TRANSPORT: dot_color=Color("9ee79d")
  elif u.side==1 and u.returning: dot_color=UI.GOLD
  if is_submerged(u): dot_color=Color("78ddf5") if u.side==-1 else Color("7aacc6")
  draw_circle(Vector2(121+u.x/FIELD*910,404),2.2,dot_color)
 if harbor_notice_time>0.0:
  draw_circle(Vector2(126,404),3.0+2.0*sin(elapsed*13.0),Color("f3c066"))
 draw_rect(Rect2(121+camera_x/FIELD*910,400,W/FIELD*910,10),Color.WHITE,false,1)

func draw_sea():
 # Narrow, screen-space strips keep the water motion inexpensive on phones.
 var shade:=Color(.035,.168,.23,.51)
 if weather==1: shade=Color(.015,.061,.13,.33).lerp(shade,dawn_progress(elapsed))
 elif weather==3: shade=Color(.039,.134,.177,.32)
 draw_rect(Rect2(0,SEA,W,78),shade)
 draw_line(Vector2(0,SEA+1),Vector2(W,SEA+1),Color(.45,.69,.75,.40),1.2,true)
 for j in range(3 if low_power else 6):
  var band: float=SEA+8+float(j)*12
  for i in range(12 if low_power else 16):
   var wobble: float=sin(i*4.2+j*2.4+elapsed*.71)
   var x: float=fposmod(i*(75+j*3.0)+wobble*21-camera_x*(.23+j*.07)+elapsed*(6+j*2.5),W+54)-48
   var y: float=band+sin(i*1.9+j+elapsed*1.23)*(1.0+j*.23)
   var lum: float=0.095+0.052*wobble
   var span: float=18+float(j)*3+wobble*8
   draw_line(Vector2(x,y),Vector2(x+span,y-.85*wobble),Color(.67,.86,.89,lum),1.4,true)
   if j>=3 and (i+j)%3==0:
    draw_line(Vector2(x-13,y+2),Vector2(x+10,y+2),Color(.035,.08,.14,.21),1.2,true)

func draw_projectiles():
 for p in projectiles:
  if p.time<0.0: continue
  var f: float=clampf(p.time/p.flight,0,1)
  var end: Vector2=projectile_endpoint(p,f)
  var previous: float=maxf(0.0,f-.085)
  var pos: Vector2=p.a.lerp(end,f)-Vector2(0,sin(f*PI)*p.arc)
  var tail: Vector2=p.a.lerp(end,previous)-Vector2(0,sin(previous*PI)*p.arc)
  if p.kind==FX_DEPTH:
   var entry: Vector2=shot_entry(p)
   pos=SHOT_ART.charge_point(p.a,entry,end,f,SEA)
   tail=SHOT_ART.charge_point(p.a,entry,end,previous,SEA)
  elif p.kind==FX_AIR_TORP:
   var entry: Vector2=shot_entry(p)
   pos=SHOT_ART.aerial_point(p.a,entry,end,f,SEA)
   tail=SHOT_ART.aerial_point(p.a,entry,end,previous,SEA)
  if not shot_in_view(pos.x): continue
  match p.kind:
   FX_ROCKET:
    draw_line(tail,pos,Color("e8bde4"),2,true)
    draw_circle(pos,2.7,Color("fff0db"))
   FX_AIR_TORP:
    if f<SHOT_ART.AIR_ENTRY: SHOT_ART.capsule(self,pos,pos-tail,4.0,false)
    else: SHOT_ART.torpedo(self,pos,tail,p.side,elapsed,low_power,SEA)
   FX_TORPEDO:
    SHOT_ART.torpedo(self,pos,tail,p.side,elapsed,low_power,SEA)
   FX_DEPTH:
    var submerged: bool=f>=SHOT_ART.DROP_ENTRY
    if submerged:
     for i in range(1 if low_power else 3):
      var back: float=maxf(SHOT_ART.DROP_ENTRY,f-.068*(i+1))
      var drift: Vector2=SHOT_ART.charge_point(p.a,shot_entry(p),end,back,SEA)
      SHOT_ART.bubble(self,drift+Vector2(sin(f*9.0+i)*2.4,0.0),1.05+i*.24,.60-i*.11)
    SHOT_ART.capsule(self,pos,pos-tail,4.1,submerged)
   FX_MACHINE_GUN:
    var spark: Vector2=pos-(pos-tail).limit_length(13)
    draw_line(spark,pos,Color("fec85d"),1.35,true)
    draw_circle(pos,1.05,Color("fff4bb"))
   FX_TRACER,FX_FLAK:
    draw_line(tail,pos,Color("f7ee9d") if p.kind==FX_TRACER else Color("aeeaff"),1.8)
    draw_circle(pos,1.6,Color.WHITE)
   FX_BOMB:
    draw_line(tail,pos,Color("c79870"),1.5)
    SHOT_ART.capsule(self,pos,pos-tail,4.6,false)
   _:
    draw_line(tail,pos,Color("efb067"),2)
    draw_circle(pos,3.0,Color("fff2cc"))
