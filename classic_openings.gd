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
 {"coins":210.0,"income":24.0,"start":5.0,"gap":10.5,"interval":1.4,"flag":.44,"boss_hp":.52,
  "fleet":[0,1,2,3,4,10,11,18],"waves":[[11,0],[19,1],[11,2],[3,0]],
  "note":"Fast boats lead the opening. Build a screen before sending heavy ships."},
 {"coins":225.0,"income":26.0,"start":5.0,"gap":10.5,"interval":1.35,"flag":.43,"boss_hp":.52,
  "fleet":[0,1,2,3,4,8,10,13,18],"waves":[[1,8],[6,1],[9,0],[14,2]],
  "note":"Air and submarine waves alternate. Keep both sonar and air cover."},
 {"coins":240.0,"income":34.0,"start":5.0,"gap":14.0,"interval":1.3,"flag":.50,"boss_hp":.40,"harbor_hp":.78,
  "fleet":[0,1,2,3,4,6,10,12,13,16,18],"waves":[[0,3],[6,0],[4],[14,0]],
  "note":"Heavy ships lead the push. Keep a repair tender behind your front line."},
]

static func profile(index: int) -> Dictionary:
 if index<0 or index>=STAGES.size(): return {}
 return STAGES[index]

static func send_wave_ship(battle,dt: float):
 var p: Dictionary=battle.classic_pacing
 battle.enemy_timer-=dt
 if battle.enemy_timer>0 or battle.units.size()>=battle.regular_unit_limit(): return
 if battle.squadron.is_empty():
  var waves: Array=p.waves
  battle.squadron.assign(waves[battle.squadron_number%waves.size()])
  battle.squadron_number+=1
 battle.spawn(battle.squadron.pop_front(),-1)
 battle.enemy_timer=p.gap if battle.squadron.is_empty() else p.interval
