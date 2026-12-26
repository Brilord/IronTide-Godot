extends RefCounted
## Readable trajectories for fictional arcade VFX, independent from damage.

const DROP_ENTRY := .31
const AIR_ENTRY := .44
const SINK_LIMIT := 25
const BURST_LIMIT := 24

var sinks: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var sea := 330.0
var reduced := false
var static_only := false

func reset(surface: float,saver: bool,static_effects: bool=false):
 sea=surface
 reduced=saver
 static_only=static_effects
 sinks.clear()
 bursts.clear()

static func dive_entry(origin: Vector2,end: Vector2,sea_y: float) -> Vector2:
 return Vector2(lerpf(origin.x,end.x,.29),sea_y+1.8)

static func splash_crossed(before: float,after: float,threshold: float) -> bool:
 return before<threshold and after>=threshold

static func charge_point(origin: Vector2,entry: Vector2,end: Vector2,fraction: float,sea_y: float) -> Vector2:
 var f:=clampf(fraction,0.0,1.0)
 if f<DROP_ENTRY:
  var t: float=f/DROP_ENTRY
  return origin.lerp(entry,t)-Vector2(0,10.0*sin(t*PI))
 var age: float=(f-DROP_ENTRY)/(1.0-DROP_ENTRY)
 var finish:=Vector2(end.x,maxf(sea_y+12.0,end.y))
 var x: float=lerpf(entry.x,finish.x,smoothstep(0.0,1.0,age))
 var y: float=lerpf(entry.y,finish.y,pow(age,.80))
 return Vector2(x,y)

static func aerial_point(origin: Vector2,entry: Vector2,end: Vector2,fraction: float,sea_y: float) -> Vector2:
 var f:=clampf(fraction,0.0,1.0)
 if f<AIR_ENTRY:
  var age: float=f/AIR_ENTRY
  return Vector2(lerpf(origin.x,entry.x,age),lerpf(origin.y,entry.y,age*age))
 var dive: float=(f-AIR_ENTRY)/(1.0-AIR_ENTRY)
 return entry.lerp(Vector2(end.x,maxf(sea_y+4.0,end.y)),dive)

func missed_bomb(x: float,side: int):
 if static_only: return
 if sinks.size()>=(9 if reduced else SINK_LIMIT): return
 sinks.append({"x":x,"side":side,"age":0.0})

func water_pulse(pos: Vector2,strong: bool):
 if static_only: return
 if bursts.size()>=(10 if reduced else BURST_LIMIT): return
 bursts.append({"p":Vector2(pos.x,clampf(pos.y,sea+7.0,sea+58.0)),"age":0.0,"large":strong})

func step(delta: float):
 if static_only: return
 if delta<=0.0: return
 for i in range(sinks.size()-1,-1,-1):
  sinks[i].age+=delta
  if sinks[i].age>=.78: sinks.remove_at(i)
 for i in range(bursts.size()-1,-1,-1):
  bursts[i].age+=delta
  if bursts[i].age>=.57: bursts.remove_at(i)

func busy() -> bool:
 return not (sinks.is_empty() and bursts.is_empty())

static func capsule(canvas: CanvasItem,p: Vector2,direction: Vector2,half_size: float,wet: bool):
 var forward: Vector2=direction.normalized()
 if forward.is_zero_approx(): forward=Vector2.DOWN
 var arm:=forward*half_size
 var normal:=forward.orthogonal()
 var metal:=Color("5e99ad") if wet else Color("8c8986")
 var bright:=Color("a9e6ec") if wet else Color("ffce7a")
 canvas.draw_line(p-arm,p+arm,Color("102934"),4.5,true)
 canvas.draw_line(p-arm*.75,p+arm*.78,metal,2.6,true)
 canvas.draw_line(p+arm*.37-normal*1.45,p+arm*.37+normal*1.45,bright,1.25,true)
 canvas.draw_circle(p+arm*.82,1.12,bright)

static func bubble(canvas: CanvasItem,p: Vector2,small: float,opacity: float):
 canvas.draw_arc(p,small,0.0,TAU,7,Color(.75,.95,1.0,opacity),1.0,true)

static func torpedo(canvas: CanvasItem,pos: Vector2,prior: Vector2,side: int,clock: float,low_power: bool,sea_y: float):
 var length: float=clampf(absf(pos.x-prior.x)*1.1+10.0,10.0,34.0)
 var bow: Vector2=Vector2(float(side),0)
 canvas.draw_line(pos-bow*length,pos-bow*4.0,Color(.54,.85,.92,.40),1.4,true)
 if not low_power:
  for i in range(4):
   var stagger: float=3.4+i*5.5+fposmod(clock*13.0,4.6)
   var lift: float=i*.65+.8
   var p:=Vector2(pos.x-stagger*side,maxf(sea_y+2.1,pos.y-lift+sin(i+clock*12.0)*1.3))
   bubble(canvas,p,1.1+i*.12,.5-i*.07)
 capsule(canvas,pos,bow,4.1,true)

func draw(canvas: CanvasItem,left: float,right: float):
 for q in sinks:
  var xx: float=q.x
  if xx<left or xx>right: continue
  var t: float=q.age/.78
  var p:=Vector2(xx+q.side*(8.0*t+sin(t*4.5)*3.2),sea+4.0+48.0*pow(t,.80))
  if t<.82:
   capsule(canvas,p,Vector2(sin(t*3.3)*q.side,1.0),4.1,true)
  for i in range(2 if reduced else 4):
   var lift: float=i*4.2+3
   var pos:=p+Vector2(sin(t*9.0+i)*2.5,-lift)
   if pos.y>sea+2.0: bubble(canvas,pos,1.1+i*.26,.59*(1.0-t))
 for q in bursts:
  var p: Vector2=q.p
  if p.x<left or p.x>right: continue
  var t: float=q.age/.57
  var strength: float=1.0 if q.large else .67
  var width: float=(6.0+39.0*t)*strength
  var alpha: float=pow(1.0-t,1.8)*.90
  canvas.draw_circle(p,5.8*strength*(1.0-t),Color(.77,.96,1.0,alpha*.62))
  for ring in range(1 if reduced else 2):
   var points:=PackedVector2Array()
   for j in range(17):
    var ang: float=j*TAU/16.0
    var x: float=p.x+cos(ang)*(width+ring*4.5)
    var y: float=maxf(sea+1.7,p.y+sin(ang)*(width*.46+ring*2.5))
    points.append(Vector2(x,y))
   canvas.draw_polyline(points,Color(.55,.91,1.0,alpha*(.92-ring*.42)),1.3,true)
  if not reduced:
   for j in range(4):
    var pos:=p+Vector2((j-1.5)*(3.2+11.0*t),-t*(18.0+j*6.0))
    if pos.y>sea+3.0: bubble(canvas,pos,1.1+t*.9,alpha*.76)

static func tracer_glow(canvas: CanvasItem,tail: Vector2,pos: Vector2,kind: Color):
 canvas.draw_line(tail,pos,Color(kind.r,kind.g,kind.b,.19),6.0,true)
 canvas.draw_line(tail.lerp(pos,.35),pos,Color(kind.r,kind.g,kind.b,.48),3.5,true)
