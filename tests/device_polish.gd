extends SceneTree
const GAME=preload("res://main.gd")
const MOBILE=preload("res://mobile_fit.gd")
const DEVICE=preload("res://device_policy.gd")
const CHECKPOINT=preload("res://battle_checkpoint.gd")
const FEEDBACK=preload("res://battle_feedback.gd")
const SIM=preload("res://battle_simulation.gd")
var checks:=0
var failures:=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Device polish check failed: "+why)

func back(menu):
 menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func read_disk(menu) -> ConfigFile:
 var cfg:=ConfigFile.new()
 check(cfg.load(menu.SAVE)==OK,"campaign save readable")
 return cfg

func test_safe_area():
 for fixture in [
  [Rect2i(88,14,2180,1030),Transform2D(Vector2(2,0),Vector2(0,2),Vector2(0,0))],
  [Rect2i(102,32,660,405),Transform2D(Vector2(.65,0),Vector2(0,.65),Vector2(52,22))],
  [Rect2i(300,120,500,400),Transform2D.IDENTITY]
 ]:
  var raw: Rect2i=fixture[0]
  var screen: Transform2D=fixture[1]
  var fit:=MOBILE.display_fit(raw,screen)
  var rect:=Rect2(screen*fit*Vector2.ZERO, Vector2.ZERO)
  rect.end=screen*fit*MOBILE.DESIGN
  check(Rect2(raw).grow(.01).encloses(rect),"HUD rect inside physical safe area")
  check(is_equal_approx(fit.x.x,fit.y.y) and fit.x.x>0 and fit.x.x<1,"uniform positive scale without cutoff")
  var button:=Vector2(1012,585)
  check((screen*fit).affine_inverse()*(screen*fit*button)==button or ((screen*fit).affine_inverse()*(screen*fit*button)).is_equal_approx(button),"touch inverse follows safe-area fit")
 check(MOBILE.display_fit(Rect2i(),Transform2D.IDENTITY)==Transform2D.IDENTITY,"invalid Android safe area falls back")
 check(MOBILE.display_fit(Rect2i(0,0,1152,648),Transform2D.IDENTITY)==Transform2D.IDENTITY,"full display needs no shrink")

func test_feedback():
 var f=FEEDBACK.new()
 check(f.haptics_allowed(),"haptics on by default")
 f.vibrate(19)
 f.vibrate(19)
 check(f.haptic_requests==1,"rapid haptic events coalesce")
 for i in range(150):
  f.blast(Vector2(400,300),200)
  f.hit(Vector2(420,300),80,true,true)
  f.muzzle(Vector2(200,300),Vector2.RIGHT)
 check(f.numbers.size()==FEEDBACK.MAX_NUMBERS and f.flashes.size()==FEEDBACK.MAX_FLASHES and f.muzzles.size()==FEEDBACK.MAX_MUZZLES,"hard visual caps under heavy fire")
 check(f.shake_strength<=FEEDBACK.MAX_SHAKE and f.shake_offset().length()<=FEEDBACK.MAX_SHAKE,"bounded screen shake")
 for i in range(10): f.tick(.1)
 check(not f.busy(),"effects expire")
 f.configure(false,false,false)
 f.vibrate(20)
 check(f.haptic_requests==1,"haptics off blocks vibration")
 f.configure(true,true,false)
 f.blast(Vector2.ZERO,100)
 check(not f.busy() and f.haptic_requests==2,"Reduced Effects independent of haptics")
 f.configure(true,false,true)
 f.hit(Vector2.ZERO,100,true,true)
 f.muzzle(Vector2.ZERO,Vector2.RIGHT)
 f.vibrate(95,true)
 check(not f.busy() and f.haptic_requests==2 and not f.haptics_allowed(),"Battery Saver suppresses extras and vibrations")
 f.configure(true,false,false)
 f.suspended=true
 f.blast(Vector2.ZERO,100)
 check(not f.busy() and f.haptic_requests==2,"background suppresses feedback")

func simulate(reduced: bool,saver: bool) -> Dictionary:
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 b.stage=3
 b.low_power=saver
 b.reduced_effects=reduced
 root.add_child(b)
 b.set_process(false)
 b.rng.seed=334411
 for i in range(4):
  b.spawn(i,1)
  b.units[-1].x=500+i*40
  b.units[-1].last_x=b.units[-1].x
  b.spawn(i,-1)
  b.units[-1].x=820+i*50
  b.units[-1].last_x=b.units[-1].x
 b.home_hp=1600
 for i in range(4800):
  if b.result!="": break
  if i<900 and i%100==0: b.deploy(0)
  b._process(.05)
 var output: Dictionary={"result":b.result,"rng":b.rng.state,"elapsed":b.elapsed,"cash":b.cash,"home":b.home_hp,"enemy":b.enemy_hp,"kills":b.battle_sinks,"ships":b.battle_ships,"units":[]}
 for u in b.units: output.units.append([u.uid,u.kind,u.x,u.hp,u.cool])
 b.free()
 return output

func run():
 test_safe_area()
 test_feedback()
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.set_language("ko")
 menu.show_main()
 back(menu)
 check(is_instance_valid(menu.active_dialog) and menu.active_dialog.visible and menu.active_dialog.dialog_text=="게임을 종료할까요?","main Back shows Korean exit confirmation")
 back(menu)
 check(not is_instance_valid(menu.active_dialog),"second Back cancels exit instead of quitting")
 menu.show_play()
 menu.show_difficulty()
 menu.show_stages()
 back(menu)
 check(menu.current_screen=="difficulty","stage Back returns to difficulty")
 back(menu)
 check(menu.current_screen=="play","difficulty Back returns to Play")
 back(menu)
 check(menu.current_screen=="main","Play Back returns to main")
 menu.show_audio()
 check(menu.haptics_enabled and not menu.reduced_effects,"default device preferences")
 menu.toggle_haptics()
 menu.toggle_reduced_effects()
 var cfg:=read_disk(menu)
 check(not cfg.get_value("settings","haptics") and cfg.get_value("settings","reduced_effects"),"preferences persisted")
 menu.toggle_low_power()
 menu.toggle_haptics()
 menu.toggle_reduced_effects()
 check(not menu.haptics_enabled and menu.reduced_effects,"saver does not overwrite stored prefs")
 menu.toggle_low_power()
 menu.toggle_haptics()
 menu.toggle_reduced_effects()
 menu.credits=1234
 menu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 cfg=read_disk(menu)
 check(cfg.get_value("meta","credits")==1234,"background saves campaign")
 menu.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 menu.opened.fill(100)
 menu.selected_stage=3
 menu.mode="campaign"
 menu.start_battle()
 var b=menu.battle
 b.set_process(false)
 check(b.keep_awake_requested and DEVICE.awake_owner==b.get_instance_id(),"keep awake starts with battle")
 b.open_orders()
 back(menu)
 check(not b.order_cover.visible and not b.paused,"Back closes open orders before pausing")
 b.aim_drawer.show()
 back(menu)
 check(not b.aim_drawer.visible and not b.paused,"Back closes artillery panel")
 b.show_fleet_guide()
 back(menu)
 check(not b.guide_cover.visible and not b.paused,"Back closes guide and restores previous pause state")
 b.inspect_panel.show()
 back(menu)
 check(not b.inspect_panel.visible and not b.paused,"Back closes inspector")
 b.frame_panel.show()
 back(menu)
 check(not b.frame_panel.visible,"Back closes frame overlay")
 back(menu)
 check(b.paused and b.more_cover.visible,"Back opens paused battle menu")
 check(DEVICE.awake_owner==b.get_instance_id(),"keep awake during intentional pause")
 back(menu)
 check(b.paused and not b.more_cover.visible,"Back dismisses battle menu without leaving")
 b.toggle_pause()
 check(not b.paused,"Resume continues battle")
 var vibrations: int=b.feedback.haptic_requests
 b.deploy(0)
 check(b.orders.size()==1 and b.feedback.haptic_requests==vibrations+1,"accepted ship deployment requests haptic")
 b.rng.seed=633
 b.rng.randf()
 b.elapsed=12.34
 b.home_hp=1801.0
 b.cash=455.0
 b.spawn(0,1)
 b.spawn(0,-1)
 b.spawn(0,-1)
 var target: Dictionary=b.units[1]
 var dead: Dictionary=b.units[2]
 dead.hp=0.0
 b.units.erase(dead)
 var pattern: Dictionary={"budget":23.0}
 b.fire(Vector2(200,200),Vector2(450,300),1,20,target,20,GAME.FX_SHELL,0,45,pattern)
 b.fire(Vector2(200,200),Vector2(460,300),1,20,target,20,GAME.FX_SHELL,.1,45,pattern)
 b.fire(Vector2(200,200),Vector2(470,300),1,20,dead,20,GAME.FX_SHELL,.1,45)
 var expected_rng: int=b.rng.state
 b.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 menu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 check(not b.keep_awake_requested and DEVICE.awake_owner==0,"background releases keep-awake")
 cfg=read_disk(menu)
 var state: Dictionary=cfg.get_value("session","active_battle",{}).get("state",{})
 check(CHECKPOINT.valid(state) and state.cash==455.0 and state.orders.size()==1,"live battle checkpoint persisted on pause")
 check(not FileAccess.file_exists(menu.SAVE+".tmp"),"atomic save left no temporary file")
 # Remove old scene as if the process were restarted, then load from disk.
 menu.queue_free()
 await process_frame
 await process_frame
 menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 await process_frame
 b=menu.battle
 check(is_instance_valid(b),"cold launch restores active battle")
 if is_instance_valid(b):
  b.set_process(false)
  check(b.paused and b.elapsed==12.34 and b.home_hp==1801.0 and b.cash==455.0,"restored match waits safely at same progress")
  check(b.rng.state==expected_rng and b.orders.size()==1 and b.units.size()==2,"RNG, fleet and order retained")
  check(b.projectiles.size()==3 and is_same(b.projectiles[0].target,b.units[1]) and is_same(b.projectiles[0].pattern,b.projectiles[1].pattern),"projectile target and shared bomb cap alias restored")
  check(not b.projectiles[2].target.is_empty() and b.projectiles[2].target.hp==0.0,"dead targets do not turn into base shots")
  check(DEVICE.awake_owner==b.get_instance_id(),"restored battle reacquires wake lock")
  b.toggle_pause()
  b.result="Defeat"
  b.show_debrief()
  check(not b.keep_awake_requested and DEVICE.awake_owner==0,"debrief releases wake lock")
  cfg=read_disk(menu)
  check(not cfg.has_section_key("session","active_battle"),"completed battle checkpoint cleared")
  b.restart(false)
  check(b.keep_awake_requested and DEVICE.awake_owner==b.get_instance_id(),"replay reacquires wake lock")
  b.request_menu()
  await process_frame
  await process_frame
  check(not is_instance_valid(menu.battle) and DEVICE.awake_owner==0,"return to menu releases wake lock")
  cfg=read_disk(menu)
  check(not cfg.has_section_key("session","active_battle"),"explicit leave clears abandoned checkpoint")
 menu.queue_free()
 await process_frame
 await process_frame
 var normal:=simulate(false,false)
 var reduced:=simulate(true,false)
 var saver:=simulate(false,true)
 check(normal.result in ["Victory","Defeat"],"seeded fixture reaches an outcome")
 check(normal==reduced and normal==saver,"identical seeded outcome, RNG, combat stats and surviving units in all effects modes")
 print("Device polish checks: %d assertions, %d failures."%[checks,failures])
 quit(1 if failures else 0)
