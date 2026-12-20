extends SceneTree
## Deterministic headless simulation stress (not a GPU or phone benchmark).
const SIM=preload("res://battle_simulation.gd")
const CLASSIC=preload("res://classic_openings.gd")
var failures:=0
var checks:=0
const MIX=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,18,19,20,21,22,23,24]

func _initialize():
 call_deferred("run")

func expect(ok: bool, detail: String):
 checks+=1
 if not ok:
  failures+=1
  if failures<=20: push_error(detail)

func add_unit(b,kind: int,side: int,index: int):
 b.spawn(kind,side)
 var u: Dictionary=b.units.back()
 u.x=1300.0-side*(55.0+float(index%19)*22.0)
 u.last_x=u.x
 u.cool=float(index%5)*.09
 if kind in [b.FORTRESS,b.SUB_FORTRESS]: u.fixed=true

func limits(b):
 var a=b.atmosphere
 var saver: bool=b.low_power
 expect(b.units.size()<=b.MAX_UNITS,"unit cap")
 expect(b.projectiles.size()<=b.MAX_PROJECTILES,"projectile cap")
 expect(b.flights.size()<=48 and b.muzzle_glows.size()<=70,"sortie and muzzle caps")
 expect(b.effects.size()<=b.MAX_DRAW_IMPACTS,"impact cap")
 expect(b.wrecks.size()<=(b.WRECKS.SAVER_LIMIT if saver else b.WRECKS.LIMIT),"wreck cap")
 expect(a.smoke.size()<=(38 if saver else a.SMOKE_LIMIT),"smoke cap")
 expect(a.spray.size()<=(40 if saver else a.SPRAY_LIMIT),"spray cap")
 expect(a.debris.size()<=(12 if saver else a.DEBRIS_LIMIT),"debris cap")
 expect(a.ripples.size()<=(12 if saver else a.RIPPLE_LIMIT),"ripple cap")
 expect(a.shocks.size()<=(10 if saver else a.SHOCK_LIMIT),"shockwave cap")
 expect(b.shot_art.sinks.size()<=(9 if saver else b.SHOT_ART.SINK_LIMIT),"water miss cap")
 expect(b.shot_art.bursts.size()<=(10 if saver else b.SHOT_ART.BURST_LIMIT),"water burst cap")
 expect(is_finite(b.cash) and b.cash>=0.0 and is_finite(b.home_hp) and is_finite(b.enemy_hp),"finite economy / base state")
 var seen: Dictionary={}
 for u in b.units:
  expect(not seen.has(u.uid),"duplicate unit ID")
  seen[u.uid]=true
  expect(u.hp>0.0 and u.hp<=u.max_hp+.001 and is_finite(u.hp) and is_finite(u.x) and is_finite(u.visual_y),"live unit state")
  expect(u.x>=0.0 and u.x<=b.FIELD,"unit inside battlefield")
 for p in b.projectiles:
  expect(p.a.is_finite() and p.b.is_finite() and is_finite(p.time) and is_finite(p.damage) and p.flight>0.0,"finite projectile state")

func replay_clean(b):
 b.restart(false)
 expect(b.units.is_empty() and b.projectiles.is_empty() and b.orders.is_empty() and b.flights.is_empty(),"replay clears combat objects")
 expect(b.wrecks.is_empty() and b.effects.is_empty() and b.muzzle_glows.is_empty() and b.sinking.is_empty(),"replay clears effects")
 expect(not b.atmosphere.busy() and not b.shot_art.busy(),"replay clears particle pools")
 expect(b.result=="" and not b.paused and b.elapsed==0.0 and b.next_unit_id==0,"replay resets session")

func trial(b,saver: bool,seed: int):
 b.low_power=saver
 b.weather=seed%4
 replay_clean(b)
 b.rng.seed=seed
 b.enemy_timer=100000.0
 b.boss_state=2
 b.auto_return=false
 b.camera_x=724.0
 for i in range(b.MAX_UNITS):
  add_unit(b,MIX[i%MIX.size()],1 if i%2==0 else -1,i)
 expect(b.units.size()==140,"full mixed fleet")
 var times: Array[float]=[]
 var peak_shots:=0
 var peak_shocks:=0
 var peak_wrecks:=0
 var max_mem:=0.0
 var min_alive:=140
 for frame in range(1400):
  if frame==300: b.set_order(b.HOLD)
  if frame==420: b.set_order(b.ADVANCE)
  if frame==680: b.set_order(b.FALL_BACK)
  if frame==800: b.set_order(b.ADVANCE)
  if frame%140==0 and frame>0:
   while b.units.size()<b.MAX_UNITS:
    var i: int=b.units.size()+frame
    add_unit(b,MIX[i%MIX.size()],1 if i%2==0 else -1,i)
  if frame==540:
   b.paused=true
   var snapshot: Array=[b.elapsed,b.units.size(),b.projectiles.size(),b.units.map(func(u):return u.x)]
   for j in range(12): b._process(.04)
   expect(snapshot==[b.elapsed,b.units.size(),b.projectiles.size(),b.units.map(func(u):return u.x)],"pause freezes battle under load")
   b.paused=false
  var start:=Time.get_ticks_usec()
  b._process(.04)
  times.append(float(Time.get_ticks_usec()-start)/1000.0)
  peak_shots=maxi(peak_shots,b.projectiles.size())
  peak_shocks=maxi(peak_shocks,b.atmosphere.shocks.size())
  peak_wrecks=maxi(peak_wrecks,b.wrecks.size())
  min_alive=mini(min_alive,b.units.size())
  if frame%20==0:
   limits(b)
   max_mem=maxf(max_mem,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
 times.sort()
 expect(peak_shots>50 and peak_shocks>0 and peak_wrecks>0 and min_alive<140,"stress actually exercises ordnance and destruction")
 print("Fleet stress (saver=",saver,", seed=",seed,"): peak=140, projectiles=",peak_shots,", shockwaves=",peak_shocks,", wrecks=",peak_wrecks,", simulation p95=",snappedf(times[ceili(times.size()*.95)-1],.01),"ms, engine static peak=",snappedf(max_mem,.1)," MiB")
 replay_clean(b)

func flagship_capacity(b):
 b.survival=false
 b.restart(false)
 expect(b.regular_unit_limit()==139,"reserve flagship slot")
 for i in range(b.regular_unit_limit()): add_unit(b,0,1,i)
 expect(not b.can_deploy(0) and not b.can_build_defense(3),"ordinary and defense deployment respect reserved slot")
 b.sandbox_wave()
 expect(b.units.size()==139,"sandbox wave respects reserved slot")
 b.enemy_timer=0.0
 SIM.spawn_enemy_group(b,.1)
 expect(b.units.size()==139,"campaign enemy wave respects reserved slot")
 b.classic_pacing=CLASSIC.profile(0)
 b.enemy_timer=0.0
 CLASSIC.send_wave_ship(b,.1)
 expect(b.units.size()==139,"Classic enemy wave respects reserved slot")
 b.classic_pacing={}
 b.orders.append({"kind":0,"left":.01,"total":1.0})
 SIM.launch_ready_ships(b,.1)
 expect(b.units.size()==139 and b.orders.size()==1,"shipyard waits for space")
 b.damage_base(1,b.enemy_hp)
 expect(b.units.size()==140 and b.boss_state==1 and b.units.back().boss,"flagship always fits within hard cap")
 b.units.pop_front()
 SIM.launch_ready_ships(b,.1)
 expect(b.units.size()==140 and b.orders.is_empty(),"queue resumes once space opens")

func run():
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 b.hacked_mode=true
 b.survival=true
 b.stage=12
 root.add_child(b)
 b.set_process(false)
 trial(b,false,8100)
 var nodes:=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
 trial(b,true,8103)
 trial(b,false,8102)
 expect(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))==nodes,"replays do not accumulate scene nodes")
 flagship_capacity(b)
 print("Fleet stress: ",checks," checks, ",failures," failures.")
 b.queue_free()
 await process_frame
 quit(1 if failures else 0)
