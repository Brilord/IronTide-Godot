extends SceneTree
const DEMO=preload("res://menu_demo.gd")
const SKY=preload("res://mystic_backdrop.gd")
const L10N=preload("res://localization.gd")
const MIX=preload("res://battle_audio.gd")
const DEVICE=preload("res://device_policy.gd")
var checks:=0
var failures:=0

func _initialize():
 call_deferred("run")

func check(ok: bool,reason: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Menu demo: "+reason)

func buttons(parent: Node) -> Array[Button]:
 var found: Array[Button]=[]
 for child in parent.get_children():
  if child is Button: found.append(child)
  found.append_array(buttons(child))
 return found

func button(parent: Node,caption: String) -> Button:
 for b in buttons(parent):
  if b.text==L10N.t(caption): return b
 return null

func tap(b: Button):
 check(is_instance_valid(b),"button exists")
 if not is_instance_valid(b): return
 var point:=b.get_global_transform_with_canvas()*(b.size*.5)
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
  e.pressed=pressed
  e.position=point
  e.global_position=point
  root.push_input(e,true)
 await process_frame

func make_demo(saver: bool=false,reduced: bool=false) -> Control:
 var demo:=DEMO.new()
 demo.size=Vector2(646,140)
 demo.configure(saver,reduced,42035)
 root.add_child(demo)
 demo.set_process(false)
 return demo

func in_budget(d) -> bool:
 return d.units.size()<=DEMO.MAX_UNITS and d.projectiles.size()<=d.projectile_budget() and d.effects.size()<=d.effect_budget() and d.particles.size()<=d.particle_budget()

func audio_snapshot(menu) -> Array:
 var sound=menu.soundtrack
 var buses: Array=[]
 for name in MIX.MIX_NAMES:
  var bus:=AudioServer.get_bus_index(name)
  buses.append([AudioServer.get_bus_volume_db(bus),AudioServer.is_bus_mute(bus)])
 return [sound.menu_id,sound.battle_id,sound.target_db,sound.player.get_instance_id(),sound.player.volume_db,sound.transport_started,sound.mute_all,buses,MIX.samples.size()]

func state_snapshot(menu) -> Array:
 return [menu.backup_text(),menu.save_count,menu.audio_mix.duplicate(),menu.muted,menu.low_power,menu.reduced_effects,menu.haptics_enabled,menu.simple_controls,menu.officer_tips,L10N.language,menu.pending_checkpoint.duplicate(true),DEVICE.awake_owner,FileAccess.get_file_as_bytes(menu.SAVE) if FileAccess.file_exists(menu.SAVE) else PackedByteArray()]

func run():
 # Geometry checks independent of dummy headless renderer; all bright sky
 # primitives are built inside this region, and reflections are under the lane.
 var bounds:=Rect2(0,64,1152,336)
 var sky:=SKY.sky_area(bounds,330.0)
 var water:=SKY.reflection_area(bounds,330.0)
 check(bounds.encloses(sky) and sky.end.y<=270.0,"aurora/rays/motes above combat lane")
 check(bounds.encloses(water) and water.position.y>=354.0 and water.end.y<400.0,"reflections bounded before tactical HUD")
 check(SKY.particle_budget(false,false)==40 and SKY.particle_budget(true,false)==15 and SKY.particle_budget(false,true)==0,"backdrop particle caps")
 for weather in range(4):
  var a:=SKY.plate(weather)
  check(a!=null and a.get_width()==160 and a.get_height()==96 and a==SKY.plate(weather),"cached sky plate for weather %d"%weather)
  var image:=a.get_image()
  check(image.get_pixel(80,95).a<.01,"gradient fades before lane")
 # Identical seed and fixed steps result in identical combat and distinct rounds.
 var a:=make_demo()
 var b:=make_demo()
 var first_seed: int=a.round_seed
 var stable:=true
 var bounded:=true
 for i in range(30*120):
  a.advance_step(a.update_interval())
  b.advance_step(b.update_interval())
  stable=stable and a.units==b.units and a.projectiles==b.projectiles and a.round_seed==b.round_seed
  bounded=bounded and in_budget(a) and in_budget(b)
 check(stable,"identical seeds, combat and round variation")
 check(bounded,"normal budgets across two minutes")
 check(a.hits>0 and a.sinks>0 and a.round_index>=3 and a.round_seed==first_seed+a.round_index*7919,"hits, sinking and deterministic seed advance")
 check(a.clear_restarts>0,"fleet clearance restarts")
 a.queue_free()
 b.queue_free()
 var limited:=make_demo(true,false)
 var reduced:=make_demo(false,true)
 for d in [limited,reduced]:
  check(d.update_interval()==1.0/15.0 and d.projectile_budget()==DEMO.MAX_PROJECTILES/2 and d.effect_budget()==DEMO.MAX_EFFECTS/2 and d.particle_budget()==DEMO.MAX_PARTICLES/2,"economical budgets and half update rate")
  var limited_bounded:=true
  for i in range(15*70):
   d.advance_step(d.update_interval())
   limited_bounded=limited_bounded and in_budget(d)
  check(limited_bounded and d.hits>0 and d.sinks>0,"economical loop stays active within caps")
  d.queue_free()
 var timeout_demo:=make_demo()
 for u in timeout_demo.units: u.cool=999.0
 var initial: int=timeout_demo.round_seed
 for i in range(30*36): timeout_demo.advance_step(timeout_demo.update_interval())
 check(timeout_demo.timeout_restarts==1 and timeout_demo.round_seed==initial+7919,"timeout fades and restarts with new seed")
 timeout_demo.queue_free()
 await process_frame
 # Runtime ownership, actual buttons, transport identity/volume, and save isolation.
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 for locale in ["en","ko"]:
  L10N.set_language(locale)
  menu.show_main()
  await process_frame
  var demo=menu.menu_demo
  check(is_instance_valid(demo) and demo.is_processing() and demo.get_parent()==menu.root and demo.mouse_filter==Control.MOUSE_FILTER_IGNORE,"only command deck runs an input-transparent demo "+locale)
  check(buttons(menu.root).size()==3,"exactly three main menu buttons "+locale)
  check(menu.root.get_child(0)==menu.bridge and menu.root.get_child(1)==menu.mystic_backdrop and demo.get_index()>menu.menu_shade.get_index(),"correct layer order")
  var title: Label
  var subtitle: Label
  for child in menu.root.get_children():
   if child is Label and child.text==L10N.t("IRON TIDE"): title=child
   if child is Label and child.text==L10N.t("Send ships. Protect your base."): subtitle=child
  check(is_instance_valid(title) and is_instance_valid(subtitle) and title.position.y+title.size.y<=subtitle.position.y and subtitle.position.y+subtitle.size.y<=demo.position.y,"title/subtitle clear of each other and demo: %s/%s; %s/%s; demo %s"%[str(title.position),str(title.size),str(subtitle.position),str(subtitle.size),str(demo.position)])
  check(menu.mystic_backdrop.is_processing(),"active backdrop")
  demo.set_process(false)
  var before:=state_snapshot(menu)
  var sound_before:=audio_snapshot(menu)
  var player_count: int=menu.find_children("*","AudioStreamPlayer",true,false).size()
  for i in range(30*70): demo.advance_step(demo.update_interval())
  check(demo.hits>0 and demo.sinks>0 and demo.round_index>0,"live menu demo reaches multiple fights")
  check(before==state_snapshot(menu),"no save, credits, progress, settings, device-policy or checkpoint changes")
  check(sound_before==audio_snapshot(menu) and player_count==menu.find_children("*","AudioStreamPlayer",true,false).size() and demo.get_child_count()==0 and not is_instance_valid(menu.battle),"silent, no extra audio players or real battle")
  menu.sync_preview_pause(true)
  var old_clock: float=demo.clock
  var old_sky: float=menu.mystic_backdrop.clock
  demo._process(1.0)
  menu.mystic_backdrop._process(1.0)
  check(not demo.is_processing() and not menu.mystic_backdrop.is_processing() and demo.clock==old_clock and menu.mystic_backdrop.clock==old_sky,"suspension freezes both layers")
  menu.sync_preview_pause(false)
  check(demo.is_processing() and menu.mystic_backdrop.is_processing(),"resume unfreezes both layers")
  # No direct or indirect calls to platform feedback or real game modules are
  # possible through the demo: only the two pure visual preloads are permitted.
  var source:=FileAccess.get_file_as_string("res://menu_demo.gd")
  check(source.count("preload(")==2 and not source.contains("Input.") and not source.contains("AudioServer") and not source.contains("AudioStream") and not source.contains("write_save(") and not source.contains("get_node("),"no haptic/audio/gameplay dependencies")
  for action in ["PLAY","FLEET","MORE"]:
   var old=menu.menu_demo
   await tap(button(menu.root,action))
   check(menu.current_screen=={"PLAY":"play","FLEET":"fleet","MORE":"more"}[action] and menu.menu_demo==null and not is_instance_valid(old),"tap navigates and frees demo: "+action)
   check(is_instance_valid(menu.mystic_backdrop) and menu.mystic_backdrop.is_processing(),"other screen retains backdrop")
   menu.show_main()
   await process_frame
 menu.low_power=true
 menu.reduced_effects=false
 menu.show_main()
 check(menu.menu_demo.economical() and menu.mystic_backdrop.low_power,"menu propagates saver")
 menu.low_power=false
 menu.reduced_effects=true
 menu.show_main()
 check(menu.menu_demo.economical() and not menu.mystic_backdrop.is_processing(),"reduced effects freeze sky")
 var old=menu.menu_demo
 menu.launch_training()
 await process_frame
 check(is_instance_valid(menu.battle) and menu.menu_demo==null and not is_instance_valid(old) and not menu.mystic_backdrop.is_processing(),"starting real battle frees demo and stops hidden backdrop")
 menu.queue_free()
 await process_frame
 # Let the existing audio mixer release its stopped playback resources.
 await create_timer(.20).timeout
 print("Menu demo: %d checks, %d failures"%[checks,failures])
 quit(1 if failures else 0)
