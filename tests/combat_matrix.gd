extends SceneTree
## Run all 25 x 25 attacker/target pairings for each side. Check targeting AND
## the real firing/flight/impact pipeline with a stationary victim.
const SIM = preload("res://battle_simulation.gd")
const GAME = preload("res://main.gd")
# Intentional design contract, independent of the production catalog.
# Bits: 1=surface, 2=submarine, 4=air; tender and transport are unarmed.
const TARGET_MASKS = [1,7,3,5,1,5,3,3,3,5,3,1,0,5,1,1,1,0,5,1,5,3,7,5,3]
const TARGET_LANES = [0,0,0,0,0,0,1,1,2,2,0,0,0,0,2,2,0,0,0,0,2,2,0,2,1]
var failures := 0
var damaged := 0
var blocked := 0
var checks := 0

func _initialize():
 call_deferred("run")

func expect(ok: bool, detail: String):
 checks+=1
 if not ok:
  failures+=1
  if failures<=25: push_error(detail)

func fixture(b,kind: int,side: int,x: float) -> Dictionary:
 b.spawn(kind,side)
 var u: Dictionary=b.units.back()
 u.x=x
 u.last_x=x
 u.fixed=true
 u.cool=0.0
 u.depth=.85 if TARGET_LANES[kind]==1 else 0.0
 u.detected=true
 u.visual_contact=true
 u.visual_y=b.SEA+40.0 if TARGET_LANES[kind]==1 else (185.0 if TARGET_LANES[kind]==2 else b.SEA)
 u.y=u.visual_y
 return u

func reset_fixture(b):
 b.units.clear()
 b.projectiles.clear()
 b.flights.clear()
 b.effects.clear()
 b.muzzle_glows.clear()
 b.wrecks.clear()
 b.atmosphere.reset(b.SEA,0,1,false)
 b.shot_art.reset(b.SEA,false)
 b.boss_state=1
 b.home_hp=b.max_home()
 b.enemy_hp=b.max_enemy()
 b.rng.seed=41081

func pair(b,kind: int,target_kind: int,side: int):
 reset_fixture(b)
 var a: Dictionary=fixture(b,kind,side,1100.0)
 var t: Dictionary=fixture(b,target_kind,-side,1100.0+side*35.0)
 t.cool=999.0
 t.run=2
 t.turn_x=t.x
 # Ensure that even a low-health target survives a normal single volley.
 t.max_hp=100000.0
 t.hp=t.max_hp
 var d: Dictionary=b.DATA[kind]
 var allowed: bool=(TARGET_MASKS[kind] & (1 << TARGET_LANES[target_kind]))!=0
 var label: String="%s -> %s (side %d)"%[d.name,b.DATA[target_kind].name,side]
 expect(d.mask==TARGET_MASKS[kind] and b.DATA[target_kind].lane==TARGET_LANES[target_kind],label+": catalog contract")
 expect(not b.nearest_target(a,d.mask,d.range).is_empty()==allowed,label+": target compatibility")
 var original: float=t.hp
 var friendly: float=a.hp
 SIM.advance_fleet(b,.04)
 var shot: bool=not b.projectiles.is_empty() or not b.flights.is_empty()
 expect(shot==allowed,label+": launch")
 for i in range(80):
  SIM.advance_sorties(b,.05)
  SIM.advance_projectiles(b,.05)
 expect((t.hp<original)==allowed,label+": actual damage")
 expect(is_equal_approx(a.hp,friendly),label+": friendly fire")
 expect(b.projectiles.is_empty() and b.flights.is_empty(),label+": ordnance expires")
 expect(b.home_hp==b.max_home() and b.enemy_hp==b.max_enemy(),label+": stray base damage")
 if t.hp<original: damaged+=1
 else: blocked+=1

func contact_checks(b):
 for kind in range(TARGET_MASKS.size()):
  if TARGET_MASKS[kind]==0: continue
  for side in [1,-1]:
   reset_fixture(b)
   var a: Dictionary=fixture(b,kind,side,1100.0)
   var target_kind: int=6 if TARGET_MASKS[kind]&2 else (0 if TARGET_MASKS[kind]&1 else 9)
   var t: Dictionary=fixture(b,target_kind,-side,1135.0)
   var reach: float=b.DATA[kind].range
   var mask: int=TARGET_MASKS[kind]
   expect(not b.nearest_target(a,mask,reach).is_empty(),"valid contact")
   t.side=side
   expect(b.nearest_target(a,mask,reach).is_empty(),"friendly exclusion")
   t.side=-side
   t.hp=0.0
   expect(b.nearest_target(a,mask,reach).is_empty(),"dead exclusion")
   t.hp=t.max_hp
   t.x=a.x+reach+1.0
   expect(b.nearest_target(a,mask,reach).is_empty(),"range exclusion")
   t.x=a.x+35.0
   if target_kind==6:
    t.detected=false
    expect(b.nearest_target(a,mask,reach).is_empty(),"hidden sub exclusion")
    t.depth=.2
    expect(not b.nearest_target(a,mask,reach).is_empty(),"surfaced sub visible")
   if side==1:
    b.weather=2
    t.visual_contact=false
    expect(b.nearest_target(a,mask,reach).is_empty(),"fog exclusion")
    t.visual_contact=true
    expect(not b.nearest_target(a,mask,reach).is_empty(),"fog contact restored")
    b.weather=0

func harbor_and_defense_checks(b):
 # Test every catalog unit against both harbors, plus the flagship gate.
 b.hacked_mode=false
 for kind in range(TARGET_MASKS.size()):
  for side in [1,-1]:
   reset_fixture(b)
   b.boss_state=2
   fixture(b,kind,side,b.base_center(side)-side*35.0)
   var allowed: bool=(TARGET_MASKS[kind]&1)!=0
   var start: float=b.enemy_hp if side==1 else b.home_hp
   SIM.advance_fleet(b,.04)
   for tick in range(80):
    SIM.advance_sorties(b,.05)
    SIM.advance_projectiles(b,.05)
   var after: float=b.enemy_hp if side==1 else b.home_hp
   expect((after<start)==allowed,"%s harbor damage side %d"%[b.DATA[kind].name,side])
   if side==1:
    reset_fixture(b)
    fixture(b,kind,side,b.base_center(side)-side*35.0)
    SIM.advance_fleet(b,.04)
    expect(b.projectiles.is_empty() and b.flights.is_empty(),"flagship blocks harbor shots: "+b.DATA[kind].name)
 # The three automatic harbor batteries have distinct target lanes.
 for index in range(3):
  for kind in range(TARGET_LANES.size()):
   reset_fixture(b)
   b.defense_counts=[0,0,0,0,0]
   b.defense_cool=[0.0,0.0,0.0,0.0,0.0]
   b.defense_counts[index]=1
   var victim: Dictionary=fixture(b,kind,-1,250.0)
   var original: float=victim.hp
   var allowed: bool=([4,5,3][index] & (1 << TARGET_LANES[kind]))!=0
   b.tick_defenses(.04)
   expect((not b.projectiles.is_empty())==allowed,"harbor battery targeting")
   for tick in range(50): SIM.advance_projectiles(b,.05)
   expect((victim.hp<original)==allowed,"harbor battery damage")
 print("Harbor coverage: 50 unit/base pairs, 25 shield cases, 75 automatic-defense pairings")

func run():
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 b.hacked_mode=true
 root.add_child(b)
 b.set_process(false)
 b.weather=0
 b.auto_return=false
 expect(b.DATA.size()==25,"25-unit catalog contract")
 for side in [1,-1]:
  for kind in range(TARGET_MASKS.size()):
   for target in range(TARGET_LANES.size()):
    pair(b,kind,target,side)
 contact_checks(b)
 harbor_and_defense_checks(b)
 print("Combat matrix: ",damaged+blocked," pairs | ",damaged," damaging, ",blocked," blocked | ",checks," assertions | ",failures," failures")
 b.queue_free()
 await process_frame
 quit(1 if failures else 0)
