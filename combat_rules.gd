extends RefCounted
## Stateless targeting, contact, weapon and damage-counter policy.
const CAT=preload("res://fleet_catalog.gd")

static func is_submerged(u: Dictionary) -> bool:
 return CAT.DATA[u.kind].lane==1 and u.depth>=0.42

static func contact_visible(u: Dictionary, weather: int) -> bool:
 if u.side==1: return true
 if is_submerged(u): return u.get("detected",false)
 return weather!=2 or u.get("visual_contact",false)

static func nearest_target(units: Array[Dictionary], weather: int, u: Dictionary, mask: int, reach: float) -> Dictionary:
 var best: Dictionary={}
 var dist=INF
 var hunter: int=int(u.get("kind",-1))
 for v in units:
  if v.side==u.side or v.hp<=0: continue
  if (mask & (1 << int(CAT.DATA[v.kind].lane)))==0: continue
  if is_submerged(v) and not v.detected: continue
  if weather==2 and u.side==1 and not contact_visible(v,weather): continue
  var dd: float=absf(v.x-u.x)
  if dd>=reach or (weather==2 and not is_submerged(v) and dd>365.0): continue
  if (is_bomber(v.kind) or v.kind==CAT.AIRSHIP) and hunter in [9,13,CAT.AA_BOAT]: dd*=0.63
  if dd<dist:
   best=v
   dist=dd
 return best

static func projectile_style(attacker: int, target_lane: int) -> int:
 if target_lane==2 and attacker in [1,3,9,13,CAT.AA_BOAT,CAT.ATTACK_HELI,CAT.AIRSHIP,CAT.FORTRESS]: return CAT.FX_FLAK
 if target_lane==1 and attacker in [1,2,8,10,CAT.FORTRESS]: return CAT.FX_DEPTH
 if attacker in [6,7,11,CAT.SUB_FORTRESS]: return CAT.FX_TORPEDO
 if attacker in [0,9,10,CAT.AA_BOAT,CAT.HOVERCRAFT,CAT.ATTACK_HELI]: return CAT.FX_MACHINE_GUN
 if attacker in [8,13]: return CAT.FX_TRACER
 return CAT.FX_SHELL

static func projectile_burst_size(attacker: int, style: int) -> int:
 if style==CAT.FX_MACHINE_GUN: return 6
 if style==CAT.FX_TRACER or style==CAT.FX_FLAK: return 3
 if attacker in [3,4,7,11]: return 2
 return 1

static func game_counter(attacker: int, target: int) -> float:
 # Deliberately abstract arcade counters, not real-world platform behavior.
 if target<0: return .64 if attacker==CAT.AA_BOAT else 1.0
 var lane: int=CAT.DATA[target].lane
 if attacker==CAT.AA_BOAT: return 1.31 if lane==2 else .64
 if lane==1 and attacker in [2,8,10]: return 1.45
 if lane==2 and attacker in [3,9,13]: return 1.4
 if target==CAT.MONITOR and is_bomber(attacker): return 1.22
 if target in [3,4,5,13,CAT.MONITOR] and attacker==11: return 1.55
 if target in [3,4,5,13,CAT.MONITOR] and attacker in [6,7]: return 1.28
 if target in [3,4,5] and attacker==0: return 0.55
 return 1.0

static func is_bomber(kind: int) -> bool:
 return kind in [CAT.LEVEL_BOMBER,CAT.DIVE_BOMBER,CAT.TORPEDO_BOMBER]

static func weapon_reach(u: Dictionary,sonar_research: int) -> float:
 var d: Dictionary=CAT.DATA[u.kind]
 if is_bomber(u.kind): return d.range
 return d.range*(1.2 if u.boss else 1.0)*(1.0+sonar_research*.05 if u.side==1 and (int(d.mask)&2)!=0 else 1.0)
