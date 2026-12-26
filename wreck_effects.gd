extends RefCounted
## Cosmetic loss sequences. Live units are removed/rewarded by combat immediately.
## This module only owns visual lifetimes, positions, splashes and sound cues.
const CAT=preload("res://fleet_catalog.gd")
const LIMIT:=28
const SAVER_LIMIT:=10

static func visible(b,x: float) -> bool:
 return x>=b.camera_x-180.0 and x<=b.camera_x+b.W+180.0

static func record(b,u: Dictionary) -> Dictionary:
 var lane: int=CAT.DATA[u.kind].lane
 var width: float=b.hull_width(u)
 var tex: Texture2D=b.textures[CAT.DATA[u.kind].art]
 var height: float=width*float(tex.get_height())/float(tex.get_width())
 var duration: float=(5.2 if lane==0 else (4.6 if lane==2 else 4.2)) if u.boss else (3.6 if lane==0 and width>=120.0 else (2.7 if lane==0 else 2.3))
 return {"uid":u.uid,"kind":u.kind,"side":u.side,"heading":u.heading,"boss":u.boss,
  "lane":lane,"x":u.x,"y":u.visual_y,"width":width,"height":height,"age":0.0,"duration":duration,"life":duration}

static func add(b,u: Dictionary):
 if b.reduced_effects: return
 if b.contact_visible(u) and visible(b,u.x) and CAT.DATA[u.kind].lane==0: b.polish.sink(u.x,b.SEA,b.hull_width(u))
 if u.boss:
  b.sinking=record(b,u)
  return
 if not b.contact_visible(u) or not visible(b,u.x): return
 var limit:=SAVER_LIMIT if b.low_power else LIMIT
 var incoming:=record(b,u)
 while b.wrecks.size()>=limit:
  # Keep large ships and younger wrecks visible in busy scenes.
  var worst:=0
  for i in range(1,b.wrecks.size()):
   if priority(b.wrecks[i])<priority(b.wrecks[worst]): worst=i
  if b.wrecks.size()==limit and priority(incoming)<priority(b.wrecks[worst]): return
  b.wrecks.remove_at(worst)
 b.wrecks.append(incoming)

static func progress(w: Dictionary) -> float:
 return clampf(w.age/maxf(.001,w.duration),0.0,1.0)

static func priority(w: Dictionary) -> float:
 return w.width*(1.0-progress(w)*.72)

static func pose(w: Dictionary,sea: float) -> Dictionary:
 var t:=progress(w)
 var heading: float=w.heading
 var x: float=w.x+heading*t*(12.0 if w.lane==0 else 28.0)
 var y: float=w.y
 var roll:=0.0
 var tint:=Color(.88,.88,.86)
 if w.lane==0:
  roll=heading*(.60*pow(t,1.3)+sin(t*PI*4.0)*.045)
  y+=pow(t,2.05)*(w.height+17.0)
  tint=tint.lerp(Color(.44,.66,.79),smoothstep(.40,1.0,t))
  tint.a=1.0-smoothstep(.45,1.0,t)
 elif w.lane==2:
  var fall: float=pow(clampf(t/.72,0.0,1.0),1.6)
  y=lerpf(w.y,sea+13.0,fall)
  roll=heading*(.24+1.1*fall)*smoothstep(0.0,.13,t)
  tint.a=1.0-smoothstep(.65,.90,t)
 else:
  y+=pow(t,1.3)*49.0
  roll=heading*.23*t
  tint=Color(.48,.72,.88,.75*(1.0-t))
 return {"at":Vector2(x,y),"roll":roll,"tint":tint,"progress":t}

static func crossed(before: float,after: float,mark: float) -> bool:
 return before<mark and after>=mark

static func step_one(b,w: Dictionary,dt: float):
 var before:=progress(w)
 w.age=minf(w.duration,w.age+dt)
 w.life=maxf(0.0,w.duration-w.age)
 var after:=progress(w)
 if not visible(b,w.x): return
 var scale: float=clampf(w.width/105.0,.7,2.25)
 var p: Dictionary=pose(w,b.SEA)
 var air_pos: Vector2=p.at-Vector2(0.0,w.height*.36)
 if w.lane==0:
  if crossed(before,after,.15):
   b.add_impact(air_pos+Vector2(-w.heading*w.width*.18,0.0),b.FX_DECK_BLAST,34.0*scale,1.0)
   b.play_effect("deck_hit",w.x,3,.89)
  if (w.boss or w.width>=125.0) and crossed(before,after,.38):
   b.add_impact(air_pos+Vector2(w.heading*w.width*.23,0.0),b.FX_DECK_BLAST,39.0*scale,1.15)
   b.atmosphere.fragments(Vector2(p.at.x,b.SEA-14.0),scale,14 if w.boss else 6)
   b.play_effect("blast",w.x,3,.93)
  if crossed(before,after,.66):
   b.add_impact(Vector2(p.at.x,b.SEA),b.FX_SPLASH,30.0*scale,1.1)
   b.atmosphere.fragments(Vector2(p.at.x,b.SEA-5.0),scale,9 if w.boss else 5)
  if w.boss and crossed(before,after,.84):
   b.add_impact(Vector2(p.at.x,b.SEA),b.FX_SPLASH,40.0*scale,1.15)
   b.play_effect("deep_burst",w.x,3,.82)
 elif w.lane==2:
  if crossed(before,after,.22):
   b.add_impact(air_pos,b.FX_DECK_BLAST,20.0*scale,1.05)
   b.atmosphere.plume(air_pos,scale,0.0,true,2)
  if crossed(before,after,.72):
   b.add_impact(Vector2(p.at.x,b.SEA),b.FX_SPLASH,32.0*scale,1.0)
   b.atmosphere.fragments(Vector2(p.at.x,b.SEA-8),scale,10 if w.boss else 4)
   b.play_effect("water_miss",w.x,2,.8)
 else:
  if crossed(before,after,.20):
   b.shot_art.water_pulse(Vector2(p.at.x,maxf(b.SEA+6.0,p.at.y)),true)
   b.atmosphere.blast_wave(Vector2(p.at.x,b.SEA),22.0*scale,true)
   b.play_effect("deep_burst",w.x,3,.82)
  if crossed(before,after,.65):
   b.atmosphere.ring(Vector2(p.at.x,b.SEA),scale)
   b.shot_art.water_pulse(Vector2(p.at.x,b.SEA+28.0),true)

static func step(b,dt: float):
 if dt<=0.0: return
 for w in b.wrecks: step_one(b,w,dt)
 b.wrecks=b.wrecks.filter(func(w):return w.life>0.0)
 if not b.sinking.is_empty():
  step_one(b,b.sinking,dt)
  if b.sinking.life<=0.0: b.sinking.clear()

static func draw(canvas: Node2D,b,w: Dictionary):
 if not visible(b,w.x): return
 var p:=pose(w,b.SEA)
 var tex: Texture2D=b.textures[CAT.DATA[w.kind].art+("_enemy" if w.side==-1 else "")]
 var reversed: bool=w.heading!=w.side and w.lane==0
 canvas.draw_set_transform(Vector2(p.at.x-b.camera_x,p.at.y)+b.feedback.shake_offset(),p.roll,Vector2(-1.0 if reversed else 1.0,1.0))
 canvas.draw_texture_rect(tex,Rect2(-w.width*.5,-w.height,w.width,w.height),false,p.tint)
 canvas.draw_set_transform(Vector2(-b.camera_x,0)+b.feedback.shake_offset())
