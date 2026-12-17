extends SceneTree
const ART = preload("res://ordnance_art.gd")

func _initialize():
 call_deferred("test")

func test():
 var water:=330.0
 var origin:=Vector2(400.0,318.0)
 var finish:=Vector2(580.0,376.0)
 var entry:=ART.dive_entry(origin,finish,water)
 assert(ART.charge_point(origin,entry,finish,0.0,water)==origin)
 assert(ART.charge_point(origin,entry,finish,ART.DROP_ENTRY,water).distance_to(entry)<.01)
 var early: Vector2=ART.charge_point(origin,entry,finish,.48,water)
 var late: Vector2=ART.charge_point(origin,entry,finish,.79,water)
 assert(early.y>water and late.y>early.y and late.y<finish.y)
 assert(ART.charge_point(origin,entry,finish,1.0,water)==finish)
 var plane:=Vector2(354,147)
 assert(ART.aerial_point(plane,entry,finish,ART.AIR_ENTRY,water).distance_to(entry)<.01)
 assert(ART.aerial_point(plane,entry,finish,.35,water).y<water)
 assert(ART.aerial_point(plane,entry,finish,.85,water).y>water)
 assert(ART.splash_crossed(-.10,.24,.03) and not ART.splash_crossed(.24,.30,.03))
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.muted=true
 var progress_before: Array=menu.opened.duplicate()
 var credits_before: int=menu.credits
 menu.launch_sandbox(9,true)
 var b=menu.battle
 b.set_process(false)
 assert(b.projectile_drill and b.units.size()==5)
 var saw_charge:=false
 var saw_aerial:=false
 var saw_burst:=false
 var before_hp: Array=b.units.map(func(u):return u.hp)
 var before_cash: float=b.cash
 var kinds: Array=[b.FX_SHELL,b.FX_SHELL,b.FX_MACHINE_GUN,b.FX_FLAK,b.FX_ROCKET,b.FX_BOMB,b.FX_BOMB,b.FX_TORPEDO,b.FX_AIR_TORP,b.FX_DEPTH,b.FX_TRACER]
 var saw_miss:=false
 for j in range(kinds.size()):
  b.unit_buttons[j].pressed.emit()
  assert(b.range_selected==j and b.projectiles.size()>0 and b.projectiles[0].kind==kinds[j])
  var shot_count: int=b.projectiles.size()
  b.unit_buttons[(j+1)%kinds.size()].pressed.emit()
  assert(b.projectiles.size()==shot_count and b.range_selected==j)
  for i in range(48):
   b._process(.04)
   saw_charge=saw_charge or b.projectiles.any(func(p): return p.kind==b.FX_DEPTH and p.time>p.flight*ART.DROP_ENTRY)
   saw_aerial=saw_aerial or b.projectiles.any(func(p): return p.kind==b.FX_AIR_TORP and p.time>p.flight*ART.AIR_ENTRY)
   saw_burst=saw_burst or not b.shot_art.bursts.is_empty()
   saw_miss=saw_miss or not b.shot_art.sinks.is_empty()
  assert(b.projectiles.is_empty())
 assert(saw_charge and saw_aerial and saw_burst and saw_miss)
 assert(b.units.map(func(u):return u.hp)==before_hp and b.cash==before_cash and b.enemy_hp==b.max_enemy() and b.orders.is_empty())
 var lengths: Array[int]=[]
 for key in ["deck_hit","water_miss","deep_burst"]:
  var cue: AudioStreamWAV=b.AUDIO.get_cue(key)
  assert(cue.data.size()>0 and cue.data!=b.AUDIO.get_cue(key,1).data)
  assert(not cue.data.is_empty() and cue.data.count(0)<cue.data.size())
  lengths.append(cue.data.size())
 assert(lengths[0]<lengths[1] and lengths[1]<lengths[2])
 b.shot_art.reset(water,false)
 var hp: float=b.enemy_hp
 b.resolve_bomb({"b":Vector2(340,water),"side":1,"blast":20.0,"damage":77.0})
 assert(b.shot_art.sinks.size()==1 and b.enemy_hp==hp,"misses sink without applying another hit")
 b.paused=true
 b._process(.05)
 assert(b.shot_art.sinks.front().age==0.0)
 b.restart(false)
 assert(not b.shot_art.busy() and b.projectile_drill and b.units.size()==5)
 assert(menu.opened==progress_before and menu.credits==credits_before)
 for saver in [false,true]:
  b.shot_art.reset(water,saver)
  for i in range(80):
   b.shot_art.missed_bomb(340.0,1)
   b.shot_art.water_pulse(Vector2(500,360),true)
  assert(b.shot_art.sinks.size()==(9 if saver else ART.SINK_LIMIT))
  assert(b.shot_art.bursts.size()==(10 if saver else ART.BURST_LIMIT))
  b.shot_art.step(1.0)
  assert(not b.shot_art.busy())
 print("Projectile checks passed: entry, underwater phases, safe misses, replay, pause, and Battery Saver")
 menu.queue_free()
 quit()
