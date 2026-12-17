extends RefCounted
## Original arcade pacing, not extracted Flash values. Unit IDs are Iron Tide roster IDs.
const STAGES = [
 {"coins":145.0,"income":16.0,"start":8.0,"gap":9.0,"interval":1.6,"flag":.35,"boss_hp":.80,
  "fleet":[0,1,2],"waves":[[0,0],[1,0],[0,2],[1,1,0]],
  "note":"Start with patrol boats, then save for a frigate."},
 {"coins":165.0,"income":18.0,"start":6.0,"gap":9.5,"interval":1.5,"flag":.40,"boss_hp":.60,
  "fleet":[0,1,2,6,10],"waves":[[0,1],[6,0],[1,2,6],[0,6,1]],
  "note":"A submarine joins wave two. Keep a sonar ship with your fleet."},
 {"coins":190.0,"income":22.0,"start":5.0,"gap":10.5,"interval":1.4,"flag":.45,"boss_hp":.52,
  "fleet":[0,1,2,3,6,10,18],"waves":[[1,0],[2,9],[6,0],[3,14]],
  "note":"The second wave brings aircraft. Save enough coins for an AA Boat."},
]

static func profile(index: int) -> Dictionary:
 if index<0 or index>=STAGES.size(): return {}
 return STAGES[index]

static func send_wave_ship(battle,dt: float):
 var p: Dictionary=battle.classic_pacing
 battle.enemy_timer-=dt
 if battle.enemy_timer>0 or battle.units.size()>=battle.MAX_UNITS: return
 if battle.squadron.is_empty():
  var waves: Array=p.waves
  battle.squadron.assign(waves[battle.squadron_number%waves.size()])
  battle.squadron_number+=1
 battle.spawn(battle.squadron.pop_front(),-1)
 battle.enemy_timer=p.gap if battle.squadron.is_empty() else p.interval
