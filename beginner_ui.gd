extends RefCounted
const L10N=preload("res://localization.gd")
## Plain-language display policy only. Never changes combat or automatically buys units.
const CAT=preload("res://fleet_catalog.gd")
const OBJ=preload("res://objectives.gd")
const ENDLESS=preload("res://endless.gd")

static func recommended_ship(b) -> int:
 if not b.simple_controls or b.training or b.projectile_drill or not b.active(): return -1
 var air:=false
 var sub:=false
 for u in b.units:
  if u.side!=-1 or u.hp<=0.0 or not b.contact_visible(u): continue
  if absf(u.x-b.camera_x-b.W*.5)>b.W*.76: continue
  if CAT.DATA[u.kind].lane==2: air=true
  elif CAT.DATA[u.kind].lane==1: sub=true
 var candidates: Array=[CAT.AA_BOAT,13,9,3,1] if air else ([10,2,1,8] if sub else [0,1,2,4])
 # If the preferred counter has not unlocked, highlight an affordable alternative.
 for id in (candidates if air or sub else candidates+[10,5,6,16]):
  if id in b.fleet_ids() and b.can_deploy(id):
   # Don't point at a card outside the visible rail.
   var index: int=b.fleet_ids().find(id)
   var x: float=index*b.SHIP_PITCH-b.fleet_offset
   if x>=-1.0 and x+b.SHIP_CARD.x<=b.FLEET_WINDOW.size.x+1.0: return id
 return -1

static func goal(b) -> String:
 if b.survival: return L10N.t("Goal: Survive the waves — a boss every 5 waves.")
 match b.mission:
  OBJ.CONVOY: return L10N.t("Goal: Help 2 transports reach the green line.")
  OBJ.NIGHT: return L10N.t("Goal: Protect your base until morning.")
  OBJ.REPAIR: return L10N.t("Goal: Keep enemy ships away from the orange zone.")
 if b.boss_state==1: return L10N.t("Goal: Sink the flagship. Enemy base is shielded.")
 if b.boss_state==2: return L10N.t("Goal: Defeat the enemy base.")
 return L10N.t("Goal: Send ships and attack the enemy base.")

static func headline(b) -> String:
 var hp: int=int(maxf(0.0,b.home_hp)/b.max_home()*100)
 var enemy: int=int(maxf(0.0,b.enemy_hp)/b.max_enemy()*100)
 if b.training: return L10N.t("Practice   •   %d coins")%int(b.cash)
 if b.hacked_mode: return L10N.t("Free ships   •   Enemy %d%%")%enemy
 if b.survival: return ENDLESS.headline(b.wave_number,b.wave_phase,b.wave_timer,b.endless_best,int(b.cash),hp)
 match b.mission:
  OBJ.CONVOY: return L10N.t("%d coins   •   Saved %d/%d   •   Base %d%%")%[int(b.cash),b.convoy_arrived,OBJ.CONVOY_GOAL,hp]
  OBJ.NIGHT: return L10N.t("%d coins   •   %ds left   •   Base %d%%")%[int(b.cash),ceili(maxf(0.0,OBJ.NIGHT_TIME-b.elapsed)),hp]
  OBJ.REPAIR: return L10N.t("%d coins   •   Repair %d%%   •   Base %d%%")%[int(b.cash),int(b.repair_work/OBJ.REPAIR_TIME*100),hp]
 return L10N.t("%d coins   •   You %d%%   •   Enemy %d%%")%[int(b.cash),hp,enemy]
