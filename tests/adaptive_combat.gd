extends SceneTree
const DIR=preload("res://enemy_director.gd")
const SIM=preload("res://battle_simulation.gd")
const CAT=preload("res://fleet_catalog.gd")
const INSPECT=preload("res://unit_inspector.gd")
const WRECK=preload("res://wreck_effects.gd")
const EXP=preload("res://expansion.gd")
var checks:=0
var failures:=0

func _initialize():
 call_deferred("run")

func expect(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error(why)

func unit(b,id: int,side: int,x: float) -> Dictionary:
 b.spawn(id,side)
 var u: Dictionary=b.units.back()
 u.x=x
 u.last_x=x
 u.visual_y=b.SEA if CAT.DATA[id].lane==0 else (170.0 if CAT.DATA[id].lane==2 else b.SEA+40.0)
 u.y=u.visual_y
 u.cool=0.0
 return u

func test_director(b):
 var baseline: Array=[0,0,4,5]
 for threat in ["air","sub","heavy"]:
  for difficulty in [0,1,2]:
   var plan: Dictionary=DIR.plan(baseline,threat,20,300.0,difficulty)
   expect(plan.group.size()==baseline.size(),"same group size")
   expect(DIR.cost(plan.group)<=floori(DIR.cost(baseline)*(1.12 if difficulty<=1 else 1.22)),"budget bounded")
   expect(plan.changed<=difficulty,"bounded counter replacements")
   expect(plan.group.any(func(id):return CAT.DATA[id].lane==0),"retain surface screen")
   if difficulty==0: expect(plan.group==baseline,"Easy unchanged")
   else:
    expect(plan.changed>0 and plan.response==threat,"respond to dominant "+threat)
    expect(plan.group.any(func(id):return id in DIR.COUNTERS[threat]),"counter included")
   expect(plan==DIR.plan(baseline,threat,20,300.0,difficulty),"deterministic director")
 for stage in range(1,20):
  for threat in ["air","sub","heavy"]:
   var plan: Dictionary=DIR.plan(baseline,threat,stage,stage*9.0,2)
   for id in plan.group:
    if id not in baseline:
     expect(EXP.SHIP_UNLOCK[id]<=stage and EXP.SHIP_UNLOCK[id]*9<=stage*9.0,"counter unlock and pacing")
 b.units.clear()
 unit(b,4,-1,1450.0)
 unit(b,9,1,1500.0)
 unit(b,14,1,1400.0)
 expect(DIR.observed_threat(b.units,0,b.FIELD)=="air","observe aircraft")
 b.units[-1].x=200.0
 expect(DIR.observed_threat(b.units,0,b.FIELD)=="","must not observe distant ships")
 b.units.clear()
 unit(b,4,-1,1450.0)
 for i in range(2):
  var sub: Dictionary=unit(b,6,1,1400.0)
  sub.depth=.9
  sub.detected=false
 expect(DIR.observed_threat(b.units,0,b.FIELD)=="","must not observe hidden subs")
 for u in b.units:
  if u.side==1: u.detected=true
 expect(DIR.observed_threat(b.units,0,b.FIELD)=="sub","observe revealed subs")
 b.units.clear()
 unit(b,4,-1,1450.0)
 unit(b,4,1,1390.0)
 unit(b,5,1,1300.0)
 expect(DIR.observed_threat(b.units,0,b.FIELD)=="heavy","observe heavy hulls")
 b.stage=12
 b.elapsed=300.0
 b.difficulty=1
 b.squadron_number=3
 expect(DIR.adapt(b,[0,0,4]).changed==1,"Normal can adapt a live siege wave")
 b.squadron_number=4
 expect(DIR.adapt(b,[0,0,4]).changed==0,"Normal does not adapt every wave")
 b.difficulty=2
 expect(DIR.adapt(b,[0,0,4]).changed>0,"Hard can adapt consecutive waves")
 b.mission=b.OBJ.CONVOY
 expect(DIR.adapt(b,[0,0,4]).changed==0,"scripted convoy unchanged")
 b.mission=b.OBJ.SIEGE
 b.classic_index=2
 expect(DIR.adapt(b,[0,0,4]).changed==0,"Classic unchanged")
 b.classic_index=-1
 b.difficulty=1
 b.squadron_number=2
 b.squadron.clear()
 b.enemy_bias=[5]
 # Stage 12, third attack group: [2,4,7,12] already has one heavy counter.
 # Use air threat so a true replacement is necessary.
 b.units.clear()
 unit(b,4,-1,1450.0)
 unit(b,9,1,1390.0)
 unit(b,14,1,1300.0)
 b.form_enemy_squadron()
 expect(b.squadron_adapted and b.enemy_response=="air" and b.adapted_waves==1,"director integrated with live wave generation")
 var last: int=b.squadron.back()
 b.squadron.assign([last])
 b.enemy_timer=0.0
 SIM.spawn_enemy_group(b,.06)
 expect(b.units.back().kind==last,"stage bias must not undo an adapted squadron")
 b.restart(false)
 expect(not b.squadron_adapted and b.adapted_waves==0 and b.enemy_response=="","director resets")

func test_inspector(b):
 b.units.clear()
 b.auto_return=false
 b.enemy_timer=10000.0
 var ship:=unit(b,0,1,400.0)
 var center: Vector2=INSPECT.bounds(b,ship).get_center()
 expect(INSPECT.pick(b,center)==ship.uid,"tap selects friendly hull")
 var enemy:=unit(b,9,-1,445.0)
 expect(INSPECT.describe(b,ship).message.contains("Cannot hit aircraft"),"wrong target class explains counter")
 enemy.hp=0.0
 var target:=unit(b,0,-1,750.0)
 expect(INSPECT.describe(b,ship).message.contains("out of range"),"range diagnostic")
 target.x=470.0
 ship.cool=1.0
 expect(INSPECT.describe(b,ship).message.contains("Reloading"),"reload diagnostic")
 ship.cool=0.0
 expect(INSPECT.describe(b,ship).message.contains("Ready to attack"),"ready diagnostic")
 b.paused=true
 expect(INSPECT.describe(b,ship).message=="Battle paused.","paused diagnostic")
 b.paused=false
 target.hp=0.0
 b.command=b.HOLD
 expect(INSPECT.describe(b,ship).message.contains("Holding"),"hold diagnostic")
 b.command=b.ADVANCE
 ship.x=b.FIELD-115.0
 b.boss_state=1
 expect(INSPECT.describe(b,ship).message.contains("shielded"),"flagship diagnostic")
 b.boss_state=2
 expect(INSPECT.describe(b,ship).message.contains("enemy base"),"harbor engagement")
 ship.x=400.0
 b.inspect_uid=ship.uid
 b.update_hud()
 expect(b.inspect_panel.visible and b.inspect_title.text.begins_with("Patrol"),"inspector displays selected unit")
 ship.hp=0.0
 b.update_hud()
 expect(not b.inspect_panel.visible and b.inspect_uid==-1,"dead selection clears")
 b.restart(false)
 var hunter:=unit(b,2,1,400.0)
 var unseen:=unit(b,6,-1,430.0)
 unseen.depth=.85
 unseen.detected=false
 expect(not INSPECT.describe(b,hunter).message.contains("Ready to attack"),"undetected submarine is not a target")
 expect(INSPECT.describe(b,hunter).message.contains("Sonar"),"general sonar advice without revealing contact")
 unseen.detected=true
 expect(INSPECT.describe(b,hunter).message.contains("Ready to attack"),"detected submarine can be attacked")

func test_wrecks(b):
 b.restart(false)
 b.enemy_timer=10000.0
 b.camera_x=0.0
 for id in [4,9,6]:
  var victim:=unit(b,id,-1,440.0+id)
  victim.detected=true
  var reward_before: int=b.battle_sinks
  b.hit_unit(victim,victim.hp*5.0,b.FX_SHELL)
  b.hit_unit(victim,victim.max_hp*5.0,b.FX_SHELL)
  expect(b.battle_sinks==reward_before+1,"one reward for one destruction")
  var w: Dictionary=b.wrecks.back()
  var start: Dictionary=WRECK.pose(w,b.SEA)
  expect(w.lane==CAT.DATA[id].lane and start.at.is_finite(),"lane-specific finite wreck pose")
  b.tick_sinking(.55)
  var later: Dictionary=WRECK.pose(w,b.SEA)
  expect(later.at.y>start.at.y and later.progress>0.0,"wreck descends progressively")
  var age: float=w.age
  b.tick_sinking(0.0)
  expect(w.age==age,"zero dt pauses wreck")
 for i in range(70):
  var victim:=unit(b,4,-1,500.0)
  b.hit_unit(victim,victim.hp*5.0,b.FX_SHELL)
 expect(b.wrecks.size()<=WRECK.LIMIT,"normal wreck cap")
 b.low_power=true
 var victim:=unit(b,4,-1,500.0)
 b.hit_unit(victim,victim.hp*5.0,b.FX_SHELL)
 expect(b.wrecks.size()<=WRECK.SAVER_LIMIT,"low power wreck cap")
 var boss_kind: int=b.boss_kind
 for id in [4,b.AIRSHIP,b.SUB_FORTRESS]:
  b.spawn(id,-1,true)
  var boss: Dictionary=b.units.back()
  boss.x=500.0
  boss.visual_y=b.SEA if CAT.DATA[id].lane==0 else (150.0 if CAT.DATA[id].lane==2 else b.SEA+55.0)
  boss.detected=true
  b.boss_state=1
  b.hit_unit(boss,boss.hp*5.0,b.FX_TORPEDO)
  expect(b.boss_state==2 and not b.sinking.is_empty() and b.sinking.duration>4.0,"flagship sequence by lane")
  b.tick_sinking(6.0)
  expect(b.sinking.is_empty(),"flagship sequence expires")
 expect(b.wrecks.is_empty(),"ordinary wrecks expire too")
 expect(b.boss_kind==boss_kind,"cosmetics never modify boss selection")
 b.restart(false)
 expect(b.wrecks.is_empty() and b.sinking.is_empty(),"replay resets destruction")

func run():
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 root.add_child(b)
 b.set_process(false)
 b.weather=0
 test_director(b)
 test_inspector(b)
 test_wrecks(b)
 print("Adaptive combat checks: ",checks," assertions, ",failures," failures. Director, inspection, destruction and replay.")
 b.queue_free()
 await process_frame
 quit(1 if failures else 0)
