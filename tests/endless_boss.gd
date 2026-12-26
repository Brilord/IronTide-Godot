extends SceneTree
const E=preload("res://endless.gd")
const U=preload("res://harbor_upgrades.gd")
const CP=preload("res://battle_checkpoint.gd")
const SIM=preload("res://battle_simulation.gd")
const R=preload("res://record_store.gd")
const L10N=preload("res://localization.gd")
var checks:=0
var failures:=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Endless: "+why)

func close(a: float,b: float,why: String):
 check(is_equal_approx(a,b),why+" (actual "+str(a)+", expected "+str(b)+")")

func fresh(b):
 b.weather=0
 b.restart(false)
 b.set_process(false)
 b.lv=U.zeros()
 b.cash=0.0
 b.home_hp=1000.0
 b.units.clear()
 b.projectiles.clear()
 b.research.fill(0)
 b.skill_timer=0.0
 b.skill_cd=0.0
 b.defense_counts=[0,0,0,0,0]
 b.turrets=0
 b.turret_timer=0.0

func projectile_damage(b) -> float:
 var total:=0.0
 for p in b.projectiles: total+=p.damage
 return total

func actual_effects(b,level: int):
 # Independent simulation checks, not just comparison of the preview math.
 fresh(b)
 b.lv[0]=level
 SIM.advance_economy(b,1.0)
 close(b.cash,19.0+b.stage*.55+U.effect(0,level),"Supply income")
 fresh(b)
 b.lv[1]=level
 b.spawn(0,-1)
 b.hit_unit(b.units[-1],100000.0,b.FX_SHELL)
 close(b.cash,b.DATA[0].cost*U.effect(1,level),"Recycler kill salvage")
 fresh(b)
 b.lv[2]=level
 close(b.shipyard_rate(),U.effect(2,level),"Actual factory rate")
 b.orders.append({"kind":0,"left":100.0})
 SIM.launch_ready_ships(b,1.0)
 close(b.orders[0].left,100.0-U.effect(2,level),"Factory order work")
 fresh(b)
 b.lv[3]=level
 SIM.advance_economy(b,1.0)
 close(b.home_hp,1000.0+U.effect(3,level),"Repairman base repair")
 b.spawn(0,1)
 var u: Dictionary=b.units[-1]
 u.hp=u.max_hp*.4
 u.returning=true
 u.quiet=10.0
 var before: float=u.hp
 b.maintain_fleet(.5)
 close(u.hp-before,u.max_hp*U.dock_repair(level)*.5,"Repairman dock hull repair")
 fresh(b)
 b.lv[4]=level
 b.gain_cash(100000.0)
 close(b.cash,U.effect(4,level),"Warehouse actual capacity")
 fresh(b)
 b.lv[5]=level
 close(b.max_home(),U.effect(5,level),"Base max HP")
 check(b.battery_cap()==1+ceili(level/3.0),"Battery cap scales slowly")
 fresh(b)
 b.lv[6]=level
 b.lv[7]=level
 b.spawn(0,-1)
 b.units[-1].x=220.0
 b.turrets=1
 SIM.advance_defenses(b,.1)
 check(not b.projectiles.is_empty(),"Battery fires")
 close(b.turret_timer,2.4*U.effect(6,level),"Ammo depot actual battery reload")
 close(projectile_damage(b),48.0*U.effect(7,level),"Fire control actual battery damage")
 fresh(b)
 b.lv[6]=level
 b.lv[7]=level
 b.spawn(9,-1)
 b.units[-1].x=220.0
 b.defense_counts[0]=1
 b.tick_defenses(.1)
 check(not b.projectiles.is_empty(),"Fixed AA defense fires")
 close(b.defense_cool[0],b.DEFENSES[0].rate*U.effect(6,level),"Fixed defense reload")
 close(projectile_damage(b),b.DEFENSES[0].dmg*U.effect(7,level),"Fixed defense damage")
 fresh(b)
 b.lv[8]=level
 b.spawn(9,-1)
 var aircraft: Dictionary=b.units[-1]
 aircraft.hp=1000.0
 b.hit_unit(aircraft,100.0,b.FX_FLAK)
 close(aircraft.hp,1000.0-100.0*U.effect(8,level),"AA intercept actual aircraft damage")
 b.spawn(0,1)
 var ally: Dictionary=b.units[-1]
 ally.hp=1000.0
 b.hit_unit(ally,100.0,b.FX_FLAK)
 close(ally.hp,900.0,"AA never buffs enemy damage")
 fresh(b)
 b.lv[9]=level
 SIM.advance_economy(b,1.0)
 close(b.cash,19.0+b.stage*.55+U.convoy_income(level),"Convoy passive income")
 if level>0:
  b.lv[9]=level-1
  b.lv[4]=15
  b.cash=9000.0
  var price: int=b.up_cost(9)
  b.upgrade(9)
  close(b.cash,9000.0-price+U.effect(9,level)-U.effect(9,level-1),"Convoy reserve paid once on purchase")
 fresh(b)
 b.lv[10]=level
 b.damage_base(-1,100.0)
 close(b.home_hp,1000.0-100.0*U.effect(10,level),"Shield actual home HP")
 fresh(b)
 b.lv[11]=level
 b.use_skill()
 close(b.skill_cd,U.effect(11,level),"Command post actual cooldown")


func fit(l: Label,area: Rect2):
 if not l.visible: return
 check(area.grow(.5).encloses(l.get_rect()),"label bounds "+l.text)
 check(l.get_minimum_size().y<=l.size.y+.5,"font height "+l.text)
 if l.autowrap_mode==TextServer.AUTOWRAP_OFF:
  check(l.get_theme_font("font").get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x<=l.size.x+1,"font width "+l.text)

func fit_screen(container: Node,area: Rect2):
 for node in container.get_children():
  if node is Label: fit(node,area)
  if node is Button and node.visible:
   check(area.grow(.5).encloses(node.get_rect()) and node.size.x>=60 and node.size.y>=45,"button bounds "+node.text)

func wipe(b):
 for u in b.units.duplicate():
  if u.side==-1: b.hit_unit(u,1000000000.0,b.FX_DEPTH)
 SIM.remove_spent_objects(b,0.0)

func run():
 for w in range(1,101):
  check(E.hp_scale(w+1)>E.hp_scale(w) and E.damage_scale(w+1)>=E.damage_scale(w) and E.damage_scale(w)<=2.2,"monotonic scaling")
  check(E.spawn_interval(w+1)<=E.spawn_interval(w) and E.spawn_interval(w)>=.65,"bounded interval")
  check(E.is_boss_wave(w)==(w%5==0) and E.boss_in(w)==(5-w%5)%5,"boss cadence")
  for stage in [1,2,5,15,30]:
   var roster:=E.wave_roster(w,stage)
   check(roster==E.wave_roster(w,stage),"deterministic roster")
   check(roster.size()>=3 and roster.size()<=14,"bounded roster")
   for kind in roster: check(E.EXP.SHIP_UNLOCK[kind]<=stage,"stage gate")
  if E.is_boss_wave(w):
   check(E.boss_kind(w)==[4,5,7][(w/5-1)%3] and E.boss_escorts(w).size()>=3 and E.boss_escorts(w).size()<=5,"boss kind and escorts")
   check(E.boss_reward(w+5)>E.boss_reward(w) and E.boss_hp_scale(w+5)>E.boss_hp_scale(w),"boss scaling")
 check(E.wave_roster(29).size()>E.wave_roster(1).size(),"late wave density")
 check(E.boss_name(20).contains("II") and E.boss_name(35).contains("III"),"tier suffix")
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.set_process(false)
 menu.muted=true
 menu.haptics_enabled=false
 menu.opened.assign([30,30,30])
 menu.difficulty=1
 menu.commander=0
 menu.research.fill(0)
 menu.ship_levels.fill(0)
 menu.record_totals=R.defaults()
 menu.record_stages={}
 menu.survival_best=0
 menu.pending_checkpoint={}
 for lang in ["ko","en"]:
  L10N.set_language(lang)
  menu.show_endless()
  fit_screen(menu.root,Rect2(0,0,1152,648))
  menu.handle_back()
  check(menu.current_screen=="play","hub Back")
 menu.launch_survival()
 var b=menu.battle
 b.set_process(false)
 check(b.survival and b.wave_number==1 and b.wave_queue==E.wave_roster(1,30),"initial roster")
 for level in [0,15]: actual_effects(b,level)
 fresh(b)
 b.lv[4]=15
 b.cash=0.0
 b.enemy_timer=0.0
 SIM.spawn_enemy_group(b,.1)
 check(b.units.is_empty(),"old timer ignored")
 for i in range(E.wave_roster(1,30).size()):
  SIM.spawn_enemy_group(b,E.spawn_interval(1))
 check(b.wave_queue.is_empty() and b.units.size()==E.wave_roster(1,30).size(),"staggered spawn")
 var hp: float=b.units[0].max_hp
 close(hp,b.DATA[b.units[0].kind].hp*E.hp_scale(1),"actual enemy HP")
 SIM.clear_endless_wave(b)
 check(b.wave_phase==0,"living enemies block clear")
 wipe(b)
 var before: float=b.cash
 SIM.clear_endless_wave(b)
 close(b.cash-before,E.wave_reward(1),"wave reward")
 check(b.wave_phase==1 and b.wave_timer==6.0 and b.endless_cleared()==1,"six-second supply break")
 SIM.clear_endless_wave(b)
 close(b.cash-before,E.wave_reward(1),"reward once")
 SIM.spawn_enemy_group(b,5.5)
 check(b.wave_number==1 and b.wave_phase==1,"break not over")
 SIM.spawn_enemy_group(b,.5)
 check(b.wave_number==2 and b.wave_phase==0 and not b.wave_queue.is_empty(),"next real wave")
 for w in [5,10,15,20,30]:
  fresh(b)
  b.lv[4]=15
  b.wave_number=w
  b.start_endless_wave()
  SIM.spawn_enemy_group(b,.01)
  var boss: Dictionary=b.units[0]
  check(boss.boss and boss.uid==b.endless_boss_uid and boss.kind==E.boss_kind(w),"mandatory boss")
  close(boss.max_hp,b.DATA[boss.kind].hp*E.hp_scale(w)*E.boss_hp_scale(w),"boss actual HP")
  close(b.strike_power(boss),b.DATA[boss.kind].dmg*E.damage_scale(w),"actual enemy damage")
  b.update_hud()
  check(b.endless_panel.visible and not b.endless_bar.visible and b.endless_warning_timer>0.0,"warning visible")
  SIM.spawn_enemy_group(b,E.WARNING_SECONDS)
  b.update_hud()
  check(b.endless_bar.visible and b.endless_panel.visible,"boss HP bar")
  var prior_queue: int=b.wave_queue.size()
  b.hit_unit(boss,boss.hp*.65,b.FX_DEPTH)
  check(b.flagship_phase==2 and b.wave_queue.size()>prior_queue,"phase two reinforcements")
  for lang in ["ko","en"]:
   L10N.set_language(lang)
   b.update_hud()
   fit(b.hud,Rect2(0,0,1152,76))
   fit(b.message,Rect2(0,0,1152,76))
   fit(b.endless_title,Rect2(Vector2.ZERO,b.endless_panel.size))
  var snap:=CP.capture(b)
  var q: Array=snap.wave_queue.duplicate()
  b.wave_queue.clear()
  b.wave_number=1
  check(CP.restore(b,snap,false) and b.wave_number==w and b.wave_queue==q and b.flagship_phase==2 and b.encounter==E.boss_encounter(w),"boss checkpoint")
  boss=b.units[0]
  before=b.cash
  b.hit_unit(boss,1000000000.0,b.FX_DEPTH)
  check(b.endless_bosses==1 and b.boss_state==2 and b.encounter==b.ENCOUNTER.STOCK and b.flagship_phase==0,"boss sink counted and encounter reset")
  close(b.cash-before,E.boss_reward(w)+b.DATA[boss.kind].cost*U.effect(1,0),"boss bonus and salvage")
  b.hit_unit(boss,1000000000.0,b.FX_DEPTH)
  check(b.endless_bosses==1,"duplicate impact cannot double reward")
  b.update_hud()
  check(not b.endless_panel.visible,"boss panel hidden")
  b.damage_base(1,100000000.0)
  check(b.tick_objective(0.0)!="Victory","no enemy base victory in survival")
  while not b.wave_queue.is_empty(): SIM.spawn_enemy_group(b,E.spawn_interval(w))
  wipe(b)
  SIM.clear_endless_wave(b)
  check(b.wave_phase==1,"boss and escorts cleared")
  snap=CP.capture(b)
  b.restart(false)
  check(CP.restore(b,snap,false) and b.wave_phase==1 and b.wave_timer==6.0 and b.endless_bosses==1,"supply checkpoint")
 var old:=CP.capture(b)
 for key in ["wave_phase","wave_timer","wave_queue","endless_bosses","endless_boss_uid","endless_warning_timer"]: old.erase(key)
 check(CP.valid(old) and CP.restore(b,old,false) and b.wave_phase==0 and b.wave_queue==E.wave_roster(b.wave_number,b.stage) and b.endless_bosses==0,"legacy timer checkpoint migration")
 b.wave_number=16
 b.wave_phase=0
 b.endless_bosses=3
 b.home_hp=0
 SIM.finish_objective(b,.1)
 check(b.result=="Defeat" and menu.survival_best==15 and menu.record_totals.survival_wave==15 and menu.record_totals.endless_boss_sinks==3 and b.record_flags==["WAVE","BOSS"],"defeat records wave and bosses")
 for lang in ["ko","en"]:
  L10N.set_language(lang)
  b.debrief.hide()
  b.show_debrief()
  fit_screen(b.debrief,Rect2(Vector2.ZERO,b.debrief.size))
  check(b.debrief_complete.visible and b.debrief_stat_labels[5].text==L10N.t("Bosses sunk: %d")%3,"boss debrief")
 check(menu.record_totals.endless_boss_sinks==3,"no duplicate record")
 menu.finish_leave()
 check(menu.current_screen=="endless","return to endless hub")
 menu.open_records()
 for lang in ["ko","en"]:
  L10N.set_language(lang)
  menu.show_records()
  fit_screen(menu.root,Rect2(0,0,1152,648))
 var data: Dictionary=JSON.parse_string(menu.backup_text())
 check(menu.apply_backup(data) and menu.record_totals.endless_boss_sinks==3 and menu.record_totals.endless_best_bosses==3,"backup round trip")
 menu.record_totals=R.defaults()
 menu.read_save()
 check(menu.record_totals.endless_boss_sinks==3,"save round trip")
 data.records.totals.erase("endless_boss_sinks")
 data.records.totals.erase("endless_best_bosses")
 check(menu.apply_backup(data) and menu.record_totals.endless_boss_sinks==0 and menu.record_totals.endless_best_bosses==0,"legacy v2 backup")
 menu.free()
 await process_frame
 print("Endless boss checks: ",checks," assertions, ",failures," failures.")
 quit(1 if failures else 0)
