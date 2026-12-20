extends RefCounted
## Bounded adaptive arcade wave planning. No extra spawn slots, stat buffs,
## hidden contacts, orders, or runtime randomness are used.
const CAT=preload("res://fleet_catalog.gd")
const EXP=preload("res://expansion.gd")
const RECON_RANGE:=580.0
const COUNTERS={
 "air":[CAT.AA_BOAT,13,9,3,1],
 "sub":[10,2,8,1],
 "heavy":[11,6,7,CAT.TORPEDO_BOMBER]
}

static func observed_threat(units: Array[Dictionary],weather: int,field: float) -> String:
 var front: float=field-90.0
 for u in units:
  if u.side==-1 and u.hp>0.0 and CAT.DATA[u.kind].lane==0:
   front=minf(front,u.x)
 var counts: Dictionary={"air":0,"sub":0,"heavy":0,"light":0}
 var total:=0
 for u in units:
  if u.side!=1 or u.hp<=0.0 or CAT.DATA[u.kind].mask==0: continue
  var d: Dictionary=CAT.DATA[u.kind]
  if d.lane==1 and u.depth>=.42 and not u.detected: continue
  var distance: float=RECON_RANGE if weather!=2 else (460.0 if d.lane==2 else 350.0)
  if u.x<front-distance: continue
  var category: String="light"
  if d.lane==2: category="air"
  elif d.lane==1: category="sub"
  elif u.kind in [3,4,5,13,CAT.MONITOR,CAT.FORTRESS]: category="heavy"
  counts[category]+=1
  total+=1
 if total<2: return ""
 for key in ["air","sub","heavy"]:
  if counts[key]>=2 and counts[key]*2>total: return key
 return ""

static func cost(group: Array) -> int:
 var total:=0
 for id in group: total+=int(CAT.DATA[id].cost)
 return total

static func plan(original: Array,threat: String,stage: int,elapsed: float,difficulty: int) -> Dictionary:
 var group: Array=original.duplicate()
 if not COUNTERS.has(threat) or difficulty<1 or group.is_empty():
  return {"group":group,"response":"","changed":0}
 var counters: Array=COUNTERS[threat]
 var desired:=mini(group.size(),1 if difficulty==1 else 2)
 var coverage:=0
 var surface:=0
 for id in group:
  if id in counters: coverage+=1
  if CAT.DATA[id].lane==0: surface+=1
 var budget:=floori(cost(original)*(1.12 if difficulty==1 else 1.22))
 var changed:=0
 # Replace only a non-counter. Keep a surface screen if the original wave had one.
 while coverage<desired:
  var best_slot:=-1
  var best_id:=-1
  var best_score:=-INF
  for slot in range(group.size()):
   var old_id: int=group[slot]
   if old_id in counters: continue
   for index in range(counters.size()):
    var id: int=counters[index]
    if stage<EXP.SHIP_UNLOCK[id] or (id>=2 and elapsed<EXP.SHIP_UNLOCK[id]*9): continue
    if surface==1 and CAT.DATA[old_id].lane==0 and CAT.DATA[id].lane!=0: continue
    if cost(group)-CAT.DATA[old_id].cost+CAT.DATA[id].cost>budget: continue
    # Prefer dedicated counter units, then the cheapest change and a front escort.
    var score: float=(counters.size()-index)*100.0-float(CAT.DATA[id].cost-CAT.DATA[old_id].cost)*.06-slot*.01
    if score>best_score:
     best_score=score
     best_slot=slot
     best_id=id
  if best_slot<0: break
  if CAT.DATA[group[best_slot]].lane==0: surface-=1
  group[best_slot]=best_id
  if CAT.DATA[best_id].lane==0: surface+=1
  coverage+=1
  changed+=1
 return {"group":group,"response":threat if changed>0 else "","changed":changed}

static func adapt(b,original: Array) -> Dictionary:
 # Keep named Classic fights, Easy, tutorial, practice and scripted objective
 # waves stable. Standard/Hard siege and endless battles get this director.
 if b.training or b.hacked_mode or b.classic_index>=0 or not b.classic_pacing.is_empty() or b.difficulty==0 or b.stage<3 or b.mission!=b.OBJ.SIEGE or b.squadron_number<3:
  return {"group":original,"response":"","changed":0}
 if b.difficulty==1 and b.squadron_number%2==0:
  return {"group":original,"response":"","changed":0}
 return plan(original,observed_threat(b.units,b.weather,b.FIELD),b.stage,b.elapsed,b.difficulty)
