extends SceneTree
const L10N=preload("res://localization.gd")
const MOBILE=preload("res://mobile_fit.gd")
var checks=0
var screens=0
var failures=0
var emulate_finger=false

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 if not ok:
  failures+=1
  push_error("Touch layout check failed: "+why)
  quit(1)

func place(node: Control) -> Rect2:
 var transform: Transform2D=node.get_global_transform_with_canvas()
 return Rect2(transform*Vector2.ZERO,transform*node.size-transform*Vector2.ZERO)

func visible_place(node: Control) -> Rect2:
 var bounds: Rect2=place(node)
 var parent: Node=node.get_parent()
 while parent is Control:
  if parent.clip_contents: bounds=bounds.intersection(place(parent))
  parent=parent.get_parent()
 return bounds

func collect(parent: Node) -> Array[Button]:
 var out: Array[Button]=[]
 for node in parent.get_children():
  if node is Control and not node.is_visible_in_tree(): continue
  if node is Button and visible_place(node).size.x>=60: out.append(node)
  out.append_array(collect(node))
 return out

func audit(screen: Node, name: String):
 var buttons:=collect(screen)
 screens+=1
 for i in range(buttons.size()):
  var a: Button=buttons[i]
  var ra: Rect2=visible_place(a)
  check(ra.size.y>=45 and ra.size.x>=60,"%s: %s is too small (%s)"%[name,a.text,str(ra)])
  check(Rect2(Vector2.ZERO,Vector2(1152,648)).grow(1).encloses(ra),"%s: %s outside the screen: %s"%[name,a.text,str(ra)])
  for j in range(i):
   var b: Button=buttons[j]
   var intersection: Rect2=ra.intersection(visible_place(b))
   check(intersection.size.x<=1 or intersection.size.y<=1,"%s: %s overlaps %s by %s"%[name,a.text,b.text,str(intersection)])
  if not a.disabled:
   var hover=InputEventMouseMotion.new()
   hover.position=ra.get_center()
   hover.global_position=hover.position
   root.push_input(hover,true)
   var hit: Control=a if a.mouse_filter!=Control.MOUSE_FILTER_IGNORE else a.get_parent().get_parent()
   check(root.gui_get_hovered_control()==hit,"%s: %s is covered by another control"%[name,a.text])
  checks+=1

func find(parent: Node,label: String) -> Button:
 if label=="STANDARD": label=L10N.t("STANDARD: 60 FPS")
 elif label=="03  Richelieu": label="03  "+L10N.t("Richelieu")
 else: label=L10N.t(label)
 for b in collect(parent):
  if b.text==label: return b
 for b in collect(parent):
  if b.text.begins_with(label): return b
 check(false,"Missing button "+label)
 return null

func click(at: Vector2,pressed: bool):
 var event=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
 event.pressed=pressed
 event.position=at
 event.global_position=at
 root.push_input(event,true)

func drag_to(from: Vector2,to: Vector2):
 var event=InputEventMouseMotion.new()
 event.button_mask=MOUSE_BUTTON_MASK_LEFT
 event.position=to
 event.global_position=to
 event.relative=to-from
 root.push_input(event,true)

func finger(point: Vector2,pressed: bool):
 var touch=InputEventScreenTouch.new()
 touch.index=0
 touch.pressed=pressed
 touch.position=root.get_screen_transform()*point
 Input.parse_input_event(touch)
 await process_frame

func tap(b: Button):
 if b==null: return
 var pt: Vector2=visible_place(b).get_center()
 if emulate_finger:
  await finger(pt,true)
  await finger(pt,false)
 else:
  click(pt,true)
  click(pt,false)
 await process_frame

func swipe(from: Vector2,to: Vector2):
 if emulate_finger:
  await finger(from,true)
  var origin:=from
  var transform:=root.get_screen_transform()
  for step in range(1,5):
   var point:=from.lerp(to,step/4.0)
   var drag=InputEventScreenDrag.new()
   drag.index=0
   drag.position=transform*point
   drag.relative=drag.position-transform*origin
   Input.parse_input_event(drag)
   await process_frame
   origin=point
  await finger(to,false)
 else:
  click(from,true)
  drag_to(from,to)
  click(to,false)
 await process_frame

func run():
 var args:=OS.get_cmdline_user_args()
 emulate_finger="--finger" in args
 if emulate_finger:
  Input.emulate_mouse_from_touch=true
  Input.use_accumulated_input=false
 if "--wide" in args:
  root.size=Vector2i(1440,648)
  await process_frame
 elif "--small" in args:
  root.size=Vector2i(854,480)
  await process_frame
 var inner:=Rect2(50,10,1050,615)
 var safe:=MOBILE.fit_rect(inner)
 check(inner.grow(.01).encloses(safe*Rect2(Vector2.ZERO,MOBILE.DESIGN)),"inset safe area")
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 if "--ko" in args:
  menu.set_language("ko")
  menu.show_main()
 menu.muted=true
 for i in range(3): menu.opened[i]=100
 menu.credits=1000
 audit(menu.root,"HQ")
 check(collect(menu.root).size()==3,"command deck has three primary actions")
 for caption in ["PLAY","FLEET","MORE"]:
  var btn: Button=find(menu.root,caption)
  check(btn.text==L10N.t(caption) and btn.icon!=null,"main menu keeps "+caption+" beside its icon")
 await tap(find(menu.root,"MORE"))
 audit(menu.root,"More")
 check(collect(menu.root).size()==7,"More has six choices plus Back")
 await tap(find(menu.root,"RECORDS"))
 audit(menu.root,"Service record")
 await tap(find(menu.root,"Normal"))
 audit(menu.root,"Stage records")
 await swipe(Vector2(850,350),Vector2(270,350))
 check(menu.record_page==1,"records finger swipe")
 await tap(find(menu.root,"PREV"))
 check(menu.record_page==0,"records previous page")
 await tap(find(menu.root,"BACK"))
 check(menu.current_screen=="more","records Back returns to More")
 await tap(find(menu.root,"SETTINGS"))
 check(find(menu.root,"STANDARD")!=null or menu.low_power,"Settings tap")
 audit(menu.root,"Settings")
 menu.show_play()
 audit(menu.root,"Play")
 await tap(find(menu.root,"ENDLESS · BOSS RUSH"))
 check(menu.current_screen=="endless","endless opens separate hub")
 audit(menu.root,"Endless hub")
 await tap(find(menu.root,"BACK"))
 check(menu.current_screen=="play","endless Back returns to Play")
 await tap(find(menu.root,"ENDLESS · BOSS RUSH"))
 await tap(find(menu.root,"START ENDLESS"))
 var endless=menu.battle
 endless.set_process(false)
 endless.wave_number=5
 endless.start_endless_wave()
 endless.spawn_endless_boss()
 endless.update_hud()
 audit(endless.ui_layer,"Endless warning")
 check(endless.endless_panel.visible and endless.endless_panel.mouse_filter==Control.MOUSE_FILTER_IGNORE,"warning ignores touch")
 await swipe(Vector2(1050,105),Vector2(650,105))
 check(endless.camera_x>0.0,"drag passes through warning")
 endless.endless_warning_timer=0.0
 endless.update_hud()
 audit(endless.ui_layer,"Endless boss HP")
 check(endless.endless_bar.visible and endless.endless_bar.mouse_filter==Control.MOUSE_FILTER_IGNORE,"HP bar ignores touch")
 await tap(endless.harbor_tab)
 check(endless.dock_harbor,"upgrade tab works during boss")
 menu.finish_leave()
 menu.show_play()
 var credits_before: int=menu.credits
 var record_before: Array=menu.opened.duplicate()
 await tap(find(menu.root,"LEARN TO PLAY"))
 var learn=menu.battle
 check(is_instance_valid(learn) and learn.training,"Learn to Play launches")
 learn.set_process(false)
 audit(learn.ui_layer,"Learn patrol")
 check(not learn.unit_buttons[2].visible and learn.unit_buttons[0].visible and not learn.fleet_rail.visible,"lesson starts with one ship card")
 await tap(learn.unit_buttons[0])
 check(learn.training_step==1 and learn.orders[0].kind==0,"lesson Patrol tap")
 await tap(learn.harbor_tab)
 audit(learn.ui_layer,"Learn income")
 await tap(learn.upgrade_buttons[0])
 check(learn.training_step==2 and learn.lv[0]==1,"lesson Income tap")
 await tap(learn.fleet_tab)
 audit(learn.ui_layer,"Learn destroyer")
 await tap(learn.unit_buttons[2])
 check(learn.training_step==3 and learn.orders[-1].kind==2,"lesson Destroyer tap")
 for i in range(950):
  learn._process(.045)
  if learn.result!="": break
 check(learn.result=="Victory" and learn.battle_sinks>=2,"lesson can finish through ordinary gameplay")
 check(menu.credits==credits_before and menu.opened==record_before,"lesson does not alter campaign progress")
 await tap(find(learn.debrief,"RETURN TO MENU"))
 menu.show_fleet_hub()
 audit(menu.root,"Fleet hub")
 menu.show_difficulty()
 audit(menu.root,"Difficulty")
 menu.mode="campaign"
 menu.show_stages()
 audit(menu.root,"Stages")
 for card in menu.root.get_children():
  if card is Button and card.has_meta("stage"):
   for l in card.get_children():
    if l is Label:
     check(Rect2(Vector2.ZERO,card.size).encloses(Rect2(l.position,l.size)) and l.get_minimum_size().y<=l.size.y+1,"stage caption fit")
 menu.show_commanders()
 audit(menu.root,"Commanders")
 menu.show_shipyard()
 audit(menu.root,"Shipyard 1")
 menu.yard_page=1
 menu.show_shipyard()
 audit(menu.root,"Shipyard 2")
 menu.yard_page=2
 menu.show_shipyard()
 audit(menu.root,"Shipyard 3")
 menu.show_ship_preview(21)
 audit(menu.root,"Dossier")
 menu.show_research()
 audit(menu.root,"Research")
 menu.show_dorm()
 audit(menu.root,"Dorm")
 menu.show_missions()
 audit(menu.root,"Missions")
 menu.show_backup()
 audit(menu.root,"Save backup")
 menu.show_sandbox()
 audit(menu.root,"Sandbox")
 menu.show_skirmishes()
 audit(menu.root,"Open battle")
 menu.show_objective_drills()
 audit(menu.root,"Objective drills")
 menu.show_boss_drills()
 audit(menu.root,"Flagship drills")
 menu.show_classic_drills()
 audit(menu.root,"Classic flagships")
 menu.launch_classic_drill(7)
 audit(menu.root,"Briefing")
 await tap(find(menu.root,"SHOW TEXT"))
 check(menu.briefing_label.visible_characters==-1,"tap reveals briefing")
 await tap(find(menu.root,"START BATTLE"))
 var battle=menu.battle
 if not is_instance_valid(battle):
  check(false,"start battle hit target")
  return
 battle.set_process(false)
 battle.enemy_timer=1000
 audit(battle.ui_layer,"Battle fleet 1")
 check(battle.simple_controls and not battle.order_toggle.visible and battle.pause_button.size.x>=120,"simple controls are default and enlarge primary controls")
 check(battle.recommended_kind>=0,"a ready ship is suggested")
 await tap(battle.more_toggle)
 check(battle.menu_orders.visible,"orders remain accessible from Simple menu")
 audit(battle.more_cover,"Simple battle menu")
 await tap(battle.menu_orders)
 check(battle.order_cover.visible,"simple menu opens fleet orders")
 await tap(find(battle.order_cover,"Close"))
 await tap(battle.more_toggle)
 await tap(battle.layout_button)
 check(not battle.simple_controls and battle.order_toggle.visible,"detailed layout restores direct order controls")
 await tap(find(battle.more_cover,"Close"))
 audit(battle.ui_layer,"Detailed battle HUD")
 check(collect(battle.ui_layer).size()<=16,"default battle HUD has at most 16 buttons")
 var count: int=battle.units.size()
 await tap(battle.unit_buttons[0])
 check(battle.units.size()==count+1,"fleet card deploys exactly one unit")
 var starting_count: int=battle.units.size()
 var start_queue: int=battle.orders.size()
 for k in range(4):
  var last_offset: float=battle.fleet_offset
  await swipe(Vector2(1070,575),Vector2(110,575))
  check(battle.fleet_offset>last_offset,"swipe %d reveals more ships"%k)
  check(battle.units.size()==starting_count and battle.orders.size()==start_queue,"swiping does not deploy")
  check(battle.camera_x==0.0,"fleet swipe does not pan the battle")
  audit(battle.ui_layer,"Fleet scrolled %d"%k)
 check(is_equal_approx(battle.fleet_offset,battle.fleet_max_offset()),"swipes reach the end")
 await tap(battle.unit_buttons[-1])
 check(battle.units.size()==starting_count+1 and battle.units[-1].kind==battle.TORPEDO_BOMBER,"tap deploys the last ship")
 var edge_offset: float=battle.fleet_offset
 await swipe(Vector2(220,575),Vector2(645,575))
 check(battle.fleet_offset<edge_offset and battle.units.size()==starting_count+1,"reverse swipe scrolls back without deploying")
 var prior_offset: float=battle.fleet_offset
 await tap(battle.harbor_tab)
 await tap(battle.fleet_tab)
 check(is_equal_approx(prior_offset,battle.fleet_offset),"returning from Harbor retains position")
 await swipe(Vector2(780,585),Vector2(780,420))
 check(battle.units.size()==starting_count+1 and battle.camera_x==0.0,"vertical drag cannot deploy or pan")
 await tap(battle.harbor_tab)
 audit(battle.ui_layer,"Harbor upgrades")
 check(battle.upgrade_buttons[0].visible and not battle.unit_buttons[-1].visible,"Harbor takes over the same deck")
 check(battle.harbor_upgrades_tab.button_pressed and not battle.harbor_defenses_tab.button_pressed and not battle.aim_toggle.visible,"Base upgrades tab is selected")
 var levels_before: Array[int]=battle.lv.duplicate()
 await tap(battle.upgrade_next)
 check(battle.upgrade_page==1 and battle.upgrade_buttons[6].visible and not battle.upgrade_buttons[0].visible,"pager shows six new upgrades")
 audit(battle.ui_layer,"Harbor advanced upgrades")
 await swipe(Vector2(220,575),Vector2(1000,575))
 check(battle.upgrade_page==0 and battle.lv==levels_before and battle.camera_x==0.0,"harbor swipe returns without purchases or camera pan")
 await swipe(Vector2(1000,575),Vector2(220,575))
 check(battle.upgrade_page==1 and battle.lv==levels_before,"harbor swipe opens second page without purchases")
 for index in range(6,12):
  var before_level: int=battle.lv[index]
  await tap(battle.upgrade_buttons[index])
  check(battle.lv[index]==before_level+1 and battle.camera_x==0.0,"advanced upgrade tap purchases exactly once")
 await tap(battle.upgrade_prev)
 check(battle.upgrade_page==0,"previous page button")
 await tap(battle.harbor_upgrades_tab)
 check(not battle.harbor_defenses and battle.harbor_upgrades_tab.button_pressed,"active Base upgrades tab never toggles")
 await tap(battle.harbor_defenses_tab)
 check(battle.harbor_defenses_tab.button_pressed and not battle.harbor_upgrades_tab.button_pressed and battle.aim_toggle.visible,"Defenses & turret selected")
 audit(battle.ui_layer,"Harbor defenses")
 await tap(battle.harbor_defenses_tab)
 check(battle.harbor_defenses and battle.harbor_defenses_tab.button_pressed,"active Defenses tab never toggles")
 await tap(battle.harbor_upgrades_tab)
 check(not battle.harbor_defenses and not battle.aim_toggle.visible,"one tap switches to Base upgrades")
 await tap(battle.harbor_defenses_tab)
 # Android Back is delivered to the campaign, which owns the live match.
 menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(battle.dock_harbor and not battle.harbor_defenses and not battle.paused,"Android Back: Defenses to Base")
 menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(not battle.dock_harbor and not battle.paused,"Android Back: Base to Fleet")
 menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(battle.paused and battle.more_cover.visible,"Android Back: Fleet to pause menu")
 await tap(find(battle.more_cover,"Close"))
 if battle.paused: await tap(battle.pause_button)
 check(not battle.paused,"return from pause")
 # Direct world taps use the same finger route as dock controls.
 for world in [Vector2(48,battle.SEA-55),Vector2(125,battle.SEA-55)]:
  var point: Vector2=battle.get_global_transform_with_canvas()*world
  if emulate_finger:
   await finger(point,true)
   await finger(point,false)
  else:
   click(point,true)
   click(point,false)
  var defenses: bool=world.x>=90
  check(battle.dock_harbor and battle.harbor_defenses==defenses,"direct harbor tap selects the matching tab")
  check(battle.harbor_pulse_card==(battle.turret_button if defenses else battle.upgrade_buttons[5]),"direct harbor tap highlights its card")
 await tap(battle.defense_buttons[0])
 check(battle.defense_counts[0]==1,"defense button once")
 await tap(battle.aim_toggle)
 check(battle.aim_drawer.visible,"aim toggle")
 audit(battle.aim_drawer,"Aim drawer")
 var original: float=battle.artillery_angle
 await tap(find(battle.aim_drawer,"+"))
 check(battle.artillery_angle==original+5,"angle plus tap")
 await tap(find(battle.aim_drawer,"−"))
 check(battle.artillery_angle==original,"angle minus tap")
 await tap(battle.artillery_button)
 check(not battle.artillery_on,"fire switch")
 await tap(find(battle.aim_drawer,"Close"))
 check(not battle.aim_drawer.visible,"aim close")
 await tap(battle.order_toggle)
 check(battle.order_cover.visible,"orders drawer")
 audit(battle.order_cover,"Orders")
 await tap(battle.command_buttons[battle.HOLD])
 check(not battle.order_cover.visible and battle.command==battle.HOLD,"order tap and return")
 await tap(battle.more_toggle)
 check(battle.more_cover.visible,"More drawer")
 audit(battle.more_cover,"Battle More")
 await tap(battle.speed_button)
 check(battle.speed==2.0 and battle.more_cover.visible,"Speed reachable from More")
 await tap(find(battle.more_cover,"Fleet guide"))
 check(battle.guide_cover.visible and battle.paused,"guide modal pauses")
 audit(battle.guide_cover,"Guide")
 var page: float=battle.fleet_offset
 await tap(battle.fleet_tab)
 check(battle.fleet_offset==page and battle.dock_harbor,"modal blocks taps behind it")
 await tap(find(battle.guide_cover,"BACK TO BATTLE"))
 check(not battle.guide_cover.visible and not battle.paused,"guide restores battle")
 var y: float=280
 click(Vector2(540,y),true)
 drag_to(Vector2(540,y),Vector2(390,y))
 click(Vector2(390,y),false)
 check(battle.camera_x>100.0,"a water drag pans")
 await tap(find(battle.ui_layer,"Home"))
 check(battle.camera_x==0.0,"Home tap")
 # Inspect the hull with a real routed tap, including resized/safe-area viewports.
 battle.spawn(0,1)
 var chosen: Dictionary=battle.units[-1]
 chosen.x=550.0
 chosen.visual_y=battle.SEA
 var ship_point: Vector2=battle.get_global_transform_with_canvas()*battle.INSPECT.bounds(battle,chosen).get_center()
 var queue_before: int=battle.orders.size()
 if emulate_finger:
  await finger(ship_point,true)
  await finger(ship_point,false)
 else:
  click(ship_point,true)
  click(ship_point,false)
 check(battle.inspect_uid==chosen.uid and battle.inspect_panel.visible,"hull tap selects friendly ship")
 check(battle.orders.size()==queue_before,"inspection does not deploy a ship")
 var empty_point:=Vector2(340,250)
 if emulate_finger:
  await finger(empty_point,true)
  await finger(empty_point,false)
 else:
  click(empty_point,true)
  click(empty_point,false)
 check(battle.inspect_uid==-1 and not battle.inspect_panel.visible,"empty battlefield tap dismisses inspector")
 await swipe(ship_point,ship_point-Vector2(145,0))
 check(battle.camera_x>100.0 and battle.inspect_uid==-1,"drag from hull pans without inspecting")
 await tap(find(battle.ui_layer,"Home"))
 click(Vector2(66,580),true)
 drag_to(Vector2(66,580),Vector2(360,280))
 click(Vector2(360,280),false)
 check(battle.camera_x==0.0,"a drag from a fleet card does not pan")
 await tap(find(battle.ui_layer,"Enemy"))
 check(battle.camera_x>1000.0,"Enemy tap")
 battle.boss_state=2
 battle.enemy_hp=0
 battle._process(.02)
 check(battle.debrief.visible and battle.result_cover.visible,"debrief appears")
 audit(battle.result_cover,"Debrief")
 await tap(find(battle.debrief,"REPLAY"))
 check(not battle.debrief.visible and battle.result=="" and battle.fleet_offset==0.0,"replay resets the fleet row")
 battle.hacked_mode=false
 battle.stage=1
 battle.mission=0
 battle.restart(false)
 battle.enemy_timer=1000
 battle.cash=0.0
 battle.update_hud()
 check(battle.message.text.begins_with("목표:" if L10N.language=="ko" else "Goal:") and battle.queue_caption.text==L10N.t("Shipyard idle"),"goal and empty queue are visible")
 await tap(battle.unit_buttons[2])
 check(battle.dock_caption.text==L10N.t("%s unlocks at Stage %d.")%[L10N.t("Destroyer"),2] and battle.orders.is_empty(),"locked tap explains the unlock")
 await tap(battle.unit_buttons[0])
 check(battle.dock_caption.text==L10N.t("Need %d more coins for %s.")%[ceili(battle.DATA[0].cost-battle.cash),L10N.t("Patrol")],"shortfall tells player what to save")
 check(battle.orders.is_empty() and battle.cash==0.0,"blocked taps never spend coins")
 battle.cash=600.0
 battle.update_hud()
 check(battle.unit_buttons[0].text.ends_with("준비" if L10N.language=="ko" else "Ready"),"affordable ship reads Ready")
 await tap(battle.unit_buttons[0])
 await tap(battle.unit_buttons[1])
 check(battle.orders.size()==2,"two purchases queue exactly two ships")
 check(battle.unit_buttons[0].text.contains("건조" if L10N.language=="ko" else "Building") and battle.unit_buttons[1].text.ends_with(L10N.t("Waiting ×%d")%1),"cards show what builds first")
 check(battle.queue_caption.text.begins_with(L10N.t("Patrol")+":") and battle.queue_caption.text.ends_with("대기 +1" if L10N.language=="ko" else "+1 waiting"),"queue names the next ship and shows waiting count")
 await tap(battle.harbor_tab)
 check(not battle.queue_caption.visible,"ship queue does not overlap Harbor controls")
 await tap(battle.fleet_tab)
 battle.commander=3
 battle.skill_timer=.25
 battle.speed=2.0
 check(battle.ship_seconds({"left":4.0})==2,"ETA accounts for speed and a temporary boost")
 for i in range(100): battle._process(.05)
 check(battle.orders.is_empty() and battle.queue_caption.text==L10N.t("Shipyard idle"),"queue goes idle after launches")
 check(battle.battle_ships==2 and battle.dock_caption.text in [L10N.t("Swipe for more   ·   Tap the gold ship"),L10N.t("Swipe for more   ·   Tap a ready ship"),L10N.t("Swipe for more ships   ·   Tap to send")],"friendly ships launch and temporary feedback clears")
 await tap(find(battle.ui_layer,"More"))
 await tap(battle.layout_button)
 check(battle.simple_controls,"simple mode can be restored")
 await tap(find(battle.more_cover,"Leave battle"))
 check(battle.safety_open(),"leave confirmation opens")
 audit(battle.safety_cover,"Leave confirmation")
 await tap(battle.safety_cancel)
 check(battle.more_cover.visible and not battle.safety_open(),"cancel returns to battle menu")
 await tap(find(battle.more_cover,"Leave battle"))
 await tap(battle.safety_confirm)
 await process_frame
 menu.show_play()
 await tap(find(menu.root,"PRACTICE  /  HACKED MODE"))
 await tap(find(menu.root,"OPEN BATTLE"))
 await tap(find(menu.root,"PROJECTILE DRILL"))
 await process_frame
 var drill=menu.battle
 drill.set_process(false)
 audit(drill.ui_layer,"Projectile range")
 var art := {}
 for i in range(drill.unit_buttons.size()):
  var btn: Button=drill.unit_buttons[i]
  var card: Array=drill.SHOT_RANGE.CARDS[i]
  check(btn.text=="%s\n%s"%[L10N.t(card[0]),L10N.t(card[1])] and btn.icon!=null,"drill card preserves both lines and shows an icon")
  art[btn.icon.get_instance_id()]=true
 check(art.size()==drill.unit_buttons.size(),"every drill card has a distinct icon")
 var pause_icon: Texture2D=drill.pause_button.icon
 check(pause_icon!=null and drill.pause_button.text==L10N.t("Pause"),"compact Pause has icon and label")
 await swipe(Vector2(960,578),Vector2(116,578))
 check(drill.fleet_offset>600.0 and drill.projectiles.is_empty() and drill.camera_x==0.0,"range swipe never fires or pans")
 await tap(drill.unit_buttons[-1])
 check(drill.range_selected==drill.unit_buttons.size()-1 and drill.projectiles.size()==3,"last range card fires a single volley")
 await tap(drill.pause_button)
 drill.update_hud()
 check(drill.paused and drill.pause_button.text==L10N.t("Resume") and drill.pause_button.icon!=pause_icon,"pause changes both icon and label to Resume")
 await tap(find(drill.ui_layer,"Back"))
 check(not is_instance_valid(menu.battle),"range Back exits to menu")
 await tap(find(menu.root,"CLASSIC OPENINGS"))
 audit(menu.root,"Classic Openings")
 await tap(find(menu.root,"03  Richelieu"))
 await tap(find(menu.root,"START BATTLE"))
 var opening=menu.battle
 opening.set_process(false)
 audit(opening.ui_layer,"Classic Fleet")
 check(opening.boss_state==0 and opening.unit_buttons.size()==7,"Classic stage 3 starts with a curated roster and no boss")
 await tap(opening.more_toggle)
 await tap(find(opening.more_cover,"Frame check"))
 check(opening.frame_panel.visible and not opening.more_cover.visible,"Frame check is opt-in and leaves the battle playable")
 for i in range(60):
  opening.spawn([0,1,2,6,9,10,18][i%7],1)
  opening.spawn([14,9,6,0,21,3][i%6],-1)
  opening.units[-2].x=375.0+i*10
  opening.units[-1].x=699.0+i*10
 for i in range(14): opening._process(.05)
 print("Crowded Richelieu touch scene: ",opening.units.size()," units before input")
 check(opening.units.size()>=100,"crowded battle before touch")
 await swipe(Vector2(940,575),Vector2(560,575))
 check(opening.fleet_offset>0.0 and opening.orders.is_empty() and opening.camera_x==0.0,"crowded battle swipe does not deploy or pan")
 await tap(opening.unit_buttons[-1])
 check(opening.orders.size()==1 and opening.orders[0].kind==opening.AA_BOAT,"swipe reaches AA Boat; tap queues it once")
 check(opening.frame_check.swipes==1 and opening.frame_check.accepted==1 and opening.frame_check.blocked==0,"Frame check distinguishes swipe and accepted tap")
 check(opening.frame_check.peak_units>=100,"device overlay samples actual fleet load")
 await swipe(Vector2(560,575),Vector2(940,575))
 check(opening.orders.size()==1 and opening.camera_x==0.0,"reverse swipe under load does not queue units")
 await swipe(Vector2(940,575),Vector2(560,575))
 check(opening.frame_check.swipes==3 and opening.frame_check.accepted==1,"repeated swipes stay separate from deployment")
 opening.damage_base(-1,opening.home_hp+1)
 opening._process(.02)
 check(opening.result=="Defeat" and opening.debrief_line.text.begins_with(L10N.t("Next try: ")) and not opening.frame_panel.visible,"Defeat shows one tip and hides live metrics")
 audit(opening.result_cover,"Classic defeat debrief")
 print("Touch checks passed: ",checks," target rectangles on ",screens," screens, plus routed taps and camera gestures")
 quit(1 if failures else 0)
