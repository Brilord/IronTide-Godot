extends Node2D
const L10N=preload("res://localization.gd")

const BATTLE = preload("res://Main.tscn")
const SAVE = "user://campaign_v04.cfg"
const EXP = preload("res://expansion.gd")
const OBJ = preload("res://objectives.gd")
const UI = preload("res://ui_style.gd")
const MOBILE=preload("res://mobile_fit.gd")
const DEVICE=preload("res://device_policy.gd")
const MYSTIC=preload("res://mystic_backdrop.gd")
const DEMO=preload("res://menu_demo.gd")
var mystic_backdrop: Control
var menu_demo: Control
var menu_shade: ColorRect
const RECORDS=preload("res://record_store.gd")
const ENDLESS=preload("res://endless.gd")
var record_totals: Dictionary=RECORDS.defaults()
var record_stages: Dictionary={}
var undo_import: Dictionary={}
var backup_status=""
var record_tab=-1
var record_page=0
var record_swipe_start=Vector2.ZERO
var record_swiping=false
const CHECKPOINT=preload("res://battle_checkpoint.gd")
var haptics_enabled=true
var reduced_effects=false
var back_action: Callable
var current_screen=""
var active_dialog: ConfirmationDialog
var ready_for_device=false
var pending_checkpoint: Dictionary={}
var checkpoint_clock=0.0
var safe_refresh=0.0
var save_count=0
var low_power=false
var simple_controls=true
var officer_tips=true
const MIX = preload("res://battle_audio.gd")
const ENCOUNTER=preload("res://encounters.gd")
const GAME=preload("res://main.gd")
const VISUAL=preload("res://visual_pack.gd")
const PREVIEW=preload("res://fleet_preview.gd")
const CLASSIC=preload("res://classic_roster.gd")
const OPENINGS=preload("res://classic_openings.gd")
const CLASSIC_STAGES=[31,33,34,35,38,39,40,41,43,44,45,48]
var classic_selection=-1
var audio_mix: Array=[.72,.90]
var encounter_drill=ENCOUNTER.STOCK
var bridge: TextureRect
var bridge_tex: Texture2D
var officer_card: Control
var briefing_label: Label
var skip_button: Button
var typing_clock=0.0
var drill=OBJ.SIEGE
var drill_fleet=false
var pending_projectile_drill=false
var credits: int = 300
var research: Array[int] = [0,0,0,0,0,0,0,0,0]
var ship_levels: Array[int] = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var yard_page = 0
var officer_xp: Dictionary = {}
var bonds: Dictionary = {}
var equipment: Dictionary = {}
var claimed: Dictionary = {}
var survival_best: int = 0
var mode = "campaign"
var officer_page = 0
var muted = false
var soundtrack: Node
var preview_player: AudioStreamPlayer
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
var battle: GAME
var bg: Texture2D = preload("res://assets/battlefield.png")

func _ready():
 get_tree().set_quit_on_go_back(false)
 get_tree().set_auto_accept_quit(false)
 DEVICE.menu_idle()
 read_save()
 apply_frame_limit()
 soundtrack=get_node("/root/Soundtrack")
 soundtrack.set_settings(audio_mix,muted)
 soundtrack.enter_menu(self)
 soundtrack.suspension_changed.connect(sync_preview_pause)
 layer = CanvasLayer.new()
 layer.layer = 5
 add_child(layer)
 get_tree().root.size_changed.connect(fit_menu)
 fit_menu.call_deferred()
 show_main()
 ready_for_device=true
 if not pending_checkpoint.is_empty(): restore_saved_battle.call_deferred()

func officer_portrait(index: int) -> Texture2D:
 var new_portrait: Texture2D=VISUAL.texture("crew/commander_%d"%index,"webp")
 return new_portrait if new_portrait!=null else load("res://assets/commander_%d.webp"%index) as Texture2D

func read_save():
 record_totals=RECORDS.defaults()
 record_stages={}
 undo_import={}
 var cfg = ConfigFile.new()
 L10N.set_language(L10N.default_language(OS.get_locale()))
 if cfg.load(SAVE) == OK:
  L10N.set_language(str(cfg.get_value("settings","language",L10N.language)))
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
  record_totals=RECORDS.totals(cfg.get_value("records","totals",{}))
  record_stages=RECORDS.stages(cfg.get_value("records","stages",{}))
  var rollback: Variant=cfg.get_value("backup","undo",{})
  if valid_backup(rollback): undo_import=rollback
  muted=bool(cfg.get_value("settings","muted",false))
  low_power=bool(cfg.get_value("settings","low_power",false))
  haptics_enabled=bool(cfg.get_value("settings","haptics",true))
  reduced_effects=bool(cfg.get_value("settings","reduced_effects",false))
  var active_save: Variant=cfg.get_value("session","active_battle",{})
  if active_save is Dictionary and CHECKPOINT.valid(active_save.get("state",{})): pending_checkpoint=active_save
  simple_controls=bool(cfg.get_value("settings","simple_controls",true))
  officer_tips=bool(cfg.get_value("settings","officer_tips",true))
  for i in range(audio_mix.size()):
   audio_mix[i]=clampf(float(cfg.get_value("audio",str(i),audio_mix[i])),0.0,1.0)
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

func write_save(save_live: bool=true) -> bool:
 var cfg = ConfigFile.new()
 for i in range(3): cfg.set_value("campaign",str(i),opened[i])
 cfg.set_value("campaign","ratings",ratings)
 cfg.set_value("settings","language",L10N.language)
 cfg.set_value("settings","commander",commander)
 cfg.set_value("settings","difficulty",difficulty)
 cfg.set_value("meta","credits",credits)
 cfg.set_value("meta","xp",officer_xp)
 cfg.set_value("meta","bonds",bonds)
 cfg.set_value("meta","equipment",equipment)
 cfg.set_value("meta","claimed",claimed)
 cfg.set_value("meta","survival_best",survival_best)
 cfg.set_value("records","totals",record_totals)
 cfg.set_value("records","stages",record_stages)
 if not undo_import.is_empty(): cfg.set_value("backup","undo",undo_import)
 cfg.set_value("settings","muted",muted)
 cfg.set_value("settings","low_power",low_power)
 cfg.set_value("settings","haptics",haptics_enabled)
 cfg.set_value("settings","reduced_effects",reduced_effects)
 cfg.set_value("settings","simple_controls",simple_controls)
 cfg.set_value("settings","officer_tips",officer_tips)
 for i in range(audio_mix.size()): cfg.set_value("audio",str(i),audio_mix[i])
 for i in range(research.size()): cfg.set_value("research",str(i),research[i])
 for i in range(ship_levels.size()): cfg.set_value("shipyard",str(i),ship_levels[i])
 var live_state: Dictionary={}
 if save_live and is_instance_valid(battle) and battle.result=="" and battle.restart_completed:
  # Never replace the rollback point with a transient confirmation pause.
  live_state=battle.saved_checkpoint if battle.safety_open() and not battle.saved_checkpoint.is_empty() else CHECKPOINT.capture(battle)
  cfg.set_value("session","active_battle",{"mode":mode,"stage":selected_stage,"classic":classic_selection,"encounter":encounter_drill,"drill":drill,"fleet":drill_fleet,"range":battle.projectile_drill,"state":live_state})
 elif not pending_checkpoint.is_empty(): cfg.set_value("session","active_battle",pending_checkpoint)
 # Write then atomically replace the prior save. A failed write cannot truncate
 # the existing campaign or checkpoint.
 var err: int=cfg.save(SAVE+".tmp")
 if err==OK: err=DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))
 if err!=OK: push_error("Iron Tide save failed: %s"%error_string(err))
 else:
  save_count+=1
  checkpoint_clock=0.0
  if is_instance_valid(battle): battle.set_saved_checkpoint(live_state)
 return err==OK

func restore_saved_battle():
 if pending_checkpoint.is_empty() or is_instance_valid(battle): return
 var saved: Dictionary=pending_checkpoint
 pending_checkpoint={}
 var saved_mode: String=str(saved.get("mode",""))
 if saved_mode not in ["campaign","survival","training","hacked","classic_opening","story"]: return
 mode=saved_mode
 selected_stage=clampi(int(saved.get("stage",1)),1,100)
 classic_selection=clampi(int(saved.get("classic",-1)),-1,CLASSIC.BOSSES.size()-1)
 if mode=="classic_opening" and (classic_selection<0 or classic_selection>=OPENINGS.STAGES.size()): return
 encounter_drill=clampi(int(saved.get("encounter",0)),0,3)
 drill=clampi(int(saved.get("drill",0)),0,3)
 drill_fleet=bool(saved.get("fleet",false))
 pending_projectile_drill=bool(saved.get("range",false))
 start_battle(false)
 if is_instance_valid(battle) and CHECKPOINT.restore(battle,saved.state):
  battle.set_saved_checkpoint(saved.state)
  battle.sync_audio_pause()
  write_save()

func highest_unlock() -> int:
 return maxi(opened[0],maxi(opened[1],opened[2]))

func screen(id: String="", previous: Callable=Callable()):
 discard_menu_demo()
 mystic_backdrop=null
 current_screen=id
 back_action=previous
 close_active_dialog()
 stop_preview()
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
 root.mouse_filter=Control.MOUSE_FILTER_IGNORE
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
 mystic_backdrop=MYSTIC.new()
 mystic_backdrop.name="MysticBackdrop"
 mystic_backdrop.size=root.size
 mystic_backdrop.configure(low_power,reduced_effects)
 mystic_backdrop.set_suspended(is_instance_valid(soundtrack) and soundtrack.suspended)
 root.add_child(mystic_backdrop)
 var shade=ColorRect.new()
 shade.size=root.size
 shade.color=Color(0.025,0.06,0.095,0.76)
 shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(shade)
 menu_shade=shade

func discard_menu_demo():
 if is_instance_valid(menu_demo):
  menu_demo.set_suspended(true)
  menu_demo.get_parent().remove_child(menu_demo)
  menu_demo.queue_free()
 menu_demo=null

func fit_menu():
 MOBILE.apply_to(layer,get_tree().root)

func label_at(txt: String, x: float, y: float, width: float, font_size: int=20, tint: Color=Color.WHITE) -> Label:
 var l=Label.new()
 l.position=Vector2(x,y)
 l.size=Vector2(width,34)
 l.text=txt
 l.add_theme_font_size_override("font_size",font_size)
 l.add_theme_color_override("font_color",tint)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(l)
 if not txt.contains("\n") and font_size>=24: UI.fit_caption(l,width,font_size)
 return l

# Godot 4.3 and later engines can report different CJK Label heights.
# Fit against the actual minimum and font metrics, then explicitly shrink
# the control; reducing a theme font alone does not shrink its prior size.
func menu_heading(txt: String,x: float,y: float,w: float,h: float,preferred: int,tint: Color) -> Label:
 var l=label_at(txt,x,y,w,preferred,tint)
 var fs: int=l.get_theme_font_size("font_size")
 var font: Font=l.get_theme_font("font")
 while fs>16 and (l.get_minimum_size().y>h or font.get_height(fs)>h or font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w):
  fs-=1
  l.add_theme_font_size_override("font_size",fs)
 l.size=Vector2(w,h)
 return l

func btn(txt: String, x: float, y: float, w: float, h: float, cb: Callable, selected: bool=false,icon_key: String="") -> Button:
 var b=Button.new()
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",19)
 UI.action(b,selected)
 b.pressed.connect(cb)
 root.add_child(b)
 UI.touch_box(b,Vector2(x,y),Vector2(w,h))
 UI.pictogram(b,icon_key)
 if icon_key!="":
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  for state in ["normal","hover","pressed","hover_pressed","disabled"]:
   b.get_theme_stylebox(state).content_margin_left=16
  b.set_meta("pictogram_inset",int(b.get_meta("pictogram_inset",0))+10)
 UI.touch_text(b,txt,19)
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
 if OS.has_feature("mobile"):
  safe_refresh+=delta
  if safe_refresh>=.5:
   safe_refresh=0.0
   fit_menu()
 if is_instance_valid(battle) and battle.active():
  checkpoint_clock+=delta
  if checkpoint_clock>=15.0: write_save()

 if is_instance_valid(soundtrack) and soundtrack.suspended: return
 type_briefing(delta)
 portrait_clock+=delta
 if is_instance_valid(lobby_portrait):
  lobby_portrait.position.y=-5.0+sin(portrait_clock*1.45)*4.0
 if is_instance_valid(bridge) and bridge.is_visible_in_tree() and not reduced_effects:
  var target: Vector2=Vector2(-15.0+sin(portrait_clock*.27)*8.0,-12.0+cos(portrait_clock*.30)*4.0)
  if is_instance_valid(officer_card):
   bridge.position=target
   bridge.size=root.size+Vector2(34,28)

func show_main():
 screen("main")
 mode="campaign"
 menu_shade.color=Color(.014,.035,.06,.36)
 # A dedicated open panoramic strip avoids hiding the skirmish under opaque UI.
 # The three existing touch targets and officer card keep their original geometry.
 menu_demo=DEMO.new()
 menu_demo.name="MenuDemo"
 menu_demo.position=Vector2(40,178)
 menu_demo.size=Vector2(646,130)
 menu_demo.configure(low_power,reduced_effects)
 menu_demo.set_suspended(is_instance_valid(soundtrack) and soundtrack.suspended)
 root.add_child(menu_demo)
 UI.slab(root,Rect2(32,28,662,592),Color(.029,.070,.102,.04),Color("304754"),10)
 UI.slab(root,Rect2(40,36,646,138),Color(.029,.070,.102,.95),Color("304754"),6)
 UI.slab(root,Rect2(40,312,646,300),Color(.029,.070,.102,.95),Color("304754"),6)
 menu_heading(L10N.t("IRON TIDE"),55,38,599,76,56,UI.WHITE)
 menu_heading(L10N.t("Send ships. Protect your base."),62,118,575,54,24,UI.ICE)
 btn(L10N.t("PLAY"),60,318,604,92,show_play,true,"play")
 btn(L10N.t("FLEET"),60,425,296,75,show_fleet_hub,false,"fleet")
 btn(L10N.t("MORE"),368,425,296,75,show_system_hub,false,"more")
 label_at(L10N.t("STAGE %02d    /    %d CREDITS    /    BEST WAVE %02d")%[highest_unlock(),credits,survival_best],63,537,581,17,UI.DIM)
 label_at(L10N.t("VERSION %s")%ProjectSettings.get_setting("application/config/version"),63,571,581,13,UI.DIM)
 var frame: Panel=UI.slab(root,Rect2(719,28,401,592),UI.INK,Color("304754"),10)
 var crop=Control.new()
 crop.position=Vector2(1,1)
 crop.size=Vector2(399,590)
 crop.clip_contents=true
 crop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(crop)
 officer_card=crop
 lobby_portrait=TextureRect.new()
 lobby_portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lobby_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 lobby_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 lobby_portrait.texture=officer_portrait(commander)
 crop.add_child(lobby_portrait)
 lobby_portrait.position=Vector2(-2,-5)
 lobby_portrait.size=Vector2(403,600)
 var band=UI.slab(frame,Rect2(15,466,371,110),Color(.027,.067,.095,.97),UI.LINE,6)
 UI.label(band,L10N.t("ACTIVE OFFICER"),Rect2(14,8,339,20),12,UI.GOLD)
 UI.label(band,L10N.t(EXP.OFFICERS[commander]),Rect2(14,28,339,34),28,UI.WHITE)
 UI.label(band,L10N.upper(ROLES[commander%4]),Rect2(14,75,339,19),14,UI.DIM)

func hub(id: String,title: String,subtitle: String):
 screen(id,show_main)
 label_at(L10N.t("IRON TIDE   /   COMMAND"),49,32,1045,15,UI.GOLD)
 label_at(title,46,58,1050,47,UI.WHITE)
 label_at(subtitle,49,121,1045,21,UI.DIM)
 btn(L10N.t("COMMAND DECK"),48,561,229,60,show_main,false,"back")

func show_play():
 hub("play",L10N.t("OPERATIONS"),L10N.t("New here? Start with one short practice battle."))
 var art: Texture2D=VISUAL.texture("campaign/art_0","webp")
 if art!=null: bridge.texture=art
 btn(L10N.t("LEARN TO PLAY"),48,203,461,269,launch_training,true,"learn")
 label_at(L10N.t("3 simple steps  ·  No progress at risk"),58,476,445,18,UI.ICE)
 picture(load(VISUAL.art_path("patrol","png")),175,224,205,79).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var next: int=next_uncleared_stage()
 var resume_caption: String=L10N.t("CONTINUE")+"  ·  "+L10N.t("Stage")+" %02d"%next+"  ·  "+L10N.t(DIFFICULTIES[difficulty]) if next>0 else L10N.t("ALL OPERATIONS CLEAR")
 btn(resume_caption,531,190,572,76,continue_campaign,true,"play").disabled=next<1
 btn(L10N.t("CAMPAIGN"),531,281,572,68,show_difficulty,false,"campaign")
 btn(L10N.t("ENDLESS · BOSS RUSH"),531,364,572,68,show_endless,false,"survival")
 btn(L10N.t("PRACTICE  /  HACKED MODE"),531,447,572,68,show_sandbox,false,"practice")

func show_endless():
 screen("endless",show_play)
 record_label(L10N.t("IRON TIDE   /   COMMAND"),Rect2(48,24,1056,34),15,UI.GOLD)
 record_label(L10N.t("ENDLESS · BOSS RUSH"),Rect2(48,64,1056,64),36,UI.WHITE)
 record_label(L10N.t("Clear every enemy. Resupply for 6s. A flagship arrives every 5 waves."),Rect2(48,136,1056,42),18,UI.ICE)
 UI.slab(root,Rect2(48,188,1056,88),Color(.03,.085,.12,.96),UI.LINE)
 record_label(L10N.t("Best endless wave")+": %d"%maxi(survival_best,record_totals.survival_wave),Rect2(68,200,506,62),23,UI.GOLD)
 record_label(L10N.t("Bosses sunk")+": %d"%record_totals.endless_boss_sinks,Rect2(588,200,496,62),23,UI.GOLD)
 for i in range(3):
  var x: int=48+i*356
  var wave: int=5+i*5
  UI.slab(root,Rect2(x,292,344,188),Color(.03,.085,.12,.96),UI.LINE)
  record_label(L10N.t("WAVE %02d")%wave,Rect2(x+12,302,320,42),18,UI.GOLD)
  record_label(ENDLESS.boss_name(wave),Rect2(x+12,350,320,48),21,UI.WHITE)
  record_label(L10N.t(["Armor · Reinforcements","Air raids · Reinforcements","Dive · Sonar required"][i]),Rect2(x+12,407,320,48),17,UI.ICE)
 record_label(L10N.t("Fleet unlocks follow campaign progress. Upgrade your harbor between waves."),Rect2(48,492,1056,46),17,UI.DIM)
 btn(L10N.t("BACK"),48,560,229,60,show_play,false,"back")
 btn(L10N.t("START ENDLESS"),602,552,502,68,launch_survival,true,"play")

func next_uncleared_stage() -> int:
 for st in range(1,opened[difficulty]+1):
  if int(ratings.get("%d:%d"%[difficulty,st],0))==0: return st
 return -1

func continue_campaign():
 var next: int=next_uncleared_stage()
 if next<1: return
 mode="campaign"
 selected_stage=next
 page=(next-1)/10
 show_briefing()

func launch_training():
 mode="training"
 selected_stage=2
 start_battle()

func show_fleet_hub():
 hub("fleet",L10N.t("FLEET"),L10N.t("Inspect your ships, choose an officer, or improve your fleet."))
 btn(L10N.t("SHIPYARD"),48,194,516,133,show_shipyard,true,"shipyard")
 btn(L10N.t("COMMANDERS"),588,194,516,133,show_commanders,false,"officer")
 btn(L10N.t("RESEARCH"),48,350,516,133,show_research,false,"research")
 btn(L10N.t("DORMITORY"),588,350,516,133,show_dorm,false,"dorm")

func show_system_hub():
 hub("more",L10N.t("MORE"),L10N.t("Manage your save, game settings, and mission rewards."))
 btn(L10N.t("SETTINGS"),48,202,335,123,show_audio,true,"settings")
 btn(L10N.t("SAVE BACKUP"),408,202,335,123,show_backup,false,"save")
 btn(L10N.t("HOW TO PLAY"),768,202,335,123,show_help,false,"book")
 btn(L10N.t("MISSIONS"),48,351,335,123,show_missions,false,"orders")
 btn(L10N.t("RECORDS"),408,351,335,123,open_records,false,"orders")
 btn(L10N.t("EXIT GAME"),768,351,335,123,quit_game,false,"exit")

func open_records():
 record_tab=-1
 record_page=0
 show_records()

func change_record_tab(tab: int):
 record_tab=tab
 record_page=0
 show_records()

func change_record_page(delta: int):
 if current_screen!="records" or record_tab<0: return
 var new_page: int=clampi(record_page+delta,0,(highest_unlock()-1)/5)
 if new_page==record_page: return
 record_page=new_page
 show_records()

func record_swipe(event: InputEvent):
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if event.pressed:
   record_swipe_start=event.position
   record_swiping=true
  elif record_swiping:
   record_swiping=false
   var distance: Vector2=event.position-record_swipe_start
   if absf(distance.x)>65.0 and absf(distance.x)>absf(distance.y):
    change_record_page.call_deferred(1 if distance.x<0 else -1)

func record_label(txt: String,area: Rect2,fs: int=19,tint: Color=UI.WHITE) -> Label:
 var l:=UI.label(root,"",area,fs,tint)
 UI.fit_rect_label(l,area,txt,fs)
 return l

func show_records():
 screen("records",show_system_hub)
 record_swiping=false
 record_label(L10N.t("SERVICE RECORD"),Rect2(48,18,1056,64),37,UI.GOLD)
 for i in range(4):
  var title: String=L10N.t("TOTALS") if i==0 else L10N.t(DIFFICULTIES[i-1])
  btn(title,48+i*268,93,252,58,change_record_tab.bind(i-1),record_tab==i-1)
 UI.slab(root,Rect2(48,165,1056,382),Color(.03,.085,.12,.96),UI.LINE)
 if record_tab<0:
  var keys: Array[String]=["Battles","Victories","Enemies sunk","Ships deployed","Ships lost","Total play time","Credits earned","Highest stage","3-star clears","Best endless wave","Bosses sunk"]
  var values: Array[String]=[str(record_totals.battles),str(record_totals.victories),str(record_totals.sunk),str(record_totals.deployed),str(record_totals.lost),RECORDS.clock(record_totals.play_ms),str(record_totals.credits),str(record_totals.highest_stage),str(record_totals.three_star),str(maxi(survival_best,record_totals.survival_wave)),str(record_totals.endless_boss_sinks)]
  for i in range(keys.size()):
   var x: int=64+(i%2)*520
   var y: int=174+(i>>1)*60
   UI.slab(root,Rect2(x,y,504,54),Color("142936"))
   record_label(L10N.t(keys[i]),Rect2(x+12,y+1,295,52),19,UI.ICE)
   var v:=record_label(values[i],Rect2(x+310,y+1,180,52),20,UI.GOLD)
   v.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 else:
  var columns: Array[int]=[64,167,337,538,675,865]
  var widths: Array[int]=[96,163,194,130,183,218]
  var captions: Array[String]=["Stage","Stars","Best time","Clears","Best score","Status"]
  for i in range(captions.size()): record_label(L10N.t(captions[i]),Rect2(columns[i],172,widths[i],48),17,UI.GOLD)
  for i in range(5):
   var st: int=record_page*5+i+1
   if st>highest_unlock(): break
   var key: String="%d:%d"%[record_tab,st]
   var row: Dictionary=record_stages.get(key,{})
   var stars: int=maxi(int(ratings.get(key,0)),int(row.get("best_stars",0)))
   var available: bool=st<=opened[record_tab]
   var y: int=224+i*61
   UI.slab(root,Rect2(58,y,1036,56),Color("142936") if available else Color("101d29"))
   var values: Array[String]=["%03d"%st,"★".repeat(stars)+"☆".repeat(3-stars),RECORDS.clock(row.best_time_ms) if not row.is_empty() else "—",str(row.get("clears",0)),str(row.best_score) if not row.is_empty() else "—",L10N.t("UNLOCKED") if available else L10N.t("LOCKED")]
   for j in range(values.size()): record_label(values[j],Rect2(columns[j],y+3,widths[j],50),18,UI.ICE if available else UI.DIM)
  # Capture drags only over the table, never over buttons.
  var swipe:=Control.new()
  swipe.position=Vector2(48,165)
  swipe.size=Vector2(1056,382)
  swipe.mouse_filter=Control.MOUSE_FILTER_STOP
  root.add_child(swipe)
  swipe.gui_input.connect(record_swipe)
  var prev:=btn(L10N.t("PREV"),640,562,130,60,change_record_page.bind(-1))
  prev.disabled=record_page==0
  var pages: int=(highest_unlock()-1)/5+1
  var pg:=record_label("%d / %d"%[record_page+1,pages],Rect2(779,562,184,60),19,UI.GOLD)
  pg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  var next:=btn(L10N.t("NEXT"),974,562,130,60,change_record_page.bind(1))
  next.disabled=record_page>=pages-1
 btn(L10N.t("BACK"),48,562,229,60,show_system_hub,false,"back")

func toggle_sound():
 muted=not muted
 soundtrack.set_settings(audio_mix,muted)
 if muted: stop_preview()
 write_save()
 show_main()

func set_language(code: String):
 L10N.set_language(code)
 write_save()
 show_audio()

func show_audio():
 screen("settings",save_audio_back)
 label_at(L10N.t("AUDIO & PERFORMANCE"),48,30,650,42)
 btn("한국어",780,24,150,52,set_language.bind("ko"),L10N.language=="ko")
 btn("ENGLISH",945,24,155,52,set_language.bind("en"),L10N.language=="en")
 menu_heading(L10N.t("Adjust music and battle sounds independently."),50,83,1050,49,20,UI.DIM)
 var names: Array=[L10N.t("MUSIC"),L10N.t("BATTLE SOUNDS")]
 for i in range(names.size()):
  var y: float=145.0+i*96.0
  UI.slab(root,Rect2(50,y,1050,76),UI.PANEL,UI.LINE,7)
  menu_heading(names[i],70,y+8,250,60,19,UI.ICE)
  var amount: Label=menu_heading("%d%%"%roundi(float(audio_mix[i])*100.0),938,y+8,140,60,19,UI.WHITE)
  var slider=HSlider.new()
  slider.position=Vector2(330,y+23)
  slider.custom_minimum_size=Vector2(583,39)
  slider.size=slider.custom_minimum_size
  slider.max_value=100
  slider.step=1
  slider.value=float(audio_mix[i])*100.0
  UI.touch_slider(slider)
  slider.value_changed.connect(set_mix_level.bind(i,amount))
  slider.drag_ended.connect(func(_changed: bool):write_save())
  root.add_child(slider)
 btn(L10N.t("MUTE ALL") if not muted else L10N.t("UNMUTE"),50,390,230,56,toggle_audio_here,false,"audio" if not muted else "mute")
 btn(L10N.t("BATTERY SAVER: 30 FPS") if low_power else L10N.t("STANDARD: 60 FPS"),300,390,385,56,toggle_low_power,true,"battery")
 btn(L10N.t("HAPTICS: OFF (SAVER)" if low_power else ("HAPTICS: ON" if haptics_enabled else "HAPTICS: OFF")),705,390,395,56,toggle_haptics,haptics_enabled and not low_power).disabled=low_power
 btn(L10N.t("REDUCED EFFECTS: ON (SAVER)" if low_power else ("REDUCED EFFECTS: ON" if reduced_effects else "REDUCED EFFECTS: OFF")),50,457,475,56,toggle_reduced_effects,reduced_effects or low_power).disabled=low_power
 var power_note: Label=label_at("",545,460,554,16,UI.DIM)
 power_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 power_note.size=Vector2(554,56)
 power_note.text=L10N.t("Battery Saver disables vibrations and extra hit effects.")
 btn(L10N.t("BACK"),50,573,180,52,save_audio_back,false,"back")
 btn(L10N.t("TEST BATTLE SOUND"),761,573,339,52,preview_effect,true,"audio")

func toggle_haptics():
 if low_power: return
 haptics_enabled=not haptics_enabled
 write_save()
 show_audio()

func toggle_reduced_effects():
 if low_power: return
 reduced_effects=not reduced_effects
 write_save()
 show_audio()

func apply_frame_limit():
 Engine.max_fps=30 if low_power else 60

func toggle_low_power():
 low_power=not low_power
 apply_frame_limit()
 write_save()
 show_audio()

func set_mix_level(value: float,index: int,label: Label):
 audio_mix[index]=value*.01
 label.text="%d%%"%roundi(value)
 soundtrack.set_settings(audio_mix,muted)

func save_audio_back():
 write_save()
 show_system_hub()

func toggle_audio_here():
 muted=not muted
 soundtrack.set_settings(audio_mix,muted)
 if muted: stop_preview()
 write_save()
 show_audio()

func preview_effect():
 if muted or soundtrack.suspended: return
 stop_preview()
 var p=AudioStreamPlayer.new()
 p.bus="IronEffects"
 p.stream=MIX.get_cue("heavy",1)
 p.volume_db=-8
 root.add_child(p)
 preview_player=p
 p.finished.connect(p.queue_free)
 p.play()

func sync_preview_pause(suspended: bool):
 if is_instance_valid(preview_player): preview_player.stream_paused=suspended
 if is_instance_valid(mystic_backdrop): mystic_backdrop.set_suspended(suspended)
 if is_instance_valid(menu_demo): menu_demo.set_suspended(suspended)

func stop_preview():
 if is_instance_valid(preview_player):
  preview_player.stop()
  preview_player.queue_free()
 preview_player=null
 if is_instance_valid(soundtrack) and soundtrack.battle_id==0: MIX.duck(0.0)

func _exit_tree():
 if is_instance_valid(soundtrack): soundtrack.leave_menu(self)


func backup_text() -> String:
 return JSON.stringify({"iron_tide":2,"opened":opened,"ratings":ratings,"commander":commander,"difficulty":difficulty,"credits":credits,"research":research,"ship_levels":ship_levels,"xp":officer_xp,"bonds":bonds,"equipment":equipment,"claimed":claimed,"survival_best":survival_best,"records":{"totals":record_totals,"stages":record_stages}})

# Imported JSON numbers are floats. Require finite integer values and bounded
# key spaces before touching any live progress, including historical records.
func bounded_integer(value: Variant, lo: int, hi: int) -> bool:
 return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and float(value)>=lo and float(value)<=hi

func valid_stage_key(key: Variant) -> bool:
 if not key is String: return false
 var parts: PackedStringArray=key.split(":")
 if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return false
 var diff: int=int(parts[0])
 var st: int=int(parts[1])
 return diff>=0 and diff<3 and st>=1 and st<=GAME.MAX_STAGE and key=="%d:%d"%[diff,st]

func valid_backup(data: Variant) -> bool:
 if not data is Dictionary or not bounded_integer(data.get("iron_tide"),1,2): return false
 for field in ["opened","research","ship_levels"]:
  if not data.get(field) is Array: return false
 if data.opened.size()!=3 or data.research.size()!=research.size() or data.ship_levels.size() not in [17,ship_levels.size()]: return false
 for v in data.opened:
  if not bounded_integer(v,1,GAME.MAX_STAGE): return false
 for v in data.research+data.ship_levels:
  if not bounded_integer(v,0,5): return false
 for field in ["ratings","xp","bonds","equipment","claimed"]:
  if not data.get(field) is Dictionary or data[field].size()>1000: return false
  for n in data[field].values():
   if not (n is bool and field=="claimed") and not bounded_integer(n,0,999999999): return false
 for key in data.ratings:
  if not valid_stage_key(key) or not bounded_integer(data.ratings[key],0,3): return false
 if not bounded_integer(data.get("commander"),0,EXP.OFFICERS.size()-1) or not bounded_integer(data.get("difficulty"),0,2) or not bounded_integer(data.get("credits"),0,999999999) or not bounded_integer(data.get("survival_best"),0,99999): return false
 if not data.has("records"): return data.iron_tide==1
 var history: Variant=data.records
 if not history is Dictionary or not history.get("totals") is Dictionary or not history.get("stages") is Dictionary: return false
 if history.totals.size()>RECORDS.KEYS.size() or history.stages.size()>300: return false
 for key in history.totals:
  if key not in RECORDS.KEYS or not bounded_integer(history.totals[key],0,100 if key=="highest_stage" else (300 if key=="three_star" else 999999999999)): return false
 for key in history.stages:
  if not valid_stage_key(key): return false
  var row: Variant=history.stages[key]
  if not row is Dictionary or row.size()!=4: return false
  if not bounded_integer(row.get("best_stars"),1,3) or not bounded_integer(row.get("best_time_ms"),0,999999999999) or not bounded_integer(row.get("best_score"),0,999999999999) or not bounded_integer(row.get("clears"),1,999999999999): return false
 return true

func apply_backup(data: Variant) -> bool:
 if is_instance_valid(battle) or not pending_checkpoint.is_empty() or not valid_backup(data): return false
 var before: Dictionary=JSON.parse_string(backup_text())
 var old_undo: Dictionary=undo_import.duplicate(true)
 copy_backup_data(data)
 undo_import=before
 if write_save(): return true
 copy_backup_data(before)
 undo_import=old_undo
 return false

func restore_last_import() -> bool:
 if is_instance_valid(battle) or not pending_checkpoint.is_empty() or not valid_backup(undo_import): return false
 var before: Dictionary=JSON.parse_string(backup_text())
 var old_undo: Dictionary=undo_import.duplicate(true)
 copy_backup_data(old_undo)
 undo_import={}
 if write_save(): return true
 copy_backup_data(before)
 undo_import=old_undo
 return false

func copy_backup_data(data: Dictionary):
 for i in range(3): opened[i]=clampi(int(data.opened[i]),1,100)
 for i in range(research.size()): research[i]=clampi(int(data.research[i]),0,5)
 for i in range(ship_levels.size()): ship_levels[i]=clampi(int(data.ship_levels[i]),0,5) if i<data.ship_levels.size() else 0
 ratings=data.ratings.duplicate(true)
 officer_xp=data.xp.duplicate(true)
 bonds=data.bonds.duplicate(true)
 equipment=data.equipment.duplicate(true)
 claimed=data.claimed.duplicate(true)
 commander=clampi(int(data.commander),0,EXP.OFFICERS.size()-1)
 if highest_unlock()<EXP.unlocked_at(commander): commander=0
 difficulty=clampi(int(data.difficulty),0,2)
 credits=clampi(int(data.credits),0,999999999)
 survival_best=clampi(int(data.survival_best),0,99999)
 var history: Variant=data.get("records",{})
 record_totals=RECORDS.totals(history.get("totals",{}) if history is Dictionary else {})
 record_stages=RECORDS.stages(history.get("stages",{}) if history is Dictionary else {})

func show_backup():
 screen("backup",show_system_hub)
 label_at(L10N.t("CAMPAIGN BACKUP"),48,30,1060,42)
 label_at(L10N.t("Copy your save code somewhere private. Paste a saved code here when moving installs."),50,86,1050,20,UI.DIM)
 var edit=TextEdit.new()
 edit.position=Vector2(50,146)
 edit.size=Vector2(1050,278)
 edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 edit.placeholder_text=L10N.t("Paste an Iron Tide save code here.")
 root.add_child(edit)
 var status: Label=UI.label(root,"",Rect2(51,430,1043,54),17,UI.GOLD)
 UI.fit_rect_label(status,Rect2(51,430,1043,54),backup_status,17)
 backup_status=""
 var undo: Button=btn(L10N.t("UNDO LAST IMPORT"),50,491,1050,56,confirm_undo_import.bind(status),false,"restart")
 undo.disabled=undo_import.is_empty()
 btn(L10N.t("BACK"),50,565,173,53,show_system_hub,false,"back")
 btn(L10N.t("COPY MY SAVE"),250,565,240,53,copy_backup.bind(edit,status),false,"copy")
 btn(L10N.t("PASTE"),516,565,221,53,paste_backup.bind(edit),false,"paste")
 btn(L10N.t("IMPORT SAVE"),761,565,339,53,confirm_backup.bind(edit,status),true,"import")

func copy_backup(edit: TextEdit,status: Label):
 edit.text=backup_text()
 DisplayServer.clipboard_set(edit.text)
 status.text=L10N.t("Save code copied. Keep it somewhere you can open after updating.")

func paste_backup(edit: TextEdit):
 edit.text=DisplayServer.clipboard_get()

func confirm_backup(edit: TextEdit,status: Label):
 var input: String=edit.text.strip_edges()
 if input.is_empty() or input.length()>180000:
  status.text=L10N.t("That is not a valid Iron Tide save code.")
  return
 var data: Variant=JSON.parse_string(input)
 if not valid_backup(data):
  status.text=L10N.t("That is not a valid Iron Tide save code.")
  return
 close_active_dialog()
 var confirm=ConfirmationDialog.new()
 active_dialog=confirm
 confirm.title=L10N.t("Import campaign save?")
 confirm.dialog_text=L10N.t("Import replaces progress. Your current save will be kept as an undo snapshot.")
 add_child(confirm)
 confirm.get_ok_button().text=L10N.t("OK")
 confirm.get_cancel_button().text=L10N.t("Cancel")
 confirm.get_ok_button().custom_minimum_size=Vector2(155,60)
 confirm.get_cancel_button().custom_minimum_size=Vector2(155,60)
 confirm.confirmed.connect(func():
  var ok: bool=apply_backup(data)
  close_active_dialog()
  if ok:
   backup_status=L10N.t("Campaign save restored.")
   show_backup()
  else: status.text=L10N.t("The save code is incomplete or invalid."))
 confirm.canceled.connect(confirm.queue_free)
 confirm.popup_centered(Vector2i(510,165))

func confirm_undo_import(status: Label):
 if undo_import.is_empty(): return
 close_active_dialog()
 var confirm:=ConfirmationDialog.new()
 active_dialog=confirm
 confirm.title=L10N.t("UNDO LAST IMPORT")
 confirm.dialog_text=L10N.t("Restore the save from before the last import?")
 add_child(confirm)
 confirm.get_ok_button().text=L10N.t("OK")
 confirm.get_cancel_button().text=L10N.t("Cancel")
 confirm.get_ok_button().custom_minimum_size=Vector2(155,60)
 confirm.get_cancel_button().custom_minimum_size=Vector2(155,60)
 confirm.confirmed.connect(func():
  var ok: bool=restore_last_import()
  close_active_dialog()
  if ok:
   backup_status=L10N.t("Previous save restored.")
   show_backup()
  else: status.text=L10N.t("The save code is incomplete or invalid."))
 confirm.canceled.connect(close_active_dialog)
 confirm.popup_centered(Vector2i(660,220))

func close_active_dialog():
 if is_instance_valid(active_dialog):
  active_dialog.hide()
  active_dialog.queue_free()
 active_dialog=null

func handle_back():
 if is_instance_valid(active_dialog) and active_dialog.visible:
  close_active_dialog()
  return
 if is_instance_valid(battle):
  battle.handle_back()
  return
 if back_action.is_valid():
  write_save()
  back_action.call()
 else: quit_game()

func _notification(what: int):
 if not ready_for_device: return
 match what:
  NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST: handle_back()
  NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT: write_save()
  NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN: fit_menu.call_deferred()

func _unhandled_input(event: InputEvent):
 if not is_instance_valid(battle) and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
  handle_back()
  get_viewport().set_input_as_handled()

func quit_game():
 if is_instance_valid(active_dialog) and active_dialog.visible: return
 close_active_dialog()
 var confirm=ConfirmationDialog.new()
 active_dialog=confirm
 confirm.title=L10N.t("EXIT GAME")
 confirm.dialog_text=L10N.t("Exit game?")
 add_child(confirm)
 confirm.get_ok_button().text=L10N.t("EXIT")
 confirm.get_cancel_button().text=L10N.t("Cancel")
 confirm.get_ok_button().custom_minimum_size=Vector2(155,60)
 confirm.get_cancel_button().custom_minimum_size=Vector2(155,60)
 confirm.confirmed.connect(confirm_exit)
 confirm.canceled.connect(close_active_dialog)
 confirm.popup_centered(Vector2i(440,175))

func confirm_exit():
 write_save()
 get_tree().quit()

func show_difficulty():
 screen("difficulty",show_play)
 label_at(L10N.t("SELECT DIFFICULTY"),48,45,1000,42)
 var descriptions=[L10N.t("More room to learn"),L10N.t("Standard campaign balance"),L10N.t("Stronger enemy fleet")]
 for i in range(3):
  var x: float=48.0+i*355.0
  btn(L10N.upper(DIFFICULTIES[i])+"\n"+descriptions[i]+"\n"+L10N.t("Stage %02d unlocked")%opened[i],x,170,340,185,choose_difficulty.bind(i),i==difficulty)
 label_at(L10N.t("Each difficulty tracks its own unlocked stages and star ratings."),48,402,1030,22,Color("aab9c8"))
 btn(L10N.t("BACK"),48,558,200,58,show_play,false,"back")

func choose_difficulty(i: int):
 mode="campaign"
 difficulty=i
 selected_stage=opened[i]
 page=floori(float(selected_stage-1)/10.0)
 write_save()
 show_stages()

func show_stages():
 screen("stages",show_difficulty)
 label_at(L10N.t("SELECT STAGE  /  ")+L10N.upper(DIFFICULTIES[difficulty]),38,22,1080,34)
 menu_heading(L10N.t("Stage cards show objective, stars, best time and score."),38,68,1076,47,18,UI.DIM)
 for i in range(10):
  var st: int=page*10+i+1
  var key: String="%d:%d"%[difficulty,st]
  var stars: int=clampi(int(ratings.get(key,0)),0,3)
  var locked: bool=st>opened[difficulty]
  var objective: String=L10N.t(OBJ.NAMES[OBJ.for_stage(st)])
  var title: String=L10N.t(EXP.OPERATIONS[(st-1)%10])
  var heading: String="%02d  %s"%[st,title]
  var b=btn(heading,38+(i%5)*216,120+(i/5)*165,204,154,choose_stage.bind(st),st==selected_stage)
  b.disabled=locked
  b.set_meta("stage",st)
  b.tooltip_text=heading+" / "+objective
  # The click target stays a single button. Independent fitted labels keep
  # four information lines readable on the Godot 4.3 Korean font.
  for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color","font_hover_pressed_color"]:
   b.add_theme_color_override(state,Color.TRANSPARENT)
  var history: Dictionary=record_stages.get(key,{})
  var details: String="—" if history.is_empty() else RECORDS.clock(int(history.best_time_ms))+"  ·  "+str(int(history.best_score))
  var texts: Array[String]=[heading,objective,L10N.t("LOCKED") if locked else ("★".repeat(stars)+"☆".repeat(3-stars)),details]
  for row in range(4):
   var area:=Rect2(8,3+row*37,188,36)
   var l: Label=UI.label(b,"",area,15,UI.DIM if locked else (UI.GOLD if row==2 else UI.ICE))
   UI.fit_rect_label(l,area,texts[row],15)
   l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 btn(L10N.t("PREV"),38,467,150,50,change_page.bind(-1),false,"back").disabled=page==0
 label_at(L10N.t("CH %02d  %s")%[page+1,L10N.t(EXP.CHAPTERS[page])],205,474,260,18)
 btn(L10N.t("NEXT"),478,467,150,50,change_page.bind(1),false,"next").disabled=page==9
 picture(officer_portrait(commander),725,461,76,76)
 label_at(L10N.t(EXP.OFFICERS[commander])+" / "+L10N.t(ROLES[commander%4]),813,476,320,17,Color("c8ab6d"))
 btn(L10N.t("BACK"),38,558,175,58,show_difficulty,false,"back")
 btn(L10N.t("COMMANDERS"),229,558,235,58,show_commanders_from_stages,false,"officer")
 btn(L10N.t("BRIEFING  %02d")%selected_stage,795,558,319,58,show_briefing,true,"orders")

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
 screen("commanders",show_stages if from_stages else show_fleet_hub)
 label_at(L10N.t("OFFICER ROSTER  /  %d–%d")%[officer_page*4+1,officer_page*4+4],38,24,1080,34)
 label_at(L10N.t("Recruit officers by advancing the campaign. Alternate commissions use variant portraits."),38,70,1080,18,Color("aab9c8"))
 for j in range(4):
  var i: int=officer_page*4+j
  var x: float=38.0+270.0*j
  var locked: bool=highest_unlock()<EXP.unlocked_at(i)
  picture(officer_portrait(i),x,115,250,250)
  label_at(L10N.t(EXP.OFFICERS[i]),x,369,250,18,Color("c8ab6d"))
  label_at(L10N.t("Lv %d  |  Bond %d")%[officer_level(i),int(bonds.get(str(i),0))],x,402,250,17)
  label_at(L10N.t(EXP.SKILLS[i%4]),x,433,250,16)
  btn((L10N.t("Unlock at %d")%EXP.unlocked_at(i)) if locked else (L10N.t("SELECTED") if i==commander else L10N.t("SELECT")),x,473,250,55,choose_commander.bind(i,from_stages),i==commander).disabled=locked
 btn(L10N.t("PREV"),250,558,160,58,roster_page.bind(-1,from_stages),false,"back").disabled=officer_page==0
 btn(L10N.t("NEXT"),430,558,160,58,roster_page.bind(1,from_stages),false,"next").disabled=officer_page==4
 var back: Callable=show_stages if from_stages else show_fleet_hub
 btn(L10N.t("BACK"),38,558,175,58,back,false,"back")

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
 screen("research",show_fleet_hub)
 label_at(L10N.t("RESEARCH LAB  /  %d credits")%credits,38,25,1080,34)
 label_at(L10N.t("Permanent combat bonuses. Advanced programs require Lv 3 in their parent branch."),38,70,1080,18)
 for i in range(9):
  var cost: int=100+research[i]*80+i*10
  var pre: int=EXP.prerequisite(i)
  var allowed: bool=pre<0 or research[pre]>=3
  var x: float=38+(i%3)*360
  var y: float=115+floori(float(i)/3)*135
  var text: String=L10N.t("%s  Lv %d/5\n%s")%[L10N.t(EXP.RESEARCH[i]),research[i],L10N.t("Requires ")+L10N.t(EXP.RESEARCH[pre])+L10N.t(" Lv 3") if not allowed else (L10N.t("MAX") if research[i]>=5 else L10N.t("%d credits")%cost)]
  btn(text,x,y,344,116,buy_research.bind(i)).disabled=not allowed or research[i]>=5 or credits<cost
 btn(L10N.t("BACK"),38,558,175,58,show_fleet_hub,false,"back")

func buy_research(i: int):
 var cost: int=100+research[i]*80+i*10
 var pre: int=EXP.prerequisite(i)
 if research[i]>=5 or credits<cost or (pre>=0 and research[pre]<3): return
 credits-=cost
 research[i]+=1
 write_save()
 show_research()

func show_shipyard():
 screen("shipyard",show_fleet_hub)
 label_at(L10N.t("SHIPYARD  /  %d credits")%credits,38,25,1080,34)
 label_at(L10N.t("Refit your ships for +8% hull and +5% damage per level. Construction uses credits."),38,68,1080,18)
 for slot in range(10):
  var index: int=slot+yard_page*10
  if index>=GAME.DEPLOY_IDS.size(): break
  var i: int=GAME.DEPLOY_IDS[index]
  var cost: int=90+ship_levels[i]*70+i*8
  var x: float=38+(slot%5)*216
  var y: float=115+floori(float(slot)/5)*170
  var unlocked_ship: bool=highest_unlock()>=EXP.SHIP_UNLOCK[i]
  btn(L10N.t("%s\nRefit %d/5\n%s")%[L10N.t(EXP.SHIP_CLASSES[i]),ship_levels[i],L10N.t("Preview · unlock at %d")%EXP.SHIP_UNLOCK[i] if not unlocked_ship else (L10N.t("Preview · MAX") if ship_levels[i]>=5 else L10N.t("Preview · %d credits")%cost)],x,y,204,150,show_ship_preview.bind(i))
 btn(L10N.t("BACK"),38,558,175,58,show_fleet_hub,false,"back")
 btn(L10N.t("FLEET %d/3   ▶")%(yard_page+1),915,558,198,58,toggle_yard_page,false,"fleet")

func show_ship_preview(index: int):
 var i: int=index if index in GAME.DEPLOY_IDS else GAME.DEPLOY_IDS.front()
 var d: Dictionary=GAME.DATA[i]
 screen("ship_preview",show_shipyard)
 label_at(L10N.t("FLEET DOSSIER  /  %02d")%[i+1],38,27,1076,21,UI.GOLD)
 label_at(L10N.upper(d.name),37,66,1080,40)
 var visual=PREVIEW.new()
 root.add_child(visual)
 visual.position=Vector2(38,149)
 visual.size=Vector2(580,305)
 visual.setup(i,d)
 var info=UI.slab(root,Rect2(652,149,461,305),UI.PANEL,UI.LINE,8)
 UI.label(info,L10N.upper(GAME.ROLE[i]),Rect2(20,15,411,28),21,UI.GOLD)
 var counters: Array=[L10N.t("Light ships; cheap first screen."),L10N.t("Subs and early air contacts."),L10N.t("Submarines; pairs well with sonar screens."),L10N.t("Aircraft and lighter surface groups."),L10N.t("Heavy surface ships; escort against aircraft."),L10N.t("Brings air strikes from behind the line."),L10N.t("Heavy surface ships; avoid sonar screens."),L10N.t("Heavy surface ships; harder to reveal."),L10N.t("Submarines; protect it from enemy fighters."),L10N.t("Bombers and helicopters."),L10N.t("Submarines; fast screen for heavies."),L10N.t("Heavy hulls; fragile without cover."),L10N.t("Repairs one nearby damaged friendly ship."),L10N.t("Longer-range air defense against bombers and other aircraft."),L10N.t("Wide drops against clustered surface ships."),L10N.t("Single-target drops against heavy ships."),L10N.t("Harbor siege; keep friendly air cover."),L10N.t("Convoy cargo transport."),L10N.t("Cheap close-range air cover; weak against ships."),L10N.t("Fast arrival and sustained fire on light surface craft."),L10N.t("Surface and air support. Cannot reveal submerged contacts."),L10N.t("Makes a low pass, then sends a torpedo across the water.")]
 var use: Label=UI.label(info,"",Rect2(20,61,418,70),19,UI.WHITE)
 use.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 use.size=Vector2(418,70)
 use.text=counters[i]
 UI.label(info,L10N.t("HULL %d   /   BUILD %.1fs")%[int(d.hp),d.build],Rect2(20,156,411,25),18,UI.ICE)
 UI.label(info,L10N.t("COST $%d   /   REFIT %d/5")%[int(d.cost),ship_levels[i]],Rect2(20,199,411,25),18,UI.DIM)
 UI.label(info,L10N.t("CAMPAIGN UNLOCK: STAGE %02d")%EXP.SHIP_UNLOCK[i],Rect2(20,244,411,25),17,UI.GOLD)
 btn(L10N.t("SHIPYARD"),38,556,182,58,show_shipyard,false,"shipyard")
 var selection: int=GAME.DEPLOY_IDS.find(i)
 btn(L10N.t("PREVIOUS"),253,556,176,58,show_ship_preview.bind(GAME.DEPLOY_IDS[posmod(selection-1,GAME.DEPLOY_IDS.size())]),false,"back")
 btn(L10N.t("NEXT SHIP"),452,556,176,58,show_ship_preview.bind(GAME.DEPLOY_IDS[posmod(selection+1,GAME.DEPLOY_IDS.size())]),false,"next")
 var price: int=90+ship_levels[i]*70+i*8
 btn(L10N.t("REFIT  /  %d CREDITS")%price,778,556,335,58,refit.bind(i),true,"refit").disabled=highest_unlock()<EXP.SHIP_UNLOCK[i] or ship_levels[i]>=5 or credits<price

func toggle_yard_page():
 yard_page=(yard_page+1)%3
 show_shipyard()

func refit(i: int):
 var cost: int=90+ship_levels[i]*70+i*8
 if ship_levels[i]>=5 or credits<cost: return
 credits-=cost
 ship_levels[i]+=1
 write_save()
 show_ship_preview(i)

func show_dorm():
 screen("dorm",show_fleet_hub)
 var key: String=str(commander)
 picture(officer_portrait(commander),38,94,400,400)
 label_at(L10N.t("DORMITORY  /  OFFICER PROFILE"),38,25,1080,34)
 label_at(L10N.t(EXP.OFFICERS[commander])+"  /  "+L10N.t(ROLES[commander%4]),474,105,660,27,Color("c8ab6d"))
 label_at(L10N.t("Level %d  •  XP %d  •  Bond %d/100")%[officer_level(commander),int(officer_xp.get(key,0)),int(bonds.get(key,0))],474,155,660,23)
 label_at(L10N.t("Equipment Lv %d/5  •  Credits %d")%[int(equipment.get(key,0)),credits],474,198,660,21)
 var dialogue=label_at(notice if notice!="" else L10N.t("Thank you for your support. Let's keep our fleet ready."),474,244,630,21)
 dialogue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 dialogue.size=Vector2(630,75)
 btn(L10N.t("GIFT  /  40 credits"),474,340,300,58,gift,false,"gift").disabled=credits<40 or int(bonds.get(key,0))>=100
 btn(L10N.t("TRAIN  /  60 credits"),788,340,300,58,train,false,"train").disabled=credits<60 or officer_level(commander)>=30
 btn(L10N.t("EQUIP  /  100 credits"),474,413,300,58,equip,false,"shield").disabled=credits<100 or int(equipment.get(key,0))>=5
 btn(L10N.t("PERSONAL STORY"),788,413,300,58,personal_story,false,"book").disabled=int(bonds.get(key,0))<10
 btn(L10N.t("BACK"),38,558,175,58,show_fleet_hub,false,"back")

func gift():
 var k=str(commander)
 if credits<40 or int(bonds.get(k,0))>=100: return
 credits-=40
 bonds[k]=mini(100,int(bonds.get(k,0))+5)
 notice=L10N.t("A thoughtful gift. I'll treasure it.")
 write_save()
 show_dorm()
func train():
 if credits<60 or officer_level(commander)>=30: return
 credits-=60
 var k=str(commander)
 officer_xp[k]=int(officer_xp.get(k,0))+100
 notice=L10N.t("Training complete. Ready for the next operation.")
 write_save()
 show_dorm()
func equip():
 var k=str(commander)
 if credits<100 or int(equipment.get(k,0))>=5: return
 credits-=100
 equipment[k]=int(equipment.get(k,0))+1
 notice=L10N.t("Equipment refit complete. Fleet damage increased.")
 write_save()
 show_dorm()
func personal_story():
 if int(bonds.get(str(commander),0))<10: return
 mode="story"
 selected_stage=mini(opened[difficulty],5+commander*3)
 show_briefing()

func show_missions():
 screen("missions",show_system_hub)
 label_at(L10N.t("MISSIONS & ACHIEVEMENTS"),38,25,1080,34)
 var goals=[1,5,15,30,60,100]
 var completed: int=ratings.size()
 for i in range(goals.size()):
  var n: int=goals[i]
  var key: String="wins_"+str(n)
  var received: bool=bool(claimed.get(key,false))
  var medal: Texture2D=VISUAL.texture("ui/medal_%d"%mini(1+floori(float(i)/2.0),4))
  if medal!=null: picture(medal,38,97+i*72,52,52).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  label_at(L10N.t("Clear %d operations  (%d/%d)  •  Reward %d")%[n,mini(completed,n),n,100+n*5],100,102+i*72,740,22)
  btn(L10N.t("CLAIMED") if received else L10N.t("CLAIM"),850,97+i*72,230,53,claim.bind(n),false,"check").disabled=received or completed<n
 btn(L10N.t("BACK"),38,558,175,58,show_system_hub,false,"back")

func claim(n: int):
 var key: String="wins_"+str(n)
 if ratings.size()<n or bool(claimed.get(key,false)): return
 claimed[key]=true
 award_credits(100+n*5)
 write_save()
 show_missions()

func show_sandbox():
 screen("sandbox",show_play)
 label_at(L10N.t("PRACTICE"),48,38,1050,48,UI.GOLD)
 label_at(L10N.t("All ships unlocked. No practice battle changes your campaign."),50,119,1030,24,UI.DIM)
 btn(L10N.t("OPEN BATTLE"),50,200,325,148,show_skirmishes,true,"play")
 btn(L10N.t("OBJECTIVE DRILLS"),400,200,325,148,show_objective_drills,false,"target")
 btn(L10N.t("FLAGSHIP DRILLS"),750,200,325,148,show_boss_drills,false,"fleet")
 btn(L10N.t("CLASSIC OPENINGS"),50,371,1025,112,show_classic_openings,true,"trophy")
 btn(L10N.t("BACK"),50,548,178,61,show_play,false,"back")

func show_skirmishes():
 screen("skirmishes",show_sandbox)
 label_at(L10N.t("OPEN BATTLE"),48,38,1050,48,UI.GOLD)
 label_at(L10N.t("Free builds, instant deployments, and an invulnerable harbor."),50,119,1030,23,UI.DIM)
 btn(L10N.t("HARBOR"),50,194,510,112,launch_sandbox.bind(1),true,"harbor")
 btn(L10N.t("AIR & SUB RAID"),586,194,510,112,launch_sandbox.bind(12),false,"air")
 btn(L10N.t("LATE FLEET"),50,336,510,112,launch_sandbox.bind(40),false,"fleet")
 btn(L10N.t("PROJECTILE DRILL"),586,336,510,112,launch_sandbox.bind(9,true),false,"target")
 btn(L10N.t("BACK"),50,548,178,61,show_sandbox,false,"back")

func show_objective_drills():
 screen("objectives",show_sandbox)
 label_at(L10N.t("OBJECTIVE DRILLS"),48,38,1050,48,UI.GOLD)
 label_at(L10N.t("Practice a mission or watch a damaged ship return for repairs."),50,119,1030,23,UI.DIM)
 btn(L10N.t("CONVOY ESCORT"),50,201,510,135,launch_drill.bind(2,OBJ.CONVOY),true,"shield")
 btn(L10N.t("NIGHT RAID"),586,201,510,135,launch_drill.bind(6,OBJ.NIGHT),false,"moon")
 btn(L10N.t("HARBOR REPAIR"),50,357,510,135,launch_drill.bind(7,OBJ.REPAIR),false,"refit")
 btn(L10N.t("FLEET HANDLING"),586,357,510,135,launch_fleet_drill,false,"fleet")
 btn(L10N.t("BACK"),50,548,178,61,show_sandbox,false,"back")

func show_boss_drills():
 screen("boss_drills",show_sandbox)
 label_at(L10N.t("FLAGSHIP DRILLS"),50,48,1020,41,UI.GOLD)
 label_at(L10N.t("Practice each bespoke encounter without changing your campaign."),50,108,1020,21,UI.DIM)
 btn(L10N.t("CLASSIC FLAGSHIPS  /  12 ENCOUNTERS"),50,363,1025,79,show_classic_drills,true,"trophy")
 for k in range(3):
  var code: int=k+1
  btn(L10N.upper(ENCOUNTER.NAMES[code]),50+k*350,240,325,92,launch_boss_drill.bind(code),true)
 btn(L10N.t("BACK"),50,549,178,57,show_sandbox,false,"back")

func show_classic_openings():
 screen("classic_openings",show_sandbox)
 label_at(L10N.t("CLASSIC OPENINGS"),50,31,1030,42,UI.GOLD)
 label_at(L10N.t("Six full battles. Earn coins, build a fleet, and draw out the flagship."),50,104,1050,22,UI.DIM)
 for index in range(OPENINGS.STAGES.size()):
  var title: String="%02d  %s"%[index+1,L10N.t(CLASSIC.BOSSES[index].name)]
  var x: float=50+index%3*350
  var y: float=160+floori(float(index)/3.0)*168
  btn(title,x,y,325,86,launch_classic_opening.bind(index),index==0,"fleet")
  var note: Label=label_at(L10N.t(OPENINGS.STAGES[index].note),x+7,y+94,307,17,UI.ICE)
  note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  note.size=Vector2(307,68)
 label_at(L10N.t("Fixed Normal difficulty. Your campaign saves and unlocks stay separate."),50,506,1050,19,UI.DIM)
 btn(L10N.t("BACK"),50,553,179,58,show_sandbox,false,"back")

func launch_classic_opening(index: int):
 if OPENINGS.profile(index).is_empty(): return
 mode="classic_opening"
 classic_selection=index
 selected_stage=index+1
 show_briefing()

func show_classic_drills():
 screen("classic_drills",show_boss_drills)
 label_at(L10N.t("CLASSIC FLAGSHIPS"),50,31,1030,42,UI.GOLD)
 label_at(L10N.t("Twelve enemy flagships in original stage order. Iron Tide ships and rules."),50,85,1020,21,UI.DIM)
 for k in range(CLASSIC.BOSSES.size()):
  var title: String="%02d  %s"%[k+1,L10N.t(CLASSIC.BOSSES[k].name)]
  btn(title,50+(k%4)*270,159+floori(float(k)/4)*113,246,90,launch_classic_drill.bind(k),k==11)
 btn(L10N.t("BACK"),50,553,179,58,show_boss_drills,false,"back")

func launch_classic_drill(index: int):
 mode="hacked"
 drill=OBJ.SIEGE
 drill_fleet=false
 encounter_drill=ENCOUNTER.STOCK
 classic_selection=index
 selected_stage=index+1
 show_briefing()

func selected_classic() -> int:
 if mode in ["hacked","classic_opening"]: return classic_selection
 if mode=="campaign" and selected_mission()==OBJ.SIEGE: return CLASSIC_STAGES.find(selected_stage)
 return -1

func launch_boss_drill(code: int):
 mode="hacked"
 classic_selection=-1
 drill=OBJ.SIEGE
 drill_fleet=false
 encounter_drill=code
 selected_stage=[4,9,19][code-1]
 show_briefing()

func launch_fleet_drill():
 mode="hacked"
 classic_selection=-1
 encounter_drill=ENCOUNTER.STOCK
 drill=OBJ.SIEGE
 drill_fleet=true
 selected_stage=7
 start_battle()

func launch_drill(st: int,new_mission: int):
 mode="hacked"
 classic_selection=-1
 encounter_drill=ENCOUNTER.STOCK
 drill_fleet=false
 drill=new_mission
 selected_stage=st
 show_briefing()

func launch_sandbox(st: int, projectile_preview: bool=false):
 pending_projectile_drill=projectile_preview
 mode="hacked"
 classic_selection=-1
 encounter_drill=ENCOUNTER.STOCK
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

func selected_encounter() -> int:
 if mode=="campaign": return ENCOUNTER.for_stage(selected_stage)
 if mode=="hacked": return encounter_drill
 return ENCOUNTER.STOCK

func briefing_back() -> Callable:
 if mode=="story": return show_dorm
 if mode=="classic_opening": return show_classic_openings
 if mode=="hacked":
  if classic_selection>=0: return show_classic_drills
  if encounter_drill!=ENCOUNTER.STOCK: return show_boss_drills
  if drill!=OBJ.SIEGE: return show_objective_drills
  return show_sandbox
 return show_stages

func show_briefing():
 screen("briefing",briefing_back())
 var art: Texture2D=VISUAL.texture("campaign/art_%d"%posmod(EXP.chapter(selected_stage),3),"webp")
 if art!=null: bridge.texture=art
 var st=selected_stage
 var objective: int=selected_mission()
 var classic: int=selected_classic()
 var headline: String=L10N.t("CLASSIC STAGE %02d")%st if mode=="classic_opening" else L10N.t("OPERATION %02d  /  %s")%[st,EXP.operation(st)]
 label_at(headline,38,30,1080,38)
 UI.slab(root,Rect2(34,102,359,359),UI.PANEL,UI.LINE,7)
 picture(officer_portrait(commander),38,106,350,350)
 UI.slab(root,Rect2(410,103,704,416),Color(.035,.09,.13,.95),UI.LINE,8)
 label_at(L10N.t(EXP.OFFICERS[commander])+"  /  "+L10N.t(ROLES[commander%4]),38,467,367,17,UI.GOLD).clip_text=true
 label_at(L10N.t("TARGET FLAGSHIP") if objective==OBJ.SIEGE else L10N.t("MISSION OBJECTIVE"),430,113,680,18,Color("aab9c8"))
 var target_name: String=L10N.t(CLASSIC.BOSSES[classic].name) if classic>=0 else ENCOUNTER.title_for(selected_encounter(),EXP.flagship(st))
 label_at(target_name if objective==OBJ.SIEGE else L10N.t(OBJ.NAMES[objective]),430,146,680,36,Color("c8ab6d"))
 label_at(L10N.t("Difficulty: Normal  /  Classic") if mode=="classic_opening" else L10N.t("Difficulty: ")+L10N.t(DIFFICULTIES[difficulty])+(L10N.t("  /  Practice") if mode=="hacked" else ""),430,210,680,24)
 label_at(L10N.t("INCOMING BRIEFING"),430,264,650,17,Color("aab9c8"))
 var passage: String=L10N.t(CLASSIC.BOSSES[classic].flavor) if classic>=0 else L10N.t(ENCOUNTER.TIPS.get(selected_encounter(),OBJ.briefing(objective)))
 if mode=="classic_opening": passage=L10N.t(OPENINGS.STAGES[classic].note)+L10N.t(" Break through the harbor defenses to draw out ")+target_name+"."
 var briefing_text: String=passage+"\n\n"+L10N.t(ABILITIES[commander%4])
 briefing_label=label_at("",430,303,670,22)
 briefing_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 briefing_label.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
 briefing_label.size=Vector2(670,190)
 briefing_label.text=briefing_text
 briefing_label.visible_characters=0
 typing_clock=0.13
 briefing_label.mouse_filter=Control.MOUSE_FILTER_STOP
 briefing_label.gui_input.connect(briefing_tap)
 btn(L10N.t("BACK"),38,558,175,58,briefing_back(),false,"back")
 skip_button=btn(L10N.t("SHOW TEXT"),552,558,223,58,skip_typing)
 btn(L10N.t("START BATTLE"),795,558,319,58,start_battle,true,"play")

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

func start_battle(save_initial: bool=true):
 if is_instance_valid(battle): return
 if mode=="campaign" and selected_stage>opened[difficulty]: return
 skip_typing()
 stop_preview()
 discard_menu_demo()
 root.hide()
 battle=BATTLE.instantiate() as GAME
 battle.configured=true
 battle.stage=selected_stage
 battle.difficulty=0 if mode=="training" else difficulty
 battle.commander=commander
 battle.stage_title=EXP.operation(selected_stage)
 var encounter: int=selected_encounter()
 var classic: int=selected_classic()
 battle.classic_index=classic
 if mode=="classic_opening":
  battle.classic_pacing=OPENINGS.profile(classic)
  battle.difficulty=1
 battle.classic_drill=mode=="hacked" and classic>=0
 battle.boss_name=L10N.t(CLASSIC.BOSSES[classic].name) if classic>=0 else ENCOUNTER.title_for(encounter,EXP.flagship(selected_stage))
 battle.boss_kind=CLASSIC.BOSSES[classic].kind if classic>=0 else ENCOUNTER.HULLS.get(encounter,boss_for(selected_stage))
 battle.encounter=encounter
 battle.boss_drill=mode=="hacked" and encounter!=ENCOUNTER.STOCK
 battle.mix=audio_mix.duplicate()
 battle.enemy_bias=profile(selected_stage)
 battle.research=research.duplicate()
 battle.ship_levels=ship_levels.duplicate()
 battle.officer_bonus=0.02*(officer_level(commander)-1)+0.04*int(equipment.get(str(commander),0))
 if mode=="classic_opening":
  battle.research.fill(0)
  battle.ship_levels.fill(0)
  battle.officer_bonus=0.0
 battle.campaign_run=mode=="campaign"
 battle.survival=mode=="survival"
 battle.endless_best=maxi(survival_best,record_totals.survival_wave)
 battle.training=mode=="training"
 battle.hacked_mode=mode=="hacked"
 battle.fleet_drill=mode=="hacked" and drill_fleet
 battle.projectile_drill=mode=="hacked" and pending_projectile_drill
 pending_projectile_drill=false
 battle.mission=selected_mission()
 battle.muted=muted
 battle.low_power=low_power
 battle.haptics_enabled=haptics_enabled
 battle.reduced_effects=reduced_effects
 battle.checkpoint_requested.connect(write_save)
 battle.simple_controls=simple_controls or battle.training
 battle.radio_enabled=officer_tips
 battle.controls_changed.connect(set_controls_preference)
 battle.tips_changed.connect(set_tips_preference)
 if mode not in ["hacked","training","classic_opening"]:
  battle.survival_done.connect(record_survival)
  battle.battle_won.connect(record_win)
  battle.battle_finished.connect(record_finished)
 battle.next_operation_requested.connect(request_next_operation.bind(battle))
 battle.menu_requested.connect(leave_battle)
 add_child(battle)
 if save_initial: write_save()

func set_controls_preference(simple: bool):
 simple_controls=simple
 write_save()

func set_tips_preference(enabled: bool):
 officer_tips=enabled
 write_save()

func award_credits(amount: int):
 credits+=amount
 record_totals.credits+=amount

func record_finished(report: Dictionary):
 if not is_instance_valid(battle): return
 if mode=="survival":
  # Pre-v3.6 survival_best may exceed the records field; compare to the
  # run's starting personal best, before survival_done grants credits.
  record_totals.survival_wave=maxi(record_totals.survival_wave,battle.endless_best)
 battle.record_flags=RECORDS.record(record_totals,record_stages,report,mode)
 if mode=="survival":
  battle.endless_best=maxi(battle.endless_best,record_totals.survival_wave)
 battle.next_operation_allowed=mode=="campaign" and report.won and report.stage<GAME.MAX_STAGE and opened[report.difficulty]>=report.stage+1

func request_next_operation(source: GAME):
 finish_next_operation.call_deferred(source)

func finish_next_operation(source: GAME):
 if not is_instance_valid(source) or source!=battle or mode!="campaign" or not source.can_next_operation(): return
 var next: int=source.stage+1
 var diff: int=source.difficulty
 if next>opened[diff]: return
 commander=source.commander
 difficulty=diff
 selected_stage=next
 page=(next-1)/10
 remove_child(source)
 source.queue_free()
 battle=null
 start_battle()
 write_save()

func record_survival(waves: int):
 survival_best=maxi(survival_best,waves)
 award_credits(waves*20)
 write_save()

func record_win(st: int, diff: int, stars: int):
 award_credits(60+st*3+stars*15)
 var officer_key: String=str(commander)
 officer_xp[officer_key]=int(officer_xp.get(officer_key,0))+40+stars*10
 bonds[officer_key]=mini(100,int(bonds.get(officer_key,0))+1)
 if mode=="story":
  notice=L10N.t("Personal mission complete. Thank you, Commander.")
  write_save()
  return
 var key="%d:%d"%[diff,st]
 ratings[key]=maxi(int(ratings.get(key,0)),stars)
 opened[diff]=mini(100,maxi(opened[diff],st+1))
 write_save()

func leave_battle():
 # Defer removal because the request originates from the battle's own signal.
 finish_leave_if_current.call_deferred(battle)

func finish_leave_if_current(source: GAME):
 if is_instance_valid(source) and source==battle: finish_leave()

func finish_leave():
 if not is_instance_valid(battle): return
 remove_child(battle)
 battle.queue_free()
 battle=null
 write_save(false)
 DEVICE.menu_idle()
 soundtrack.set_settings(audio_mix,muted)
 if mode=="classic_opening":
  show_classic_openings()
  return
 if mode=="hacked":
  if classic_selection>=0: show_classic_drills()
  else: show_sandbox()
  return
 if mode=="survival":
  show_endless()
  return
 if mode=="training":
  show_play()
  return
 if mode=="story":
  mode="campaign"
  show_dorm()
  return
 selected_stage=mini(opened[difficulty],selected_stage+1) if int(ratings.get("%d:%d"%[difficulty,selected_stage],0))>0 else selected_stage
 page=floori(float(selected_stage-1)/10.0)
 show_stages()

func show_help():
 screen("help",show_system_hub)
 label_at(L10N.t("HOW TO PLAY"),38,35,1080,40)
 var instructions=label_at(L10N.t("1. Select a difficulty and an unlocked operation.\n2. Tap ship buttons to spend resources and queue units.\n3. Upgrade income, production, storage, repairs and base defenses.\n4. Counter surface ships, submarines and aircraft with suitable units.\n5. Use your commander's skill when ready (45-second cooldown).\n6. Follow the briefing: sink the flagship, escort transports, or defend the harbor.\n7. Win to unlock the next stage. Preserve base HP to earn up to three stars.\n\nDrag the battlefield or use the slider to scroll. Pause and 2x speed are available."),38,107,1060,24)
 instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 instructions.size=Vector2(1060,420)
 btn(L10N.t("BACK"),38,558,175,58,show_system_hub,false,"back")
