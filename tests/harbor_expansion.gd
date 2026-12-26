extends SceneTree
const U=preload("res://harbor_upgrades.gd")
const H=preload("res://harbor_controls.gd")
const SIM=preload("res://battle_simulation.gd")
const CP=preload("res://battle_checkpoint.gd")
const L10N=preload("res://localization.gd")
var checks:=0
var failures:=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Harbor expansion: "+why)

func close(a: float,b: float,why: String):
 check(is_equal_approx(a,b),why+" (actual "+str(a)+", expected "+str(b)+")")

func fresh(b):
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

func audit_page(b,lang: String):
 var cards: Array[Button]=[]
 for c in b.upgrade_buttons:
  if c.visible: cards.append(c)
 check(cards.size()==6,"six cards per page "+lang)
 for c in cards:
  var idx: int=b.upgrade_buttons.find(c)
  var cap: Label=H.card_caption(c)
  check(c.get_rect().size==Vector2(181,110) and Rect2(0,0,1152,648).encloses(Rect2(c.position+b.upgrade_window.position,c.size)),"fixed touch rectangle")
  check(H.upgrade_rendered_text(c).contains(L10N.t("Lv %d/%d")%[b.lv[idx],15]) and H.upgrade_rendered_text(c).contains(U.preview(idx,b.lv[idx])),"localized level and effect")
  check(Rect2(Vector2.ZERO,c.size).encloses(cap.get_rect()) and cap.get_minimum_size().y<=cap.size.y,"entire caption fits")
  for line in cap.text.split("\n"):
   check(cap.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,cap.get_theme_font_size("font_size")).x<=cap.size.x,"font width "+line)
  var bar: ProgressBar=c.get_node("LevelProgress")
  check(bar.max_value==15 and bar.value==b.lv[idx] and Rect2(Vector2.ZERO,c.size).encloses(bar.get_rect()),"level progress")
  check(not cap.get_rect().intersects(bar.get_rect()),"progress doesn't overlap text")
  var badge: Label=c.get_node("MaxBadge")
  check(badge.visible==(b.lv[idx]==15) and not c.disabled,"max badge and tappability")
  if badge.visible:
   check(Rect2(Vector2.ZERO,c.size).encloses(badge.get_rect()) and not H.upgrade_labels(c).any(func(line):return badge.get_rect().intersects(line.get_rect())),"badge fits beside text "+str(badge.get_rect()))
   check(badge.get_minimum_size().y<=badge.size.y and badge.get_theme_font("font").get_string_size(badge.text,HORIZONTAL_ALIGNMENT_LEFT,-1,badge.get_theme_font_size("font_size")).x<=badge.size.x,"badge font fits")
   check(not badge.get_rect().intersects(c.get_node("CardIcon").get_rect()) and not badge.get_rect().intersects(bar.get_rect()),"badge clear of icon and progress")
  for other in cards:
   if other!=c: check(not c.get_rect().intersects(other.get_rect()),"no overlap")

func run():
 check(U.MAX_LV==15 and U.COUNT==12,"12 upgrades, max 15")
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.stage=10
 b.muted=true
 root.add_child(b)
 b.set_process(false)
 for i in range(U.COUNT):
  var old:=0
  for l in range(15):
   b.lv[i]=l
   var price: int=b.up_cost(i)
   check(price>old,"strictly rising price %d/%d"%[i,l+1])
   if i<6 and l<5: check(price==[130,150,190,140,120,250][i]+l*[105,120,145,110,90,200][i],"old cost")
   old=price
  check(not is_equal_approx(U.effect(i,0),U.effect(i,10)) and not is_equal_approx(U.effect(i,10),U.effect(i,15)),"effect progresses")
  for l in range(1,6):
   if i<6:
    var expected: float=[9.0*l,.15+.12*l,1.0+.3*l,3.0*l,1000.0+650*l,3000.0+600*l][i]
    close(U.effect(i,l),expected,"original effect")
 for l in [0,1,3,5,10,15]:
  check(U.battery_cap(l)==1+ceili(l/3.0) and U.battery_cap(l)<=6,"battery cap")
 for level in [0,10,15]: actual_effects(b,level)
 fresh(b)
 b.hacked_mode=true
 b.set_dock(true)
 for i in range(U.COUNT):
  for l in range(15): b.upgrade(i)
  check(b.lv[i]==15 and b.cash==0.0,"sandbox upgrades free to 15")
  b.upgrade(i)
  check(b.lv[i]==15 and b.cash==0.0 and b.harbor_notice==L10N.t("Already at maximum"),"MAX rejects without spend")
 b.hacked_mode=false
 b.cash=4000
 for i in range(U.COUNT):
  b.upgrade(i)
  check(b.lv[i]==15 and b.cash==4000,"paid MAX rejects")
 b.lv[5]=15
 b.turrets=6
 check(H.turret_state(b).reason==L10N.t("Already at maximum") and H.turret_state(b).state==L10N.t("MAX (Base Lv %d)")%15,"battery MAX")
 SIM.advance_economy(b,10.0)
 check(b.harbor_progress.size()==6 and b.harbor_progress.max()<=5.0 and b.harbor_progress.min()==5.0,"harbor art bounded by existing extent")
 check(H.pick_page(Vector2(48,b.SEA-55),b.SEA)==H.BASE_PAGE and H.pick_page(Vector2(125,b.SEA-55),b.SEA)==H.DEFENSE_PAGE and H.pick_page(Vector2(300,b.SEA),b.SEA)==H.NO_HARBOR,"unchanged pick regions")
 for lang in ["ko","en"]:
  L10N.set_language(lang)
  b.set_harbor_page(false)
  b.change_upgrade_page(-b.upgrade_page)
  b.lv.assign([0,3,7,10,14,15,0,3,7,10,14,15])
  b.cash=0.0
  b.update_hud()
  audit_page(b,lang)
  b.upgrade_next.pressed.emit()
  audit_page(b,lang)
  check(b.upgrade_page_label.text=="2/2" and b.upgrade_next.disabled,"second page counter")
  b.upgrade_prev.pressed.emit()
  check(b.upgrade_page_label.text=="1/2" and b.upgrade_prev.disabled,"first page counter")
 b.change_upgrade_page(1)
 b.hacked_mode=true
 b.lv.assign(U.zeros())
 for slot in range(6):
  var key:=InputEventKey.new()
  key.keycode=KEY_1+slot
  key.pressed=true
  b._unhandled_input(key)
 check(b.lv==[0,0,0,0,0,0,1,1,1,1,1,1],"keys 1-6 address current page")
 b.handle_back()
 check(not b.dock_harbor,"Back from page two returns to Fleet")
 b.set_dock(true)
 b.hacked_mode=false
 # Drive every possible next-level caption with a worst-case SHORT state.
 for lang in ["en","ko"]:
  L10N.set_language(lang)
  b.cash=0.0
  for l in range(16):
   b.lv.fill(l)
   b.update_hud()
   for c in b.upgrade_buttons:
    var lines:=H.upgrade_labels(c)
    for row in range(lines.size()):
     var caption: Label=lines[row]
     check(caption.get_minimum_size().y<=caption.size.y and Rect2(Vector2.ZERO,c.size).encloses(caption.get_rect()),"all levels font height")
     check(caption.get_theme_font("font").get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,caption.get_theme_font_size("font_size")).x<=caption.size.x,"all levels font width "+caption.text)
     for earlier in range(row):
      check(not caption.get_rect().intersects(lines[earlier].get_rect()),"caption lines separate")
     check(not caption.get_rect().intersects(c.get_node("LevelProgress").get_rect()),"caption leaves level bar clear")
 b.lv.assign([0,3,7,10,14,15,0,3,7,10,14,15])
 b.update_hud()
 var state:=CP.capture(b)
 b.lv=U.zeros()
 check(CP.restore(b,state,false) and b.lv==state.lv and b.upgrade_page==1 and b.harbor_progress==state.harbor_progress,"12-level roundtrip")
 var legacy: Dictionary=state.duplicate(true)
 legacy.lv=[1,2,3,4,5,5]
 legacy.erase("upgrade_page")
 check(CP.valid(legacy) and CP.restore(b,legacy,false) and b.lv==[1,2,3,4,5,5,0,0,0,0,0,0] and b.upgrade_page==0,"six-level legacy snapshot")
 var malformed: Dictionary=state.duplicate(true)
 malformed.lv=[-9,100,3,4,5,6,7,8,9,10,11,200]
 malformed.harbor_progress=[-3.0,17.0,2.0,3.0,4.0,5.0]
 check(CP.restore(b,malformed,false) and b.lv[0]==0 and b.lv[1]==15 and b.lv[11]==15 and b.harbor_progress[0]==0.0 and b.harbor_progress[1]==5.0,"checkpoint clamps numbers")
 malformed.lv[0]="invalid"
 check(not CP.valid(malformed),"non-numeric level rejected")
 b.restart(false)
 check(b.lv.count(0)==12,"restart resets all twelve")
 b.queue_free()
 await process_frame
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.set_process(false)
 menu.muted=true
 menu.credits=832
 menu.record_totals.battles=12
 var data: Dictionary=JSON.parse_string(menu.backup_text())
 check(data.iron_tide==2 and menu.apply_backup(data) and menu.credits==832 and menu.record_totals.battles==12,"v2 roundtrip")
 var legacy_backup: Dictionary=data.duplicate(true)
 legacy_backup.iron_tide=1
 check(menu.apply_backup(legacy_backup) and menu.record_totals.battles==12,"legacy v3.6 code with records")
 legacy_backup.erase("records")
 check(menu.apply_backup(legacy_backup) and menu.record_totals.battles==0 and menu.restore_last_import() and menu.record_totals.battles==12,"v3.5 legacy code and undo")
 menu.launch_training()
 var learn=menu.battle
 learn.set_process(false)
 learn.deploy(0)
 learn.set_dock(true)
 check(learn.upgrade_buttons.filter(func(c): return c.visible).size()==1 and learn.upgrade_buttons[0].visible and not learn.upgrade_next.visible,"training only income")
 menu.finish_leave()
 menu.launch_classic_opening(0)
 menu.start_battle()
 var classic=menu.battle
 classic.set_process(false)
 classic.set_dock(true)
 var cash: float=classic.cash
 classic.upgrade(6)
 check(classic.lv.count(0)==12 and classic.cash==cash and not classic.upgrade_next.visible and classic.upgrade_limit(0)==5,"classic rules unchanged, new upgrades blocked")
 menu.finish_leave()
 menu.queue_free()
 await process_frame
 print("Harbor expansion: %d assertions, %d failures"%[checks,failures])
 quit(1 if failures else 0)
