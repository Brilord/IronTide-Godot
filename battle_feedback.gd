extends RefCounted
## Presentation-only feedback. No calls to battle RNG, damage, or unit state.
## All counts and amplitudes are bounded; time is unscaled real frame time.
const L10N=preload("res://localization.gd")
const MAX_NUMBERS:=18
const MAX_FLASHES:=14
const MAX_MUZZLES:=24
const MAX_SHAKE:=5.0
const SHAKE_TIME:=.19
var numbers: Array[Dictionary]=[]
var flashes: Array[Dictionary]=[]
var muzzles: Array[Dictionary]=[]
var shake_left:=0.0
var shake_strength:=0.0
var clock:=0.0
var haptic_cooldown:=0.0
var haptic_requests:=0
var haptics_enabled:=true
var reduced_effects:=false
var low_power:=false
var suspended:=false

func configure(haptics: bool,reduced: bool,saver: bool):
 haptics_enabled=haptics
 reduced_effects=reduced
 low_power=saver
 if not visual_enabled(): clear_visuals()

func visual_enabled() -> bool:
 return not reduced_effects and not low_power

func haptics_allowed() -> bool:
 return haptics_enabled and not low_power and not suspended

func clear_visuals():
 numbers.clear()
 flashes.clear()
 muzzles.clear()
 shake_left=0.0
 shake_strength=0.0

func reset():
 clear_visuals()
 clock=0.0
 haptic_cooldown=0.0
 haptic_requests=0

func vibrate(ms: int, priority: bool=false):
 if not haptics_allowed() or (haptic_cooldown>0.0 and not priority): return
 haptic_cooldown=.30
 haptic_requests+=1
 if OS.has_feature("mobile"): Input.vibrate_handheld(clampi(ms,1,100))

func shake(strength: float):
 if not visual_enabled() or suspended: return
 shake_strength=maxf(shake_strength,clampf(strength,0.0,MAX_SHAKE))
 shake_left=SHAKE_TIME

func shake_offset() -> Vector2:
 if shake_left<=0.0 or not visual_enabled() or suspended: return Vector2.ZERO
 return Vector2(sin(clock*76.0),cos(clock*61.0)*.65)*shake_strength*(shake_left/SHAKE_TIME)

func blast(at: Vector2,size: float):
 if size<40.0 or suspended: return
 # Strong explosions only, not every individual machine gun tracer.
 vibrate(36)
 if not visual_enabled(): return
 shake(clampf(size*.055,1.8,MAX_SHAKE))
 flash(at, minf(38.0,size*.45), .16)

func flash(at: Vector2,radius: float,life: float):
 if not visual_enabled() or suspended or flashes.size()>=MAX_FLASHES: return
 flashes.append({"at":at,"radius":radius,"left":life,"life":life})

func hit(at: Vector2,amount: float,enemy: bool,harbor: bool=false):
 if amount<=0.0 or suspended: return
 if harbor:
  if amount>=30.0: vibrate(26)
  shake(clampf(amount/60.0,1.2,3.8))
  flash(at,32.0,.16)
 elif amount>=35.0: flash(at,14.0,.12)
 if not visual_enabled() or amount<35.0 or numbers.size()>=MAX_NUMBERS: return
 numbers.append({"at":at,"amount":roundi(amount),"enemy":enemy,"left":.72,"life":.72})

func muzzle(at: Vector2,dir: Vector2):
 if not visual_enabled() or suspended or muzzles.size()>=MAX_MUZZLES: return
 muzzles.append({"at":at,"dir":dir,"left":.07,"life":.07})

func tick(dt: float):
 if suspended: return
 dt=clampf(dt,0.0,.10)
 clock+=dt
 haptic_cooldown=maxf(0.0,haptic_cooldown-dt)
 if not visual_enabled():
  clear_visuals()
  return
 shake_left=maxf(0.0,shake_left-dt)
 if shake_left==0.0: shake_strength=0.0
 for group in [numbers,flashes,muzzles]:
  for e in group: e.left-=dt
  # Remove expired objects in place; never allocate beyond the caps.
  for i in range(group.size()-1,-1,-1):
   if group[i].left<=0.0: group.remove_at(i)

func busy() -> bool:
 return shake_left>0.0 or not numbers.is_empty() or not flashes.is_empty() or not muzzles.is_empty()

func draw(canvas: CanvasItem, left: float,right: float):
 if not visual_enabled(): return
 for e in flashes:
  if e.at.x<left or e.at.x>right: continue
  var alpha: float=clampf(e.left/e.life,0.0,1.0)
  canvas.draw_circle(e.at,e.radius,Color(1.0,.82,.52,alpha*.15))
  canvas.draw_arc(e.at,e.radius*(1.3-alpha*.3),0.0,TAU,20,Color(1.0,.93,.7,alpha*.52),1.25,true)
 for e in muzzles:
  if e.at.x<left or e.at.x>right: continue
  var alpha: float=clampf(e.left/e.life,0.0,1.0)
  canvas.draw_circle(e.at,3.0+3.0*alpha,Color(1.0,.78,.36,alpha*.68))
  canvas.draw_line(e.at,e.at+e.dir*9.0,Color(1.0,.92,.65,alpha*.85),2.0,true)
 for e in numbers:
  if e.at.x<left or e.at.x>right: continue
  var alpha: float=clampf(e.left/e.life,0.0,1.0)
  var pos: Vector2=e.at+Vector2(-23,-10-34.0*(1.0-alpha))
  var text: String="-%d"%e.amount
  var tint:=Color(.99,.84,.53,alpha) if e.enemy else Color(1.0,.70,.63,alpha)
  canvas.draw_string_outline(L10N.font(),pos,text,HORIZONTAL_ALIGNMENT_CENTER,46,15,3,Color(.04,.08,.1,alpha*.8))
  canvas.draw_string(L10N.font(),pos,text,HORIZONTAL_ALIGNMENT_CENTER,46,15,tint)
