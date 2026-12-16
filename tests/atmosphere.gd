extends SceneTree
const FX=preload("res://battle_atmosphere.gd")
func _initialize():
 call_deferred("test")
func test():
 var a=FX.new()
 a.reset(330,3,1,false)
 a.plume(Vector2(300,296),1.0,0,true,3)
 var p: Vector2=a.smoke.front().p
 a.waterburst(300.0,1.1)
 a.fragments(Vector2(300,305),1.0)
 assert(a.spray.size()>6 and a.debris.size()==11 and not a.ripples.is_empty())
 for i in range(30): a.step(1.0/60)
 assert(a.smoke.front().p.y<p.y-5 and a.smoke.front().v.x>15)
 assert(a.ripples.size()>1,"Some spray should return to the sea")
 for i in range(105): a.step(1.0/60)
 assert(a.spray.is_empty() and a.debris.any(func(q): return q.floating))
 for i in range(400): a.step(1.0/60)
 assert(not a.busy(),"No effects survive expiration")
 a.reset(330,3,3,false)
 a.plume(Vector2(300,296),1.0)
 a.step(0.0)
 assert(a.smoke.front().age==0)
 for i in range(34): a.step(1.0/60)
 assert(a.smoke.front().v.x<0.0,"Storm wind changes sign")
 for saver in [false,true]:
  a.reset(330,3,1,saver)
  for i in range(240):
   a.plume(Vector2(300,200),1.0,0,true,4)
   a.waterburst(300,1.8)
   a.fragments(Vector2(300,300),1.2)
  assert(a.smoke.size()==(38 if saver else FX.SMOKE_LIMIT))
  assert(a.spray.size()==(40 if saver else FX.SPRAY_LIMIT))
  assert(a.debris.size()==(12 if saver else FX.DEBRIS_LIMIT))
  assert(a.ripples.size()==(12 if saver else FX.RIPPLE_LIMIT))
 assert(FX.cloud_texture().get_image().get_pixel(32,32).a>.45)
 var battle=load("res://Main.tscn").instantiate()
 battle.configured=true
 battle.hacked_mode=true
 battle.muted=true
 root.add_child(battle)
 battle.set_process(false)
 battle.enemy_timer=1000.0
 battle.spawn(3,1)
 var ship: Dictionary=battle.units.back()
 ship.x=380.0
 ship.hp=ship.max_hp*.25
 battle._process(.04)
 assert(not battle.atmosphere.smoke.is_empty(),"A damaged hull emits smoke")
 battle.add_impact(Vector2(450,battle.SEA),battle.FX_SPLASH,17.0,.5)
 assert(not battle.atmosphere.spray.is_empty(),"A water hit triggers spray")
 battle.hit_unit(ship,ship.max_hp*3.0,battle.FX_BOMB)
 assert(not battle.atmosphere.debris.is_empty(),"A destroyed surface ship leaves debris")
 var before: float=battle.atmosphere.clock
 battle.paused=true
 battle._process(.04)
 assert(battle.atmosphere.clock==before,"Pausing freezes cosmetic physics")
 battle.restart(false)
 assert(not battle.atmosphere.busy(),"Restart leaves no particles from the last battle")
 battle.queue_free()
 print("Atmosphere checks passed: wind, spray return, buoyancy, expiration, pause, and performance caps")
 quit()
