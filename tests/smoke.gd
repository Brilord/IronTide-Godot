extends SceneTree
const EXP=preload("res://expansion.gd")
const OBJ=preload("res://objectives.gd")
const AUDIO=preload("res://battle_audio.gd")
const NAV=preload("res://fleet_motion.gd")
const ENCOUNTER=preload("res://encounters.gd")
const CLASSIC=preload("res://classic_roster.gd")
func _initialize():
 call_deferred("run")
func run():
 assert(EXP.CHAPTERS.size()==10)
 assert(OBJ.for_stage(2)==OBJ.CONVOY and OBJ.for_stage(6)==OBJ.NIGHT and OBJ.for_stage(7)==OBJ.REPAIR)
 for cue in ["ping","engine","impact","splash"]:
  var clip: AudioStreamWAV=AUDIO.get_cue(cue)
  assert(clip.get_length()>0.3 and clip.data.size()>2000)
  assert(clip==AUDIO.get_cue(cue))
 assert(AUDIO.get_cue("impact").data!=AUDIO.get_cue("splash").data)
 for cue in ["heavy","cannon","rapid","torpedo","flak","drop"]:
  assert(AUDIO.get_cue(cue,0).data!=AUDIO.get_cue(cue,2).data)
 assert(AUDIO.get_cue("sea").loop_mode==AudioStreamWAV.LOOP_FORWARD)
 assert(AUDIO.get_cue("storm").data!=AUDIO.get_cue("sea").data)
 assert(AUDIO.get_cue("sink").get_length()>2.0)
 for voice_event in ["air","repair","victory"]:
  for i in range(4):
   var clip=load("res://assets/comms/%s_%d.ogg"%[voice_event,i])
   assert(clip is AudioStream and clip.get_length()>.9)
 assert(EXP.OFFICERS.size()==20)
 assert(EXP.chapter(1)==0 and EXP.chapter(100)==9)
 for i in range(20):
  assert(ResourceLoader.exists("res://assets/commander_%d.webp"%i))
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 assert(is_instance_valid(menu.root) and is_instance_valid(menu.officer_card))
 menu.show_audio()
 assert(AudioServer.get_bus_index("IronMusic")>=0)
 assert(AudioServer.get_bus_index("IronEffects")>=0)
 assert(AudioServer.get_bus_index("IronComms")>=0)
 menu.show_ship_preview(15)
 assert(menu.root.get_children().any(func(n):return n.get_script()==preload("res://fleet_preview.gd")))
 var backup: Variant=JSON.parse_string(menu.backup_text())
 assert(menu.apply_backup(backup))
 backup.ship_levels.resize(17)
 backup.ship_levels[1]=3
 assert(menu.apply_backup(backup) and menu.ship_levels[1]==3 and menu.ship_levels[21]==0)
 assert(not menu.apply_backup({"iron_tide":1,"opened":[100,100,100]}))
 menu.show_main()
 assert(ResourceLoader.exists("res://assets/bridge_v10.webp") and ResourceLoader.exists("res://assets/sea_v10.webp"))
 # Preserve Array[int] type on the dynamically instantiated campaign node.
 for i in range(3):
  menu.opened[i]=100
 menu.choose_difficulty(1)
 assert(menu.page==9)
 menu.commander=19
 menu.selected_stage=100
 menu.show_briefing()
 assert(menu.briefing_label.visible_characters==0)
 menu.type_briefing(0.30)
 assert(menu.briefing_label.visible_characters>0 and menu.briefing_label.visible_ratio<1.0)
 menu.skip_button.pressed.emit()
 assert(menu.briefing_label.visible_characters==-1)
 menu.start_battle()
 await process_frame
 var battle=menu.battle
 assert(battle.stage==100)
 assert(battle.radio_card.visible and not battle.debrief.visible)
 battle.toggle_radio()
 assert(not battle.radio_card.visible)
 battle.toggle_radio()
 assert(battle.radio_card.visible and battle.radio_text.text.length()>0)
 assert(battle.commander==19)
 battle.set_process(false)
 assert(EXP.SHIP_CLASSES.size()==25 and EXP.SHIP_UNLOCK.size()==25)
 assert(menu.ship_levels.size()==25 and battle.ship_levels.size()==25)
 assert(battle.unit_buttons[0].visible and not battle.unit_buttons[10].visible)
 assert(battle.unit_buttons.size()==21)
 battle.spawn(4,1)
 var heavy: Dictionary=battle.units[-1]
 heavy.x=610
 battle.command_buttons[battle.HOLD].pressed.emit()
 battle._process(0.04)
 assert(heavy.x==610 and battle.command_buttons[battle.HOLD].button_pressed)
 battle.command_buttons[battle.FALL_BACK].pressed.emit()
 battle._process(0.04)
 var pulled_back: float=heavy.x
 assert(pulled_back<610.0)
 battle.command_buttons[battle.ADVANCE].pressed.emit()
 battle._process(0.04)
 assert(heavy.x>pulled_back)
 var old_condition: float=heavy.condition
 var old_handling: float=NAV.handling(heavy)
 battle.hit_unit(heavy,heavy.max_hp*.44,battle.FX_BOMB)
 assert(heavy.condition>old_condition and NAV.handling(heavy)<old_handling and NAV.action_rate(heavy)<1)
 battle.units.clear()
 battle.restart(false)
 battle.enemy_timer=1000
 for k in range(4): battle.spawn(0,1)
 assert(battle.units[0].file!=battle.units[1].file and battle.units[0].file==battle.units[3].file)
 for i in range(16): battle._process(.04)
 assert(battle.units[0].x>battle.units[3].x+18.0)
 var lead: Dictionary=battle.units[0]
 var old_v: float=lead.velocity
 battle.set_order(battle.HOLD)
 battle._process(.04)
 assert(lead.velocity<old_v and lead.velocity>0.0)
 for i in range(30): battle._process(.04)
 assert(absf(lead.velocity)<.01)
 battle.restart(false)
 battle.enemy_timer=1000
 battle.fleet_page_button.pressed.emit()
 assert(not battle.unit_buttons[0].visible and battle.unit_buttons[6].visible and not battle.defense_buttons[0].visible)
 battle.fleet_page_button.pressed.emit()
 assert(battle.unit_buttons[13].visible)
 battle.cash=1000
 battle.update_hud()
 battle.unit_buttons[13].pressed.emit()
 assert(battle.orders.size()==1 and battle.orders[0].kind==13)
 battle.orders.clear()
 battle.fleet_page_button.pressed.emit()
 assert(battle.unit_buttons[-1].visible and not battle.defense_buttons[0].visible)
 battle.unit_buttons[-1].pressed.emit()
 assert(battle.orders[0].kind==battle.TORPEDO_BOMBER)
 battle.orders.clear()
 battle.harbor_tab.pressed.emit()
 assert(battle.upgrade_buttons[0].visible and not battle.unit_buttons[-1].visible)
 battle.harbor_page_button.pressed.emit()
 assert(battle.defense_buttons[0].visible and not battle.upgrade_buttons[0].visible)
 battle.defense_buttons[0].pressed.emit()
 assert(battle.defense_counts[0]==1 and battle.defense_counts[1]==0)
 battle.fleet_tab.pressed.emit()
 battle.fleet_page_button.pressed.emit()
 assert(battle.unit_buttons[0].visible and not battle.unit_buttons[13].visible)
 for i in range(10,25):
  battle.spawn(i,1)
  assert(battle.units[-1].kind==i and battle.units[-1].hp>0)
  assert(battle.textures[battle.DATA[i].art] is Texture2D)
  assert(battle.textures[battle.DATA[i].art+"_enemy"] is Texture2D)
 battle.units.clear()
 battle.spawn(12,1)
 battle.spawn(0,1)
 battle.spawn(0,-1)
 battle.units[1].hp-=30
 battle.units[2].x=battle.units[0].x
 battle.units[2].hp-=30
 var before_heal: float=battle.units[1].hp
 var enemy_before: float=battle.units[2].hp
 battle.tender_tick(battle.units[0],0.5)
 assert(battle.units[1].hp>before_heal and battle.units[1].hp<=battle.units[1].max_hp)
 assert(battle.units[2].hp==enemy_before)
 assert(battle.game_counter(10,6)>1 and battle.game_counter(11,4)>1 and battle.game_counter(13,9)>1)
 battle.units.clear()
 assert(battle.projectile_style(11,0)==battle.FX_TORPEDO)
 assert(battle.projectile_style(13,2)==battle.FX_FLAK)
 assert(battle.projectile_style(10,1)==battle.FX_DEPTH)
 battle.fire_burst(Vector2.ZERO,Vector2(100,0),1,90.0,{},5,battle.FX_FLAK,3)
 assert(battle.projectiles.size()==3 and battle.projectiles[1].time<0.0)
 assert(is_equal_approx(battle.projectiles[0].damage+battle.projectiles[1].damage+battle.projectiles[2].damage,90.0))
 battle.projectiles.clear()
 battle.spawn(6,-1)
 battle.spawn(0,1)
 var sub: Dictionary=battle.units[0]
 var patrol: Dictionary=battle.units[1]
 sub.x=400
 sub.depth=0.82
 patrol.x=330
 battle.update_contacts()
 assert(not battle.contact_visible(sub))
 assert(battle.nearest_target(patrol,7,300).is_empty())
 battle.spawn(2,1)
 var sonar: Dictionary=battle.units[2]
 sonar.x=620
 battle.update_contacts()
 assert(battle.contact_visible(sub))
 assert(battle.nearest_target(sonar,3,300)==sub)
 assert(battle.projectile_style(sonar.kind,1)==battle.FX_DEPTH)
 sonar.x=800
 battle.update_contacts()
 assert(not battle.contact_visible(sub))
 sub.depth=0.1
 assert(battle.contact_visible(sub))
 battle.units.clear()
 battle.spawn(0,1)
 battle.spawn(0,-1)
 battle.units[0].x=430.0
 battle.units[1].x=540.0
 battle.units[0].cool=0.0
 battle._process(0.01)
 assert(battle.projectiles.size()==6)
 assert(battle.projectiles[0].kind==battle.FX_MACHINE_GUN)
 assert(battle.projectiles[1].time<0.0)
 var mount: Vector2=battle.weapon_mount(battle.units[0])
 assert(is_equal_approx(mount.distance_to(battle.projectiles[0].a),battle.barrel_length(battle.units[0],battle.FX_MACHINE_GUN)))
 var enemy_hp_before: float=battle.units[1].hp
 for tick in range(10): battle._process(0.035)
 assert(battle.units[1].hp<enemy_hp_before)
 battle.units.clear()
 battle.projectiles.clear()
 battle.deploy(0)
 assert(battle.orders.size()==1)
 battle.cash=1200.0
 battle.upgrade(5)
 battle.upgrade(2)
 assert(battle.lv[5]==1 and battle.lv[2]==1)
 assert(battle.home_hp==battle.max_home())
 var dock: Array[float] = [0,0,0,0,0,0]
 battle.HARBOR.advance(dock,battle.lv,0.25)
 assert(dock[2]>0.0 and dock[2]<1.0 and dock[5]==dock[2])
 battle.HARBOR.advance(dock,battle.lv,1.0)
 assert(dock[2]==1.0 and dock[5]==1.0 and dock[4]==0.0)
 assert(battle.game_counter(2,6)>1.0 and battle.game_counter(9,8)>1.0)
 assert(battle.game_counter(0,4)<1.0)
 battle.form_enemy_squadron()
 assert(not battle.squadron.is_empty())
 battle.use_skill()
 assert(battle.skill_cd>0)
 battle.damage_base(1,battle.enemy_hp)
 assert(battle.boss_state==1)
 menu.finish_leave()
 await process_frame
 menu.show_main()
 var balance: int=menu.credits
 var unlock_snapshot: Array=menu.opened.duplicate()
 menu.show_sandbox()
 menu.launch_sandbox(1)
 await process_frame
 var sandbox=menu.battle
 sandbox.set_process(false)
 assert(sandbox.hacked_mode and not sandbox.survival)
 sandbox.cash=0
 sandbox.deploy(13)
 assert(sandbox.units.size()==1 and sandbox.units[0].kind==13 and sandbox.orders.is_empty())
 sandbox.upgrade(5)
 sandbox.buy_turret()
 assert(sandbox.lv[5]==1 and sandbox.turrets==1 and sandbox.cash==0)
 sandbox.damage_base(-1,999999)
 assert(sandbox.home_hp==sandbox.max_home())
 sandbox.sandbox_wave()
 assert(sandbox.units.size()==7)
 assert(sandbox.units[-2].kind==sandbox.LEVEL_BOMBER)
 assert(sandbox.units[-1].kind==sandbox.DIVE_BOMBER)
 sandbox.units.clear()
 sandbox.enemy_timer=120
 sandbox.spawn(sandbox.LEVEL_BOMBER,1)
 sandbox.spawn(sandbox.MONITOR,-1)
 sandbox.spawn(0,1)
 sandbox.spawn(6,-1)
 var bomber: Dictionary=sandbox.units[0]
 var monitor: Dictionary=sandbox.units[1]
 var friendly: Dictionary=sandbox.units[2]
 var bottom: Dictionary=sandbox.units[3]
 bomber.x=460
 bomber.visual_y=140
 monitor.x=527
 friendly.x=527
 bottom.x=527
 var own_hull: float=friendly.hp
 var sub_hull: float=bottom.hp
 var target_hull: float=monitor.hp
 sandbox.bomber_tick(bomber,0.05)
 assert(bomber.run==1)
 assert(sandbox.projectiles.size()==3)
 assert(sandbox.projectiles[0].kind==sandbox.FX_BOMB and sandbox.projectiles[1].time<0.0)
 assert(sandbox.projectiles[0].target.is_empty())
 var first_bomb: Dictionary=sandbox.projectiles[0]
 sandbox.resolve_bomb(first_bomb)
 assert(monitor.hp<target_hull and friendly.hp==own_hull and bottom.hp==sub_hull)
 monitor.x=700
 target_hull=monitor.hp
 sandbox.resolve_bomb(first_bomb)
 assert(monitor.hp==target_hull and sandbox.effects[-1].kind==sandbox.FX_SPLASH)
 var saw_egress: bool=false
 for i in range(140):
  sandbox.bomber_tick(bomber,0.05)
  if bomber.run==2: saw_egress=true
  if bomber.run==0: break
 assert(saw_egress and bomber.run==0)
 sandbox.units.clear()
 sandbox.projectiles.clear()
 sandbox.spawn(sandbox.DIVE_BOMBER,-1)
 sandbox.spawn(13,1)
 sandbox.spawn(9,1)
 var diver: Dictionary=sandbox.units[0]
 var aa: Dictionary=sandbox.units[1]
 var fighter: Dictionary=sandbox.units[2]
 diver.x=602
 aa.x=530
 fighter.x=575
 assert(sandbox.nearest_target(aa,5,200)==diver)
 diver.hp=1.0
 diver.visual_y=151
 aa.cool=0
 fighter.cool=0
 # Interceptors get a shot before the dive bomber reaches release range.
 sandbox._process(0.01)
 assert(not sandbox.projectiles.is_empty() and sandbox.projectiles[0].kind==sandbox.FX_FLAK)
 for i in range(10): sandbox._process(0.025)
 assert(diver.hp<=0.0)
 assert(not sandbox.projectiles.any(func(p):return p.blast>0.0))
 sandbox.units.clear()
 sandbox.projectiles.clear()
 sandbox.boss_state=2
 sandbox.enemy_hp=0
 sandbox._process(0.01)
 assert(sandbox.result=="Victory" and sandbox.debrief.visible)
 assert(sandbox.debrief_medal.text=="PRACTICE COMPLETE")
 assert(menu.credits==balance and menu.opened==unlock_snapshot)
 menu.finish_leave()
 await process_frame
 menu.launch_drill(2,OBJ.CONVOY)
 assert(menu.briefing_label.text.contains("extraction"))
 menu.start_battle()
 await process_frame
 var escort=menu.battle
 escort.set_process(false)
 assert(escort.hacked_mode and escort.mission==OBJ.CONVOY)
 assert(escort.units.size()==3 and escort.units[0].kind==escort.TRANSPORT)
 assert(not escort.can_deploy(escort.TRANSPORT))
 escort.set_order(escort.HOLD)
 var transport_x: float=escort.units[0].x
 escort._process(0.04)
 assert(escort.units[0].x>transport_x)
 escort.hit_unit(escort.units[2],900000.0,escort.FX_SHELL)
 escort.units[0].x=OBJ.CONVOY_EXIT-0.1
 escort.units[1].x=OBJ.CONVOY_EXIT-0.1
 escort._process(0.04)
 assert(escort.result=="Victory" and escort.convoy_arrived==2 and escort.convoy_lost==1)
 assert(menu.credits==balance and menu.opened==unlock_snapshot)
 menu.finish_leave()
 await process_frame
 menu.launch_drill(7,OBJ.REPAIR)
 menu.start_battle()
 await process_frame
 var repair=menu.battle
 repair.set_process(false)
 assert(repair.mission==OBJ.REPAIR and repair.home_hp<repair.max_home())
 repair.spawn(0,-1)
 repair.units[-1].x=415.0
 assert(repair.tick_objective(1.0)=="" and repair.repair_blocked and repair.repair_work<0.1)
 repair.units[-1].x=630.0
 assert(repair.tick_objective(1.0)=="" and not repair.repair_blocked and repair.repair_work>=1.0)
 repair.repair_work=OBJ.REPAIR_TIME-0.01
 repair._process(0.04)
 assert(repair.result=="Victory")
 menu.finish_leave()
 await process_frame
 menu.show_main()
 menu.selected_stage=6
 menu.show_briefing()
 assert(menu.briefing_label.text.contains("60 seconds"))
 menu.start_battle()
 await process_frame
 var night=menu.battle
 night.set_process(false)
 assert(night.mission==OBJ.NIGHT and night.weather==1 and not night.hacked_mode)
 var enemy_start: float=night.enemy_hp
 night.damage_base(1,999999)
 assert(night.enemy_hp==enemy_start and night.boss_state==0)
 night.elapsed=OBJ.NIGHT_TIME-0.01
 night._process(0.04)
 assert(night.result=="Victory" and menu.credits>balance)
 menu.finish_leave()
 await process_frame
 menu.launch_fleet_drill()
 await process_frame
 var drill=menu.battle
 drill.set_process(false)
 assert(drill.hacked_mode and drill.fleet_drill and drill.units.size()==4)
 var crippled: Dictionary=drill.units[0]
 drill.enemy_timer=1000
 var x_start: float=crippled.x
 drill.auto_button.pressed.emit()
 drill._process(.04)
 assert(not drill.auto_return and not crippled.returning)
 drill.auto_button.pressed.emit()
 for i in range(30): drill._process(.04)
 assert(crippled.returning and crippled.x<x_start-3.0)
 var saw_aid: bool=false
 for i in range(800):
  drill._process(.04)
  if drill.units[1].get("repair_target") is Vector2: saw_aid=true
  if drill.repaired_ships>0: break
 assert(saw_aid and not crippled.returning and drill.repaired_ships==1)
 assert(crippled.hp/crippled.max_hp>=NAV.REJOIN_AT and crippled.condition<.25)
 menu.finish_leave()
 await process_frame
 for profile in [ENCOUNTER.BREAKWATER,ENCOUNTER.STORMGLASS,ENCOUNTER.SOUNDLESS]:
  menu.launch_boss_drill(profile)
  menu.start_battle()
  await process_frame
  var drill_boss=menu.battle
  drill_boss.set_process(false)
  drill_boss.muted=true
  assert(drill_boss.encounter==profile and drill_boss.flagship_phase==1)
  assert(drill_boss.units[0].kind==ENCOUNTER.HULLS[profile])
  var boss: Dictionary=drill_boss.units[0]
  var count_before: int=drill_boss.units.size()
  var extra: float=.80 if profile==ENCOUNTER.BREAKWATER else .58
  drill_boss.hit_unit(boss,boss.max_hp*extra,drill_boss.FX_BOMB)
  assert(drill_boss.flagship_phase==2 and drill_boss.units.size()>count_before)
  if profile==ENCOUNTER.SOUNDLESS:
   assert(drill_boss.weather==2)
   drill_boss._process(.03)
   assert(drill_boss.is_submerged(boss) and not drill_boss.contact_visible(boss))
   drill_boss.spawn(2,1)
   drill_boss.units[-1].x=boss.x-160.0
   drill_boss.update_contacts()
   assert(drill_boss.contact_visible(boss))
  elif profile==ENCOUNTER.STORMGLASS: assert(drill_boss.weather==3)
  drill_boss.hit_unit(boss,9999999.0,drill_boss.FX_BOMB)
  assert(drill_boss.boss_state==2 and not drill_boss.sinking.is_empty())
  drill_boss.tick_sinking(.75)
  assert(drill_boss.sinking.age>.70)
  menu.finish_leave()
  await process_frame
 assert(CLASSIC.BOSSES.size()==12)
 for k in range(CLASSIC.BOSSES.size()):
  var record: Dictionary=CLASSIC.BOSSES[k]
  menu.launch_classic_drill(k)
  assert(menu.briefing_label.text.begins_with(record.flavor))
  menu.start_battle()
  await process_frame
  var classic=menu.battle
  classic.set_process(false)
  assert(classic.boss_state==1 and classic.boss_kind==record.kind and classic.boss_name==record.name)
  assert(classic.units[0].boss and classic.units[0].kind==record.kind)
  assert(classic.units.size()>=2 and classic.units[0].x<1200)
  if k==11:
   classic.build_defense(1)
   classic.build_defense(2)
   classic.build_defense(3)
   classic.build_defense(4)
   assert(classic.defense_counts==[0,1,1,1,1] and classic.units[-1].kind==classic.SUB_FORTRESS)
   assert(classic.units[-1].fixed)
   classic.spawn(classic.TORPEDO_BOMBER,1)
   var plane: Dictionary=classic.units[-1]
   plane.x=classic.units[0].x-45.0
   classic.bomber_tick(plane,.02)
   assert(plane.run==1 and classic.projectiles[-1].kind==classic.FX_AIR_TORP)
  menu.finish_leave()
  await process_frame
 assert(menu.credits>0)
 menu.queue_free()
 print("Iron Tide smoke checks passed")
 quit(0)
