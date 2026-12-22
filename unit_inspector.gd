extends RefCounted
const L10N=preload("res://localization.gd")
## Tap-to-inspect, read-only player ship diagnostics. No hidden enemy contacts.
const CAT=preload("res://fleet_catalog.gd")
const RULES=preload("res://combat_rules.gd")
const UI=preload("res://ui_style.gd")

static func bounds(b,u: Dictionary) -> Rect2:
 var width: float=b.hull_width(u)
 var tex: Texture2D=b.textures[CAT.DATA[u.kind].art]
 var height: float=width*float(tex.get_height())/float(tex.get_width())
 return Rect2(u.x-width*.5,u.visual_y-height,width,height)

static func pick(b,world: Vector2) -> int:
 var best:=-1
 var distance:=INF
 for u in b.units:
  if u.side!=1 or u.hp<=0: continue
  var rect:=bounds(b,u)
  if not rect.grow(10.0).has_point(world): continue
  var score: float=(world-rect.get_center()).length()/maxf(rect.size.x,30.0)
  if score<distance:
   best=u.uid
   distance=score
 return best

static func selected(b) -> Dictionary:
 if b.inspect_uid<0: return {}
 for u in b.units:
  if u.uid==b.inspect_uid and u.side==1 and u.hp>0.0: return u
 return {}

static func describe(b,u: Dictionary) -> Dictionary:
 var d: Dictionary=CAT.DATA[u.kind]
 var title: String=L10N.t("%s  •  HP %d%%")%[L10N.t(d.name),roundi(clampf(u.hp/u.max_hp,0.0,1.0)*100)]
 var message: String=""
 if b.paused: message=L10N.t("Battle paused.")
 elif u.kind==CAT.TRANSPORT: message=L10N.t("Transporting supplies. This ship is unarmed.")
 elif u.kind==CAT.SUPPORT_KIND: message=L10N.t("Repair ship. Helps damaged allies; no weapons.")
 elif b.should_return(u): message=L10N.t("Returning to base for repairs.") if u.returning else L10N.t("Fleet ordered to fall back.")
 elif RULES.is_bomber(u.kind) and u.run!=0: message=L10N.t("Returning and rearming.") if u.run==2 else L10N.t("Finishing bombing run.")
 else:
  var reach: float=RULES.weapon_reach(u,b.research[2])
  var mask: int=d.mask
  var target: Dictionary=b.nearest_target(u,mask,reach)
  var near_base: bool=(mask&1)!=0 and b.base_gap(u)<=reach
  var base_ready: bool=near_base and b.base_target_allowed(1)
  if not target.is_empty() or base_ready:
   if RULES.is_bomber(u.kind):
    var goal_x: float=target.x if not target.is_empty() else b.base_center(1)
    message=L10N.t("Lining up bombing run.") if u.kind==CAT.DIVE_BOMBER and (goal_x-u.x)*u.side>=47.0 else L10N.t("Ready to drop payload.")
   elif b.projectiles.size()>=b.MAX_PROJECTILES and not (u.kind==5 and b.flights.size()<48):
    message=L10N.t("Waiting for a free projectile slot.")
   elif u.cool>.02:
    var rate: float=b.NAV.action_rate(u) if d.lane==0 else 1.0
    message=L10N.t("Reloading — %.1fs%s")%[u.cool/maxf(.1,rate),L10N.t(" (damaged guns)") if d.lane==0 and u.condition>.4 else ""]
   else: message=L10N.t("Ready to attack ")+(L10N.t(CAT.DATA[target.kind].name) if not target.is_empty() else L10N.t("enemy base"))+"."
  elif near_base and b.boss_state==1 and b.mission==b.OBJ.SIEGE and not b.survival: message=L10N.t("Enemy base shielded. Defeat the flagship first.")
  elif near_base and not b.base_target_allowed(1): message=L10N.t("Base is not a target in this mission.")
  else:
   var compatible:=false
   var nearest_wrong: Dictionary={}
   var wrong_gap:=INF
   for v in b.units:
    if v.side!= -1 or v.hp<=0.0 or not b.contact_visible(v): continue
    var lane: int=CAT.DATA[v.kind].lane
    if (mask&(1<<lane))!=0: compatible=true
    elif absf(v.x-u.x)<wrong_gap:
     nearest_wrong=v
     wrong_gap=absf(v.x-u.x)
   if d.lane==0 and b.command==b.HOLD:
    message=L10N.t("Holding position. Advance to reach targets.")
   elif compatible:
    message=L10N.t("Target out of range. Moving closer.") if not u.fixed else L10N.t("Target out of range of this defense.")
   elif not nearest_wrong.is_empty() and wrong_gap<=maxf(340.0,reach):
    var lane: int=CAT.DATA[nearest_wrong.kind].lane
    message=[L10N.t("Cannot hit surface ships."),L10N.t("Cannot hit submarines. Send sonar ships."),L10N.t("Cannot hit aircraft. Send air-defense ships.")][lane]
   elif (mask&2)!=0:
    message=L10N.t("No visible target. Sonar reveals hidden subs.")
   elif b.base_target_allowed(1) and (mask&1)!=0:
    message=L10N.t("Sailing toward enemy base.") if not u.fixed else L10N.t("Waiting for targets in range.")
   else: message=L10N.t("Waiting for a visible target.")
 return {"title":title,"message":message}

static func build(layer: CanvasLayer) -> Dictionary:
 var panel: Panel=UI.slab(layer,Rect2(744,82,396,84),Color(.025,.075,.11,.96),UI.TEAL,9)
 var title: Label=UI.label(panel,"",Rect2(12,7,372,24),19,UI.ICE)
 title.clip_text=true
 var status: Label=UI.label(panel,"",Rect2(12,31,372,47),17,UI.WHITE)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 status.clip_text=true
 panel.hide()
 return {"panel":panel,"title":title,"status":status}

static func refresh(b):
 if not is_instance_valid(b.inspect_panel): return
 var u:=selected(b)
 if b.result!="" or b.training or b.projectile_drill or u.is_empty() or u.x<b.camera_x-60.0 or u.x>b.camera_x+b.W+60.0:
  b.inspect_uid=-1
  b.inspect_panel.hide()
  return
 var info:=describe(b,u)
 b.inspect_title.text=info.title
 b.inspect_status.text=info.message
 b.inspect_panel.position.y=165.0 if is_instance_valid(b.frame_panel) and b.frame_panel.visible else 82.0
 b.inspect_panel.show()

static func draw(canvas: CanvasItem,b,u: Dictionary):
 if b.inspect_uid!=u.uid or u.side!=1: return
 var area:=bounds(b,u).grow(4.0)
 var line:=Color("f4d98e")
 var length:=minf(14.0,area.size.x*.3)
 # Four corners rather than a solid rectangle across the ship.
 for i in [0,1]:
  for j in [0,1]:
   var corner:=Vector2(area.position.x if i==0 else area.end.x,area.position.y if j==0 else area.end.y)
   canvas.draw_line(corner,corner+Vector2(length if i==0 else -length,0),line,2.0,true)
   canvas.draw_line(corner,corner+Vector2(0,length if j==0 else -length),line,2.0,true)
