extends RefCounted
## Cosmetic deck and harbor fire. One atlas, fixed draw budget, no damage or RNG.
const VISUAL=preload("res://visual_pack.gd")
const WRECKS=preload("res://wreck_effects.gd")
const LIMIT:=22
const SAVER_LIMIT:=8
const THRESHOLD:=.55

static func frame_index(clock: float,phase: int,reduced: bool) -> int:
 return posmod(floori(clock*(4.0 if reduced else 8.0))+phase,4)

static func frame_rect(tex: Texture2D,index: int) -> Rect2:
 var cell:=Vector2(tex.get_size())*.5
 return Rect2(Vector2(index%2,floori(float(index)/2.0))*cell,cell)

static func visible(b,x: float) -> bool:
 return x>=b.camera_x-100.0 and x<=b.camera_x+b.W+100.0

static func add_fire(fires: Array[Dictionary],b,at: Vector2,height: float,intensity: float,phase: int,priority: float):
 if intensity<=0.0 or not visible(b,at.x) or at.y>=b.SEA+1.0: return
 fires.append({"at":at,"height":height,"intensity":clampf(intensity,0.0,1.0),"phase":phase,"priority":priority})

static func gather(b) -> Array[Dictionary]:
 var fires: Array[Dictionary]=[]
 # Fires stay attached to their moving hull and become larger with damage.
 for u in b.units:
  if u.hp<=0.0 or b.DATA[u.kind].lane!=0 or not visible(b,u.x) or not b.contact_visible(u): continue
  var damage: float=1.0-clampf(u.hp/u.max_hp,0.0,1.0)
  if damage<THRESHOLD: continue
  var intensity: float=lerpf(.45,1.0,(damage-THRESHOLD)/(1.0-THRESHOLD))
  var width: float=b.hull_width(u)
  var at:=Vector2(u.x-u.heading*width*.13,u.visual_y-width*.16)
  add_fire(fires,b,at,clampf(width*.34*intensity,17.0,66.0),intensity,u.uid,damage+(.8 if u.boss else 0.0))
  if damage>.84 and width>=120.0 and not b.low_power:
   add_fire(fires,b,Vector2(u.x+u.heading*width*.19,u.visual_y-width*.14),width*.23,intensity*.8,u.uid+2,damage-.1)
 # A damaged harbor burns at visible deck positions, not underwater.
 for side in [1,-1]:
  var health: float=b.home_hp/b.max_home() if side==1 else b.enemy_hp/b.max_enemy()
  var damage: float=1.0-clampf(health,0.0,1.0)
  if damage<THRESHOLD: continue
  var x: float=90.0 if side==1 else b.FIELD-90.0
  if not visible(b,x): continue
  var count: int=1 if b.low_power else (3 if damage>.76 else 2)
  for i in range(count):
   var offset: float=(i-(count-1)*.5)*41.0
   add_fire(fires,b,Vector2(x+offset,b.SEA-39.0-absf(offset)*.26),lerpf(36.0,64.0,damage),damage,i+side,2.0+damage)
 # Flames follow the same sinking pose as their wreck.
 var losses: Array=b.wrecks.duplicate()
 if not b.sinking.is_empty(): losses.append(b.sinking)
 for wreck in losses:
  if wreck.lane!=0: continue
  var p: Dictionary=WRECKS.pose(wreck,b.SEA)
  var heat: float=1.0-smoothstep(.25,.69,p.progress)
  var at: Vector2=p.at+Vector2(0.0,-wreck.height*.26).rotated(p.roll)
  add_fire(fires,b,at,wreck.width*.28,heat,wreck.uid,3.0 if wreck.boss else 1.3)
 # Stable deterministic priority protects the biggest visible fires under load.
 fires.sort_custom(func(a,b):return a.priority>b.priority)
 fires.resize(mini(fires.size(),SAVER_LIMIT if b.low_power else LIMIT))
 return fires

static func draw(canvas: CanvasItem,b):
 var tex:=VISUAL.texture("fx/fire_atlas")
 if tex==null: return
 for flame in gather(b):
  var index:=frame_index(b.atmosphere.clock,flame.phase,b.low_power)
  var src:=frame_rect(tex,index)
  # Align the four generated cells to their measured flame roots.
  var extent: float=flame.height/.68
  var root_y: float=.86 if index<2 else .82
  var origin: Vector2=flame.at-Vector2(extent*.5,extent*root_y)
  canvas.draw_texture_rect_region(tex,Rect2(origin,Vector2(extent,extent)),src,Color(1,1,1,flame.intensity))
