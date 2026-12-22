extends Control
const L10N=preload("res://localization.gd")
## Side-view, looping examples of fictional game roles. Tap to replay.
const LENGTH := 5.2
const SIZE := Vector2(580.0, 305.0)
const SKY := Color("c8e9f5")
const CYAN := Color("84e2e6")
const GOLD := Color("f2c982")
const SUB_INK := Color(.02,.14,.22,.69)
const SEA_LEVEL := 180.0
const SHIP_ART = preload("res://ship_art.gd")
var hull_skin: Dictionary = {}
var foe_skin: Dictionary = {}
var shallow := false
const MODE_NAMES := ["SURFACE FIRE","SONAR SCREEN","SUBMERGED ATTACK","AIR INTERCEPTION","FLEET SUPPORT","BOMBING RUN","CARRIER SORTIE","AERIAL TORPEDO"]
const MODE_NOTES := ["Keeps pressure on surface ships.","Reveals a submerged contact for the fleet.","Slips below the surface and fires from cover.","Intercepts incoming aircraft and protects the fleet.","Patches damaged hulls while the fleet advances.","Drops a payload and turns back to rearm.","Launches an aircraft to extend the fleet’s reach.","Drops to the water, then runs toward a surface ship."]

var clock := 0.0
var hull: Texture2D
var foe: Texture2D
var wing: Texture2D
var seascape: Texture2D=preload("res://assets/sea_v10.webp")
var hull_name := L10N.t("Fleet unit")
var lane := 0
var mode := 0
var is_dive := false

func setup(ship_kind: int, data: Dictionary) -> void:
 hull_name=L10N.t(str(data.get("name","Fleet unit")))
 lane=int(data.get("lane",0))
 is_dive=ship_kind==15
 shallow=ship_kind==19
 mouse_filter=Control.MOUSE_FILTER_STOP
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 tooltip_text=L10N.t("Tap to replay")
 mode=0
 if ship_kind==21: mode=7
 elif ship_kind in [2,8,10]: mode=1
 elif ship_kind in [6,7,11]: mode=2
 elif ship_kind in [9,13,18,20]: mode=3
 elif ship_kind==12: mode=4
 elif ship_kind in [14,15]: mode=5
 elif ship_kind==5: mode=6
 hull=art(str(data.get("art","patrol")))
 var examples := ["patrol_enemy","submarine_enemy","cruiser_enemy","bomber_enemy","destroyer","monitor_enemy","torpedo_boat_enemy","destroyer_enemy"]
 foe=art(examples[mode])
 if lane==0: hull_skin=SHIP_ART.prepare(hull.resource_path,hull,false)
 if mode not in [1,3]: foe_skin=SHIP_ART.prepare(foe.resource_path,foe,examples[mode].ends_with("_enemy"))
 wing=art("fighter")
 clock=0.0
 queue_redraw()

func art(name: String) -> Texture2D:
 var path := "res://assets/%s.png"%name
 if ResourceLoader.exists("res://assets/visual_pack/fleet/%s.png"%name): path="res://assets/visual_pack/fleet/%s.png"%name
 if not ResourceLoader.exists(path): path="res://assets/%s.svg"%name
 return load(path) as Texture2D if ResourceLoader.exists(path) else null

func _gui_input(event: InputEvent) -> void:
 if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
  clock=0.0
  queue_redraw()
  accept_event()

func _process(delta: float) -> void:
 if not is_visible_in_tree(): return
 clock=fposmod(clock+delta,LENGTH)
 queue_redraw()

func _draw() -> void:
 if size.x<1.0 or size.y<1.0: return
 draw_set_transform(Vector2.ZERO,0.0,size/SIZE)
 draw_rect(Rect2(Vector2.ZERO,SIZE),Color("0b2132"))
 draw_texture_rect(seascape,Rect2(0,47,580,207),false,Color(.77,.87,.94))
 draw_rect(Rect2(0,SEA_LEVEL,580,63),SUB_INK)
 draw_line(Vector2(0,SEA_LEVEL),Vector2(580,SEA_LEVEL),Color(.87,.96,1.0,.31),1.2)
 for i in range(16):
  var x: float=fposmod(i*87.0-clock*(8+i%3*5),600.0)-14.0
  var y: float=185.0+(i*17)%48
  draw_line(Vector2(x,y),Vector2(x+9+i%5*3,y),Color(.72,.92,1.0,.12))
 var fx: float=442.0+sin(clock*.95)*10.0
 var fy: float=SEA_LEVEL
 if mode==1: fy=228.0
 if mode==3: fy=110.0
 var hx: float=127.0+sin(clock*.74)*19.0
 var hy: float=SEA_LEVEL
 if lane==1: hy=lerpf(SEA_LEVEL+18.0,SEA_LEVEL+45.0,smoothstep(.18,1.6,clock))
 elif lane==2: hy=112.0+sin(clock*1.6)*4.0
 if mode in [5,6] or lane==2:
  if mode in [5,7]: hx=lerpf(82.0,430.0,smoothstep(0.0,4.67,clock))
  if is_dive: hy+=38.0*smoothstep(.85,2.6,clock)*(1.0-smoothstep(2.7,4.1,clock))
 var ally_pos:=Vector2(hx,hy)
 var foe_pos:=Vector2(fx,fy)
 match mode:
  0: shot(ally_pos+Vector2(38,-19),foe_pos+Vector2(-10,-8),true,clock-1.5,GOLD)
  1:
   var wave: float=fposmod(clock+.1,1.73)/1.73
   var origin:=ally_pos+Vector2(22,4)
   draw_arc(origin,12.0+wave*86.0,.16,1.51,36,Color(CYAN,.56*(1-wave)),1.3,true)
   draw_arc(origin,8.0+wave*75.0,.16,1.51,36,Color(CYAN,.25*(1-wave)),1.0,true)
  2:
   var t: float=clampf((clock-1.5)/1.45,0,1)
   if clock>1.49 and t<1:
    var origin:=ally_pos+Vector2(46,0 if lane==1 else 16)
    var tip:=origin.lerp(foe_pos+Vector2(0,8),t)
    draw_line(tip-Vector2(61,0),tip,Color(.74,.96,1.0,.55),2.2,true)
    draw_circle(tip,3.2,CYAN)
   spark(foe_pos+Vector2(0,4),clock-2.95,Color(.71,.92,1.0))
  3:
   for i in range(3):
    shot(ally_pos+Vector2(42,-19),foe_pos+Vector2(-13-i*10,-10),false,clock-1.4-i*.14,CYAN)
  4:
   var t: float=smoothstep(.6,4.33,clock)
   draw_rect(Rect2(foe_pos+Vector2(-32,-63),Vector2(64,5)),Color(.02,.10,.11,.82))
   draw_rect(Rect2(foe_pos+Vector2(-32,-63),Vector2(64*lerpf(.26,.92,t),5)),Color("a0e4bc"))
   if clock>.6 and clock<4.4:
    var a:=ally_pos+Vector2(48,-13)
    var b:=foe_pos+Vector2(-45,-13)
    draw_line(a,b,Color(.53,.94,.68,.28),1.0,true)
    for i in range(3):
     var pulse: float=fposmod((clock-.6)*.85+i/3.0,1.0)
     draw_circle(a.lerp(b,pulse),2.4,Color("a0e4bc"))
  5:
   for i in range(1 if is_dive else 3):
    drop(fx-39.0+i*17.0,hy-10.0,fy-3.0,clock-(2.1+i*.17))
  6:
   var t: float=smoothstep(1.0,4.2,clock)
   if clock>1.0:
    var pos:=ally_pos.lerp(foe_pos,t)+Vector2(22.0,-30.0-sin(t*PI)*72.0)
    paint(wing,pos,69)
    if t>.60: drop(fx-12,fy-68,fy-2,clock-3.0)
  7:
   if clock>2.0 and clock<3.75:
    var t: float=clampf((clock-2.0)/1.75,0,1)
    var entry=Vector2(283.0,SEA_LEVEL+6)
    var tip: Vector2=Vector2(255.0,117.0).lerp(entry,t/.28) if t<.28 else entry.lerp(foe_pos+Vector2(0,7),(t-.28)/.72)
    draw_circle(tip,3.2,CYAN)
    if t>.28: draw_line(tip-Vector2(29,0),tip,Color(.74,.96,1.0,.54),2.2,true)
   spark(foe_pos+Vector2(0,5),clock-3.75,CYAN)

 if mode==1:
  var glow: float=smoothstep(1.5,1.9,clock)
  paint(foe,foe_pos,138,Color(.51,.81,1.0,lerpf(.12,.85,glow)))
  if glow>.01:
   var edge:=Color(CYAN,glow*.65)
   draw_arc(foe_pos-Vector2(0,17),75,2.55,3.20,14,edge,1.1,true)
   draw_arc(foe_pos-Vector2(0,17),75,-.08,.54,14,edge,1.1,true)
 elif not foe_skin.is_empty(): draw_water_ship(foe_skin,foe_pos.x,135,-1,false)
 else: paint(foe,foe_pos,120)
 var width: float=154.0 if mode in [4,6] else (122.0 if lane==2 else 145.0)
 if lane==0: draw_water_ship(hull_skin,ally_pos.x,width,1,shallow)
 else: paint(hull,ally_pos,width,Color(.67,.85,1.0,.91) if lane==1 else Color.WHITE)
 if mode==4 and clock>.64 and clock<4.3:
  draw_string(L10N.font(),foe_pos+Vector2(-39,-70),L10N.t("REPAIRING"),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("a0e4bc"))
 draw_rect(Rect2(0,0,580,47),Color("102a3e"))
 draw_rect(Rect2(0,245,580,60),Color("102a3e"))
 draw_rect(Rect2(Vector2.ZERO,SIZE),Color("44768a"),false,1.2)
 draw_line(Vector2(0,47),Vector2(580,47),Color("426e81"))
 draw_rect(Rect2(17,60,5,5),CYAN)
 draw_string(L10N.font(),Vector2(29,66),L10N.t("DEMONSTRATION"),HORIZONTAL_ALIGNMENT_LEFT,-1,12,SKY)
 draw_string(L10N.font(),Vector2(17,31),hull_name,HORIZONTAL_ALIGNMENT_LEFT,-1,24,SKY)
 draw_string(L10N.font(),Vector2(373,29),L10N.t(MODE_NAMES[mode]),HORIZONTAL_ALIGNMENT_RIGHT,188,13,GOLD)
 draw_string(L10N.font(),Vector2(17,270),L10N.t(MODE_NOTES[mode]),HORIZONTAL_ALIGNMENT_LEFT,-1,14,SKY)
 draw_string(L10N.font(),Vector2(415,271),L10N.t("Tap to replay"),HORIZONTAL_ALIGNMENT_RIGHT,147,12,Color(.62,.8,.88))
 draw_rect(Rect2(17,287,546,2),Color("315367"))
 draw_rect(Rect2(17,287,546*clock/LENGTH,2),CYAN)
 draw_set_transform(Vector2.ZERO)

func paint(image: Texture2D,pos: Vector2,width: float,tint: Color=Color.WHITE) -> void:
 if image==null: return
 var height: float=width*float(image.get_height())/float(image.get_width())
 draw_texture_rect(image,Rect2(pos.x-width*.5,pos.y-height,width,height),false,tint)

func draw_water_ship(skin: Dictionary,x: float,width: float,direction: int,is_shallow: bool):
 var y: float=SHIP_ART.anchor(skin,width,SEA_LEVEL,SHIP_ART.motion(x,clock,false),is_shallow)
 SHIP_ART.draw_surface(self,skin,Vector2(x,y),width,SEA_LEVEL,direction,false,.34,clock,false)

func shot(a: Vector2,b: Vector2,curved: bool,t: float,hue: Color) -> void:
 if t<0: return
 if t>=1.0:
  spark(b,t-1.0,hue)
  return
 var nose:=a.lerp(b,t)
 var tail:=a.lerp(b,maxf(0.0,t-.10))
 if curved:
  nose.y-=sin(t*PI)*27.0
  tail.y-=sin(maxf(0.0,t-.1)*PI)*27.0
 draw_line(tail,nose,Color(hue,.68),2,true)
 draw_circle(nose,2.7,hue)
 if t<.13: draw_circle(a,5.6*(1.0-t/.14),Color(hue,.6))

func spark(pos: Vector2,t: float,hue: Color) -> void:
 if t<0 or t>.67: return
 var q:=clampf(1.0-t/.67,0,1)
 draw_circle(pos,3+t*16,Color(hue,q*.56))
 for i in range(8):
  var end:=pos+Vector2.from_angle(i*.8)*(t*(22+i%2*7))
  draw_line(pos,end,Color(hue,q*.50),1.1,true)

func drop(x: float,from_y: float,to_y: float,t: float) -> void:
 if t<0: return
 if t>=.64:
  spark(Vector2(x,to_y),t-.64,GOLD)
  return
 var amount: float=pow(t/.64,1.5)
 var pos:=Vector2(x-27.0*(1.0-amount),lerpf(from_y,to_y,amount))
 draw_line(pos-Vector2(3,11),pos,Color(GOLD,.70),1.6,true)
 draw_circle(pos,2.6,GOLD)
