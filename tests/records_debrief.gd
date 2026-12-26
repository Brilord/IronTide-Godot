extends SceneTree
const R=preload("res://record_store.gd")
const L10N=preload("res://localization.gd")
const CHECKPOINT=preload("res://battle_checkpoint.gd")
const SIM=preload("res://battle_simulation.gd")
var failures=0
var checks=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Records/debrief: "+why)

func finish(b,won: bool):
 b.result="Victory" if won else "Defeat"
 if won and not b.training and not b.hacked_mode and b.classic_pacing.is_empty():
  b.battle_won.emit(b.stage,b.difficulty,3)
 b.show_debrief()

func leave(menu):
 menu.finish_leave()

func check_label(l: Label,area: Rect2):
 if not l.visible: return
 check(area.grow(.5).encloses(Rect2(l.position,l.size)),"label inside panel "+l.text)
 check(l.get_minimum_size().y<=l.size.y+.5,"label actual font height "+l.text)
 if l.autowrap_mode==TextServer.AUTOWRAP_OFF:
  check(l.get_theme_font("font").get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x<=l.size.x+1,"label actual font width "+l.text)

func run():
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.muted=true
 menu.set_process(false)
 var cfg:=ConfigFile.new()
 cfg.set_value("campaign","1",12)
 cfg.set_value("campaign","ratings",{"1:1":3})
 cfg.set_value("meta","credits",405)
 cfg.save(menu.SAVE)
 menu.read_save()
 check(menu.opened[1]==12 and menu.credits==405 and menu.record_totals==R.defaults() and menu.record_stages.is_empty(),"legacy save defaults without lost progress")
 menu.mode="campaign"
 menu.opened[1]=2
 menu.difficulty=1
 menu.commander=1
 menu.selected_stage=2
 menu.start_battle()
 var b=menu.battle
 b.set_process(false)
 check(b.battle_coins_earned==0.0,"starting cash excluded")
 b.cash=0.0
 b.gain_cash(123)
 SIM.advance_economy(b,1.0)
 check(b.battle_coins_earned>123,"passive income tracked")
 b.spawn(0,1)
 b.spawn(0,-1)
 b.hit_unit(b.units[-1],999999,b.FX_SHELL)
 b.hit_unit(b.units[-1],999999,b.FX_SHELL)
 b.hit_unit(b.units[-2],999999,b.FX_SHELL)
 check(b.battle_sinks==1 and b.battle_ships==1 and b.battle_ships_lost==1,"deployed, loss, sink counted once")
 var state:=CHECKPOINT.capture(b)
 check(state.battle_ships_lost==1 and state.battle_coins_earned==b.battle_coins_earned,"new checkpoint fields")
 state.erase("battle_ships_lost")
 state.erase("battle_coins_earned")
 check(CHECKPOINT.valid(state),"legacy checkpoint still valid")
 b.elapsed=90.0
 b.home_hp=b.max_home()
 finish(b,true)
 check(b.debrief_next.visible and b.can_next_operation(),"next operation available")
 check(menu.record_totals.battles==1 and menu.record_totals.victories==1 and menu.record_totals.sunk==1 and menu.record_totals.lost==1,"cumulative record")
 check(menu.record_stages["1:2"].clears==1 and menu.record_stages["1:2"].best_stars==3 and b.record_flags.size()==2,"first record")
 b.show_debrief()
 check(menu.record_totals.battles==1,"no double report")
 b.next_stage()
 await process_frame
 await process_frame
 b=menu.battle
 b.set_process(false)
 check(b.stage==3 and b.difficulty==1 and b.commander==1 and b.result=="","next stage starts immediately with same officer")
 check(b.battle_coins_earned<5.0 and b.battle_ships_lost==0,"new battle resets stats")
 leave(menu)
 menu.mode="campaign"
 menu.selected_stage=2
 menu.start_battle()
 b=menu.battle
 b.set_process(false)
 b.elapsed=60
 b.home_hp=b.max_home()
 b.battle_coins_earned=10000
 finish(b,true)
 check(menu.record_stages["1:2"].best_time_ms==60000 and menu.record_stages["1:2"].clears==2 and b.record_flags.size()==2,"strictly improved time and score")
 for language in ["ko","en"]:
  L10N.set_language(language)
  b.debrief.hide()
  b.show_debrief()
  var area:=Rect2(Vector2.ZERO,b.debrief.size)
  for l in b.debrief.get_children():
   if l is Label: check_label(l,area)
   if l is Button and l.visible:
    check(area.encloses(Rect2(l.position,l.size)) and l.size.y>=45 and l.size.x>=60,"debrief button fit")
 b.handle_back()
 await process_frame
 await process_frame
 check(not is_instance_valid(menu.battle),"debrief Back routes to campaign")
 var backup: String=menu.backup_text()
 var saved: Dictionary=JSON.parse_string(backup)
 var totals: Dictionary=menu.record_totals.duplicate()
 menu.record_totals=R.defaults()
 menu.record_stages={}
 check(menu.apply_backup(saved) and menu.record_totals==totals,"backup roundtrip")
 menu.record_totals=R.defaults()
 menu.record_stages={}
 menu.read_save()
 check(menu.record_totals==totals and menu.record_stages["1:2"].clears==2,"disk persistence")
 saved.erase("records")
 saved.iron_tide=1
 check(menu.apply_backup(saved) and menu.record_totals==R.defaults(),"legacy backup imports")
 for mode in ["campaign","training","survival","hacked","classic_opening","story"]:
  menu.mode=mode
  menu.selected_stage=100 if mode=="campaign" else 2
  menu.opened[1]=100
  if mode=="classic_opening": menu.classic_selection=0
  menu.start_battle()
  b=menu.battle
  b.set_process(false)
  finish(b,mode!="survival")
  check(not b.debrief_next.visible,"next hidden for "+mode)
  if mode=="campaign": check(b.debrief_complete.visible,"final operation note")
  leave(menu)
  menu.classic_selection=-1
 menu.mode="campaign"
 menu.selected_stage=2
 menu.start_battle()
 b=menu.battle
 b.set_process(false)
 finish(b,false)
 check(not b.debrief_next.visible,"defeat no next")
 leave(menu)
 for pair in [[false,false],[true,false],[false,true]]:
  menu.mode="hacked"
  menu.low_power=pair[0]
  menu.reduced_effects=pair[1]
  menu.start_battle()
  b=menu.battle
  b.set_process(false)
  for i in range(200):
   b.add_impact(Vector2(500,b.SEA-6),b.FX_DECK_BLAST,34,.8)
   b.polish.muzzle(Vector2(500,b.SEA-15),Vector2.RIGHT)
   b.polish.sink(500,b.SEA,80)
  check(b.effects.size()<=(0 if pair[1] else (70 if pair[0] else 140)),"impact cap")
  check(b.polish.sparks.size()<=b.polish.cap(b.POLISH.SPARK_LIMIT) and b.polish.flashes.size()<=b.polish.cap(b.POLISH.FLASH_LIMIT) and b.polish.oil.size()<=b.polish.cap(b.POLISH.OIL_LIMIT),"procedural caps")
  if pair[1]: check(not b.atmosphere.busy() and not b.shot_art.busy() and not b.polish.busy(),"reduced no particles")
  var before: String=str(b.polish.flashes)
  b.app_suspended=true
  b._process(.05)
  check(str(b.polish.flashes)==before,"suspended particles do not update")
  b.app_suspended=false
  leave(menu)
 menu.low_power=false
 menu.reduced_effects=false
 for language in ["ko","en"]:
  L10N.set_language(language)
  menu.open_records()
  for l in menu.root.get_children():
   if l is Label: check_label(l,Rect2(0,0,1152,648))
  menu.change_record_tab(1)
  for l in menu.root.get_children():
   if l is Label: check_label(l,Rect2(0,0,1152,648))
  menu.handle_back()
  check(menu.current_screen=="more","records Back routing")
 await process_frame
 menu.free()
 await process_frame
 print("Records/debrief checks: ",checks," failures: ",failures)
 quit(1 if failures else 0)
