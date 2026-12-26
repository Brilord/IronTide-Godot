extends RefCounted
## Harbor presentation and purchase eligibility. Shared upgrade rules are
## in harbor_upgrades.gd; all rejected input uses the same reason.
const L10N=preload("res://localization.gd")
const UI=preload("res://ui_style.gd")
const UPGRADES=preload("res://harbor_upgrades.gd")
const BASE_PAGE:=0
const DEFENSE_PAGE:=1
const NO_HARBOR:=-1

static func pick_page(world: Vector2,sea: float) -> int:
 if world.x>=90.0 and world.x<=178.0 and world.y>=sea-70.0 and world.y<=sea+45.0:
  return DEFENSE_PAGE
 if world.x>=0.0 and world.x<90.0 and world.y>=sea-122.0 and world.y<=sea+45.0:
  return BASE_PAGE
 return NO_HARBOR

static func purchase_state(b,price: int,maxed: bool,required_stage: int=0,space: bool=true,max_caption: String="") -> Dictionary:
 if maxed:
  return {"state":L10N.t("MAX") if max_caption=="" else max_caption,"reason":L10N.t("Already at maximum"),"cost":""}
 var cost: String=L10N.t("FREE") if b.hacked_mode else L10N.t("%d coins")%price
 if not b.hacked_mode and b.stage<required_stage:
  return {"state":L10N.t("STAGE %d")%required_stage,"reason":L10N.t("Unlocks at Stage %d")%required_stage,"cost":cost}
 if not b.active():
  return {"state":L10N.t("PAUSED"),"reason":L10N.t("Resume the battle to build"),"cost":cost}
 if not space:
  return {"state":L10N.t("FULL"),"reason":L10N.t("The battlefield is full."),"cost":cost}
 if not b.hacked_mode and b.cash<price:
  var missing:=ceili(price-b.cash)
  return {"state":L10N.t("SHORT %d")%missing,"reason":L10N.t("Need %d more coins")%missing,"cost":cost}
 return {"state":L10N.t("READY"),"reason":"","cost":cost}

static func upgrade_state(b,index: int) -> Dictionary:
 var limit: int=b.upgrade_limit(index)
 var state:=purchase_state(b,b.up_cost(index),b.lv[index]>=limit)
 state.maxed=b.lv[index]>=limit
 if limit==0:
  state.reason=L10N.t("Classic operation rules")
  state.state=L10N.t("CLASSIC")
  state.maxed=false
 if b.training and (index!=0 or b.training_step!=1):
  state.reason=L10N.t("Send your boat first") if b.training_step==0 else L10N.t("Income upgraded")
 return state

static func defense_state(b,index: int) -> Dictionary:
 var d: Dictionary=b.DEFENSES[index]
 var state:=purchase_state(b,b.defense_price(index),b.defense_counts[index]>=d.cap,int(d.stage),index<3 or b.units.size()<b.regular_unit_limit())
 if b.training: state.reason=L10N.t("Complete the training first")
 return state

static func turret_state(b) -> Dictionary:
 return purchase_state(b,b.turret_cost(),b.turrets>=b.battery_cap(),0,true,L10N.t("MAX (Base Lv %d)")%b.lv[5])

static func card_text(name: String,quantity: String,state: Dictionary) -> String:
 return name+"\n"+quantity+("  ·  "+state.cost if state.cost!="" else "")+"\n"+state.state

static func upgrade_caption(b,index: int,state: Dictionary) -> String:
 var level: int=b.lv[index]
 var limit: int=b.upgrade_limit(index)
 var cost_line: String=state.state if state.cost=="" else state.cost+" · "+state.state
 return L10N.t(UPGRADES.NAMES[index])+"\n"+L10N.t("Lv %d/%d")%[level,limit]+"\n"+UPGRADES.preview(index,level,limit)+"\n"+cost_line

static func card_caption(button: Button) -> Label:
 return button.get_node("CardCaption") as Label

static func format_control(button: Button,caption: String,default_size: int=15):
 # Godot 4.3 and newer releases compute native multiline Button minimum sizes
 # differently. Keep the click target fixed and place the icon/label explicitly.
 if not button.has_node("CardCaption"):
  var glyph:=TextureRect.new()
  glyph.name="CardIcon"
  glyph.texture=button.icon
  glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
  glyph.position=Vector2(8,(button.custom_minimum_size.y-24)*.5)
  glyph.size=Vector2(24,24)
  button.add_child(glyph)
  button.icon=null
  button.text=""
  button.clip_contents=true
  var label:=Label.new()
  label.name="CardCaption"
  label.mouse_filter=Control.MOUSE_FILTER_IGNORE
  label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  label.clip_text=true
  label.add_theme_constant_override("line_spacing",3)
  label.add_theme_color_override("font_color",UI.WHITE)
  button.add_child(label)
  label.position=Vector2(40,4)
  label.size=button.custom_minimum_size-Vector2(46,8)
  button.size=button.custom_minimum_size
 var label:=card_caption(button)
 if label.text!=caption:
  var target: Vector2=button.custom_minimum_size-Vector2(46,18 if button.get_meta("upgrade_card",false) else 8)
  var font:=label.get_theme_font("font")
  var lines:=caption.split("\n")
  label.text=caption
  var candidate:=default_size
  # Check Label's actual minimum size as well as font metrics. This also
  # handles font ascender/descender differences on the Android export engine.
  while candidate>=10:
   label.add_theme_font_size_override("font_size",candidate)
   var fits: bool=label.get_minimum_size().y<=target.y-2.0
   for line in lines:
    if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,candidate).x>target.x-3.0:
     fits=false
     break
   if fits or candidate==10: break
   candidate-=1
  label.size=target

static func format_card(button: Button,caption: String,state: Dictionary):
 format_control(button,caption)
 # Not disabled: all visible cards accept input and explain why a purchase fails.
 button.disabled=false
 button.modulate=Color.WHITE if state.reason=="" else Color(.72,.77,.81)
 button.set_meta("harbor_blocked",state.reason!="")

static func format_upgrade_card(button: Button,caption: String,state: Dictionary,level: int,limit: int):
 format_card(button,caption,state)
 if not button.has_node("LevelProgress"):
  var bar:=ProgressBar.new()
  bar.name="LevelProgress"
  bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
  bar.show_percentage=false
  bar.position=Vector2(8,99)
  bar.size=Vector2(165,5)
  UI.progress(bar,UI.GOLD)
  button.add_child(bar)
  var badge:=UI.label(button,L10N.t("MAX"),Rect2(3,69,34,20),10,UI.GOLD)
  badge.name="MaxBadge"
  badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  badge.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var bar: ProgressBar=button.get_node("LevelProgress")
 bar.max_value=maxi(1,limit)
 bar.value=level
 var badge: Label=button.get_node("MaxBadge")
 badge.text=L10N.t("MAX")
 badge.visible=state.maxed and limit>0
 if badge.visible: button.modulate=Color.WHITE

static func draw_selection(canvas: CanvasItem,b):
 if not b.dock_harbor or b.result!="" or b.projectile_drill or b.camera_x>190.0: return
 var area:=Rect2(3.0,b.SEA-125.0,176.0,170.0)
 var motion: bool=not b.low_power and not b.reduced_effects
 var blend: float=(sin(b.feedback.clock*4.0)+1.0)*.5 if motion else .5
 var tint: Color=UI.GOLD.lerp(UI.TEAL,blend*.6)
 tint.a=.86+blend*.14
 for i in [0,1]:
  for j in [0,1]:
   var p:=Vector2(area.position.x if i==0 else area.end.x,area.position.y if j==0 else area.end.y)
   var h:=Vector2(24.0 if i==0 else -24.0,0)
   var v:=Vector2(0,24.0 if j==0 else -24.0)
   canvas.draw_line(p,p+h,Color(.025,.06,.08,.9),6.0,true)
   canvas.draw_line(p,p+v,Color(.025,.06,.08,.9),6.0,true)
   canvas.draw_line(p,p+h,tint,3.0,true)
   canvas.draw_line(p,p+v,tint,3.0,true)
