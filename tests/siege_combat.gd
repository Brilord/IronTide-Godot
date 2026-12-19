extends SceneTree

func _initialize():
 call_deferred("test")

func setup(b,side: int,ships: int=12):
 b.restart(false)
 b.enemy_timer=10000.0
 b.boss_state=2
 b.enemy_hp=1000000.0
 b.home_hp=1000000.0
 b.auto_return=false
 # Three long-range ships stop in each file ahead of the short-range screen.
 for i in range(3): b.spawn(4,side)
 for i in range(ships-3): b.spawn([0,1,10][i%3],side)
 for i in range(b.units.size()):
  var u: Dictionary=b.units[i]
  var x: float=2200.0-float(floori(float(i)/3.0))*72.0
  u.x=x if side==1 else b.FIELD-x
  u.last_x=u.x
  u.cool=0.0

func simulate(b,ticks: int) -> Dictionary:
 var fired: Dictionary={}
 for tick in range(ticks):
  var before: Dictionary={}
  for u in b.units: before[u.uid]=u.cool
  b._process(.04)
  for u in b.units:
   if u.cool>float(before.get(u.uid,0.0))+.01: fired[u.uid]=true
 return fired

func test():
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.hacked_mode=true
 b.muted=true
 root.add_child(b)
 b.set_process(false)
 for side in [1,-1]:
  setup(b,side)
  var fired: Dictionary=simulate(b,520)
  assert(fired.size()==12,"all 12 armed ships must get a firing position")
  assert(b.units.all(func(u):return b.base_gap(u)<=b.DATA[u.kind].range+1.0))
  assert(b.units.all(func(u):return u.x>=115.0 and u.x<=b.FIELD-115.0))
  if side==1: assert(b.enemy_hp<1000000.0)
  print("Siege firing participation (",side,"): ",fired.size(),"/",b.units.size())
 setup(b,1,48)
 var stress: Dictionary=simulate(b,1450)
 assert(stress.size()==48,"large fleets must also reach the harbor instead of backing up")
 assert(b.projectiles.size()<=b.MAX_PROJECTILES)
 print("Large fleet siege stress: ",stress.size(),"/",b.units.size())
 setup(b,1)
 b.set_order(b.HOLD)
 var hold: Array=b.units.map(func(u):return u.x)
 simulate(b,90)
 assert(b.units.map(func(u):return u.x)==hold,"hold order must never be overridden")
 setup(b,1)
 b.boss_state=1
 assert(not b.base_target_allowed(1) and not b.can_open_siege_formation(b.units[0]))
 simulate(b,30)
 assert(b.enemy_hp==1000000.0,"flagship gate prevents harbor damage")
 b.mission=b.OBJ.CONVOY
 assert(not b.base_target_allowed(1))
 b.mission=b.OBJ.SIEGE
 b.survival=true
 assert(not b.base_target_allowed(1))
 b.survival=false
 setup(b,1)
 b.spawn(b.SUPPORT_KIND,1)
 b.units[-1].x=2300.0
 assert(b.DATA[b.SUPPORT_KIND].mask==0)
 var helper: Dictionary=b.units[-1]
 simulate(b,12)
 assert(helper.cool==.5,"support ship must not shoot at harbor")
 setup(b,1)
 b.spawn(0,-1)
 var enemy: Dictionary=b.units[-1]
 var old_sinks: int=b.battle_sinks
 b.hit_unit(enemy,enemy.max_hp*3,b.FX_SHELL)
 b.hit_unit(enemy,enemy.max_hp*3,b.FX_SHELL)
 assert(b.battle_sinks==old_sinks+1,"one ship must pay one sinking reward")
 b.boss_state=2
 b.camera_x=b.FIELD-b.W
 b.enemy_hp=1.0
 b.damage_base(1,100.0)
 assert(b.enemy_hp<=0.0 and b.atmosphere.shocks.any(func(q):return q.size>=100.0))
 var count: int=b.atmosphere.shocks.size()
 b.damage_base(1,100.0)
 assert(b.atmosphere.shocks.size()==count,"base destruction should play once")
 b.queue_free()
 print("Siege checks passed: both fleets, hold orders, flagship protection, support ships, duplicate kill prevention, base destruction.")
 quit()
