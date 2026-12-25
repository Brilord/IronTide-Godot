extends Control
## Standalone silent decorative skirmish. Only local state and shared texture drawing.
## Never creates a real battle, reads campaign data, sends signals or plays sound.
const SKY=preload("res://mystic_backdrop.gd")
const VISUAL=preload("res://visual_pack.gd")
const MAX_UNITS:=6
const MAX_PROJECTILES:=32
const MAX_EFFECTS:=12
const MAX_PARTICLES:=40
const ROUND_FADE:=1.8
const KINDS:=["destroyer","cruiser","submarine"]
const WIDTHS:=[88.0,108.0,83.0]
const HP:=[94.0,126.0,86.0]
const SPEEDS:=[53.0,44.0,47.0]
var units: Array[Dictionary]=[]
var projectiles: Array[Dictionary]=[]
var effects: Array[Dictionary]=[]
var particles: Array[Dictionary]=[]
var textures: Dictionary={}
var rng:=RandomNumberGenerator.new()
var fx_rng:=RandomNumberGenerator.new()
var base_seed:=350126
var round_index:=0
var round_seed:=0
var clock:=0.0
var round_limit:=30.0
var ending:=-1.0
var accumulator:=0.0
var low_power:=false
var reduced_effects:=false
var suspended:=false
var hits:=0
var sinks:=0
var timeout_restarts:=0
var clear_restarts:=0
var end_reason:=""

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 clip_contents=true
 visibility_changed.connect(refresh_processing)
 for kind in KINDS:
  for suffix in ["","_enemy"]:
   var key: String=kind+suffix
   textures[key]=load(VISUAL.art_path(key,"png")) as Texture2D
 restart_round()
 refresh_processing()

func configure(saver: bool,reduced: bool,seed_value: int=350126):
 low_power=saver
 reduced_effects=reduced
 base_seed=seed_value
 accumulator=0.0
 if is_inside_tree():
  round_index=0
  restart_round()
  refresh_processing()

func set_suspended(value: bool):
 suspended=value
 accumulator=0.0
 refresh_processing()

func refresh_processing():
 set_process(is_inside_tree() and is_visible_in_tree() and not suspended)

func economical() -> bool:
 return low_power or reduced_effects

func update_interval() -> float:
 return 1.0/(15.0 if economical() else 30.0)

func projectile_budget() -> int:
 return MAX_PROJECTILES/2 if economical() else MAX_PROJECTILES

func particle_budget() -> int:
 return MAX_PARTICLES/2 if economical() else MAX_PARTICLES

func effect_budget() -> int:
 return MAX_EFFECTS/2 if economical() else MAX_EFFECTS

func waterline() -> float:
 return size.y*.74

func restart_round():
 round_seed=base_seed+round_index*7919
 rng.seed=round_seed
 fx_rng.seed=round_seed+103
 clock=0.0
 ending=-1.0
 end_reason=""
 round_limit=rng.randf_range(28.0,33.0)
 units.clear()
 projectiles.clear()
 effects.clear()
 particles.clear()
 for side in [1,-1]:
  var count:=rng.randi_range(2,3)
  for slot in range(count):
   var kind:=0 if slot==0 else (1 if slot==1 else rng.randi_range(0,2))
   if side==-1 and slot==1 and rng.randf()<.42: kind=2
   var start: float=18.0-slot*102.0
   var stop: float=size.x*.385-slot*101.0+rng.randf_range(-6.0,6.0)
   if side==-1:
    start=size.x-start
    stop=size.x-stop
   units.append({"side":side,"kind":kind,"x":start,"stop":stop,"hp":HP[kind],"max_hp":HP[kind],"cool":rng.randf_range(.4,1.4),"aim":0.0 if side==1 else PI,"sink":0.0,"drift":rng.randf_range(.85,1.15)})
 queue_redraw()

func _process(delta: float):
 if suspended or not is_visible_in_tree(): return
 accumulator+=minf(delta,.15)
 var step:=update_interval()
 var changed:=false
 while accumulator>=step:
  accumulator-=step
  advance_step(step)
  changed=true
 if changed: queue_redraw()

func closest_enemy(u: Dictionary) -> int:
 var best:=-1
 var distance:=INF
 for j in range(units.size()):
  var other:=units[j]
  var d: float=absf(other.x-u.x)
  if other.hp>0.0 and other.side!=u.side and other.x>=0.0 and other.x<=size.x and d<distance:
   distance=d
   best=j
 return best

func unit_point(u: Dictionary) -> Vector2:
 return Vector2(u.x,waterline()+(12.0 if u.kind==2 else -12.0))

func mount(u: Dictionary) -> Vector2:
 return unit_point(u)+Vector2(u.side*WIDTHS[u.kind]*.24,-3.0)

func add_effect(kind: String,p: Vector2,extent: float,life: float):
 if effects.size()>=effect_budget(): effects.pop_front()
 effects.append({"kind":kind,"p":p,"extent":extent,"age":0.0,"life":life})

func scatter(p: Vector2,water: bool,count: int):
 for i in range(count if not economical() else maxi(1,count/2)):
  if particles.size()>=particle_budget(): break
  particles.append({"p":p,"v":Vector2(fx_rng.randf_range(-28.0,28.0),fx_rng.randf_range(-58.0,-20.0)),"age":0.0,"life":fx_rng.randf_range(.55,1.3),"water":water})

func fire(u: Dictionary,target: int):
 if projectiles.size()>=projectile_budget(): return
 var torpedo: bool=u.kind==2 or (u.kind==0 and rng.randf()<.24)
 var start:=mount(u)
 if torpedo: start.y=waterline()+10.0
 else: start+=Vector2.from_angle(u.aim)*9.0
 var hit:=rng.randf()<.80
 var miss:=0.0 if hit else rng.randf_range(24.0,45.0)*(1.0 if rng.randf()<.5 else -1.0)
 var dest:=unit_point(units[target])
 projectiles.append({"a":start,"target":target,"end":dest,"miss":miss,"hit":hit,"torpedo":torpedo,"age":0.0,"life":clampf(absf(dest.x-start.x)/(185.0 if torpedo else 270.0),.45,1.75),"arc":0.0 if torpedo else rng.randf_range(28.0,49.0),"damage":rng.randf_range(24.0,34.0) if torpedo else rng.randf_range(15.0,24.0)})
 if not torpedo: add_effect("muzzle",start,18.0,.16)

func impact(p: Dictionary):
 var target:=units[int(p.target)]
 var x: float=clampf(target.x+float(p.miss),6.0,size.x-6.0)
 if p.hit and target.hp>0.0:
  hits+=1
  target.hp=maxf(0.0,target.hp-float(p.damage))
  var at:=unit_point(target)
  add_effect("blast",at,30.0 if target.hp>0.0 else 54.0,.64)
  scatter(at,false,6)
  if target.hp<=0.0:
   sinks+=1
   add_effect("splash",Vector2(x,waterline()),42.0,.78)
   scatter(Vector2(x,waterline()),true,8)
 else:
  var at:=Vector2(x,waterline())
  add_effect("splash",at,24.0,.58)
  scatter(at,true,6)

func advance_step(dt: float):
 # Fixed-step and seed-local; synthetic time is discarded on app resume.
 if dt<=0.0 or suspended: return
 clock+=dt
 for u in units:
  if u.hp<=0.0:
   u.sink=minf(ROUND_FADE,u.sink+dt)
   continue
  if ending>=0.0: continue
  u.x=move_toward(u.x,u.stop,SPEEDS[u.kind]*u.drift*dt)
  u.cool=maxf(0.0,u.cool-dt)
  var target:=closest_enemy(u)
  if target>=0 and u.x>=0.0 and u.x<=size.x:
   var dest:=unit_point(units[target])
   var angle: float=(dest-mount(u)).angle()
   u.aim=lerp_angle(u.aim,angle - .20*float(u.side),clampf(dt*5.0,0.0,1.0))
   if u.cool<=0.0 and absf(dest.x-u.x)<size.x*.67:
    fire(u,target)
    u.cool=rng.randf_range(1.45,2.6)
 for i in range(projectiles.size()-1,-1,-1):
  var p:=projectiles[i]
  p.age+=dt
  p.end=unit_point(units[int(p.target)])
  if p.age>=p.life:
   impact(p)
   projectiles.remove_at(i)
 for i in range(effects.size()-1,-1,-1):
  effects[i].age+=dt
  if effects[i].age>=effects[i].life: effects.remove_at(i)
 for i in range(particles.size()-1,-1,-1):
  var q:=particles[i]
  q.age+=dt
  q.p+=q.v*dt
  q.v+=Vector2(0.0,98.0 if q.water else -5.0)*dt
  if q.age>=q.life or (q.water and q.p.y>waterline()): particles.remove_at(i)
 if ending<0.0:
  var allies:=0
  var enemies:=0
  for u in units:
   if u.hp<=0.0: continue
   if u.side==1: allies+=1
   else: enemies+=1
  if allies==0 or enemies==0 or clock>=round_limit:
   ending=0.0
   end_reason="clear" if allies==0 or enemies==0 else "timeout"
 else:
  ending+=dt
  if ending>=ROUND_FADE:
   if end_reason=="timeout": timeout_restarts+=1
   else: clear_restarts+=1
   round_index+=1
   restart_round()

func shot_position(p: Dictionary,f: float) -> Vector2:
 var dest: Vector2=p.end+Vector2(p.miss,0.0)
 if p.torpedo: dest.y=waterline()+10.0
 var pos: Vector2=p.a.lerp(dest,f)
 pos.y-=sin(PI*f)*p.arc
 return pos

func draw_unit(u: Dictionary,alpha: float):
 var sinking: bool=u.hp<=0.0
 if sinking and u.sink>=ROUND_FADE: return
 var kind: int=u.kind
 var tex: Texture2D=textures.get(KINDS[kind]+("_enemy" if u.side==-1 else ""))
 if tex==null: return
 var w: float=WIDTHS[kind]
 var h:=w*float(tex.get_height())/float(tex.get_width())
 var y:=waterline()+(14.0 if kind==2 else 2.0)+sin(clock*2.0+u.x*.09)*.7
 var tint:=Color(.70,.90,.99,alpha) if u.side==1 else Color(1.0,.79,.74,alpha)
 if kind==2: tint.a*=.73
 if sinking:
  var fraction: float=clampf(u.sink/ROUND_FADE,0.0,1.0)
  y+=fraction*27.0
  tint.a*=1.0-fraction
  draw_set_transform(Vector2(u.x,y),u.side*fraction*.30)
  draw_texture_rect(tex,Rect2(-w*.5,-h,w,h),false,tint)
  draw_set_transform(Vector2.ZERO)
  return
 if kind!=2:
  var stern: float=u.x-u.side*w*.42
  for i in range(1 if economical() else 2):
   draw_line(Vector2(stern,y+i*2),Vector2(stern-u.side*(24.0+i*8),y+3+i*3),Color(.66,.92,.92,.35*alpha),1.0,true)
 draw_texture_rect(tex,Rect2(u.x-w*.5,y-h,w,h),false,tint)
 if kind!=2:
  var pivot:=mount(u)
  draw_line(pivot,pivot+Vector2.from_angle(u.aim)*10.0,Color(.79,.86,.9,alpha),1.8,true)
 if u.hp<u.max_hp*.55 and not reduced_effects:
  VISUAL.draw_fx(self,"smoke",Vector2(u.x,y-h*.55-10.0),29.0,Color(.45,.55,.64,.46*alpha))

func _draw():
 var area:=Rect2(Vector2.ZERO,size)
 var sea:=waterline()
 draw_rect(area,Color("0b2335"))
 SKY.draw_sky(self,area,sea,1,0.0,clock,low_power,reduced_effects,1.0,18.0)
 draw_rect(Rect2(0,sea,size.x,size.y-sea),Color("123b49"))
 draw_line(Vector2(0,sea),Vector2(size.x,sea),Color(.34,.68,.70,.62),1.0)
 SKY.draw_reflections(self,area,sea,clock,low_power,reduced_effects,1.8,5.0)
 var alpha:=smoothstep(0.0,.75,clock)
 if ending>=0.0: alpha*=1.0-smoothstep(.15,ROUND_FADE,ending)
 for u in units: draw_unit(u,alpha)
 for p in projectiles:
  var f: float=clampf(p.age/p.life,0.0,1.0)
  var at:=shot_position(p,f)
  var tail:=shot_position(p,maxf(0.0,f-(.13 if p.torpedo else .075)))
  var tint:=Color(.60,.94,1.0,alpha) if p.torpedo else Color(1.0,.79,.40,alpha)
  draw_line(tail,at,Color(tint,.60*alpha),2.0 if p.torpedo else 1.4,true)
  draw_circle(at,2.0,tint)
 for e in effects:
  var f: float=clampf(e.age/e.life,0.0,1.0)
  var opacity: float=alpha*(1.0-smoothstep(.35,1.0,f))
  var frame:=clampi(floori(f*4.0),0,3)
  var name: String=e.kind if e.kind=="muzzle" else "%s_%d"%[e.kind,frame]
  var tint:=Color(1,1,1,opacity)
  if not VISUAL.draw_fx(self,name,e.p,e.extent*(.75+.5*f),tint,e.kind=="splash"):
   draw_circle(e.p,e.extent*.20*(1.0-f),Color(1.0,.71,.37,opacity))
 for q in particles:
  var f: float=clampf(q.age/q.life,0.0,1.0)
  var tint:=Color(.64,.90,1.0,(1.0-f)*alpha) if q.water else Color(.97,.62,.32,(1.0-f)*alpha)
  draw_circle(q.p,1.2,tint)
