extends RefCounted
const L10N=preload("res://localization.gd")
## Paint the battlefield using the current read-only session state.
const FIRE=preload("res://battle_fire.gd")
const INSPECT=preload("res://unit_inspector.gd")
const HARBOR_CONTROLS=preload("res://harbor_controls.gd")
const WRECKS=preload("res://wreck_effects.gd")
const MYSTIC=preload("res://mystic_backdrop.gd")

static func sprite(canvas: Node2D,battle,key: String,side: int,x: float,y: float,width: float,tint: Color=Color.WHITE,reverse: bool=false):
 var tex: Texture2D=battle.textures[key+("_enemy" if side==-1 else "")]
 var h: float=width*float(tex.get_height())/float(tex.get_width())
 if reverse:
  canvas.draw_set_transform(Vector2(x-battle.camera_x,y)+battle.feedback.shake_offset(),0.0,Vector2(-1,1))
  canvas.draw_texture_rect(tex,Rect2(-width/2,-h,width,h),false,tint)
  canvas.draw_set_transform(Vector2(-battle.camera_x,0)+battle.feedback.shake_offset())
 else:
  canvas.draw_texture_rect(tex,Rect2(x-width/2,y-h,width,h),false,tint)

static func hp_bar(canvas: Node2D,battle,x: float,y: float,w: float,ratio: float,side: int):
 canvas.draw_rect(Rect2(x-w/2-1,y-1,w+2,5),Color(.035,.09,.125,.87))
 canvas.draw_rect(Rect2(x-w/2,y,w*clampf(ratio,0,1),3),battle.UI.TEAL if side==1 else Color("db8d7b"))

static func draw_seascape(canvas: Node2D,battle):
 var regular:=Rect2(-5-battle.camera_x*.037,64,battle.W+66,390)
 var region_name: String=battle.VISUAL.region(battle.stage)
 var region: Texture2D=battle.VISUAL.texture("seas/"+region_name,"webp")
 var night: Texture2D=battle.VISUAL.texture("seas/night","webp")
 var generated_rect: Rect2=battle.VISUAL.seascape_rect(region,region_name,battle.camera_x,battle.W,battle.SEA) if region!=null else regular
 match battle.weather:
  1:
   if night!=null: canvas.draw_texture_rect(night,battle.VISUAL.seascape_rect(night,"night",battle.camera_x,battle.W,battle.SEA),false)
   else: canvas.draw_texture_rect(battle.NIGHT_SEA,battle.sea_plate_rect(battle.NIGHT_HORIZON,battle.camera_x),false)
   var dawn: float=battle.dawn_progress(battle.elapsed)
   if dawn>0.0: canvas.draw_texture_rect(region if region!=null else battle.textures.background,generated_rect if region!=null else regular,false,Color(1,1,1,dawn))
  3:
   canvas.draw_texture_rect(battle.STORM_SEA,battle.sea_plate_rect(battle.STORM_HORIZON,battle.camera_x),false)
  _:
   canvas.draw_texture_rect(region if region!=null else battle.textures.background,generated_rect if region!=null else regular,false)

static func draw_frame(canvas: Node2D,battle):
 if not battle.textures.has("background"): return
 draw_background(canvas,battle)
 canvas.draw_set_transform(Vector2(-battle.camera_x,0)+battle.feedback.shake_offset())
 battle.atmosphere.draw_water(canvas,battle.camera_x-120.0,battle.camera_x+battle.W+120.0)
 battle.polish.draw_water(canvas,battle.camera_x-120.0,battle.camera_x+battle.W+120.0)
 battle.shot_art.draw(canvas,battle.camera_x-105.0,battle.camera_x+battle.W+105.0)
 # Draw trajectories behind hull silhouettes and the effects layer above them.
 draw_projectiles(canvas,battle)
 draw_harbors(canvas,battle)
 draw_fleets(canvas,battle)
 draw_battle_effects(canvas,battle)
 battle.polish.draw_air(canvas,battle.camera_x-100.0,battle.camera_x+battle.W+100.0,battle.SEA)
 battle.feedback.draw(canvas,battle.camera_x-80.0,battle.camera_x+battle.W+80.0)
 HARBOR_CONTROLS.draw_selection(canvas,battle)
 # The tactical overview stays aligned with the safe-area HUD, not the shake.
 canvas.draw_set_transform_matrix(battle.ui_layer.transform if is_instance_valid(battle.ui_layer) else Transform2D.IDENTITY)
 battle.polish.draw_banner(canvas,battle.W)
 draw_tactical_map(canvas,battle)
 canvas.draw_set_transform(Vector2.ZERO)

static func draw_background(canvas: Node2D,battle):
 canvas.draw_rect(Rect2(0,0,battle.W,648),battle.UI.INK)
 draw_seascape(canvas,battle)
 # Screen-space accents are behind weather, water, ships and HUD. The
 # protected lane and tactical map receive no bright aurora or motes.
 var sky_time: float=0.0 if battle.reduced_effects else battle.elapsed
 if battle.low_power: sky_time=floorf(sky_time*30.0)/30.0
 MYSTIC.draw_sky(canvas,Rect2(0,64,battle.W,336),battle.SEA,battle.weather,battle.dawn_progress(battle.elapsed),sky_time,battle.low_power,battle.reduced_effects,.72)
 if battle.weather==2:
  canvas.draw_rect(Rect2(0,64,battle.W,390),Color(.68,.80,.83,.46))
  canvas.draw_rect(Rect2(0,250,battle.W,82),Color(.81,.90,.89,.15))
 if battle.weather==3 and not battle.reduced_effects:
  for i in range(26 if battle.low_power else 55):
   var rx=fposmod(i*91.0+battle.elapsed*85,battle.W)
   var ry=64+fposmod(i*71.0+battle.elapsed*180,322)
   canvas.draw_line(Vector2(rx,ry),Vector2(rx-7,ry+17),Color(0.8,0.87,1.0,0.22),1)
 draw_sea(canvas,battle)
 MYSTIC.draw_reflections(canvas,Rect2(0,64,battle.W,336),battle.SEA,sky_time,battle.low_power,battle.reduced_effects,.48 if battle.weather in [2,3] else .75)

static func draw_harbors(canvas: Node2D,battle):
 for k in range(3):
  for j in range(battle.defense_counts[k]):
   sprite(canvas,battle,"turret",1,105+k*32+j*14,battle.SEA+(22 if k==2 else -12-k*4),30)
 if battle.mission==battle.OBJ.CONVOY and absf(battle.OBJ.CONVOY_EXIT-battle.camera_x-battle.W*.5)<battle.W*.72:
  canvas.draw_line(Vector2(battle.OBJ.CONVOY_EXIT,battle.SEA-37),Vector2(battle.OBJ.CONVOY_EXIT,battle.SEA+24),Color(.53,.94,.66,.71),2)
  canvas.draw_string(L10N.font(),Vector2(battle.OBJ.CONVOY_EXIT-42,battle.SEA-43),L10N.t("EXTRACT"),HORIZONTAL_ALIGNMENT_CENTER,84,13,Color("c4f6cd"))
 if battle.mission==battle.OBJ.REPAIR and battle.camera_x<battle.OBJ.REPAIR_LINE+160:
  canvas.draw_line(Vector2(0,battle.SEA+23),Vector2(battle.OBJ.REPAIR_LINE,battle.SEA+23),Color(.95,.64,.31,.64),1.8,true)
  canvas.draw_line(Vector2(battle.OBJ.REPAIR_LINE,battle.SEA-20),Vector2(battle.OBJ.REPAIR_LINE,battle.SEA+23),Color(.95,.64,.31,.78),2)
  canvas.draw_string(L10N.font(),Vector2(battle.OBJ.REPAIR_LINE-75,battle.SEA-26),L10N.t("REPAIR ZONE"),HORIZONTAL_ALIGNMENT_CENTER,150,13,Color("f8ce83"))
 for side in [1,-1]:
  var x: float=90.0 if side==1 else battle.FIELD-90.0
  canvas.draw_rect(Rect2(x-90,battle.SEA-6,180,34),Color("263f4b") if side==1 else Color("5e424a"))
  var level: int=battle.VISUAL.harbor_level(battle.harbor_progress[5]) if side==1 else clampi(1+floori(float(battle.stage-1)/20.0),1,5)
  var health: float=battle.home_hp/battle.max_home() if side==1 else battle.enemy_hp/battle.max_enemy()
  if not battle.VISUAL.draw_harbor(canvas,level,side==-1,health<.28,x,battle.SEA-5,175): sprite(canvas,battle,"base",side,x,battle.SEA-5,175)
  if side==1: battle.HARBOR.draw(canvas,battle.SEA,battle.harbor_progress,1.0-battle.home_hp/battle.max_home(),battle.elapsed)
  hp_bar(canvas,battle,x,battle.SEA-122,145,battle.home_hp/battle.max_home() if side==1 else battle.enemy_hp/battle.max_enemy(),side)
  if side==-1 and battle.boss_state==1 and battle.mission==battle.OBJ.SIEGE and not battle.survival:
   canvas.draw_string(L10N.font(),Vector2(x-79,battle.SEA-132),L10N.t("HARBOR SHIELDED"),HORIZONTAL_ALIGNMENT_CENTER,158,12,Color("f6c77b"))
 for i in range(battle.turrets):
  var build=clampf(battle.turret_progress-i,0.0,1.0)
  if build>0: sprite(canvas,battle,"turret",1,46+i*22,battle.SEA-13-14*build,38+7*build)

static func draw_fleets(canvas: Node2D,battle):
 for u in battle.units:
  if u.x<battle.camera_x-250 or u.x>battle.camera_x+battle.W+250: continue
  var d: Dictionary=battle.DATA[u.kind]
  if not battle.contact_visible(u): continue
  var width: float=battle.hull_width(u)
  var y: float=u.visual_y
  var reversed_surface: bool=d.lane==0 and u.heading!=u.side and u.kind!=battle.TRANSPORT
  if battle.is_bomber(u.kind):
   var facing: int=u.side if u.run!=2 else -u.side
   var trail_start=Vector2(u.x-width*0.28*facing,y-width*.12)
   for i in range(2):
    var trail_end: Vector2=trail_start-Vector2(facing*(29+i*18),i*4+3)
    canvas.draw_line(trail_start+Vector2(0,i*3),trail_end,Color(.81,.91,.97,.23-i*.06),1.2,true)
  var tint=Color.WHITE if u.side==1 else Color(1.0,.81,.76)
  if battle.is_submerged(u):
   tint=Color(0.53,0.82,1.0,0.68 if u.detected else 0.40)
   if u.side==-1:
    # Enemy silhouettes approach the water's hue; sonar brackets remain legible.
    canvas.draw_arc(Vector2(u.x,y-9),width*0.50+3,PI*0.07,PI*0.25,10,Color(0.45,0.90,1.0,0.76),1.4,true)
    canvas.draw_arc(Vector2(u.x,y-9),width*0.50+3,PI*0.75,PI*0.93,10,Color(0.45,0.90,1.0,0.76),1.4,true)
  if d.lane==0:
   var hp_fraction: float=clampf(u.hp/u.max_hp,0.0,1.0)
   tint=tint.lerp(Color(.66,.58,.53),clampf((.8-hp_fraction)*.85,0.0,.52))
   battle.SHIP_ART.draw_surface(canvas,battle.skin_for(u.kind,u.side),Vector2(u.x,y),width,battle.SEA,u.heading,reversed_surface,u.wake,0.0 if battle.reduced_effects else battle.elapsed,battle.low_power or battle.reduced_effects,tint)
  else:
   sprite(canvas,battle,d.art,u.side,u.x,y,width,tint,battle.is_bomber(u.kind) and u.run==2)
  if d.lane==0 and u.hp/u.max_hp<.5:
   var severity: float=clampf((.5-u.hp/u.max_hp)*2.0,0.0,1.0)
   battle.VISUAL.draw_fx(canvas,"scorch",Vector2(u.x-width*.08,battle.SEA-10),width*.23,Color(1,1,1,.20+severity*.40))
   if severity>.55 and not battle.low_power and not battle.reduced_effects:
    battle.VISUAL.draw_fx(canvas,"smoke",Vector2(u.x-width*.08,battle.SEA-22),width*.35,Color(1,1,1,.32),true)
  if d.lane==0 and u.side==1 and u.kind!=battle.TRANSPORT:
   if u.returning or (battle.should_return(u) and u.x<=battle.DOCK_RADIUS and battle.NAV.ratio(u)<.85):
    var report: String=L10N.t("REPAIRING") if u.x<=battle.DOCK_RADIUS and u.quiet>1.55 else L10N.t("RETURNING")
    canvas.draw_string(L10N.font(),Vector2(u.x-39,y+17),report,HORIZONTAL_ALIGNMENT_CENTER,78,10,Color("f4ce88"))
   elif u.condition>.49:
    canvas.draw_circle(Vector2(u.x+width*.32,y-8),2.65,Color("fbc172"))
  if battle.is_bomber(u.kind) and not battle.simple_controls:
   var marker: Color=Color("f2b273") if u.side==-1 else Color("a8d6ef")
   var tag: String=L10N.t("EGRESS") if u.run==2 else (L10N.t("AWAY") if u.run==1 else battle.HULL_CODE[u.kind])
   canvas.draw_string(L10N.font(),Vector2(u.x-24,y+15),tag,HORIZONTAL_ALIGNMENT_CENTER,48,10,marker)
  if d.lane==0 and width>=85.0 and not battle.simple_controls:
   var hull_label: String = battle.HULL_CODE[u.kind]
   var label_pos=Vector2(u.x+u.side*width*0.24-8,battle.SEA-5)
   canvas.draw_string(L10N.font(),label_pos,hull_label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("c7d5dc") if u.side==1 else Color("ffc0ad"))
  if u.kind==battle.SUPPORT_KIND and u.get("repair_target") is Vector2:
   var end: Vector2=u.repair_target
   var pulse: Vector2=Vector2(u.x,y-13).lerp(end,fposmod(battle.elapsed*3.2,1.0))
   canvas.draw_circle(pulse,3.0,Color("8febbd"))
  if d.lane==0 and not reversed_surface and u.kind not in [5,battle.SUPPORT_KIND,11,battle.TRANSPORT]:
   var pivot: Vector2=battle.weapon_mount(u)
   var gun_tint:=Color("515c63").lerp(Color("3a2925"),clampf(u.condition,0.0,1.0))
   canvas.draw_circle(pivot,clampf(width*0.028,2.0,4.5),gun_tint)
   var barrel: Vector2=pivot+Vector2.from_angle(u.aim)*battle.barrel_length(u,battle.FX_SHELL)
   canvas.draw_line(pivot,barrel,gun_tint.darkened(.22),3.5,true)
   canvas.draw_line(pivot-Vector2(0,1),barrel-Vector2(0,1),gun_tint.lightened(.35),1.2,true)
   canvas.draw_circle(barrel,1.4,gun_tint.lightened(.45))
   if u.condition>.62 and u.hp/u.max_hp<.55:
    battle.VISUAL.draw_fx(canvas,"scorch",pivot,width*.12,Color(1,1,1,.56))
  var tex: Texture2D=battle.textures[d.art]
  var h: float=width*tex.get_height()/float(tex.get_width())
  if not battle.simple_controls or u.hp<u.max_hp-.01 or u.boss:
   hp_bar(canvas,battle,u.x,y-h-7,width*0.75,u.hp/u.max_hp,u.side)
  INSPECT.draw(canvas,battle,u)
  if u.boss:
   var pennant: Color=Color(battle.CLASSIC.BOSSES[battle.classic_index].theme) if battle.classic_index>=0 else Color("ef9c8c")
   canvas.draw_string(L10N.font(),Vector2(u.x-90,y-h-13),battle.boss_name.to_upper() if battle.classic_index>=0 else L10N.t("FLAGSHIP"),HORIZONTAL_ALIGNMENT_CENTER,180,14,pennant)

static func draw_battle_effects(canvas: Node2D,battle):
 if not battle.sinking.is_empty(): WRECKS.draw(canvas,battle,battle.sinking)
 for wreck in battle.wrecks: WRECKS.draw(canvas,battle,wreck)
 for f in battle.flights:
  var t: float=clampf(f.time/1.5,0,1)
  if f.time>1.5: t=1.0-clampf((f.time-1.5)/1.5,0,1)
  var pos: Vector2=f.origin.lerp(Vector2(f.target_pos.x,battle.SEA-145),t)-Vector2(0,sin(t*PI)*40)
  sprite(canvas,battle,"fighter",f.side if f.time<1.5 else -f.side,pos.x,pos.y,46)
 for glow in battle.muzzle_glows:
  if glow.p.x<battle.camera_x-30 or glow.p.x>battle.camera_x+battle.W+30: continue
  var pulse: float=fposmod(glow.life,0.038)/0.038
  if pulse>0.55:
   if not battle.VISUAL.draw_fx(canvas,"muzzle",glow.p,12.0,Color(1,1,1,pulse)): canvas.draw_line(glow.p,glow.p+glow.dir*(2+4*pulse),Color(1.0,0.73,0.30,pulse),2,true)
 FIRE.draw(canvas,battle)
 battle.atmosphere.draw_air(canvas,battle.camera_x-100.0,battle.camera_x+battle.W+100.0)
 for e in battle.effects:
  if e.p.x<battle.camera_x-100 or e.p.x>battle.camera_x+battle.W+100: continue
  var f: float=e.life/e.max
  if e.kind==battle.FX_SPLASH:
   var frame: int=clampi(floori((1.0-f)*4.0),0,3)
   battle.VISUAL.draw_fx(canvas,"splash_%d"%frame,Vector2(e.p.x,battle.SEA+2),e.size*(1.0+(1.0-f)*1.2),Color(1,1,1,minf(1.0,f*2.0)),true)
   var radius: float=e.size*(.2+(1.0-f)*.3)
   canvas.draw_line(Vector2(e.p.x-radius,battle.SEA),Vector2(e.p.x+radius,battle.SEA),Color(.90,.97,1.0,f*.32),1.0,true)
  elif e.kind==battle.FX_DECK_BLAST:
   var frame: int=clampi(floori((1.0-f)*4.0),0,3)
   if battle.VISUAL.draw_fx(canvas,"blast_%d"%frame,e.p,e.size*(1.3+(1.0-f)*1.1),Color(1,1,1,minf(1.0,f*2.2))): continue
   canvas.draw_circle(e.p,e.size*sqrt(f)*.6,Color(1.0,.43,.10,pow(f,1.8)*.83))
   canvas.draw_circle(e.p,e.size*f*.27,Color(1.0,.82,.47,f*f))
  elif e.kind==battle.FX_MACHINE_GUN:
   canvas.draw_line(e.p-Vector2(e.size,3)*f,e.p+Vector2(e.size,3)*f,Color(1.0,0.86,0.48,f),1.25,true)
  elif e.kind in [battle.FX_TORPEDO, battle.FX_DEPTH]:
   canvas.draw_arc(e.p,e.size*(1.0-f*0.65),0.0,TAU,12,Color(0.61,0.89,1.0,f),1.6)
   canvas.draw_line(e.p,e.p-Vector2(-4,(1-f)*15),Color(0.63,0.9,1.0,f),2)
  elif e.kind==battle.FX_FLAK:
   for k in range(5):
    var ray=Vector2.from_angle(k*TAU/5.0)*e.size
    canvas.draw_line(e.p+ray*(1.0-f),e.p+ray*(1.3-f),Color(0.82,0.93,1.0,f),1.2)
  else:
   canvas.draw_circle(e.p,e.size*(1.0-f*0.4),Color(0.19,0.19,0.19,f*0.45))
   canvas.draw_circle(e.p,e.size*f*0.6,Color(1.0,0.43,0.08,f))

 battle.atmosphere.draw_shocks(canvas,battle.camera_x-150.0,battle.camera_x+battle.W+150.0)

static func draw_tactical_map(canvas: Node2D,battle):
 # Tactical overview, fixed to screen, independent of battlefield scrolling.
 canvas.draw_rect(Rect2(0,400,battle.W,60),Color(.025,.075,.115,.90))
 canvas.draw_rect(Rect2(121,400,910,9),Color("243e4e"))
 if battle.mission==battle.OBJ.CONVOY:
  canvas.draw_rect(Rect2(121+battle.OBJ.CONVOY_EXIT/battle.FIELD*910,400,3,10),Color("a1eda8"))
 elif battle.mission==battle.OBJ.REPAIR:
  canvas.draw_rect(Rect2(121,400,battle.OBJ.REPAIR_LINE/battle.FIELD*910,10),Color(.86,.55,.23,.42))
 for u in battle.units:
  if not battle.contact_visible(u): continue
  var dot_color: Color=battle.UI.TEAL if u.side==1 else Color("f49c85")
  if u.kind==battle.TRANSPORT: dot_color=Color("9ee79d")
  elif u.side==1 and u.returning: dot_color=battle.UI.GOLD
  if battle.is_submerged(u): dot_color=Color("78ddf5") if u.side==-1 else Color("7aacc6")
  canvas.draw_circle(Vector2(121+u.x/battle.FIELD*910,404),2.2,dot_color)
 if battle.harbor_notice_time>0.0:
  canvas.draw_circle(Vector2(126,404),3.0+2.0*sin(battle.elapsed*13.0),Color("f3c066"))
 canvas.draw_rect(Rect2(121+battle.camera_x/battle.FIELD*910,400,battle.W/battle.FIELD*910,10),Color.WHITE,false,1)

static func draw_sea(canvas: Node2D,battle):
 # Narrow, screen-space strips keep the water motion inexpensive on phones.
 var shade:=Color(.035,.168,.23,.51)
 if battle.weather==1: shade=Color(.015,.061,.13,.33).lerp(shade,battle.dawn_progress(battle.elapsed))
 elif battle.weather==3: shade=Color(.039,.134,.177,.32)
 var water_tint:=Color(1,1,1,.82)
 if battle.weather==1: water_tint=Color(.31,.47,.65,.82).lerp(water_tint,battle.dawn_progress(battle.elapsed))
 var waves: Texture2D=battle.VISUAL.texture("water/"+("storm" if battle.weather==3 else "calm"),"webp")
 var depths: Texture2D=battle.VISUAL.texture("water/underwater","webp")
 var water_time: float=0.0 if battle.reduced_effects else battle.elapsed
 var shift: float=fposmod(battle.camera_x*.14+water_time*3.0,90.0)
 if depths!=null: canvas.draw_texture_rect(depths,Rect2(-shift,battle.SEA+9,battle.W+90,69),false,water_tint)
 if waves!=null: canvas.draw_texture_rect(waves,Rect2(-shift,battle.SEA,battle.W+90,18),false,water_tint)
 canvas.draw_rect(Rect2(0,battle.SEA,battle.W,78),shade)
 canvas.draw_line(Vector2(0,battle.SEA+1),Vector2(battle.W,battle.SEA+1),Color(.45,.69,.75,.40),1.2,true)
 for j in range(0 if battle.reduced_effects else (3 if battle.low_power else 6)):
  var band: float=battle.SEA+8+float(j)*12
  for i in range(12 if battle.low_power else 16):
   var wobble: float=sin(i*4.2+j*2.4+water_time*.71)
   var x: float=fposmod(i*(75+j*3.0)+wobble*21-battle.camera_x*(.23+j*.07)+water_time*(6+j*2.5),battle.W+54)-48
   var y: float=band+sin(i*1.9+j+water_time*1.23)*(1.0+j*.23)
   var lum: float=0.095+0.052*wobble
   var span: float=18+float(j)*3+wobble*8
   canvas.draw_line(Vector2(x,y),Vector2(x+span,y-.85*wobble),Color(.67,.86,.89,lum),1.4,true)
   if j>=3 and (i+j)%3==0:
    canvas.draw_line(Vector2(x-13,y+2),Vector2(x+10,y+2),Color(.035,.08,.14,.21),1.2,true)

static func draw_projectiles(canvas: Node2D,battle):
 for p in battle.projectiles:
  if p.time<0.0: continue
  var f: float=clampf(p.time/p.flight,0,1)
  var end: Vector2=battle.projectile_endpoint(p,f)
  var previous: float=maxf(0.0,f-.085)
  var pos: Vector2=p.a.lerp(end,f)-Vector2(0,sin(f*PI)*p.arc)
  var tail: Vector2=p.a.lerp(end,previous)-Vector2(0,sin(previous*PI)*p.arc)
  if p.kind==battle.FX_DEPTH:
   var entry: Vector2=battle.shot_entry(p)
   pos=battle.SHOT_ART.charge_point(p.a,entry,end,f,battle.SEA)
   tail=battle.SHOT_ART.charge_point(p.a,entry,end,previous,battle.SEA)
  elif p.kind==battle.FX_AIR_TORP:
   var entry: Vector2=battle.shot_entry(p)
   pos=battle.SHOT_ART.aerial_point(p.a,entry,end,f,battle.SEA)
   tail=battle.SHOT_ART.aerial_point(p.a,entry,end,previous,battle.SEA)
  if not battle.shot_in_view(pos.x): continue
  if not battle.low_power and not battle.reduced_effects and p.kind in [battle.FX_SHELL,battle.FX_TRACER,battle.FX_FLAK,battle.FX_ROCKET]: battle.SHOT_ART.tracer_glow(canvas,tail,pos,Color("b9eaff") if p.kind==battle.FX_FLAK else Color("ffc16b"))
  match p.kind:
   battle.FX_ROCKET:
    canvas.draw_line(tail,pos,Color("e8bde4"),2,true)
    canvas.draw_circle(pos,2.7,Color("fff0db"))
   battle.FX_AIR_TORP:
    if f<battle.SHOT_ART.AIR_ENTRY: battle.SHOT_ART.capsule(canvas,pos,pos-tail,4.0,false)
    else: battle.SHOT_ART.torpedo(canvas,pos,tail,p.side,battle.elapsed,battle.low_power,battle.SEA)
   battle.FX_TORPEDO:
    battle.SHOT_ART.torpedo(canvas,pos,tail,p.side,battle.elapsed,battle.low_power,battle.SEA)
   battle.FX_DEPTH:
    var submerged: bool=f>=battle.SHOT_ART.DROP_ENTRY
    if submerged:
     for i in range(0 if battle.reduced_effects else (1 if battle.low_power else 3)):
      var back: float=maxf(battle.SHOT_ART.DROP_ENTRY,f-.068*(i+1))
      var drift: Vector2=battle.SHOT_ART.charge_point(p.a,battle.shot_entry(p),end,back,battle.SEA)
      battle.SHOT_ART.bubble(canvas,drift+Vector2(sin(f*9.0+i)*2.4,0.0),1.05+i*.24,.60-i*.11)
    battle.SHOT_ART.capsule(canvas,pos,pos-tail,4.1,submerged)
   battle.FX_MACHINE_GUN:
    var spark: Vector2=pos-(pos-tail).limit_length(13)
    canvas.draw_line(spark,pos,Color("fec85d"),1.35,true)
    canvas.draw_circle(pos,1.05,Color("fff4bb"))
   battle.FX_TRACER,battle.FX_FLAK:
    canvas.draw_line(tail,pos,Color("f7ee9d") if p.kind==battle.FX_TRACER else Color("aeeaff"),1.8)
    canvas.draw_circle(pos,1.6,Color.WHITE)
   battle.FX_BOMB:
    canvas.draw_line(tail,pos,Color("c79870"),1.5)
    battle.SHOT_ART.capsule(canvas,pos,pos-tail,4.6,false)
   _:
    canvas.draw_line(tail,pos,Color("efb067"),2)
    canvas.draw_circle(pos,3.0,Color("fff2cc"))
