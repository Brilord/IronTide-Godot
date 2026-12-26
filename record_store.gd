extends RefCounted
## Version-independent, bounded service history. Stage keys include difficulty.
const KEYS=["battles","victories","sunk","deployed","lost","play_ms","credits","highest_stage","three_star","survival_wave","endless_boss_sinks","endless_best_bosses"]

static func defaults() -> Dictionary:
 var out: Dictionary={}
 for key in KEYS: out[key]=0
 return out

static func number(value: Variant,limit: int=999999999999) -> int:
 if not (value is int or value is float) or not is_finite(float(value)): return 0
 return int(clampf(float(value),0.0,float(limit)))

static func totals(raw: Variant) -> Dictionary:
 var out: Dictionary=defaults()
 if raw is Dictionary:
  for key in KEYS:
   out[key]=number(raw.get(key,0),100 if key=="highest_stage" else (300 if key=="three_star" else 999999999999))
 return out

static func stages(raw: Variant) -> Dictionary:
 var out: Dictionary={}
 if not raw is Dictionary: return out
 for diff in range(3):
  for stage in range(1,101):
   var key: String="%d:%d"%[diff,stage]
   var row: Variant=raw.get(key,{})
   if not row is Dictionary or number(row.get("clears",0))==0: continue
   out[key]={"best_stars":number(row.get("best_stars",0),3),"best_time_ms":number(row.get("best_time_ms",0)),"best_score":number(row.get("best_score",0)),"clears":number(row.get("clears",0))}
 return out

static func clock(ms: int) -> String:
 var seconds: int=maxi(0,ms/1000)
 return "%02d:%02d:%02d"%[seconds/3600,(seconds/60)%60,seconds%60] if seconds>=3600 else "%02d:%02d"%[seconds/60,seconds%60]

static func record(t: Dictionary, rows: Dictionary, r: Dictionary, mode: String) -> Array[String]:
 var flags: Array[String]=[]
 if mode not in ["campaign","survival","story"]: return flags
 t.battles+=1
 t.victories+=int(r.won)
 t.sunk+=r.sunk
 t.deployed+=r.deployed
 t.lost+=r.lost
 t.play_ms+=r.time_ms
 if mode=="survival":
  var waves: int=number(r.get("waves",0))
  var bosses: int=number(r.get("bosses",0))
  if waves>t.survival_wave:
   t.survival_wave=waves
   flags.append("WAVE")
  t.endless_boss_sinks+=bosses
  if bosses>t.endless_best_bosses:
   t.endless_best_bosses=bosses
   flags.append("BOSS")
 if not r.won or mode!="campaign": return flags
 var key: String="%d:%d"%[r.difficulty,r.stage]
 var row: Dictionary=rows.get(key,{"best_stars":0,"best_time_ms":0,"best_score":0,"clears":0})
 if row.clears==0 or r.time_ms<row.best_time_ms:
  row.best_time_ms=r.time_ms
  flags.append("TIME")
 if row.clears==0 or r.score>row.best_score:
  row.best_score=r.score
  flags.append("SCORE")
 if row.best_stars<3 and r.stars==3: t.three_star+=1
 row.best_stars=maxi(row.best_stars,r.stars)
 row.clears+=1
 rows[key]=row
 t.highest_stage=maxi(t.highest_stage,r.stage)
 return flags
