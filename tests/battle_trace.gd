extends SceneTree
## Run in two revisions and diff TRACE lines to check behavior-preserving changes.
## Seeded matches cover campaign goals, a survival wave, and the projectile drill.
const MAPS := [
 [3,0,false,false],
 [2,1,false,false],
 [6,2,false,false],
 [7,3,false,false],
 [12,0,true,false],
 [9,0,false,true],
]

func _initialize():
 call_deferred("run")

func snapshot(battle,step: int) -> Dictionary:
 var fleet: Array = []
 for u in battle.units:
  fleet.append([u.uid,u.kind,u.side,quant(u.x),quant(u.visual_y),quant(u.hp),quant(u.velocity),u.detected,u.returning])
 var builds: Array = []
 for order in battle.orders:
  builds.append([order.kind,quant(order.left)])
 var shots: Array = []
 for p in battle.projectiles:
  shots.append([p.kind,p.side,quant(p.time),quant(p.flight),quant(p.damage)])
 return {"tick":step,"elapsed":quant(battle.elapsed),"cash":quant(battle.cash),"base":quant(battle.home_hp),
  "enemy":quant(battle.enemy_hp),"spawns":battle.battle_ships,"sunk":battle.battle_sinks,
  "arrived":battle.convoy_arrived,"lost":battle.convoy_lost,"repair":quant(battle.repair_work),
  "phase":battle.flagship_phase,"result":battle.result,"fleet":fleet,"builds":builds,"shots":shots,
  "headline":battle.hud.text,"goal":battle.message.text,"queue":battle.queue_caption.text}

func quant(value: float) -> int:
 return roundi(value*10000.0)

func run():
 for setup in MAPS:
  var battle=load("res://Main.tscn").instantiate()
  battle.configured=true
  battle.muted=true
  battle.difficulty=0
  battle.stage=setup[0]
  battle.mission=setup[1]
  battle.survival=setup[2]
  battle.projectile_drill=setup[3]
  battle.hacked_mode=setup[3]
  root.add_child(battle)
  battle.set_process(false)
  battle.rng.seed=21300+battle.stage
  var trace: Array[Dictionary]=[]
  for i in range(1560):
   match i:
    0: battle.deploy(0)
    6: battle.deploy(1)
    88: battle.upgrade(0)
    100: battle.deploy(2)
    160: battle.set_order(battle.HOLD)
    260: battle.set_order(battle.ADVANCE)
    320: battle.toggle_pause()
    330: battle.toggle_pause()
    360: battle.deploy(3)
    570: battle.deploy(6)
    750: battle.use_skill()
    890: battle.deploy(10)
    1110: battle.deploy(14)
   battle._process(.04)
   if i%120==0 or i==1559: trace.append(snapshot(battle,i))
  print("TRACE ",battle.stage," ",JSON.stringify(trace))
  battle.free()
 quit()
