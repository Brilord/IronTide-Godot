extends SceneTree
const GAME=preload("res://main.gd")
var errors=0

func _initialize():
 call_deferred("run")

func expect(ok: bool,message: String):
 if ok: return
 errors+=1
 push_error(message)

func bomber_fixture(b: Node,kind: int,count: int) -> Dictionary:
 b.units.clear()
 b.projectiles.clear()
 b.effects.clear()
 b.spawn(kind,1)
 var air: Dictionary=b.units[0]
 air.x=481 if kind==GAME.DIVE_BOMBER else 458
 air.visual_y=163
 var targets: Array[Dictionary]=[]
 for k in range(count):
  b.spawn(4,-1)
  b.units[-1].x=520+k*4
  targets.append(b.units[-1])
 b.bomber_tick(air,.04)
 var full: float=b.strike_power(air)
 for p in b.projectiles: b.resolve_bomb(p)
 var total: float=0.0
 var hit: int=0
 var per_ship: float=0.0
 for u in targets:
  var lost: float=u.max_hp-u.hp
  total+=lost
  per_ship=maxf(per_ship,lost)
  if lost>.05: hit+=1
 return {"full":full,"total":total,"hit":hit,"per_ship":per_ship}

func run():
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 b.stage=6
 root.add_child(b)
 b.set_process(false)
 expect(GAME.DATA[GAME.AA_BOAT].range<GAME.DATA[13].range,"Escort should cover farther than the AA Boat")
 expect(b.game_counter(GAME.AA_BOAT,9)>1.0 and b.game_counter(GAME.AA_BOAT,0)<1.0,"AA Boat needs a clear air niche and weak surface fire")
 var cheap: float=GAME.DATA[GAME.AA_BOAT].dmg/GAME.DATA[GAME.AA_BOAT].rate*b.game_counter(GAME.AA_BOAT,9)
 var escort: float=GAME.DATA[13].dmg/GAME.DATA[13].rate*b.game_counter(13,9)
 expect(cheap<escort*.65,"AA Boat should not match the escort's output")
 b.spawn(9,-1)
 b.units[0].x=490
 var test_fighter: Dictionary=b.units[0]
 expect(b.nearest_target({"side":1,"x":240.0,"kind":GAME.AA_BOAT},4,GAME.DATA[GAME.AA_BOAT].range).is_empty(),"AA Boat must respect shorter range")
 expect(b.nearest_target({"side":1,"x":240.0,"kind":13},4,GAME.DATA[13].range)==test_fighter,"Escort must protect the bigger radius")
 b.units.clear()
 for i in [4,3,12,12,12]:
  b.spawn(i,1)
  b.units[-1].x=405
 var heavily_damaged: Dictionary=b.units[0]
 var second_damaged: Dictionary=b.units[1]
 heavily_damaged.hp*=.25
 second_damaged.hp*=.50
 var heavy_before: float=heavily_damaged.hp
 var light_before: float=second_damaged.hp
 for i in range(2,5): b.tender_tick(b.units[i],1.0)
 expect(is_equal_approx(heavily_damaged.hp-heavy_before,19.0),"Multiple tenders must not stack on a single patient")
 expect(is_equal_approx(second_damaged.hp-light_before,19.0),"A spare tender should service a different ship")
 var spread:=bomber_fixture(b,GAME.LEVEL_BOMBER,4)
 var isolated:=bomber_fixture(b,GAME.LEVEL_BOMBER,1)
 var dive:=bomber_fixture(b,GAME.DIVE_BOMBER,4)
 expect(spread.total>isolated.total and spread.total<=spread.full*1.86+0.05,"Level bomber keeps splash without multiplying full damage onto every ship")
 expect(spread.per_ship<=spread.full*.66+0.05,"One level-bomber pass must not erase a single hull through overlap")
 expect(dive.hit==1 and dive.per_ship>isolated.per_ship,"Dive bomber should focus one target and hit it harder")
 print("Balance checks: AA Boat air DPS ",snappedf(cheap,.01)," vs escort ",snappedf(escort,.01),"; level bomber isolated ",snappedf(isolated.total,.01),", clustered 4 hulls ",snappedf(spread.total,.01),"; dive hits ",dive.hit," target")
 b.queue_free()
 await process_frame
 quit(1 if errors else 0)
