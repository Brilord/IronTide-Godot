extends RefCounted
## Deterministic, node-free endless rules. Campaign stage still gates regular ships.
const EXP=preload("res://expansion.gd")
const L10N=preload("res://localization.gd")
const ENCOUNTER=preload("res://encounters.gd")
const SQUADRONS=[[0,10],[19,2,6],[18,3,9],[2,4,7,12],[13,14,20],[3,16,11],[13,5,21]]
const NAMES=["Breakwater Dreadnought","Stormglass Carrier","Soundless Leviathan"]
const KINDS=[4,5,7]
const BREAK_SECONDS=6.0
const WARNING_SECONDS=2.5
const MAX_ROSTER=14
const MAX_QUEUE=24
const RESERVE=20

static func hp_scale(wave: int) -> float:
 var n: float=maxi(1,wave)-1
 return 1.0+.085*n+.0065*n*n

static func damage_scale(wave: int) -> float:
 return minf(2.2,1.0+.035*(maxi(1,wave)-1))

static func spawn_interval(wave: int) -> float:
 return maxf(.65,1.8-.045*(maxi(1,wave)-1))

static func wave_reward(wave: int) -> int:
 return 55+12*maxi(1,wave)

static func is_boss_wave(wave: int) -> bool:
 return wave>0 and wave%5==0

static func boss_in(wave: int) -> int:
 return (5-maxi(1,wave)%5)%5

static func boss_index(wave: int) -> int:
 return maxi(1,wave/5)

static func boss_cycle(wave: int) -> int:
 return (boss_index(wave)-1)%3

static func boss_kind(wave: int) -> int:
 return KINDS[boss_cycle(wave)]

static func boss_encounter(wave: int) -> int:
 return 1+boss_cycle(wave)

static func boss_name_key(wave: int) -> String:
 return NAMES[boss_cycle(wave)]

static func boss_name(wave: int) -> String:
 var tier: int=1+(boss_index(wave)-1)/3
 var suffix: String=["","II","III"][tier-1] if tier<=3 else str(tier)
 return L10N.t(boss_name_key(wave))+(L10N.t(" Mk %s")%suffix if tier>1 else "")

static func boss_hp_scale(wave: int) -> float:
 return 5.5*(1.0+.30*(boss_index(wave)-1))

static func boss_reward(wave: int) -> int:
 return 400+180*boss_index(wave)

static func gated(pattern: Array,stage: int) -> Array[int]:
 var out: Array[int]=[]
 for kind in pattern:
  if stage>=EXP.SHIP_UNLOCK[kind]: out.append(kind)
 if out.is_empty(): out.append(0)
 return out

static func wave_roster(wave: int,stage: int=30) -> Array[int]:
 if is_boss_wave(wave): return boss_escorts(wave,stage)
 var count: int=mini(MAX_ROSTER,3+(maxi(1,wave)+1)/2)
 var out: Array[int]=[]
 var pattern_index: int=(maxi(1,wave)-1)%SQUADRONS.size()
 while out.size()<count:
  for kind in gated(SQUADRONS[pattern_index],stage):
   if out.size()>=count: break
   out.append(kind)
  pattern_index=(pattern_index+1)%SQUADRONS.size()
 return out

static func boss_escorts(wave: int,stage: int=30) -> Array[int]:
 var count: int=mini(5,3+(boss_index(wave)-1)/2)
 var pattern:=gated(ENCOUNTER.GUARDS[boss_encounter(wave)][0],stage)
 var out: Array[int]=[]
 for i in range(count): out.append(pattern[i%pattern.size()])
 return out

static func phase_escorts(wave: int,stage: int) -> Array[int]:
 return gated(ENCOUNTER.GUARDS[boss_encounter(wave)][1],stage)

static func cleared(wave: int,phase: int) -> int:
 return maxi(0,wave-1+int(phase==1))

static func status(wave: int,phase: int,timer: float) -> String:
 if phase==1: return L10N.t("WAVE %d CLEAR · NEXT IN %ds")%[wave,ceili(maxf(0.0,timer))]
 if is_boss_wave(wave): return L10N.t("WAVE %d · BOSS WAVE")%wave
 return L10N.t("WAVE %d · BOSS IN %d")%[wave,boss_in(wave)]

static func headline(wave: int,phase: int,timer: float,best: int,cash: int,hp: int) -> String:
 return L10N.t("%s | BEST %02d | COINS %d | BASE %d%%")%[status(wave,phase,timer),best,cash,hp]
