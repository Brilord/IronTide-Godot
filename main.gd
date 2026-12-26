extends Node2D
const L10N=preload("res://localization.gd")
const DEVICE=preload("res://device_policy.gd")
const FEEDBACK=preload("res://battle_feedback.gd")
const CHECKPOINT=preload("res://battle_checkpoint.gd")
const ENDLESS=preload("res://endless.gd")
var saved_checkpoint: Dictionary={}
var checkpoint_button: Button
var safety_cover: ColorRect
var safety_heading: Label
var safety_message: Label
var safety_confirm: Button
var safety_cancel: Button
var safety_kind=""
var safety_was_paused=false
signal checkpoint_requested
signal battle_finished(report: Dictionary)
signal next_operation_requested
const RECORDS=preload("res://record_store.gd")
var feedback=FEEDBACK.new()
const POLISH=preload("res://combat_polish.gd")
var polish=POLISH.new()
var haptics_enabled=true
var reduced_effects=false
var keep_awake_requested=false
var feedback_live=false
var safe_refresh=0.0
var restart_completed=false

# Independent reconstruction: values are deliberately tunable, not extracted Flash data.
const FLEET_CATALOG = preload("res://fleet_catalog.gd")
const COMBAT_RULES = preload("res://combat_rules.gd")
const DIRECTOR=preload("res://enemy_director.gd")
var squadron_adapted=false
var enemy_response=""
var adapted_waves=0
const BATTLE_SIM = preload("res://battle_simulation.gd")
const ADVICE=preload("res://battle_advice.gd")
const FRAME_CHECK=preload("res://battle_frame_check.gd")
var battle_advice=ADVICE.new()
var frame_check=FRAME_CHECK.new()
var debrief_badge: TextureRect
var frame_panel: Panel
var frame_note: Label
var frame_inputs: Label
var frame_load: Label
const BATTLE_HUD = preload("res://battle_hud.gd")
const BATTLE_VIEW = preload("res://battle_view.gd")
const VISUAL = preload("res://visual_pack.gd")

const W = 1152.0
const FIELD = 2600.0
const SEA = 330.0
# The harbor art is 175px wide. Use its front edge for horizontal weapon range.
const BASE_HALF_WIDTH := 76.0
const SIEGE_ZONE := 650.0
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
var field_drag: Control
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
const BUBBLE=preload("res://officer_bubble.gd")
const BEGINNER=preload("res://beginner_ui.gd")
const INSPECT=preload("res://unit_inspector.gd")
const WRECKS=preload("res://wreck_effects.gd")
var inspect_uid=-1
var inspect_panel: Panel
var inspect_title: Label
var inspect_status: Label
var simple_controls=true
var recommended_kind=-1
var layout_button: Button
var menu_orders: Button
signal controls_changed(simple: bool)
signal tips_changed(enabled: bool)
const NAV = preload("res://fleet_motion.gd")
const ENCOUNTER=preload("res://encounters.gd")
const CLASSIC=preload("res://classic_roster.gd")
var classic_index=-1
var classic_drill=false
var classic_pacing: Dictionary={}
var defense_counts=[0,0,0,0,0]
var defense_cool=[0.0,0.0,0.0,0.0,0.0]
var defense_buttons: Array[Button]=[]
const EFFECT_LIMIT=9
const FAST_KEYS=["rapid","cannon","flak"]
var mix: Array=[.72,.90]
var ambience: AudioStreamPlayer
var engines: AudioStreamPlayer
var effect_slots: Array[AudioStreamPlayer2D]=[]
var effect_priority: Array[int]=[]
var last_cues: Dictionary={}
var mix_duck=0.0
var soundtrack: Node
var app_suspended=false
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
var range_selected: int=-1
const SHOT_RANGE=preload("res://projectile_range.gd")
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
var harbor_upgrades_tab: Button
var harbor_defenses_tab: Button
var harbor_page_group:=ButtonGroup.new()
var harbor_pulse_card: Button
var harbor_pulse_overlay: Panel
var harbor_pulse_time:=0.0
var harbor_pulse_duration:=0.0
var dock_caption: Label
var queue_caption: Label
var fleet_notice := ""
var fleet_notice_time := 0.0
var wave_button: Button
var dock_harbor=false
var harbor_defenses=false
var upgrade_page:=0
var upgrade_window: Control
var upgrade_strip: Control
var upgrade_prev: Button
var upgrade_next: Button
var upgrade_page_label: Label
var upgrade_press:=false
var upgrade_drag:=false
var upgrade_origin:=Vector2.ZERO
var upgrade_pressed_card:=-1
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
var battle_ships_lost=0
var battle_coins_earned=0.0
var debrief_stat_labels: Array[Label]=[]
var debrief_record: Label
var debrief_next: Button
var debrief_complete: Label
var report_emitted=false
var record_flags: Array[String]=[]
var campaign_run=false
var next_operation_allowed=false
var home_meter: ProgressBar
var enemy_meter: ProgressBar
var warn_base=false
var warn_air=false
var air_seen_at=-99.0
const HARBOR = preload("res://harbor.gd")
const HARBOR_CONTROLS=preload("res://harbor_controls.gd")
const HULL_CODE = FLEET_CATALOG.HULL_CODE
const ROLE = FLEET_CATALOG.ROLE
const SQUADRONS = ENDLESS.SQUADRONS
signal survival_done(waves: int)
var survival = false
var wave_number = 1
var wave_phase: int=0
var wave_timer: float=0.0
var wave_queue: Array[int]=[]
var endless_bosses: int=0
var endless_boss_uid: int=-1
var endless_warning_timer: float=0.0
var endless_best: int=0
var endless_panel: Panel
var endless_title: Label
var endless_bar: ProgressBar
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
const DATA = FLEET_CATALOG.DATA
const DEPLOY_IDS = FLEET_CATALOG.DEPLOY_IDS
const DEFENSES = FLEET_CATALOG.DEFENSES
const UPGRADES=preload("res://harbor_upgrades.gd")
const MAX_LV=UPGRADES.MAX_LV
const UPGRADE_NAMES=UPGRADES.NAMES
const UNLOCK = EXP.SHIP_UNLOCK
const FX_SHELL = FLEET_CATALOG.FX_SHELL
const FX_TORPEDO = FLEET_CATALOG.FX_TORPEDO
const FX_BOMB = FLEET_CATALOG.FX_BOMB
const FX_TRACER = FLEET_CATALOG.FX_TRACER
const FX_FLAK = FLEET_CATALOG.FX_FLAK
const FX_DEPTH = FLEET_CATALOG.FX_DEPTH
const FX_MACHINE_GUN = FLEET_CATALOG.FX_MACHINE_GUN
const FX_SPLASH = FLEET_CATALOG.FX_SPLASH
const FX_DECK_BLAST = FLEET_CATALOG.FX_DECK_BLAST
const FX_AIR_TORP = FLEET_CATALOG.FX_AIR_TORP
const FX_ROCKET = FLEET_CATALOG.FX_ROCKET
const AA_BOAT = FLEET_CATALOG.AA_BOAT
const HOVERCRAFT = FLEET_CATALOG.HOVERCRAFT
const ATTACK_HELI = FLEET_CATALOG.ATTACK_HELI
const TORPEDO_BOMBER = FLEET_CATALOG.TORPEDO_BOMBER
const FORTRESS = FLEET_CATALOG.FORTRESS
const AIRSHIP = FLEET_CATALOG.AIRSHIP
const SUB_FORTRESS = FLEET_CATALOG.SUB_FORTRESS
const LEVEL_BOMBER = FLEET_CATALOG.LEVEL_BOMBER
const DIVE_BOMBER = FLEET_CATALOG.DIVE_BOMBER
const MONITOR = FLEET_CATALOG.MONITOR
const TRANSPORT = FLEET_CATALOG.TRANSPORT
const ROSTER_SIZE = FLEET_CATALOG.ROSTER_SIZE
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
const SONAR_REACH = FLEET_CATALOG.SONAR_REACH
const SONAR_TICK = FLEET_CATALOG.SONAR_TICK
# Sprite-space mounts (x toward the bow, y up from the waterline).
const MOUNTS = FLEET_CATALOG.MOUNTS
var hacked_mode = false
var sonar_timer = 0.0
var muzzle_glows: Array[Dictionary] = []
const MAX_PROJECTILES = 520
const MAX_DRAW_IMPACTS = 140
const SHOT_SPEED = FLEET_CATALOG.SHOT_SPEED
const SUPPORT_KIND = FLEET_CATALOG.SUPPORT_KIND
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
var lv: Array[int] = UPGRADES.zeros()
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
var paused = false:
 set(value):
  paused=value
  sync_audio_pause()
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
 get_tree().set_quit_on_go_back(false)
 get_tree().set_auto_accept_quit(false)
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

func art_source_path(key: String, ext: String="png") -> String:
 return VISUAL.art_path(key,ext)

func load_art(key: String, ext: String="png", on_water: bool=false):
 textures[key] = load(art_source_path(key,ext))
 textures[key+"_enemy"] = textures[key] if key=="convoy" else load(art_source_path(key+"_enemy",ext))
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
 field_drag=Control.new()
 field_drag.name="BattlefieldDrag"
 field_drag.position=Vector2(0,78)
 field_drag.size=Vector2(W,325)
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
 portrait.texture = VISUAL.texture("crew/commander_%d"%commander,"webp")
 if portrait.texture==null: portrait.texture=load("res://assets/commander_%d.webp" % commander)
 portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
 layer.add_child(portrait)
 radio_button=button(layer,Vector2(12,8),Vector2(66,60),"",toggle_radio)
 radio_button.add_theme_stylebox_override("normal",UI.frame(Color(0,0,0,0),UI.TEAL,4))
 radio_button.add_theme_stylebox_override("hover",UI.frame(Color(.14,.34,.40,.18),UI.TEAL,4))
 radio_button.add_theme_stylebox_override("pressed",UI.frame(Color(.14,.34,.40,.30),UI.GOLD,4))
 var tips_caption=UI.label(layer,L10N.t("TIPS"),Rect2(18,48,56,18),10,UI.WHITE)
 tips_caption.add_theme_constant_override("outline_size",4)
 tips_caption.add_theme_color_override("font_outline_color",UI.INK)
 radio_button.add_theme_font_size_override("font_size",10)
 radio_button.tooltip_text=L10N.t("Show or hide officer tips")
 skill_button=button(layer,Vector2(745,8),Vector2(125,60),L10N.t("Skill"),use_skill,"skill")
 UI.action(skill_button,true,true)
 order_toggle=button(layer,Vector2(878,8),Vector2(94,60),L10N.t("Orders"),open_orders,"orders")
 pause_button=button(layer,Vector2(980,8),Vector2(77,60),L10N.t("Pause"),toggle_pause,"pause")
 more_toggle=button(layer,Vector2(1065,8),Vector2(75,60),L10N.t("More"),open_more,"more")
 var dock_backdrop: Panel=UI.slab(layer,Rect2(0,462,W,186),Color("0c1d2b"),UI.LINE,0)
 dock_backdrop.mouse_filter=Control.MOUSE_FILTER_STOP
 fleet_tab=button(layer,Vector2(12,469),Vector2(146,51),L10N.t("Fleet"),set_dock.bind(false),"fleet")
 harbor_tab=button(layer,Vector2(166,469),Vector2(146,51),L10N.t("Harbor"),set_dock.bind(true),"harbor")
 for tab in [fleet_tab,harbor_tab]: tab.toggle_mode=true
 dock_caption=UI.label(layer,"",Rect2(336,480,480,29),15,UI.DIM)
 dock_caption.clip_text=true
 queue_caption=UI.label(layer,"",Rect2(824,480,316,29),15,UI.ICE)
 queue_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 queue_caption.clip_text=true
 harbor_upgrades_tab=button(layer,Vector2(326,469),Vector2(246,57),L10N.t("Base upgrades"),set_harbor_page.bind(false),"up")
 harbor_defenses_tab=button(layer,Vector2(580,469),Vector2(310,57),L10N.t("Defenses & turret"),set_harbor_page.bind(true),"shield")
 harbor_page_group.allow_unpress=false
 for tab in [harbor_upgrades_tab,harbor_defenses_tab]:
  tab.toggle_mode=true
  tab.button_group=harbor_page_group
  HARBOR_CONTROLS.format_control(tab,tab.text,18)
 upgrade_prev=button(layer,Vector2(900,469),Vector2(80,57),L10N.t("PREV"),change_upgrade_page.bind(-1))
 upgrade_next=button(layer,Vector2(1060,469),Vector2(80,57),L10N.t("NEXT"),change_upgrade_page.bind(1))
 upgrade_page_label=UI.label(layer,"1/2",Rect2(984,469,72,57),18,UI.GOLD)
 upgrade_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 upgrade_page_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 scroll_slider = HSlider.new()
 scroll_slider.position = Vector2(121,410)
 scroll_slider.size = Vector2(910,45)
 scroll_slider.max_value = FIELD-W
 scroll_slider.step = 1
 scroll_slider.value_changed.connect(set_camera)
 UI.touch_slider(scroll_slider)
 layer.add_child(scroll_slider)
 var home_button: Button=button(layer,Vector2(12,405),Vector2(101,54),L10N.t("Home"),jump_home,"harbor")
 var enemy_button: Button=button(layer,Vector2(1039,405),Vector2(101,54),L10N.t("Enemy"),jump_enemy,"campaign")
 if training or projectile_drill:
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
 var ids: Array=fleet_ids()
 for index in range(SHOT_RANGE.CARDS.size() if projectile_drill else ids.size()):
  var i: int=ids[index]
  var x: float=0.0 if training else index*SHIP_PITCH
  var action: Callable=SHOT_RANGE.fire_card.bind(self,index) if projectile_drill else deploy.bind(i)
  var b = button(fleet_strip,Vector2(x,0),SHIP_CARD,"",action)
  # The strip resolves taps after the gesture, not the button under the finger.
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE
  b.icon = textures[DATA[i].art]
  if projectile_drill:
   var card: Array=SHOT_RANGE.CARDS[index]
   b.text="%s\n%s"%[L10N.t(card[0]),L10N.t(card[1])]
   b.tooltip_text=L10N.t(card[3])
  b.expand_icon = true
  b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
  b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
  b.alignment = HORIZONTAL_ALIGNMENT_CENTER
  b.add_theme_constant_override("icon_max_width",108)
  b.add_theme_font_size_override("font_size",14)
  if projectile_drill: UI.pictogram(b,SHOT_RANGE.CARDS[index][2],true,36)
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
  UI.pictogram(b,["flak","rocket","torpedo","shield","depth"][k],false,24)
  b.tooltip_text=L10N.t("Fixed harbor defense")
  defense_buttons.append(b)
 # Only this gesture surface receives pointer input. Native buttons cannot
 # also react to the emulated touch release (which would double-purchase).
 upgrade_window=Control.new()
 upgrade_window.position=Vector2(0,528)
 upgrade_window.size=Vector2(W,110)
 upgrade_window.clip_contents=true
 upgrade_window.mouse_filter=Control.MOUSE_FILTER_STOP
 layer.add_child(upgrade_window)
 upgrade_strip=Control.new()
 upgrade_strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
 upgrade_window.add_child(upgrade_strip)
 for i in range(UPGRADES.COUNT):
  var upgrade_card: Button=button(upgrade_strip,Vector2(12+(i%UPGRADES.PAGE_SIZE)*189,0),Vector2(181,110),"",upgrade.bind(i))
  upgrade_card.mouse_filter=Control.MOUSE_FILTER_IGNORE
  UI.pictogram(upgrade_card,UPGRADES.ICONS[i],false,24)
  upgrade_card.set_meta("upgrade_card",true)
  upgrade_card.tooltip_text=UPGRADES.description(i)
  upgrade_buttons.append(upgrade_card)
 turret_button=button(layer,Vector2(957,528),Vector2(181,110),"",buy_turret)
 UI.pictogram(turret_button,"cannon_hit",false,24)
 turret_button.tooltip_text=L10N.t("Fires at surface ships near the harbor.")
 aim_toggle=button(layer,Vector2(900,469),Vector2(240,57),L10N.t("Artillery aim"),toggle_aim,"target")
 HARBOR_CONTROLS.format_control(aim_toggle,aim_toggle.text)
 harbor_pulse_overlay=UI.slab(layer,Rect2(0,0,181,110),Color.TRANSPARENT,UI.GOLD,4)
 harbor_pulse_overlay.hide()
 make_aim(layer)
 make_radio(layer)
 if survival: make_endless_overlay(layer)
 if not training and not projectile_drill:
  var inspector: Dictionary=INSPECT.build(layer)
  inspect_panel=inspector.panel
  inspect_title=inspector.title
  inspect_status=inspector.status
  if survival: inspect_panel.position.y=142.0
 make_orders(layer)
 make_more(layer)
 if training: make_training_hints(layer)
 if projectile_drill:
  for control in [skill_button,order_toggle,more_toggle,harbor_tab,home_meter,enemy_meter,radio_button,tips_caption,field_drag]: control.hide()
  fleet_tab.hide()
  UI.label(layer,L10N.t("TEST SHOTS"),Rect2(20,478,286,30),20,UI.TEAL)
  button(layer,Vector2(1008,8),Vector2(132,60),L10N.t("Back"),request_menu,"back")
  pause_button.position.x=913
 make_guide(layer)
 make_debrief(layer)
 make_safety(layer)
 if not projectile_drill: apply_control_layout()
 set_dock(false)

func set_dock(show_harbor: bool):
 if projectile_drill and show_harbor: return
 if dock_harbor!=show_harbor: clear_harbor_pulse()
 dock_harbor=show_harbor
 fleet_press=false
 upgrade_press=false
 if show_harbor:
  inspect_uid=-1
  if is_instance_valid(inspect_panel): inspect_panel.hide()
 if not show_harbor or not harbor_defenses: aim_drawer.hide()
 refresh_dock()
 if training: training_copy()
 queue_redraw()

func set_harbor_page(defenses: bool):
 if not dock_harbor or training or projectile_drill: return
 if harbor_defenses==defenses:
  # A pressed tab represents the current page; tapping it never toggles away.
  harbor_upgrades_tab.set_pressed_no_signal(not defenses)
  harbor_defenses_tab.set_pressed_no_signal(defenses)
  return
 harbor_defenses=defenses
 upgrade_press=false
 aim_drawer.hide()
 clear_harbor_pulse()
 refresh_dock()
 update_hud()
 queue_redraw()

func open_harbor_at(world: Vector2) -> bool:
 var page: int=HARBOR_CONTROLS.pick_page(world,SEA)
 if page==HARBOR_CONTROLS.NO_HARBOR or training or projectile_drill or result!="": return false
 set_dock(true)
 set_harbor_page(page==HARBOR_CONTROLS.DEFENSE_PAGE)
 if harbor_defenses and turrets<battery_cap():
  pulse_harbor_card(turret_button,2.0)
 elif not harbor_defenses:
  change_upgrade_page(-upgrade_page)
  if lv[5]<upgrade_limit(5): pulse_harbor_card(upgrade_buttons[5],2.0)
 return true

func upgrade_limit(index: int) -> int:
 return UPGRADES.max_level(index,not classic_pacing.is_empty())

func battery_cap() -> int:
 return UPGRADES.battery_cap(lv[5],not classic_pacing.is_empty())

func change_upgrade_page(direction: int):
 if training or projectile_drill or not classic_pacing.is_empty() or not dock_harbor or harbor_defenses: return
 var page:=clampi(upgrade_page+direction,0,1)
 if page==upgrade_page: return
 upgrade_page=page
 upgrade_press=false
 clear_harbor_pulse()
 refresh_dock()
 update_hud()

func upgrade_card_at(local: Vector2) -> int:
 for i in range(upgrade_page*UPGRADES.PAGE_SIZE,(upgrade_page+1)*UPGRADES.PAGE_SIZE):
  if upgrade_buttons[i].visible and upgrade_buttons[i].get_rect().has_point(local): return i
 return -1

func upgrade_accepts_pointer() -> bool:
 return dock_harbor and not harbor_defenses and result=="" and not guide_cover.visible and not more_cover.visible and not order_cover.visible and not aim_drawer.visible and not safety_open()

# Like the fleet strip, consume the full pointer gesture before a purchase.
# This avoids accidental purchases on horizontal or vertical drags.
func handle_upgrade_pointer(event: InputEvent) -> bool:
 if not is_instance_valid(upgrade_window): return false
 var row:=Rect2(Vector2.ZERO,upgrade_window.size)
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  var local: Vector2=upgrade_window.get_global_transform_with_canvas().affine_inverse()*event.position
  if event.pressed and upgrade_accepts_pointer() and row.has_point(local):
   upgrade_press=true
   upgrade_drag=false
   upgrade_origin=local
   upgrade_pressed_card=upgrade_card_at(local)
   return true
  elif not event.pressed and upgrade_press:
   upgrade_press=false
   var delta: Vector2=local-upgrade_origin
   if upgrade_accepts_pointer():
    if absf(delta.x)>=70.0 and absf(delta.x)>absf(delta.y)*1.25:
     change_upgrade_page(1 if delta.x<0.0 else -1)
    elif not upgrade_drag and delta.length()<12.0:
     var card:=upgrade_card_at(local)
     if card>=0 and card==upgrade_pressed_card: upgrade_buttons[card].pressed.emit()
   return true
 elif event is InputEventMouseMotion and upgrade_press:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   upgrade_press=false
   return false
  var local: Vector2=upgrade_window.get_global_transform_with_canvas().affine_inverse()*event.position
  if local.distance_to(upgrade_origin)>=12.0: upgrade_drag=true
  return true
 return false

func clear_harbor_pulse():
 harbor_pulse_card=null
 harbor_pulse_time=0.0
 harbor_pulse_duration=0.0
 if is_instance_valid(harbor_pulse_overlay): harbor_pulse_overlay.hide()

func pulse_harbor_card(card: Button,duration: float,blocked: bool=false):
 if not is_instance_valid(card) or not card.visible or not dock_harbor: return
 harbor_pulse_card=card
 harbor_pulse_duration=duration
 harbor_pulse_time=duration
 harbor_pulse_overlay.position=card.position+(upgrade_window.position if card.get_meta("upgrade_card",false) else Vector2.ZERO)
 harbor_pulse_overlay.size=card.size
 harbor_pulse_overlay.add_theme_stylebox_override("panel",UI.frame(Color.TRANSPARENT,Color("f6be78") if blocked else UI.GOLD,4,3))
 harbor_pulse_overlay.modulate=Color.WHITE
 harbor_pulse_overlay.show()

func tick_harbor_feedback(delta: float):
 # Real time, not 2x simulation time. Rejected taps also expire while paused.
 harbor_notice_time=maxf(0.0,harbor_notice_time-delta)
 if not is_instance_valid(harbor_pulse_card): return
 harbor_pulse_time=maxf(0.0,harbor_pulse_time-delta)
 if harbor_pulse_time<=0.0 or not dock_harbor or not harbor_pulse_card.visible:
  clear_harbor_pulse()
  return
 var alpha: float=.6+.4*sin((harbor_pulse_duration-harbor_pulse_time)*8.0+PI*.5) if not low_power and not reduced_effects else 1.0
 harbor_pulse_overlay.modulate=Color(1,1,1,alpha)

func reject_harbor_purchase(card: Button,reason: String):
 if reason=="": return
 harbor_notice=reason
 harbor_notice_time=2.4
 pulse_harbor_card(card,.65,true)
 feedback.configure(haptics_enabled,reduced_effects,low_power)
 feedback.vibrate(18)
 update_hud()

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
   training_title.text=L10N.t("1. Send out a Patrol boat")
   training_hint.text=L10N.t("Tap the gold Patrol card. Your boat will sail by itself.") if not dock_harbor else L10N.t("Tap Fleet to see your boats.")
  1:
   training_title.text=L10N.t("2. Get more coins")
   training_hint.text=L10N.t("Tap Income to make coins come in faster.") if dock_harbor else L10N.t("Tap Harbor to see your base upgrades.")
  2:
   training_title.text=L10N.t("3. Find the hidden submarine")
   training_hint.text=L10N.t("Tap Fleet to go back to your boats.") if dock_harbor else L10N.t("Tap Destroyer. It can spot the submarine under the water.")
  _:
   training_title.text=L10N.t("Watch your ships!")
   training_hint.text=L10N.t("They do the rest. You can send another Destroyer if you want.")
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
 if is_instance_valid(checkpoint_button): checkpoint_button.visible=CHECKPOINT.valid(saved_checkpoint)

func make_orders(layer: CanvasLayer):
 order_cover=blocker(layer)
 var card=UI.slab(order_cover,Rect2(146,151,860,350),Color("102733"),UI.TEAL,11)
 UI.label(card,L10N.t("FLEET ORDERS"),Rect2(26,21,808,45),33,UI.WHITE)
 UI.label(card,L10N.t("Set the movement of your surface ships."),Rect2(27,77,808,31),19,UI.DIM)
 var names=[L10N.t("ADVANCE"),L10N.t("HOLD"),L10N.t("FALL BACK")]
 var notes=[L10N.t("Push forward"),L10N.t("Stop and keep firing"),L10N.t("Return toward port")]
 for i in range(3):
  var b=button(card,Vector2(25+i*274,134),Vector2(260,106),names[i],set_order.bind(i),["advance","hold","retreat"][i])
  b.toggle_mode=true
  b.add_theme_font_size_override("font_size",19)
  command_buttons.append(b)
  UI.label(card,notes[i],Rect2(27+i*274,248,260,27),16,UI.DIM)
 button(card,Vector2(611,280),Vector2(222,55),L10N.t("Close"),order_cover.hide,"close")

func make_more(layer: CanvasLayer):
 more_cover=blocker(layer)
 var card=UI.slab(more_cover,Rect2(146,94,860,460),Color("102733"),UI.TEAL,11)
 UI.label(card,L10N.t("BATTLE MENU"),Rect2(26,15,808,44),33,UI.WHITE)
 speed_button=button(card,Vector2(25,75),Vector2(260,79),L10N.t("Speed 1x"),toggle_speed,"speed")
 auto_button=button(card,Vector2(299,75),Vector2(260,79),L10N.t("Auto repair"),toggle_auto_return,"refit")
 auto_button.toggle_mode=true
 button(card,Vector2(573,75),Vector2(260,79),L10N.t("Fleet guide"),show_fleet_guide,"book")
 next_button=button(card,Vector2(25,166),Vector2(260,79),L10N.t("Restart battle"),open_safety.bind("restart"),"restart")
 difficulty_button=button(card,Vector2(299,166),Vector2(260,79),L10N.t("Leave battle"),open_safety.bind("leave"),"exit")
 if hacked_mode:
  wave_button=button(card,Vector2(573,166),Vector2(260,79),L10N.t("Enemy wave"),practice_wave,"air")
 elif not training:
  button(card,Vector2(573,166),Vector2(260,79),L10N.t("Frame check"),toggle_frame_check,"target")
  frame_panel=UI.slab(layer,Rect2(752,80,388,78),Color("102733"),UI.TEAL,4)
  frame_note=UI.label(frame_panel,"",Rect2(12,5,364,20),15,UI.WHITE)
  frame_inputs=UI.label(frame_panel,"",Rect2(12,28,364,20),14,UI.ICE)
  frame_load=UI.label(frame_panel,"",Rect2(12,51,364,20),14,UI.ICE)
  frame_panel.hide()
 layout_button=button(card,Vector2(25,257),Vector2(260,79),"",toggle_controls,"settings")
 menu_orders=button(card,Vector2(299,257),Vector2(260,79),L10N.t("Fleet orders"),open_orders,"orders")
 checkpoint_button=button(card,Vector2(25,350),Vector2(534,88),L10N.t("RETURN TO CHECKPOINT"),open_safety.bind("checkpoint"),"restart")
 checkpoint_button.hide()
 button(card,Vector2(611,381),Vector2(222,57),L10N.t("Close"),more_cover.hide,"close")
 if training:
  speed_button.hide()
  auto_button.hide()
  layout_button.hide()
  menu_orders.hide()
  difficulty_button.text=L10N.t("Back to Play")

# A safe-area-scaled modal; no native desktop dialog or click-through.
func make_safety(layer: CanvasLayer):
 safety_cover=blocker(layer)
 var card:=UI.slab(safety_cover,Rect2(226,170,700,308),Color("102733"),UI.GOLD,12)
 card.mouse_filter=Control.MOUSE_FILTER_STOP
 safety_heading=UI.label(card,"",Rect2(26,16,648,68),29,UI.GOLD)
 safety_message=UI.label(card,"",Rect2(26,93,648,108),19,UI.WHITE)
 safety_confirm=button(card,Vector2(354,224),Vector2(320,64),L10N.t("OK"),confirm_safety,"next")
 UI.action(safety_confirm,true)
 safety_cancel=button(card,Vector2(26,224),Vector2(306,64),L10N.t("Cancel"),cancel_safety,"close")

func set_saved_checkpoint(state: Dictionary):
 saved_checkpoint=state.duplicate(true)
 if is_instance_valid(checkpoint_button): checkpoint_button.visible=CHECKPOINT.valid(saved_checkpoint)

func safety_open() -> bool:
 return is_instance_valid(safety_cover) and safety_cover.visible

func open_safety(kind: String):
 if result!="" or safety_open() or kind not in ["restart","leave","checkpoint"]: return
 if kind=="checkpoint" and not CHECKPOINT.valid(saved_checkpoint): return
 safety_kind=kind
 safety_was_paused=paused
 paused=true
 sync_audio_pause()
 more_cover.hide()
 var titles: Dictionary={"restart":"Restart battle?","leave":"Leave battle?","checkpoint":"RETURN TO CHECKPOINT"}
 var messages: Dictionary={"restart":"Restart this battle? Current battle progress will be lost.","leave":"Leave this battle? The active battle checkpoint will be cleared.","checkpoint":"Restore the last saved battle checkpoint? Changes since then will be lost."}
 UI.fit_rect_label(safety_heading,Rect2(26,16,648,68),L10N.t(titles[kind]),29)
 UI.fit_rect_label(safety_message,Rect2(26,93,648,108),L10N.t(messages[kind]),19,true)
 safety_cover.show()
 update_hud()

func cancel_safety():
 if not safety_open(): return
 safety_cover.hide()
 safety_kind=""
 paused=safety_was_paused
 sync_audio_pause()
 open_more()
 update_hud()

func confirm_safety():
 if not safety_open(): return
 var kind: String=safety_kind
 safety_cover.hide()
 safety_kind=""
 match kind:
  "restart": restart(false)
  "leave": request_menu()
  "checkpoint":
   if CHECKPOINT.restore(self,saved_checkpoint):
    for player in effect_slots: player.stop()
    last_cues.clear()
    mix_duck=0.0
    AUDIO.duck(0.0)
    sync_audio_pause()
    checkpoint_requested.emit()
   else:
    paused=safety_was_paused
    sync_audio_pause()
    open_more()

func apply_control_layout():
 if training:
  order_toggle.hide()
  return
 order_toggle.visible=not simple_controls
 UI.touch_box(pause_button,Vector2(878 if simple_controls else 980,8),Vector2(124 if simple_controls else 77,60))
 UI.touch_box(more_toggle,Vector2(1010 if simple_controls else 1065,8),Vector2(130 if simple_controls else 75,60))
 UI.pictogram(pause_button,"play" if paused else "pause")
 UI.pictogram(more_toggle,"more")
 UI.touch_text(pause_button,L10N.t("Resume") if paused else L10N.t("Pause"),18 if simple_controls else 15)
 UI.touch_text(more_toggle,L10N.t("Menu") if simple_controls else L10N.t("More"),18 if simple_controls else 15)
 UI.touch_text(layout_button,L10N.t("Controls: Simple") if simple_controls else L10N.t("Controls: Detailed"),17)
 UI.action(layout_button,simple_controls,true)
 hud.add_theme_font_size_override("font_size",22 if simple_controls else 18)
 message.add_theme_font_size_override("font_size",17 if simple_controls else 14)
 for meter in [home_meter,enemy_meter]: meter.size.y=7 if simple_controls else 5
 UI.touch_text(fleet_tab,L10N.t("Fleet"),18 if simple_controls else 15)
 UI.touch_text(harbor_tab,L10N.t("Harbor"),18 if simple_controls else 15)
 # A stored preference may disable the portrait's messages.
 radio_button.modulate=Color.WHITE if radio_enabled else Color(.65,.68,.70)

func toggle_controls():
 if training or projectile_drill: return
 simple_controls=not simple_controls
 apply_control_layout()
 controls_changed.emit(simple_controls)
 update_hud()

func toggle_frame_check():
 if not is_instance_valid(frame_panel): return
 frame_check.reset()
 frame_panel.visible=not frame_panel.visible
 more_cover.hide()
 update_frame_check()

func update_frame_check():
 if not is_instance_valid(frame_panel) or not frame_panel.visible: return
 frame_note.text=frame_check.line()
 frame_check.record_load(units.size(),projectiles.size(),Performance.get_monitor(Performance.MEMORY_STATIC))
 frame_load.text=frame_check.load_line()
 frame_inputs.text=L10N.t("Fleet: %d swipes   •   %d accepted   •   %d blocked")%[frame_check.swipes,frame_check.accepted,frame_check.blocked]

func practice_wave():
 if not active(): return
 sandbox_wave()
 more_cover.hide()

func _notification(what: int):
 match what:
  NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST:
   # Campaign is the sole owner of Back dispatch for its child battle.
   if not configured and is_instance_valid(ui_layer): handle_back()
  NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
   pointer_scrolling=false
   fleet_press=false
   fleet_drag=false
   feedback.suspended=true
   keep_awake_requested=false
   DEVICE.keep_awake(self,false)
  NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
   if is_instance_valid(ui_layer): fit_ui.call_deferred()

func fit_ui():
 if not is_inside_tree(): return
 MOBILE.apply_to(ui_layer,get_tree().root)
 queue_redraw()

func update_keep_awake():
 var desired: bool=is_inside_tree() and result=="" and not app_suspended
 keep_awake_requested=desired
 DEVICE.keep_awake(self,desired)

func handle_back():
 if not is_instance_valid(more_cover): return
 if safety_open():
  cancel_safety()
  return
 if result!="":
  request_menu()
  return
 if guide_cover.visible: close_guide()
 elif aim_drawer.visible: aim_drawer.hide()
 elif order_cover.visible: order_cover.hide()
 elif more_cover.visible: more_cover.hide()
 elif is_instance_valid(inspect_panel) and inspect_panel.visible:
  inspect_uid=-1
  inspect_panel.hide()
  queue_redraw()
 elif is_instance_valid(frame_panel) and frame_panel.visible: frame_panel.hide()
 elif dock_harbor and harbor_defenses: set_harbor_page(false)
 elif dock_harbor: set_dock(false)
 else:
  paused=true
  open_more()
  update_hud()
  checkpoint_requested.emit()

func battlefield_pointer(event: InputEvent):
 if training or projectile_drill or result!="": return
 # Godot sends local coordinates for this Control; Android touch is emulated as mouse.
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if event.pressed:
   pointer_scrolling=true
   pointer_origin=event.position
   pointer_dx=0.0
   pointer_dragged=false
  elif pointer_scrolling:
   pointer_scrolling=false
   if not pointer_dragged and event.position.distance_to(pointer_origin)<10.0:
    var screen_pos: Vector2=field_drag.get_global_transform_with_canvas()*event.position
    var world_pos: Vector2=get_global_transform_with_canvas().affine_inverse()*screen_pos+Vector2(camera_x,0.0)-feedback.shake_offset()
    inspect_uid=INSPECT.pick(self,world_pos)
    if inspect_uid<0: open_harbor_at(world_pos)
    INSPECT.refresh(self)
    queue_redraw()
  get_viewport().set_input_as_handled()
 elif event is InputEventMouseMotion and pointer_scrolling:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   pointer_scrolling=false
   return
  if not pointer_dragged:
   pointer_dx+=event.relative.x
   if event.position.distance_to(pointer_origin)<10.0: return
   pointer_dragged=true
   scroll_slider.value-=pointer_dx
  else: scroll_slider.value-=event.relative.x
  get_viewport().set_input_as_handled()

func toggle_aim():
 if training or result!="" or guide_cover.visible or not dock_harbor or not harbor_defenses: return
 aim_drawer.visible=not aim_drawer.visible

func make_aim(layer: CanvasLayer):
 aim_drawer=UI.slab(layer,Rect2(320,226,512,163),Color(.024,.065,.095,.98),UI.TEAL,9)
 aim_drawer.mouse_filter=Control.MOUSE_FILTER_STOP
 aim_note=UI.label(aim_drawer,"",Rect2(16,10,360,37),20,UI.GOLD)
 button(aim_drawer,Vector2(399,8),Vector2(100,57),L10N.t("Close"),toggle_aim,"close")
 artillery_button=button(aim_drawer,Vector2(15,76),Vector2(174,73),L10N.t("Fire: ON"),toggle_artillery,"target")
 button(aim_drawer,Vector2(200,76),Vector2(142,73),L10N.t("−  Angle"),change_angle.bind(-5.0),"down")
 button(aim_drawer,Vector2(352,76),Vector2(145,73),L10N.t("+  Angle"),change_angle.bind(5.0),"up")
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
 UI.label(card,L10N.t("FLEET & TOUCH GUIDE"),Rect2(27,18,778,45),28,UI.GOLD)
 var copy: Label=UI.label(card,"",Rect2(27,79,778,260),19,UI.WHITE)
 copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 copy.size=Vector2(778,270)
 copy.text=L10N.t("Tap a friendly ship to see why it is firing or waiting. Swipe water or drag the map to move the camera.\n\nFleet is for deploying ships. Swipe the ship row to see more. Gold highlights a suggested ship. Harbor improves your base.\n\nSonar finds submarines. Air defense stops planes. Tenders repair damaged ships. Fleet orders and detailed controls are in the battle menu.")
 var close: Button=button(card,Vector2(563,361),Vector2(242,66),L10N.t("BACK TO BATTLE"),close_guide,"back")
 UI.action(close,true,true)

func close_guide():
 paused=guide_was_paused
 guide_cover.hide()


func fleet_ids() -> Array:
 return DEPLOY_IDS if classic_pacing.is_empty() else classic_pacing.fleet

func fleet_extent() -> float:
 var count: int=SHOT_RANGE.CARDS.size() if projectile_drill else fleet_ids().size()
 return (count-1)*SHIP_PITCH+SHIP_CARD.x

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
 if handle_upgrade_pointer(event):
  get_viewport().set_input_as_handled()
  return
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
    var tracking: bool=is_instance_valid(frame_panel) and frame_panel.visible
    if tracking and fleet_drag and not is_equal_approx(fleet_offset,fleet_start):
     frame_check.swipes+=1
     update_frame_check()
    if not fleet_drag and local.distance_to(fleet_origin)<12.0 and fleet_accepts_pointer():
     var card: int=fleet_card_at(local)
     if card>=0 and card==fleet_pressed_card:
      if projectile_drill: unit_buttons[card].pressed.emit()
      else:
       var kind: int=fleet_ids()[card]
       if can_deploy(kind):
        unit_buttons[card].pressed.emit()
        if tracking: frame_check.accepted+=1
       elif not training:
        show_fleet_notice(deploy_block(kind))
        if tracking: frame_check.blocked+=1
       if tracking: update_frame_check()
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
 harbor_upgrades_tab.visible=dock_harbor and not training
 harbor_defenses_tab.visible=dock_harbor and not training
 aim_toggle.visible=dock_harbor and harbor_defenses and not training
 harbor_upgrades_tab.set_pressed_no_signal(not harbor_defenses)
 harbor_defenses_tab.set_pressed_no_signal(harbor_defenses)
 UI.action(harbor_upgrades_tab,not harbor_defenses,true)
 UI.action(harbor_defenses_tab,harbor_defenses,true)
 dock_caption.visible=not dock_harbor or training
 refresh_dock_copy()
 for b in defense_buttons: b.visible=dock_harbor and harbor_defenses
 var paged: bool=dock_harbor and not harbor_defenses and not training and classic_pacing.is_empty()
 upgrade_window.visible=dock_harbor and not harbor_defenses
 upgrade_prev.visible=paged
 upgrade_next.visible=paged
 upgrade_page_label.visible=paged
 upgrade_prev.disabled=upgrade_page==0
 upgrade_next.disabled=upgrade_page==1
 upgrade_page_label.text="%d/2"%(upgrade_page+1)
 for i in range(upgrade_buttons.size()):
  upgrade_buttons[i].visible=dock_harbor and not harbor_defenses and i/UPGRADES.PAGE_SIZE==upgrade_page and (classic_pacing.is_empty() or i<UPGRADES.PAGE_SIZE)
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
 BATTLE_HUD.refresh_dock_copy(self)

func shipyard_rate() -> float:
 return (UPGRADES.effect(2,lv[2])+research[4]*0.08)*(2.0 if commander%4==3 and skill_timer>0.0 else 1.0)

func ship_seconds(order: Dictionary) -> int:
 # A temporary boost may end before this order is complete.
 var rate: float=UPGRADES.effect(2,lv[2])+research[4]*0.08
 var boost: float=maxf(0.0,skill_timer) if commander%4==3 else 0.0
 var time: float=order.left/(2.0*rate) if order.left<=boost*2.0*rate else boost+(order.left-boost*2.0*rate)/rate
 return maxi(1,ceili(time/speed))

func show_fleet_notice(hint: String):
 fleet_notice=hint
 fleet_notice_time=3.25 if hint!="" else 0.0

func deploy_block(i: int) -> String:
 if paused: return L10N.t("Resume the battle to build ships.")
 if hacked_mode and units.size()>=regular_unit_limit(): return L10N.t("The battlefield is full.")
 if classic_pacing.is_empty() and stage<UNLOCK[i]: return L10N.t("%s unlocks at Stage %d.")%[L10N.t(DATA[i].name),UNLOCK[i]]
 if orders.size()>=18: return L10N.t("Shipyard full. Wait for a ship to launch.")
 if cash<DATA[i].cost: return L10N.t("Need %d more coins for %s.")%[ceili(DATA[i].cost-cash),L10N.t(DATA[i].name)]
 return ""

func button(parent: Node, p: Vector2, s: Vector2, label: String, action: Callable, icon_key: String="") -> Button:
 var b = Button.new()
 b.focus_mode = Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",15)
 UI.action(b,false,true)
 b.pressed.connect(action)
 parent.add_child(b)
 UI.touch_box(b,p,s)
 UI.pictogram(b,icon_key)
 UI.touch_text(b,label)
 return b

func make_radio(layer: CanvasLayer):
 var parts: Dictionary=BUBBLE.build(layer,portrait.texture,L10N.t(EXP.OFFICERS[commander]))
 radio_card=parts.card
 radio_text=parts.text

func radio(event: String,priority: bool=false):
 if training or projectile_drill or not radio_enabled or not is_instance_valid(radio_card): return
 if radio_cool>0.0 and not priority: return
 radio_text.text=RADIO.chat(event,commander) if simple_controls else RADIO.line(event,commander)
 radio_time=BUBBLE.DURATION
 radio_cool=5.5
 radio_card.position=BUBBLE.ORIGIN
 radio_card.modulate.a=1.0
 radio_card.show()

func tick_radio(delta: float):
 if paused or (is_instance_valid(more_cover) and more_cover.visible) or (is_instance_valid(order_cover) and order_cover.visible): return
 if radio_cool>0.0: radio_cool=maxf(0.0,radio_cool-delta)
 if not radio_card.visible: return
 radio_time=maxf(0.0,radio_time-delta)
 BUBBLE.animate(radio_card,radio_time)

func toggle_radio():
 radio_enabled=not radio_enabled
 tips_changed.emit(radio_enabled)
 radio_button.modulate=Color.WHITE if radio_enabled else Color(.65,.68,.70)
 if not radio_enabled:
  radio_card.hide()
 elif active(): radio("launch",true)

func make_debrief(layer: CanvasLayer):
 result_cover=blocker(layer)
 debrief=UI.slab(result_cover,Rect2(190,24,772,600),Color(.025,.074,.108,.98),UI.TEAL,12)
 debrief.mouse_filter=Control.MOUSE_FILTER_STOP
 var title: Label=UI.label(debrief,"",Rect2(24,8,720,43),17,UI.GOLD)
 UI.fit_rect_label(title,Rect2(24,8,720,43),L10N.t("AFTER ACTION  /  FLEET COMMAND"),17)
 debrief_header=UI.label(debrief,"",Rect2(24,51,620,68),37,UI.WHITE)
 debrief_medal=UI.label(debrief,"",Rect2(24,121,338,48),24,UI.GOLD)
 debrief_record=UI.label(debrief,"",Rect2(368,121,310,48),18,UI.GOLD)
 debrief_badge=TextureRect.new()
 debrief_badge.position=Vector2(675,52)
 debrief_badge.size=Vector2(70,68)
 debrief_badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 debrief_badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 debrief_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
 debrief.add_child(debrief_badge)
 for i in range(6):
  var area:=Rect2(24+(i%2)*366,174+(i>>1)*56,348,52)
  UI.slab(debrief,area,Color("142936"),UI.LINE,4)
  var stat:=UI.label(debrief,"",Rect2(area.position+Vector2(7,0),area.size-Vector2(14,0)),19,UI.ICE)
  debrief_stat_labels.append(stat)
 debrief_stats=debrief_stat_labels[0]
 debrief_line=UI.label(debrief,"",Rect2(24,344,724,78),16,UI.DIM)
 debrief_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 debrief_line.clip_text=true
 debrief_next=button(debrief,Vector2(24,428),Vector2(724,62),L10N.t("NEXT OPERATION"),next_stage)
 UI.action(debrief_next,true)
 debrief_complete=UI.label(debrief,"",Rect2(24,428,724,62),20,UI.GOLD)
 debrief_complete.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 button(debrief,Vector2(24,508),Vector2(350,66),L10N.t("REPLAY"),restart.bind(false),"restart")
 button(debrief,Vector2(398,508),Vector2(350,66),L10N.t("RETURN TO MENU"),request_menu,"back")
 debrief.hide()

func make_endless_overlay(layer: CanvasLayer):
 # Right of the officer bubble, above the inspector. Every element ignores taps.
 endless_panel=UI.slab(layer,Rect2(502,80,638,56),Color(.025,.075,.11,.96),UI.GOLD,8)
 endless_title=UI.label(endless_panel,"",Rect2(12,1,614,36),19,UI.GOLD)
 endless_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 endless_bar=ProgressBar.new()
 endless_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 endless_bar.show_percentage=false
 UI.progress(endless_bar,Color("e5a668"))
 endless_panel.add_child(endless_bar)
 endless_bar.position=Vector2(14,40)
 endless_bar.size=Vector2(610,9)
 endless_panel.hide()

func endless_cleared() -> int:
 return ENDLESS.cleared(wave_number,wave_phase)

func start_endless_wave():
 wave_phase=0
 wave_timer=ENDLESS.spawn_interval(wave_number)
 wave_queue.assign(ENDLESS.wave_roster(wave_number,stage))
 endless_boss_uid=-1
 endless_warning_timer=0.0
 boss_state=0
 encounter=ENCOUNTER.STOCK
 flagship_phase=0

func spawn_endless_boss():
 if endless_boss_uid>=0 or units.size()>=MAX_UNITS: return
 boss_name=ENDLESS.boss_name(wave_number)
 boss_kind=ENDLESS.boss_kind(wave_number)
 encounter=ENDLESS.boss_encounter(wave_number)
 flagship_phase=1
 boss_state=1
 spawn(boss_kind,-1,true)
 endless_boss_uid=units.back().uid
 endless_warning_timer=ENDLESS.WARNING_SECONDS
 harbor_notice=L10N.t("WARNING · BOSS INBOUND")+" · "+boss_name
 harbor_notice_time=ENDLESS.WARNING_SECONDS
 radio("flag",true)
 play_sound("ping",.82)

func endless_boss_sunk(t: Dictionary):
 if t.uid!=endless_boss_uid or boss_state!=1: return
 endless_bosses+=1
 var reward: int=ENDLESS.boss_reward(wave_number)
 gain_cash(reward)
 harbor_notice=L10N.t("BOSS SUNK · +%d coins")%reward
 harbor_notice_time=4.0
 boss_state=2
 encounter=ENCOUNTER.STOCK
 flagship_phase=0
 endless_warning_timer=0.0
 play_sound("ping",1.25)

func battle_report() -> Dictionary:
 var stars: int=1+int(home_hp>=max_home()*.50)+int(home_hp>=max_home()*.80)
 return {"won":result=="Victory","stage":stage,"difficulty":difficulty,"stars":stars if result=="Victory" else 0,"sunk":battle_sinks,"deployed":battle_ships,"lost":battle_ships_lost,"time_ms":roundi(elapsed*1000.0),"coins":floori(battle_coins_earned),"base_damage":roundi(maxf(0.0,max_home()-home_hp)),"score":stars*10000+floori(battle_coins_earned)+roundi(maxf(home_hp,0.0)),"waves":endless_cleared() if survival else 0,"bosses":endless_bosses if survival else 0}

func can_next_operation() -> bool:
 return campaign_run and next_operation_allowed and result=="Victory" and stage<MAX_STAGE and not training and not hacked_mode and not survival and classic_pacing.is_empty()

func gain_cash(amount: float):
 var before: float=cash
 cash=minf(capacity(),cash+amount)
 battle_coins_earned+=maxf(0.0,cash-before)

func show_debrief():
 if not is_instance_valid(debrief) or debrief.visible: return
 if is_instance_valid(safety_cover): safety_cover.hide()
 safety_kind=""
 update_keep_awake()
 feedback.vibrate(72 if result=="Victory" else 50,true)
 radio_card.hide()
 inspect_uid=-1
 if is_instance_valid(inspect_panel): inspect_panel.hide()
 debrief_header.text=L10N.t("NICE WORK!") if training else ((L10N.t("YOU WIN!") if result=="Victory" else L10N.t("TRY AGAIN!")) if simple_controls else (L10N.t("OPERATION CLEAR") if result=="Victory" else L10N.t("MISSION LOST")))
 debrief_header.modulate=UI.WHITE if result=="Victory" else Color("efa39a")
 var stars: int=1+int(home_hp>=max_home()*.50)+int(home_hp>=max_home()*.80)
 debrief_medal.text=("★".repeat(stars)+"☆".repeat(3-stars)) if result=="Victory" and not hacked_mode else (L10N.t("PRACTICE COMPLETE") if hacked_mode and result=="Victory" else L10N.t("FLEET STATUS"))
 debrief_badge.texture=VISUAL.texture("ui/medal_%d"%stars) if result=="Victory" else null
 if survival: debrief_medal.text=L10N.t("WAVE %02d")%wave_number
 if training: debrief_medal.text=L10N.t("FIRST BATTLE COMPLETE")
 var report: Dictionary=battle_report()
 if not report_emitted:
  report_emitted=true
  battle_finished.emit(report)
 UI.fit_rect_label(debrief_header,Rect2(24,51,620,68),debrief_header.text,37)
 UI.fit_rect_label(debrief_medal,Rect2(24,121,338,48),debrief_medal.text,24)
 var values: Array[String]=[L10N.t("Elapsed: %s")%RECORDS.clock(report.time_ms),L10N.t("Coins earned: %d")%report.coins,L10N.t("Enemies sunk: %d")%report.sunk,L10N.t("Ships deployed: %d")%report.deployed,L10N.t("Ships lost: %d")%report.lost,L10N.t("Base damage: %d")%report.base_damage]
 if survival: values[5]=L10N.t("Bosses sunk: %d")%report.bosses
 for i in range(values.size()):
  UI.fit_rect_label(debrief_stat_labels[i],Rect2(31+(i%2)*366,174+(i>>1)*56,334,52),values[i],19)
 var names: Array[String]=[]
 for flag in record_flags: names.append(L10N.t(flag))
 var flag_text: String=L10N.t("NEW RECORD")+" · "+" / ".join(names) if not names.is_empty() else ""
 if survival:
  var best_text: String=L10N.t("BEST WAVE %02d")%maxi(endless_best,report.waves)
  UI.fit_rect_label(debrief_record,Rect2(368,121,380,48),best_text,18)
 else:
  UI.fit_rect_label(debrief_record,Rect2(368,121,310,48),flag_text,18)
 debrief_next.visible=can_next_operation()
 debrief_complete.visible=(not flag_text.is_empty() if survival else campaign_run and result=="Victory" and stage>=MAX_STAGE)
 UI.fit_rect_label(debrief_complete,Rect2(24,428,724,62),flag_text if survival else L10N.t("ALL OPERATIONS CLEAR"),20)
 if is_instance_valid(endless_panel): endless_panel.hide()

 debrief_line.text=L10N.t("Try Campaign on Easy for your next battle.") if training else (RADIO.chat("victory",commander) if simple_controls else RADIO.line("victory",commander))
 if result=="Defeat": debrief_line.text=L10N.t("Next try: ")+defeat_tip()
 UI.fit_rect_label(debrief_line,Rect2(24,344,724,78),debrief_line.text,17,true)
 if is_instance_valid(frame_panel): frame_panel.hide()
 result_cover.show()
 debrief.show()
 aim_drawer.hide()
 guide_cover.hide()
 order_cover.hide()
 more_cover.hide()
 if training: training_banner.hide()
 checkpoint_requested.emit()

func defeat_tip() -> String:
 var aa: String=""
 for kind in [13,18,9]:
  if kind in fleet_ids() and (not classic_pacing.is_empty() or stage>=UNLOCK[kind]):
   aa=L10N.t(DATA[kind].name)
   break
 return battle_advice.tip({"aa":aa,"convoy":mission==OBJ.CONVOY and convoy_lost>OBJ.CONVOY_TOTAL-OBJ.CONVOY_GOAL,
  "idle":not hacked_mode and cash>=200.0 and orders.is_empty()})

func max_home() -> float:
 return UPGRADES.effect(5,lv[5])+research[1]*120.0
func max_enemy() -> float:
 return (3000.0+(stage-1)*330.0)*[0.85,1.0,1.25][difficulty]*float(classic_pacing.get("harbor_hp",1.0))
func capacity() -> float:
 return UPGRADES.effect(4,lv[4])
func up_cost(i: int) -> int:
 return UPGRADES.cost(i,lv[i])
func turret_cost() -> int:
 return 220+turrets*120
func active() -> bool:
 return result == "" and not paused and not app_suspended

func regular_unit_limit() -> int:
 # Reserve the mandatory flagship's slot before the harbor shield triggers.
 # All ordinary sources share this cap; a flagship cannot make 141 units.
 if survival: return MAX_UNITS-ENDLESS.RESERVE
 return MAX_UNITS-1 if boss_state==0 and mission==OBJ.SIEGE and not survival and not training else MAX_UNITS

func can_deploy(i: int) -> bool:
 if i not in DEPLOY_IDS or not active(): return false
 if training:
  if orders.size()>=3: return false
  return (i==0 and training_step==0) or (i==2 and training_step>=2 and cash>=DATA[i].cost)
 if hacked_mode: return units.size()<regular_unit_limit()
 var available: bool=stage>=UNLOCK[i] if classic_pacing.is_empty() else i in classic_pacing.fleet
 return available and cash>=DATA[i].cost and orders.size()<18

func sandbox_wave():
 if not hacked_mode or not active(): return
 # Cycle a balanced practice wave with a submerged target and sonar escort.
 for kind in [6,10,0,9,LEVEL_BOMBER,DIVE_BOMBER]:
  if units.size()<regular_unit_limit():
   spawn(kind,-1)
   units[-1].x-=float(units.size()%4)*36.0

func deploy(i: int):
 if not can_deploy(i): return
 feedback.vibrate(19)
 if hacked_mode:
  spawn(i,1)
  show_fleet_notice(L10N.t("%s sent!")%L10N.t(DATA[i].name))
  if battle_ships==1: radio("send")
  return
 cash -= DATA[i].cost
 var build_time: float=.95 if training else DATA[i].build
 orders.append({"kind":i,"left":build_time,"total":build_time})
 if not training:
  show_fleet_notice(L10N.t("%s queued. It sails when ready.")%L10N.t(DATA[i].name))
  if battle_ships==0 and orders.size()==1: radio("send")
 if training and training_step==0: set_training_step(1)
 elif training and training_step==2:
  seed_training_targets()
  set_training_step(3)

func build_defense(index: int):
 if index<0 or index>=DEFENSES.size(): return
 var state:=HARBOR_CONTROLS.defense_state(self,index)
 if state.reason!="":
  reject_harbor_purchase(defense_buttons[index],state.reason)
  return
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
 harbor_notice=L10N.t(d.name)+L10N.t(" deployed")
 harbor_notice_time=2.1
 update_hud()

func defense_price(index: int) -> int:
 return DEFENSES[index].cost+defense_counts[index]*75

func can_build_defense(index: int) -> bool:
 return index>=0 and index<DEFENSES.size() and HARBOR_CONTROLS.defense_state(self,index).reason==""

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
  fire_burst(pos,aim,1,d.dmg*defense_counts[k]*UPGRADES.effect(7,lv[7]),target,4.0 if k==1 else 0.0,d.style,2 if k==0 else 1)
  play_effect(weapon_cue(-1,d.style),pos.x)
  defense_cool[k]=d.rate*UPGRADES.effect(6,lv[6])

func set_order(value: int):
 if result!="":
  refresh_orders()
  return
 command=clampi(value,ADVANCE,FALL_BACK)
 order_cover.hide()
 refresh_orders()
 harbor_notice=[L10N.t("Fleet advancing"),L10N.t("Fleet holding position"),L10N.t("Fleet falling back to the harbor")][command]
 harbor_notice_time=1.6

func refresh_orders():
 for i in range(command_buttons.size()):
  command_buttons[i].set_pressed_no_signal(i==command)
  command_buttons[i].disabled=result!=""
 auto_button.set_pressed_no_signal(auto_return)
 auto_button.disabled=result!=""
 UI.touch_text(auto_button,L10N.t("Auto repair: ON") if auto_return else L10N.t("Auto repair: OFF"),17)
 UI.touch_text(order_toggle,[L10N.t("Orders"),L10N.t("Orders\nHold"),L10N.t("Orders\nFall back")][command],14)
 auto_button.add_theme_font_size_override("font_size",13)

func toggle_auto_return():
 if result!="":
  refresh_orders()
  return
 auto_return=not auto_return
 refresh_orders()
 harbor_notice=L10N.t("Critical ships will return for repairs") if auto_return else L10N.t("Automatic return disabled")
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
     NAV.fix_hull(u,dt,u.max_hp*UPGRADES.dock_repair(lv[3]),.34)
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

func surface_step(u: Dictionary,dt: float,goal: float,go: bool,open_formation: bool=false):
 var dir: float=float(u.motion_dir)
 var pace: float=DATA[u.kind].speed*(.70 if u.boss else 1.0)*(0.85 if weather==3 else 1.0)
 if go:
  NAV.step(u,dt,pace,dir,goal,INF if open_formation else u.path_cap)
 else:
  NAV.step(u,dt,0.0,dir,u.x)

func base_center(side: int) -> float:
 return FIELD-90.0 if side==1 else 90.0

func base_gap(u: Dictionary) -> float:
 return maxf(0.0,absf(base_center(u.side)-u.x)-BASE_HALF_WIDTH)

func base_target_allowed(side: int) -> bool:
 return side==-1 or (mission==OBJ.SIEGE and boss_state!=1 and not survival)

func siege_approach(u: Dictionary, reach: float) -> float:
 # Range-based spread: close-range ships can sail past stopped heavy ships.
 # Keep the approach local to the harbor so regular fleet spacing is unchanged.
 var stagger: float=.52+float(posmod(int(u.uid),7))*.065
 var gap: float=clampf(BASE_HALF_WIDTH+reach*stagger,115.0-90.0,FIELD*.5)
 return clampf(base_center(u.side)-u.side*gap,115.0,FIELD-115.0)

func can_open_siege_formation(u: Dictionary) -> bool:
 return not training and base_target_allowed(u.side) and not u.fixed and DATA[u.kind].lane==0 and (u.side==-1 or command==ADVANCE) and absf(base_center(u.side)-u.x)<=SIEGE_ZONE

func base_aim(u: Dictionary) -> Vector2:
 # Spread impacts across the dock instead of firing at a single pixel.
 var offset: float=float(posmod(int(u.uid),5)-2)*11.0
 return Vector2(base_center(u.side)-float(u.side)*22.0+offset,SEA-17.0-float(posmod(int(u.uid),3))*10.0)

func retreat_surface(u: Dictionary,dt: float) -> bool:
 if not should_return(u): return false
 var rally: float=RALLY_X-58.0 if u.kind==SUPPORT_KIND else RALLY_X
 surface_step(u,dt,minf(rally,u.x),true)
 return true

func upgrade(i: int):
 if i<0 or i>=lv.size(): return
 var state:=HARBOR_CONTROLS.upgrade_state(self,i)
 if state.reason!="":
  reject_harbor_purchase(upgrade_buttons[i],state.reason)
  return
 if not hacked_mode: cash -= up_cost(i)
 var before: float=UPGRADES.effect(i,lv[i])
 lv[i]+=1
 var increase: float=UPGRADES.effect(i,lv[i])-before
 if i==5: home_hp+=increase
 # The reserve is delivered on purchase, because a fresh battle resets levels.
 if i==9 and not hacked_mode: gain_cash(increase)
 harbor_notice = L10N.t("%s expanded to level %d") % [L10N.t(UPGRADE_NAMES[i]),lv[i]]
 harbor_notice_time = 2.4
 if training: set_training_step(2)
 else: update_hud()

func buy_turret():
 var state:=HARBOR_CONTROLS.turret_state(self)
 if state.reason!="":
  reject_harbor_purchase(turret_button,state.reason)
  return
 if not hacked_mode: cash-=turret_cost()
 turrets+=1
 harbor_notice = L10N.t("New harbor battery is online")
 harbor_notice_time = 2.4
 update_hud()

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
 if not configured and menu_requested.get_connections().is_empty():
  get_tree().change_scene_to_file("res://Campaign.tscn")
 else: menu_requested.emit()

func use_skill():
 if not active() or skill_cd>0.0: return
 skill_cd=0.0 if hacked_mode else UPGRADES.effect(11,lv[11])
 play_sound("skill")
 radio("skill",true)
 match commander%4:
  0: skill_timer=12.0
  1: gain_cash(350.0+stage*12.0)
  2:
   home_hp=minf(max_home(),home_hp+max_home()*0.25)
   for u in units:
    if u.side==1 and DATA[u.kind].lane==0 and u.hp>0.0 and u.kind!=TRANSPORT:
     NAV.fix_hull(u,1.0,u.max_hp*.06,.24)
  3: skill_timer=15.0

func toggle_pause():
 paused = not paused
 if paused: checkpoint_requested.emit()
func toggle_speed():
 speed = 2.0 if speed==1.0 else 1.0
func set_camera(v: float):
 camera_x=0.0 if training else v
func jump_home():
 scroll_slider.value=0
func jump_enemy():
 scroll_slider.value=FIELD-W
func next_stage():
 if can_next_operation(): next_operation_requested.emit()

func restart(_unused: bool):
 if is_instance_valid(safety_cover): safety_cover.hide()
 safety_kind=""
 feedback_live=false
 feedback.configure(haptics_enabled,reduced_effects,low_power)
 feedback.reset()
 feedback.suspended=app_suspended
 battle_advice.reset()
 frame_check.reset()
 if is_instance_valid(frame_panel): frame_panel.hide()
 if range_selected>=0: UI.action(unit_buttons[range_selected],false,true)
 range_selected=-1
 training_step=0
 training_last_style=-1
 order_cover.hide()
 more_cover.hide()
 harbor_defenses=false
 upgrade_page=0
 upgrade_press=false
 clear_harbor_pulse()
 fleet_press=false
 scroll_fleet(0.0)
 set_dock(false)
 debrief.hide()
 result_cover.hide()
 aim_drawer.hide()
 guide_cover.hide()
 pointer_scrolling=false
 inspect_uid=-1
 if is_instance_valid(inspect_panel): inspect_panel.hide()
 radio_card.hide()
 radio_cool=0.0
 radio_time=0.0
 battle_ships=0
 battle_sinks=0
 battle_ships_lost=0
 battle_coins_earned=0.0
 report_emitted=false
 record_flags.clear()
 next_operation_allowed=false
 repaired_ships=0
 flagship_phase=0
 sinking.clear()
 fog_timer=0.0
 last_cues.clear()
 for player in effect_slots: player.stop()
 formation_serial=[0,0]
 next_unit_id=0
 warn_base=false
 warn_air=false
 air_seen_at=-99.0
 units.clear()
 wrecks.clear()
 flights.clear()
 wave_number=1
 wave_phase=0
 wave_timer=0.0
 wave_queue.clear()
 endless_bosses=0
 endless_boss_uid=-1
 endless_warning_timer=0.0
 if survival: start_endless_wave()
 command=ADVANCE
 convoy_arrived=0
 convoy_lost=0
 repair_work=0.0
 repair_blocked=false
 last_ping=-10.0
 hud_timer=0.0
 squadron.clear()
 squadron_number=0
 squadron_adapted=false
 enemy_response=""
 adapted_waves=0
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
 lv=UPGRADES.zeros()
 cash=minf(capacity(),620.0 if training else 350.0+stage*8.0+research[5]*50.0+(125.0 if difficulty==0 and stage<=10 and not hacked_mode else 0.0))
 if not classic_pacing.is_empty(): cash=classic_pacing.coins
 else: cash=minf(capacity(),cash+UPGRADES.effect(9,lv[9]))
 skill_cd=0.0
 skill_timer=0.0
 home_hp=max_home()*(0.56 if mission==OBJ.REPAIR else 1.0)
 enemy_hp=max_enemy()
 if mission==OBJ.NIGHT: weather=1
 atmosphere.reset(SEA,weather,stage,low_power,reduced_effects)
 shot_art.reset(SEA,low_power,reduced_effects)
 polish.reset(low_power,reduced_effects,stage)
 if mission==OBJ.CONVOY:
  for i in range(OBJ.CONVOY_TOTAL):
   spawn(TRANSPORT,1)
   units[-1].x=195.0-i*65.0
   units[-1].last_x=units[-1].x
 elapsed=0
 enemy_timer=7.5 if difficulty==0 and stage<=10 and not hacked_mode else 4.0
 if not classic_pacing.is_empty(): enemy_timer=classic_pacing.start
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
 if projectile_drill: SHOT_RANGE.seed(self)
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
 soundtrack.enter_battle(self)
 mix_duck=0.0
 AUDIO.duck(0.0)
 start_ambience()
 sync_audio_pause()
 update_hud()
 if not training and not projectile_drill: radio("repair" if fleet_drill else "launch",true)
 if training: training_copy()
 feedback_live=true
 update_keep_awake()
 if restart_completed: checkpoint_requested.emit()
 restart_completed=true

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
 harbor_notice=L10N.t("Watch the damaged battleship return to the tender.")
 harbor_notice_time=7.0
 enemy_timer=13.0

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
 if boss and not survival: polish.boss_entry(boss_name)
 if side==1 and i!=TRANSPORT: battle_ships+=1
 var d: Dictionary=DATA[i]
 var scale_hp: float=(1.0+0.025*(stage-1)) if side==1 else (1.0+0.045*(stage-1))*[0.85,1.0,1.25][difficulty]
 if side==-1 and survival: scale_hp=ENDLESS.hp_scale(wave_number)*[0.85,1.0,1.25][difficulty]
 if boss:
  scale_hp*=ENDLESS.boss_hp_scale(wave_number) if survival else 5.5+float(stage)/15.0
  if classic_index>=0: scale_hp*=CLASSIC.BOSSES[classic_index].hp
  if not classic_pacing.is_empty(): scale_hp*=float(classic_pacing.boss_hp)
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
 return COMBAT_RULES.is_submerged(u)

func contact_visible(u: Dictionary) -> bool:
 return COMBAT_RULES.contact_visible(u,weather)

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
 return COMBAT_RULES.nearest_target(units,weather,u,mask,reach)

func fire(a: Vector2,b: Vector2,side: int,damage: float,target: Dictionary,arc: float,kind: int,delay: float=0.0,blast: float=0.0,pattern: Dictionary={}):
 if projectiles.size()>=MAX_PROJECTILES: return
 var flight=clampf(a.distance_to(b)/SHOT_SPEED[kind],0.09,1.6)
 if feedback_live and delay==0.0 and kind in [FX_SHELL,FX_FLAK,FX_MACHINE_GUN,FX_TRACER,FX_ROCKET] and shot_in_view(a.x):
  feedback.muzzle(a,a.direction_to(b))
  polish.muzzle(a,a.direction_to(b))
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
 return COMBAT_RULES.projectile_style(attacker,target_lane)

func projectile_burst_size(attacker: int, style: int) -> int:
 return COMBAT_RULES.projectile_burst_size(attacker,style)

func add_impact(p: Vector2, kind: int, size: float, duration: float):
 if p.x<camera_x-250.0 or p.x>camera_x+W+250.0: return
 if feedback_live and kind in [FX_DECK_BLAST,FX_SHELL,FX_BOMB,FX_ROCKET] and result=="":
  feedback.blast(p,size)
 if reduced_effects: return
 var impact_limit: int=MAX_DRAW_IMPACTS/2 if low_power else MAX_DRAW_IMPACTS
 if size>=8.0 and kind in [FX_SPLASH,FX_DECK_BLAST,FX_SHELL,FX_BOMB,FX_ROCKET]: polish.impact(p,size,kind==FX_SPLASH)
 if effects.size()>=impact_limit and size>=45.0:
  var weakest:=0
  for i in range(1,effects.size()):
   if effects[i].size<effects[weakest].size: weakest=i
  if effects[weakest].size<size: effects.remove_at(weakest)
 if effects.size()<impact_limit:
  effects.append({"p":p,"life":duration,"max":duration,"size":size,"kind":kind})
 if kind==FX_SPLASH:
  if size>=14.0: atmosphere.blast_wave(Vector2(p.x,SEA+2.0),size,true)
  atmosphere.waterburst(p.x,clampf(size/15.0,.55,2.15))
 elif kind in [FX_DECK_BLAST,FX_SHELL,FX_BOMB,FX_ROCKET]:
  if size>=13.0: atmosphere.blast_wave(p,size,false)
  if size>=30.0 and absf(p.y-SEA)<70.0: atmosphere.blast_wave(Vector2(p.x,SEA+2.0),size*.85,true)
  var scale: float=clampf(size/21.0,.52,2.0)
  atmosphere.plume(Vector2(p.x,minf(p.y,SEA-4.0)),scale,0.0,true,3 if kind==FX_DECK_BLAST and not low_power else 1)

func damage_base(side: int, amount: float):
 if training or amount<=0.0: return
 if (survival or mission!=OBJ.SIEGE) and side==1: return
 var before: float=enemy_hp if side==1 else home_hp
 if side==1:
  if enemy_hp<=0.0: return
  var threshold: float=max_enemy()*(0.2 if classic_pacing.is_empty() else float(classic_pacing.flag))
  if boss_state==0 and enemy_hp-amount<=threshold:
   enemy_hp=threshold
   boss_state=1
   spawn(boss_kind,-1,true)
   flagship_phase=1
   spawn_boss_guards(0)
   if not classic_pacing.is_empty(): enemy_timer=maxf(enemy_timer,20.0)
   radio("flag",true)
  elif boss_state==1:
   enemy_hp=maxf(threshold,enemy_hp-amount)
  else:
   enemy_hp-=amount
   if enemy_hp<=0.0: base_destruction(FIELD-90.0)
 elif not hacked_mode and home_hp>0.0:
  home_hp-=amount*UPGRADES.effect(10,lv[10])
  if home_hp<=0.0: base_destruction(90.0)
 var at:=Vector2(FIELD-90.0 if side==1 else 90.0,SEA-49.0)
 var after: float=enemy_hp if side==1 else home_hp
 if feedback_live and shot_in_view(at.x):
  feedback.hit(at,maxf(0.0,before-maxf(0.0,after)),side==1,true)

func base_destruction(x: float):
 add_impact(Vector2(x,SEA-52.0),FX_DECK_BLAST,104.0,1.65)
 add_impact(Vector2(x-45.0,SEA-24.0),FX_DECK_BLAST,55.0,1.25)
 add_impact(Vector2(x+49.0,SEA-17.0),FX_DECK_BLAST,62.0,1.5)
 play_effect("sink",x,4,0.9,1.0)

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
 if survival: wave_queue.append_array(ENDLESS.phase_escorts(wave_number,stage))
 else: spawn_boss_guards(1,t.x)
 harbor_notice=(boss_name+L10N.t(" calls in a second escort.")) if classic_index>=0 else ["",L10N.t("Breakwater sheds its armor; escorts inbound."),L10N.t("Stormglass launches the second air wave."),L10N.t("Soundless has submerged. Bring up sonar.")][encounter]
 harbor_notice_time=4.5
 if encounter==ENCOUNTER.STORMGLASS: radio("air",true)
 elif encounter==ENCOUNTER.SOUNDLESS: radio("sonar",true)
 elif not survival: radio("flag",true)

func tick_sinking(dt: float):
 WRECKS.step(self,dt)

func game_counter(attacker: int, target: int) -> float:
 return COMBAT_RULES.game_counter(attacker,target)

func form_enemy_squadron() -> void:
 squadron_number += 1
 squadron_adapted=false
 enemy_response=""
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
 var planned: Dictionary=DIRECTOR.adapt(self,squadron)
 if planned.changed>0:
  squadron.assign(planned.group)
  squadron_adapted=true
  enemy_response=planned.response
  adapted_waves+=1
  radio("counter_"+enemy_response)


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
 return COMBAT_RULES.is_bomber(kind)

func strike_power(u: Dictionary) -> float:
 var bonus: float=ENDLESS.damage_scale(wave_number) if survival else 1.0+(wave_number-1)*0.05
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
 var can_hit_base: bool=base_target_allowed(side)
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
 var has_pass: bool=not target.is_empty() or (can_hit_base and base_gap(u)<=d.range)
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
 # Multiple shells can arrive in one frame. Never award a second sinking.
 if t.hp<=0.0 or damage<=0.0: return
 var armor: float=0.18 if t.kind in [3,4,5,MONITOR] and style in [FX_SHELL,FX_TRACER,FX_FLAK,FX_MACHINE_GUN] else 0.0
 if t.boss and encounter==ENCOUNTER.BREAKWATER and flagship_phase==1: armor+=.20
 var applied: float=damage*(1.0-armor)
 # All opposing-aircraft hits receive the same interception bonus exactly once.
 if t.side==-1 and DATA[t.kind].lane==2: applied*=UPGRADES.effect(8,lv[8])
 var was_alive: bool=t.hp>0
 if feedback_live and shot_in_view(t.x) and contact_visible(t):
  feedback.hit(Vector2(t.x,t.visual_y-22.0),minf(t.hp,applied),t.side==-1)
  if t.boss: polish.boss_hit(Vector2(t.x,t.visual_y-22.0))
 t.hp-=applied
 if was_alive and t.hp<=0 and t.side==1 and DATA[t.kind].lane!=2 and t.kind!=TRANSPORT and not t.fixed:
  var cause: int=ADVICE.Cause.AIR if style in [FX_BOMB,FX_AIR_TORP] else (ADVICE.Cause.TORPEDO if style==FX_TORPEDO else ADVICE.Cause.OTHER)
  battle_advice.record(cause)
 if DATA[t.kind].lane==0 and t.kind!=TRANSPORT:
  NAV.record_damage(t,applied)
 if t.hp>0:
  if t.boss: advance_flagship(t)
  return
 if DATA[t.kind].lane==0 and contact_visible(t) and t.x>=camera_x-200.0 and t.x<=camera_x+W+200.0:
  var scale: float=clampf(hull_width(t)/88.0,.85,2.15)
  atmosphere.fragments(Vector2(t.x,t.visual_y-13.0),scale,17 if t.boss else 8)
  atmosphere.waterburst(t.x,scale)
 WRECKS.add(self,t)
 if t.boss: play_effect("sink",t.x,3)
 elif contact_visible(t): play_effect("deep_burst" if DATA[t.kind].lane==1 else "blast",t.x,3)
 if t.kind==TRANSPORT: convoy_lost+=1
 if t.side==1 and t.kind==FORTRESS: defense_counts[3]=0
 if t.side==1 and t.kind==SUB_FORTRESS: defense_counts[4]=0
 if t.side==1 and t.kind!=TRANSPORT: battle_ships_lost+=1
 if t.side==-1:
  battle_sinks+=1
  gain_cash(DATA[t.kind].cost*UPGRADES.effect(1,lv[1]))
 if t.boss:
  if survival: endless_boss_sunk(t)
  else: boss_state=2
 if DATA[t.kind].lane==1:
  if shot_in_view(t.x) and contact_visible(t):
   shot_art.water_pulse(Vector2(t.x,maxf(SEA+6.0,t.visual_y)),true)
   atmosphere.blast_wave(Vector2(t.x,SEA+2.0),42.0 if t.boss else 22.0,true)
 else:
  add_impact(Vector2(t.x,t.visual_y-12),FX_DECK_BLAST,26.0 if not t.boss else 58.0,0.95 if not t.boss else 1.25)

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
 cue_at("deck_hit" if hit else "water_miss",p.b.x)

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
  cue_at("water_miss",entry.x)

func cue_at(key: String,x: float):
 play_effect(key,x,2 if key in ["impact","deck_hit","deep_burst"] else 1)

func tick_objective(dt: float) -> String:
 if training:
  if training_step>=3 and not units.any(func(u):return u.side==-1 and u.hp>0.0): return "Victory"
  return ""
 if home_hp<=0.0: return "Defeat"
 if survival: return ""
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
 if app_suspended: return
 if OS.has_feature("mobile"):
  safe_refresh+=delta
  if safe_refresh>=.5:
   safe_refresh=0.0
   fit_ui()
 feedback.configure(haptics_enabled,reduced_effects,low_power)
 feedback.tick(delta)
 tick_harbor_feedback(delta)
 update_keep_awake()

 if is_instance_valid(frame_panel) and frame_panel.visible:
  if frame_check.tick(Time.get_ticks_usec(),active() and not more_cover.visible and not order_cover.visible and not guide_cover.visible and not aim_drawer.visible):
   update_frame_check()
 tick_radio(delta)
 fleet_notice_time=maxf(0.0,fleet_notice_time-delta)
 var visual_dt: float=minf(delta,.05)*(1.0 if result!="" else speed) if not paused and not app_suspended else 0.0
 if visual_dt>0.0:
  var steps: int=ceili(visual_dt/.033)
  for i in range(steps): atmosphere.step(visual_dt/steps)
  shot_art.step(visual_dt)
  polish.step(visual_dt)
 tick_sinking(visual_dt)
 update_audio(delta)
 if result!="":
  for e in effects: e.life-=delta
  effects=effects.filter(func(e):return e.life>0.0)
 if active():
  var dt=minf(delta,0.05)*speed
  if projectile_drill:
   elapsed+=dt
   BATTLE_SIM.advance_projectiles(self,dt)
   BATTLE_SIM.remove_spent_objects(self,dt)
  else: BATTLE_SIM.advance(self,dt)
 hud_timer+=delta
 var hud_due: bool=hud_timer>=0.10
 if hud_due:
  update_hud()
  hud_timer=0.0
 if active() or hud_due or not sinking.is_empty() or not wrecks.is_empty() or atmosphere.busy() or shot_art.busy() or feedback.busy() or polish.busy(): queue_redraw()

func update_hud():
 BATTLE_HUD.update_hud(self)
 INSPECT.refresh(self)

func _unhandled_input(event: InputEvent):
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
  handle_back()
  get_viewport().set_input_as_handled()
  return
 if safety_open(): return
 if projectile_drill and event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_TAB:
   scroll_fleet(0.0 if is_equal_approx(fleet_offset,fleet_max_offset()) else fleet_offset+SHIP_PITCH*5.0)
  if event.keycode>=KEY_1 and event.keycode<=KEY_6:
   var first: int=maxi(0,ceili((fleet_offset-SHIP_CARD.x*.5)/SHIP_PITCH))
   var index: int=first+event.keycode-KEY_1
   if index<SHOT_RANGE.CARDS.size() and index*SHIP_PITCH+SHIP_CARD.x*.5-fleet_offset<FLEET_WINDOW.size.x: SHOT_RANGE.fire_card(self,index)
  return
 if event is InputEventKey and event.pressed and not event.echo:
  if guide_cover.visible or more_cover.visible or order_cover.visible or result_cover.visible: return
  if event.keycode==KEY_LEFT: scroll_slider.value-=90
  elif event.keycode==KEY_RIGHT: scroll_slider.value+=90
  elif event.keycode==KEY_UP: change_angle(5)
  elif event.keycode==KEY_DOWN: change_angle(-5)
  elif event.keycode==KEY_SPACE: toggle_artillery()
  elif event.keycode==KEY_TAB and not training:
   if dock_harbor: set_harbor_page(not harbor_defenses)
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
     var ids: Array=fleet_ids()
     if index<ids.size() and index*SHIP_PITCH+SHIP_CARD.x*.5-fleet_offset<FLEET_WINDOW.size.x:
      deploy(ids[index])
   elif not harbor_defenses:
    if not training or ordinal==0: upgrade(upgrade_page*UPGRADES.PAGE_SIZE+ordinal)
   elif ordinal<DEFENSES.size(): build_defense(ordinal)
   else: buy_turret()

func init_audio():
 soundtrack=get_node("/root/Soundtrack")
 soundtrack.set_settings(mix,muted)
 soundtrack.suspension_changed.connect(on_audio_suspension)
 app_suspended=soundtrack.suspended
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

func start_ambience():
 ambience.stop()
 engines.stop()
 if muted: return
 ambience.stream=AUDIO.get_cue("storm" if weather==3 else "sea")
 ambience.volume_db=-19.0 if weather==3 else -24.0
 ambience.play()
 engines.volume_db=-60.0
 engine_gain=-60.0
 if low_power:
  engines.stream=null
 else:
  engines.stream=AUDIO.get_cue("engine")
  engines.play()

func on_audio_suspension(suspended: bool):
 app_suspended=suspended
 feedback.suspended=suspended
 update_keep_awake()
 sync_audio_pause()
 if not suspended and is_instance_valid(ui_layer): fit_ui.call_deferred()

func sync_audio_pause():
 if not is_instance_valid(soundtrack): return
 soundtrack.set_battle_paused(self,paused)
 var halt: bool=paused or app_suspended or muted
 for player in [ambience,engines]:
  if is_instance_valid(player): player.stream_paused=halt
 for player in effect_slots: player.stream_paused=halt

func weapon_cue(kind: int,style: int) -> String:
 match style:
  FX_TORPEDO,FX_DEPTH,FX_AIR_TORP: return "torpedo"
  FX_ROCKET: return "drop"
  FX_MACHINE_GUN,FX_TRACER: return "rapid"
  FX_FLAK: return "flak"
  FX_BOMB: return "drop"
  _: return "heavy" if kind in [4,MONITOR] else "cannon"

func play_effect(key: String,x: float,priority: int=1,pitch: float=1.0,gain: float=0.0) -> bool:
 if muted or paused or app_suspended or effect_slots.is_empty(): return false
 var pan_x: float=x-camera_x
 var distance: float=absf(pan_x-W*.50)/W
 if distance>1.50 and priority<3: return false
 var cooldown: float=.105 if key in FAST_KEYS else (.32 if key in ["blast","sink"] else (.16 if key in ["impact","splash","deck_hit","water_miss","deep_burst"] else .19))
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
 var level: float=-10.0
 if key in ["sink","blast"]: level=-4.5
 elif key in ["impact","deck_hit","deep_burst"]: level=-6.0
 elif key=="heavy": level=-8.0
 player.volume_db=level+gain-minf(23.0,distance*17.0)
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

func update_audio(dt: float):
 if not is_instance_valid(engines) or paused or app_suspended: return
 # Brief sonar cue emphasis only; written officer tips never affect music.
 var duck: float=3.0 if elapsed-float(last_cues.get("ping",-10.0))<.22 and active() else 0.0
 mix_duck=move_toward(mix_duck,duck,dt*(72.0 if duck>mix_duck else 19.0))
 AUDIO.duck(mix_duck)
 if is_instance_valid(engines) and (paused or result!=""):
  engine_gain=move_toward(engine_gain,-60.0,dt*53.0)
  engines.volume_db=engine_gain

func _exit_tree():
 keep_awake_requested=false
 DEVICE.keep_awake(self,false)
 if is_instance_valid(soundtrack): soundtrack.leave_battle(self)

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




func sea_plate_rect(horizon: float, pan: float) -> Rect2:
 return Rect2(-5.0-pan*.037,64,W+66,(SEA-64.0)/horizon)

func dawn_progress(at: float) -> float:
 return smoothstep(OBJ.NIGHT_TIME-12.0,OBJ.NIGHT_TIME,at) if mission==OBJ.NIGHT else 0.0


func _draw():
 BATTLE_VIEW.draw_frame(self,self)
