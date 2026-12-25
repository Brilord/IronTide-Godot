extends Control
## Pure cosmetic, screen-space atmosphere. No scene/gameplay or audio dependency.
## Cached tiny RGBA sky plates avoid shaders, per-frame texture generation and overdraw.
const DESIGN := Vector2(1152,648)
const COMBAT_GUARD := 60.0
const FULL_PARTICLES := 40
const SAVER_PARTICLES := 15
const PALETTES := [
 [Color("12243e"),Color("28736d"),Color("554c83")], # day
 [Color("070d2b"),Color("215951"),Color("523e86")], # night / menu
 [Color("233748"),Color("506e72"),Color("59647c")], # fog
 [Color("10192d"),Color("27505c"),Color("414667")]  # storm
]
static var sky_cache: Dictionary={}
var clock:=0.0
var accumulator:=0.0
var low_power:=false
var reduced_effects:=false
var suspended:=false

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 clip_contents=true
 visibility_changed.connect(refresh_processing)
 refresh_processing()

func configure(saver: bool,reduced: bool):
 low_power=saver
 reduced_effects=reduced
 accumulator=0.0
 if reduced: clock=0.0
 refresh_processing()
 queue_redraw()

func set_suspended(value: bool):
 suspended=value
 accumulator=0.0
 refresh_processing()

func refresh_processing():
 set_process(is_inside_tree() and is_visible_in_tree() and not suspended and not reduced_effects)

func _process(delta: float):
 if suspended or reduced_effects or not is_visible_in_tree(): return
 accumulator+=minf(delta,.1)
 var step:=1.0/(30.0 if low_power else 60.0)
 if accumulator<step: return
 clock+=accumulator
 accumulator=0.0
 queue_redraw()

func _draw():
 var area:=Rect2(Vector2.ZERO,size)
 var sea:=size.y*.69
 draw_sky(self,area,sea,1,0.0,clock,low_power,reduced_effects,.86,44.0)
 draw_reflections(self,area,sea,clock,low_power,reduced_effects,.70,18.0)

static func particle_budget(saver: bool,reduced: bool) -> int:
 return 0 if reduced else (SAVER_PARTICLES if saver else FULL_PARTICLES)

static func sky_area(area: Rect2,sea: float,guard: float=COMBAT_GUARD) -> Rect2:
 return Rect2(area.position,Vector2(area.size.x,maxf(0.0,minf(area.end.y,sea-guard)-area.position.y)))

static func reflection_area(area: Rect2,sea: float,inset: float=24.0) -> Rect2:
 var top:=maxf(area.position.y,sea+inset)
 return Rect2(Vector2(area.position.x,top),Vector2(area.size.x,maxf(0.0,area.end.y-top-2.0)))

static func plate(weather: int) -> Texture2D:
 var key:=clampi(weather,0,3)
 if sky_cache.has(key): return sky_cache[key]
 var colors: Array=PALETTES[key]
 var image:=Image.create(160,96,false,Image.FORMAT_RGBA8)
 for y in range(96):
  var v:=float(y)/95.0
  for x in range(160):
   var u:=float(x)/159.0
   var c: Color=colors[0].lerp(colors[1],smoothstep(.04,.72,v))
   c=c.lerp(colors[2],smoothstep(.26,.82,u)*(.38+.42*v))
   var bloom:=exp(-pow((u-.61)*4.4,2.0)-pow((v-.65)*4.6,2.0))
   c=c.lerp(Color("91deb9") if key==1 else Color("97b8be"),bloom*.22)
   # Fade into the original plate before reaching the protected combat lane.
   c.a=1.0-smoothstep(.72,1.0,v)
   image.set_pixel(x,y,c)
 var tex:=ImageTexture.create_from_image(image)
 sky_cache[key]=tex
 return tex

static func draw_sky(canvas: CanvasItem,area: Rect2,sea: float,weather: int,dawn: float,t: float,saver: bool,reduced: bool,strength: float=1.0,guard: float=COMBAT_GUARD):
 var sky:=sky_area(area,sea,guard)
 if sky.size.y<8.0 or sky.size.x<8.0: return
 var opacity: float=strength*[.72,.91,.36,.52][clampi(weather,0,3)]
 canvas.draw_texture_rect(plate(weather),sky,false,Color(1,1,1,opacity))
 if weather==1 and dawn>0.0:
  canvas.draw_texture_rect(plate(0),sky,false,Color(1,1,1,opacity*clampf(dawn,0.0,1.0)))
 # A softly lit, low-contrast dark horizon; not a luminous stripe through ships.
 if sea>=area.position.y and sea<=area.end.y:
  canvas.draw_rect(Rect2(area.position.x,maxf(area.position.y,sea-guard),area.size.x,minf(guard,sea-area.position.y)),Color(.025,.065,.10,.15*strength))
  canvas.draw_line(Vector2(area.position.x,sea),Vector2(area.end.x,sea),Color(.40,.76,.69,.13*strength),1.0)
 if reduced: return
 var motion:=t*.33
 var intensity: float=strength*[.62,1.0,.28,.35][clampi(weather,0,3)]
 if weather==1: intensity*=1.0-.45*dawn
 # Translucent tapered aurora curtains, with all vertices inside the sky region.
 for band in range(2 if saver else 3):
  var points:=PackedVector2Array()
  var colors:=PackedColorArray()
  var tint:=Color(.34,.91,.74,.18*intensity) if band%2==0 else Color(.62,.42,.94,.18*intensity)
  for i in range(17):
   var u:=float(i)/16.0
   var v:=.23+band*.17+sin(u*8.0+motion+band*1.6)*.08+sin(u*17.0-motion*.7)*.035
   points.append(sky.position+Vector2(u*sky.size.x,v*sky.size.y))
   colors.append(tint)
  for i in range(16,-1,-1):
   var u:=float(i)/16.0
   var v:=.23+band*.17+sin(u*8.0+motion+band*1.6)*.08+sin(u*17.0-motion*.7)*.035+.13
   points.append(sky.position+Vector2(u*sky.size.x,v*sky.size.y))
   colors.append(Color(tint,0.0))
  canvas.draw_polygon(points,colors)
 # Soft, fan-shaped rays converge on the luminous opening well above ships.
 var origin:=sky.position+sky.size*Vector2(.61,.79)
 for i in range(3 if saver else 5):
  var u:=.10+i*.17+sin(motion*.6+i)*.025
  var left:=sky.position+Vector2(u*sky.size.x,0)
  var right:=left+Vector2(sky.size.x*.09,0)
  canvas.draw_polygon(PackedVector2Array([origin,left,right]),PackedColorArray([Color(.63,.92,.83,.12*intensity),Color(.51,.77,.86,0),Color(.51,.77,.86,0)]))
 # Drifting, low-alpha cloud bands with sinusoidal edges, not opaque scenery.
 for i in range(3 if saver else 5):
  var center:=fposmod(.18+i*.29+motion*.025*(1.0+i*.12),1.0)
  var x:=sky.position.x+center*sky.size.x
  var y:=sky.position.y+(.18+i*.115)*sky.size.y
  var w:=sky.size.x*(.12+.035*(i%3))
  var a:=Vector2(maxf(sky.position.x,x-w),y)
  var b:=Vector2(minf(sky.end.x,x+w),y+sky.size.y*.036)
  canvas.draw_line(a,b,Color(.07,.12,.21,.19*intensity),maxf(1.0,sky.size.y*.046),true)
  canvas.draw_line(a+Vector2(0,-2),b+Vector2(0,-2),Color(.62,.77,.89,.065*intensity),1.0,true)
 var budget:=particle_budget(saver,reduced)
 for i in range(budget/2):
  var u:=.012+.976*fposmod(i*.618033+motion*.014,1.0)
  var v:=.05+.63*fposmod(i*.34719+motion*.009,1.0)
  var twinkle:=.45+.55*sin(t*.8+i*2.1)*sin(t*.8+i*2.1)
  var p:=sky.position+sky.size*Vector2(u,v)
  canvas.draw_circle(p,.75+float(i%3)*.3,Color(.67,.92,.98,.27*intensity*twinkle))

static func draw_reflections(canvas: CanvasItem,area: Rect2,sea: float,t: float,saver: bool,reduced: bool,strength: float=1.0,inset: float=24.0):
 if reduced: return
 var water:=reflection_area(area,sea,inset)
 if water.size.x<8.0 or water.size.y<4.0: return
 var count:=particle_budget(saver,reduced)-particle_budget(saver,reduced)/2
 for i in range(count):
  var v:=.07+.86*fposmod(i*.381966,1.0)
  var center:=.57+sin(i*4.93+t*.36)*(.08+v*.32)
  var x:=water.position.x+center*water.size.x
  var y:=water.position.y+v*water.size.y
  var span:=water.size.x*(.018+v*.064)*(.66+.34*sin(t*.92+i))
  var a:=Vector2(maxf(water.position.x,x-span),y)
  var b:=Vector2(minf(water.end.x,x+span),y)
  var tint:=Color(.32,.79,.72,.075*strength) if i%3!=0 else Color(.58,.48,.85,.065*strength)
  canvas.draw_line(a,b,tint,1.0,true)
