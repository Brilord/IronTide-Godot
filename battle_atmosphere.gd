extends RefCounted
## Cosmetic, pixel-space physics for a stylized sea. No gameplay or weapon logic.

const VISUAL = preload("res://visual_pack.gd")
const SMOKE_LIMIT := 104
const SPRAY_LIMIT := 138
const DEBRIS_LIMIT := 40
const RIPPLE_LIMIT := 32
const SHOCK_LIMIT := 28

var smoke: Array[Dictionary] = []
var spray: Array[Dictionary] = []
var debris: Array[Dictionary] = []
var ripples: Array[Dictionary] = []
var shocks: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var sea: float
var wind := 19.0
var current := 4.0
var clock := 0.0
var reduced := false
var static_only := false
static var cloud: ImageTexture

func reset(surface: float, weather: int, stage: int, battery: bool,static_effects: bool=false):
 sea=surface
 reduced=battery
 static_only=static_effects
 rng.seed=12981+stage*63
 var direction: float=1.0 if stage%3!=0 else -1.0
 wind=direction*[19.0,34.0,12.0,62.0][clampi(weather,0,3)]
 current=wind*.13
 clock=0.0
 smoke.clear()
 spray.clear()
 debris.clear()
 ripples.clear()
 shocks.clear()

func plume(at: Vector2, scale: float, drift: float=0.0, hot: bool=false, count: int=1):
 if static_only: return
 for i in range(count):
  if smoke.size()>=(38 if reduced else SMOKE_LIMIT): break
  smoke.append({
   "p":at+Vector2(rng.randf_range(-9.0,9.0),rng.randf_range(-6.0,5.0))*scale,
   "v":Vector2(drift*.52+rng.randf_range(-19.0,19.0),rng.randf_range(-45.0,-16.0))*sqrt(scale),
   "life":rng.randf_range(1.6,2.75)*sqrt(scale),"age":0.0,
   "radius":rng.randf_range(11.0,20.0)*scale,"phase":rng.randf_range(0.0,TAU),
   "hot":hot
  })

func waterburst(x: float, scale: float, splash: bool=true):
 if static_only: return
 var origin:=Vector2(x,sea)
 ring(origin,scale)
 if not splash: return
 var count:=mini(24,roundi(10.0*scale))
 if reduced: count=maxi(3,count/3)
 for i in range(count):
  if spray.size()>=(40 if reduced else SPRAY_LIMIT): break
  var side:=rng.randf_range(-1.0,1.0)
  spray.append({"p":origin+Vector2(side*4.0,0.0),
   "v":Vector2(side*rng.randf_range(22.0,86.0),-rng.randf_range(42.0,143.0)*(1.0-.47*absf(side)))*scale,
   "r":rng.randf_range(1.0,2.8)*sqrt(scale),"age":0.0})

func fragments(at: Vector2, scale: float, count: int=11):
 if static_only: return
 for i in range(count if not reduced else maxi(2,count/3)):
  if debris.size()>=(12 if reduced else DEBRIS_LIMIT): break
  debris.append({"p":Vector2(at.x,minf(at.y,sea-1.0)),
   "v":Vector2(rng.randf_range(-80.0,80.0),rng.randf_range(-112.0,-30.0))*scale,
   "age":0.0,"float_age":0.0,"float_life":rng.randf_range(2.5,5.0),
   "size":rng.randf_range(3.0,8.0)*sqrt(scale),"spin":rng.randf_range(-8.0,8.0),
   "angle":rng.randf_range(0.0,TAU),"floating":false})

func ring(at: Vector2, scale: float):
 if static_only: return
 if ripples.size()>=(12 if reduced else RIPPLE_LIMIT): return
 ripples.append({"p":at,"age":0.0,"life":.65+.28*scale,"scale":scale})

func blast_wave(at: Vector2, size: float, water: bool=false):
 if static_only: return
 var limit: int=10 if reduced else SHOCK_LIMIT
 var strength: float=clampf(size,10.0,104.0)
 if shocks.size()>=limit:
  # A major destruction must remain visible even in a crowded battle.
  var weakest:=0
  for i in range(1,shocks.size()):
   if shocks[i].size<shocks[weakest].size: weakest=i
  if shocks[weakest].size>=strength: return
  shocks.remove_at(weakest)
 shocks.append({"p":at,"size":strength,"age":0.0,"life":lerpf(.43,1.05,strength/104.0),"water":water})

func step(delta: float):
 if static_only: return
 if delta<=0.0: return
 var dt:=minf(delta,.067)
 clock+=dt
 for i in range(shocks.size()-1,-1,-1):
  shocks[i].age+=dt
  if shocks[i].age>=shocks[i].life: shocks.remove_at(i)
 for i in range(smoke.size()-1,-1,-1):
  var q: Dictionary=smoke[i]
  q.age+=dt
  if q.age>=q.life: smoke.remove_at(i); continue
  var air:=Vector2(wind+sin(clock*1.9+float(q.phase))*13.0,-25.0+float(q.age)*5.0)
  q.v=q.v.lerp(air,1.0-exp(-dt*1.65))
  q.p+=q.v*dt
 for i in range(spray.size()-1,-1,-1):
  var q: Dictionary=spray[i]
  q.age+=dt
  q.v+=Vector2(wind*.3,285.0)*dt
  q.v*=exp(-.49*dt)
  q.p+=q.v*dt
  if q.p.y>=sea and q.v.y>0.0:
   if not reduced and i%4==0: ring(Vector2(q.p.x,sea),.36)
   spray.remove_at(i)
  elif q.age>2.5: spray.remove_at(i)
 for i in range(debris.size()-1,-1,-1):
  var q: Dictionary=debris[i]
  q.age+=dt
  if q.floating:
   q.float_age+=dt
   if q.float_age>=q.float_life: debris.remove_at(i); continue
   q.p.x+=current*dt
   q.p.y=sea+sin(clock*3.2+float(q.p.x)*.08)*1.55
   q.angle=lerp_angle(float(q.angle),sin(clock*2.2+float(q.p.x)*.04)*.28,dt*2.4)
  else:
   q.v+=Vector2(0.0,250.0)*dt
   q.v*=exp(-.28*dt)
   q.p+=q.v*dt
   q.angle+=q.spin*dt
   if q.p.y>=sea:
    q.floating=true
    q.p.y=sea
    ring(q.p,.32)
   elif q.age>3.0: debris.remove_at(i)
 for i in range(ripples.size()-1,-1,-1):
  var q: Dictionary=ripples[i]
  q.age+=dt
  if q.age>=q.life: ripples.remove_at(i)
  else: q.p.x+=current*dt

func busy() -> bool:
 return not (smoke.is_empty() and spray.is_empty() and debris.is_empty() and ripples.is_empty() and shocks.is_empty())

static func cloud_texture() -> ImageTexture:
 if cloud!=null: return cloud
 var tex:=Image.create(64,64,false,Image.FORMAT_RGBA8)
 for y in range(64):
  for x in range(64):
   var p: Vector2=(Vector2(x,y)-Vector2(31.5,31.5))/31.5
   var outer:=1.0-smoothstep(.50,1.0,p.length())
   var n:=sin(p.x*11.0+p.y*5.0)*sin(p.y*15.0-p.x*9.0)+.42*sin(p.x*28.0-p.y*24.0)
   var lobes:=1.0-smoothstep(.12,.94,minf((p-Vector2(-.31,.12)).length(),minf((p-Vector2(.26,.10)).length(),(p-Vector2(.03,-.31)).length())))
   var a: float=clampf(outer*lobes*(.88+.13*n),0.0,1.0)
   var c: float=clampf(.78+.11*n-p.y*.17,.48,1.0)
   tex.set_pixel(x,y,Color(c,c,c,a))
 cloud=ImageTexture.create_from_image(tex)
 return cloud

func draw_water(canvas: Node2D, left: float, right: float):
 for q in ripples:
  var p: Vector2=q.p
  if p.x<left or p.x>right: continue
  var t: float=q.age/q.life
  var r: float=(3.0+24.0*t)*q.scale
  var foam:=Color(.70,.89,.92,(1.0-t)*.48)
  canvas.draw_line(p-Vector2(r,0),p+Vector2(r,0),foam,1.2,true)
  canvas.draw_line(p+Vector2(-r*.68,3.0+t*2.7),p+Vector2(r*.68,3.0+t*2.7),Color(foam,.55*foam.a),1.0,true)
 for q in debris:
  if not q.floating: continue
  draw_piece(canvas,q,left,right)

func draw_piece(canvas: Node2D, q: Dictionary,left: float,right: float):
 var p: Vector2=q.p
 if p.x<left or p.x>right: return
 var d:=Vector2.from_angle(float(q.angle))*float(q.size)
 var a: float=1.0-smoothstep(.55,1.0,float(q.float_age)/float(q.float_life))
 if not reduced and VISUAL.draw_fx(canvas,"debris",p,maxf(5.5,float(q.size)*2.4),Color(1,1,1,a)): return
 canvas.draw_line(p-d,p+d,Color(.15,.17,.18,a),2.2,true)
 canvas.draw_line(p-d-Vector2(0,1),p+d-Vector2(0,1),Color(.46,.48,.49,a*.55),1.0,true)

func draw_air(canvas: Node2D, left: float, right: float):
 for q in smoke:
  var p: Vector2=q.p
  if p.x<left-90.0 or p.x>right+90.0: continue
  var f: float=q.age/q.life
  var r: float=q.radius*(.58+1.43*f)
  var tint:=Color(.29,.32,.35,1.0).lerp(Color(.47,.51,.54,1.0),f)
  if q.hot: tint=Color(.88,.52,.30).lerp(tint,smoothstep(0.0,.20,f))
  tint.a=(1.0-smoothstep(.20,1.0,f))*(.52 if reduced else .63)
  var dims:=Vector2(r*2.0*(1.0+absf(wind)*.007*f),r*1.72)
  var generated: Texture2D=VISUAL.texture("fx/smoke")
  canvas.draw_texture_rect(generated if generated!=null else cloud_texture(),Rect2(p-dims*.5,dims),false,tint)
 for q in spray:
  var p: Vector2=q.p
  if p.x<left or p.x>right: continue
  var alpha: float=.75*(1.0-smoothstep(.23,1.6,float(q.age)))
  var tip: Vector2=p-Vector2(q.v)*.025
  canvas.draw_line(p,tip,Color(.65,.84,.91,alpha),q.r,true)
  canvas.draw_circle(p,q.r*.65,Color(.89,.97,.99,alpha))
 for q in debris:
  if not q.floating: draw_piece(canvas,q,left,right)

# Expanding pressure rings are purely cosmetic and share the particle lifetime cap.
func draw_shocks(canvas: CanvasItem,left: float,right: float):
 for q in shocks:
  var p: Vector2=q.p
  var t: float=clampf(q.age/q.life,0.0,1.0)
  var r: float=q.size*(.20+1.82*pow(t,.72))
  if p.x+r<left or p.x-r>right: continue
  var opacity: float=(1.0-t)*(1.0-t)*.70
  var color:=Color(.76,.95,1.0,opacity) if q.water else Color(1.0,.77,.42,opacity)
  if not q.water: color=color.lerp(Color(.90,.93,.96,opacity),t)
  var aspect: float=.23 if q.water else .86
  for ring_id in range(1 if reduced else 2):
   var radius: float=r*(1.0-.17*ring_id)
   var points:=PackedVector2Array()
   var segments: int=18 if reduced else 32
   for i in range(segments+1):
    var ang: float=float(i)*TAU/float(segments)
    points.append(p+Vector2(cos(ang)*radius,sin(ang)*radius*aspect))
   var ring_color:=Color(color,color.a*(1.0-.56*ring_id))
   canvas.draw_polyline(points,ring_color,maxf(1.0,2.9*(1.0-t)-.7*ring_id),true)
