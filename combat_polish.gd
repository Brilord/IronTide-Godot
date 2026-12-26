extends RefCounted
## Additional procedural VFX, independent of simulation randomness and timing.
const L10N=preload("res://localization.gd")
const SPARK_LIMIT=36
const FLASH_LIMIT=16
const OIL_LIMIT=14
var sparks: Array[Dictionary]=[]
var flashes: Array[Dictionary]=[]
var oil: Array[Dictionary]=[]
var banner_time=0.0
var banner_name=""
var saver=false
var static_only=false
var rng=RandomNumberGenerator.new()

func reset(low: bool, reduced: bool, stage: int):
 saver=low
 static_only=reduced
 rng.seed=52597+stage*79
 sparks.clear()
 flashes.clear()
 oil.clear()
 banner_time=0.0
 banner_name=""

func cap(base: int) -> int:
 return 0 if static_only else (base/2 if saver else base)

func flash(p: Vector2, direction: Vector2, radius: float, kind: int, duration: float):
 if flashes.size()>=cap(FLASH_LIMIT): return
 flashes.append({"p":p,"dir":direction,"radius":radius,"kind":kind,"life":duration,"max":duration})

func impact(p: Vector2, radius: float, water: bool):
 if static_only: return
 flash(p,Vector2.UP,radius,1 if water else 2,.35 if water else .26)
 if water: return
 for i in range(2 if saver else 4):
  if sparks.size()>=cap(SPARK_LIMIT): break
  var dir:=Vector2.from_angle(rng.randf_range(-PI,0.0))
  var life: float=rng.randf_range(.30,.65)
  sparks.append({"p":p,"v":dir*rng.randf_range(35.0,95.0),"life":life,"max":life})

func muzzle(p: Vector2,dir: Vector2):
 flash(p,dir,12.0,0,.18)

func boss_entry(name: String):
 banner_name=name
 banner_time=2.6

func boss_hit(p: Vector2):
 flash(p,Vector2.UP,22.0,2,.21)

func sink(x: float, sea: float, width: float):
 if oil.size()>=cap(OIL_LIMIT): return
 oil.append({"p":Vector2(x,sea+5),"width":width,"life":4.8,"max":4.8})

func step(dt: float):
 if dt<=0.0: return
 banner_time=maxf(0.0,banner_time-dt)
 if static_only: return
 for q in sparks:
  q.life-=dt
  q.v+=Vector2(0,155)*dt
  q.p+=q.v*dt
 sparks=sparks.filter(func(q):return q.life>0)
 for q in flashes: q.life-=dt
 flashes=flashes.filter(func(q):return q.life>0)
 for q in oil: q.life-=dt
 oil=oil.filter(func(q):return q.life>0)

func busy() -> bool:
 return banner_time>0 or not sparks.is_empty() or not flashes.is_empty() or not oil.is_empty()

func draw_water(canvas: CanvasItem,left: float,right: float):
 for q in oil:
  if q.p.x<left or q.p.x>right: continue
  var f: float=q.life/q.max
  var w: float=q.width*(.55+.5*(1-f))
  canvas.draw_line(q.p-Vector2(w*.5,0),q.p+Vector2(w*.5,0),Color(.025,.035,.067,.44*f),5.0,true)
  canvas.draw_line(q.p-Vector2(w*.4,2),q.p+Vector2(w*.35,2),Color(.43,.39,.65,.23*f),1.6,true)
  for i in range(2 if saver else 4):
   var pos: Vector2=q.p+Vector2((i-1.5)*w*.18,4.0+fposmod(q.life*12+i*6,13))
   canvas.draw_arc(pos,2.1,0,TAU,8,Color(.64,.87,.93,.44*f),1.0,true)

func draw_air(canvas: CanvasItem,left: float,right: float,sea: float):
 for q in sparks:
  if q.p.x<left or q.p.x>right or q.p.y>sea+18: continue
  var f: float=q.life/q.max
  canvas.draw_line(q.p-q.v.normalized()*6*f,q.p,Color(1,.68,.25,f),1.5,true)
 for q in flashes:
  if q.p.x<left or q.p.x>right: continue
  var f: float=q.life/q.max
  var r: float=q.radius
  match q.kind:
   0:
    canvas.draw_line(q.p,q.p+q.dir*r*1.5*f,Color(1,.61,.19,.45*f),7*f,true)
    canvas.draw_line(q.p,q.p+q.dir*r*f,Color(1,.95,.72,f),3*f,true)
    canvas.draw_circle(q.p-q.dir*5*(1-f),5*(1-f),Color(.38,.43,.46,.24*f))
   1:
    var h: float=r*(1.0-f)*1.4
    canvas.draw_colored_polygon(PackedVector2Array([q.p-Vector2(r*.22,0),q.p+Vector2(-r*.08,-h),q.p+Vector2(r*.10,-h*.74),q.p+Vector2(r*.24,0)]),Color(.72,.94,1,.45*f))
    canvas.draw_line(q.p-Vector2(r*(1-f),0),q.p+Vector2(r*(1-f),0),Color(.71,.93,.98,.55*f),1.5,true)
   _:
    canvas.draw_circle(q.p,r*(1.15-f*.35),Color(1,.29,.10,.17*f))
    canvas.draw_circle(q.p,r*.42*f,Color(1,.65,.23,.65*f))
    canvas.draw_circle(q.p,r*.16*f,Color(1,.97,.77,.85*f))

func draw_banner(canvas: CanvasItem, width: float):
 if banner_time<=0: return
 var f: float=1.0 if static_only else minf(1.0,banner_time*2.0)
 var center: float=width*.5
 var shade:=Color(.055,.075,.14,.94*f)
 canvas.draw_rect(Rect2(center-252,91,504,68),shade)
 canvas.draw_rect(Rect2(center-252,91,504,68),Color(.94,.65,.43,.75*f),false,2.0)
 var font: Font=L10N.font()
 var caption: String=L10N.t("FLAGSHIP INCOMING")
 canvas.draw_string(font,Vector2(center-242,115),caption,HORIZONTAL_ALIGNMENT_CENTER,484,16,Color(1,.76,.43,f))
 var name_size: int=22
 while name_size>13 and font.get_string_size(banner_name,HORIZONTAL_ALIGNMENT_LEFT,-1,name_size).x>484: name_size-=1
 canvas.draw_string(font,Vector2(center-242,144),banner_name,HORIZONTAL_ALIGNMENT_CENTER,484,name_size,Color(1,.94,.85,f))
 if not static_only and banner_time>2.3:
  canvas.draw_line(Vector2(center-252,92),Vector2(center+252,92),Color(1,.88,.65,(banner_time-2.3)*2.0),3.0,true)
