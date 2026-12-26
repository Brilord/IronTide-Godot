extends RefCounted
## Persist only the simulation/session fields, never nodes, audio or textures.
## Projectile and sortie references are serialized explicitly so restoring does
## not turn a dead target into a harbor hit or split shared bomb damage caps.
const VERSION:=1
const L10N=preload("res://localization.gd")
const UPGRADES=preload("res://harbor_upgrades.gd")
const ENDLESS=preload("res://endless.gd")
const FIELDS=[
 "cash","home_hp","enemy_hp","elapsed","enemy_timer","boss_state","flagship_phase",
 "wave_number","skill_cd","skill_timer","turrets","turret_timer","artillery_angle",
 "artillery_on","command","auto_return","convoy_arrived","convoy_lost","repair_work",
 "repair_blocked","last_ping","fog_timer","sonar_timer","next_unit_id","squadron_number",
 "squadron_adapted","enemy_response","adapted_waves","training_step","battle_ships",
 "battle_sinks","repaired_ships","warn_base","warn_air","air_seen_at","weather","speed",
 "camera_x","fleet_offset","dock_harbor","harbor_defenses","range_selected","turret_progress"
]
const OPTIONAL_FIELDS={"battle_ships_lost":0,"battle_coins_earned":0.0,"upgrade_page":0,"wave_phase":0,"wave_timer":0.0,"wave_queue":[],"endless_bosses":0,"endless_boss_uid":-1,"endless_warning_timer":0.0}
const ARRAYS=["lv","harbor_progress","formation_serial","defense_counts","defense_cool","squadron","units","orders","wrecks","effects","muzzle_glows"]

static func capture(b) -> Dictionary:
 var snapshot: Dictionary={"version":VERSION,"rng_seed":b.rng.seed,"rng_state":b.rng.state,"losses":b.battle_advice.losses.duplicate(),"sinking":b.sinking.duplicate(true)}
 for field in FIELDS: snapshot[field]=b.get(field)
 for field in OPTIONAL_FIELDS: snapshot[field]=b.get(field).duplicate() if field=="wave_queue" else b.get(field)
 for field in ARRAYS: snapshot[field]=b.get(field).duplicate(true)
 var shared_patterns: Array[Dictionary]=[]
 for name in ["projectiles","flights"]:
  var packed: Array[Dictionary]=[]
  for entry in b.get(name):
   var copy: Dictionary=entry.duplicate(true)
   var target: Dictionary=entry.target
   # Empty target is meaningful (base); keep detached dead targets distinct.
   copy.erase("target")
   copy["target_uid"]=int(target.get("uid",-1))
   copy["target_snapshot"]=target.duplicate(true)
   if name=="projectiles":
    var pattern: Dictionary=entry.get("pattern",{})
    copy.erase("pattern")
    var index: int=-1
    if not pattern.is_empty():
     for i in range(shared_patterns.size()):
      if is_same(shared_patterns[i],pattern):
       index=i
       break
     if index<0:
      index=shared_patterns.size()
      shared_patterns.append(pattern)
    copy["pattern_index"]=index
   packed.append(copy)
  snapshot[name]=packed
 snapshot["patterns"]=shared_patterns.duplicate(true)
 return snapshot

static func valid(snapshot: Variant) -> bool:
 if not snapshot is Dictionary or snapshot.get("version")!=VERSION: return false
 for field in FIELDS:
  if not snapshot.has(field): return false
 for field in ARRAYS+["projectiles","flights","patterns","losses"]:
  if not snapshot.get(field) is Array: return false
 # Legacy v3.7.0 snapshots have six levels; v3.8.0 has twelve.
 if snapshot.lv.size() not in [6,UPGRADES.COUNT] or snapshot.harbor_progress.size()!=6: return false
 for value in snapshot.lv+snapshot.harbor_progress:
  if not (value is int or value is float) or not is_finite(float(value)): return false
 if snapshot.has("wave_queue"):
  if not snapshot.wave_queue is Array or snapshot.wave_queue.size()>ENDLESS.MAX_QUEUE: return false
  for kind in snapshot.wave_queue:
   if not (kind is int or kind is float) or not is_finite(float(kind)) or int(kind)!=kind or kind<0 or kind>=25: return false
 for field in ["wave_phase","wave_timer","endless_bosses","endless_boss_uid","endless_warning_timer"]:
  if snapshot.has(field):
   var value: Variant=snapshot[field]
   if not (value is int or value is float) or not is_finite(float(value)): return false
 if snapshot.units.size()>140 or snapshot.projectiles.size()>520 or snapshot.orders.size()>18 or snapshot.flights.size()>48: return false
 for unit in snapshot.units:
  if not unit is Dictionary or not unit.has("kind") or not unit.has("uid") or not unit.has("hp") or not unit.has("x"): return false
  if int(unit.kind)<0 or int(unit.kind)>=25: return false
 for name in ["projectiles","flights"]:
  for e in snapshot[name]:
   if not e is Dictionary or not e.get("target_snapshot") is Dictionary or not e.has("target_uid"): return false
   if name=="projectiles" and (not e.has("pattern_index") or int(e.pattern_index)>=snapshot.patterns.size()): return false
 return snapshot.get("rng_seed") is int and snapshot.get("rng_state") is int and snapshot.get("sinking") is Dictionary

static func restore(b,snapshot: Dictionary, pause_after: bool=true) -> bool:
 if not valid(snapshot): return false
 b.feedback.reset()
 for field in FIELDS:
  if field not in ["camera_x","fleet_offset","dock_harbor","harbor_defenses","range_selected"]: b.set(field,snapshot[field])
 for field in OPTIONAL_FIELDS:
  if field not in ["upgrade_page","wave_phase","wave_timer","wave_queue","endless_bosses","endless_boss_uid","endless_warning_timer"]: b.set(field,snapshot.get(field,OPTIONAL_FIELDS[field]))
 b.wave_number=clampi(b.wave_number,1,99999)
 b.wave_phase=clampi(int(snapshot.get("wave_phase",0)),0,1)
 b.wave_timer=clampf(float(snapshot.get("wave_timer",0.0)),0.0,ENDLESS.BREAK_SECONDS)
 b.wave_queue.clear()
 for kind in snapshot.get("wave_queue",[]):
  if kind in b.DEPLOY_IDS and b.stage>=b.UNLOCK[kind]: b.wave_queue.append(int(kind))
 b.endless_bosses=clampi(int(snapshot.get("endless_bosses",0)),0,99999)
 b.endless_boss_uid=maxi(-1,int(snapshot.get("endless_boss_uid",-1)))
 b.endless_warning_timer=clampf(float(snapshot.get("endless_warning_timer",0.0)),0.0,ENDLESS.WARNING_SECONDS)
 var classic: bool=not b.classic_pacing.is_empty()
 b.lv.assign(UPGRADES.normalize(snapshot.lv,classic))
 for i in range(6): b.harbor_progress[i]=clampf(float(snapshot.harbor_progress[i]),0.0,5.0)
 for field in ARRAYS:
  if field not in ["lv","harbor_progress"]: b.get(field).assign(snapshot[field].duplicate(true))
 # Don't remove already purchased legacy batteries; the new cap governs future purchases.
 b.turrets=clampi(b.turrets,0,6)
 var page: Variant=snapshot.get("upgrade_page",0)
 b.upgrade_page=clampi(int(page),0,1) if not classic and not b.training and (page is int or page is float) and is_finite(float(page)) else 0
 b.turret_progress=clampf(float(b.turret_progress),0.0,6.0)
 b.sinking=snapshot.sinking.duplicate(true)
 b.battle_advice.losses.assign(snapshot.losses)
 var by_uid: Dictionary={}
 for u in b.units: by_uid[u.uid]=u
 if b.survival:
  if not snapshot.has("wave_queue"):
   # Old timer-based survival: preserve elapsed/count and existing ships, seed
   # the current real wave once rather than granting a free clear.
   b.start_endless_wave()
  elif ENDLESS.is_boss_wave(b.wave_number) and b.boss_state==1 and by_uid.has(b.endless_boss_uid):
   b.boss_name=ENDLESS.boss_name(b.wave_number)
   b.boss_kind=ENDLESS.boss_kind(b.wave_number)
   b.encounter=ENDLESS.boss_encounter(b.wave_number)
  else:
   b.encounter=b.ENCOUNTER.STOCK
   b.flagship_phase=0
   if b.boss_state==1:
    b.boss_state=0
    b.endless_boss_uid=-1
 var patterns: Array=snapshot.patterns.duplicate(true)
 for name in ["projectiles","flights"]:
  var rebuilt: Array[Dictionary]=[]
  for stored in snapshot[name]:
   var entry: Dictionary=stored.duplicate(true)
   entry["target"]=by_uid.get(stored.target_uid,stored.target_snapshot.duplicate(true))
   entry.erase("target_uid")
   entry.erase("target_snapshot")
   if name=="projectiles":
    var index: int=int(entry.pattern_index)
    entry.erase("pattern_index")
    entry["pattern"]=patterns[index] if index>=0 else {}
   rebuilt.append(entry)
  b.get(name).assign(rebuilt)
 b.rng.seed=snapshot.rng_seed
 b.rng.state=snapshot.rng_state
 b.atmosphere.reset(b.SEA,b.weather,b.stage,b.low_power,b.reduced_effects)
 b.shot_art.reset(b.SEA,b.low_power,b.reduced_effects)
 b.polish.reset(b.low_power,b.reduced_effects,b.stage)
 if b.reduced_effects:
  b.effects.clear()
  b.muzzle_glows.clear()
 b.harbor_defenses=snapshot.harbor_defenses
 b.set_dock(snapshot.dock_harbor)
 b.scroll_fleet(snapshot.fleet_offset)
 b.scroll_slider.value=snapshot.camera_x
 if b.projectile_drill:
  b.range_selected=int(snapshot.range_selected)
  if b.range_selected>=0 and b.range_selected<b.unit_buttons.size():
   b.UI.action(b.unit_buttons[b.range_selected],true,true)
 if b.training:
  b.training_last_style=-1
  b.training_copy()
 b.radio_card.hide()
 b.harbor_notice=L10N.t("Battle restored. Resume when ready.")
 b.harbor_notice_time=3.5
 b.paused=pause_after
 b.update_hud()
 b.queue_redraw()
 return true
